<div align="center">
  <img src="design/icon/icon-final.png" width="128" alt="Klicker icon">
  <h1>Klicker</h1>
  <p>Mechanical keyboard sounds for your Mac. Pick a sound pack in the menu bar, then every key you press clicks.</p>
  <p>
    <a href="https://github.com/guneskursad/klicker/releases/latest"><img src="https://img.shields.io/github/v/release/guneskursad/klicker?label=latest%20release" alt="Latest release"></a>
    <a href="LICENSE"><img src="https://img.shields.io/badge/license-AGPL--3.0-blue" alt="License: AGPL-3.0"></a>
    <img src="https://img.shields.io/badge/macOS-14%2B%20%C2%B7%20Apple%20silicon-lightgrey" alt="macOS 14+, Apple silicon">
  </p>
  <p><a href="https://guneskursad.github.io/apps/klicker/">Website</a> · <a href="https://github.com/guneskursad/klicker/releases/latest">Download</a></p>
</div>

<p align="center"><img src="docs/images/hero.png" alt="Klicker icon and its menu bar window with the list of sound packs, a volume slider, an on/off switch and an EN/TR language switch" width="800"></p>

## Features

- Menu bar app, no Dock icon.
- Several sound packs: clicky, linear, tactile and dome switches.
- Separate press and release sounds per key, where the pack has them.
- Space, Enter, Backspace and Shift sound deeper and fuller, like stabilized keys on a real board.
- Even loudness across keys and a small random pitch change per press, so fast typing does not sound mechanical.
- Media keys (volume, brightness, play/pause) click too.
- Volume slider and on/off switch. Your choices are kept between launches.
- **Open at login** switch in the menu.
- Audio stops after 30 seconds without typing, so your Mac can still sleep.

## Requirements

- macOS 14 or later, Apple silicon.
- Swift 6 toolchain: Xcode Command Line Tools are enough (`xcode-select --install`).

## Download

