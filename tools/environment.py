"""Bake original SE04 industrial kits. Run: uv run --with numpy tools/environment.py"""
import json
import math
import random
import struct
import zlib
from collections import defaultdict
from pathlib import Path

import numpy as np

DEST = Path(__file__).resolve().parent.parent / 'assets/models'
DEST.mkdir(parents=True, exist_ok=True)
RNG = random.Random(10933)
IRON, INK, GUN, SCALE, ALLOY = '5f7174', '101920', '30444c', '8d9e98', 'c5cec5'
OXIDE, OCHRE, BRASS, PAPER, RED = 'a94123', 'ee972e', 'b2764b', 'e3ddbe', 'b42821'
WALL, TAR, DARK = '8eaaab', '303a3b', '131c21'
PAINT = 'b7aa8d'
MATS = {'Hull': None, 'Sector': '4a4030', 'Light': 'ffe1a6', 'Warm': 'ffb05a',
        'Alarm': 'ff3820', 'Screen': '8fe3a8'}


def rgb(s):
    return [round((int(s[i:i+2], 16)/255)**2.2, 6) for i in (0,2,4)]


def patina():
    """Tileable fractal aggregate, salt streaks and edge wear. G channel stores wetness."""
    d = 1024
    r = np.random.default_rng(781)

    def smoothed(m, n):
        a = r.random((m, n))
        for axis, size in enumerate([m, n]):
            x = np.arange(d)*size/d
            t = (x % 1).reshape((-1, 1) if axis == 0 else (1, -1))
            t = t*t*(3-2*t)
            a = (1-t)*np.take(a, x.astype(int), axis) + t*np.take(a, (x.astype(int)+1)%size, axis)
        return a

    grit = smoothed(d, d)
    stains = sum(smoothed(n,n) for n in [4, 8, 16, 32, 64])/5
    streaks = smoothed(6, 270)*smoothed(13, 66)
    wet = .5*stains+.25*smoothed(7, 7)+.25*smoothed(20, 20)
    cracks = np.zeros_like(grit)
    for _ in range(2390):
        x, y = r.integers(d, size=2)
        size = r.integers(2,22)
        run = r.random()*2.0*math.pi
        for j in range(size):
            cracks[int(y+j*math.sin(run))%d, int(x+j*math.cos(run))%d] = r.uniform(-.2,.2)
    img = np.stack([.68+(stains-.5)*1.25+(grit-.5)*.32+cracks-streaks*.4,
                    (wet-.5)*3+.5, np.clip(grit+.75*cracks, 0, 1)],axis=-1)
    raw = b''.join(b'\0'+line.tobytes() for line in (np.clip(img,0,1)*255).astype('uint8'))
    def part(key, data):
        return struct.pack('>I',len(data))+key+data+struct.pack('>I',zlib.crc32(key+data))
    png = b'\x89PNG\r\n\x1a\n'+part(b'IHDR',struct.pack('>2I5B',d,d,8,2,0,0,0))
    def save(name, pixels):
        (DEST/name).write_bytes(png+part(b'IDAT',zlib.compress(pixels,9))+part(b'IEND',b''))
    save('oxide.png',raw)
    # Capillaries under dried chitin. Periodic noise makes the skin tile cleanly.
    veins = np.exp(-np.square((smoothed(10,15)+.21*smoothed(26,47)-.60)*58))
    pits = np.clip(.61+stains*.48+.19*(grit-.5)-.26*streaks+.75*cracks,0,1)
    tissue = np.stack([pits-.13*veins,pits-.34*veins,pits-.29*veins],axis=-1)
    save('cuticle.png',b''.join(b'\0'+line.tobytes() for line in (np.clip(tissue,0,1)*255).astype('uint8')))


