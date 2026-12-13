# Source Information

- **Source URL:** https://github.com/hainguyents13/mechvibes/tree/main/soundpacks/keyboard/cherrymx-blue-abs
- **License URL:** https://github.com/hainguyents13/mechvibes/blob/main/soundpacks/LICENSE (CC BY 4.0: https://creativecommons.org/licenses/by/4.0/)
- **Author:** Hai Nguyen (Mechvibes maintainer)
- **Exact License:** Creative Commons Attribution 4.0 International (CC BY 4.0), verified directly in `soundpacks/LICENSE` and `CREDITS.md` of `hainguyents13/mechvibes`.
- **Required Attribution:** `Keyboard sounds from Mechvibes (https://mechvibes.com)`
- **Fits Role:** **Role 3** (clicky blue-style switch on a compact 60% board — brighter, higher-pitched ABS clack); also usable for **Role 1**.

## What Is Recorded

- Full 104-key mechanical keyboard with **Cherry MX Blue** clicky switches and **ABS** keycaps.
- Single continuous Ogg Vorbis recording (`sound.ogg`, 42.81 s) accompanied by `config.json` defining millisecond `[start, end]` slices for **104 individual keys**, each with both key-down and key-up segments.
- Includes dedicated recordings of stabilized keys: `Space`, `Enter`, `Backspace`, `ShiftLeft`, `ShiftRight`, `Tab`, `CapsLock`, and `NumpadEnter`.

## Quality Notes

- **Format:** Ogg Vorbis, 44.1 kHz, stereo, ~500 kbps (2.0 MB).
- **Measured Levels (`ffmpeg astats`):** Noise floor `-72.7 dB`, RMS `-29.0 dB`, peak `+0.12 dB` (minor inter-sample Vorbis decode overshoot; apply `-1 dB` headroom when slicing/exporting).
- **Acoustic Character:** Brighter, sharper plastic top-out/bottom-out from thinner ABS keycaps compared to the PBT set. Note that the recording itself is from a full-size 104-key board rather than a physical 60% case; see `REPORT.md` for native 60% boards (Anne Pro 2, POK3R) on Freesound that require manual login download.
