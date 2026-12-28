"""Synthesize river water, the Mandakini bell and sailing ambience."""
import wave
from pathlib import Path

import numpy as np

RATE = 24000
OUT = Path(__file__).resolve().parents[1] / "assets" / "sound"
OUT.mkdir(exist_ok=True)
rng = np.random.default_rng(108)


def save(name, samples):
    with wave.open(str(OUT / (name + ".wav")), "wb") as f:
        f.setparams((1, 2, RATE, 0, "NONE", ""))
        f.writeframes((samples / np.max(np.abs(samples)) * 29800).astype("<i2").tobytes())


def water():
    count = 8 * RATE
    freq = np.fft.rfftfreq(count, 1 / RATE)
    t = np.arange(count) / RATE
    waves = np.zeros(count)
    for i, center in enumerate([115, 420, 1200, 2800]):
        # Periodic noise and periodic modulation join at the loop point.
        shape = np.exp(-.5 * ((freq - center) / (.55 * center)) ** 2)
        band = np.fft.irfft(np.fft.rfft(rng.normal(size=count)) * shape)
        amp = 1 + .13*np.sin(2*np.pi*t*(3+i)/8) + .07*np.sin(2*np.pi*t*(13+i)/8)
        waves += band / band.std() * amp / (1+i*.43)
    for _ in range(720):
        start = rng.integers(count)
        u = t[:RATE//8]
        bubble = np.sin(2*np.pi*rng.uniform(370,1750)*(u+u*u*1.9))
        envelope = np.exp(-u*65)*(1-np.exp(-u*430))
        waves[(start+np.arange(len(u))) % count] += bubble*envelope*rng.uniform(.3,2.6)
    save("stream", waves)


def bell():
    t = np.arange(4 * RATE) / RATE
    tone = np.zeros(len(t))
    for i, ratio in enumerate([1, 1.004, 2.02, 2.69, 3.86, 5.38, 6.77]):
        tone += np.sin(2*np.pi*294*ratio*t)*np.exp(-t*(1.5+.18*i*i))/(1+.5*i)
    save("bell", tone * (1 - np.exp(-t*950)) * np.minimum(1, (4-t)*12))


def surf():
    # Filtered wind and staggered swells. Integer modulation cycles and
    # circular indexing keep both noise envelopes and splashes periodic.
    source = np.random.default_rng(773)
    count = 12 * RATE
    freq = np.fft.rfftfreq(count, 1 / RATE)
    phase = np.arange(count) * 2 * np.pi / count
    waves = np.zeros(count)
    for i, center in enumerate([145, 560, 1850, 4320]):
        spectrum = np.exp(-0.5 * ((freq-center)/(.56*center))**2)
        band = np.fft.irfft(np.fft.rfft(source.normal(size=count))*spectrum)
        pulse = (.5+.5*np.sin(phase*4+.8*np.cos(phase*3)-.23*i))**(i+1)
        waves += band / band.std() * (.28+.84*pulse) / (1+i*.46)
    u = np.arange(RATE//5)/RATE
    for _ in range(160):
        start = source.integers(count)
        f = source.uniform(135, 770)
        splash = np.sin(2*np.pi*f*(u+u*u*.8))*np.exp(-u*39)*(1-np.exp(-u*450))
        waves[(start+np.arange(len(u))) % count] += source.uniform(.45, 2.4)*splash
    save("surf", waves)


if __name__ == "__main__":
    water()
    bell()
    surf()
