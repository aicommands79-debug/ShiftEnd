"""Original Son Zil character. Rebuild via blender -b --factory-startup -P SonZil/qa/watcher_model.py.
Y up, +Z facing viewer. Export five rigid animation pivots and a separate glint surface.
"""
from pathlib import Path
from math import cos, sin, pi, tau, sqrt, exp, copysign
from random import Random
import struct, json
from mathutils import Vector as V
import numpy as np

rng = Random(407)
rand = rng.uniform
X,Y,Z = V((1,0,0)),V((0,1,0)),V((0,0,1))
out = Path(__file__).resolve().parents[1]/'src'/'watcher_model.glb'
nodes = {}
groups = {}
def group(name, anchor, parent=None):
    global verts, faces
    nodes[name] = (V(anchor), parent)
    verts, faces = [], []
    groups[name] = verts, faces

def tint(hexcode):
    return tuple((v/255)**2.2 for v in bytes.fromhex(hexcode))

def meshpoint(pos, color, light=1.):
    if type(color)==str:
        color = tint(color)
    verts.append((*pos,*(min(1.,f*light) for f in color)))
    return len(verts)-1

def connect(prev, row, wrap=True):
    for i in range(len(prev) if wrap else len(prev)-1):
        j=(i+1)%len(prev)
        faces.extend(((prev[i], row[i], row[j]), (prev[i], row[j], prev[j])))

def loft(points, radii, shade, n=12, wr=0., direction=X, form=None, rag=.0):
    # Each profile section is parallel-transported along the path.
    points = [V(p) for p in points]
    u=direction
    prev=None
    col=tint(shade)
    seed=rand(0,20)
    for i,c in enumerate(points):
        f=i/(len(points)-1)
        axis=(points[min(i+1,len(points)-1)]-points[max(0,i-1)]).normalized()
        if abs(u.dot(axis))>.995: u=Y if abs(axis.y)<.96 else Z
        v = u.cross(axis).normalized()
        u = axis.cross(v).normalized()
        radius=radii[i] if type(radii)==list else radii
        rx,rz=radius if type(radius)==tuple else (radius,radius)
        row=[]
        for j in range(n):
            a=tau*j/n
            nx,nz=cos(a),sin(a)
            rip=sin(7*a+.3*sin(8*f))+sin(11*a+2*f+seed)*.45+sin(a*3+seed+f*9)*.5
            fold=wr*(rip+sin(f*15+2*nx+seed)*.55)
            pos=c+u*(nx*rx*(1+fold))+v*(nz*rz*(1+fold))
            if rag and i==0:
                pos.y -= rag*(.15+.85*rng.random()**2)
            if form: pos=form(pos,a,f)
            brightness=rand(.91,1.07)*(1.+2.*fold)
            if wr:
                brightness *= 1-.35*max(0.,-rip)
                if i==0: brightness *= .54
            row.append(meshpoint(pos,col,brightness))
        if prev is None:
            for j in range(1,n-1): faces.append((row[0],row[j],row[j+1]))
        else:
            connect(prev,row)
        prev=row
    for j in range(1,n-1): faces.append((row[0],row[j+1],row[j]))

def section(rings, shade, n=14, wr=0., **kwargs):
    loft([(x,y,z) for y,x,z,rx,rz in rings], [(rx,rz) for _,_,_,rx,rz in rings],shade,n,wr,**kwargs)

def oval(c, size, col, n=12, steps=8):
    angles=[-1.53+i*3.06/steps for i in range(steps+1)]
    loft([V(c)+Y*(size[1]*sin(t)) for t in angles],[(size[0]*cos(t),size[2]*cos(t)) for t in angles],col,n)

def path(pts, radius, color, n=6):
    loft(pts,radius,color,n)

def pinstripe(pts, width, color, depth=.6):
    loft(pts,[(w,w*depth) for w in width],color,8)

def panel(pts, col, offset=.003):
    # Front face is +Z; two-sided angular lapels and patches.
    ids=[meshpoint(p,col,rand(.86,1.12)) for p in pts]
    for i in range(1,len(pts)-1):
        a,b,c=V(pts[0]),V(pts[i]),V(pts[i+1])
        faces.append((ids[0],ids[i],ids[i+1]) if (b-a).cross(c-a).z>0 else (ids[0],ids[i+1],ids[i]))
    for i in range(len(pts)):
        path([pts[i-1],pts[i]],offset,'282724',5)

