"""SHIFT END character source. Run blender -b --factory-startup -P tools/characters.py

Optional -- --proof renders a turnaround contact sheet to the temporary directory.
All silhouettes, palettes and poses are authored here. Units are metres, Y up, -Z front.
Skinning uses articulated shells over flexible seals. No runtime Python dependencies.
"""
from collections import defaultdict
import json
from math import atan2, cos, sin, pi, acos, sqrt, radians, tau
from pathlib import Path
import struct
import sys
import tempfile
import zlib

from mathutils import Vector as V, Quaternion, Euler, Matrix
import numpy as np

DEST = Path(__file__).resolve().parents[1] / 'assets' / 'models'
DEST.mkdir(exist_ok=True, parents=True)
X, Y, Z = (V(v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1)))
ZERO = V((0, 0, 0))


def dermis():
    """Bake a seamless normal field of capillaries, folds and pitted hide."""
    n = 512
    rng = np.random.default_rng(833)
    def noise(w, h):
        field = rng.random((h, w))
        for axis, dim in enumerate([h, w]):
            x = np.arange(n)*dim/n
            t = (x%1).reshape((n,1) if axis == 0 else (1,n))
            t = t*t*(3-2*t)
            field = (1-t)*field.take(x.astype(int),axis)+t*field.take((x.astype(int)+1)%dim,axis)
        return field
    vein = noise(9,11)+.3*noise(21,25)+.08*noise(51,67)
    ridges = np.exp(-((vein-.69)*22)**2)
    folds = 1-np.abs(2*noise(36,18)-1)
    pores = np.clip(noise(137,128)-.66,0,1)**2
    height = .85*ridges+.94*folds-3.4*pores+.14*noise(210,256)+.06*noise(n,n)
    def diff(axis):
        return np.roll(height,1,axis)-np.roll(height,-1,axis)
    normals = np.stack((diff(1),-diff(0),np.ones_like(height)),axis=-1)
    normals /= np.linalg.norm(normals,axis=-1,keepdims=True)
    def chunk(tag,data):
        return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data))
    pixels = b''.join(b'\0'+row.tobytes() for row in ((normals+1)*127.5).astype('uint8'))
    (DEST/'dermis_normal.png').write_bytes(b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',
        struct.pack('>2I5B',n,n,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(pixels,9))+chunk(b'IEND',b''))


def rot(x=0, y=0, z=0):
    return Euler((radians(x), radians(y), radians(z)), 'XYZ').to_quaternion()


def quat(q):
    return [q.x, q.y, q.z, q.w]


def linear(rgb):
    return tuple((i / 255.) ** 2.2 for i in bytes.fromhex(rgb))


# Palette groups share vertex-coloured surfaces, keeping each rig at 3–4 draws.
SOOT, RUBBER, BLACK, SLATE = '211d19', '322e28', '0e0c0a', '4f493f'
SUIT, SUIT_L, LEATHER = '7f5423', 'cc8735', '433735'
STEEL, ALLOY, SILVER, PEARL = '#5a554d', '#9a9283', '#c2b9a3', 'e2d7bb'
YELLOW, RUST, BRASS = 'd29a3a', '#7a3f25', '#b0844e'
MEAT, TISSUE, SCAR, BONE = '380f1c', '702031', '994c42', 'e6d2ac'
INK, ASH, CHALK = '181721', '514246', 'baa988'
GLOW, TEAM, HOT, TOOTH = '@Visor', '@Shoulder', '@Core', '@Enamel'
MATS = {
    'Composite': (0.06, 0.39, 'ffffff', None),
    'Metal': (0.66, 0.41, 'ffffff', None),
    'Visor': (0.45, 0.16, 'ed9224', 'ff8f10'),
    'Shoulder': (0.12, 0.35, 'ffc158', 'dc7012'),
    'Core': (0.28, 0.24, 'ff4a17', 'ff2408'),
    'Enamel': (0.07, 0.34, 'd7c29b', None),
}
ROUND = [(0, .23), (.07, .56), (.25, .87), (.5, 1), (.75, .87), (.93, .56), (1, .23)]
PIPE = [(0, .90), (.055, 1), (.945, 1), (1, .90)]
HARD = [(0, .82), (.12, 1), (.88, 1), (1, .82)]
TENDON = [(0, .32), (.12, .72), (.38, 1), (.59, .91), (.91, .46), (1, .35)]
SLEEVE = [(0, .73), (.11, .88), (.19, .95), (.23, .90), (.46, 1),
          (.74, .92), (.79, .96), (.88, .90), (.92, .93), (1, .75)]


