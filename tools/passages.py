"""Original corridor fittings. Run with uv run --with numpy tools/passages.py.

All profiles use a local -Z travel axis. A kit is one mesh, with one surface
for all the metalwork and one for its pilot lamps. No other kits are rebuilt.
"""
from math import cos, sin, pi, tau
from random import Random

from environment import Mesh, INK, GUN, IRON, SCALE, ALLOY, OXIDE, OCHRE, BRASS, PAPER, RED, MATS

MATS.update(Sodium="ff9c32", Ice="67ecff", Distress="ff3921", Phosphor="97f6b5", Spore="fc5828")


def plate(m, profile, z, depth, color):
    """Extrude a convex, counterclockwise XY section."""
    front = [(x, y, z+depth/2) for x, y in profile]
    back = [(x, y, z-depth/2) for x, y in profile]
    m.face(front, color, normal=[0, 0, 1])
    m.face(back, color, normal=[0, 0, -1])
    for i, p in enumerate(front):
        q = front[i-1]
        dx, dy = p[0]-q[0], p[1]-q[1]
        m.face([q, back[i-1], back[i], p], color, normal=[dy, -dx, 0])


def cargo():
    m = Mesh()
    b = m.box
    for z in (-2.25, 2.25):
        b(0, 3.58, z, 6.96, .4, .52, INK)
        b(0, 3.42, z, 5.12, .18, .57, OXIDE)
        b(0, 3.24, z, 2.1, .27, .6, GUN, bevel=.09)
        b(0, 3.22, z, 1.74, .078, .61, PAPER, "Sodium")
        for s in (-1, 1):
            x = 3.55*s
            b(x, 1.89, z, .36, 3.78, .46, GUN)
            b(x, 1.78, z, .39, 2.26, .30, OCHRE)
            b(x, .48, z, .46, .94, .56, INK, bevel=.09)
            for a in (-1, 1):
                b(x, 1.65, z+a*.24, .25, .87, .045, BRASS)
                b(x, 1.65, z+a*.27, .064, .72, .032, ALLOY, "Sodium")
            # Forged diagonal gusset, contrasting hazard stripes and exposed piston.
            pts = [(3.72, 2.17), (3.72, 3.92), (1.22, 3.92), (1.22, 3.23), (3.37, 2.17)]
            plate(m, [(s*u,v) for u,v in pts], z, .64, OCHRE)
            for a in (-1, 1):
                for i in range(6):
                    u = 1.53 + i*.345
                    v = 3.5 - i*.17
                    pts = [(u-.16,v+.14),(u,v+.06),(u+.19,v-.23),(u+.03,v-.15)]
                    plate(m, [(s*f,g) for f,g in pts], z+a*.326, .02, INK)
                for u,v in ((1.38,3.69),(3.46,2.52),(3.46,3.68)):
                    m.tube((s*u,v,z+a*.31),(s*u,v,z+a*.38),.071,IRON,steps=6)
            m.tube((3.52*s,2.12,z),(2.31*s,2.69,z),.123,GUN)
            m.tube((2.35*s,2.67,z),(1.11*s,3.28,z),.074,ALLOY)
    m.export("lane_gantry")


def tide():
    m = Mesh()
    b = m.box
    # Pressure shell with riveted ribs, inset gasket and a second inner skin.
    def point(i, scale):
        return (3.59*cos(i*pi/12)*scale, 1.94+sin(i*pi/12)*1.52*scale)
    for z in (-2.58, 0, 2.58):
        for i in range(12):
            outer = 1.32 if i not in (0, 11) else 1.04
            plate(m,[point(i,1), point(i,outer), point(i+1,outer), point(i+1,1)],z,.22,GUN)
            plate(m,[point(i,.952), point(i,1.03), point(i+1,1.03), point(i+1,.952)],z,.39,SCALE)
            x,y = point(i+.5,.984)
            m.tube((x,y,z-.227),(x,y,z+.227),.051,INK,steps=6)
        for s in (-1,1):
            b(s*3.55, 1.22, z, .26, 2.4, .37, GUN)
            for y in (.34,1.76):
                b(s*3.55, y, z, .31, .13, .41, BRASS)
        b(0,3.34,z,1.04,.19,.42,INK,bevel=.07)
        b(0,3.29,z,.72,.103,.44,ALLOY,"Ice" if z else "Hull")
    for s in (-1,1):
        for j in (0,1):
            x = (2.76+j*.28)*s
            y = 3.2-j*.18
            m.tube((x,y,-4),(x,y,4),.15,BRASS if j else GUN)
        b(s*3.61,2.39,0,.29,.088,8,GUN)
        b(s*3.45,2.39,0,.052,.051,7.98,ALLOY,"Ice")
    m.export("lane_pressure")


