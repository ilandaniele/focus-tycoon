"""Renders the short game sounds.

uv run --no-project --with numpy tools/audio/effects.py
"""
from pathlib import Path

import numpy as np

from sound_kit import RATE, Loop, clock, ease, glide, ring, save

TARGET = Path(__file__).parents[2] / "assets/audio/sfx"
QUALITY = 5


def kalimba(hertz, seconds=1.4):
    return ring([(hertz, 1, 1.1), (hertz * 2, 0.16, 0.6), (hertz * 5.4, 0.05, 0.12)], seconds, 0.004)


def soft_pad(hertz_curve, seconds):
    time = clock(seconds)
    curve = np.interp(time / seconds, np.linspace(0, 1, len(hertz_curve)), hertz_curve)
    voice = glide(curve * 0.998) + glide(curve * 1.002) + 0.3 * glide(curve * 2) + 0.5 * glide(curve / 2)
    return voice * ease(time, seconds * 0.35, seconds * 0.6)


def bell(loop):
    bowl = [(264, 1, 5), (265.1, 0.7, 5), (716, 0.45, 3.4), (718, 0.3, 3.4), (1340, 0.16, 1.8), (2110, 0.06, 0.9)]
    loop.place(loop.track, 0, ring(bowl, loop.seconds, 0.012))


def pop(loop):
    time = clock(0.16)
    drop = glide(420 + 260 * np.exp(-time * 45)) * np.exp(-time * 32) * ease(time, 0.002, 0.03)
    loop.place(loop.track, 0, drop + 0.25 * np.interp(time, [0, 0.01], [1, 0]) * glide(np.full(len(time), 1250.0)))


def cue_inhale(loop):
    loop.place(loop.track, 0, soft_pad([293.66, 392], 1.1))


def cue_exhale(loop):
    loop.place(loop.track, 0, soft_pad([392, 293.66], 1.1))


def cue_hold(loop):
    loop.place(loop.track, 0, soft_pad([349.23, 349.23], 0.8))


def coin(loop):
    for start, hertz in ((0, 783.99), (0.075, 1174.66)):
        loop.place(loop.track, start, kalimba(hertz, 0.6))


def fanfare(loop):
    for start, hertz, pan in ((0, 392, 0.4), (0.13, 523.25, 0.6), (0.26, 659.25, 0.4), (0.39, 783.99, 0.6), (0.6, 1046.5, 0.5)):
        loop.place(loop.track, start, kalimba(hertz), pan)
    for hertz in (261.63, 392, 523.25):
        loop.place(loop.track, 0.6, 0.2 * soft_pad([hertz, hertz], 1.5))


EFFECTS = {bell: (4.5, 0.25, 0.7), pop: (0.25, 0, 0.5), cue_inhale: (1.4, 0.2, 0.4), cue_exhale: (1.4, 0.2, 0.4),
           cue_hold: (1.1, 0.2, 0.4), coin: (1.0, 0.18, 0.5), fanfare: (2.8, 0.25, 0.7)}


def main():
    TARGET.mkdir(parents=True, exist_ok=True)
    for seed, (render, (seconds, wet, peak)) in enumerate(EFFECTS.items(), 1):
        loop = Loop(seconds, seed)
        render(loop)
        track = echoed(loop, wet) if wet else loop.track
        track *= peak / np.max(np.abs(track))
        save(track, TARGET / f"{render.__name__}.ogg", QUALITY)
        print(render.__name__)


def echoed(loop, wet):
    padded = Loop(loop.seconds * 2, 1)
    padded.track[:, :loop.length] = loop.track
    tail = padded.reverb(padded.track, 1.6, 2500, wet)[:, :loop.length]
    return tail * np.clip((loop.length - np.arange(loop.length)) / (0.25 * RATE), 0, 1)


if __name__ == "__main__":
    main()