class Model:
    def __init__(self, name):
        self.name = name
        self.bones, self.pivot, self.parent = {}, {}, {}
        self.surfaces = defaultdict(lambda: ([], []))
        self.animations = {}
        self.joint('Anchor', ZERO, None)

    def joint(self, name, pos=None, parent=None):
        if pos is not None:
            assert name not in self.bones and (parent is None or parent in self.bones)
            self.bones[name] = len(self.bones)
            self.pivot[name] = V(pos)
            self.parent[name] = parent
        self.active = self.bones[name]

    def lathe(self, centers, radii, color, sides=10, flat=False, direction=X, grit=.025):
        """Sweep closed rings along a limb, cable or rivet, with separate end normals."""
        mat = color[1:] if color.startswith('@') else 'Metal' if color.startswith('#') else 'Composite'
        tint = linear('ffffff' if color.startswith('@') else color.lstrip('#'))
        vertex, indices = self.surfaces[mat]

        def emit(p, n, scale):
            w = 1 if color.startswith('@') else scale * (1 + grit*sin(p.x*250+p.y*430+p.z*511))
            if self.name != 'player_unit' and not color.startswith(('@','#')):
                w *= .82 + .21*sin(86*p.y+sin(p.x*38)*4+p.z*8) + .19*sin(p.x*90+p.z*125+p.y*43)
            vertex.append((*p, *n, *(min(c*w, 1) for c in tint), self.active))
            return len(vertex)-1

        rings, normals, axes = [], [], []
        u = direction
        for k, (c, (rx, rz)) in enumerate(zip(centers, radii)):
            a = (centers[min(k+1, len(centers)-1)] - centers[max(0, k-1)]).normalized()
            if abs(a.dot(u)) > .995:
                u = Y if abs(a.y) < .95 else Z
            v = u.cross(a).normalized()
            u = a.cross(v).normalized()
            axes.append(a)
            pts, norm = [], []
            for j in range(sides):
                t = tau * j / sides
                x, z = cos(t), sin(t)
                if flat:
                    # An eight-sided box keeps its broad planes and chamfered corners.
                    x = [-.78, .78, 1, 1, .78, -.78, -1, -1][j]
                    z = [-1, -1, -.78, .78, 1, 1, .78, -.78][j]
                offset = u*(rx*x) + v*(rz*z)
                if self.name != 'player_unit' and not flat and not color.startswith(('@','#')):
                    # Continuous deformations break the perfect circles of adjacent
                    # muscle fibres without a subdivision pass on small limbs.
                    p = c + offset
                    scale = min(1., max(rx,rz)*18)
                    offset *= 1 + scale*(.054*sin(33*p.x+19*p.y+11*p.z)
                                        +.036*cos(54*p.z-38*p.y+21*p.x))
                pts.append(c + offset)
                norm.append((u*(x/rx) + v*(z/rz)).normalized())
            rings.append(pts)
            normals.append(norm)
        last = len(rings)-1
        for i, sign in ((0, -1), (last, 1)):
            cap = [emit(p, axes[i]*sign, .82) for p in rings[i]]
            if sign == 1:
                cap.reverse()
            for j in range(1, sides-1):
                indices.extend((cap[0], cap[j], cap[j+1]))
        if flat:
            for i in range(last):
                for j in range(sides):
                    k = (j+1) % sides
                    a, b, c, d = rings[i][j], rings[i+1][j], rings[i+1][k], rings[i][k]
                    n = (b-a).cross(d-a).normalized()
                    shade = 1.18 if i in (0, last-1) else 1 if j % 2 == 0 else .94
                    aa, bb, cc, dd = (emit(p, n, shade) for p in (a, b, c, d))
                    indices.extend((aa, bb, dd, dd, bb, cc))
            return
        ids = []
        for i, ring in enumerate(rings):
            row = []
            for j, p in enumerate(ring):
                axis = (rings[min(last, i+1)][j]-rings[max(0, i-1)][j]).normalized()
                n = normals[i][j]
                n = (n - axis * n.dot(axis)).normalized()
                shade = (.81 if i in (0, last) else 1.0) * (1 + grit * sin(j*17 + i))
                row.append(emit(p, n, shade))
            ids.append(row)
        for prev, nxt in zip(ids, ids[1:]):
            for j in range(sides):
                k = (j+1) % sides
                indices.extend((prev[j], nxt[j], prev[k], prev[k], nxt[j], nxt[k]))

    def tube(self, a, b, radius, color, profile=PIPE, sides=10, flat=False, direction=X, grit=.025):
        x, z = radius if isinstance(radius, tuple) else (radius, radius)
        self.lathe([V(a).lerp(V(b), t) for t, _ in profile], [(x*r, z*r) for _, r in profile],
                   color, 8 if flat else sides, flat, direction, grit)

    def hull(self, c, dims, mat, q=None, profile=HARD, sides=8, flat=True):
        half = V(dims) * .5
        axis = (q @ Y if q else Y) * half.y
        self.tube(V(c)-axis, V(c)+axis, (half.x, half.z), mat, profile, sides, flat, q @ X if q else X)

    def oval(self, c, dims, mat, q=None, sides=12, profile=ROUND):
        self.hull(c, dims, mat, q, profile, sides, False)

    def cable(self, pts, radii, color, sides=7):
        if isinstance(radii, (int, float)):
            radii = [radii] * len(pts)
        self.lathe([V(p) for p in pts], [(r, r) for r in radii], color, sides)

    def clip(self, name, duration, samples, pose):
        channels = defaultdict(list)
        for i in range(samples+1):
            offset, angles = pose(i*tau/samples)
            channels[('Anchor', 'translation')].append(tuple(offset))
            for bone in self.bones:
                q = angles.get(bone, Quaternion())
                channel = channels[(bone, 'rotation')]
                if channel and sum(a*b for a,b in zip(channel[-1], quat(q))) < 0:
                    q.negate()
                channel.append(quat(q))
        self.animations[name] = (np.linspace(0, duration, samples+1), channels)

    def save(self):
        data = bytearray()
        views, accessors, primitives, materials = [], [], [], []

        def store(values, shape, fmt='<f4', bounds=False):
            a = np.array(values, dtype=fmt)
            assert np.isfinite(a).all()
            views.append(dict(buffer=0, byteOffset=len(data), byteLength=a.nbytes))
            data.extend(a.tobytes())
            data.extend(b'\x00'*(-len(data) % 4))
            access = dict(bufferView=len(views)-1, count=len(a), type=shape,
                          componentType={'<f4':5126, '<u2':5123, '<u4':5125}[fmt])
            if bounds:
                access.update(min=np.atleast_1d(a.min(axis=0)).tolist(), max=np.atleast_1d(a.max(axis=0)).tolist())
            accessors.append(access)
            return len(accessors)-1

        nodes = []
        inverse = []
        for bone in self.bones:
            base = self.pivot.get(self.parent[bone], ZERO)
            n = dict(name=bone, translation=list(self.pivot[bone]-base))
            children = [self.bones[c] for c in self.bones if self.parent[c] == bone]
            if children:
                n['children'] = children
            nodes.append(n)
            inverse.append(np.asarray(Matrix.Translation(-self.pivot[bone])).T.ravel())
        armature = dict(name='Armature', joints=list(range(len(nodes))), skeleton=0,
                        inverseBindMatrices=store(inverse, 'MAT4'))
        nodes.append(dict(name=self.name.title()+'Suit', mesh=0, skin=0))
        triangles = 0
        points = []
        # Godot 4.7.2 disables vertex tint on the first glTF primitive. Begin
        # with an optical or enamel surface using constant albedo throughout.
        batches = sorted(self.surfaces.items(), key=lambda entry: entry[0] in ('Composite','Metal'))
        assert batches[0][0] not in ('Composite','Metal')
        for mat, (rows, faces) in batches:
            a = np.asarray(rows)
            points.append(a[:, :3])
            p, q, r = a[np.array(faces).reshape(-1, 3), :3].transpose(1, 0, 2)
            assert np.min(np.linalg.norm(np.cross(q-p, r-p), axis=1)) > 1e-10
            assert np.min(np.linalg.norm(a[:,3:6], axis=1)) > .99
            joints = np.zeros((len(a), 4))
            joints[:, 0] = a[:, 9]
            attr = dict(POSITION=store(a[:, :3], 'VEC3', bounds=True), NORMAL=store(a[:, 3:6], 'VEC3'),
                        COLOR_0=store(a[:, 6:9], 'VEC3'), JOINTS_0=store(joints, 'VEC4', '<u2'),
                        WEIGHTS_0=store([(1,0,0,0)]*len(a), 'VEC4'))
            metal, rough, albedo, emission = MATS[mat]
            info = dict(name=mat, pbrMetallicRoughness=dict(baseColorFactor=[*linear(albedo), 1],
                        metallicFactor=metal, roughnessFactor=rough))
            if emission:
                info['emissiveFactor'] = linear(emission)
            primitives.append(dict(attributes=attr, material=len(materials),
                                   indices=store(faces, 'SCALAR', '<u2' if len(a)<65535 else '<u4')))
            materials.append(info)
            triangles += len(faces)//3
        clips = []
        for name, (times, tracks) in self.animations.items():
            timeline = store(times, 'SCALAR', bounds=True)
            channels, samplers = [], []
            for (bone, path), keys in tracks.items():
                channels.append(dict(sampler=len(samplers), target=dict(node=self.bones[bone], path=path)))
                samplers.append(dict(input=timeline, output=store(keys, 'VEC4' if path=='rotation' else 'VEC3'),
                                     interpolation='LINEAR'))
            clips.append(dict(name=name, samplers=samplers, channels=channels))
        manifest = dict(asset=dict(version='2.0', generator='SHIFT END procedural character pipeline'),
                        scene=0, scenes=[dict(name=self.name, nodes=[0, len(nodes)-1])], nodes=nodes,
                        meshes=[dict(name=self.name, primitives=primitives)], materials=materials,
                        skins=[armature], animations=clips, buffers=[dict(byteLength=len(data))],
                        bufferViews=views, accessors=accessors)
        doc = json.dumps(manifest, separators=(',', ':')).encode()
        doc += b' ' * (-len(doc)%4)
        header = struct.pack('<4s4I', b'glTF', 2, 28+len(doc)+len(data), len(doc), 0x4e4f534a)
        out = DEST / (self.name+'.glb')
        out.write_bytes(header + doc + struct.pack('<I4s', len(data), b'BIN\x00') + data)
        pts = np.vstack(points)
        print(self.name, triangles, 'triangles, bounds', pts.min(axis=0).round(3), pts.max(axis=0).round(3))

