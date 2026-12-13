#!/usr/bin/env python3
"""Synthesize three original Mechvibes v2 keyboard sound sprites."""

import argparse
import json
import math
import random
import struct
import wave
from dataclasses import dataclass
from pathlib import Path


RATE = 44_100
GAP_MS = 50
PEAK = 10 ** (-3 / 20)
REFERENCE = Path(__file__).resolve().parents[1] / "sounds/clicky-classic/config.json"
STABILIZED = {"Space", "Enter", "NumpadEnter", "Backspace", "ShiftLeft", "ShiftRight"}
ROWS = (("QWERTYUIOP", 1.025), ("ASDFGHJKL", 1.0), ("ZXCVBNM", 0.975))


@dataclass(frozen=True)
class Pack:
    slug: str
    name: str
    seed: int
    # Each resonant mode specifies frequency in Hz, T60 in ms, and relative gain.
    case: tuple
    cap: tuple
    switch_hz: int
    switch_gain: float
    click_hz: int
    click_gain: float
    ping_gain: float
    release_db: float


PACKS = (
    Pack(
        "clicky-bright", "Clicky Bright", 1731,
        case=((355, 32, 0.34), (615, 29, 0.25), (865, 23, 0.14)),
        cap=((1790, 22, 0.28), (2710, 16, 0.21), (3630, 12, 0.13)),
        switch_hz=2150, switch_gain=0.27, click_hz=3850, click_gain=0.95,
        ping_gain=0.009, release_db=-8,
    ),
    Pack(
        "linear-dense", "Linear Dense", 2843,
        case=((238, 42, 0.64), (389, 33, 0.39), (638, 24, 0.16)),
        cap=((1530, 16, 0.13), (2180, 11, 0.07), (2820, 10, 0.025)),
        switch_hz=1150, switch_gain=0.14, click_hz=0, click_gain=0,
        ping_gain=0, release_db=-10,
    ),
    Pack(
        "clicky-mini", "Clicky Mini", 3959,
        case=((665, 47, 0.42), (880, 50, 0.34), (1100, 37, 0.20)),
        cap=((1920, 23, 0.24), (2810, 17, 0.19), (3420, 12, 0.10)),
        switch_hz=2350, switch_gain=0.24, click_hz=4300, click_gain=0.75,
        ping_gain=0.035, release_db=-7,
    ),
)


def frames(ms):
    return round(ms * RATE / 1000)


def ring(clip, at_ms, hz, decay_ms, gain):
    """A short impulse excites a damped mode with the given time to -60 dB."""
    start = frames(at_ms)
    angle = math.tau * hz / RATE
    damping = 0.001 ** (1 / frames(decay_ms))
    for offset in range(min(len(clip) - start, frames(decay_ms * 1.5))):
        clip[start + offset] += gain * math.sin(angle * offset)
        gain *= damping


def burst(clip, rng, at_ms, duration_ms, hz, gain, q=0.85):
    """Feed white noise through a constant-peak-gain band-pass biquad."""
    angle = math.tau * hz / RATE
    alpha = math.sin(angle) / (2 * q)
    b0 = alpha / (1 + alpha)
    a1 = -2 * math.cos(angle) / (1 + alpha)
    a2 = (1 - alpha) / (1 + alpha)
    delay1 = delay2 = 0.0
    start, count = frames(at_ms), frames(duration_ms)
    for offset in range(count):
        sample = rng.uniform(-1, 1)
        filtered = b0 * sample + delay1
        delay1, delay2 = -a1 * filtered + delay2, -b0 * sample - a2 * filtered
        envelope = (1 - offset / count) ** 2
        clip[start + offset] += gain * envelope * filtered


def vary_modes(rng, modes, pitch):
    return [
        (hz * pitch * rng.uniform(0.92, 1.08), decay, gain * rng.uniform(0.82, 1.18))
        for hz, decay, gain in modes
    ]


def make_clip(pack, rng, stabilized, release, case, cap, switch_hz, click_hz, ping_hz):
    duration = (120 if release else 140) if stabilized else (70 if release else 80)
    clip = [0.0] * frames(duration)
    impact = rng.uniform(4.4, 5.5)
    if pack.click_gain and not release:
        impact += 1.7

    # The switch travels first, then the click jacket snaps, then the cap hits its stop.
    burst(clip, rng, 0.55, 2.2, switch_hz, pack.switch_gain * (0.52 if release else 1))
    if pack.click_gain:
        snap = impact - (1.2 if release else 2.7)
        click = pack.click_gain * (0.27 if release else 1)
        burst(clip, rng, snap, 1.35, click_hz, click, q=1.35)
        ring(clip, snap, click_hz, 1.8, click * 0.44)

    # Top-out couples less energy into the case and more into the keycap.
    for hz, decay, gain in case:
        ring(clip, impact, hz, decay * (0.76 if release else 1), gain * (0.30 if release else 1))
    for hz, decay, gain in cap:
        ring(clip, impact, hz * (1.10 if release else 1), decay, gain * (0.55 if release else 1))
    burst(clip, rng, impact, 2.6, switch_hz, pack.switch_gain * (0.38 if release else 0.65))
    if stabilized:
        for delay in (1.7, 3.8, 6.2):
            rattle_at = impact + delay + rng.uniform(-0.35, 0.35)
            burst(clip, rng, rattle_at, 1.8, switch_hz * 0.8, 0.052 if release else 0.10)
    if pack.ping_gain:
        ring(clip, impact + 1, ping_hz, 79, pack.ping_gain * (0.48 if release else 1))

    # Taper both edges before adjusting clip RMS.
    fade_in, fade_out = frames(1), frames(5)
    for i in range(fade_in):
        clip[i] *= i / fade_in
    for i in range(fade_out):
        clip[-1 - i] *= i / fade_out
    return clip, duration