class Mesh:
    def __init__(self):
        self.surfaces = defaultdict(lambda: [[], [], [], [], []])
        self.rot = np.eye(3)
        self.loc = np.zeros(3)

    def face(self, vertices, color, mat='Hull', normal=None):
        p, n, c, uv, indices = self.surfaces[mat]
        pts = np.array(vertices, dtype=float) @ self.rot.T+self.loc
        vec = np.cross(pts[1]-pts[0], pts[2]-pts[0])
        vec /= np.linalg.norm(vec)
        if normal is not None and np.dot(vec,self.rot @ normal) < 0:
            pts = pts[::-1]
            vec *= -1
        channels = rgb(color)
        primary = np.abs(vec).argmax()
        uvplane = pts[:, [2,1] if primary == 0 else [0,2] if primary == 1 else [0,1]]
        for i in range(1,len(pts)-1):
            indices.extend((len(p),len(p)+i,len(p)+i+1))
        uv.extend(uvplane @ np.diag([.41,-.41]))
        p.extend(pts)
        n.extend([vec]*len(pts))
        # Galvanic staining and edge abrasion. Shared across the modular kit,
        # pickups and viewmodels without additional texture bindings.
        for x,y,z in pts:
            salt = .5+.5*math.sin(31*x+8*y+16*z+math.cos(z*21-y*7))
            edge = .92 + .24*salt + .18*max(0,vec[1])
            c.append([min(1,ch*edge*(1-.22*(1-salt)*i)) for i,ch in enumerate(channels)])

    def box(self,x,y,z,w,h,d,color,mat='Hull',bevel=0.):
        a,b,c = w*.5, h*.5, d*.5
        t = min(a,b,bevel)
        corners = [(-a+t,-b),(a-t,-b),(a,-b+t),(a,b-t),(a-t,b),(-a+t,b),(-a,b-t),(-a,-b+t)] if t else [(-a,-b),(a,-b),(a,b),(-a,b)]
        rect = [(x+u,y+v,z+c) for u,v in corners]
        back = [(x+u,y+v,z-c) for u,v in corners]
        self.face(rect,color,mat)
        self.face(back[::-1],color,mat)
        for i in range(len(rect)):
            self.face([rect[i-1],back[i-1],back[i],rect[i]], color,mat)

    def tube(self,a,b,r,color,mat='Hull',steps=10):
        a,b = np.array(a),np.array(b)
        e = b-a
        e = e/np.linalg.norm(e)
        u = np.cross(e,[1,0,0] if abs(e[0])<.9 else [0,1,0])
        u /= np.linalg.norm(u)
        v = np.cross(e,u)
        radials = [r*(u*math.cos(i*math.tau/steps)+v*math.sin(i*math.tau/steps)) for i in range(steps)]
        self.face([a+o for o in radials[::-1]],color,mat)
        self.face([b+o for o in radials],color,mat)
        for i,q in enumerate(radials):
            p = radials[i-1]
            self.face([a+p,a+q,b+q,b+p],color,mat,normal=p+q)

    def pipe(self,points,r,color,mat='Hull',steps=10):
        for a,b in zip(points,points[1:]):
            self.tube(a,b,r,color,mat,steps)

    def wheel(self,x,y,z,r,color,mat='Hull'):
        p = [(x+math.cos(i*math.tau/16)*r,y+math.sin(i*math.tau/16)*r,z) for i in range(17)]
        self.pipe(p,.067*r,color,mat,6)
        for i in range(0,16,4):
            self.tube((x,y,z),p[i],.07*r,color,mat,6)
        self.tube((x,y,z-.1),(x,y,z+.04),r*.17,GUN)

    def orient(self,n):
        s,c = round(math.sin(n*math.pi/2)),round(math.cos(n*math.pi/2))
        self.rot = np.array([[c,0,-s],[0,1,0],[s,0,c]])

    def export(self,name):
        doc = {'asset': {'version': '2.0', 'generator':'Sector 04 / Foundry'},
               'scene':0, 'scenes':[{'nodes':[0]}], 'nodes':[{'name':name.title(),'mesh':0}],
               'materials':[], 'accessors':[], 'bufferViews':[], 'buffers':[]}
        binary = bytearray()
        def buffer(data, kind):
            i = len(doc['bufferViews'])
            arr = np.asarray(data,dtype='<I' if kind=='SCALAR' else '<f')
            assert np.isfinite(arr).all()
            doc['bufferViews'].append({'buffer':0,'byteOffset':len(binary),'byteLength':arr.nbytes})
            doc['accessors'].append({'bufferView':i, 'count':len(arr),
                'componentType':5125 if kind=='SCALAR' else 5126,'type':kind,
                'min':np.atleast_1d(arr.min(0)).tolist(),'max':np.atleast_1d(arr.max(0)).tolist()})
            binary.extend(arr.tobytes())
            return i
        primitives = []
        for idx,(kind,(p,n,c,uv,ind)) in enumerate(self.surfaces.items()):
            mat = {'name':kind, 'pbrMetallicRoughness':{'metallicFactor':.17,'roughnessFactor':.66}}
            if MATS[kind] is not None:
                mat['emissiveFactor'] = rgb(MATS[kind])
            doc['materials'].append(mat)
            attrs = {'POSITION':buffer(p,'VEC3'), 'NORMAL':buffer(n,'VEC3'),
                     'COLOR_0':buffer(c,'VEC3'),'TEXCOORD_0':buffer(uv,'VEC2')}
            primitives.append({'attributes':attrs,'indices':buffer(ind,'SCALAR'),'material':idx})
        doc['meshes']=[{'name':name,'primitives':primitives}]
        doc['buffers'].append({'byteLength':len(binary)})
        h = json.dumps(doc,separators=(',',':')).encode()
        h += b' '*(-len(h)%4)
        glb = struct.pack('<4I4s',0x46546C67,2,len(h)+len(binary)+28,len(h),b'JSON')+h
        (DEST/(name+'.glb')).write_bytes(glb+struct.pack('<I4s',len(binary),b'BIN\x00')+binary)