class Biped(Model):
    def __init__(self, name, leg, hips, neck, shoulder, elbow, wrist):
        super().__init__(name)
        top, knee, ankle = leg
        self.leg = leg
        self.joint('Pelvis', (0, top, 0), 'Anchor')
        self.joint('Spine', (0, top+.09, 0), 'Pelvis')
        self.joint('Head', neck, 'Spine')
        for s in (-1, 1):
            i = str(s)
            self.joint('Thigh'+i, (s*hips, top, 0), 'Pelvis')
            self.joint('Shin'+i, (s*hips, knee, 0), 'Thigh'+i)
            self.joint('Foot'+i, (s*hips, ankle, 0), 'Shin'+i)
            self.joint('Upper'+i, (s*shoulder[0], *shoulder[1:]), 'Spine')
            self.joint('Lower'+i, (s*elbow[0], *elbow[1:]), 'Upper'+i)
            self.joint('Hand'+i, (s*wrist[0], *wrist[1:]), 'Lower'+i)

    def animate(self):
        human = self.name == 'player_unit'
        mimic = self.name == 'mimic_warden'
        heavy = self.name in ('breacher', 'rust_brute')
        hunter = self.name == 'blind_stalker'
        crawler = self.name == 'hull_crawler'
        brute = self.name == 'rust_brute'
        jaw = self.name in ('hull_crawler', 'rust_brute')
        top, knee, ankle = self.leg
        a, b = top-knee, knee-ankle

        def pose(t):
            run, walk, down = name == 'Sprint', name == 'Walk', name == 'Downed'
            moving = run or walk
            breath = sin(t)
            swing = sin(t) if moving else 0
            stride = (0.48 if run else .31)*(a+b)
            hop = (.14 if run else .078)*cos(t)**2
            drop = (.12 if run else .065)*(a+b)*swing**2 + .018 if moving else .005*(1+breath)
            if hunter:
                drop += .18 if moving else .15
            if crawler:
                drop += .045 if moving else .03
            if down:
                drop = b+.035
            sway = swing * (.05 if heavy else .023)
            lift = (-14 if run else -4) if moving else breath*1.7
            tilt = (-36+breath*3 if down else lift) + (-4 if hunter else 0)
            twist = swing*(14 if run else 8)
            r = {'Spine':rot(tilt, -twist, -sway*100),
                 'Head':rot(-tilt*.59+breath*2, twist*.75+(0 if moving or down else 11*cos(t)), 0)}
            if down:
                r['Head'] = rot(-22+5*breath, -10, 12)
            if mimic:
                r['Head'] = rot(3*cos(t*2), twist, 21+sin(t*3)*9+sin(t*7)**9*13)
            if hunter:
                r['Head'] = rot(-tilt*.63+4*sin(t*3), twist*.48+12*sin(t)**9, 11*cos(t)+15*sin(t*3)**11)
                r['Jaw'] = rot(-11-9*breath if not run else -24-11*sin(t*2))
                for i in ('-1','1'):
                    r['Ear'+i] = rot(0, int(i)*sin(3*t)*9, sin(t)*4)
            if jaw:
                r['Jaw'] = rot(-7-6*breath if not run else -16-9*sin(t*2))
            if brute:
                r['Jaw'] = rot(-5-4*breath if not run else -11-6*sin(t*2))
            snap = max(0.,cos(t-.6))**10
            if mimic:
                r['Jaw'] = rot(-6-20*snap-4*breath,4*sin(2*t),-4)
            if crawler:
                r['Head'] = rot(-.45*tilt+7*sin(2*t),8*sin(3*t),-10*cos(t))
            if brute:
                r['Head'] = rot(-.45*tilt+5*breath,7*cos(t),-9+5*sin(t))
            if self.name == 'breacher':
                r['Jaw'] = rot(-7-17*snap,0,-4*breath)
            if self.name == 'matriarch':
                r['Head'] = rot(-.55*tilt+4*sin(t),8*sin(t),15*cos(t))
            if hunter:
                r['Tongue'] = rot(11*sin(2*t),16*sin(t),9*breath)
            for s in (-1, 1):
                i = str(s)
                # Two-link IK targets a level foot through each contact phase.
                y = a+b-drop-(hop if moving and s*cos(t)>0 else 0)
                forward = stride*swing*s
                reach = min(a+b, sqrt(y*y + forward*forward))
                upper = atan2(forward, y) + acos(min(1,(a*a+reach*reach-b*b)/(2*a*reach)))
                lower = -acos(max(-1,min(1,(reach*reach-a*a-b*b)/(2*a*b))))
                foot = -(upper+lower)
                if down:
                    upper, lower, foot = radians(23), radians(-135), radians(15)
                r['Thigh'+i] = Quaternion(X,upper)
                r['Shin'+i] = Quaternion(X,lower)
                r['Foot'+i] = Quaternion(X,foot)
                arm = -s*swing*(44 if run else 24) if moving else breath*1.8
                fore = 32 if run else 5
                if human and s == -1:
                    arm, fore = arm*.24, (-22 if run else 0)
                if hunter:
                    arm *= .54
                    fore = -arm*.82
                if crawler:
                    arm *= .62
                    fore = 28 if moving else 14
                if heavy:
                    arm *= .6
                    fore *= .4
                    if s > 0:
                        fore += 16 + 21*snap
                if mimic and s < 0:
                    arm += 11+8*breath
                    fore += 33+14*snap
                if crawler:
                    r['Palp'+i] = rot(6*sin(2*t+s),s*(8-13*snap),s*5*breath)
                if down:
                    arm, fore = 39-s*13, 21 if s>0 else -53
                r['Upper'+i] = rot(arm, 0, s*(4 if moving else 1))
                r['Lower'+i] = rot(fore, 0, 0)
                r['Hand'+i] = rot(-fore*.23, sin(2*t)*3, 0)
            return (sway, -drop, 0), r

        for name, length in [('Idle',3.4), ('Walk',1.08 if heavy else .89), ('Sprint',.61 if not heavy else .8)]:
            self.clip(name, length, 24, pose)
        if human:
            name = 'Downed'
            self.clip(name, 2.2, 24, pose)

    def armor_leg(self, s, paint, fabric, mass=1):
        i = str(s)
        h, k, a = [self.pivot[name+i] for name in ('Thigh','Shin','Foot')]
        self.joint('Thigh'+i)
        self.tube(h+Y*.046, k, (.098*mass, .112*mass), fabric, SLEEVE, 12)
        self.tube(h.lerp(k,.53), h.lerp(k,.66), (.106*mass, .119*mass), RUBBER, PIPE, 12)
        self.hull(h.lerp(k,.47)+s*X*.093*mass, (.078*mass, .181*mass, .164*mass), paint)
        self.hull(h.lerp(k,.35)+s*X*.103*mass, (.082*mass, .06, .172*mass), SOOT)
        self.hull(h.lerp(k,.53)+s*X*.136*mass, (.012, .054, .09), STEEL)
        self.joint('Shin'+i)
        self.oval(k, (.17*mass, .17*mass, .19*mass), SOOT)
        self.tube(k, a, (.088*mass, .094*mass), fabric, SLEEVE, 12)
        self.hull(k-Z*.083*mass, (.155*mass, .18*mass, .105*mass), RUBBER)
        self.hull(k-Z*.118*mass, (.13*mass, .143*mass, .056*mass), paint)
        for z in (-.026,.026):
            self.hull(k-Z*.148*mass+Y*z, (.086*mass, .011, .005), SLATE)
        self.tube(a, a.lerp(k,.55), (.086*mass, .101*mass), SOOT, HARD, 12)
        for j in range(3):
            self.hull(a+Y*(.045+j*.058)*mass-Z*.082*mass, (.15*mass, .034*mass, .045*mass), STEEL)
        self.tube(a.lerp(k,.40),a.lerp(k,.5),(.089*mass,.105*mass),paint,PIPE,12)
        self.joint('Foot'+i)
        self.hull(a+V((0,-.013,-.043))*mass, (.169*mass, .144*mass, .306*mass), RUBBER)
        self.hull(a+V((0,-.07,-.043))*mass, (.176*mass, .04*mass, .32*mass), SOOT)
        self.hull(a+V((0,-.013,-.152))*mass, (.173*mass, .078*mass, .123*mass), STEEL)


def player():
    m = Biped('player_unit', (.91,.49,.09), .108, (0,1.53,0), (.225,1.395,0),
              (.29,1.11,.003), (.273,.87,-.064))
    m.pivot['Hand-1'] = V((-.204, 1.165, -.245))
    box, rod, oval, cable = m.hull, m.tube, m.oval, m.cable
    m.joint('Pelvis')
    oval((0,.926,0),(.407,.266,.294), SUIT)
    oval((0,1.015,0),(.425,.107,.317), SOOT, profile=PIPE)
    box((0,1.015,-.158), (.105,.072,.026),ALLOY)
    box((0,1.015,-.174), (.052,.045,.012),SOOT)
    m.joint('Spine')
    rod((0,.968,0), (0,1.485,0), (.229,.147), SUIT,
        [(0,.74),(.12,.87),(.3,.81),(.56,.96),(.8,1),(.92,.91),(1,.58)],16)
    oval((0,1.301,0), (.465,.39,.332), SOOT, profile=HARD)
    box((0,1.31,-.135), (.332,.309,.091), STEEL)
    box((0,1.32,-.18), (.306,.251,.024), SLATE)
    box((0,1.323,-.198), (.242,.166,.026), SOOT)
    for side in (-1,1):
        cable([(side*.19,1.23,-.12),(side*.21,1.46,-.097),(side*.15,1.53,.065),
               (side*.12,1.22,.19)],.026,RUBBER)
        box((side*.177,1.39,-.136),(.059,.047,.044),TEAM)
    # Stencil 04 in raised pale enamel. Keep the ID visible above the equipment.
    for row, bits in enumerate(('1110101','1010101','1010111','1010001','1110001')):
        for col, bit in enumerate(bits):
            if bit == '1':
                box((.086-col*.011,1.375-row*.013,-.214),(.0112,.0131,.004),PEARL)
    for j in range(3):
        box((-.063,1.367-j*.02,-.213),(.06,.009,.006), TEAM if j<2 else SLATE)
    for s in (-1,1):
        m.joint('Pelvis')
        for z in (-.106,.085):
            box((s*.175,1.0,z), (.107,.138,.113), LEATHER)
            box((s*.175,1.037,z), (.118,.053,.121), RUBBER)
            box((s*.175,1.01,z*1.59), (.037,.035,.013), ALLOY)
        m.joint('Spine')
        rod((s*.132,1.169,-.162),(s*.168,1.479,-.083),(.034,.028),RUBBER, PIPE,flat=True)
        box((s*.133,1.414,-.14),(.064,.061,.052),ALLOY,rot(-13))
        box((s*.133,1.414,-.17),(.045,.034,.015), SOOT)
        box((s*.138,1.192,-.185),(.105,.124,.075), LEATHER)
        box((s*.138,1.229,-.192),(.112,.046,.081), RUBBER)
        rod((s*.084,1.099,.192),(s*.084,1.48,.192), .073,ALLOY, HARD,12)
        for j in (1.131,1.356,1.40):
            rod((s*.084,j,.192),(s*.084,j+.03,.192), .077,SOOT)
        rod((s*.084,1.48,.192),(s*.084,1.521,.192),.033,BRASS)
        m.armor_leg(s, YELLOW, SUIT)
        i=str(s)
        a,e,w = (m.pivot[b+i] for b in ('Upper','Lower','Hand'))
        m.joint('Upper'+i)
        rod(a+Y*.018,e,(.086,.094),SUIT,SLEEVE,12)
        oval(a,(.19,.18,.215),STEEL)
        box(a+X*s*.043,(.128,.158,.214),YELLOW,rot(0,0,s*11))
        box(a+X*s*.064-Y*.026,(.114,.041,.224),TEAM,rot(0,0,s*11))
        rod(a.lerp(e,.58),a.lerp(e,.72), (.091,.098),LEATHER)
        m.joint('Lower'+i)
        oval(e,(.145,.149,.15),SOOT)
        rod(e,w,.076,SUIT_L,SLEEVE)
        rod(e.lerp(w,.49),e.lerp(w,.79),.074,SLATE,HARD)
        rod(e.lerp(w,.82),w,.066,RUBBER)
        m.joint('Hand'+i)
        if s<0:
            oval(w-Z*.053, (.122,.128,.113), SOOT)
            rod(w+Y*.053+Z*.043,w+Y*.053-Z*.178,.037, STEEL,PIPE,12)
            rod(w+Y*.053-Z*.14,w+Y*.053-Z*.197,.047,RUBBER,HARD,12)
            rod(w+Y*.053-Z*.193,w+Y*.053-Z*.199,.037,PEARL)
            for j in range(4):
                rod(w+V((.045,.049,-.095+j*.024)),w+V((.05,-.009,-.097+j*.024)),.014, RUBBER)
        else:
            oval(w+V((-.008,-.049,-.016)),(.106,.134,.121), SOOT)
            for j in range(4):
                cable([w+V((.017,-.064,j*.025-.052)),w+V((-.008,-.13,j*.025-.052)),
                       w+V((-.034,-.142,j*.025-.058))],[.021,.015,.012],RUBBER)
            rod(w+V((-.04,-.02,-.04)), w+V((-.056,-.078,-.073)),.022,SOOT)
    m.joint('Spine')
    box((0,1.285,.227),(.106,.338,.106),STEEL)
    box((0,1.318,.281),(.091,.213,.023),SOOT)
    for j in range(3):
        box((0,1.38-j*.026,.296),(.046,.014,.007),TEAM)
    rod((-.14,1.414,.183),(-.16,1.693,.192),.007,SOOT)
    rod((0,1.434,0),(0,1.558,0),.134,STEEL,PIPE,16)
    rod((0,1.491,0),(0,1.519,0),.146,YELLOW,PIPE,16)
    m.joint('Head')
    oval((0,1.659,0), (.31,.318,.331), SOOT, sides=18)
    oval((0,1.685,.003), (.32,.27,.346), YELLOW, sides=18)
    oval((0,1.676,-.063), (.325,.168,.291), STEEL, sides=18, profile=HARD)
    oval((0,1.674,-.068), (.321,.128,.298), RUBBER, sides=18, profile=HARD)
    oval((0,1.672,-.08), (.31,.105,.289), GLOW, sides=18, profile=HARD)
    box((0,1.584,-.156),(.109,.117,.102),SOOT,rot(-14))
    for j in range(4):
        box((0,1.559+j*.015,-.211), (.064,.006,.012),ALLOY)
    for s in (-1,1):
        rod((s*.146,1.663,-.009),(s*.18,1.663,-.009),.066,STEEL,HARD,12)
        rod((s*.175,1.663,-.009),(s*.188,1.663,-.009),.043,SOOT,HARD,12)
        rod((s*.068,1.58,-.094),(s*.094,1.563,-.19),.045,STEEL,PIPE,12)
        for j in range(4):
            rod((s*.094,1.56,-.19-j*.009),(s*.094,1.56,-.195-j*.009),.041,
                ALLOY if j==0 else SOOT,PIPE,12)
        cable([(s*.111,1.56,-.156),(s*.145,1.504,-.15),(s*.179,1.48,-.083),
               (s*.166,1.511,.016),(s*.096,1.573,.096)],.015,RUBBER)
    m.animate()
    return m


