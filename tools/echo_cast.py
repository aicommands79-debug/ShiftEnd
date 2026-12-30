"""SHIFT END Part II. Generate skinned survivor & experiment rigs with
blender -b --factory-startup -P tools/echo_cast.py

Uses the same Y-up articulated mesh writer as Part I. In the source rig a
performer's nose points toward -Z. EchoCast flips the rig to face local +Z.
"""
from pathlib import Path
import sys
from math import sin, cos, tau, exp, pi
sys.path.insert(0, str(Path(__file__).resolve().parent))
from characters import (Biped, V, X, Y, Z, rot, MATS, PIPE, HARD, SLEEVE,
                        TENDON, SOOT, RUBBER, ALLOY, STEEL, PEARL, BONE,
                        INK, SCAR, MEAT, TISSUE, TOOTH, linear, quat, fang, claw, gum)

MATS.update({
    'Composite': (.03, .58, 'ffffff', None),
    'Portrait': (.015, .64, 'ffffff', None),
    'Signal': (.18, .26, 'e3ffe8', '87eacf'),
    'Vitreous': (.16, .15, 'fff5cf', 'fce39a'),
    'Pharynx': (.02, .34, 'fe8352', 'f2310b'),
    'Pulse': (.03, .26, '8fffe8', '0ed0b6')
})
SIGNAL, EYE, FIRE, CYAN = '@Signal', '@Vitreous', '@Pharynx', '@Pulse'
ASH, SHADOW, LIVER, MILK = 'b59f91', '19171e', '662639', 'e3daba'


def anim(m, name):
    """Contact IK comes from Part I. Replace the upper tracks and time
    each new gesture independently of the footsteps."""
    m.name = name
    m.animate()
    del m.animations['Sprint']
    npc = name in ('derya', 'cem')
    if npc:
        from copy import deepcopy
        m.animations['Talk'] = deepcopy(m.animations['Idle'])
    for action, (times, tracks) in m.animations.items():
        walk = action == 'Walk'
        talk = action == 'Talk'
        if walk:
            times *= {'dinleyici': 1.24, 'koro': 1.4, 'suret': .82}.get(name, 1)
        if talk:
            times *= .65
        for j in range(len(times)):
            t = j * tau / (len(times)-1)
            sway, nod = sin(t), cos(2*t)
            def key(b, *xyz):
                tracks[b, 'rotation'][j] = quat(rot(*xyz))
            if npc:
                key('Blink', -60 if (not walk and j==14) else 0)
            if npc and not walk:
                key('Spine', -3+1.3*sway, 3*sin(t), .6*sway)
                key('Head', 2-1.5*sway+talk*3*nod, -5*sway+3*nod, -2+2*cos(t))
                key('Jaw', -talk*max(0, 2+2.6*sin(5*t)+1.3*nod))
                for s in (-1,1):
                    ask = talk and s == (1 if name=='derya' else -1)
                    key('Upper'+str(s), -3+3*sway, 4*s, s*(2+ask*(9+3*nod)))
                    key('Lower'+str(s), 9+ask*(59+13*sin(2*t)), s*16)
                    key('Hand'+str(s), 2+ask*9*nod, -s*ask*32, 6*ask)
            elif name=='dinleyici':
                key('Head', 8*nod, 19*sin(t)**5, 10*nod+23*sin(3*t)**11)
                key('Jaw', -11-9*sway)
                for s in (-1,1):
                    key('Fan'+str(s), 0, s*(9+13*nod), s*5*sway)
                    key('Upper'+str(s), 5+s*sway*(22 if walk else 5), 0, s*4)
                    key('Lower'+str(s), -3-8*s*nod, s*3, -2*s)
            elif name=='suret':
                key('Head', 7*nod, 8*sway, 31+8*cos(t)+20*sin(3*t)**13)
                key('Spine', -7+3*sway, -9*sway, -11+3*sway)
                key('Upper1', 27+8*nod, 0, 13)
                key('Lower1', 38+13*sway, 27, 21)
                key('Jaw', -6-10*max(0,sin(t))**8)
            elif name=='koro':
                key('Head', -9+7*nod, 12*sway, 6*nod)
                key('Jaw', -10-8*nod)
                for s in (-1,1):
                    key('Voice'+str(s), 6*sin(2*t+s), 9*cos(t+s), s*(14+9*nod))
                    key('Hook'+str(s), 8*sway, 3*nod, s*9*cos(t+s))
    m.name = 'echo_'+name
    m.save()