def condenser():
    m = Mesh()
    b = m.box
    for s in (-1,1):
        x = s*3.59
        b(x, 1.85, 0, .32, 3.7, 6.48, INK)
        for i in range(7):
            z = (i-3)*.86
            m.tube((x,.41,z),(x,3.95,z),.295,"548587" if i % 2 else IRON,steps=12)
            for y in (.33, 2.53, 3.23):
                m.tube((x,y,z),(x,y+.18,z),.326,BRASS if y>3 else GUN)
            b(s*3.29,1.57,z,.07,1.63,.18,INK)
            if i != (1 if s == -1 else 4):
                b(s*3.246,1.59,z,.028,1.54,.065,ALLOY,"Phosphor")
            else:
                for j in range(4):
                    m.tube((s*3.21,1.14+j*.21,z-.13),(s*3.21,1.4+j*.21,z+.13),.042,OXIDE,steps=5)
            if i % 2 == 0:
                m.pipe([(x,2.87,z),(2.8*s,2.87,z),(1.89*s,3.45,z),(1.89*s,4,z)],.18,IRON,steps=8)
                m.tube((s*2.97,2.87,z),(s*3.12,2.87,z),.24,GUN,steps=8)
        for y in (.34, 2.58):
            b(s*3.25,y,0,.17,.106,6.27,IRON)
    m.export("lane_condenser")


def hooks():
    m = Mesh()
    b = m.box
    for s in (-1,1):
        x = 2.68*s
        for y in (3.26,3.73):
            b(x,y,0,.46,.094,8,BRASS)
        b(x,3.51,0,.11,.43,8,GUN)
        for z in (-2.85,0,2.85):
            m.tube((x,3.6,z),(s*3.62,1.29,z),.097,IRON,steps=6)
            m.tube((x,3.6,z),(s*2.11,4.12,z),.078,IRON,steps=6)
            b(x,3.24,z,.56,.18,.57,INK)
            b(x,3.21,z,.585,.064,.15,ALLOY,"Distress")
        for z,length in [(-1.74,1.28),(.83,.72),(2.01,1.62)]:
            z *= s
            x = 2.68*s
            y = 2.82-length
            b(x,3.01,z,.31,.39,.46,OXIDE,bevel=.061)
            for a in (-1,1):
                m.tube((x,2.86,z+a*.068),(x,y,z+a*.068),.029,INK,steps=5)
            b(x,y,z,.13,.16,.22,OCHRE)
            m.pipe([(x,y,z),(x+.17,y-.17,z),(x+.138,y-.32,z),
                    (x-.05,y-.41,z),(x-.16,y-.31,z),(x-.14,y-.22,z)],.044,BRASS,steps=6)
    m.export("lane_hoist")


