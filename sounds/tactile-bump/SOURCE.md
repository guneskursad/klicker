# Holy Panda — Source & Provenance

- **Pack slug:** `holy-panda`
- **Switch type:** Holy Panda (tactile mechanical switch — crisp, pronounced tactile pop/clack)
- **Format:** Multi-file MP3 (`press/` 8 files: `BACKSPACE.mp3`, `ENTER.mp3`, `SPACE.mp3`, `GENERIC_R0.mp3`–`GENERIC_R4.mp3`; `release/` 4 files: `BACKSPACE.mp3`, `ENTER.mp3`, `SPACE.mp3`, `GENERIC.mp3`; 44.1 kHz mono, 128 kbps, 12 files total, ~56 KB on disk). No Mechvibes `config.json` in upstream repo.
- **Source URL:** https://github.com/tplai/kbsim/tree/master/src/assets/audio/holypanda
- **Raw download URLs:**
  - `https://raw.githubusercontent.com/tplai/kbsim/master/src/assets/audio/holypanda/press/{BACKSPACE,ENTER,GENERIC_R0,GENERIC_R1,GENERIC_R2,GENERIC_R3,GENERIC_R4,SPACE}.mp3`
  - `https://raw.githubusercontent.com/tplai/kbsim/master/src/assets/audio/holypanda/release/{BACKSPACE,ENTER,GENERIC,SPACE}.mp3`
  - `https://raw.githubusercontent.com/tplai/kbsim/master/LICENSE.md`
- **Repository:** https://github.com/tplai/kbsim
- **License:** `LICENSE.md` — **MIT License**, Copyright (c) Thomas Lai.

## Why Chosen (Popularity Evidence)

1. **Tactile community favorite:** Holy Panda is one of the most frequently recommended tactile switch sound profiles across r/MechanicalKeyboards and the Mechvibes community (multiple dedicated community uploads on [mechvibes.com/sound-packs](https://mechvibes.com/sound-packs); exact Reddit thread vote totals: not verified).
2. **Wide open-source GitHub reuse:** Canonical upstream repo [`tplai/kbsim`](https://github.com/tplai/kbsim) has **256 GitHub stars** (verified 2026-12-13), and this exact MIT-licensed Holy Panda audio set is directly redistributed by downstream open-source keyboard sound apps including:
   - [`nathan-fiscaletti/keyboardsounds`](https://github.com/nathan-fiscaletti/keyboardsounds) — **161 GitHub stars** (bundles as `holy-panda`)
   - [`YugBhanushali/keyBeats`](https://github.com/YugBhanushali/keyBeats) — **50 GitHub stars** (macOS app bundling `kbsim` `holypanda`)
   - [`devalade/klacky`](https://github.com/devalade/klacky) and [`viaansharma57-png/KeySounds`](https://github.com/viaansharma57-png/KeySounds) (repackaged into Mechvibes format)
   - Combined verified GitHub stars across upstream + primary downstream redistributors: **467+ stars**.
3. **Distinct modifier & row samples:** Provides separate press and release recordings for `SPACE`, `ENTER`, and `BACKSPACE`, plus 5 distinct row-based press samples (`GENERIC_R0` through `GENERIC_R4`).
