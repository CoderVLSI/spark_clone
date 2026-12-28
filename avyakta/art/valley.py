"""Blender 4.3 • carved mountain sanctuary and cedar forest kit."""
from pathlib import Path
from math import cos, sin, pi, tau
import sys
sys.path.insert(0, str(Path(__file__).parent))
from build import (v, face, save, tower, box, orb, tube, finial, gold, amber,
                   sun, sand, red, deep, aqua, rng, r)
bark, teak, ochre, scarlet, stone = '382a2d','714436','da9549','c5391e','78605a'


def cedar():
    tube([(0,0,-.65), (0,0,2), (.09,0,6), (0,.1,11), (0,0,14)],
         [.45,.31,.24,.10,.015],bark,8)
    # Individual upturned branch tips in descending whorls.
    for row in range(10):
        z=2.6+row*1.08
        w=(14.9-z)*.23
        for branch in range(6):
            a=branch*tau/6+row*2.37+r(-.21,.21)
            reach=w*r(.85,1.21)
            x,y=cos(a)*reach,sin(a)*reach
            if row<5:
                tube([(0,0,z),(.58*x,.58*y,z-.16),(.93*x,.93*y,z+.02)],
                     [.085,.053,.012],teak,4)
            base=len(v)
            v.extend([(.44*x,.44*y,z+1.2),(.4*x,.4*y,z-.49)])
            for j in range(9):
                angle=tau*j/9
                dx=reach*(.52+.54*cos(angle))
                dy=reach*.365*sin(angle)
                v.append((dx*cos(a)-dy*sin(a),dx*sin(a)+dy*cos(a),z+r(-.28,.24)+.19*cos(angle)))
            for j in range(9):
                m=base+2+j
                n=base+2+(j+1)%9
                face([base,m,n],rng.choice(['235555','246456','387754','427e5e','33634d'] if row<7 else ['43885c','5d985a','357956']))
                face([base+1,n,m],'1e4241')
    tower(0,0,[(12.5,1.1),(14.6,.01)],'528651',9)
    save('cedar')


def torana():
    # An open portal. The double lintel supports a lotus and a brass bell.
    for sign in (-1,1):
        x=sign*3.75
        tower(x,0,[(-.5,.95),(.32,.95),(.46,.79),(.74,.76),(.88,.85),
                    (1.03,.65),(1.2,.6),(5.62,.56),(5.83,.66),(6,.75),(6.34,.9)],
              [teak,sand,red,amber,teak,gold,ochre,red,gold,sand])
        for j in range(8):
            a=j*tau/8
            tower(x+.6*cos(a),.6*sin(a),[(1.24,.12),(1.55,.18),(1.75,.12),
                  (5.22,.12),(5.42,.17),(5.67,.11)],[red,gold,sand,gold,red],8)
        for side in [-1,1]:
            box(x,side*.615,1.9,.26,.095,3.2,'2f6667')
            for j in range(6):
                orb(x,side*.69,2.24+j*.48,.065,.07,.115,gold,6)
        tower(x,0,[(7.28,.76),(7.6,.76),(7.74,.93),(8.7,.29),(8.83,.38)],[teak,sand,red,gold])
        finial(x,0,8.84,.89)
        for j in range(4):
            box(x-sign*.88,0,5.2+j*.27,.58+j*.65,.84,.26,teak if j%2 else red)
        tube([(x,0,8.3),(x,0,11.7)],[.048,.04],amber)
        for j in range(8):
            t=j*.22
            box(x+sign*t,.15*sin(t*3),10.9+t*.28,.23,.05,.79-t*.45,scarlet if j<6 else gold)
    for z,w,d,h,c in [(6.28,9.7,1.7,.27,gold),(6.55,9.32,1.48,.5,teak),(7.05,10.1,1.86,.22,red),(7.27,10.6,1.94,.14,ochre)]:
        box(0,0,z,w,d,h,c)
    for i in range(-13,14):
        orb(i*.34,-.78,6.805,.106,.11,.106,gold,6)
    for side in [-1,1]:
        for j in range(16):
            a=tau*j/16
            tube([(.33*cos(a),side*.95,7.24+.33*sin(a)),(.74*cos(a),side*.96,7.24+.74*sin(a)),(1.07*cos(a),side*.92,7.24+1.07*sin(a))],[.065,.14,.01],gold,5)
        orb(0,side,7.24,.42,.12,.42,teak)
        orb(0,side*1.09,7.24,.28,.09,.28,aqua)
    for i in range(-4,5):
        x=i*.65
        base=4.95+.09*abs(i)
        scale=1. if i==0 else .56
        tube([(x,0,base+.81*scale),(x,0,6.32)],[.022,.022],teak)
        tower(x,0,[(base+h*scale,w*scale) for h,w in [(0,.48),(.08,.5),(.2,.37),(.64,.26),(.75,.13),(.88,.1)]],[gold,amber,ochre,gold,teak],12)
        orb(x,0,base-.09,.075,.075,.13,amber)
    save('torana')


def bridge():
    for i in range(-18,19):
        x=i*.5
        h=.86*(1-(x/9.)**2)
        box(x,0,h-.29,.488,3.8,.3,rng.choice([teak,'875536','946342','9e7344']))
        for side in [-1,1]:
            box(x,1.84*side,h,.51,.15,.14,bark)
            if i%3==0:
                tower(x,side*1.8,[(-2.6,.17),(h+.92,.17),(h+1.02,.21),(h+1.15,.14)],[teak,amber,red])
                orb(x,side*1.8,h+1.22,.15,.15,.16,gold)
    for side in [-1,1]:
        for y,z in [(1.8,.94),(1.8,.46),(1.42,-.46)]:
            tube([(i*.5,side*y,z+.86*(1-(i/18.)**2)) for i in range(-18,19)],[.088 if z>0 else .22]*37,bark,6)
    save('footbridge')


def wall():
    box(0,0,-.85,7,1.4,4.6,stone)
    for z,w,d,h,c in [(0,7,1.74,.35,teak),(3.35,7,1.68,.16,sand),(3.6,7,1.72,.32,red)]:
        box(0,0,z,w,d,h,c)
    for i in range(-3,4):
        tower(i,0,[(3.89,.42),(4.44,.42),(4.7,.28)],[stone,ochre],4,1.72)
        for j in range(5):
            box(i+(.23 if j%2 else -.18),-.705,.38+j*.58,.94,.05,.53,rng.choice(['826a62','785e51','9c7260']))
    save('rampart')


def lamp():
    tower(0,0,[(-.16,.41),(.14,.41),(.22,.32),(.39,.17),(.96,.08),(1.08,.22),(1.26,.44),(1.3,.46)],
          [deep,gold,amber,ochre,gold,amber,gold],12)
    for j in range(8):
        a=tau*j/8
        orb(.38*cos(a),.38*sin(a),1.32,.115,.12,.1,gold)
    orb(0,0,1.51,.145,.145,.26,aqua)
    save('diya')


cedar()
torana()
bridge()
wall()
lamp()
