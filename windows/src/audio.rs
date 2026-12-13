use crate::keys;
use crate::pack::{PackInfo, SoundPack};
use rodio::{DeviceSinkBuilder, MixerDeviceSink, Source};
use std::sync::atomic::{AtomicBool, Ordering};
use std::sync::mpsc::{channel, RecvTimeoutError, Sender};
use std::sync::Arc;
use std::time::{Duration, Instant};

pub enum Cmd {
    Key(Option<&'static str>, bool),
    /// Load a pack; `true` plays a Space press so the user hears the choice.
    Pack(PackInfo, bool),
    Volume(f32),
    Enabled(bool),
}

/// Runs the audio engine on its own thread. The keyboard hook only sends small messages here,
/// so the hook callback returns at once and never blocks typing.
pub fn spawn(volume: f32, enabled: bool) -> Sender<Cmd> {
    let (tx, rx) = channel::<Cmd>();
    std::thread::spawn(move || {
        let mut engine = Engine { volume, enabled, ..Engine::default() };
        loop {
            match rx.recv_timeout(Duration::from_secs(10)) {
                Ok(cmd) => engine.handle(cmd),
                Err(RecvTimeoutError::Timeout) => engine.stop_if_idle(Duration::from_secs(30)),
                Err(RecvTimeoutError::Disconnected) => break,
            }
        }
    });
    tx
}

#[derive(Default)]
struct Engine {
    sink: Option<MixerDeviceSink>,
    broken: Arc<AtomicBool>,
    pack: Option<SoundPack>,
    volume: f32,
    enabled: bool,
    last_play: Option<Instant>,
    seed: u32,
}

impl Engine {
    fn handle(&mut self, cmd: Cmd) {
        match cmd {
            Cmd::Key(name, down) if self.enabled => self.play(name, down),
            Cmd::Key(..) => {}
            Cmd::Pack(info, preview) => match SoundPack::load(&info) {
                Ok(pack) => {
                    self.pack = Some(pack);
                    if preview {
                        self.play(Some("Space"), true);
                    }
                }
                Err(e) => eprintln!("klicker: skipped pack {}: {e}", info.id),
            },
            Cmd::Volume(v) => self.volume = v,
            Cmd::Enabled(on) => {
                self.enabled = on;
                if !on {
                    self.sink = None;
                }
            }
        }
    }

    fn play(&mut self, name: Option<&str>, down: bool) {
        let random = self.random();
        let Some(clip) = self.pack.as_ref().and_then(|p| p.clip(name, down, random)) else { return };
        // A device error (headphones unplugged) marks the sink broken; open a new one on the default device.
        if self.broken.swap(false, Ordering::Relaxed) {
            self.sink = None;
        }
        if self.sink.is_none() {
            self.sink = self.open();
        }
        let Some(sink) = &self.sink else { return };
        self.last_play = Some(Instant::now());
        sink.mixer().add(clip.speed(playback_rate(name, random)).amplify(self.volume));
    }

    fn open(&self) -> Option<MixerDeviceSink> {
        let broken = self.broken.clone();
        let mut sink = DeviceSinkBuilder::from_default_device()
            .and_then(|b| b.with_error_callback(move |_| broken.store(true, Ordering::Relaxed)).open_stream())
            .map_err(|e| eprintln!("klicker: audio start failed: {e}"))
            .ok()?;
        sink.log_on_drop(false);
        Some(sink)
    }

    /// An open audio stream keeps the device busy and can block sleep, so close it when unused.
    fn stop_if_idle(&mut self, after: Duration) {
        if self.last_play.is_some_and(|t| t.elapsed() > after) {
            self.sink = None;
            self.last_play = None;
        }
    }

    /// xorshift32: enough randomness for clip choice and pitch, no extra crate.
    fn random(&mut self) -> u32 {
        if self.seed == 0 {
            self.seed = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).map_or(1, |d| d.subsec_nanos() | 1);
        }
        self.seed ^= self.seed << 13;
        self.seed ^= self.seed >> 17;
        self.seed ^= self.seed << 5;
        self.seed
    }
}

/// Stabilized keys play 6% lower (deeper); other keys vary ±2% so repeats do not sound mechanical.
pub fn playback_rate(name: Option<&str>, random: u32) -> f32 {
    if keys::is_stabilized(name) {
        return 0.94;
    }
    0.98 + 0.04 * (random % 1001) as f32 / 1000.0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn rates() {
        assert_eq!(playback_rate(Some("Space"), 5), 0.94);
        for r in [0, 500, 1000, 123_456_789] {
            let v = playback_rate(Some("KeyA"), r);
            assert!((0.98..=1.02).contains(&v), "{v}");
        }
    }
}
