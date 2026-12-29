"""Shared building blocks for the game sounds: seamless noise, events and reverb."""
import subprocess

import numpy as np

RATE = 44100


class Loop:
    """A stereo track whose end joins its beginning."""

    def __init__(self, seconds, seed):
        self.length = int(seconds * RATE)
        self.seconds = seconds
        self.random = np.random.default_rng(seed)
        self.track = np.zeros((2, self.length))
        self.frequencies = np.fft.rfftfreq(self.length, 1 / RATE)

    def spectrum(self, curve):
        points = np.log2([hertz for hertz, _ in curve])
        decibels = np.interp(np.log2(np.maximum(self.frequencies, 1)), points, [level for _, level in curve])
        gains = 10 ** (decibels / 20)
        gains[0] = 0
        return gains

    def noise(self, curve, width=0.7):
        gains = self.spectrum(curve)
        shared, left, right = (self._spectral_noise(gains) for _ in range(3))
        pair = np.array([shared * (1 - width) + left * width, shared * (1 - width) + right * width])
        return pair / np.sqrt(np.mean(pair ** 2))

    def _spectral_noise(self, gains):
        bins = self.random.normal(size=len(gains)) + 1j * self.random.normal(size=len(gains))
        return np.fft.irfft(bins * gains, self.length)

    def drift(self, period_s, low=0.0, high=1.0):
        cutoff = 1 / period_s
        gains = np.exp(-(self.frequencies / cutoff) ** 2)
        gains[0] = 0
        wave = self._spectral_noise(gains)
        shaped = 0.5 + 0.5 * np.tanh(wave / np.std(wave))
        return low + (high - low) * shaped

    def filtered(self, sound, curve):
        gains = self.spectrum(curve)
        return np.array([np.fft.irfft(np.fft.rfft(channel) * gains, self.length) for channel in sound])

    def empty(self):
        return np.zeros((2, self.length))

    def place(self, target, start_s, sound, pan=0.5):
        positions = (int(start_s * RATE) + np.arange(len(sound))) % self.length
        target[0][positions] += sound * np.cos(pan * np.pi / 2)
        target[1][positions] += sound * np.sin(pan * np.pi / 2)

    def moments(self, per_second):
        return self.random.uniform(0, self.seconds, int(per_second * self.seconds))

    def reverb(self, sound, seconds, brightness_hz, wet):
        impulse = room(self.random, seconds, brightness_hz)
        out = [np.fft.irfft(np.fft.rfft(channel) * np.fft.rfft(tail, self.length), self.length)
               for channel, tail in zip(sound, impulse)]
        return (1 - wet) * sound + wet * np.array(out)

    def add(self, sound, level_db):
        self.track += sound * 10 ** (level_db / 20)


    def level_for_phones(self, target_db, loudest_db):
        """Sets the volume by what a phone speaker can play, so deep sounds do not end up silent."""
        self.track = self.filtered(self.track, [(20, -30), (50, -9), (130, 0), (20000, 0)])
        audible = self.filtered(self.track, [(100, -30), (300, -3), (500, 0), (20000, 0)])
        gain_db = min(target_db - decibels(audible), loudest_db - decibels(self.track))
        self.track *= 10 ** (gain_db / 20)


def decibels(sound):
    return 20 * np.log10(np.sqrt(np.mean(sound ** 2)))


def room(random, seconds, brightness_hz):
    time = clock(seconds)
    tails = []
    for _ in range(2):
        tail = random.normal(size=len(time)) * np.exp(-time * 6.9 / seconds) * np.minimum(1, time / 0.012)
        bins = np.fft.rfft(tail)
        frequencies = np.fft.rfftfreq(len(tail), 1 / RATE)
        tail = np.fft.irfft(bins / (1 + (frequencies / brightness_hz) ** 2), len(tail))
        tails.append(tail / np.sqrt(np.sum(tail ** 2)))
    return tails


def clock(seconds):
    return np.arange(int(seconds * RATE)) / RATE


def ease(time, attack_s, release_s):
    end = time[-1]
    rise = np.clip(time / attack_s, 0, 1)
    fall = np.clip((end - time) / release_s, 0, 1)
    return np.sin(rise * np.pi / 2) ** 2 * np.sin(fall * np.pi / 2) ** 2


def ring(partials, seconds, attack_s=0.002):
    """Sum of decaying partials: (hertz, level, seconds to fade 60 dB)."""
    time = clock(seconds)
    sound = sum(level * np.sin(2 * np.pi * hertz * time) * np.exp(-6.9 * time / fade) for hertz, level, fade in partials)
    return sound * ease(time, attack_s, 0.03)


def glide(hertz_curve):
    return np.sin(2 * np.pi * np.cumsum(hertz_curve) / RATE)


def save(track, path, quality, peak=0.89):
    loudest = np.max(np.abs(track))
    if loudest > peak:
        track = peak * np.tanh(track / peak)
    samples = (track.T * 32767).astype("<i2").tobytes()
    encode = ["ffmpeg", "-y", "-loglevel", "error", "-f", "s16le", "-ar", str(RATE), "-ac", str(len(track)), "-i", "-",
              "-c:a", "libvorbis", "-q:a", str(quality), str(path)]
    subprocess.run(encode, input=samples, check=True)