def portrait(m, woman):
    """One continuous skin from chin to hairline. Rings fit around the
    zygoma, jaw, eye sockets and temples, with warmth on the cheeks."""
    skin = 'dfa482' if woman else 'b97e60'
    brow = '3b2122' if woman else '251d21'
    hair = '562a24' if woman else '2c262b'
    streak = '794134' if woman else '645c58'
    oval, cable = m.oval, m.cable
    m.joint('Spine')
    m.tube((0,1.402,0),(0,1.581,0),(.064,.063),'b47664' if woman else '93523b',HARD,18)
    m.joint('Blink',(0,1.647,-.083),'Head')
    m.joint('Head')
    rows, faces = m.surfaces['Composite']
    rings = [
        (1.524, .018, .085, -.055), (1.531, .044, .102, -.027),
        (1.542, .060, .109, .016), (1.554, .069, .106, .05),
        (1.564, .074, .111, .065), (1.577, .08, .109, .081),
        (1.591, .087, .106, .094), (1.602, .091, .106, .100),
        (1.617, .091, .107, .111), (1.632, .096, .105, .115),
        (1.646, .095, .104, .116), (1.658, .093, .105, .116),
        (1.672, .095, .111, .116), (1.690, .098, .109, .112),
        (1.716, .093, .098, .099), (1.741, .078, .071, .079),
        (1.757, .049, .043, .053), (1.765, .012, .012, .012)]
    grid = []
    N = 64
    for y,rx,f,b in rings:
        ring=[]
        for j in range(N):
            a=tau*j/N
            x=sin(a)*rx*(1+.10*min(1,max(0,(1.634-y)/.055)) if not woman else 1.0)
            z=(b-f)*.5-(b+f)*.5*cos(a)
            if cos(a)>0:
                z -= .024*sin(a)**2*cos(a)
                def bump(h,u,w,v):
                    return exp(-((abs(x)-h)/w)**2-((y-u)/v)**2)
                z+=.006*bump(.04,1.649,.024,.015)-.004*bump(.05,1.618,.024,.016)
                z-=.013*bump(0,1.631,.013,.042)
            ring.append(V((x,y,z)))
        grid.append(ring)
    for i,ring in enumerate(grid):
        for j,p in enumerate(ring):
            tangent = ring[(j+1)%N]-ring[j-1]
            normal = (grid[min(len(grid)-1,i+1)][j]-grid[max(0,i-1)][j]).cross(tangent).normalized()
            c=V(linear(skin))
            if p.z<-.06:
                c*=1-.41*exp(-((abs(p.x)-.04)/.025)**2-((p.y-1.648)/.018)**2)
                c.y*=1-.18*exp(-((p.y-1.613)/.022)**2)
            if not woman and p.y<1.597 and (abs(p.x)>.045 or p.y<1.558):
                c*=.37 if p.y<1.578 else .6
            rows.append((*p,*normal,*c,m.active))
            if i:
                d=len(rows)-1
                k=d+1 if j!=N-1 else d-N+1
                faces.extend((d-N,d,k-N,k-N,d,k))
    # Tapered bridge, nose, nostrils. Face +Y = up, -Z = out.
    cable([(0,1.671,-.103),(0,1.641,-.115),(0,1.624,-.121),
           (0,1.608,-.126),(0,1.602,-.121)], [.007,.008,.009,.011,.007], skin, 14)
    for s in (-1,1):
        oval((.010*s,1.604,-.114),(.017,.017,.022),skin)
        oval((.009*s,1.599,-.122),(.008,.004,.006),'6c3631')
        oval((.095*s,1.623,-.002),(.029,.062,.044),skin,rot(-14,0,-s*7))
        oval((.104*s,1.625,-.014),(.013,.038,.022),'99554a')
        if woman:
            oval((.101*s,1.596,-.007),(.011,.013,.012),ALLOY)
        # Lid margins and a tiny catchlight on the cornea.
        oval((s*.04,1.648,-.095),(.044,.018,.014), 'cbbfaf',rot(0,-s*17),16)
        oval((s*.038,1.647,-.102),(.017,.016,.006), '456257' if woman else '613e28')
        oval((s*.038,1.648,-.105),(.010,.012,.002), '191419')
        oval((s*.038-.003,1.651,-.106),(.003,.003,.002),SIGNAL,sides=6)
        m.joint('Blink')
        oval((s*.039,1.665,-.093),(.047,.023,.012),skin,rot(0,-s*16),14)
        cable([(s*.015,1.644,-.104),(s*.03,1.655,-.106),
               (s*.048,1.655,-.101),(s*.064,1.649,-.094)],
              [.001,.002,.0028,.0008],brow)
        m.joint('Head')
        cable([(s*.018,1.642,-.104),(s*.038,1.638,-.104),(s*.061,1.644,-.092)],
              [.001,.002,.001],skin)
        cable([(s*.012,1.670,-.111),(s*.031,1.674,-.11),
               (s*.054,1.675,-.102),(s*.073,1.666,-.085)],
              [.003,.005 if woman else .007,.005,.001], brow)
    lips = '964e48' if woman else '83433c'
    cable([(-.032,1.568,-.108),(-.011,1.574,-.112),(0,1.572,-.112),
           (.011,1.574,-.112),(.032,1.568,-.108)],[.001,.004,.004,.004,.001],lips)
    oval((0,1.568,-.111),(.062,.009,.007),'321920')
    if not woman:
        for s in (-1,1):
            cable([(s*.002,1.588,-.112),(s*.018,1.585,-.111),
                   (s*.034,1.575,-.107),(s*.043,1.555,-.098)],
                  [.005,.01,.008,.003],hair)
    m.joint('Jaw',(0,1.604,-.016),'Head')
    oval((0,1.564,-.111),(.047,.01,.011),lips)
    m.joint('Head')
    oval((0,1.692,.018),(.216,.188,.213),hair,sides=20)
    oval((0,1.736,-.032),(.188,.097,.139),hair,sides=22)
    oval((0,1.651,.067),(.184,.198,.127),hair,sides=18)
    for s in (-1,1):
        oval((s*.089,1.676,-.008),(.033,.098,.123),hair,rot(26))
        oval((s*.076,1.716,-.037),(.045,.076,.117),hair,rot(24,0,s*19))
        for j in range(6):
            h=j*.007
            cable([(s*.083,1.645+h,-.059),(s*.102,1.672+h,-.034),
                   (s*.097,1.679+h,.024),(s*.08,1.67+h,.069),(s*.056,1.649+h,.1)],
                  [.001,.006,.006,.005,.002],streak if j%3==1 else hair)
    if woman:
        oval((0,1.712,.14),(.159,.157,.129),hair,rot(24))
        for j in range(13):
            x=(j-6)*.009
            oval((x,1.718,.143),(.022,.136,.106),streak if j%4==0 else hair,rot(0,0,26))
        for s in (-1,1):
            cable([(s*.057,1.738,-.063),(s*.087,1.679,-.063),
                   (s*.083,1.616,-.062),(s*.093,1.585,-.073)],
                  [.013,.012,.008,.001],hair)
        for j in range(18):
            t=j/17
            cable([(-.093,1.622+.094*t,-.064+.052*t),
                   (-.077+.033*t,1.68+.07*t,-.087+.018*t),
                   (-.019,1.691+.087*t,-.108+.046*t),
                   (.023+.019*t,1.717+.048*t,-.099+.10*t),
                   (.051,1.732,.045+.044*t)],
                  [.001,.011,.012,.013,.004], streak if j%6==0 else hair)
        for j in range(11):
            x=.01*(j-5)
            cable([(.038+x*.25,1.726,-.089),(.021+x*.56,1.755,-.092),
                   (x,1.783-.0007*(j-5)**2,-.036),(x*.93,1.77,.042),
                   (x*.7,1.749,.115)],[.002,.008,.007,.009,.002],streak if j in (1,8) else hair)
        # Wound closure strips, one of them partially torn.
        for j in range(3):
            m.hull((.048+.007*j,1.612-.003*j,-.103+.003*j),(.005,.015,.003),PEARL,rot(0,-23,26))
    else:
        for j in range(20):
            t=j/19
            x=.184*t-.092
            h=sin(pi*t)
            cable([(x,1.688+.027*h,-.062-h*.038),(x-.005*h,1.721+.025*h,-.065-h*.034),
                   (x*.87-.015,1.748+.038*h,-.016),(x*.67,1.751,.065),
                   (x*.5,1.708,.113)],[.005,.012,.011,.011,.004],streak if j in (1,3,17) else hair)
        # Single-ear communications unit with a curved boom.
        m.tube((.096,1.635,0),(.13,1.635,0),.041,SOOT,HARD)
        m.tube((.13,1.635,0),(.135,1.635,0),.029,STEEL,HARD)
        cable([(.12,1.63,0),(.116,1.581,-.057),(.074,1.558,-.106),
               (.045,1.558,-.130)],.004,RUBBER)
        oval((.045,1.558,-.13),(.032,.021,.021),SOOT)