def wall(m):
    b = m.box
    b(0,2.1,-3.96,8,4.2,.08,INK)
    for i in range(4):
        cx = i*2-3
        b(cx,2.06,-3.885,1.984,4.1,.09,WALL)
        b(cx,2.31,-3.815,1.74,1.41,.054,GUN,bevel=.19)
        b(cx,2.31,-3.775,1.61,1.28,.038,IRON,bevel=.17)
        b(cx,2.31,-3.742,1.46,1.12,.039,WALL,bevel=.136)
        b(cx,2.49,-3.71,.78,.32,.036,INK,bevel=.064)
        for j in range(4):
            b(cx,2.389+.067*j,-3.68,.65,.027,.05,IRON)
        for s in (-1,1):
            b(cx+s*.612,1.97,-3.71,.084,.24,.045,OXIDE)
        b(cx,.56,-3.815,1.98,1.09,.074,IRON)
        b(cx,1.37,-3.814,1.984,.28,.06,PAINT,'Sector')
        b(cx,1.19,-3.814,1.984,.035,.06,PAINT,'Sector')
        for y in (.22,.98,2.96):
            for x in (cx-.85,cx+.85):
                b(x,y,-3.77,.047,.047,.033,GUN)
    b(0,.095,-3.76,8,.19,.19,GUN)
    b(0,1.128,-3.761,8,.04,.11,ALLOY)
    b(0,3.78,-3.71,8,.6,.39,GUN)
    for x in (-3.76,0,3.76):
        b(x,2.06,-3.74,.24,4.12,.22,GUN)
        b(x,2.06,-3.6,.13,4.12,.084,IRON)
        b(x,.46,-3.585,.31,.92,.21,INK)
        b(x,.83,-3.472,.18,.04,.021,OCHRE)
        b(x,3.53,-3.48,.26,1.07,.37,IRON,bevel=.08)
    m.tube((-4,3.12,-3.71),(4,3.12,-3.71),.084,GUN,steps=8)
    m.tube((-4,3.33,-3.71),(4,3.33,-3.71),.036,OXIDE,steps=8)
    for x in (-2,2):
        b(x,3.2,-3.68,.08,.42,.23,INK)
        b(x,3.59,-3.5,2.85,.04,.12,PAINT,'Sector')
        b(x,2.98,-3.772,.13,.12,.16,SCALE)