def infestation():
    m = Mesh()
    rng = Random(781)
    # A tapering irregular shell. Joined rings remove end caps and keep the
    # branching growths to a single textured surface.
    def growth(path, color, mat="Hull"):
        prev = None
        for (x,y,z,r) in path:
            ring = [(x+r*cos(i*tau/7),y,z+r*sin(i*tau/7)) for i in range(7)]
            if prev:
                for i in range(7):
                    m.face([prev[i-1],ring[i-1],ring[i],prev[i]],color,mat,
                           normal=[cos((i-.5)*tau/7),0,sin((i-.5)*tau/7)])
            prev = ring
    for s in (-1,1):
        for j in range(6):
            z = j*1.1-2.68+rng.uniform(-.21,.21)
            x = s*3.53
            tip = rng.uniform(.11,2)
            path = [(x,.05,z-.4,.16),(x,.94,z+.08,.23),(x,1.81,z-.06,.27),
                    (x*.96,2.22,z-.08,.26),(x*.89,2.48,z-.11,.28),
                    (x*.79,2.7,z-.03,.24),(x*.65,2.93,z+.13,.31),
                    (x*.45,3.32,z+.27,.235),(s*tip,3.85,z-.12,.16),(s*tip,4.22,z,.04)]
            growth(path,rng.choice(["954134","7e352a","c48358"]))
            # Clusters of translucent, pulsing sacs with a rim of curled thorns.
            for k in rng.sample([3,4,5,6],2):
                u,v,w,r = path[k]
                u -= s*r
                q = rng.uniform(.042,.139)
                growth([(u,v-q,w,.013),(u,v,w,q),(u,v+1.6*q,w,.026)],RED,"Spore")
                growth([(u-s*.1,v-.38,w+.16,.006),(u-s*.12,v-.27,w+.13,.043),
                        (u,v-.08,w+.075,.083),(u+s*.11,v+.04,w+.061,.09)],"bd835f")
            a = s*tip
            h = rng.uniform(2.42,3.04)
            growth([(a,h,z,.004),(a-.03,h+.16,z,.037),(a+.09,3.43,z,.119),
                    (a,3.75,z,.26),(a,4.24,z,.19)],"823222")
            if j % 2:
                growth([(a,h+.16,z,.01),(a+.12,h+.36,z,.15),
                        (a+.12,h+.5,z,.12),(a,3.51,z,.03)],"c45721","Spore")
            m.pipe([(x,.23,z),(s*3.36,1.65,z+.22),(s*3.07,2.55,z+.42),
                    (s*2.17,3.11,z+.42),(a,3.58,z)],.043,"c69172",steps=5)
    m.export("lane_bloom")


def intake():
    m = Mesh()
    b = m.box
    # Broken extractor. Wall is at -Z. Distorted louvers open onto red heat.
    b(0,1.97,-3.63,4.36,3.93,.28,GUN,bevel=.3)
    for r,z,col in [(1.85,-3.41,BRASS),(1.73,-3.385,SCALE),(1.61,-3.36,INK)]:
        m.tube((0,1.97,-3.51),(0,1.97,z),r,col,steps=32)
    def p(angle,r):
        return (cos(angle)*r,1.97+sin(angle)*r)
    for j in range(16):
        a = tau*j/16
        x,y = p(a,1.765)
        m.tube((x,y,-3.45),(x,y,-3.33),.053,INK,steps=6)
        if j % 2:
            continue
        plate(m,[p(a,.35),p(a+.11,1.29),p(a+.39,1.51),p(a+.62,1.46),p(a+.52,.46)],-3.32,.049,IRON)
        if j != 8:
            m.tube((*p(a,1.56),-3.325),(*p(a+.32,1.56),-3.325),.026,ALLOY,"Distress",6)
    for x in (-1.12,-.84,-.56,-.28,0,.28,.56,.84,1.12):
        h = (1.59**2-x*x)**.5
        if x > .29:
            m.pipe([(x,1.97-h,-3.25),(x,2.05,-3.21),(x+.08,2.25,-3.07)],.032,IRON,steps=6)
            m.tube((x,1.97+h,-3.25),(x-.11,2.63,-3.14),.031,IRON,steps=6)
        else:
            m.tube((x,1.97-h,-3.25),(x,1.97+h,-3.25),.032,IRON,steps=6)
    m.tube((0,1.97,-3.37),(0,1.97,-3.29),.49,OXIDE,steps=16)
    for s in (-1,1):
        b(s*1.98,1.98,-3.414,.15,2.3,.16,INK)
        b(s*1.98,1.98,-3.323,.062,2.09,.03,ALLOY,"Distress")
    m.export("lane_intake")


if __name__ == "__main__":
    cargo()
    tide()
    condenser()
    hooks()
    infestation()
    intake()
