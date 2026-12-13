use std::path::{Path, PathBuf};

pub const VOLUMES: [f32; 4] = [0.25, 0.5, 0.75, 1.0];

#[derive(serde::Serialize, serde::Deserialize, Debug, PartialEq)]
#[serde(default)]
pub struct Settings {
    pub pack: String,
    pub volume: f32,
    pub enabled: bool,
    /// "en" or "tr". English by default, same as the macOS app.
    pub language: String,
}

impl Default for Settings {
    fn default() -> Self {
        Settings { pack: "clicky-classic".into(), volume: 0.5, enabled: true, language: "en".into() }
    }
}

impl Settings {
    /// %APPDATA%\Klicker\settings.json
    pub fn path() -> Option<PathBuf> {
        std::env::var_os("APPDATA").map(|d| Path::new(&d).join("Klicker").join("settings.json"))
    }

    pub fn load(path: Option<&Path>) -> Settings {
        let mut s: Settings = path
            .and_then(|p| std::fs::read_to_string(p).ok())
            .and_then(|t| serde_json::from_str(&t).ok())
            .unwrap_or_default();
        if s.language != "tr" {
            s.language = "en".into();
        }
        if !VOLUMES.contains(&s.volume) {
            s.volume = Settings::default().volume;
        }
        s
    }

    pub fn save(&self, path: Option<&Path>) {
        let Some(path) = path else { return };
        if let Some(dir) = path.parent() {
            let _ = std::fs::create_dir_all(dir);
        }
        if let Ok(text) = serde_json::to_string_pretty(self) {
            let _ = std::fs::write(path, text);
        }
    }

    pub fn t(&self, en: &'static str, tr: &'static str) -> &'static str {
        if self.language == "tr" { tr } else { en }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn defaults_to_english_and_round_trips() {
        let dir = std::env::temp_dir().join(format!("klicker-test-{}", std::process::id()));
        let path = dir.join("settings.json");
        assert_eq!(Settings::load(Some(&path)), Settings::default());
        assert_eq!(Settings::default().t("Quit", "Çıkış"), "Quit");
        let s = Settings { language: "tr".into(), volume: 0.75, ..Settings::default() };
        s.save(Some(&path));
        assert_eq!(Settings::load(Some(&path)), s);
        std::fs::write(&path, r#"{"language":"de","volume":0.3}"#).unwrap();
        let bad = Settings::load(Some(&path));
        assert_eq!((bad.language.as_str(), bad.volume), ("en", 0.5));
        let _ = std::fs::remove_dir_all(dir);
    }
}