def bay(name, walls):
    """North, east, south, west = 0, 1, 2, 3. Each segment spans eight meters."""
    m = Mesh()
    b = m.box
    b(0,-.11,0,8,.2,8,INK)
    for x in [-3,-1,1,3]:
        for z in [-3,-1,1,3]:
            b(x,-.05,z,1.982,.1,1.982,RNG.choice(['526165','546365','475456','485758']))
    for x in (-2.85,2.85):
        b(x,.002,0,.048,.004,8,OCHRE)
        b(x-.09,.002,0,.019,.004,8,PAPER)
        b(x+.22,.002,0,.26,.005,7.92,DARK)
        for n in range(24):
            b(x+.22,.006,n/3-3.83,.23,.004,.032,IRON)
    for z in (-3,-1,1,3):
        for x in (-2.32,2.32):
            b(x,.002,z,.08,.004,.86,PAINT,'Sector')
    b(0,4.25,0,8,.1,8,DARK)
    for s in (-1,1):
        # Structural knees under the canopy, kept above the player capsule.
        for z in (-3.84,3.84):
            a=(s*3.7,3.56,z)
            c=(s*2.53,4.036,z)
            m.tube(a,c,.135,GUN,steps=6)
            m.tube((a[0],a[1]-.126,z),(c[0],c[1]-.126,z),.038,OXIDE,steps=6)
        for i in range(5):
            x = s*(1.78+i*.118)
            m.face([(x,.009,-3.72),(x+s*.067,.009,-3.72),
                    (x-s*.094,.009,-3.46),(x-s*.161,.009,-3.46)][::s],OCHRE,normal=[0,1,0])
    m.pipe([(-.92,4,-4),(-.84,3.61,-2.3),(-.65,3.44,.1),(-.72,3.65,2.8),(-.92,4,4)],.039,INK)
    for z in (-3.1,0,3.1):
        b(0,4.087,z,8,.226,.19,GUN)
        b(0,3.967,z,8,.032,.29,IRON)
    for x in (-2.6,-1.96,1.98,2.64):
        b(x,4.01,0,.15,.316,8,INK)
        b(x,3.834,0,.22,.04,8,GUN)
    b(-1.44,3.87,0,.77,.29,8,IRON)
    for z in (-3.45,-1.25,.9,3.14):
        b(-1.44,3.87,z,.84,.33,.084,GUN)
    for x,r,col in [(1.31,.15,OXIDE),(1.66,.107,GUN)]:
        m.tube((x,3.74,-4),(x,3.74,4),r,col)
        for z in (-2.91,1.97):
            m.tube((x,3.74,z),(x,3.74,z+.12),r+.05,IRON)
    for index in walls:
        m.orient(index)
        wall(m)
    m.export(name)


def bulkhead():
    m = Mesh()
    b = m.box
    b(0,3.82,0,7.54,.76,.71,DARK)
    b(0,3.42,0,7.54,.21,.55,IRON)
    for side in (-1,1):
        x = 2.9*side
        b(x,1.71,0,1.46,3.42,.67,IRON)
        b(x,1.62,0,1.21,2.93,.74,GUN,bevel=.18)
        b(x,1.71,0,.87,2.41,.77,IRON,bevel=.08)
        b(2.15*side,1.6,0,.23,3.2,.92,INK)
        b(2.1*side,1.58,0,.17,2.83,.95,OCHRE)
        for y in (.73,.85,2.23,2.36):
            b(x,y,0,.72,.045,.812,DARK)
        for y in (.26,.54,2.31,2.59):
            b(2.106*side,y,0,.18,.14,.97,INK)
        b(x,1.6,0,.16,.36,.85,PAINT,'Sector')
        b(1.96*side,3.28,0,.63,.72,.88,INK,bevel=.3)
        b(1.93*side,3.28,0,.46,.54,.91,GUN,bevel=.2)
        b(side*1.94,2.45,0,.06,.43,.35,'dee6d3','Light')
    b(0,3.41,0,2.44,.39,.946,INK)
    m.export('bulkhead_door')


def crate(m,x,y,z,w,h,d,color):
    b = m.box
    b(x,y+h/2,z,w,h,d,color,bevel=.065)
    b(x,y+h*.48,z,w*.92,h*.72,d+.016,INK,bevel=.042)
    b(x,y+h*.48,z,w*.85,h*.61,d+.026,color)
    for s in (-1,1):
        b(x+s*w*.33,y+h*.51,z,.095,h+.01,d+.061,GUN)
        b(x+s*w*.33,y+.82*h,z,.154,.092,d+.086,SCALE)
        b(x+s*w*.44,y+h*.11,z,.188,h*.2,d+.05,DARK)
    b(x,y+h*.51,z,.31,.142,d+.06,PAPER)
    b(x-.034,y+h*.51,z,.16,.045,d+.066,TAR)
    b(x,y+h*.88,z,.26,.084,d+.036,INK)