def survivor(woman):
    name = 'derya' if woman else 'cem'
    m = Biped('player_unit', (.91,.49,.09), .104, (0,1.53,0),
              (.192 if woman else .218,1.40,0), (.270,1.106,.007), (.276,.863,-.055))
    cable, oval, box, rod = m.cable, m.oval, m.hull, m.tube
    paint, back, stripe = ('cf572b', '84372a', 'ead9b9') if woman else ('327876','23434b','c9be7c')
    cloth = '32363c'
    m.joint('Pelvis')
    oval((0,.932,0),(.386,.23,.25),back,sides=16)
    oval((0,1.024,0),(.385,.082,.275),SOOT,sides=16,profile=PIPE)
    box((0,1.025,-.144),(.098,.054,.022),ALLOY)
    box((0,1.025,-.16),(.074,.029,.01),STEEL)
    m.joint('Spine')
    w=.218 if woman else .232
    body=[(0,.70),(.064,.9),(.13,.89),(.17,.79),(.205,.83),(.27,.765),
          (.43,.84),(.53,.93),(.64,1),(.77,.98),(.84,.94),(.92,.78),(1,.4)]
    rod((0,.946,0),(0,1.506,0),(w,.135),paint,body,24,grit=.11)
    oval((0,1.473,-.002),(.263,.075,.226),cloth,profile=HARD,sides=18)
    oval((0,1.493,-.002),(.261,.012,.225),stripe,profile=HARD,sides=18)
    box((0,1.282,.149),(.28,.39,.124),cloth)
    box((0,1.288,.212),(.241,.30,.053),back)
    for j in range(3):
        box((0,1.352-.034*j,.242),(.141,.012,.011),STEEL)
    cable([(0,1.051,-.116),(0,1.193,-.12),(0,1.302,-.134),
           (0,1.389,-.126),(0,1.46,-.098)],.008,SOOT)
    box((0,1.43,-.119),(.014,.044,.01),ALLOY,rot(22))
    # The shoulder straps bend over the oxygen pack, with woven highlights.
    for s in (-1,1):
        pts=[V(p) for p in [(s*.13,1.06,-.084),(s*.163,1.249,-.099),
              (s*.158,1.409,-.096),(s*.135,1.488,-.043),(s*.115,1.489,.068),
              (s*.121,1.382,.186)]]
        for i in range(5):
            offset=X*s*(i-2)*.0075
            cable([p+offset for p in pts],.007,'585553' if i in (0,4) else cloth)
        box((.162*s,1.348,-.108),(.047,.056,.02),STEEL)
        box((.162*s,1.348,-.122),(.028,.032,.01),SOOT)
        box((.162*s,1.354,-.128),(.032,.009,.01),ALLOY)
        box((s*.085,1.30,-.126),(.105,.138,.04),back,rot(0,-s*11))
        box((s*.085,1.346,-.14),(.116,.052,.025),paint,rot(0,-s*11))
        box((s*.085,1.39,-.125),(.109,.023,.012),stripe,rot(0,-s*11))
    box((.086,1.285,-.155),(.09,.061,.01),SOOT,rot(0,-11))
    box((.086,1.285,-.16),(.08,.052,.009),PEARL,rot(0,-11))
    box((.065,1.285,-.17),(.026,.036,.006),STEEL)
    for j in range(3):
        box((.098,1.294-.009*j,-.165),(.031,.005,.008),SOOT)
    if woman:
        box((-.085,1.287,-.155),(.023,.072,.011),stripe,rot(0,11))
        box((-.085,1.287,-.155),(.075,.024,.012),stripe,rot(0,11))
    else:
        for j in range(3):
            box((-.053-.026*j,1.29,-.153),(.018,.14,.017),ALLOY if j else stripe, rot(0,0,5))
            box((-.053-.026*j,1.327,-.163),(.015,.018,.008),back)
    # Pulse beacon, oxygen hose and suit repairs.
    rod((-.156,1.414,-.105),(-.156,1.414,-.13),.031,SOOT,HARD,12)
    rod((-.156,1.414,-.133),(-.156,1.414,-.14),.021,SIGNAL,PIPE,14)
    cable([(.156,1.366,-.11),(.207,1.282,-.11),(.208,1.155,-.099),
           (.204,1.115,.029),(.188,1.192,.136),(.091,1.273,.193)],.014,SOOT)
    for j in range(8):
        box((.066+j*.005,1.174-j*.008,-.112+j*.002),(.025,.004,.008),stripe,rot(0,0,25))
    for s in (-1,1):
        m.joint('Pelvis')
        box((s*.113,1.005,-.126),(.086,.117,.055),cloth,rot(0,-s*18))
        box((s*.113,1.029,-.146),(.091,.043,.029),RUBBER,rot(0,-s*18))
        box((s*.113,1.021,-.166),(.018,.026,.009),ALLOY)
        if s<0:
            box((s*.179,1.005,-.08),(.061,.192,.072),SOOT)
            rod((s*.186,1.091,-.08),(s*.186,1.221,-.08),.006,RUBBER)
            for k in range(4):
                box((s*.179,1.062-.012*k,-.12),(.042,.005,.005),STEEL)
        i=str(s)
        a,b,c=[m.pivot[j+i] for j in ('Upper','Lower','Hand')]
        m.armor_leg(s,back, '3f444e' if not woman else '62362d', 1)
        m.joint('Thigh'+i)
        oval((s*.104,.861,0),(.196,.311,.22),back,rot(-6))
        rod((s*.104,.80,0),(s*.104,.825,0),(.102,.117),stripe,PIPE,16)
        m.joint('Upper'+i)
        oval(a,(.177,.159,.19),paint,sides=14)
        rod(a+Y*.012,b,(.082,.091),paint,SLEEVE,16,grit=.16)
        rod(a.lerp(b,.36),a.lerp(b,.47),(.089,.097),stripe,PIPE,16)
        rod(a.lerp(b,.50),a.lerp(b,.54),(.085,.095),cloth,PIPE,16)
        if woman:
            box(a+V((s*.014,-.022,-.093)),(.018,.058,.012),stripe)
            box(a+V((s*.014,-.022,-.093)),(.058,.018,.011),stripe)
        else:
            box(a+V((s*.024,-.028,-.093)),(.059,.046,.016),cloth)
            for j in range(2):
                box(a+V((s*.024,-.019-j*.013,-.105)),(.044,.006,.012),stripe)
        m.joint('Lower'+i)
        oval(b,(.141,.15,.156),back)
        rod(b,c,(.067,.072),paint,SLEEVE,16,grit=.15)
        rod(b.lerp(c,.56),b.lerp(c,.77),.074,back,HARD,16)
        rod(b.lerp(c,.62),b.lerp(c,.69),.076,stripe,PIPE,16)
        rod(b.lerp(c,.82),c,.063,cloth,HARD,16)
        if s>0:
            box(b.lerp(c,.76)-Z*.06,(.084,.099,.036),SOOT,rot(14))
            box(b.lerp(c,.76)-Z*.083,(.062,.064,.012),STEEL,rot(14))
            for j in range(3):
                box(b.lerp(c,.75)-Z*(.098+j*.003)-Y*(.016*j),(.031,.005,.007),SIGNAL)
        m.joint('Hand'+i)
        oval(c+V((0,-.041,-.012)),(.073,.136,.113),cloth,rot(9))
        for j in range(4):
            a=c+V((0,-.074,.024*j-.049))
            cable([a,a+V((s*.004,-.031,0)),a+V((-s*.017,-.066+j*.003,-.009)),
                   a+V((-s*.03,-.071+j*.003,-.012))],[.014,.013,.011,.009],RUBBER)
        cable([c+V((0,-.017,-.05)),c+V((-s*.017,-.047,-.08)),
               c+V((-s*.032,-.079,-.082))],[.019,.017,.012],SOOT)
    # Keep the stained fabric projection off the face, eyes and hair.
    rows, faces = m.surfaces['Composite']
    vertex_count, index_count = len(rows), len(faces)
    portrait(m,woman)
    m.surfaces['Portrait'] = (rows[vertex_count:],[j-vertex_count for j in faces[index_count:]])
    del rows[vertex_count:], faces[index_count:]
    anim(m,name)


