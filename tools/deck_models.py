"""Build additional Sector 04 deck modules. Run uv run --offline --with numpy tools/deck_models.py."""
from math import cos, sin, pi, tau
import numpy as np
from environment import Mesh, INK, GUN, DARK, IRON, SCALE, ALLOY, OCHRE, OXIDE, PAPER, RED, BRASS

YELLOW = "d3a042"
RUBBER = "24211c"
STEEL = "706b60"


def finish(mesh, name, width, height, length, repeat=False):
    """Check geometry and leave the shared ends of repeating modules open."""
    all_points = []
    triangles = 0
    for points, normals, colors, uv, indices in mesh.surfaces.values():
        vertices = np.array(points)
        faces = np.array(indices).reshape(-1, 3)
        if repeat:
            on_end = abs(vertices[faces, 2].mean(axis=1)) > length / 2 - 1e-6
            faces = faces[~on_end]
            indices[:] = faces.ravel().tolist()
        a, b, c = vertices[faces].transpose(1, 0, 2)
        assert np.linalg.norm(np.cross(b-a, c-a), axis=1).min() > 1e-8
        assert np.isfinite(normals).all() and len(points) == len(colors) == len(uv)
        all_points.extend(points)
        triangles += len(faces)
    xyz = np.array(all_points)
    assert np.allclose(xyz.min(0), [-width / 2, 0, -length / 2]), xyz.min(0)
    assert np.allclose(xyz.max(0), [width / 2, height, length / 2]), xyz.max(0)
    mesh.export(name)
    print(f"{name}  {width} x {height} x {length} m   {triangles} triangles")


def tray():
    m = Mesh()
    for side in (-1, 1):
        x = side * .612
        m.box(x, .15, 0, .048, .22, 8, IRON)
        m.box(x, .241, 0, .076, .038, 8, SCALE)
        m.box(x, .057, 0, .076, .034, 8, GUN)
        for z in (-3, -1, 1, 3):
            m.box(x, .37, z, .058, .22, .094, IRON)
            m.box(x, .459, z, .065, .042, .183, GUN)
            m.box(side * .64, .15, z, .015, .134, .237, INK)
            m.box(side * .649, .15, z, .002, .101, .069, OCHRE)
    for i in range(16):
        z = -3.75 + i * .5
        m.box(0, .032, z, 1.248, .043, .059, IRON)
        if i % 4 == 0:
            m.box(0, .01, z, 1.18, .02, .082, SCALE)
    # Individual high-voltage sheaths and a sagging signal bundle underneath.
    strips = [(-.494, .066, INK), (-.352, .073, OXIDE), (-.196, .077, RUBBER),
              (-.057, .052, BRASS), (.062, .06, DARK), (.216, .083, GUN),
              (.362, .047, RED), (.493, .072, INK)]
    for x, r, color in strips:
        y = .053 + r
        m.tube((x, y, -4), (x, y, 4), r, color, steps=8)
    for z in (-2.91, -.91, 1.09, 3.09):
        m.box(0, .231, z, 1.157, .031, .068, SCALE)
        m.box(0, .251, z, .185, .021, .101, OCHRE)
    for i, color in enumerate((RUBBER, OXIDE, IRON)):
        x = .105 * i - .105
        pts = [(x + .025 * sin(j*pi/2), .315 - .039 * (j % 2), -4 + j)
               for j in range(9)]
        pts[1] = (x, .315, -3)
        pts[-2] = (x, .315, 3)
        m.pipe(pts, .028, color, steps=6)
    finish(m, "cable_tray", 1.3, .48, 8, repeat=True)