def claw(m, root, s, size, color, tip):
    """Curled, splayed digits follow a palm and turn inward at the nail bed."""
    palm = root + V((0, -.073, -.023))*size
    m.oval(palm, (.108*size, .184*size,.105*size), color, rot(15))
    for j in range(5):
        x = (j-2)*s
        reach = (.147 + .053*cos(x*1.063))*size
        a = palm + V((x*.02, -.021, -.014))*size
        b = a + V((x*.022, -.045, -.063 if j==0 else -.04))*size
        c = a + V((x*.031, -reach/size, -.072 if j else -.114))*size
        m.cable([a, b, c], [.021*size,.019*size,.012*size],color)
        m.cable([c,c+V((0,-.034,.018))*size,c+V((-.018*s,-.053,.084))*size],
                [.014*size,.011*size,.001*size],tip)


def organic(m, blind):
    """Load-bearing bone, offset muscle bundles, fascia, worn cloth and exposed nails."""
    rod, oval, cable, box = m.tube, m.oval, m.cable, m.hull
    high, low = (CHALK,ASH) if blind else (MEAT,INK)
    m.joint('Pelvis')
    top, knee, ankle = m.leg
    oval((0,top+.016,0),(.349,.241,.257),low)
    for s in (-1,1):
        i=str(s)
        hip,k,ft,arm,el,wrist = [m.pivot[b+i] for b in ('Thigh','Shin','Foot','Upper','Lower','Hand')]
        m.joint('Thigh'+i)
        rod(hip,k,.087,low,TENDON)
        rod(hip+X*s*.034,k+V((s*.02,.008,-.048)),(.076,.092),
            high if blind or s>0 else SUIT,TENDON,10,grit=.18)
        rod(hip-X*s*.034,k+V((-s*.02,.024,.009)),.06,low if blind else MEAT,TENDON)
        for j in (-1,1):
            rod(hip+V((s*.078,0,j*.046)),k+V((s*.047,.016,j*.034)),.019,SCAR if blind else INK,TENDON)
        if not blind:
            rod(hip,hip.lerp(k,.29),.119,SUIT if s<0 else RUBBER,SLEEVE)
            box(hip+V((s*.098,-.096,0)),(.072,.168,.128),LEATHER)
            for j in range(3):
                a = hip+V((s*.052,-.104,.059-j*.06))
                cable([a,a+V((s*.083,-.122,0)),a+V((s*.089,-.21-j*.081,.034))],
                      [.05,.028,.003],SLATE if j%2 else SUIT)
        m.joint('Shin'+i)
        oval(k,(.13,.17,.141),high)
        a=k.lerp(ft,.57)+Z*.076
        cable([k,a,ft],[.064,.047,.038],low)
        rod(k+Z*.043,a+Z*.036,.055,high,TENDON)
        cable([k-Z*.033,a-Z*.04,ft-Z*.015],[.036,.021,.029],high)
        if blind:
            cable([k+Z*.036,k+V((.046*s,-.029,.139)),k+V((.057*s,.024,.265))],
                  [.046,.034,.001],BONE)
        else:
            box(k-Z*.051,(.118,.129,.086),STEEL)
            if s<0:
                rod(ft,ft.lerp(k,.38),.075,SOOT,HARD)
                rod(ft+Y*.121,ft+Y*.158,.083,YELLOW)
        m.joint('Foot'+i)
        oval(ft-Z*.043, (.142,.17,.256), low if s>0 or blind else SOOT)
        for j in (-1,0,1):
            a=ft+V((j*.037,-.011,-.101))
            b=a+V((j*.039,-.034,-.093))
            cable([a,b,b+V((j*.013,-.043,-.076))],[.033,.022,.002],BONE)
        m.joint('Upper'+i)
        oval(arm,(.189,.202,.219),low if blind else INK)
        rod(arm,el,.061,MEAT if blind else INK)
        rod(arm+V((s*.038,0,.031)),el+Z*.028,.074,high,TENDON,12,grit=.15)
        rod(arm-Z*.061,el-Z*.034,.049,low,TENDON)
        for j in (-1,1):
            cable([arm+V((s*.089,0,j*.041)),arm.lerp(el,.54)+V((s*.082,0,j*.035)),
                   el+V((s*.047,.014,j*.029))],[.009,.019,.011],BONE if blind else TISSUE)
        if not blind and s<0:
            box(arm+X*s*.052,(.16,.172,.231),RUST,rot(0,0,s*15))
            box(arm+X*s*.063-Y*.031,(.154,.026,.235),YELLOW,rot(0,0,s*15))
            rod(arm.lerp(el,.18),arm.lerp(el,.36),.094,SLATE,SLEEVE)
        m.joint('Lower'+i)
        oval(el,(.124,.158,.147),high)
        rod(el,wrist,.051,INK)
        rod(el+X*s*.029,wrist+X*s*.009,.07,high,TENDON,12,grit=.15)
        for j in (-1,0,1):
            cable([el+V((s*j*.042,0,-.049)),el.lerp(wrist,.57)+V((s*j*.041,0,-.057)),
                   wrist+V((s*j*.016,0,-.027))],[.023,.014,.008],low if j else SCAR)
        cable([el,el+V((.037*s,.071,.082)),el+V((.047*s,.133,.151))],[.047,.031,.002],BONE)
        m.joint('Hand'+i)
        claw(m,wrist,s,1.13 if blind else (1.4 if s>0 else .93), high,BONE if not blind else INK)


def fang(m, root, delta, radius):
    tip=V(delta)
    # Enamel curves back towards the throat, with uneven lengths and wear.
    wear=sin(root.x*187+root.y*73+root.z*101)
    tip *= .94+.14*wear
    tip += X*(.007*wear)
    m.cable([root,root+tip*.24-Z*.011,root+tip*.65-Z*.016,root+tip],
            [radius*.82,radius,radius*.48,.0008],TOOTH,7)


def socket(m, center, r, iris=HOT, slant=0):
    """Recess a wet slit pupil behind a torn eye rim, with an offset catchlight."""
    c=V(center)
    q=rot(0,0,slant)
    def bulb(d,xyz,tint):
        m.oval(c-Z*(r*d), tuple(k*r for k in xyz),tint,q,10)
    bulb(0,(2.9,2.28,1.72),'0b050d')
    bulb(.51,(1.98,1.83,1.34),iris)
    bulb(1.12,(.56,1.32,.26),'070509')
    m.oval(c+V((-.31,.35,-1.18))*r,(.23*r,.31*r,.16*r),PEARL,sides=6)
    for s in (-1,1):
        arc=[c+q@V((1.22*cos(i*pi/5),s*.91*sin(i*pi/5),-.62))*r for i in range(6)]
        m.cable(arc,[k*r for k in (.22,.29,.21,.25,.17,.08)],SCAR if s<0 else ASH,6)


def gum(m, center, width, lift, depth, radius=.02):
    c=V(center)
    pts=[]
    for i in range(-6,7):
        t=i/6
        pts.append(c+V((t*width,t*t*lift+.003*sin(i*6.9),depth*t*t)))
    m.cable(pts,[radius*(1+.18*sin(i*4.2)) for i in range(13)],TISSUE)
    m.cable([p-Z*radius*.85 for p in pts],radius*.27,'b67768',5)


