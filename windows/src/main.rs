// No console window on Windows.
#![cfg_attr(windows, windows_subsystem = "windows")]
// The engine modules are cross-platform so `cargo test` runs on any OS; only app.rs is Windows-only.
#![cfg_attr(not(windows), allow(dead_code))]

mod audio;
mod keys;
mod pack;
mod settings;

#[cfg(windows)]
mod app;
#[cfg(windows)]
mod startup;

#[cfg(windows)]
fn main() {
    app::run();
}

#[cfg(not(windows))]
fn main() {
    eprintln!("This is the Windows build of Klicker. On macOS, build the Swift app in the repo root.");
}