def logistics():
    m = Mesh()
    crate(m,0,0,0,1.4,1.04,1.38,'706a50')
    m.export('crate')
    m = Mesh()
    crate(m,0,0,0,1.04,.79,.95,'84745a')
    m.box(0,.82,0,1.16,.05,1.012,GUN)
    m.box(0,.85,0,.82,.016,.8,INK)
    for s in (-1,1):
        m.box(0,.82,s*.508,1,.033,.01,PAPER,'Warm')
    m.export('cache')
    m = Mesh()
    for layer,y in enumerate([.09,1.13,2.17]):
        m.box(0,y,0,5.72,.13,1.65,OXIDE)
        m.box(0,y+.071,0,5.54,.042,1.59,IRON)
        for i in range(4):
            if (layer,i) in ((1,1),(2,2),(0,3)):
                continue
            crate(m,(i-1.5)*1.31,y+.094,0,1.23,.86,1.37,RNG.choice(['696544','464c3d','76604b','845d41']))
    for x in (-2.77,2.77):
        for z in (-.78,.78):
            m.box(x,1.66,z,.11,3.32,.11,IRON)
            m.box(x,.26,z,.15,.52,.15,OCHRE)
        m.tube((x,.2,-.78),(x,3.2,.78),.043,GUN)
        m.tube((x,.2,.78),(x,3.2,-.78),.043,GUN)
    m.export('rack')


def utilities():
    m = Mesh()
    for i in range(3):
        y = .53+i*.64
        m.tube((-4,y,0),(4,y,0),.247,[OXIDE,IRON,GUN][i],steps=14)
        for x in (-2.78,1.33,2.15):
            m.tube((x,y,0),(x+.147,y,0),.293,GUN)
            m.tube((x+.02,y,0),(x+.042,y,0),.307,SCALE)
    for x in (-3.37,.73,3.22):
        m.box(x,1.06,0,.13,2.12,.634,IRON)
        m.box(x,1.04,.34,.106,.52,.08,OCHRE)
    m.wheel(-1.82,1.16,.41,.43,RED)
    m.tube((-1.82,1.16,0),(-1.82,1.16,.36),.084,GUN)
    m.export('water_mains')
    m = Mesh()
    for x in (-1.86,1.86):
        m.box(x,.63,0,.48,1.26,2.24,GUN)
        m.box(x,.18,0,.77,.36,2.48,IRON)
    for a,b,r,col in [(-2.59,2.59,.64,GUN),(-2,2,1.04,OXIDE),
                      (-1.24,1.24,1.127,IRON),(-.88,.86,1.17,'626b6c')]:
        m.tube((a,1.48,0),(b,1.48,0),r,col,steps=22)
    for s in (-1,1):
        for n in range(10):
            x = (.123+n*.207)*s
            m.tube((x-.047,1.48,0),(x+.047,1.48,0),1.198 if n<6 else 1.076,GUN,steps=22)
        for r,col,mat in [(.842,IRON,'Hull'),(.74,INK,'Hull'),(.58,OCHRE,'Warm'),(.371,GUN,'Hull')]:
            x = (2.71-r*.25)*s
            m.tube((2.34*s,1.48,0),(x,1.48,0),r,col,mat,22)
        m.box(0,1.3,s*1.13,4.23,.36,.18,GUN)
        m.box(0,1.3,s*1.24,3.81,.062,.05,OCHRE,'Warm')
    m.export('turbine')
    m = Mesh()
    b = m.box
    b(0,2.82,0,8,.2,2.19,IRON)
    for s in (-1,1):
        b(0,2.68,s*.92,8,.27,.23,DARK)
        for i in (-3.91,-2,0,2,3.91):
            b(i,3.33,s*1.042,.061,.83,.062,OCHRE)
        for y in (3.35,3.75):
            b(0,y,s*1.042,8,.071,.076,OCHRE)
    for x in (-2.9,2.9):
        b(x,3.35,0,.09,1.69,.092,INK)
    for i in range(32):
        b(i*.25-3.89,2.695,0,.053,.058,2.17,GUN)
    m.export('catwalk')