def make_key(pack, rng, key):
    stabilized = key in STABILIZED
    pitch = next((scale for letters, scale in ROWS if key.startswith("Key") and key[-1] in letters), 1.0)
    if stabilized:
        pitch *= 0.84 if key == "Space" else 1.0
        case_modes = ((166, 115, 0.58), (277, 91, 0.31), (432, 68, 0.17))
        # Carry some of each board's character into the deeper stabilized modes.
        case_modes += ((pack.case[0][0], 45, pack.case[0][2] * 0.20),)
    else:
        case_modes = pack.case
    case = vary_modes(rng, case_modes, pitch)
    cap = vary_modes(rng, pack.cap, pitch * (0.89 if stabilized else 1))
    switch_hz = pack.switch_hz * pitch * rng.uniform(0.92, 1.08)
    click_hz = pack.click_hz * pitch * rng.uniform(0.92, 1.08)
    ping_hz = 6100 * rng.uniform(0.92, 1.08)
    press_db = rng.uniform(-0.9, 0.9) + (2.5 if stabilized else 0)
    for release in (False, True):
        clip, duration = make_clip(pack, rng, stabilized, release, case, cap, switch_hz, click_hz, ping_hz)
        rms = math.sqrt(sum(sample * sample for sample in clip) / len(clip))
        db = press_db + (pack.release_db if release else 0)
        gain = 10 ** (db / 20) / rms
        yield [sample * gain for sample in clip], duration


def source_text(pack):
    def mode_list(modes):
        return ", ".join(f"{hz} Hz / {decay} ms / {gain:g}" for hz, decay, gain in modes)

    click = f"{pack.click_hz} Hz, gain {pack.click_gain:g}" if pack.click_gain else "none"
    return f"""# {pack.name}

Generated procedurally by tools/synth_pack.py, part of Klicker, AGPL-3.0.

- Random seed {pack.seed}. Per-key mode frequencies vary by ±8% around their row-adjusted values.
- Case modes (frequency / time to −60 dB / relative gain) — {mode_list(pack.case)}.
- Keycap modes (same units) — {mode_list(pack.cap)}.
- Switch noise centered at {pack.switch_hz} Hz, gain {pack.switch_gain:g}. Click jacket — {click}.
- Ping centered at 6100 Hz, relative gain {pack.ping_gain:g}. Release is {abs(pack.release_db):g} dB below press in RMS.
- Stabilized keys add deeper modes, decays up to 115 ms, and three small rattles. Their target RMS is 2.5 dB higher.
- 44.1 kHz mono PCM, 16-bit, with 50 ms of silence between clips and a −3 dBFS sprite peak.
"""


def write_pack(out, pack, keys):
    rng = random.Random(pack.seed)
    clips, definitions = [], {}
    offset = 0
    for key in keys:
        timing = []
        for clip, duration in make_key(pack, rng, key):
            clips.append(clip)
            timing.append([offset, offset + duration])
            offset += duration + GAP_MS
        definitions[key] = {"timing": timing}

    # One peak adjustment per sprite preserves the relative clip levels.
    maximum = max(abs(sample) for clip in clips for sample in clip)
    scale = PEAK * 32767 / maximum
    silence = bytes(frames(GAP_MS) * 2)
    folder = out / pack.slug
    folder.mkdir(parents=True, exist_ok=True)
    with wave.open(str(folder / "sound.wav"), "wb") as wav:
        wav.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        for index, clip in enumerate(clips):
            if index:
                wav.writeframesraw(silence)
            wav.writeframesraw(struct.pack(f"<{len(clip)}h", *(round(sample * scale) for sample in clip)))

    config = {
        "audio_file": "sound.wav",
        "config_version": "2",
        "definition_method": "single",
        "name": pack.name,
        "definitions": definitions,
    }
    (folder / "config.json").write_text(json.dumps(config, indent=2) + "\n", encoding="utf-8")
    (folder / "SOURCE.md").write_text(source_text(pack), encoding="utf-8")
    print(f"{pack.slug}: {len(definitions)} keys, {len(clips)} clips")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--out", type=Path, required=True, help="output directory for the three packs")
    args = parser.parse_args()
    keys = json.loads(REFERENCE.read_text(encoding="utf-8"))["definitions"]
    for pack in PACKS:
        write_pack(args.out, pack, keys)


if __name__ == "__main__":
    main()