def anatomy(m, kind):
    """Articulated outward-facing fibulas, suspended scapulae and double forearms."""
    cable, oval, rod = m.cable, m.oval, m.tube
    heavy = kind == 'koro'
    pale = kind == 'dinleyici'
    skin = MILK if pale else ('af745d' if heavy else 'aa9c94')
    muscle = '854a44' if pale else ('4c162a' if heavy else '322431')
    mass = 1.45 if heavy else 1.0
    top = m.leg[0]
    m.joint('Pelvis')
    oval((0,top+.014,0),(.355*mass,.234*mass,.239*mass),muscle)
    for s in (-1,1):
        i = str(s)
        h,k,f,a,e,w=[m.pivot[b+i] for b in ('Thigh','Shin','Foot','Upper','Lower','Hand')]
        m.joint('Pelvis')
        cable([h-X*s*.095+Z*.071,h+X*s*.026+Y*.08,h+X*s*.068+Y*.129-Z*.057,
               h+X*s*.075+Y*.08-Z*.09], [.061,.056,.039,.007],skin)
        m.joint('Thigh'+i)
        rod(h,k,.077*mass,muscle,TENDON)
        for j in (-1,1):
            cable([h+X*s*.034+Z*j*.038,h.lerp(k,.27)+X*s*.054+Z*j*.057,
                   h.lerp(k,.68)+X*s*.045+Z*j*.043,k+Z*j*.033],
                  [.049*mass,.071*mass,.039*mass,.021*mass],skin if j<0 else muscle)
        cable([h+X*s*.053-Z*.096,h.lerp(k,.3)+X*s*.087-Z*.092,
               h.lerp(k,.76)+X*s*.043-Z*.057,k-Z*.039],
              [.013,.016,.012,.007],BONE)
        m.joint('Shin'+i)
        oval(k,(.133*mass,.175*mass,.145*mass),skin)
        bone=k.lerp(f,.49)+Z*.078
        cable([k,bone,f],[.063*mass,.041*mass,.031*mass],muscle)
        rod(k+Z*.034,bone+Z*.033,.045*mass,skin,TENDON)
        cable([k-Z*.038,bone-Z*.035,f-Z*.018],[.041*mass,.019*mass,.027*mass],skin)
        for j in (0,1):
            cable([k+Z*.026,k+V((s*.035,.011-j*.062,.072)),
                   k+V((s*.074,.075-j*.094,.195))],[.034,.019,.001],BONE)
        m.joint('Foot'+i)
        oval(f-Z*.031,(.136*mass,.145,.214),muscle,rot(-17))
        for j in (-1,0,1):
            start=f+V((j*.035,-.013,-.084))
            middle=start+V((j*.036,-.02,-.086))
            end=middle+V((j*.019,-.036,-.073-j*.004))
            cable([start,middle,end],[.034*mass,.026*mass,.018*mass],skin)
            cable([end,end+V((.004*s,-.007,-.034)),end+V((j*.017,-.022,-.084))],
                  [.021,.014,.0008],TOOTH)
        m.joint('Upper'+i)
        oval(a,(.177*mass,.19*mass,.206*mass),muscle)
        for j in range(3):
            v=V((s*cos(j*tau/3),0,sin(j*tau/3)))
            cable([a+v*.051,a.lerp(e,.34)+v*.071,a.lerp(e,.76)+v*.039,e+v*.025],
                  [.059*mass,.049*mass,.026*mass,.027*mass],skin if j!=1 else muscle)
        for j in range(3):
            b=a.lerp(e,.06*j)
            cable([b+Z*.057,b+V((s*.067,.1,.124)),b+V((s*(.11+j*.022),.19-.043*j,.216))],
                  [.053,.019,.001],BONE if pale else skin)
        m.joint('Lower'+i)
        oval(e,(.13*mass,.153*mass,.123*mass),skin)
        rod(e,w,.042*mass,muscle,TENDON)
        for j in (-1,1):
            cable([e+X*j*.033,e.lerp(w,.39)+X*j*.077,e.lerp(w,.81)+X*j*.039,
                   w+X*j*.021],[.041*mass,.029*mass,.015*mass,.019*mass],skin)
        for j in range(4):
            start=e.lerp(w,.13+.093*j)
            cable([start,start+X*s*.074+Z*.041,start+X*s*(.128-j*.009)+Y*.071+Z*.095],
                  [.021,.013,.0008],skin)
        m.joint('Hand'+i)
        claw(m,w,s,1.51 if pale else mass,skin,SHADOW if pale else TOOTH)
    m.joint('Spine')
    base=V((0,top,0))
    crown=m.pivot['Upper1'].copy()
    crown.x=0
    cable([base,base.lerp(crown,.38)+Z*.061,crown+Z*.032,crown+Y*.06],
          [.107*mass,.092*mass,.148*mass,.081*mass],muscle,14)
    for j in range(12):
        b=base.lerp(crown,j/12)+Z*(.135*mass+.035*sin(pi*j/12))
        oval(b,(.087*mass,.067,.097*mass),skin,rot(-11),8)
        if j>5:
            cable([b,b+V((0,.02,.073)),b+V((0,.059,.118+.012*(j-5)))],
                  [.031,.019,.001],BONE)
    for s in (-1,1):
        shoulder=m.pivot['Upper'+str(s)]
        cable([base+X*s*.096,base.lerp(crown,.31)+X*s*.104+Z*.028,
               shoulder+Z*.04,shoulder],[.041*mass,.049*mass,.082*mass,.071*mass],skin)
        cable([crown-Z*.061,shoulder-X*s*.067+Y*.045-Z*.086,shoulder-Z*.043],
              [.051*mass,.043*mass,.029*mass],skin)


