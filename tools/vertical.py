"""Inclined passage, shaft collars, access grilles and exposed wall modules.
Generate with uv run --with numpy tools/vertical.py.
"""
from environment import Mesh, wall, INK, GUN, IRON, OCHRE, OXIDE, SCALE, ALLOY, DARK
import numpy as np

def incline():
    # Local +Z rises six metres over a horizontal run of eight.
    m = Mesh()
    m.rot = np.array([[1,0,0],[0,1,.6],[0,0,.8]])
    b = m.box
    b(0,-.117,0,8,.20,10,INK)
    for i in range(40):
        z = -4.875+.25*i
        b(0,-.028,z,4.62,.056,.242,IRON if i%4 else GUN)
        b(0,.004,z-.072,4.54,.009,.026,SCALE)
        for s in (-1,1):
            b(s*2.04,.007,z,.101,.014,.24,OCHRE if i%4<3 else INK)
    for s in (-1,1):
        b(s*3.17,-.016,0,1.66,.042,10,DARK)
        b(s*3.815,2.1,0,.37,4.2,10,IRON)
        for j in range(7):
            z = -4.77+j*1.59
            b(s*2.29,.49,z,.063,1.06,.068,GUN)
            b(s*2.29,.11,z,.155,.18,.16,OXIDE)
            b(s*3.58,2.3,z,.27,4.52,.122,INK)
            b(s*3.35,2.03,z,.19,.38,.077,SCALE)
        for y in [.14,.54,1.01]:
            b(s*2.29,y,0,.073,.079,9.75,OCHRE if y!=.54 else GUN)
        for y in [1.85,2.1,2.3]:
            m.tube((s*3.36,y,-5),(s*3.36,y,5),.084,OXIDE if y<2 else GUN)
    b(0,4.25,0,8,.1,10,DARK)
    for x in [-1.88,-1.56,1.56,1.88]:
        b(x,4.09,0,.17,.18,10,IRON)
    m.export("incline")

def rim(m, y, t):
    for s in (-1,1):
        m.box(0,y,s*2.5,8,t,3,GUN)
        m.box(s*2.5,y,0,3,t,2,GUN)

def shaft():
    m=Mesh()
    wall(m)
    m.export('shaft_wall')
    m=Mesh()
    rim(m,-.11,.22)
    m.box(0,4.25,0,8,.1,8,DARK)
    for i in range(4):
        m.orient(i)
        m.box(0,-1,-1.055,2.2,2.0,.11,IRON)
        for k in range(3):
            m.box(0,-.36-.63*k,-1.019,2.01,.044,.059,INK)
        m.box(0,.011,-1.15,2.3,.023,.30,INK)
        for j in range(-5,5):
            x=.221*j
            m.face([(x,.026,-1.03),(x+.108,.026,-1.03),(x+.22,.026,-1.27),(x+.112,.026,-1.27)],OCHRE)
        for j in range(5):
            m.box(0,.004,-1.54-j*.54,2.36+1.08*j,.008,.026,IRON)
        m.box(0,3.95,-2.85,7.76,.21,.2,GUN)
    m.export('shaft_top')
    m=Mesh()
    rim(m,4.24,.12)
    m.box(0,-.11,0,8,.22,8,INK)
    for i in range(4):
        m.orient(i)
        m.box(0,4.04,-1.16,2.33,.21,.255,OXIDE)
        m.box(0,.007,-1.39,2.83,.014,.078,OCHRE)
        for j in range(6):
            m.box(0,.004,-1.7-.422*j,3.4+.844*j,.008,.025,IRON)
    for j in range(20):
        m.box(0,.014,-1.235+.13*j,2.55,.028,.105,SCALE)
    m.export('shaft_base')

if __name__ == '__main__':
    incline()
    shaft()

