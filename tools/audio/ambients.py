"""Renders the background sounds for focus and meditation as seamless stereo loops.

uv run --no-project --with numpy --with scipy tools/audio/ambients.py [id ...]
"""
import sys
from pathlib import Path

import numpy as np
from scipy.signal import lfilter

from sound_kit import RATE, Loop, clock, ease, glide, ring, save

TARGET = Path(__file__).parents[2] / "assets/audio/ambient"
LOOP_S = 48
AUDIBLE_DB = -27
LOUDEST_DB = -19
QUALITY = 3


def droplets(loop, per_second, low_hz, high_hz, fade_s, spread=0.8):
    layer = loop.empty()
    for start in loop.moments(per_second):
        hertz = np.exp(loop.random.uniform(np.log(low_hz), np.log(high_hz)))
        fade = fade_s * loop.random.uniform(0.5, 1.6)
        time = clock(fade * 1.2)
        tone = glide(hertz * (1 + loop.random.uniform(0.05, 0.35) * time / time[-1]))
        level = min(4.0, loop.random.lognormal(-0.6, 0.8))
        loop.place(layer, start, level * tone * np.exp(-6.9 * time / fade) * ease(time, 0.0008, 0.002), loop.random.uniform(0.5 - spread / 2, 0.5 + spread / 2))
    return layer / np.sqrt(np.mean(layer ** 2))


def rain_bed(loop):
    return loop.noise([(30, -30), (120, -12), (400, -6), (1500, -6), (4000, -11), (9000, -22), (18000, -45)], 0.85)


def rain(loop):
    loop.add(rain_bed(loop) * loop.drift(7, 0.85, 1.1), 0)
    loop.add(droplets(loop, 260, 1400, 5200, 0.012), -10)
    loop.add(loop.reverb(droplets(loop, 9, 420, 1300, 0.07), 0.5, 2500, 0.35), -14)


BIRDS = [
    [(2900, 3500, 0.10), (3500, 3000, 0.12), (3000, 3000, 0.22)],
    [(4100, 3600, 0.07), (4100, 3600, 0.07), (4100, 3600, 0.07), (3400, 3700, 0.16)],
    [(2300, 2250, 0.30), (1900, 1880, 0.38)],
    [(3300, 4200, 0.06), (4200, 3200, 0.09), (3300, 4200, 0.06), (4200, 3100, 0.14)],
]


def bird_note(random, start_hz, end_hz, seconds):
    time = clock(seconds)
    slide = start_hz + (end_hz - start_hz) * (0.5 - 0.5 * np.cos(np.pi * time / seconds))
    vibrato = 1 + 0.008 * np.sin(2 * np.pi * random.uniform(18, 28) * time)
    return (glide(slide * vibrato) + 0.06 * glide(2 * slide * vibrato)) * np.sin(np.pi * time / seconds) ** 1.3


def birdsong(loop, singers):
    layer = loop.empty()
    for singer in range(singers):
        phrase = BIRDS[singer % len(BIRDS)]
        pan, distance, pitch = loop.random.uniform(0.1, 0.9), loop.random.uniform(0.35, 1), loop.random.uniform(0.92, 1.06)
        moment = loop.random.uniform(0, 6)
        while moment < loop.seconds - 2:
            when = moment
            for start_hz, end_hz, seconds in phrase:
                note = bird_note(loop.random, start_hz * pitch, end_hz * pitch, seconds)
                loop.place(layer, when, note * distance * loop.random.uniform(0.7, 1), pan)
                when += seconds + loop.random.uniform(0.04, 0.08)
            moment = when + loop.random.uniform(3.5, 11)
    return loop.reverb(layer, 1.8, 3500, 0.55)


def leaves(loop):
    low = loop.noise([(30, -20), (150, -4), (500, -8), (2000, -26), (12000, -60)], 0.7)
    high = loop.noise([(200, -50), (1200, -14), (3500, -8), (7000, -16), (15000, -45)], 0.9)
    gust = loop.drift(6, 0.35, 0.95)
    return low * (0.6 + 0.6 * gust) + 0.45 * high * gust ** 2


def forest(loop):
    loop.add(leaves(loop), 0)
    song = birdsong(loop, 6)
    loop.add(song / np.max(np.abs(song)), 1)


def brown(loop):
    loop.add(loop.noise([(20, -14), (45, 0), (90, -3), (360, -15), (1440, -28), (5760, -44), (20000, -70)], 0.6), 0)


