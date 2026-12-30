"""Retro derelict sidearm, arc cutter, ammo crate and one-shot light surge models.
Run with: uv run --offline --with numpy tools/gear.py
"""
from math import cos, sin, tau
from environment import Mesh, INK, GUN, IRON, SCALE, ALLOY, OXIDE, OCHRE, BRASS, PAPER, RED, MATS

YELLOW = 'e99337'
STEEL = '839699'
RUBBER = '24211c'
RUST = '7a3f25'
MATS['Warm'] = 'ffd79a'


def rivet_gun():
    """Battered rivet sidearm. Muzzle points down -Z, grip below +Y."""
    m = Mesh()
    b, t = m.box, m.tube
    # Receiver and slide
    b(0, .125, -.10, .072, .086, .40, GUN, bevel=.018)
    b(0, .176, -.13, .054, .036, .33, IRON)
    b(0, .183, -.02, .032, .012, .16, YELLOW)
    # Barrel and muzzle brake
    t((0, .135, -.27), (0, .135, -.45), .027, STEEL, steps=12)
    t((0, .135, -.43), (0, .135, -.49), .038, BRASS, steps=12)
    for z in (-.447, -.463, -.479):
        t((0, .135, z), (0, .135, z-.007), .047, SOOT := '211d19', steps=12)
    # Rivet drum
    t((0, .122, .045), (0, .122, -.045), .072, OXIDE, steps=14)
    t((0, .122, .036), (0, .122, .052), .054, BRASS, steps=12)
    t((0, .122, -.052), (0, .122, -.036), .054, BRASS, steps=12)
    for j in range(6):
        a = tau*j/6
        x, y = cos(a)*.048, .122+sin(a)*.048
        t((x, y, .028), (x, y, -.028), .014, IRON, steps=6)
    # Top rivet canister and rear sight
    t((0, .204, -.035), (0, .232, -.035), .031, BRASS, steps=10)
    b(0, .212, -.145, .03, .022, .04, IRON)
    b(0, .212, .055, .042, .028, .03, IRON)
    # Grip, backstrap and trigger guard
    b(0, -.015, .052, .066, .175, .088, '5b4632', bevel=.014)
    b(0, -.086, .066, .074, .034, .105, INK, bevel=.01)
    for j in range(4):
        b(0, -.045+j*.036, .099, .058, .013, .008, GUN)
    t((0, .05, .012), (0, .022, -.022), .011, STEEL, steps=6)
    t((0, .022, -.022), (0, .036, -.065), .012, STEEL, steps=6)
    b(0, .054, -.036, .022, .048, .018, IRON)
    # Lanyard ring
    t((0, -.09, .107), (0, -.118, .107), .015, BRASS, steps=8)
    for side in (-1,1):
        b(.028*side,.208,.028,.012,.041,.045,INK)
        b(.028*side,.218,.052,.006,.014,.004,PAPER,'Warm')
        for j in range(6):
            b(side*.039,.147,-.155+.033*j,.008,.042,.012,BRASS)
    m.export('rivet_gun')


def arc_cutter():
    """Industrial arc cutter with exposed coils and twin prongs. No cyberpunk trim."""
    m = Mesh()
    b, t, p = m.box, m.tube, m.pipe
    # Main body and rear receiver
    b(0, .14, -.02, .13, .155, .36, IRON, bevel=.03)
    b(0, .16, .01, .15, .065, .20, OXIDE)
    b(0, .155, .19, .095, .10, .23, GUN)
    b(0, .22, .02, .085, .026, .13, YELLOW)
    # Grip and forward hand guard
    b(0, -.015, .09, .09, .18, .10, '5b4632', bevel=.016)
    b(0, -.072, .104, .102, .034, .115, INK, bevel=.01)
    for j in range(4):
        b(0, -.03+j*.034, .147, .08, .012, .009, GUN)
    b(0, .025, -.08, .085, .05, .16, '5b4632')
    t((0, .085, .015), (0, .06, -.03), .014, STEEL, steps=6)
    b(0, .085, -.03, .026, .065, .024, IRON)
    # Back pressure cylinder
    t((0, .14, .27), (0, .14, .39), .063, OXIDE, steps=14)
    t((0, .14, .38), (0, .14, .41), .074, BRASS, steps=14)
    # Exposed induction coils on the barrel
    t((0, .15, -.19), (0, .15, -.47), .038, ALLOY, steps=12)
    for j in range(6):
        z = -.20-j*.048
        r = .091-j*.007
        t((0, .15, z), (0, .15, z-.024), r, BRASS if j % 2 else STEEL, steps=14)
    # Top handle rail and insulator
    b(0, .24, -.08, .07, .036, .28, RUST)
    for j in range(4):
        b(0, .262, -.17+j*.057, .092, .022, .026, INK)
    t((0, .245, .05), (0, .245, .10), .015, BRASS, steps=8)
    # Twin prongs around the arc gap
    for s in (-1, 1):
        b(s*.08, .15, -.47, .032, .065, .22, RUST, bevel=.01)
        b(s*.08, .15, -.50, .044, .045, .07, STEEL)
        t((s*.07, .15, -.58), (s*.048, .15, -.635), .023, OCHRE, steps=10)
        t((s*.048, .15, -.635), (s*.042, .15, -.66), .014, ALLOY, steps=8)
    # Emissive arc window, only lit once picked up in game
    b(0, .15, -.505, .125, .052, .034, OCHRE, 'Warm')
    b(0, .196, -.505, .092, .014, .10, OCHRE, 'Warm')
    for side in (-1,1):
        p([(side*.06,.122,.201),(side*.112,.187,.019),(side*.1,.205,-.24),
           (side*.064,.16,-.422)],.013,OXIDE,steps=8)
        b(side*.052,.224,.014,.019,.016,.12,ALLOY,'Warm')
    m.export('arc_cutter')