def mimic():
    m=Biped('mimic_warden',(1.035,.529,.09),.105,(.026,1.824,-.051),
            (.262,1.667,-.008),(.405,1.226,.079),(.357,.723,-.166))
    rod, oval, cable, box = m.tube, m.oval, m.cable, m.hull
    organic(m,False)
    m.joint('Spine')
    rod((0,1.036,0),(0,1.767,.042),(.233,.144),INK,
        [(0,.59),(.24,.47),(.39,.6),(.64,.91),(.8,1),(.94,.97),(1,.62)],14,grit=.14)
    rod((0,1.58,.117),(.033,1.909,-.081),.086,MEAT,TENDON)
    for j in range(9):
        oval((0,1.194+j*.069,.091+sin(j*.27)*.064),(.079,.073,.068),RUST if j%3 else ASH)
    for s in (-1,1):
        for j in range(6):
            y=1.285+j*.07
            w=.137+.024*j-.036*(j==5)
            cable([(0,y,.115),(w*s*.67,y+.033,.145),(w*s,y+.021,-.016),
                   (w*s*.79,y-.032,-.123),(.038*s,y-.076,-.155)],
                  [.032,.033,.028,.018,.005],ASH if j%2 else SCAR)
        for j in range(3):
            a=V((s*.156,1.658-j*.028,.075))
            cable([a,a+V((s*.121,.136,.084)),a+V((s*(.15+j*.081),.194-j*.075,.164)),
                   a+V((s*(.182+j*.098),.245-j*.116,.226))],[.052,.04,.027,.001],INK)
    # A torn piece of the unit's suit remains fastened over one side of the ribs.
    box((-.144,1.57,-.127),(.175,.267,.103),SLATE,rot(-12,-17,-16))
    box((-.129,1.601,-.187),(.102,.109,.018),SOOT,rot(-12,-17,-16))
    rod((-.145,1.688,-.121),(-.11,1.132,-.161),(.037,.019),LEATHER,PIPE,flat=True)
    cable([(-.169,1.631,-.169),(-.223,1.338,-.129),(-.243,.908,.017),(-.197,.74,.157)],
          [.036,.034,.017,.002],RUBBER)
    m.joint('Head')
    oval((.024,1.938,-.098),(.316,.339,.311),INK)
    oval((.023,2.003,-.083),(.319,.233,.34),RUST)
    oval((.028,1.969,-.124),(.334,.158,.302),SOOT,profile=HARD)
    oval((.028,1.958,-.143),(.305,.092,.299),GLOW,profile=HARD)
    # The stolen helmet is still working. One eye is pushing through its glass.
    socket(m,(.103,1.986,-.272),.038,'c7bf9b',-18)
    for j in range(4):
        a=V((.104,2.016,-.265))
        cable([a,a+V((j*.025-.055,.032,.022)),a+V((j*.055-.115,.065,.093))],
              [.012,.008,.002],TISSUE)
    gum(m,(.024,1.921,-.293),.113,.011,.018,.019)
    for j in range(5):
        a=V((-.046+j*.042,2.017,-.293+abs(j-1)*.016))
        cable([a,a+V((-.021,-.069,-.011)),a+V((.006,-.113,.006))],
              [.014,.009,.003],INK)
    for s in (-1,1):
        for j in range(4):
            root=V((s*(.126+.019*j),1.89-j*.043,-.189))
            cable([root,root+V((s*.126,.031,-.113)),root+V((s*.157,-.139,-.212)),
                   root+V((s*.077,-.31+.035*j,-.268))],[.033,.026,.013,.001],SCAR if j==0 else MEAT)
        for j in range(5):
            fang(m,V((.024+s*(.012+.021*j),1.925,-.299)),(-s*.019,-.103+.029*cos(j),.01),.015)
    m.joint('Jaw',(.027,1.902,-.143),'Head')
    oval((.032,1.776,-.222),(.215,.293,.126),'080307',rot(14))
    gum(m,(.024,1.651,-.259),.087,.053,.001,.018)
    for j in range(-3,4):
        fang(m,V((.024+j*.017,1.656+.003*j*j,-.264)),(-.004*j,.058+.023*sin(j),-.012),.011)
    for s in (-1,1):
        cable([(.024+s*.117,1.974,-.158),(.024+s*.117,1.834,-.269),
               (.024+s*.081,1.685,-.271),(.01,1.637,-.232)],[.052,.038,.029,.017],TISSUE)
        for j in range(6):
            a=V((.024+s*(.086-j*.006),1.868-j*.035,-.295))
            rod(a,a+V((-s*(.044+.018*sin(9*j+s)),-.024,.012)),.012,BONE,[(0,1),(1,.035)],6)
    m.animate()
    return m


def blind_stalker():
    m=Biped('blind_stalker',(.929,.486,.09),.112,(0,1.559,-.272),
            (.297,1.542,-.142),(.506,1.124,-.054),(.416,.668,-.566))
    rod, oval, cable, box = m.tube, m.oval, m.cable, m.hull
    organic(m,True)
    m.joint('Spine')
    rod((0,.91,0),(0,1.625,-.131),(.307,.212),ASH,
        [(0,.49),(.29,.38),(.54,.69),(.73,.94),(.91,1),(1,.62)],14,grit=.21)
    for j in range(10):
        y=1.071+j*.067
        z=.076-.018*abs(j-4)
        oval((0,y,z),(.114,.105,.143),CHALK)
        cable([(0,y,z+.018),(0,y+.029,z+.122),(0,y+.119,z+.229)],
              [.047,.022,.001],BONE)
    for s in (-1,1):
        rod((s*.06,1.024,0),(s*.12,1.612,-.244),.086,ASH,TENDON)
        for j in range(6):
            y=1.222+j*.068
            w=.148+j*.028
            cable([(.046*s,y,.074),(s*w*.79,y+.051,.054),
                   (s*w,y+.05,-.116),(s*w*.78,y-.01,-.221-j*.009),(.014*s,y-.071,-.241-j*.009)],
                  [.043,.036,.029,.021,.012],CHALK)
    m.joint('Head')
    oval((0,1.612,-.355),(.341,.292,.426),ASH,rot(-21),14)
    # A hollow throat with ridged gums, overlapping skull plates and a second
    # set of needle teeth. The lower arc follows the jaw hinge independently.
    oval((0,1.46,-.495),(.303,.314,.261),'0a0309',sides=20)
    gum(m,(0,1.56,-.674),.157,.035,.071,.026)
    # Stretched skin over the missing eye sockets, gathered at a central scar.
    for s in (-1,1):
        for j in range(3):
            a=V((s*.012,1.616+.031*j,-.664+.021*j))
            cable([a,a+V((s*.071,.033,-.002)),a+V((s*.15,.071,.087)),
                   a+V((s*.21,.026,.21))],[.007,.026,.018,.004],'967365' if j else ASH)
    for j in range(6):
        a=V((0,1.59+j*.038,-.703+j*.028))
        cable([a-X*.035+Y*.006,a-Z*.003,a+X*.039-Y*.01],[.003,.005,.003],MEAT,5)
    for j in range(5):
        z=-.645+j*.035
        y=1.57+j*.051
        w=.184-.012*j
        cable([(-w,y+.086,z+.167),(-w*.83,y+.059,z+.037),(0,y,z),
               (w*.81,y+.053,z+.037),(w,y+.092,z+.167)],
              [.048,.061,.053,.057,.034],CHALK if j%2 else BONE,14)
    for s in (-1,1):
        m.joint('Head')
        cable([(s*.12,1.69,-.506),(s*.167,1.546,-.58),(s*.143,1.408,-.578),
               (s*.091,1.345,-.559)],[.06,.046,.03,.012],MEAT,12)
        for j in range(6):
            a=V((s*(.012+j*.025),1.551+.035*(j/5)**2,-.685+.063*(j/5)**2))
            fang(m,a,(s*(.015-.006*j),-.077-.062*sin(j*8.4+s)**2,.024),.017)
            fang(m,a+Z*.048-Y*.014,(-s*.015,-.063,.028),.011)
        # Swept ear fins with branching cartilage.
        m.joint('Ear'+str(s),(s*.102,1.601,-.338),'Head')
        root=V((s*.122,1.595,-.37))
        for j in range(10):
            u=j/9
            end=V((s*(.575-.214*u),1.82-.37*u,-.26-.18*u))
            mid=root.lerp(end,.63)+Y*.089
            cable([root,mid,end],[.065,.041,.002],MEAT if j%3 else TISSUE,8)
            if j%2==0:
                cable([root-Z*.043,mid-Z*.039,end-Y*.065],[.022,.015,.002],CHALK)
        cable([root,root+V((s*.27,.242,-.022)),root+V((s*.53,.334,.16))],
              [.045,.034,.001],BONE,10)
    m.joint('Jaw',(0,1.534,-.362),'Head')
    oval((0,1.348,-.48),(.266,.152,.277),INK,rot(-7))
    gum(m,(0,1.309,-.641),.139,.049,.072)
    for s in (-1,1):
        cable([(s*.14,1.48,-.389),(s*.14,1.34,-.552),(s*.081,1.302,-.612),(0,1.288,-.642)],
              [.04,.047,.043,.028],CHALK,12)
        for j in range(6):
            a=V((s*(j+.46)*.021,1.31+.047*(j/5)**2,-.643+j*.011))
            fang(m,a,(-s*j*.004,.059+.042*cos(j*3.9+s)**2,.003),.014)
        for j in range(3):
            a=V((s*(.035+j*.03),1.31,-.61+j*.017))
            cable([a,a-Y*.08+Z*.02,a-Y*(.12+.072*j)+Z*.07],[.005,.003,.0006],'8e837c',5)
    m.joint('Tongue',(0,1.392,-.563),'Jaw')
    cable([(0,1.39,-.548),(-.022,1.376,-.633),(.008,1.348,-.712),
           (.057,1.292,-.739),(.056,1.204,-.722)],[.047,.044,.031,.022,.005],TISSUE,10)
    cable([(-.016,1.401,-.627),(.011,1.378,-.71),(.061,1.304,-.756),
           (.035,1.231,-.773)],[.009,.011,.008,.001],SCAR)
    m.animate()
    return m