VOWELS = [(730, 1090, 2440), (530, 1840, 2480), (270, 2290, 3010), (570, 840, 2410), (300, 870, 2240), (640, 1190, 2390)]


def talker(loop):
    """One distant voice: a pitched buzz shaped by moving vowels, with pauses."""
    random = loop.random
    pitch = random.choice([random.uniform(95, 140), random.uniform(170, 230)])
    voice = np.zeros(loop.length)
    moment = random.uniform(0, 2)
    while moment < loop.seconds - 3:
        for _ in range(random.integers(4, 14)):
            seconds = random.uniform(0.11, 0.26)
            time = clock(seconds)
            contour = pitch * random.uniform(0.88, 1.18) * (1 + random.uniform(-0.12, 0.08) * time / seconds)
            phase = np.cumsum(contour) / RATE
            buzz = 2 * (phase % 1) - 1
            buzz += 0.25 * random.normal(size=len(time))
            syllable = np.zeros(len(time))
            for formant, level in zip(VOWELS[random.integers(len(VOWELS))], (1, 0.5, 0.2)):
                radius = np.exp(-np.pi * 90 / RATE)
                syllable += level * lfilter([1 - radius], [1, -2 * radius * np.cos(2 * np.pi * formant / RATE), radius ** 2], buzz)
            start = int(moment * RATE)
            voice[start:start + len(time)] += (syllable * np.sin(np.pi * time / seconds) ** 0.8)[:max(0, loop.length - start)]
            moment += seconds * random.uniform(0.85, 1.15)
            if moment > loop.seconds - 1:
                break
        moment += random.uniform(0.5, 3.5)
    return np.roll(voice / (np.std(voice) + 1e-9), random.integers(loop.length))


def cup(random):
    base = random.uniform(1900, 3100)
    return ring([(base, 1, 0.35), (base * 1.52, 0.5, 0.22), (base * 2.31, 0.3, 0.14), (base * 3.3, 0.12, 0.08)], 0.45, 0.001)


def cafe(loop):
    crowd = loop.empty()
    for _ in range(26):
        loop.place(crowd, 0, talker(loop) * loop.random.uniform(0.3, 1), loop.random.uniform(0.05, 0.95))
    crowd = loop.reverb(crowd, 1.1, 1800, 0.7)
    crowd = loop.filtered(crowd, [(60, -40), (160, -4), (500, 0), (1500, -8), (3500, -22), (9000, -50)])
    loop.add(crowd / np.std(crowd), 0)
    loop.add(loop.noise([(30, -12), (100, 0), (300, -12), (1200, -28), (8000, -55)], 0.5), -9)
    cups = loop.empty()
    for start in loop.moments(0.28):
        pan, level = loop.random.uniform(0.1, 0.9), loop.random.uniform(0.3, 1)
        for tap in range(loop.random.integers(1, 4)):
            loop.place(cups, start + tap * loop.random.uniform(0.09, 0.2), level * cup(loop.random) * 0.8 ** tap, pan)
    loop.add(loop.reverb(cups, 1.0, 3000, 0.6), -3)


def page_turn(random):
    seconds = random.uniform(0.45, 0.8)
    time = clock(seconds)
    paper = random.normal(size=len(time))
    paper = lfilter([1, -0.86], [1, -0.45], paper)
    paper = lfilter([0.5, 0.5], [1], paper)
    flutter = 0.55 + 0.45 * np.interp(time, np.linspace(0, seconds, 28), random.uniform(0, 1, 28))
    swell = np.sin(np.pi * (time / seconds) ** 0.7) ** 2
    return paper * flutter * swell


def pencil(random):
    strokes = [random.normal(size=int(random.uniform(0.06, 0.17) * RATE)) for _ in range(random.integers(5, 14))]
    gaps = [np.zeros(int(random.uniform(0.03, 0.09) * RATE)) for _ in strokes]
    line = np.concatenate([part for stroke, gap in zip(strokes, gaps) for part in (stroke * np.sin(np.linspace(0, np.pi, len(stroke))), gap)])
    return lfilter([0.3, 0, -0.3], [1, -1.2, 0.5], line)


def library(loop):
    loop.add(loop.noise([(25, -8), (70, 0), (200, -9), (700, -22), (3000, -38), (12000, -60)], 0.6), 0)
    desk = loop.empty()
    for start in loop.moments(0.11):
        loop.place(desk, start, 0.35 * page_turn(loop.random) * loop.random.uniform(0.5, 1), loop.random.uniform(0.1, 0.9))
    for start in loop.moments(0.12):
        loop.place(desk, start, 0.16 * pencil(loop.random), loop.random.uniform(0.25, 0.75))
    loop.add(loop.filtered(loop.reverb(desk, 1.6, 2600, 0.5), [(100, -20), (600, 0), (4000, -3), (9000, -18), (18000, -45)]), 13)


