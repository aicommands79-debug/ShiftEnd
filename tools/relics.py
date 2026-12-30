"""Abandoned station fittings. uv run --with numpy tools/relics.py"""
from math import pi, sin, cos
from random import Random
import numpy as np
from environment import Mesh, MATS

rng = Random(841)
iron, black, cream, rust, tin = "676154","191613","ead7ad","87422b","a9a797"
MATS["Eye"] = "e1d2b7"

def dial(m,x,y,z,r):
    for i,(scale,col) in enumerate([(1.14,black),(1.05,tin),(.94,cream)]):
        m.tube((x,y,z),(x,y,z+.04+i*.014),scale*r,col,steps=24)
    for i in range(15):
        a = i*pi/10-.64
        m.tube((x+cos(a)*r*.7,y+sin(a)*r*.7,z+.07),(x+cos(a)*r*.86,y+sin(a)*r*.86,z+.07),.007,black,steps=4)
    m.tube((x,y,z+.074),(x-.64*r,y+.25*r,z+.074),.012,rust)
    m.tube((x,y,z+.065),(x,y,z+.09),.025,black)

m=Mesh()
b=m.box
b(0,.49,0,3.31,.98,1.38,iron,bevel=.07)
b(0,1.46,-.21,3.34,1.16,.88,"82796a",bevel=.105)
b(0,1.02,0,3.42,.11,1.55,tin,bevel=.04)
for x in [-1.13,0,1.13]:
    b(x,.48,.699,1.04,.83,.04,"4f4b40",bevel=.05)
    for j in range(8):
        b(x,.22+j*.052,.735,.76,.028,.04,black)
    b(x,1.55,.24,1.06,.87,.045,"49483b",bevel=.04)
    for k in range(4):
        xx=x+k*.22-.33
        m.tube((xx,1.15,.25),(xx,1.15,.34),.061,black)
        for j in range(3):
            b(xx,1.09,.4+.104*j,.13,.049,.076,rng.choice([cream,black,iron]))
    for s in [-1,1]:
        if x==0:
            m.tube((s*.236,1.64,.26),(s*.236,1.64,.32),.222,black,steps=24)
            m.wheel(s*.236,1.64,.356,.173,tin)
        else:
            dial(m,x+s*.241,1.64,.26,.19)
    if x==0:
        m.pipe([(-.42,1.62,.36),(-.38,1.3,.36),(.38,1.3,.36),(.42,1.62,.36)],.013,"b39257")
    for i in range(17):
        b(x+rng.uniform(-.5,.5),rng.uniform(.12,.94),.722,.013,rng.uniform(.05,.21),.006,rust)
for s in [-1,1]:
    m.pipe([(s*1.41,1.85,-.42),(s*1.41,2.23,-.42),(s*1.67,2.23,-.42),(s*1.67,.02,-.42)],.06,rust)
m.export("tape_desk")

m=Mesh()
b=m.box
b(0,1.18,0,1.16,2.36,.88,"625947",bevel=.035)
b(0,1.19,.44,1.06,2.23,.035,black)
b(0,1.19,.466,1.0,2.18,.033,"807d66")
for y in [.29,1.58]:
    for i in range(5):
        b(0,y+i*.075,.484,.65,.053,.01,black)
        b(0,y+.024+i*.075,.51,.67,.023,.064,iron)
for s in [-1,1]:
    b(s*.56,1.18,.453,.045,2.34,.046,tin)
    for j in range(3):
        m.tube((-.52,.3+j*.87,.49),(-.52,.44+j*.87,.49),.035,rust)
b(.37,1.1,.51,.145,.43,.046,black)
m.pipe([(.37,.97,.54),(.37,.97,.61),(.37,1.23,.61),(.37,1.23,.54)],.022,tin)
b(0,2.102,.49,.86,.195,.026,cream)
for i in range(62):
    b(rng.uniform(-.49,.49),rng.choice([.16,.57,1.48,1.94])+rng.uniform(-.08,.08),.486,rng.uniform(.003,.029),rng.uniform(.018,.21),.004,rng.choice([iron,rust]))
m.export("refuge")

for kit in range(4):
    m=Mesh()
    for i in range(39):
        a=rng.random()*pi*2
        c,s=cos(a),sin(a)
        m.rot=np.array([[c,0,s],[0,1,0],[-s,0,c]])
        m.loc=np.array([rng.uniform(-2.94,2.94),.029+rng.random()*.012,rng.uniform(-3,3)])
        if i<9:
            m.box(0,0,0,.22,.005,.31,rng.choice([cream,"ad957b",tin]))
            for j in range(5):
                m.box(0,.004,-.09+j*.027,.15,.001,.009,iron)
        elif i<13:
            m.tube((-.15,.044,0),(.15,.044,0),.051,rust,steps=7)
        else:
            m.box(0,0,0,rng.uniform(.02,.17),.018,rng.uniform(.03,.24),rng.choice([iron,black,rust]))
    m.rot=np.eye(3)
    m.loc=np.zeros(3)
    for j in range(2+kit):
        m.pipe([(1.4+.11*j+.54*sin(k*.43+j),.057+.014*j,-3.6+k*.37) for k in range(19)],.026,black,steps=5)
    for j in range(3):
        m.pipe([(-3.25+k*.32,3.84-(.78+.17*j)*sin(pi*k/20),.15*j+.3*sin(k*.33)) for k in range(21)],.026,black,steps=5)
    if kit==2:
        m.pipe([(1.74,3.86,1),(1.73,2.71,1),(1.62,2.25,1),(1.65,1.89,1.2)],.035,iron)
    m.export("litter_"+str(kit))

