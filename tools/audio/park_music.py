"""Renders the park background music, an original seamless loop.

uv run --no-project --with numpy tools/audio/park_music.py
"""
import subprocess
import sys

import numpy as np

RATE = 32000
BPM = 76
BEATS_PER_BAR = 4
CHORDS = [
    (48, [60, 64, 67, 71]), (45, [57, 60, 64, 67]), (41, [57, 60, 64, 65]), (43, [55, 59, 62, 64]),
    (40, [55, 59, 62, 64]), (45, [57, 60, 64, 67]), (38, [57, 60, 62, 65]), (43, [55, 59, 62, 67]),
    (48, [60, 64, 67, 71]), (43, [59, 62, 64, 67]), (45, [57, 60, 64, 67]), (41, [57, 60, 64, 65]),
    (38, [57, 60, 62, 65]), (40, [55, 59, 62, 64]), (41, [57, 60, 64, 65]), (43, [55, 59, 62, 67]),
]
SCALE = [72, 74, 76, 79, 81, 84, 86, 88]
RHYTHMS = [[0, 1.5, 2], [0, 1, 2.5], [0.5, 1.5, 3], [0, 2], [1, 2, 2.5, 3], []]
SECONDS_PER_BEAT = 60 / BPM
LENGTH = round(len(CHORDS) * BEATS_PER_BAR * SECONDS_PER_BEAT * RATE)


def frequency(note):
    return 440 * 2 ** ((note - 69) / 12)


def add(track, start_s, sound, pan):
    positions = (round(start_s * RATE) + np.arange(len(sound))) % LENGTH
    np.add.at(track[0], positions, sound * np.cos(pan * np.pi / 2))
    np.add.at(track[1], positions, sound * np.sin(pan * np.pi / 2))


def pluck(note, gain):
    time = np.arange(int(2.6 * RATE)) / RATE
    base = frequency(note)
    body = np.sin(2 * np.pi * base * time) * np.exp(-time * 2.6)
    ring = 0.22 * np.sin(2 * np.pi * base * 2.0 * time) * np.exp(-time * 5)
    tine = 0.07 * np.sin(2 * np.pi * base * 5.4 * time) * np.exp(-time * 22)
    return gain * (body + ring + tine) * np.minimum(1, time / 0.004)


def pad(note, seconds, gain):
    time = np.arange(int(seconds * RATE)) / RATE
    voice = sum(np.sin(2 * np.pi * frequency(note) * detune * time) for detune in (0.997, 1.0, 1.003))
    voice += 0.25 * np.sin(2 * np.pi * frequency(note) * 2 * time)
    return gain * voice * np.sin(np.pi * time / seconds) ** 0.8


def bass(note, seconds, gain):
    time = np.arange(int(seconds * RATE)) / RATE
    envelope = np.minimum(1, time / 0.03) * np.exp(-time * 0.9) * np.minimum(1, (seconds - time) / 0.1)
    return gain * envelope * (np.sin(2 * np.pi * frequency(note) * time) + 0.3 * np.sin(4 * np.pi * frequency(note) * time))


def reverb(track, random):
    time = np.arange(int(2.4 * RATE)) / RATE
    wet = []
    for channel in track:
        impulse = random.normal(size=len(time)) * np.exp(-time * 2.8)
        impulse = np.convolve(impulse, np.ones(12) / 12, mode="same")
        impulse /= np.sqrt(np.sum(impulse ** 2))
        wet.append(np.fft.irfft(np.fft.rfft(channel) * np.fft.rfft(impulse, LENGTH), LENGTH))
    return track + 0.3 * np.array(wet)


def compose():
    random = np.random.default_rng(12)
    track = np.zeros((2, LENGTH))
    bar_seconds = BEATS_PER_BAR * SECONDS_PER_BEAT
    step = 3
    for bar, (root, chord) in enumerate(CHORDS):
        start = bar * bar_seconds
        add(track, start, bass(root, bar_seconds, 0.2), 0.5)
        for index, note in enumerate(chord):
            add(track, start - 0.4, pad(note, bar_seconds + 0.8, 0.022), 0.25 + 0.17 * index)
        for beat, index in ((0, 0), (1, 2), (2, 1), (3, 3)):
            add(track, start + beat * SECONDS_PER_BEAT, pluck(chord[index], 0.1 + random.uniform(0, 0.02)), 0.35)
        for beat in RHYTHMS[random.integers(len(RHYTHMS))]:
            step = int(np.clip(step + random.integers(-2, 3), 0, len(SCALE) - 1))
            add(track, start + beat * SECONDS_PER_BEAT, pluck(SCALE[step], 0.15 + random.uniform(0, 0.03)), 0.62)
    mixed = reverb(track, random)
    return 0.6 * mixed / np.max(np.abs(mixed))


def main():
    target = sys.argv[1] if len(sys.argv) > 1 else "assets/audio/park_music.ogg"
    samples = (compose().T * 32767).astype("<i2").tobytes()
    encode = ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "2", target]
    subprocess.run(encode, input=samples, check=True)


if __name__ == "__main__":
    main()