def dinleyici():
    """Blind ambush predator. Paired tympana fan like the ribs of a
    broken parasol. A split sternum reveals its sound receptor."""
    m=Biped('dinleyici',(1.164,.612,.092),.126,(0,2.085,-.222),
            (.288,1.854,-.026),(.579,1.331,.114),(.39,.695,-.306))
    anatomy(m,'dinleyici')
    cable, oval, rod = m.cable, m.oval, m.tube
    neck=m.pivot['Head']
    cable([(0,1.59,.013),(0,1.944,.084),(0,2.139,-.067),neck],
          [.148,.154,.113,.082],ASH,14)
    oval((0,1.694,-.039),(.37,.541,.278),'462127',rot(-13))
    oval((0,1.656,-.166),(.25,.414,.124),SHADOW,rot(-13))
    oval((0,1.656,-.231),(.065,.22,.038),FIRE,rot(-13))
    for s in (-1,1):
        for j in range(8):
            y=1.384+.062*j
            b=.128+.012*j
            z=-.113-.013*j
            cable([(s*.025,y+.118,.143),(s*b,y+.11,.07),
                   (s*(b+.022),y+.077,z*.52),(s*b*.65,y+.015,z),
                   (s*(.054+.007*sin(j)),y,z-.023)],
                  [.024,.027,.021,.016,.004],MILK)
        for j in range(4):
            cable([(s*(.083+.022*j),1.875,-.109),(s*(.095+j*.009),2.015,-.101),
                   (s*.061,2.14,-.212)],[.013,.017,.007],SCAR if j%2 else BONE)
    m.joint('Head')
    # No eye sockets. A stitched split between smooth cranial plates is the only landmark.
    oval((0,2.145,-.308),(.307,.391,.319),MILK,rot(-23),18)
    oval((0,2.064,-.378),(.237,.206,.212),'220f1a',rot(22))
    for s in (-1,1):
        oval((s*.069,2.184,-.398),(.151,.278,.157),MILK,rot(-24,0,-s*12),14)
        cable([(s*.109,2.101,-.428),(s*.123,2.004,-.411),
               (s*.148,1.938,-.48),(s*.118,1.914,-.54)],
              [.043,.029,.018,.001],BONE)
    cable([(0,2.332,-.368),(0,2.265,-.436),(.002,2.179,-.468),
           (-.005,2.112,-.47)], [.003,.011,.009,.005],LIVER)
    for j in range(6):
        p=V((0,2.113+j*.028,-.47+.035*(j/5)**2))
        cable([p-X*.031,p-Z*.008+Y*.005,p+X*.031+Y*.011],[.004,.003,.004],SHADOW,5)
    gum(m,(0,2.093,-.488),.095,-.018,.031)
    for j in range(-5,6):
        a=V((j*.017,2.093-.0007*j*j,-.496+.001*j*j))
        fang(m,a,(-j*.001,-.066-.018*cos(j*2),-.01),.009)
    m.joint('Jaw',(0,2.093,-.293),'Head')
    oval((0,1.988,-.363),(.192,.136,.2),MILK)
    gum(m,(0,2.007,-.465),.085,.029,.026)
    for j in range(-5,6):
        fang(m,V((j*.015,2.005+.001*j*j,-.471+.001*j*j)),
             (-j*.001,.053+.021*sin(j*2.31),-.026),.009)
    for s in (-1,1):
        root=V((s*.111,2.156,-.293))
        m.joint('Fan'+str(s),root,'Head')
        tips=[]
        # The leading and trailing sides bow back, the middle cups forward.
        for j in range(15):
            a=-1.01+j*.191
            span=.286+.071*sin(a+.6)+.037*sin(3*a)
            end=root+V((s*cos(a)*span,sin(a)*span,.063+.031*cos(a*4)))
            mid=root.lerp(end,.65)-Z*.041
            cable([root,mid,end],[.024,.023,.006],LIVER if j%2 else TISSUE)
            cable([root-Z*.031,mid-Z*.022,end-Z*.009,
                   end+V((s*cos(a),sin(a),.2))*(.034+.026*sin(j))],
                  [.014,.009,.007,.0008],BONE)
            tips.append(end)
        cable(tips,.013,ASH)
        oval(root+V((s*.067,.017,-.036)),(.122,.179,.066),MEAT,rot(0,0,-s*26))
        oval(root+V((s*.068,.017,-.071)),(.054,.113,.014),SHADOW,rot(0,0,-s*26))
        for j in range(2):
            p=tips[j+1]
            cable([p,p+V((s*.061,-.089,-.041)),p+V((s*.028,-.19,.012)),
                   p+V((-s*.011,-.312+.055*j,.062))],[.012,.009,.005,.001],LIVER)
    anim(m,'dinleyici')


