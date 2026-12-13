# Source: kbsim-kailh-box-navy

- **Source URL:** https://github.com/tplai/kbsim/tree/master/src/assets/audio/boxnavy
- **Repository:** `tplai/kbsim` (https://github.com/tplai/kbsim)
- **License:** MIT — see [`LICENSE.md`](./LICENSE.md) (Copyright (c) Thomas Lai; downloaded from https://raw.githubusercontent.com/tplai/kbsim/master/LICENSE.md)
- **Switch:** Kailh Box Navy (Clicky — heavy MX-mount clickbar switch; chosen over `kbsim/mxblue` because `kbsim/mxblue` has no separate Space/Enter/Backspace recordings)
- **Keyboard model:** not verified (switch-focused recording; exact board/keycaps not stated in repository)

## Quality Criteria Checklist

- **Per-key or multi-sample recordings:** Partial — 5 row-pitched letter press variations (`press/GENERIC_R0.mp3` through `press/GENERIC_R4.mp3`), 1 generic letter release (`release/GENERIC.mp3`).
- **Separate stabilized keys:** Yes (Space, Enter, Backspace); Shift not separate. Distinct press and release recordings exist for `SPACE.mp3`, `ENTER.mp3`, and `BACKSPACE.mp3`. Note: stabilizer press samples are much louder than letter presses (`SPACE.mp3` -32.3 dB, `ENTER.mp3` -33.8 dB, `BACKSPACE.mp3` -37.5 dB vs letters -44.3 dB) and may benefit from a ~4–6 dB trim in the app.
- **Separate press and release sounds:** Yes — 8 press files (`press/`) and 4 release files (`release/`).
- **Low background noise:** Yes — tail (last 25 ms) RMS measured at -60.5 dB (`press/GENERIC_R0.mp3`), -59.0 dB (`press/SPACE.mp3`), -52.1 dB (`press/ENTER.mp3`), -63.0 dB (`release/GENERIC.mp3`).
- **44.1 kHz or higher:** Yes — verified with `ffprobe` on all 12 files: MP3, 44,100 Hz, 1 channel (mono), 128 kbps.
- **Loudness consistency (extra verification):** Excellent across letters — `GENERIC_R0` to `GENERIC_R4` mean RMS spans only **1.2 dB** (-45.2 to -44.0 dB); peak spans **1.2 dB** (-24.4 to -23.2 dB).

## Popularity Evidence

- Canonical upstream repository `tplai/kbsim` has **256 GitHub stars** (https://github.com/tplai/kbsim).
- Bundled in `kamillobinski/thock-soundpacks` (`keyboard/kailh/tplai/box_navy`) for `kamillobinski/thock` (**1.1k GitHub stars**, https://github.com/kamillobinski/thock), plus `burakodabas/mechanic-keyboard-sounds` and `Rachit315/Mount`.
