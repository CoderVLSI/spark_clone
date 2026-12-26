"""Render a quiet original drone and a rising series of bell partials."""
from pathlib import Path
import numpy as np
import wave

rate = 24000
t = np.arange(0, 64 * rate) / rate
tau = np.pi * 2
stereo = []
for pan in [-1, 1]:
    drone = np.zeros_like(t)
    for j, pitch in enumerate([73.416, 110, 146.832, 220, 293.664, 440]):
        tremolo = 0.68 + 0.26*np.sin(0.24*t+j*1.7+pan*.35)
        drone += .048*tremolo*np.sin(tau*t*(pitch+pan*.04)+.36*np.sin(.45*t+j))/(1+j*.38)
    for start, root in [(1, 587.33),(8,440),(16,659.25),(21,880),(25,587.33),(35,293.66),(41,440),(52,587.33)]:
        u = np.maximum(t-start,0)
        for j, ratio in enumerate([1,2.002,2.985,4.2,5.43]):
            envelope = (1-np.exp(-u*25))*np.exp(-u*(.42+.25*j))
            drone += .032*np.sin(tau*u*(ratio*root+pan*.11))*envelope/(j+1)
    stereo.append(drone*np.clip(t/4,0,1)*np.clip((64-t)/3,0,1))
with wave.open(str(Path(__file__).with_name('dawn.wav')), 'wb') as f:
    f.setparams((2,2,rate,len(t),'NONE','NONE'))
    f.writeframes((np.stack(stereo,axis=1)*32767).astype('<i2').tobytes())
