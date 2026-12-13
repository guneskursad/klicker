use crate::keys;
use rodio::buffer::SamplesBuffer;
use rodio::{ChannelCount, Decoder, SampleRate, Source};
use std::collections::HashMap;
use std::fs::File;
use std::path::{Path, PathBuf};

/// Neutral names: no keyboard or switch brand names in the menu. Same table as the macOS app.
const DISPLAY_NAMES: [(&str, &str); 11] = [
    ("clicky-classic", "Clicky Classic"),
    ("linear-classic", "Linear Classic"),
    ("thock-dome", "Thock Dome"),
    ("tactile-bump", "Tactile Bump"),
    ("linear-smooth", "Linear Smooth"),
    ("clicky-studio", "Clicky Studio"),
    ("linear-heavy", "Linear Heavy"),
    ("clicky-compact", "Clicky Compact"),
    ("linear-office", "Linear Office"),
    ("linear-deep", "Linear Deep"),
    ("clicky-heavy", "Clicky Heavy"),
];
const PINNED: [&str; 2] = ["clicky-classic", "linear-classic"];

/// A pack folder found on disk; audio is decoded only when the pack is selected.
#[derive(Debug, Clone)]
pub struct PackInfo {
    pub id: String,
    pub name: String,
    pub dir: PathBuf,
}

#[derive(serde::Deserialize)]
struct MechvibesConfig {
    name: Option<String>,
    audio_file: String,
    definitions: HashMap<String, Definition>,
}

#[derive(serde::Deserialize)]
struct Definition {
    timing: Vec<Vec<f64>>,
}

/// Lists pack folders in `dir`: pinned packs first, then by name. Folders of unknown shape are skipped.
pub fn list(dir: &Path) -> Vec<PackInfo> {
    let mut packs: Vec<PackInfo> = std::fs::read_dir(dir)
        .into_iter()
        .flatten()
        .flatten()
        .map(|e| e.path())
        .filter(|p| p.join("config.json").is_file() || p.join("press").is_dir())
        .filter_map(|dir| {
            let id = dir.file_name()?.to_str()?.to_string();
            let config_name = || {
                let text = std::fs::read_to_string(dir.join("config.json")).ok()?;
                serde_json::from_str::<MechvibesConfig>(&text).ok()?.name
            };
            let name = DISPLAY_NAMES
                .iter()
                .find(|(k, _)| *k == id)
                .map(|(_, v)| v.to_string())
                .or_else(config_name)
                .unwrap_or_else(|| id.clone());
            Some(PackInfo { id, name, dir })
        })
        .collect();
    let rank = |id: &str| PINNED.iter().position(|p| *p == id).unwrap_or(usize::MAX);
    packs.sort_by(|a, b| rank(&a.id).cmp(&rank(&b.id)).then_with(|| a.name.to_lowercase().cmp(&b.name.to_lowercase())));
    packs
}

/// One decoded clip: interleaved samples.
#[derive(Clone)]
struct Clip {
    samples: Vec<f32>,
}

/// A decoded pack: per-key press and release clips plus fallbacks for unlisted keys.
pub struct SoundPack {
    press: HashMap<String, SamplesBuffer>,
    release: HashMap<String, SamplesBuffer>,
    fallback_press: Vec<SamplesBuffer>,
    fallback_release: Vec<SamplesBuffer>,
}

impl SoundPack {
    pub fn load(info: &PackInfo) -> Result<SoundPack, String> {
        if info.dir.join("config.json").is_file() {
            load_mechvibes(&info.dir)
        } else {
            load_press_release(&info.dir)
        }
    }

    /// Clip for a key name (`KeyA`, `Space`, ...). Unknown or None names get a random fallback clip.
    pub fn clip(&self, key: Option<&str>, down: bool, random: u32) -> Option<SamplesBuffer> {
        let table = if down { &self.press } else { &self.release };
        if let Some(c) = key.and_then(|k| table.get(k)) {
            return Some(c.clone());
        }
        let fallback = if down { &self.fallback_press } else { &self.fallback_release };
        (!fallback.is_empty()).then(|| fallback[random as usize % fallback.len()].clone())
    }
}

