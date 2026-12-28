"""Synthesize river water, the Mandakini bell sailing ambience and island disasters."""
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


def disasters():
    """Low rock impacts, rolling thunder and a broadband eruption plume."""
    source = np.random.default_rng(913)
    t = np.arange(6 * RATE) / RATE
    freq = np.fft.rfftfreq(len(t), 1 / RATE)

    def band(hz, width):
        shape = np.exp(-.5*((freq-hz)/width)**2)
        noise = np.fft.irfft(np.fft.rfft(source.normal(size=t.size))*shape)
        return noise / noise.std()

    def burst(start, decay, attack=.01):
        u = np.maximum(0, t-start)
        return (1-np.exp(-u/attack))*np.exp(-u/decay)

    fade = np.clip((6-t)*5, 0, 1)
    roll = band(74, 25) + .45*band(138, 57)
    stone = band(520, 350) + .6*band(1670, 800)
    crack = sum(burst(i,.12,.003) for i in [.01,.045,.16,.39,.52])
    echo = sum(burst(i,1.25,.08) for i in [0,.23,.5,1.42,1.95])
    save("thunder", (stone*crack + roll*echo*.66)*fade)
    knocks = sum(burst(i,.11,.005) for i in source.uniform(0,5.65,42))
    tremor = .7 + .2*np.sin(14*t) + .1*np.cos(29*t)
    save("quake", (roll*tremor+.33*stone*knocks)*np.minimum(1,t*4)*np.clip(6-t,0,1))
    blast = band(93,40) + .43*band(330,210) + .18*band(1950,1200)
    save("eruption", (blast*(burst(0,1.9)+burst(.3,3.7,.22))+.3*stone*knocks)*fade)


if __name__ == "__main__":
    water()
    bell()
    surf()
    disasters()