def ammo_box():
    m = Mesh()
    b, t, p = m.box, m.tube, m.pipe
    b(0, .13, 0, .43, .25, .29, INK, bevel=.026)
    b(0, .14, 0, .40, .165, .275, OXIDE)
    b(0, .266, 0, .445, .034, .30, GUN, bevel=.008)
    b(0, .18, -.145, .24, .10, .012, BRASS)
    for j in range(5):
        b(-.10+j*.05, .282, -.02, .03, .034, .03, PAPER)
    for x in (-.145, .145):
        for z in (-.09, .09):
            t((x, .282, z), (x, .31, z), .016, BRASS, steps=6)
    for j in range(4):
        t((.07+j*.045, .282, .04), (.07+j*.045, .36, .04), .017, BRASS, steps=8)
        t((.07+j*.045, .355, .04), (.07+j*.045, .372, .04), .012, IRON, steps=8)
    p([(-.13, .275, .105), (-.10, .38, .105), (.10, .38, .105), (.13, .275, .105)], .016, STEEL, steps=8)
    m.export('ammo_box')


def light_surge():
    """Emergency capacitor lantern: pull it once to wake every lamp for fourteen seconds."""
    m = Mesh()
    b, t, p = m.box, m.tube, m.pipe
    # Heavy base with carry terminals
    b(0, .075, 0, .32, .15, .25, GUN, bevel=.03)
    b(0, .16, 0, .27, .03, .20, YELLOW)
    b(0, .085, -.13, .20, .075, .018, IRON)
    for x in (-.10, .10):
        t((x, .18, 0), (x, .21, 0), .035, BRASS, steps=10)
    # Lantern core
    t((0, .21, 0), (0, .42, 0), .06, OCHRE, 'Warm', steps=14)
    t((0, .21, 0), (0, .245, 0), .085, IRON, steps=14)
    t((0, .40, 0), (0, .435, 0), .085, IRON, steps=14)
    # Protective cage
    for j in range(6):
        a = tau*j/6
        x, z = cos(a)*.082, sin(a)*.082
        t((x, .24, z), (x, .405, z), .012, STEEL, steps=6)
    for y in (.29, .355):
        for j in range(6):
            a, c = tau*j/6, tau*(j+1)/6
            p([(cos(a)*.09, y, sin(a)*.09), (cos((a+c)*.5)*.094, y+.008, sin((a+c)*.5)*.094),
               (cos(c)*.09, y, sin(c)*.09)], .008, BRASS, steps=6)
    # Retro cap and handle
    b(0, .45, 0, .17, .07, .17, GUN, bevel=.02)
    t((0, .48, 0), (0, .52, 0), .035, BRASS, steps=10)
    p([(-.11, .44, 0), (-.075, .555, 0), (.075, .555, 0), (.11, .44, 0)], .021, STEEL, steps=8)
    # Side pull lever and gauge
    b(.18, .25, 0, .035, .13, .05, OXIDE, bevel=.008)
    t((.18, .30, 0), (.23, .36, 0), .02, RED, steps=8)
    b(-.18, .23, 0, .03, .11, .11, IRON)
    b(-.188, .24, 0, .012, .055, .06, OCHRE, 'Light')
    m.export('light_surge')


if __name__ == '__main__':
    rivet_gun()
    arc_cutter()
    ammo_box()
    light_surge()