fn decode(path: &Path) -> Result<(ChannelCount, SampleRate, Vec<f32>), String> {
    let file = File::open(path).map_err(|e| format!("{}: {e}", path.display()))?;
    let decoder = Decoder::try_from(file).map_err(|e| format!("{}: {e}", path.display()))?;
    let (channels, rate) = (decoder.channels(), decoder.sample_rate());
    Ok((channels, rate, decoder.collect()))
}

fn load_mechvibes(dir: &Path) -> Result<SoundPack, String> {
    let text = std::fs::read_to_string(dir.join("config.json")).map_err(|e| e.to_string())?;
    let config: MechvibesConfig = serde_json::from_str(&text).map_err(|e| format!("config.json: {e}"))?;
    let (channels, rate, sprite) = decode(&dir.join(&config.audio_file))?;
    let ch = channels.get() as usize;
    let frames = sprite.len() / ch;
    // Timing values are [start ms, end ms] into the sprite.
    let slice = |range: &[f64]| -> Option<Clip> {
        let [start, end] = range else { return None };
        let at = |ms: f64| ((ms / 1000.0 * rate.get() as f64) as usize).min(frames);
        let (s, e) = (at(*start), at(*end));
        (e > s).then(|| Clip { samples: sprite[s * ch..e * ch].to_vec() })
    };
    let mut press = HashMap::new();
    let mut release = HashMap::new();
    for (key, def) in &config.definitions {
        if let Some(c) = def.timing.first().and_then(|r| slice(r)) {
            press.insert(key.clone(), c);
        }
        if let Some(c) = def.timing.get(1).and_then(|r| slice(r)) {
            release.insert(key.clone(), c);
        }
    }
    if press.is_empty() {
        return Err("config.json has no usable timings".into());
    }
    balance_table(&mut press);
    balance_table(&mut release);
    let letters = |t: &HashMap<String, Clip>| {
        let l: Vec<Clip> = t.iter().filter(|(k, _)| k.starts_with("Key")).map(|(_, c)| c.clone()).collect();
        if l.is_empty() { t.values().cloned().collect() } else { l }
    };
    let (fp, fr) = (letters(&press), letters(&release));
    Ok(build(channels, rate, press, release, fp, fr))
}

fn load_press_release(dir: &Path) -> Result<SoundPack, String> {
    let mut format: Option<(ChannelCount, SampleRate)> = None;
    let mut clip = |path: &str| -> Option<Clip> {
        let (c, r, samples) = decode(&dir.join(path)).ok()?;
        // shortcut: clips in another format than the first are skipped, not resampled; kbsim packs are uniform.
        if *format.get_or_insert((c, r)) != (c, r) {
            return None;
        }
        Some(Clip { samples })
    };
    let mut generic: Vec<Clip> = (0..=4).filter_map(|i| clip(&format!("press/GENERIC_R{i}.mp3"))).collect();
    let mut press = HashMap::new();
    let mut release = HashMap::new();
    for (key, file) in [("Space", "SPACE"), ("Enter", "ENTER"), ("NumpadEnter", "ENTER"), ("Backspace", "BACKSPACE")] {
        if let Some(c) = clip(&format!("press/{file}.mp3")) {
            press.insert(key.to_string(), c);
        }
        if let Some(c) = clip(&format!("release/{file}.mp3")) {
            release.insert(key.to_string(), c);
        }
    }
    let mut generic_release: Vec<Clip> = clip("release/GENERIC.mp3").into_iter().collect();
    let Some((channels, rate)) = format.filter(|_| !generic.is_empty()) else {
        return Err("press/GENERIC_R*.mp3 missing".into());
    };
    balance_mixed(&mut generic, &mut press);
    balance_mixed(&mut generic_release, &mut release);
    Ok(build(channels, rate, press, release, generic, generic_release))
}

fn build(
    channels: ChannelCount,
    rate: SampleRate,
    press: HashMap<String, Clip>,
    release: HashMap<String, Clip>,
    fp: Vec<Clip>,
    fr: Vec<Clip>,
) -> SoundPack {
    let buf = |c: Clip| SamplesBuffer::new(channels, rate, c.samples);
    let table = |t: HashMap<String, Clip>| t.into_iter().map(|(k, c)| (k, buf(c))).collect();
    SoundPack {
        press: table(press),
        release: table(release),
        fallback_press: fp.into_iter().map(buf).collect(),
        fallback_release: fr.into_iter().map(buf).collect(),
    }
}