def walkway():
    m = Mesh()
    # Raised steel lattice leaves visible openings down to the utility trough.
    for i in range(27):
        m.box((i-13)*.16, .0085, 0, .026, .017, 8, GUN)
    for i in range(64):
        m.box(0, .026, -3.9375 + i * .125, 4.208, .018, .052,
              SCALE if i % 8 == 0 else STEEL)
    for side in (-1, 1):
        x = 2.204 * side
        m.box(2.177 * side, .0175, 0, .146, .035, 8, IRON)
        m.box(x, .088, 0, .046, .106, 8, OCHRE)
        for z in (-3, -1, 1, 3):
            m.box(x, .51, z, .069, .98, .072, OCHRE)
            m.box(x, .134, z, .091, .238, .171, GUN)
            m.box(x, .836, z, .076, .088, .079, INK)
            m.box(x, .911, z, .076, .048, .079, PAPER)
            m.box(x, .517, z, .087, .092, .124, OXIDE)
            m.box(x, 1.013, z, .09, .074, .1, YELLOW)
            m.tube((x - .045, .16, z), (x + .045, .16, z), .028, SCALE, steps=6)
        m.tube((x, 1.014, -4), (x, 1.014, 4), .035, YELLOW, steps=8)
        m.tube((x, .516, -4), (x, .516, 4), .024, IRON, steps=8)
        # Short black warning stripes on the inward-facing toe guard.
        for z in (-3.53, -1.53, .47, 2.47):
            for i in range(3):
                edge = side * 2.18
                a = z + i * .13
                m.face([(edge,.04,a), (edge,.04,a+.064), (edge,.136,a+.127),
                        (edge,.136,a+.063)], INK, normal=np.array([-side,0,0]))
    finish(m, "grated_walk", 4.5, 1.05, 8, repeat=True)


def hatch():
    m = Mesh()
    m.box(0, .015, 0, 2, .03, 2, GUN)
    m.box(0, .036, 0, 1.955, .012, 1.955, IRON)
    m.tube((0,.04,0), (0,.053,0), .856, INK, steps=40)
    m.tube((0,.053,0), (0,.059,0), .792, OCHRE, steps=40)
    m.tube((0,.059,0), (0,.062,0), .759, DARK, steps=40)
    # The inner edges of twelve shutter blades curl into the centre bushing.
    for i in range(12):
        angle = tau * i / 12
        def polar(r, y, delta):
            return (r * cos(angle + delta), y, r * sin(angle + delta))
        sector = tau / 12
        inner = [polar(.146,.064,delta+.39) for delta in (.027, sector-.027)]
        outer = [polar(.738,.064,delta) for delta in (.008, .255, sector-.008)]
        m.face([*inner, *outer[::-1]], (IRON, STEEL, "555e62")[i%3], normal=np.array([0,1,0]))
        m.tube(polar(.818,.053,0),polar(.818,.066,0),.025,ALLOY,steps=6)
    m.tube((0,.059,0), (0,.067,0), .132, GUN, steps=16)
    m.tube((0,.067,0), (0,.07,0), .074, BRASS, steps=8)
    for i in range(4):
        m.orient(i)
        m.box(0,.048,-.912,1.67,.012,.106,INK)
        for j in range(10):
            x = -.808 + j*.157
            m.face([(x,.055,-.865),(x+.086,.055,-.865),(x+.16,.055,-.959),
                    (x+.074,.055,-.959)], YELLOW, normal=np.array([0,1,0]))
        m.box(.903,.048,-.904,.099,.018,.099,INK)
        m.tube((.903,.057,-.904),(.903,.069,-.904),.036,SCALE,steps=6)
        for shift in (0.0,.125):
            for side in (-1,1):
                m.face([(0,.066,-.298-shift),(side*.172,.066,-.438-shift),
                        (side*.172,.066,-.523-shift),(0,.066,-.383-shift)],
                       YELLOW,normal=np.array([0,1,0]))
    finish(m, "drain_hatch", 2, .07, 2)


def pedestal(m):
    m.box(0,.085,0,1.35,.17,.70,INK,bevel=.03)
    m.box(0,.183,0,1.262,.047,.64,IRON,bevel=.015)
    for side in (-1,1):
        m.box(.527*side,1.04,-.156,.144,1.68,.242,IRON,bevel=.04)
        m.box(.527*side,1.21,-.028,.091,1.298,.028,GUN)
        m.box(.527*side,.365,-.139,.189,.34,.295,OCHRE,bevel=.024)
        for x in (.467,.585):
            m.tube((side*x,.204,.236),(side*x,.234,.236),.028,SCALE,steps=6)
    m.box(0,1.879,-.08,1.273,.142,.472,GUN,bevel=.04)
    m.box(0,1.884,.16,1.153,.071,.019,OCHRE)
    for i in range(8):
        x = -.551 + i * .133
        m.face([(x,1.849,.171),(x+.062,1.849,.171),(x+.124,1.919,.171),
                (x+.062,1.919,.171)],INK)