ink='0e0f12'
wool='292931'
scuff='464345'
seam='38373c'
skin='746d5e'
brass='baa070'
chalk='a8a088'
group('Lower',(0,0,0))
for s in (-1,1):
    foot=s*.167
    dz=.107*s-.013
    # Long slightly bowed legs, pressed trouser folds, pooled creases above the boots.
    for y,height,radius,col in ((.022,.021,.084,ink),(.047,.023,.08,'272322'),(.076,.041,.079,'201f22')):
        loft([(foot+s*z*.15,y,dz+z) for z in (-.108,-.09,-.028,.036,.114,.196,.23,.247)],
             [(radius*r,height*r) for r in (.55,.86,1.,.90,.96,.95,.68,.13)],col,16)
    section([(.06,foot,dz,.079,.119),(.145,foot,dz,.073,.093),(.19,foot,dz-.005,.069,.07)],'211f23')
    for i in range(4):
        z=.08+i*.014
        path([(foot-.046,.147-i*.011,dz+z),(foot,.156-i*.011,dz+z+.003),(foot+.045,.147-i*.011,dz+z)],.003,'494040')
    leg=[(.119,.17,dz,.084,.097),(.138,.169,dz,.077,.081),(.17,.17,dz,.089,.091),(.205,.169,dz-.009,.066,.078),(.23,.17,dz,.077,.089),(.285,.17,dz-.015,.068,.073),
         (.46,.176,dz*.85-.012,.071,.094),(.58,.18,dz*.75+.015,.074,.089),(.62,.182,dz*.75+.009,.08,.098),(.68,.179,dz*.74+.021,.075,.078),(.714,.18,dz*.74+.026,.08,.1),(.742,.177,dz*.68+.02,.083,.087),
         (.82,.17,dz*.56+.012,.084,.105),(.99,.145,dz*.34-.019,.092,.118),(1.17,.112,-.046,.106,.121),(1.286,.107,-.057,.105,.115)]
    section([(y,s*x,z,rx,rz) for y,x,z,rx,rz in leg],'242329',24,.06,rag=.038)
    path([(s*(x+rx),y,z) for y,x,z,rx,rz in leg],.002,seam)
    path([(s*x,y,z+rz) for y,x,z,rx,rz in leg],.002,'343237')

group('Breath',(0,1.21,-.035),'Lower')
# Slumped high shoulders, narrow waist, frayed tailcoat.
torso=[(.974,0,-.061,.237,.16),(1.028,0,-.059,.233,.162),(1.133,0,-.054,.225,.168),(1.27,0,-.063,.212,.147),(1.325,0,-.06,.197,.138),(1.351,0,-.056,.2,.136),
       (1.41,0,-.05,.184,.129),(1.49,0,-.049,.179,.128),(1.61,0,-.038,.191,.136),(1.75,0,-.019,.216,.15),(1.852,0,-.008,.248,.162),(1.96,0,.003,.27,.167),
       (2.018,0,.004,.298,.175),(2.067,0,.004,.302,.18),(2.11,0,.009,.275,.186),(2.144,0,.018,.238,.192),(2.183,0,.024,.184,.171),(2.204,0,.035,.128,.144),(2.213,0,.04,.081,.112)]
section(torso,wool,48,.025,rag=.106)
for s in (-1,1):
    for i in range(5):
        a=s*(.25+i*.46)+pi/2
        path([(rx*cos(a),y,z+rz*sin(a)) for y,x,z,rx,rz in torso[:14]],.0015,seam,4)
    for i in range(10):
        a=rand(0,pi)*s+pi/2
        start=V((.23*cos(a),1.02,-.06+.15*sin(a)))
        d=rand(.09,.23)
        path([start,start-Y*.068+Z*.014,start-Y*d+Z*.025],[rand(.002,.013),.005,.0007],wool,4)
    panel([(s*.023,1.545,.112),(s*.158,1.986,.159),(s*.186,2.095,.162),(s*.075,2.185,.219),(0,1.804,.154)],'31323a')
    panel([(s*.014,1.572,.112),(s*.171,1.981,.155),(s*.129,1.997,.181),(s*.177,2.025,.168),(s*.122,2.153,.211),(s*.07,2.17,.224)],'414047')
    panel([(s*.069,1.289,.084),(s*.197,1.321,.018),(s*.198,1.274,.031),(s*.07,1.245,.091)],'333239')
    # Faded shirt, stained collar tips
    panel([(0,1.743,.147),(s*.104,2.146,.214),(0,2.17,.253)],'807f72')
    panel([(0,2.097,.263),(s*.075,1.981,.223),(s*.109,2.158,.209),(s*.062,2.175,.236)],chalk,.001)
