# Source Information

- **Source URL:** https://github.com/hainguyents13/mechvibes/tree/main/soundpacks/keyboard/cherrymx-black-pbt
- **License URL:** https://github.com/hainguyents13/mechvibes/blob/main/soundpacks/LICENSE (CC BY 4.0: https://creativecommons.org/licenses/by/4.0/)
- **Author:** Hai Nguyen (Mechvibes maintainer)
- **Exact License:** Creative Commons Attribution 4.0 International (CC BY 4.0), verified directly in `soundpacks/LICENSE` and `CREDITS.md` of `hainguyents13/mechvibes`.
- **Required Attribution:** `Keyboard sounds from Mechvibes (https://mechvibes.com)`
- **Fits Role:** **Role 2** (heavy linear switch with deeper PBT sound profile).

## What Is Recorded

- Full 104-key mechanical keyboard with **Cherry MX Black** heavy linear switches (60 cN actuation) and **PBT** keycaps.
- Single continuous Ogg Vorbis recording (`sound.ogg`, 40.76 s) accompanied by `config.json` defining millisecond `[start, end]` slices for **104 individual keys**, each with both key-down and key-up segments.
- Includes dedicated recordings of stabilized keys: `Space`, `Enter`, `Backspace`, `ShiftLeft`, `ShiftRight`, `Tab`, `CapsLock`, and `NumpadEnter`.

## Quality Notes

- **Format:** Ogg Vorbis, 44.1 kHz, stereo, ~500 kbps (1.9 MB).
- **Measured Levels (`ffmpeg astats`):** Noise floor `-71.3 dB`, RMS `-33.3 dB`, peak `+0.05 dB` (minor inter-sample Vorbis decode overshoot; apply `-1 dB` headroom when slicing/exporting).
- **Acoustic Character:** Heavier linear keystroke with lower-pitched PBT bottom-out than Cherry MX Red ABS. Note that it is a standard tray/plate board rather than a foam-damped gasket mount; for a heavily damped thocky board, pair or compare with the modded Epomaker SK71 listed under manual Freesound downloads in `REPORT.md`.