def ocean(loop):
    body = loop.noise([(25, -10), (70, 0), (250, -6), (800, -20), (4000, -45)], 0.6)
    wash = loop.noise([(80, -30), (300, -8), (900, -5), (2500, -10), (6000, -22), (16000, -48)], 0.9)
    foam = loop.noise([(500, -50), (2500, -14), (5500, -8), (9000, -14), (18000, -40)], 1.0)
    surge, crest, hiss = np.zeros((3, loop.length))
    time = clock(loop.seconds)
    waves = 5
    for wave in range(waves):
        moment = (wave + loop.random.uniform(-0.13, 0.13)) * loop.seconds / waves
        size = loop.random.uniform(0.7, 1)
        phase = (time - moment + loop.seconds / 2) % loop.seconds - loop.seconds / 2
        surge += size * np.exp(-(phase / 2.6) ** 2)
        crest += size * np.where(phase < 0, np.exp(-(phase / 1.3) ** 2), np.exp(-phase / 2.3))
        late = phase - 0.9
        hiss += size * np.where(late < 0, np.exp(-(late / 0.9) ** 2), np.exp(-late / 3.2))
    loop.add(body * (0.35 + 0.8 * surge), 0)
    loop.add(wash * (0.1 + crest), 0)
    loop.add(foam * hiss, -11)


def stream(loop):
    loop.add(loop.noise([(40, -30), (200, -10), (600, -4), (1500, -8), (4000, -18), (12000, -42)], 0.8) * loop.drift(1.2, 0.8, 1.15), -5)
    loop.add(droplets(loop, 150, 380, 1500, 0.05, 0.9) * loop.drift(0.7, 0.6, 1.3), -3)
    loop.add(droplets(loop, 90, 1300, 3200, 0.022, 0.9), -11)
    loop.add(droplets(loop, 12, 180, 420, 0.1, 0.6), -9)


def snap(random):
    seconds = random.uniform(0.004, 0.03)
    time = clock(seconds)
    hertz = random.uniform(900, 4200)
    click = random.normal(size=len(time)) * np.exp(-time * 7 / seconds)
    return lfilter([1, 0, -1], [1, -1.7 * np.cos(2 * np.pi * hertz / RATE), 0.75], click)


def fireplace(loop):
    flames = loop.noise([(25, -12), (60, 0), (160, -5), (500, -16), (2000, -32), (10000, -55)], 0.5)
    loop.add(flames * loop.drift(0.5, 0.6, 1.2) * loop.drift(5, 0.8, 1.15), 0)
    loop.add(loop.noise([(300, -45), (1500, -16), (4000, -12), (9000, -22), (18000, -45)], 0.8) * loop.drift(2.5) ** 2, -17)
    sparks = loop.empty()
    for start in loop.moments(1.6):
        pan, level = loop.random.uniform(0.3, 0.7), min(2.5, loop.random.lognormal(-0.9, 0.8))
        for _ in range(loop.random.integers(1, 9)):
            loop.place(sparks, start + loop.random.exponential(0.09), level * snap(loop.random) * loop.random.uniform(0.2, 1), pan)
    loop.add(loop.filtered(loop.reverb(sparks, 0.5, 2500, 0.3), [(80, -10), (400, 0), (3000, -3), (8000, -14), (18000, -40)]), -4)


def thunder_roll(random):
    seconds = random.uniform(8, 11)
    time = clock(seconds)
    envelope = np.zeros(len(time))
    for _ in range(9):
        moment = random.exponential(1.7)
        after = np.maximum(time - moment, 0)
        envelope += random.uniform(0.25, 1) * (1 - np.exp(-after / 0.12)) * np.exp(-after / random.uniform(0.5, 1.8))
    rumble = random.normal(size=len(time))
    for cutoff in (110, 160, 320):
        smoothing = 1 - np.exp(-2 * np.pi * cutoff / RATE)
        rumble = lfilter([smoothing], [1, smoothing - 1], rumble)
    return rumble / np.std(rumble) * envelope / envelope.max() * ease(time, 0.1, 2.5)