def equipment():
    m = Mesh()
    for y,r,col,mat in [(.01,.107,GUN,'Hull'),(.032,.109,BRASS,'Hull'),(.08,.082,PAPER,'Warm'),
                        (.31,.11,BRASS,'Hull'),(.36,.087,IRON,'Hull')]:
        m.tube((0,y,0),(0,y+(.23 if y==.08 else .05),0),r,col,mat,16)
    for x in (-.073,.073):
        m.box(x,.202,0,.031,.27,.142,GUN)
    for y in (.082,.279,.343):
        m.tube((0,y,0),(0,y+.019,0),.118,INK,steps=16)
    m.export('fuse')
    m = Mesh()
    m.box(0,.15,0,.33,.3,.17,GUN,bevel=.028)
    m.box(0,.18,0,.323,.146,.18,OXIDE)
    m.box(0,.19,0,.164,.061,.188,PAINT,'Screen')
    for x in (-.09,.09):
        m.tube((x,.293,0),(x,.34,0),.039,BRASS)
    for i in range(5):
        m.box((i-2)*.049,.062,0,.023,.042,.183,BRASS)
    m.export('battery')
    m = Mesh()
    b = m.box
    b(0,0,0,.572,.862,.22,'93876a',bevel=.04)
    b(0,.012,.105,.49,.76,.05,INK,bevel=.03)
    for x in (-.127,.127):
        m.tube((x,-.16,.15),(x,.192,.15),.051,BRASS)
        m.tube((x,-.09,.15),(x,.11,.15),.042,PAPER)
        for y in (-.203,.234):
            b(x,y,.14,.177,.1,.108,SCALE)
    m.export('fuse_box')
    m.loc = np.array([.881,1.408,.612])
    for p,n,c,uv,idx in m.surfaces.values():
        for i in range(len(p)):
            p[i] += m.loc
    m.loc *= 0
    b(0,.115,0,2.93,.23,1.69,INK)
    b(0,1.135,-.12,2.58,2.12,1.29,'625947',bevel=.165)
    b(0,1.11,0,2.48,1.82,1.137,GUN,bevel=.089)
    b(0,.363,.612,2.72,.22,.13,OXIDE)
    for s in (-1,1):
        b(s*1.315,1.12,-.03,.162,2.06,1.48,OCHRE,bevel=.076)
        m.tube((s*1.266,1.06,-.221),(s*1.458,1.06,-.221),.51,GUN,steps=18)
        for i in range(5):
            b(s*1.455,.769+.14*i,-.221,.051,.04,.619,INK)
        m.pipe([(s*1.08,2.,.161),(s*1.08,2.35,.161),(s*.89,2.5,.161),(0,2.5,.161)],.085,IRON)
    b(-.822,1.209,.61,.713,1.16,.125,INK)
    for i in range(10):
        b(-.822,.709+i*.107,.685,.62,.042,.043,IRON)
    b(0,1.8,.62,.85,.38,.184,INK)
    for i in range(5):
        b(i*.109-.219,1.815,.716,.073,.079,.038,OCHRE,'Warm')
    b(0,1.119,.62,.779,.754,.111,IRON,bevel=.142)
    b(0,.372,.681,1.127,.09,.01,PAPER)
    for i in range(3):
        x=-1.09+i*.126
        m.pipe([(x,.38,.68),(x,.62,.81),(x,1.63,.81),(x,1.88,.672)],.033,OXIDE if i==1 else ALLOY)
    m.export('generator')
    handwheel = Mesh()
    handwheel.wheel(0,0,0,.323,OCHRE)
    handwheel.tube((-.323,0,.002),(-.323,0,.23),.051,OXIDE)
    handwheel.tube((-.323,0,.215),(-.323,0,.245),.054,INK)
    handwheel.tube((0,0,.027),(0,0,.057),.044,SCALE,steps=6)
    handwheel.export('handwheel')


