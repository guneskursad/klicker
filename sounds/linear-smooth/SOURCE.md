# NovelKeys Cream — Source & Provenance

- **Pack slug:** `nk-cream`
- **Switch type:** NovelKeys Cream (POM linear mechanical switch — signature "creamy" / marbly linear clack)
- **Format:** Multi-file MP3 (`press/` 8 files: `BACKSPACE.mp3`, `ENTER.mp3`, `SPACE.mp3`, `GENERIC_R0.mp3`–`GENERIC_R4.mp3`; `release/` 4 files: `BACKSPACE.mp3`, `ENTER.mp3`, `SPACE.mp3`, `GENERIC.mp3`; 44.1 kHz mono, 128 kbps, 12 files total, ~52 KB on disk). No Mechvibes `config.json` in upstream repo.
- **Source URL:** https://github.com/tplai/kbsim/tree/master/src/assets/audio/cream
- **Raw download URLs:**
  - `https://raw.githubusercontent.com/tplai/kbsim/master/src/assets/audio/cream/press/{BACKSPACE,ENTER,GENERIC_R0,GENERIC_R1,GENERIC_R2,GENERIC_R3,GENERIC_R4,SPACE}.mp3`
  - `https://raw.githubusercontent.com/tplai/kbsim/master/src/assets/audio/cream/release/{BACKSPACE,ENTER,GENERIC,SPACE}.mp3`
  - `https://raw.githubusercontent.com/tplai/kbsim/master/LICENSE.md`
- **Repository:** https://github.com/tplai/kbsim
- **License:** `LICENSE.md` — **MIT License**, Copyright (c) Thomas Lai.

## Why Chosen (Popularity Evidence)

1. **"Creamy" linear demand:** Creamy linear profiles dominate the [Mechvibes all-time realistic keyboard leaderboard](https://mechvibes.com/leaderboard/sound-packs?period=all&type=keyboard&category=realistic) as of 2026-12-13 (e.g., #1 `WOB Rainy 75 PRO` with **10,114 downloads** in Mechvibes's 141-pack "Creamy keyboard sounds" collection, #9 `Epomaker Creamy Jade` with **1,821 downloads**, #10 `Creamy thingy` with **1,584 downloads**, #12 `Zoom TKL morandi` with **1,516 downloads**). NovelKeys Cream is the iconic switch behind the "creamy" linear category and is listed first in `tplai/kbsim`'s README.
2. **Wide open-source GitHub reuse & clean MIT license:** Unlike top mechvibes.com community uploads (which are YouTube rips hosted outside GitHub without clear audio licenses), `tplai/kbsim`'s `cream` pack has an explicit MIT `LICENSE.md` and direct raw GitHub URLs. Upstream [`tplai/kbsim`](https://github.com/tplai/kbsim) has **256 GitHub stars** (verified 2026-12-13), and this exact audio set is redistributed in:
   - [`nathan-fiscaletti/keyboardsounds`](https://github.com/nathan-fiscaletti/keyboardsounds) — **161 GitHub stars** (`nk-cream`)
   - [`YugBhanushali/keyBeats`](https://github.com/YugBhanushali/keyBeats) — **50 GitHub stars** (`cream`)
   - [`devalade/klacky`](https://github.com/devalade/klacky) and [`viaansharma57-png/KeySounds`](https://github.com/viaansharma57-png/KeySounds) (`cream-travel`)
   - Combined verified GitHub stars across upstream + primary downstream redistributors: **467+ stars**.
3. **Distinct modifier & row samples:** Provides separate press and release recordings for `SPACE`, `ENTER`, and `BACKSPACE`, plus 5 distinct row-based press samples (`GENERIC_R0` through `GENERIC_R4`).