// MARK: Loudness

fn balance_table(table: &mut HashMap<String, Clip>) {
    let mut clips: Vec<(Option<&str>, &mut Clip)> = table.iter_mut().map(|(k, c)| (Some(k.as_str()), c)).collect();
    balance(&mut clips);
}

fn balance_mixed(generic: &mut [Clip], table: &mut HashMap<String, Clip>) {
    let mut clips: Vec<(Option<&str>, &mut Clip)> = generic.iter_mut().map(|c| (None, c)).collect();
    clips.extend(table.iter_mut().map(|(k, c)| (Some(k.as_str()), c)));
    balance(&mut clips);
}

/// Evens out loudness in place: normal keys to their median level, stabilized keys 2 dB above it.
/// Recordings vary by up to 14 dB between letters, which makes typing sound uneven.
fn balance(clips: &mut [(Option<&str>, &mut Clip)]) {
    let mut normal: Vec<f32> = clips.iter().filter(|(k, _)| !keys::is_stabilized(*k)).map(|(_, c)| rms(&c.samples)).collect();
    if normal.is_empty() {
        return;
    }
    normal.sort_by(f32::total_cmp);
    let target = normal[normal.len() / 2];
    for (key, clip) in clips.iter_mut() {
        let (level, top) = (rms(&clip.samples), peak(&clip.samples));
        if level <= 0.0 || top <= 0.0 {
            continue;
        }
        let wanted = if keys::is_stabilized(*key) { target * 1.26 } else { target }; // 1.26 = +2 dB
        // never clip; at most +12 dB so a near-silent bad slice does not turn into amplified hiss
        let gain = (wanted / level).min(0.98 / top).min(4.0);
        clip.samples.iter_mut().for_each(|s| *s *= gain);
    }
}

fn rms(s: &[f32]) -> f32 {
    if s.is_empty() {
        return 0.0;
    }
    (s.iter().map(|x| x * x).sum::<f32>() / s.len() as f32).sqrt()
}

fn peak(s: &[f32]) -> f32 {
    s.iter().fold(0.0, |m, x| m.max(x.abs()))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn sounds_dir() -> PathBuf {
        Path::new(env!("CARGO_MANIFEST_DIR")).join("../sounds")
    }

    #[test]
    fn lists_public_packs_pinned_first() {
        let packs = list(&sounds_dir());
        assert!(packs.len() >= 14, "found {}", packs.len());
        assert_eq!(packs[0].id, "clicky-classic");
        assert_eq!(packs[1].id, "linear-classic");
    }

    #[test]
    fn every_public_pack_loads_and_plays_space() {
        for info in list(&sounds_dir()) {
            let pack = SoundPack::load(&info).unwrap_or_else(|e| panic!("{}: {e}", info.id));
            assert!(pack.clip(Some("Space"), true, 0).is_some(), "{} no Space press", info.id);
            assert!(pack.clip(Some("NoSuchKey"), true, 7).is_some(), "{} no fallback", info.id);
        }
    }

    #[test]
    fn balance_evens_levels_and_never_clips() {
        let mut a = Clip { samples: vec![0.1, -0.1, 0.1, -0.1] };
        let mut b = Clip { samples: vec![0.4, -0.4, 0.4, -0.4] };
        let mut c = Clip { samples: vec![0.2, -0.2, 0.2, -0.2] };
        let mut space = Clip { samples: vec![0.9, -0.9] };
        balance(&mut [(Some("KeyA"), &mut a), (Some("KeyB"), &mut b), (Some("KeyC"), &mut c), (Some("Space"), &mut space)]);
        let (ra, rb) = (rms(&a.samples), rms(&b.samples));
        assert!((ra - rb).abs() < 1e-5 && (ra - 0.2).abs() < 1e-5);
        assert!(peak(&space.samples) <= 0.98 + 1e-6);
    }
}