def control():
    m = Mesh()
    b = m.box
    b(0,.095,0,3.45,.19,1.56,INK)
    b(0,.588,0,3.22,.97,1.29,IRON,bevel=.083)
    b(0,1.099,0,3.45,.191,1.53,GUN)
    for x in (-1.08,0,1.08):
        b(x,.652,.666,.93,.707,.076,DARK)
        for i in range(5):
            b(x,.441+i*.076,.708,.64,.031,.016,GUN)
        b(x,1.597,-.15,1.065,.819,.726,INK,bevel=.057)
        b(x,1.587,.2,.96,.705,.086,GUN,bevel=.044)
        b(x,1.601,.244,.841,.536,.037,'104840',bevel=.04)
        for i in range(12):
            height = .22*RNG.random()
            b(x+i*.056-.32,1.556+height*.5,.268,.035,height,.008,'2d876e','Screen')
        for i in range(3):
            b(x+.105,1.408+i*.039,.267,.511-i*.05,.012,.008,PAINT,'Screen')
        b(x,1.21,.487,.848,.047,.289,INK)
        for i in range(8):
            b(x-.312+i*.091,1.235,.494,.073,.023,.127,SCALE)
        b(x-.23,1.272,.248,.22,.03,.02,'a8c494','Screen')
        for j in range(3):
            m.tube((x+.344-j*.074,1.383,.246),(x+.344-j*.074,1.383,.285),.021,OXIDE,'Warm')
        m.pipe([(x-.43,.14,.72),(x-.43,.913,.79),(x-.26,1.05,.71)],.031,OXIDE)
    m.export('terminal')
    m = Mesh()
    b = m.box
    b(0,1.75,0,5.746,3.491,.26,INK,bevel=.179)
    for s in (-1,1):
        x = s*1.417
        b(x,1.766,.132,2.778,3.34,.132,IRON,bevel=.133)
        b(x,1.773,.199,2.462,2.983,.062,GUN,bevel=.271)
        b(x,1.571,.236,2.182,1.627,.065,IRON,bevel=.142)
        b(x,1.579,.283,2.009,1.363,.048,GUN)
        for y in (.426,2.878):
            b(x,y,.266,2.207,.174,.046,INK)
            for i in range(9):
                t = x-.98+i*.241
                m.face([(t,y-.087,.291),(t+.117,y-.087,.291),(t+.22,y+.087,.291),(t+.103,y+.087,.291)],OCHRE)
        for y in (.714,1.228,2.094,2.604):
            b(2.79*s,y,.263,.257,.246,.289,INK)
            b(2.822*s,y,.409,.307,.104,.069,IRON)
    m.export('blast_gate')
    m = Mesh()
    b = m.box
    b(0,2.1,0,.846,4.2,.901,IRON,bevel=.221)
    for i in range(4):
        m.orient(i)
        b(0,2.07,.453,.673,4.145,.111,GUN)
        b(0,1.307,.521,.672,.271,.054,PAINT,'Sector')
        b(0,1.124,.521,.672,.043,.054,PAPER)
        b(0,3.04,.514,.487,.179,.11,INK)
        b(0,3.04,.574,.299,.067,.031,'b9bcbc','Light')
        for x in (-.421,.421):
            b(x,.403,.461,.117,.792,.137,OCHRE)
    m.export('pillar')
    m = Mesh()
    b = m.box
    b(0,.1,0,2.71,.18,.562,INK,bevel=.053)
    b(0,.035,0,2.526,.109,.444,SCALE)
    for z in (-.114,.114):
        b(0,-.037,z,2.427,.071,.131,'dddddd','Light')
    for x in (-1.09,.00,1.09):
        b(x,-.026,0,.041,.147,.523,GUN)
    for i in range(12):
        b(-1.22+i*.222,-.089,0,.021,.023,.475,IRON)
    m.export('fixture')


if __name__ == '__main__':
    patina()
    for kit,sides in [('corridor',[1,3]), ('corner',[2,3]), ('t_junction',[2]),
                      ('hall',[]), ('alcove',[1,2,3])]:
        bay(kit, sides)
    bulkhead()
    logistics()
    utilities()
    equipment()
    control()
