# Source: kbsim-gateron-red-ink

- **Source URL:** https://github.com/tplai/kbsim/tree/master/src/assets/audio/redink
- **Repository:** `tplai/kbsim` (https://github.com/tplai/kbsim)
- **License:** MIT — see [`LICENSE.md`](./LICENSE.md) (Copyright (c) Thomas Lai; downloaded from https://raw.githubusercontent.com/tplai/kbsim/master/LICENSE.md)
- **Switch:** Gateron Red Ink (Linear)
- **Keyboard model:** not verified (switch-focused recording; exact board/keycaps not stated in repository)

## Quality Criteria Checklist

- **Per-key or multi-sample recordings:** Partial — 5 row-pitched letter press variations (`press/GENERIC_R0.mp3` through `press/GENERIC_R4.mp3`), 1 generic letter release (`release/GENERIC.mp3`). Not 26 distinct per-letter recordings, but 5 variations avoid flat single-sample repetition.
- **Separate stabilized keys:** Yes (Space, Enter, Backspace); Shift not separate. Distinct press and release recordings exist for `SPACE.mp3`, `ENTER.mp3`, and `BACKSPACE.mp3`. Measured press levels: `SPACE.mp3` (-31.3 dB mean, -7.6 dB peak) and `BACKSPACE.mp3` (-32.1 dB mean, -8.7 dB peak) are 2.9–3.9 dB louder than letter keys; `ENTER.mp3` has a longer decay (116 ms vs 92 ms).
- **Separate press and release sounds:** Yes — 8 press files (`press/`) and 4 release files (`release/`). Release samples sit 7–15 dB quieter than press (`release/GENERIC.mp3` -42.4 dB vs press -35.0 dB), matching real upstroke dynamics.
- **Low background noise:** Yes — tail (last 25 ms) RMS measured at -68.5 dB (`press/GENERIC_R0.mp3`), -91.0 dB (`press/ENTER.mp3`), -61.9 dB (`release/GENERIC.mp3`), -50.6 dB (`press/SPACE.mp3`).
- **44.1 kHz or higher:** Yes — verified with `ffprobe` on all 12 files: MP3, 44,100 Hz, 1 channel (mono), 128 kbps.
- **Loudness consistency (extra verification):** Excellent — `GENERIC_R0` to `GENERIC_R4` mean RMS spans only **0.6 dB** (-35.3 to -34.7 dB); peak spans **0.7 dB** (-10.8 to -10.1 dB).

## Popularity Evidence

- Canonical upstream repository `tplai/kbsim` has **256 GitHub stars** (https://github.com/tplai/kbsim).
- Redistributed as a core switch pack across major open-source keyboard sound apps:
  - `kamillobinski/thock` (**1.1k GitHub stars**, https://github.com/kamillobinski/thock) via `kamillobinski/thock-soundpacks` (`keyboard/gateron/tplai/ink_red`)
  - `nathan-fiscaletti/keyboardsounds` (**161 GitHub stars**, https://github.com/nathan-fiscaletti/keyboardsounds)
  - `keyboard-sounds/keyboardsounds-pro` (**113 GitHub stars**, https://github.com/keyboard-sounds/keyboardsounds-pro)
  - `burakodabas/mechanic-keyboard-sounds` (https://github.com/burakodabas/mechanic-keyboard-sounds)