m=Mesh()
m.box(0,0,0,.062,.46,.037,tin,bevel=.021)
m.box(0,-.06,.02,.043,.28,.01,iron)
for i in range(12):
    m.box(0,-.225+.013*i,0,.069,.01,.045,"604230")
m.box(0,.18,0,.162,.079,.062,iron,bevel=.02)
for s in [-1,1]:
    m.pipe([(s*.056,.19,0),(s*.084,.254,0),(s*.059,.301,0)],.03,tin,steps=8)
m.tube((0,.18,-.044),(0,.18,.044),.034,black)
for j in range(6):
    m.tube((-.026,.155+.01*j,.04),(.026,.155+.01*j,.04),.005,tin)
m.export("spanner")

m=Mesh()
m.box(0,0,0,.255,.315,.133,"756b50",bevel=.025)
m.box(0,0,.069,.229,.284,.012,"372d21",bevel=.023)
dial(m,0,.048,.08,.075)
for x in (-.06,.06):
    m.tube((x,-.08,.075),(x,-.08,.108),.038,black)
    m.box(x,-.068,.111,.008,.024,.007,cream)
m.pipe([(-.086,.16,0),(-.086,.234,0),(-.13,.297,0),(-.13,.356,0)],.016,iron)
m.tube((-.13,.325,0),(-.13,.366,0),.029,black)
for i in range(8):
    m.tube((.08,.16+i*.011,0),(.08,.17+i*.011,0),.024 if i%2 else .028,iron)
m.export("probe")

def hide(m, rings, col, teeth=24):
    prev=None
    for y,w,d,bias in rings:
        ring=[]
        for j in range(teeth):
            a=2*pi*j/teeth
            noise=rng.uniform(.89,1.09)
            ring.append((w*noise*cos(a),y,bias+d*noise*sin(a)))
        if prev:
            for j in range(teeth):
                m.face([prev[j-1],ring[j-1],ring[j],prev[j]],col)
        prev=ring

m=Mesh()
hide(m,[(.03,.14,.08,0),(1.2,.21,.13,0),(2.15,.57,.25,0),(2.34,.24,.18,0),(2.61,.06,.08,0)],"322a25")
hide(m,[(1.99,.048,.06,.38),(2.25,.23,.175,.35),(2.52,.175,.154,.28),(2.63,.012,.023,.25)],"c6b69b")
for s in [-1,1]:
    m.tube((s*.1,2.33,.47),(s*.1,2.33,.53),.068,black)
    m.tube((s*.1,2.33,.523),(s*.1,2.33,.54),.015,cream,"Eye")
    for k in range(6):
        m.pipe([(s*.14,2.32,.28),(s*(.35+k*.04),2.6+.045*k,.19),(s*(.3+k*.11),2.92+.08*sin(k),0)],.024,"605444",steps=6)
    m.pipe([(s*.46,2.22,0),(s*.75,1.28,-.22),(s*.47,.65,.38)],.085,iron)
    for k in range(5):
        m.pipe([(s*.47,.65,.38),(s*(.49+.045*k),.38,.49),(s*(.35+.08*k),.12,.65)],.018,cream,steps=6)
for i in range(44):
    x=rng.uniform(-.44,.44)
    m.pipe([(x,2.17,.19),(x*.6,1.38,.14),(x*.82,.65,rng.uniform(-.3,.4)),(x*1.45,rng.uniform(.04,.44),-.39)],rng.uniform(.018,.062),rng.choice(["352b24","151310","49392d"]),steps=6)
m.export("mourner")

m=Mesh()
for j in range(28):
    a=j*pi/14
    def pt(r,z):
        return (cos(a)*r,sin(a)*r*1.27,z)
    m.pipe([pt(.64,-.3),pt(.38,.06),pt(.245,.205)],.074,rng.choice(["46241d","804231","6e5542"]),steps=7)
    m.pipe([pt(.24,.21),pt(.21,.3),pt(rng.uniform(.08,.18),.33)],.018,cream,steps=6)
    if j%3==0:
        m.tube(pt(.316,.12),pt(.316,.22),.062,black)
        m.tube(pt(.316,.214),pt(.316,.23),.024,cream,"Eye")
    m.pipe([pt(.42,.04),pt(.72,.28),pt(.94,.09)],.031,iron,steps=6)
m.tube((0,0,-.4),(0,0,-.2),.6,black,steps=24)
m.export("cupboard_maw")