def mask(m, c, size, choir=False):
    """The cast faces wear the same crown staples as the patient in Ward B."""
    oval, cable = m.oval, m.cable
    def pt(x,y,z):
        return c+V((x,y,z))*size
    def form(x,y,z,dims,tint,r=None):
        oval(pt(x,y,z),tuple(v*size for v in dims),tint,r,14)
    form(0,0,0,(.308,.389,.289),ASH)
    form(0,.049,-.072,(.315,.275,.215),MILK)
    for s in (-1,1):
        form(.121*s,-.02,-.097,(.087,.143,.123),MILK,rot(-15,0,-s*11))
        form(.067*s,.023,-.166,(.117,.109,.052),SHADOW,rot(0,0,-s*17))
        form(.064*s,.022,-.193,(.028,.032,.023),FIRE if choir else EYE)
        if not choir:
            form(.065*s,.023,-.204,(.009,.017,.004),SHADOW)
        for j in range(3):
            cable([pt(s*(.052+.017*j),-.013,-.18),
                   pt(s*(.066+.018*j),-.043,-.167),
                   pt(s*(.054+.02*j),-.071-.012*j,-.142)],
                  [.005*size,.005*size,.001*size],MEAT,5)
        cable([pt(s*.016,.064,-.177),pt(s*.075,.09,-.17),pt(s*.136,.054,-.142)],
              [.011*size,.017*size,.004*size],MILK)
        form(.015*s,-.029,-.182,(.017,.031,.009),MEAT,rot(0,0,19*s))
    for j in range(-3,4):
        x=.034*j
        p=pt(x,.157-.004*j*j,-.109+.002*j*j)
        cable([p-Y*.018-Z*.022,p-Z*.006,p+Y*.011+Z*.018],.004,STEEL,5)
    if choir:
        form(0,-.108,-.119,(.151,.233,.118),SHADOW)
        form(0,-.104,-.178,(.047,.093,.017),FIRE)
        for s in (-1,1):
            cable([pt(s*.082,-.042,-.139),pt(s*.076,-.114,-.132),
                   pt(s*.054,-.203,-.141),pt(0,-.231,-.144)],
                  [.032*size,.022*size,.023*size,.03*size],ASH)
        for j in range(-3,4):
            for side in (-1,1):
                fang(m,pt(j*.014,-.126+side*.078,-.166+.001*j*j),
                     V((0,-side*.046,0))*size,.008*size)