def thunder(loop):
    loop.add(loop.filtered(rain_bed(loop), [(30, 0), (1000, 0), (4000, -5), (12000, -14)]) * loop.drift(8, 0.8, 1.1), 0)
    loop.add(droplets(loop, 120, 1000, 3600, 0.014), -13)
    sky = loop.empty()
    for index, start in enumerate((4, 19, 35)):
        loop.place(sky, start + loop.random.uniform(0, 2), thunder_roll(loop.random) * (1, 0.55, 0.8)[index], loop.random.uniform(0.3, 0.7))
    loop.add(loop.reverb(sky, 3, 500, 0.4), 6)


def wind(loop):
    gust = loop.drift(5, 0.3, 1)
    loop.add(loop.noise([(20, -20), (60, -6), (150, 0), (400, -8), (1500, -30), (8000, -65)], 0.6) * (0.35 + 0.8 * gust), 0)
    loop.add(loop.noise([(100, -35), (300, -8), (600, 0), (1100, -10), (3000, -32), (9000, -60)], 0.85) * gust ** 2, -5)
    loop.add(loop.noise([(500, -50), (1800, -10), (4000, -8), (8000, -20), (16000, -48)], 0.95) * np.roll(gust, RATE // 3) ** 3, -14)


def cricket_call(random, hertz):
    pulses = random.integers(3, 6)
    time = clock(0.017)
    pulse = np.concatenate([np.sin(2 * np.pi * hertz * time) * np.sin(np.pi * time / 0.017) ** 2, np.zeros(int(0.015 * RATE))])
    return np.concatenate([pulse * level for level in np.linspace(0.6, 1, pulses)])


def night(loop):
    loop.add(loop.noise([(25, -14), (80, 0), (250, -8), (900, -20), (4000, -36), (14000, -60)], 0.7) * loop.drift(7, 0.8, 1.1), 0)
    meadow = loop.empty()
    for _ in range(9):
        hertz, period = loop.random.uniform(3300, 4500), loop.random.uniform(0.55, 1.1)
        pan, level = loop.random.uniform(0.02, 0.98), loop.random.uniform(0.15, 0.8)
        presence = loop.drift(9)
        for moment in np.arange(loop.random.uniform(0, period), loop.seconds - period / 2, period):
            when = moment + loop.random.normal(0, 0.012)
            loop.place(meadow, when, level * presence[int(when * RATE) % loop.length] * cricket_call(loop.random, hertz), pan)
    meadow = loop.reverb(meadow, 1.2, 4000, 0.45)
    loop.add(meadow / np.max(np.abs(meadow)), -3)


def train(loop):
    loop.add(loop.noise([(20, -8), (45, 0), (110, -2), (260, -12), (800, -26), (3000, -44), (12000, -70)], 0.5) * loop.drift(2.5, 0.85, 1.12), 0)
    loop.add(loop.noise([(100, -30), (500, -6), (1200, -8), (3000, -22), (10000, -50)], 0.8) * loop.drift(6, 0.6, 1.1), -14)
    rails = loop.empty()
    bogie_period = loop.seconds / 30
    for bogie in range(30):
        for wheel, level in ((0, 1), (0.16, 0.8), (0.62, 0.55), (0.78, 0.45)):
            hit = ring([(68, 1, 0.22), (117, 0.6, 0.16), (240, 0.3, 0.09), (430, 0.35, 0.08), (690, 0.25, 0.06), (1150, 0.1, 0.035)], 0.3, 0.004)
            loop.place(rails, bogie * bogie_period + wheel + loop.random.normal(0, 0.004), hit * level * loop.random.uniform(0.85, 1.1), 0.5 + 0.08 * (-1) ** bogie)
    loop.add(loop.reverb(rails, 0.4, 1200, 0.35), 12)


def white(loop):
    loop.add(loop.noise([(20, -20), (80, -6), (500, -6), (2000, -9), (6000, -14), (12000, -24), (20000, -45)], 0.8), 0)


AMBIENTS = [rain, forest, brown, cafe, library, ocean, stream, fireplace, thunder, wind, night, train, white]


def main():
    wanted = sys.argv[1:]
    TARGET.mkdir(parents=True, exist_ok=True)
    for seed, render in enumerate(AMBIENTS, 1):
        if wanted and render.__name__ not in wanted:
            continue
        loop = Loop(LOOP_S, seed)
        render(loop)
        loop.level_for_phones(AUDIBLE_DB, LOUDEST_DB)
        save(loop.track, TARGET / f"{render.__name__}.ogg", QUALITY)
        print(render.__name__, flush=True)


if __name__ == "__main__":
    main()