1. Download `Klicker.zip` from the [latest release](https://github.com/guneskursad/klicker/releases/latest) and unzip it.
2. Move `Klicker.app` to Applications.
3. Open it. The app is not notarized, so macOS blocks the first launch. Open
   System Settings > Privacy & Security and choose **Open Anyway**.
4. Grant Input Monitoring (see [Permission](#permission)).

The keyboard icon appears in the menu bar. Klicker has no Dock icon.

## Windows

A Windows version lives in [`windows/`](windows/). It is a small Rust tray app that uses the same sound packs.
It is new and less tested than the macOS app.

1. Download `Klicker-Windows.zip` from the [releases](https://github.com/guneskursad/klicker/releases) and unzip it.
2. Run `Klicker.exe`. The app is not signed, so Windows SmartScreen may warn you.
   Choose **More info**, then **Run anyway**.
3. The Klicker icon appears in the notification area (system tray). Click it for the menu:
   sound packs, Volume (25% to 100%), On, Start with Windows, Language and Quit.

Keep the `sounds` folder next to `Klicker.exe`. Settings are saved in `%APPDATA%\Klicker\settings.json`.
Windows needs no permission for key sounds. Klicker cannot hear keys while a window that runs
as administrator is in focus, unless Klicker also runs as administrator.
**Start with Windows** adds Klicker to your startup apps. If you move `Klicker.exe`, turn it off and on again.

Build from source on Windows (Rust stable):

```powershell
cd windows
cargo test
cargo build --release   # windows/target/release/klicker.exe
```

## Build and install

```bash
./build.sh            # builds Klicker.app in the project folder
./build.sh --install  # builds and moves it to /Applications
open /Applications/Klicker.app
```

## Permission

Klicker needs **Input Monitoring** to hear key presses:

1. On first launch macOS asks for permission. If not, use **Open Settings** in the Klicker menu.
2. In System Settings > Privacy & Security > Input Monitoring, turn Klicker on.
3. Use **Relaunch** in the Klicker menu.

The menu is in English by default. Switch to Turkish with the EN/TR control at the top of the menu.

The build is ad-hoc signed. After each rebuild macOS may ask for the permission again.
To clear a stale entry: `tccutil reset ListenEvent io.github.guneskursad.klicker`.

## Privacy

Klicker reads only the key code of each press, to choose a sound. It never reads typed text,
never logs or stores keys, and has no network code. macOS hides key presses in password
fields, so Klicker plays no sound there. Windows does not hide them, so on Windows Klicker clicks
in password fields too; it still reads only the key position (scan code), never the character.

## Sound packs

| Menu name | Character | Source | License |
|---|---|---|---|
| Clicky Classic | clicky | [Mechvibes](https://github.com/hainguyents13/mechvibes) pack "cherrymx-blue-pbt" by Hai Nguyen | CC BY 4.0 |
| Linear Classic | linear | [Mechvibes](https://github.com/hainguyents13/mechvibes) pack "cherrymx-red-abs" by Hai Nguyen | CC BY 4.0 |
| Thock Dome | dome, deep | [Mechvibes](https://github.com/hainguyents13/mechvibes) pack "topre-purple-hybrid-pbt" by Hai Nguyen | CC BY 4.0 |
| Tactile Bump | tactile | [kbsim](https://github.com/tplai/kbsim) "holypanda" by Thomas Lai | MIT |
| Linear Smooth | linear | [kbsim](https://github.com/tplai/kbsim) "cream" by Thomas Lai | MIT |
| Linear Deep | linear | [kbsim](https://github.com/tplai/kbsim) "redink" by Thomas Lai | MIT |
| Clicky Heavy | clicky | [kbsim](https://github.com/tplai/kbsim) "boxnavy" by Thomas Lai | MIT |
| Clicky Crisp | clicky | [Mechvibes](https://github.com/hainguyents13/mechvibes) pack "cherrymx-blue-abs" by Hai Nguyen | CC BY 4.0 |
| Linear Firm | linear | [Mechvibes](https://github.com/hainguyents13/mechvibes) pack "cherrymx-black-pbt" by Hai Nguyen | CC BY 4.0 |
| Linear Pure | linear | [Freesound #499773](https://freesound.org/people/handygaber/sounds/499773/) by handygaber, sliced by [mechanify](https://github.com/abraraltaf92/mechanify) | CC0 |
| Linear Muted | linear, press only | [Freesound #643559](https://freesound.org/people/el_boss/sounds/643559/) by el_boss, sliced by [mechanify](https://github.com/abraraltaf92/mechanify) | CC0 |
| Clicky Bright | clicky | Synthesized by `tools/synth_pack.py` | AGPL-3.0 |
| Linear Dense | linear, deep | Synthesized by `tools/synth_pack.py` | AGPL-3.0 |
| Clicky Mini | clicky, small case | Synthesized by `tools/synth_pack.py` | AGPL-3.0 |

Each pack folder in `sounds/` keeps its original license file and a `SOURCE.md` with the exact source.
Pack folders and menu names were renamed to neutral names. Original pack names are given here only
to credit the authors; any product names in them belong to their owners.

The three synthesized packs are built from a simple physical model (switch click, keycap and
case resonances, stabilizer rattle) with the Python standard library only. Regenerate them with
`python3 tools/synth_pack.py --out sounds`.

### Add your own pack

1. Put the pack folder in `sounds/`, or in `sounds-local/` to keep it out of git
   (for packs whose license does not allow redistribution). Two formats work:
   - Mechvibes v2: `config.json` with `definition_method: "single"` plus one audio file.
   - Folders `press/` and `release/` with `GENERIC_R0.mp3` … `GENERIC_R4.mp3`, `SPACE.mp3`,
     `ENTER.mp3`, `BACKSPACE.mp3`, and `release/GENERIC.mp3`.
2. Run `./build.sh --install` and restart Klicker.

A broken pack folder is skipped; the other packs still load.

## Checks

```bash
swift run KlickerChecks
```

The checks load every pack, verify the key table, and render audio offline to check loudness,
pitch and playback. They run as a plain executable because Swift Testing macros do not load
reliably with the Command Line Tools alone.

## License

Klicker's code is licensed under the GNU Affero General Public License v3.0 only (AGPL-3.0-only).
See [LICENSE](LICENSE). Sound packs keep their own licenses, listed above.

Copyright © 2026 Kürşad Güneş