def watcher():
    m=Model('ceiling_watcher')
    rod, box, oval, cable=m.tube,m.hull,m.oval,m.cable
    m.joint('Shell',(0,-.223,0),'Anchor')
    oval((0,-.284,0),(.651,.411,.574),INK)
    oval((0,-.23,0),(.557,.428,.469),STEEL,profile=HARD)
    box((0,-.149,0),(.393,.298,.364),SOOT)
    for j in range(6):
        ang = (j+.5)*tau/6
        u=V((sin(ang),0,cos(ang)))
        v=u.cross(Y)
        a=u*.176-Y*.27
        b=u*.435-Y*(.33+.06*cos(ang))
        c=u*.739-Y*.078+v*.119
        m.joint('Femur'+str(j),a,'Shell')
        oval(a,(.194,.174,.161),ALLOY)
        rod(a,b,.057,INK)
        rod(a.lerp(b,.16),b,.077,RUST,HARD,flat=True)
        for z in (.69,.79):
            rod(a.lerp(b,z),a.lerp(b,z+.061),.081,YELLOW,flat=True)
        m.joint('Tibia'+str(j),b,'Femur'+str(j))
        oval(b,(.143,.134,.138),SOOT)
        rod(b,c,.046,STEEL)
        rod(b,b.lerp(c,.63),.068,SLATE,HARD,flat=True)
        rod(b-v*.05,c-v*.046,.019,ALLOY)
        cable([a,b-Y*.112,c-Y*.087,c],[.023,.017,.012,.012],MEAT)
        m.joint('Hook'+str(j),c,'Tibia'+str(j))
        oval(c,(.106,.097,.122),INK)
        for s in (-1,1):
            cable([c+v*s*.025,c+u*.096-Y*.073+v*s*.036,c+u*.183-Y*.049+v*s*.053,
                   c+u*.213+Y*.078+v*s*.061],[.027,.032,.018,.002],BONE)
    m.joint('Shell')
    for s in (-1,1):
        cable([(s*.18,-.22,.02),(s*.205,.015,.014),(s*.162,.28,0),(s*.18,.42,.08)],
              [.044,.029,.023,.014],RUBBER)
    m.joint('Lens',(0,-.298,-.034),'Shell')
    oval((0,-.361,-.11),(.454,.389,.402),RUST,rot(-20))
    oval((0,-.416,-.126),(.381,.338,.401),SOOT,rot(-20),16)
    d=V((0,-.438,-.899))
    p=V((0,-.411,-.148))
    for i,(r,color) in enumerate(((.161,ALLOY),(.151,SOOT),(.142,STEEL),(.142,RUBBER),
                                  (.115,HOT),(.099,BLACK),(.077,MEAT),(.066,HOT),(.042,BLACK))):
        rod(p+d*(.147+i*.025),p+d*(.179+i*.025),r,color,PIPE,20)
    # The old rangefinder flexes as an iris. Opposing claws close in sequence.
    for j in range(17):
        a=tau*j/17
        radial=X*cos(a)+V((0,.899,-.438))*sin(a)
        root=p+d*.186+radial*.158
        cable([p+d*.29+radial*.13,p+d*.334+radial*.101,p+d*.369+radial*.042],
              [.034,.019,.004],TISSUE if j%3 else SCAR)
        if j%4==0:
            m.joint('Iris'+str(j),root,'Lens')
        cable([root,root+radial*.067+d*.116,root+radial*.032+d*.239,
               root-radial*(.051+.038*sin(3.4*j))+d*(.283+.046*cos(j))],
              [.032,.025,.014,.001],BONE if j%3 else TISSUE)
        m.joint('Lens')
    oval(p+d*.38,(.083,.087,.046),'060409',rot(-26))
    oval(p+d*.402+X*.013+Y*.006,(.013,.021,.01),PEARL)
    for j in range(8):
        t=tau*j/8
        a=p+d*.114+X*(.186*sin(t))+V((0,.89,-.43))*(.183*cos(t))
        rod(a,a+d*.041,.024,STEEL)
        rod(a+d*.04,a+d*.051,.017,HOT)
    for j in range(9):
        t=tau*j/9
        u=V((sin(t),0,cos(t)))
        a=u*.173-Y*.396
        m.joint('Wire'+str(j),a,'Shell')
        length=.474+.169*cos(j*2.16)
        cable([a,a+u*.06-Y*.156,a+u*.047-Y*length*.67,a+u*.034-Y*length],
              [.027,.023,.012,.004],MEAT if j%2 else STEEL)
        oval(a+u*.034-Y*length,(.014,.032,.017),HOT if j%2 else ALLOY)

    def pose(t):
        fast = name=='Sprint'
        mvt = 0 if name=='Idle' else 1
        q={'Shell':rot(0,4*sin(t),2*cos(t)), 'Lens':rot(7*sin(t), 13*cos(t)+9*sin(3*t)**9, 8*sin(2*t))}
        for j in range(0,17,4):
            a=tau*j/17
            q['Iris'+str(j)] = Quaternion(X*sin(a)-Y*cos(a),.15*cos(2*t+a)-.09)
        for j in range(6):
            phase=t+j*pi
            q['Femur'+str(j)]=rot(6*mvt*sin(phase), (7*mvt+3)*cos(phase), 6*mvt*sin(phase))
            q['Tibia'+str(j)]=rot(-8*mvt*sin(phase), -7*mvt*cos(phase), -6*mvt*sin(phase))
        for j in range(9):
            q['Wire'+str(j)]=rot((17 if fast else 7)*sin(2*t+j),0,9*cos(t+j))
        return (0, .012*cos(t), 0),q
    for name, length in [('Idle',3.6),('Walk',1.32),('Sprint',.73)]:
        m.clip(name,length,24,pose)
    return m


def split_mask(m,y,z,r):
    # A parasite has forced the respirator apart from the inside.
    m.oval((0,y-.082,z),(r*2,.23,.13),BLACK)
    m.joint('Jaw',(0,y-.059,z+.151),'Head')
    m.oval((0,y-.21,z+.015),(.32,.094,.163),ASH,rot(7))
    gum(m,(0,y-.195,z-.054),r,.029,.021,.031)
    m.joint('Head')
    gum(m,(0,y,z-.054),r,.006,.024,.027)
    for s in (-1,1):
        for j in range(6):
            a=V((s*r*(j+.45)/6,y,z-.056))
            fang(m,a,(-s*.012,-.086-.061*sin(j+s)**2,.021),.019)
            m.joint('Jaw')
            fang(m,a-Y*.191,(s*.006,.057+.027*sin(j)**2,.011),.016)
            m.joint('Head')
        for j in range(3):
            a=V((s*r,y-.104+j*.052,z+.131))
            m.cable([a,a+V((s*(.06+.04*j),-.12,-.21)),a+V((s*.092,-.245,-.276)),
                     a+V((-s*.097,-.38-.053*j,-.184))],[.054,.033,.021,.001],TISSUE if j==1 else BONE,9)
        m.joint('Spine')
        for j in range(4):
            a=V((s*(.19+.106*j),1.83,.05))
            m.cable([a,a+Y*.31+Z*.09,a+V((s*.24,.67-.064*j,.144))],[.076,.054,.002],BONE)
        m.joint('Head')


