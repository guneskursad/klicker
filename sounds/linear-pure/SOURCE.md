# Source Information

- **Source URL:** https://github.com/abraraltaf92/mechanify/tree/main/Resources/Profiles/Cherry%20MX%20Red
- **Upstream Recording URL:** https://freesound.org/people/handygaber/sounds/499773/
- **Author:** `handygaber` (original Freesound recording); sliced into per-keystroke WAV clips by Abrar Altaf Lone (Mechanify)
- **Exact License:** CC0 1.0 Universal (https://creativecommons.org/publicdomain/zero/1.0/), verified directly on the Freesound page `499773` and confirmed in `abraraltaf92/mechanify/LICENSE` and `README.md`.
- **Fits Role:** **Role 2** (linear red switch — high-resolution lossless alpha press/release pool).

## What Is Recorded

- Typing on a **Corsair K95** mechanical keyboard with **Cherry MX Red** linear switches.
- 48 separate lossless WAV clips:
  - `down/press-01.wav` through `down/press-32.wav` (32 distinct key-down presses)
  - `up/release-01.wav` through `up/release-16.wav` (16 distinct key-up releases)
- Does not isolate labeled Space/Enter/Backspace keys (clips are extracted from continuous typing).

## Quality Notes

- **Format:** Uncompressed WAV (`pcm_s24le`), **96 kHz**, 24-bit, mono (1.6 MB total across 48 files; ~0.075 s per clip).
- **Measured Levels (`ffmpeg astats`, `press-01.wav`):** Peak `-3.48 dB`, RMS `-25.22 dB`, dynamic range `121.9 dB`, zero clipping, tightly trimmed leading transient.
- **Acoustic Character:** Clean, high-sample-rate linear switch hits captured at 96 kHz/24-bit, giving ample headroom for low-pass / EQ shaping toward a deeper Role 2 board profile without aliasing artifacts.