def dial(m,x,y,z,r):
    m.tube((x,y,z),(x,y,z+.049),r,GUN,steps=16)
    m.tube((x,y,z+.049),(x,y,z+.058),.85*r,PAPER,steps=16)
    for i in range(9):
        angle = -pi*.2 + i*pi*.175
        a,b = r*cos(angle),r*sin(angle)
        m.tube((x+a*.59,y+b*.59,z+.06),(x+a*.74,y+b*.74,z+.06),
               .029*r, RED if i<2 else INK, steps=4)
    m.tube((x,y,z+.063),(x+r*.37,y+r*.435,z+.063),r*.044,RED,steps=5)
    m.tube((x,y,z+.062),(x,y,z+.071),.103*r,INK,steps=6)


def breaker():
    m = Mesh()
    pedestal(m)
    m.box(0,1.085,-.013,1.09,1.43,.55,STEEL,bevel=.057)
    m.box(0,1.106,.265,.97,1.32,.034,GUN,bevel=.038)
    # Three ceramic bus insulators feed a ganged isolator lever.
    for x in (-.287,0,.287):
        m.tube((x,.192,.065),(x,.385,.065),.059,RUBBER,steps=8)
        m.tube((x,.225,.065),(x,.272,.065),.071,BRASS,steps=8)
        m.box(x,.646,.294,.061,.299,.021,BRASS)
        for j in range(4):
            m.box(x,.557+j*.044,.305,.136,.028,.036,PAPER,bevel=.008)
    m.box(0,1.113,.294,.76,.584,.035,INK,bevel=.044)
    for x in (-.231,0,.231):
        m.box(x,1.11,.316,.087,.436,.017,STEEL)
        m.box(x,1.11,.328,.035,.399,.009,INK)
    for x in (-.304,.304):
        m.box(x,1.018,.329,.064,.27,.03,OXIDE)
        m.tube((x,.913,.327),(x,.913,.35),.043,ALLOY,steps=6)
    m.box(0,1.15,.337,.691,.134,.026,RED,bevel=.02)
    for x in (-.271,.271):
        m.box(x,1.15,.349,.022,.104,.002,PAPER)
    dial(m,-.244,1.588,.274,.138)
    for i in range(3):
        m.box(.061+i*.127,1.604,.296,.103,.085,.035,INK,bevel=.012)
        m.box(.061+i*.127,1.604,.319,.067,.049,.016,("7a3223",OCHRE,"4e826c")[i])
    for x in (-.43,.43):
        for y in (.499,1.708):
            m.tube((x,y,.275),(x,y,.304),.023,ALLOY,steps=6)
    finish(m,"breaker_panel",1.35,1.95,.7)


def valve():
    m = Mesh()
    pedestal(m)
    for x in (-.341,.341):
        m.tube((x,.195,0),(x,1.15,0),.119,OXIDE,steps=12)
        for y in (.29,.83):
            m.tube((x,y,0),(x,y+.078,0),.158,GUN,steps=12)
            m.tube((x,y+.027,0),(x,y+.041,0),.163,BRASS,steps=12)
        m.tube((x,1.09,0),(x,1.622,0),.044,BRASS,steps=8)
        m.tube((x,1.622,0),(x,1.622,.162),.047,BRASS,steps=8)
        dial(m,x,1.622,.161,.131)
    m.tube((-.467,1.15,0),(.467,1.15,0),.164,OXIDE,steps=14)
    m.tube((0,1.15,-.236),(0,1.15,.228),.248,GUN,steps=20)
    m.tube((0,1.15,.221),(0,1.15,.275),.273,SCALE,steps=20)
    m.tube((0,1.15,.275),(0,1.15,.297),.173,INK,steps=16)
    m.tube((0,1.15,.297),(0,1.15,.342),.099,BRASS,steps=12)
    for i in range(10):
        x,y = .221*cos(i*tau/10),1.15+.221*sin(i*tau/10)
        m.tube((x,y,.274),(x,y,.302),.025,INK,steps=6)
    m.box(0,.521,.141,.382,.166,.036,GUN,bevel=.025)
    m.box(0,.521,.163,.328,.118,.012,ALLOY)
    m.box(-.05,.521,.175,.155,.032,.012,INK)
    finish(m,"pressure_valve",1.35,1.95,.7)


if __name__ == "__main__":
    tray()
    walkway()
    hatch()
    breaker()
    valve()