def breacher():
    m = Biped('breacher',(1.064,.568,.1233),.173,(0,1.966,-.152),
              (.423,1.783,-.036),(.532,1.338,0),(.537,.978,-.289))
    box,rod,oval,cable=m.hull,m.tube,m.oval,m.cable
    m.joint('Pelvis')
    box((0,1.095,0),(.673,.313,.462),SOOT)
    box((0,1.124,0),(.719,.146,.494),STEEL)
    box((0,1.128,-.249),(.227,.118,.065),LEATHER)
    m.joint('Spine')
    rod((0,1.077,0),(0,1.971,0),(.482,.3),INK,
        [(0,.69),(.39,.75),(.67,1),(.86,.989),(1,.58)],14)
    for j in range(4):
        box((0,1.251+j*.091,-.201-j*.019),(.439+j*.071,.124,.146),STEEL,rot(-14))
    box((0,1.735,-.211),(.773,.331,.254),RUST,rot(-12))
    box((0,1.69,-.328),(.594,.193,.107),SOOT,rot(-12))
    for j in range(-5,6):
        box((j*.044,1.697,-.386),(.021,.103,.023),HOT if abs(j)<3 else MEAT,rot(-12,0,-22))
    box((0,1.689,.289),(.528,.591,.232),RUBBER)
    for j in range(6):
        box((0,1.462+j*.066,.409),(.369,.034,.026),HOT if j%3==0 else STEEL)
    for s in (-1,1):
        m.joint('Spine')
        x=s*.253
        rod((x,1.326,.257),(x,2.241,.257),.112,STEEL,HARD,12)
        for j in range(4):
            rod((x,2.078+j*.055,.257),(x,2.106+j*.055,.257),.119,RUST if j==1 else SOOT)
        rod((x,2.22,.257),(x,2.281,.257),.087,BLACK)
        for j in range(3):
            cable([(s*.078,1.955,-.089),(s*(.231+j*.031),2.073+j*.027,.022),
                   (x,1.951,.256)],[.035,.032,.032],STEEL if j!=1 else RUST)
        m.armor_leg(s, RUST, LEATHER,1.37)
        i=str(s)
        a,e,w=(m.pivot[b+i] for b in ('Upper','Lower','Hand'))
        m.joint('Upper'+i)
        rod(a,e,.134,MEAT,SLEEVE,12)
        for j in (-1,1):
            rod(a+Z*j*.102,e+Z*j*.108,.042,STEEL)
            rod(a+Z*j*.11,a.lerp(e,.64)+Z*j*.111,.059,SOOT)
        oval(a,(.424,.443,.508),STEEL)
        box(a+Y*.078+X*s*.05,(.413,.321,.54),RUST,rot(0,0,-s*18))
        box(a+Y*.078+X*s*.05-Z*.249,(.336,.229,.082),STEEL,rot(0,0,-s*18))
        for j in (-1,0,1):
            box(a+Y*.078+X*(s*.05+j*.083)-Z*.291,(.044,.169,.013),YELLOW,rot(0,0,-s*33))
        for j in (-1,1):
            rod(a+X*s*.206+Z*j*.167,a+X*s*.28+Z*j*.167,.034,ALLOY,PIPE,6)
        m.joint('Lower'+i)
        oval(e,(.268,.284,.293),SOOT)
        if s<0:
            rod(e,w,.159,STEEL,HARD,12)
            rod(e.lerp(w,.19),e.lerp(w,.49),.168,RUST,HARD,12)
            rod(w,w.lerp(e,.19),.15,SOOT,PIPE,12)
            m.joint('Hand'+i)
            claw(m,w,s,1.87,MEAT,ALLOY)
        else:
            # A hydraulic ram incorporates a battered yellow thrust plate and six studs.
            d=(w-e).normalized()
            tangent=X.cross(d).normalized()
            rod(e-d*.126,w+d*.054,.185,SOOT,PIPE,12)
            for j in range(5):
                rod(e+d*(j*.064),e+d*(j*.064+.033),.209,RUST if j==1 else STEEL,PIPE,12)
            for j in range(6):
                n=tangent*cos(tau*j/6)+X*sin(tau*j/6)
                rod(e+n*.204,w+n*.204,.021,ALLOY)
                rod(e+n*.205,e+n*.205+d*.228,.039,STEEL)
            m.joint('Hand'+i)
            rod(w-d*.101,w+d*.05,.231,LEATHER,HARD,12)
            rod(w+d*.032,w+d*.218,.156,ALLOY,PIPE,12)
            rod(w+d*.143,w+d*.32,.249,YELLOW,PIPE,flat=True)
            rod(w+d*.213,w+d*.336,.238,STEEL,PIPE,flat=True)
            for j in range(6):
                n=tangent*(.14 if j<3 else -.14)+X*((j%3-1)*.134)
                rod(w+n+d*.311,w+n+d*.393,.045,ALLOY,[(0,1),(.6,1),(1,.62)],6)
    m.joint('Head')
    oval((0,2.082,-.194),(.399,.532,.444),INK)
    oval((0,2.152,-.249),(.46,.389,.409),STEEL,rot(-9))
    oval((0,2.192,-.282),(.469,.188,.417),RUST,rot(-9),profile=HARD)
    oval((0,2.09,-.414),(.378,.174,.123),BLACK)
    for s in (-1,1):
        for j in range(3):
            socket(m,(s*(.044+.049*j),2.072+j*.012,-.469+.014*j),.027-.005*j,HOT,s*17)
        cable([(s*.006,2.111,-.501),(s*.123,2.146,-.47),(s*.214,2.101,-.365),
               (s*.232,1.928,-.312)],[.01,.039,.049,.006],ASH,9)
        cable([(s*.135,1.963,-.333),(s*.224,1.939,-.246),(s*.207,1.997,-.118)],.043,SOOT)
    split_mask(m,2.006,-.51,.169)
    box((0,1.979,-.391),(.331,.163,.138),SOOT,rot(18))
    for j in range(-3,4):
        box((j*.039,1.977,-.461),(.023,.128,.021),ALLOY,rot(18))
    m.animate()
    return m



def hull_crawler():
    """Low, fast carapace scavenger with glowing sensor stalks and shearing mandibles."""
    m = Biped('hull_crawler', (.50, .285, .075), .145, (0, .79, -.34),
              (.265, .74, -.08), (.385, .47, -.20), (.365, .20, -.38))
    rod, oval, cable, box = m.tube, m.oval, m.cable, m.hull
    organic(m, False)
    m.joint('Spine')
    # Hunched rusted carapace over a wet exposed abdomen.
    rod((0, .54, .02), (0, 1.0, -.15), (.25, .20), INK,
        [(0, .6), (.3, .7), (.6, .95), (.85, 1), (1, .55)], 12, grit=.18)
    oval((0, .60, -.20), (.22, .17, .22), MEAT)
    for j in range(5):
        c = V((0, .655+j*.078, -.035-j*.035))
        oval(c, (.30-j*.022, .10, .35-j*.019), RUST if j % 2 else '5a6a55', rot(-24))
        box(c+V((0, .052, -.045)), (.17 if j not in (1, 3) else .23, .05, .10), STEEL, rot(-24))
    box((0, .80, -.01), (.33, .025, .06), YELLOW, rot(-24))
    box((0, .72, -.08), (.34, .02, .05), YELLOW, rot(-24))
    for j in range(4):
        a = V((0, .86+j*.075, .08-j*.08))
        rod(a, a+V((0, .13-.01*j, -.06)), .034, BONE if j % 2 else ALLOY, [(0, 1), (1, .05)], 6)
    for s in (-1, 1):
        for j in range(4):
            cable([(s*.06, .71+j*.054, -.19), (s*(.17-j*.012), .67+j*.058, -.31),
                   (s*.19, .63+j*.058, -.42)], [.036, .03, .02], MEAT if j % 2 else BONE)
    box((0, .70, -.315), (.20, .12, .05), STEEL)
    box((0, .70, -.348), (.15, .06, .02), HOT)
    m.joint('Head')
    oval((0, .845, -.43), (.295, .225, .32), '5a6a55', rot(-8))
    oval((0, .88, -.52), (.245, .12, .25), RUST, rot(-12))
    for s in (-1,1):
        for j in range(3):
            a=V((s*.13,.811,-.49+j*.073))
            cable([a,a+V((s*.22,.058,-.17)),a+V((s*(.345+j*.049),-.125,-.21)),
                   a+V((s*.26,-.308,-.31))],[.042,.032,.018,.001],CHALK if j==0 else MEAT)
    oval((0, .846, -.61), (.274, .159, .149), SOOT, rot(-8))
    gum(m,(0,.819,-.688),.101,.009,.028,.018)
    for j in range(-4,5):
        fang(m,V((.021*j,.817,-.689+.002*j*j)),(-.005*j,-.065,-.023),.011)
    for s in (-1, 1):
        m.joint('Head')
        socket(m,(s*.069,.875,-.657),.031,HOT,s*19)
        socket(m,(s*.031,.906,-.628),.015,'daab72',s*36)
        m.joint('Palp'+str(s),(s*.115,.81,-.64),'Head')
        a = V((s*.115, .81, -.64))
        cable([a, a+V((s*.085, -.035, -.10)), a+V((s*.04, -.09, -.185)),
               a+V((-s*.03, -.11, -.205))], [.042, .035, .025, .004], BONE if s > 0 else ALLOY)
        for j in range(3):
            b = a+V((s*(.04+j*.018), -.02-j*.028, -.04-j*.055))
            rod(b, b+V((-s*.035, .015, -.03)), .013, TOOTH, [(0, 1), (1, .05)], 6)
        cable([(s*.095, .94, -.4), (s*.16, 1.08, -.43), (s*.2, 1.18, -.34)],
              [.025, .016, .006], INK)
        oval((s*.2, 1.185, -.335), (.036, .036, .036), HOT)
    m.joint('Jaw', (0, .77, -.5), 'Head')
    gum(m,(0,.755,-.773),.116,.008,.037,.021)
    oval((0,.732,-.688),(.208,.101,.204),MEAT,rot(7))
    for s in (-1,1):
        root=V((s*.091,.745,-.598))
        cable([root,root+V((s*.045,-.112,-.074)),root+V((-s*.011,-.092,-.213)),
               root+V((-s*.08,-.007,-.239))],[.036,.032,.023,.001],BONE)
    oval((0, .748, -.58), (.20, .085, .23), INK, rot(-4))
    for j in range(-3, 4):
        a = V((j*.03, .765, -.78+abs(j)*.01))
        rod(a, a+V((j*.004, .055, -.02)), .014, TOOTH, [(0, 1), (1, .05)], 6)
    m.joint('Spine')
    for j in range(3):
        a = V((0, .56+j*.025, .14+j*.06))
        rod(a, a+V((0, .09, -.13+j*.04)), .036, RUST if j % 2 else STEEL, [(0, 1), (1, .1)], 6)
    m.animate()
    return m