def suret():
    """A mirror patient, still wrapped in his release harness. The mouth
    reaches past the ears, and part of the jaw moves independently."""
    m=Biped('suret',(1.03,.541,.092),.11,(.023,1.822,-.05),
            (.249,1.621,.015),(.352,1.25,.084),(.321,.842,-.111))
    anatomy(m,'suret')
    oval, cable, rod, box=m.oval,m.cable,m.tube,m.hull
    linen, stains='c5b991','703332'
    rod((0,1.032,0),(0,1.692,.016),(.236,.129),linen,
        [(0,.91),(.09,.79),(.13,.86),(.22,.76),(.45,.84),(.73,1),(.89,.97),(1,.43)],18,grit=.21)
    for s in (-1,1):
        a=m.pivot['Upper'+str(s)]
        cable([(s*.164,1.105,-.096),(s*.139,1.405,-.125),
               (s*.136,1.636,-.077),(s*.113,1.68,.013),(s*.104,1.364,.124)],
              [.028,.03,.026,.022,.02],RUBBER)
        box((s*.14,1.529,-.115),(.062,.09,.018),STEEL)
        for j in range(4):
            root=V((s*(.133-.035*j),1.204,-.087-j*.01))
            cable([root,root+V((s*.049,-.144,-.062)),root+V((s*.058,-.234,-.061)),
                   root+V((s*.086,-.32-.061*sin(j*6.9+s),-.106))],
                  [.041,.036,.019,.003],linen if j!=1 else stains)
        m.joint('Upper'+str(s))
        rod(a+Y*.06,m.pivot['Lower'+str(s)]+Y*(.194 if s>0 else .027),
            (.094,.104),linen,SLEEVE,12,grit=.21)
        m.joint('Lower'+str(s))
        w=m.pivot['Hand'+str(s)]
        rod(w,w+Y*.071,.062,STEEL)
        rod(w+Y*.015,w+Y*.032,.069,CYAN)
        m.joint('Spine')
    for j in range(3):
        rod((0,1.169+.113*j,0),(0,1.223+.113*j,0),
            (.203+.013*j,.132+.005*j),RUBBER,PIPE,14)
        box((-.061+.048*j,1.199+.113*j,-.139-j*.006),(.105,.077,.026),STEEL)
        box((-.061+.048*j,1.199+.113*j,-.155-j*.006),(.072,.044,.011),SOOT)
    cable([(0,1.59,0),(-.049,1.74,.02),(.043,1.86,-.071)],[.091,.07,.081],ASH)
    rod((0,1.721,0),(0,1.776,0),.103,STEEL,HARD,14)
    m.joint('Head')
    c=V((.026,1.933,-.093))
    mask(m,c,1)
    for s in (-1,1):
        for j in range(7):
            a=c+V((s*(.102+.007*j),.112-.011*j,-.054+.017*j))
            cable([a,a+V((s*.039,-.166,.026)),a+V((s*.034,-.264,.031)),
                   a+V((s*.064,-.421+.073*sin(j*7.5),.069))],
                  [.014,.013,.009,.001],LIVER if j%4==1 else SHADOW)
    oval(c+V((0,-.111,-.134)),(.278,.149,.117),'0d0812')
    gum(m,c+V((0,-.068,-.184)),.141,.052,.056,.011)
    for j in range(-9,10):
        fang(m,c+V((.0145*j,-.07+.00055*j*j,-.188+.0006*j*j)),
             (-.001*j,-.049-.008*sin(2*j),-.003),.008)
    m.joint('Jaw',c+V((0,-.054,.011)),'Head')
    oval(c+V((0,-.158,-.084)),(.226,.123,.187),ASH)
    gum(m,c+V((0,-.156,-.179)),.134,.084,.027,.016)
    for j in range(-9,10):
        fang(m,c+V((.014*j,-.154+.00074*j*j,-.183+.00031*j*j)),
             (-.001*j,.048+.011*cos(j*3),-.009),.008)
    anim(m,'suret')