panel([(-.197,1.888,.099),(-.116,1.876,.151),(-.117,1.845,.147),(-.20,1.856,.094)],scuff)
for i in range(2):
    path([(-.184+i*.021,1.878,.125+i*.013),(-.18+i*.021,1.945,.137+i*.013)],.005,(chalk,brass)[i])
pinstripe([(.015,1.656,.164),(.019,1.694,.175),(.011,1.854,.208),(0,2.077,.26)],[.001,.041,.03,.018],'5e2222',.26)
oval((0,2.073,.261),(.032,.038,.026),'4f1e20')
path([(-.02,1.856,.217),(.036,1.863,.218)],.005,brass)
path([(x+.01,y,z+rz+.01) for y,x,z,rx,rz in torso[:10]],.004,ink)
for y,z in ((1.27,.102),(1.405,.094),(1.55,.109),(1.69,.137)):
    oval((-.014,y,z),(.013,.013,.005),brass,10,5)
    oval((-.014,y,z+.003),(.008,.008,.004),ink,10,5)
section([(2.01,0,.095,.097,.094),(2.14,0,.141,.105,.108),(2.265,0,.19,.085,.095),(2.394,0,.213,.093,.092)],ink,24,.067)

for s in (-1,1):
    group('LeftSleeve' if s<0 else 'RightSleeve',(s*.259,2.04,.02),'Breath')
    dz=.082*s
    arm=[(.903,.417,dz+.193,.058,.059),(.933,.417,dz+.185,.068,.069),(.97,.418,dz+.16,.06,.062),(1.08,.426,dz+.11,.054,.068),
         (1.222,.416,dz+.06,.063,.073),(1.323,.413,dz+.029,.077,.077),(1.395,.411,dz+.017,.067,.076),(1.424,.404,dz+.005,.078,.079),
         (1.455,.397,dz,.072,.063),(1.50,.399,dz-.004,.086,.073),(1.52,.392,dz-.005,.082,.073),(1.577,.381,dz*.97-.005,.068,.072),
         (1.765,.336,dz*.74,.078,.083),(1.87,.32,dz*.6,.087,.093),(2.012,.287,dz*.35+.009,.09,.109),(2.066,.27,dz*.25+.014,.091,.10),
         (2.102,.253,.018,.084,.095),(2.127,.235,.025,.057,.066)]
    section([(y,s*x,z,rx,rz) for y,x,z,rx,rz in arm],wool,20,.049,rag=.044)
    path([(s*(x+rx),y,z) for y,x,z,rx,rz in arm],.002,seam)
    for i in range(3):
        oval((s*.472,.947+.021*i,dz+.191-i*.009),(.006,.009,.009),brass,8,5)
    section([(.836,s*.42,dz+.205,.043,.049),(.866,s*.416,dz+.199,.049,.061),(.942,s*.416,dz+.18,.043,.049)],'767469',14,.032,rag=.018)
    # Long knuckled hands with individually posed fingers.
    wrist=V((s*.42,.864,dz+.196))
    def palm(x,y,z):
        return wrist+V((s*(x*.69-z*.72),y,x*.72+z*.69))
    loft([palm(*p) for p in [(0,.015,0),(0,-.032,0),(.005,-.074,.002),(.011,-.143,.009),(.005,-.171,.014),(.002,-.18,.014)]],
         [(.04,.037),(.034,.029),(.047,.031),(.063,.032),(.051,.024),(.028,.017)],skin,16,.04,direction=V((s*.69,0,.72)))
    for i in range(4):
        x=.023*(i-1.45)+.002
        length=(.211,.261,.237,.195)[i]+rand(-.018,.018)
        k=i-1.5
        finger=[palm(x*1.3,-.142,.016),palm(x*1.34,-.17,.016),palm(x*1.75,-.201,.018),palm(x*1.92,-.164-.38*length,.017),
                palm(x*1.99,-.164-.44*length,.025),palm(x*2.,-.164-.49*length,.035),palm(x*2.17,-.164-.78*length,.058),palm(x*2.1,-.164-.87*length,.075),palm(x*2.,-.164-.94*length,.103)]
        path(finger,[.019,.019,.013,.011,.014,.012,.009,.01,.004],skin,8)
        path([finger[-2],finger[-1],palm(x*1.8,-.164-.96*length,.122)],[.009,.006,.0005],ink,7)
        path([palm(0,-.022,-.027),palm(x*.7,-.07,-.029),palm(x*1.17,-.142,-.022)],.0037,'8c846f')
    path([palm(*p) for p in [(-.017,-.067,.01),(-.062,-.118,.023),(-.085,-.184,.047),(-.092,-.21,.078),(-.097,-.227,.118)]],[.027,.024,.019,.013,.002],skin,9)