def rust_brute():
    """Hulking boiler-chested dock warden with a piston hammer and split claw."""
    m = Biped('rust_brute', (1.10, .57, .125), .19, (0, 1.93, -.05),
              (.47, 1.79, 0), (.60, 1.30, -.02), (.58, .88, -.18))
    box, rod, oval, cable = m.hull, m.tube, m.oval, m.cable
    m.joint('Pelvis')
    box((0, 1.06, 0), (.70, .30, .48), SOOT)
    box((0, 1.085, 0), (.76, .12, .52), STEEL)
    box((0, 1.10, -.26), (.24, .14, .07), LEATHER)
    m.joint('Spine')
    oval((0, 1.52, 0), (.86, .88, .66), RUST, sides=14)
    oval((0, 1.55, .04), (.74, .72, .62), '5d4a36', sides=12)
    for j in range(4):
        y = 1.22+j*.17
        box((0, y, -.27-j*.008), (.66+j*.03, .085, .10), STEEL, rot(-8))
    box((0, 1.47, -.335), (.46, .40, .12), SOOT, rot(-6))
    box((0, 1.465, -.402), (.36, .28, .035), INK, rot(-6))
    for j in range(-3, 4):
        box((j*.046, 1.465, -.425), (.026, .25, .02), HOT if abs(j) < 2 else MEAT, rot(-6, 0, j*6))
    box((0, 2.21, -.05), (.22, .045, .24), STEEL, rot(-4))
    for s in (-1, 1):
        x = s*.23
        rod((x, 1.82, .20), (x, 2.28, .27), .085, STEEL, HARD, 12)
        rod((x, 2.24, .265), (x, 2.37, .278), .112, RUST, PIPE, 12)
        rod((x, 2.34, .276), (x, 2.43, .286), .098, SOOT)
        for j in range(3):
            rod((x, 2.0+j*.085, .24+j*.012), (x, 2.025+j*.085, .243+j*.012), .095, BRASS)
        cable([(s*.13, 1.82, -.20), (s*.26, 1.89, -.08), (s*.33, 1.88, .12)],
              [.032, .028, .028], STEEL)
        m.joint('Spine')
        m.armor_leg(s, '6b5a47' if s < 0 else '5d4a36', LEATHER, 1.42)
        i = str(s)
        a, e, w = (m.pivot[b+i] for b in ('Upper', 'Lower', 'Hand'))
        m.joint('Upper'+i)
        oval(a, (.435, .43, .46), RUST, rot(0, 0, -s*14))
        box(a+Y*.05+X*s*.04, (.40, .26, .50), STEEL, rot(0, 0, -s*14))
        for j in (-1, 0, 1):
            box(a+Y*.05+X*(s*.04+j*.095)-Z*.265, (.045, .20, .02), YELLOW, rot(0, 0, -s*14))
        rod(a+X*s*.12+Y*.25-Z*.02, a+X*s*.12+Y*.32-Z*.03, .055, BRASS)
        rod(a+X*s*.12+Y*.32-Z*.03, a+X*s*.12+Y*.335-Z*.03, .09, SOOT)
        m.joint('Lower'+i)
        oval(e, (.27, .28, .28), SOOT)
        if s < 0:
            rod(e, w, .15, STEEL, HARD, 12)
            rod(e.lerp(w, .15), e.lerp(w, .55), .17, RUST, HARD, 12)
            rod(e.lerp(w, .55), e.lerp(w, .67), .185, BRASS, HARD, 12)
            m.joint('Hand'+i)
            claw(m, w, s, 2.15, STEEL, BONE)
        else:
            d = (w-e).normalized()
            rod(e-d*.08, w+d*.02, .16, SOOT, PIPE, 12)
            for j in range(4):
                rod(e+d*(.05+j*.07), e+d*(.05+j*.07+.035), .195 if j != 1 else .215,
                    STEEL if j != 1 else RUST, PIPE, 12)
            m.joint('Hand'+i)
            rod(w-d*.07, w+d*.11, .24, RUST, HARD, 12)
            rod(w+d*.02, w+d*.29, .28, STEEL, PIPE, 8, flat=True)
            rod(w+d*.10, w+d*.22, .295, YELLOW, PIPE, 8, flat=True)
            perp = X.cross(d).normalized()
            rod(w+d*.18-perp*.32, w+d*.18+perp*.32, .17, SOOT, HARD, 12)
            for k in (-1, 1):
                rod(w+d*.18+perp*(k*.33), w+d*.18+perp*(k*.40), .195, STEEL, HARD, 12)
    m.joint('Head')
    oval((0, 2.04, -.09), (.355, .40, .41), SOOT, sides=12)
    oval((0, 2.10, -.24), (.41, .31, .24), ASH, rot(-10))
    oval((0, 2.155, -.29), (.43, .17, .21), RUST, rot(-10))
    oval((0, 2.06, -.34), (.39, .22, .15), BLACK)
    socket(m,(-.021,2.084,-.396),.061,HOT,23)
    gum(m,(0,1.991,-.453),.176,.006,.032,.027)
    for s in (-1, 1):
        for j in range(3):
            a=V((s*(.057+j*.031),2.177,-.373+j*.011))
            cable([a,a+V((s*.069,-.073,-.034)),a+V((s*.057,-.157,-.028)),
                   a+V((s*.09,-.207,-.107))],[.024,.031,.022,.002],CHALK if j==1 else ASH)
        rod((s*.16, 2.07, -.18), (s*.21, 2.19, -.10), .04, BRASS)
        rod((s*.21, 2.19, -.10), (s*.225, 2.25, -.09), .055, SOOT)
    m.joint('Jaw', (0, 1.94, -.23), 'Head')
    # Living furnace. A hinged lower mandible trails a nest of feed hoses.
    oval((0,1.827,-.379),(.41,.205,.207),MEAT,rot(-8))
    gum(m,(0,1.816,-.475),.189,.011,.046,.029)
    for i in range(-5,6):
        x=i*.034
        root=V((x,1.817,-.471+abs(i)*.009))
        fang(m,root,(-x*.17,.078+.047*sin(3*i+1)**2,-.026),.022)
    m.joint('Head')
    oval((0,1.92,-.364),(.38,.205,.179),BLACK)
    for j in range(-4,5):
        fang(m,V((j*.038,1.997,-.461+abs(j)*.007)),(-j*.006,-.096-.038*cos(j)**2,-.013),.023)
    for s in (-1,1):
        base=V((s*.182,2.084,-.192))
        cable([base,base+V((s*.19,.047,-.072)),base+V((s*.28,.26,-.09)),
               base+V((s*.214,.46,-.18)),base+V((s*.084,.58 if s<0 else .49,-.28))],
              [.106,.097,.078,.044,.002],BONE,13)
        for j in range(3):
            a=base+V((s*.247,.19+j*.069,-.111))
            cable([a,a+X*s*.117+Y*.056,a+X*s*(.17+.034*j)+Y*.204],[.05,.035,.001],CHALK)
        for j in range(4):
            a=V((s*(.139+.02*j),1.973,-.33))
            b=V((s*(.21+.051*j),1.64-.05*j,-.487))
            cable([a,a+V((s*.085,-.121,-.191)),b,b-Y*.113+Z*.057,
                   b-Y*(.27+j*.039)+Z*.24],[.038,.033,.026,.019,.003],MEAT if j%2 else TISSUE,9)
    m.joint('Spine')
    for i in range(12):
        a=tau*i/12
        r=V((cos(a),sin(a),0))
        p=V((0,1.465,-.415))+r*.228
        cable([p+Z*.062,p-Z*.042,p-r*.09-Z*.091],[.049,.034,.002],BONE if i%2 else BRASS)
    m.joint('Jaw')
    box((0, 1.93, -.25), (.26, .17, .16), SOOT, rot(12))
    for j in range(-2, 3):
        box((j*.045, 1.93, -.35), (.026, .12, .025), ALLOY, rot(12))
    m.animate()
    return m

def proof(models):
    """Re-import the GLBs into a disposable Blender session, including all skins."""
    import bpy
    assert bpy.app.background, "Proof renders require an isolated background Blender process"
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene=bpy.context.scene
    for k, m in enumerate(models):
        old=set(scene.objects)
        bpy.ops.import_scene.gltf(filepath=str(DEST / (m.name+'.glb')))
        added=set(scene.objects)-old
        rig=next(o for o in added if o.type=='ARMATURE')
        assert len(rig.data.bones)>=len(m.bones)
        for o in added:
            if o.parent is None:
                o.location.x += [-3.33,-1.91,-.41,1.41,3.44][k]
                o.location.z += 2.08 if m.name=='ceiling_watcher' else 0
                o.rotation_euler.z += radians(19 if k%2 else -16)
    scene.frame_set(1)
    bpy.ops.object.camera_add(location=(0,10,1.23),rotation=(pi/2,0,pi))
    scene.camera=bpy.context.object
    scene.camera.data.type='ORTHO'
    scene.camera.data.ortho_scale=9.9
    scene.world=bpy.data.worlds.new('Concrete')
    scene.world.color=(.107,.124,.138)
    for pos,color,power in [((-3,4,5),(1,.84,.69),430),((2,2,4),(.85,.91,1),310),((3,-2,5),(.78,.89,1),650)]:
        bpy.ops.object.light_add(type='AREA',location=pos)
        o=bpy.context.object
        o.rotation_euler=(V((0,0,1))-o.location).to_track_quat('-Z','Y').to_euler()
        o.data.energy=power
        o.data.size=5
        o.data.color=color
    scene.render.engine='CYCLES'
    scene.cycles.samples=3
    scene.cycles.use_denoising=True
    scene.render.resolution_x=2200
    scene.render.resolution_y=660
    scene.render.resolution_percentage=100
    scene.render.filepath=str(Path(tempfile.gettempdir())/'shift_end_rigs.png')
    bpy.ops.render.render(write_still=True)


if __name__=='__main__':
    dermis()
    cast=[mimic(),blind_stalker(),watcher(),breacher(),hull_crawler(),rust_brute()]
    if '--creatures-only' not in sys.argv:
        cast.insert(0,player())
    for character in cast:
        character.save()
    if '--proof' in sys.argv:
        proof(cast)