def koro():
    """Three victims share one thorax. The central rasp draws air
    through a portal of teeth down the entire length of the chest."""
    m=Biped('koro',(1.018,.536,.092),.194,(0,2.08,-.208),
            (.408,1.799,.031),(.66,1.229,.071),(.508,.609,-.30))
    anatomy(m,'koro')
    oval, cable, rod, box=m.oval,m.cable,m.tube,m.hull
    oval((0,1.632,.038),(.884,1.16,.639),LIVER,rot(12),18)
    oval((0,1.526,-.152),(.673,1.077,.451),MEAT,rot(-9),18)
    oval((0,1.574,-.297),(.477,.89,.242),'130815',rot(-9),18)
    oval((0,1.574,-.402),(.147,.497,.079),FIRE,rot(-9),16)
    for j in range(9):
        y=1.36+j*.054
        z=-.414-j*.008
        cable([(-.142,y,z+.039),(-.047,y-.018,z-.002),
               (.017,y-.003,z-.016),(.147,y-.03,z+.027)],
              [.011,.007,.009,.014],LIVER)
    cable([(0,1.898,.016),(0,2.191,.023),(0,2.182,-.223)],
          [.253,.194,.147],LIVER,16)
    for s in (-1,1):
        for j in range(10):
            y=1.113+.091*j
            d=.10+.13*sin(j*pi/10)
            z=-.26-.019*j
            start=V((s*.035,y+.145,.317))
            cable([start,(s*(d+.119),y+.17,.212),(s*(d+.198),y+.129,-.033),
                   (s*(d+.09),y+.02,z+.067),(s*d,y,z)],
                  [.055,.046,.04,.033,.023],ASH if j%2 else 'cca979')
            fang(m,V((s*d,y,z)),(-s*(.06+.059*sin(j*pi/10)),.031,-.037),.024)
        for j in range(6):
            b=V((s*(.156+.017*j),1.733+.073*j,.262))
            cable([b,b+V((s*.183,.161,.125)),b+V((s*(.45-.04*j),.434,.09))],
                  [.069,.035,.002],SCAR if j%2 else BONE)
        b=V((s*.411,1.964,.058))
        m.joint('Hook'+str(s),b,'Spine')
        el=V((s*.755,1.899,-.101))
        tip=V((s*.866,1.537,-.393))
        cable([b,b.lerp(el,.47)+Y*.062,el,el.lerp(tip,.51)+X*s*.065,tip],
              [.122,.089,.058,.048,.032],LIVER)
        for j in (-1,1):
            cable([b+Z*j*.052,b.lerp(el,.5)+Y*.111+Z*j*.073,el+Z*j*.053,
                   el.lerp(tip,.5)+X*s*.089+Z*j*.041,tip+Z*j*.028],
                  [.042,.033,.024,.02,.016],BONE)
        cable([tip,tip+V((s*.055,-.156,-.091)),tip+V((.01,-.272,-.159)),
               tip+V((-s*.167,-.339,-.121))],[.057,.059,.034,.001],BONE)
        for j in range(4):
            p=tip+V((s*.024,-.079-.032*j,-.034-.027*j))
            fang(m,p,(-s*.117,-.02,.006),.016)
        root=V((s*.268,1.954,-.073))
        m.joint('Voice'+str(s),root,'Spine')
        c=V((s*.354,2.224,-.129))
        cable([root,root+V((s*.084,.132,.008)),c],[.128,.087,.13],SCAR)
        mask(m,c,.94,True)
        for j in range(4):
            p=c+V((s*(.076+j*.024),.101-j*.024,.023))
            cable([p,p+V((s*.15,.094,.031)),p+V((s*(.281+j*.042),.049-j*.063,.013)),
                   p+V((s*(.372+j*.022),-.036-j*.094,-.026))],
                  [.039,.029,.017,.002],ASH if j%2 else MEAT)
        cable([c+V((s*.112,-.084,-.05)),c+V((s*.198,-.153,-.116)),
               c+V((s*.227,-.279,-.106)),c+V((s*.055,-.443,-.091))],
              [.012,.017,.014,.011],STEEL)
        m.joint('Spine')
    m.joint('Head')
    p=V((0,2.324,-.303))
    mask(m,p,1.23,True)
    for j in range(-3,4):
        v=p+V((j*.043,.147-.006*j*j,.041))
        cable([v,v+V((.024*j,.083,.036)),
               v+V((j*.043,.234-.009*j*j,.101))],[.04,.031,.002],BONE)
    m.joint('Jaw',(0,2.278,-.236),'Head')
    for s in (-1,1):
        cable([(s*.098,2.231,-.413),(s*.124,2.102,-.493),
               (s*.173,2.035,-.551),(s*.151,2.02,-.653)],
              [.042,.034,.027,.002],ASH)
    anim(m,'koro')


if __name__=='__main__':
    survivor(True)
    survivor(False)
    dinleyici()
    suret()
    koro()

