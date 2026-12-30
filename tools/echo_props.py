"""Original quarantine props for Shift End. Bake with uv run --offline --with numpy tools/echo_props.py.
All measurements in metres. Ground centre origin. Vessel fronts face +Z.
"""
from math import sin, cos, tau, pi
from random import Random
import sys
import numpy as np
import environment as env
from environment import Mesh, INK, GUN, IRON, ALLOY, OCHRE, PAPER, RED, BRASS, OXIDE, SCALE

env.MATS.update({k: None for k in ('Neon', 'Glass', 'Bubble', 'Tissue', 'Bed', 'Cold')})
TEAL, BLUE, REDG, GOLD = '57fce5', '77d6ff', 'ff3b21', 'ffb748'
RUBBER, CHALK, BONE, GORE, BLOOD, MEAT = '141217', 'd3d1b8', 'dec8a0', '42121b', '6b1321', 'ac5047'
JADE, CERAMIC = '397a71', 'b4b39f'
R = Random(19304)
Y = (0, 1, 0)
Z = (0, 0, 1)


class Kit(Mesh):
    def lathe(self, pts, radii, col, mat='Hull', steps=10, direction=Y, flatten=1):
        """Parallel-transport profile with smooth normals. Close ends with near-zero radii."""
        p, n, c, uv, ind = self.surfaces[mat]
        tint = np.array(env.rgb(col))
        pts = np.array(pts, dtype=float)
        if np.isscalar(radii):
            radii = [radii]*len(pts)
        start = len(p)
        assert len(radii) == len(pts)
        ang = np.arange(steps)*tau/steps
        axis = np.array(direction, dtype=float)
        for i, (centre, rad) in enumerate(zip(pts, radii)):
            a, b = max(i-1,0), min(i+1,len(pts)-1)
            h = pts[b]-pts[a]
            length = np.linalg.norm(h)
            h = h/length
            ortho = np.cross(h, axis)
            if np.linalg.norm(ortho) < 1e-5:
                ortho = np.cross(h, Z if abs(h[2]) < .85 else Y)
            ortho = ortho/np.linalg.norm(ortho)
            axis = np.cross(ortho, h)
            arm = (np.cos(ang)[:,None]*axis)
            elbow = np.sin(ang)[:,None]*ortho
            locs = centre+(arm+elbow*flatten)*rad
            normal = arm+elbow/flatten-h*((radii[b]-radii[a])/length)
            normal /= np.linalg.norm(normal, axis=1)[:,None]
            p.extend(locs)
            n.extend(normal)
            c.extend(np.minimum(1, tint*(.91+.14*np.sin(21*locs[:,:1]+locs[:,1:2]*8+locs[:,2:3]*3))))
            uv.extend(locs[:,(0,1)]*.85+locs[:,2:3]*.62)
            if i:
                for j in range(steps):
                    x = start+(i-1)*steps+j
                    y = start+(i-1)*steps+(j+1)%steps
                    ind.extend((x,y,x+steps,x+steps,y,y+steps))

    def egg(self, x, y, z, a, b, d, col, mat='Hull', steps=10, rings=7):
        t = np.linspace(-1.55,1.55,rings)
        self.lathe([(x,y+sin(v)*b,z) for v in t],np.cos(t)*a,col,mat,steps,(1,0,0),d/a)

    def rim(self, x, y, z, r, tube, col, mat='Hull', vertical=False, steps=32, arc=(0,tau)):
        p = [(x+r*cos(t),y+r*sin(t),z) if vertical else (x+r*cos(t),y,z+r*sin(t))
             for t in np.linspace(*arc,steps+1)]
        self.lathe(p,tube,col,mat,7,Z if vertical else Y)

    def hose(self, pts, r=.022, col=RUBBER, mat='Hull', steps=7):
        pts = np.array(pts)
        path = [pts[0]]
        for a,b in zip(pts, pts[1:]):
            path.extend((a*.75+b*.25, a*.25+b*.75))
        path.append(pts[-1])
        self.lathe(path,r,col,mat,steps)

    def col(self, x,y,z,r,h,color,mat='Hull',steps=12):
        self.tube((x,y-h*.5,z),(x,y+h*.5,z),r,color,mat,steps)

    def bolt(self, x,y,z,r=.02,color=SCALE):
        self.tube((x,y,z-.007),(x,y,z+.005),r,color,steps=6)

    def readout(self,x,y,z,w,h,col,seed=1):
        self.box(x,y,z,w,h,.06,GUN,bevel=.022)
        self.box(x,y,z+.031,w*.91,h*.88,.012,RUBBER,bevel=.015)
        for i in range(4):
            self.box(x-w*.33,y+(i-1.5)*h*.17,z+.039,w*.108,h*.052,.005,col,'Neon')
            size = w*(.14+.28*abs(cos(i*2+seed)))
            self.box(x-w*.21+size*.5,y+(i-1.5)*h*.17,z+.039,size,h*.031,.005,col,'Neon')
        for i in range(9):
            self.box(x+w*(.29+.011*i),y,z+.039,w*.006,h*(.42 if i%2 else .52),.004,PAPER)

    def logo(self,x,y,z,s,col=RED):
        self.box(x,y,z,s,.3*s,.004,col)
        self.box(x,y,z+.002,.3*s,s,.004,col)

    def finish(self, name):
        all_pts = []
        total = 0
        for p,n,c,uv,ind in self.surfaces.values():
            assert len(p)==len(n)==len(c)==len(uv)
            assert np.isfinite(p).all() and np.isfinite(n).all()
            all_pts.extend(p)
            total += len(ind)//3
        corners = np.array(all_pts)
        print(f'{name}: {total} tris, {len(self.surfaces)} materials',corners.min(0).round(3),corners.max(0).round(3))
        self.export('p2prop_'+name)


def tank():
    m = Kit()
    # Machined pressure cap, gauge, inlet manifolds and safety rails.
    for y,r,h,col,mat in [
            (.07,.88,.14,GUN,'Hull'),(.16,.84,.08,RUBBER,'Hull'),(.275,.81,.19,CERAMIC,'Hull'),
            (.397,.756,.07,INK,'Hull'),(.44,.745,.025,TEAL,'Neon'),(.48,.735,.055,IRON,'Hull'),
            (2.58,.73,.06,IRON,'Hull'),(2.63,.735,.025,TEAL,'Neon'),(2.68,.76,.07,INK,'Hull'),
            (2.78,.82,.14,CERAMIC,'Hull'),(2.89,.775,.08,GUN,'Hull'),(2.96,.63,.08,INK,'Hull')]:
        m.col(0,y,0,r,h,col,mat,40)
    m.col(0,1.525,0,.696,2.1,TEAL,'Glass',40)
    for i in range(16):
        t = (i+.5)*tau/16
        x,z = cos(t),sin(t)
        for y,r in [(.27,.81),(2.78,.82)]:
            m.col(r*x,y,r*z,.052,.165,GUN,steps=8)
            m.col(r*x,y+.024,r*z,.054,.048,OCHRE,steps=8)
        if i in (0,7,8,15):
            m.col(.77*x,1.525,.77*z,.054,2.28,IRON,steps=10)
            for y in (.65,2.42):
                m.col(.77*x,y,.77*z,.072,.26,GUN)
                m.col(.77*x,y,.77*z,.074,.064,BRASS)
        if i in (9,10,11,12,13,14):
            m.col(.754*x,1.55,.754*z,.066,2.3,GUN)
            m.col(.618*x,1.55,.618*z,.033,2.2,TEAL,'Neon')
    for i in (-1,1):
        x = .74*i
        m.hose([(x,.34,.17),(1.14*x,.6,.32),(x,.95,.38),(.92*x,1.38,.31),
                (1.08*x,1.77,.25),(x,2.3,.17),(.92*x,2.7,.11)],.042)
        m.hose([(x,.29,-.08),(x*1.11,.52,-.27),(x*.99,.94,-.38),(x,1.24,-.31),
                (x*1.15,1.82,-.12),(x*1.1,2.57,-.2),(x*.94,2.79,-.19)],.035,OXIDE)
    m.readout(0,.273,.842,.49,.186,TEAL)
    m.box(0,2.777,.827,.45,.169,.05,RUBBER,bevel=.023)
    for k in range(10):
        m.box((k-4.5)*.038,2.777,.856,.022,.064,.013,TEAL if k<6 else IRON,'Neon' if k<6 else 'Hull')
    # The inverted, blind specimen is fed by an umbilical line threaded through the palate.
    def tissue(pts,r,col=BONE):
        m.lathe(pts,r,col,'Tissue',10)
    tissue([(0,1.02,.15),(-.02,1.28,.06),(-.02,1.48,-.05),(.01,1.67,-.13),(.07,1.85,-.2),
            (.12,2.05,-.22),(.19,2.23,-.15),(.26,2.34,-.05),(.35,2.44,.06)],
            [.09,.11,.19,.23,.14,.105,.052,.028,.009],'ac7c6d')
    for i in range(10):
        t = i/9
        m.egg(-.03+.18*t,1.33+.8*t,.105-.245*t,.046,.055,.053,CHALK,'Tissue',8,5)
    for s in (-1,1):
        for k in range(6):
            y = 1.44+k*.081
            d = .2+.085*sin(k*.73)
            tissue([(0,y,-.19),(s*d*.65,y-.05,-.19),(s*d,y-.08,-.074),(s*d*.91,y-.053,.068),
                    (s*d*.53,y+.05,.136),(s*.047,y+.097,.151)],[.021,.026,.029,.022,.017,.003])
        # Mismatched forearms and long jointed claws.
        sy = s*.085
        tissue([(s*.11,1.46,-.05),(s*.24,1.54,.01),(s*.32,1.69,.05),(s*.43,1.86+sy,.12),
                (s*.45,1.75+sy,.154),(s*.46,1.42+sy,.22),(s*.409,1.31+sy,.245)],
               [.052,.095,.065,.045,.066,.027,.046],'a97565')
        for j in range(4):
            x = s*(.389+j*.023)
            tissue([(x,1.36+sy,.23),(x,1.26+sy,.274),(x+.04*s,1.18+sy-j*.034,.308),
                    (x-.032*s,1.12+sy-j*.036,.352),(x-.069*s,1.13+sy-j*.034,.362)],
                   [.019,.017,.012,.009,.002],CHALK)
    m.egg(-.021,1.015,.15,.214,.265,.226,'c3afa2','Tissue',18,12)
    m.egg(0,1.141,.319,.129,.135,.062,GORE,'Tissue')
    for i in range(16):
        t = tau*i/16
        tissue([(.119*cos(t),1.14+.118*sin(t),.341),(.092*cos(t),1.14+.096*sin(t),.395),
                (.076*cos(t),1.14+.072*sin(t),.406)],[.023,.017,.001],BONE)
    for s in (-1,1):
        m.egg(s*.095-.018,.953,.345,.068,.029,.025,GORE,'Tissue')
        m.egg(s*.095-.018,.954,.369,.017,.007,.006,GOLD,'Neon',7,4)
        for i in range(6):
            x = s*(.035+i*.019)
            m.hose([(x,.93,.264),(x*1.35,.84,.27),(x*1.78,.67,.21),(x*1.64,.521,.118)],
                   .007+.002*(i%3),MEAT,'Tissue',5)
    m.hose([(0,1.14,.36),(0,1.2,.538),(-.22,1.49,.48),(-.24,1.87,.449),(.12,2.3,.34),(.164,2.57,.07)],.03,GORE,'Tissue')
    for i in range(67):
        t = R.random()*tau
        r = R.uniform(.405,.64)
        d = R.uniform(.005,.021)
        cy = R.uniform(.57,2.46)
        m.egg(r*sin(t),cy,r*cos(t),d,1.12*d,d,'aafefe','Bubble',6,4)
        # Every vertex of a bubble shares a birth height and rise speed for the GPU animation.
        m.surfaces['Bubble'][3][-24:] = [(cy,8*d)]*24
    m.finish('tank')


def core():
    m = Kit()
    # A shrine of stolen optic nerves. A distorted iris sits over the surgical table's centre line.
    for y,w,h,d,col in [(.07,3.2,.14,2.5,INK),(.17,3.03,.1,2.4,GUN),(.237,2.95,.034,2.25,REDG),
                        (.346,2.98,.182,2.28,IRON),(.47,2.71,.1,2.05,INK)]:
        m.box(0,y,0,w,h,d,col,'Neon' if col==REDG else 'Hull',bevel=.012)
    for i in range(18):
        m.box((i-8.5)*.146,.35,1.157,.084,.113,.038,INK,bevel=.012)
    m.col(0,.59,0,.72,.16,GUN,steps=28)
    m.col(0,.688,0,.61,.054,REDG,'Neon',28)
    m.col(0,.742,0,.54,.077,BRASS,steps=28)
    for s in (-1,1):
        # Inverted organ pipes emerge from the carapace.
        for j in range(4):
            x = s*(.08+.196*j)
            h = 2.42-.123*j
            m.col(x,.52+h*.5,-.89,.091,h,IRON)
            m.col(x,.575+h*.5,-.798,.033,h-.33,REDG,'Neon',8)
            m.col(x,.51+h,-.89,.106,.17,GUN)
            m.col(x,.527+h,-.89,.108,.039,BRASS)
        for j in range(3):
            x = s*(1.35-.19*j)
            h = 1.24+j*.39
            z = .66-.28*j
            m.col(x,.365+h*.5,z,.139,h,GUN)
            for r,y,col,t in [(.141,.65,BRASS,.08),(.142,.78,IRON,.047),(.158,.34+h,BRASS,.15),
                             (.105,.53+h,INK,.25),(.092,.708+h,IRON,.106)]:
                m.col(x,y,z,r,t,col)
            for k in range(6):
                m.col(x,.94+k*.11,z,.145,.038,REDG if k%3==0 else RUBBER,'Neon' if k%3==0 else 'Hull')
            m.hose([(x,.738+h,z),(x,.864+h,z-.118),(x,.819+h,z-.58),
                    (x,.529+h,z-.82),(x,.644,z-.82)],.053)
            m.hose([(x*.89,.81,z),(x*.84,.72,z+.21),(x*.72,.642,z+.34),
                    (x*.597,.566,z+.29),(x*.575,.554,0)],.033,OXIDE)
        # Inlaid bronze pointed arch and side buttresses.
        for depth in (-.64,.03):
            for inset,color in [(0,BRASS),(.129,GUN)]:
                q = 1-inset
                path = [(s*q,.414,depth),(s*q,.922,depth),(s*q,1.64,depth),
                        (s*q*.976,2.018,depth),(s*q*.881,2.35,depth),(s*q*.728,2.566,depth),
                        (s*q*.501,2.77,depth),(s*q*.26,2.924,depth),(0,3.032,depth)]
                m.lathe(path,.058,color)
                for x,y,z in path[2:-1]:
                    m.egg(x,y,z,.073,.094,.072,SCALE,'Hull',8,5)
        # Organic cable harness feeding the iris.
        for j in range(9):
            q = .24+.15*j
            x,y,z = .65*cos(q),1.53+.61*sin(q),.31*sin(q)-.12
            m.hose([(s*x,y,z),(s*(x+.16),y+.14,z+.15),(s*.782,1.86+.05*j,.24-.043*j),
                    (s*.946,2.247+.025*j,.11-.072*j),(s*.899,1.82,.048-.091*j),
                    (s*.89,1.131-.053*j,-.096-.058*j)],
                   .025 if j%2 else .041,[RUBBER,MEAT,GORE][j%3],'Tissue')
        for j in range(6):
            x = .365+.092*j
            y = 1.6-.081*j
            m.hose([(s*x,y,.311),(s*(x+.12),y-.205,.372),(s*(x-.067),y-.463,.388),
                    (s*(x-.115),y-.61,.211),(s*(x-.135),.522,.124)],.024,GORE if j%2 else MEAT,'Tissue')
        m.readout(s*1.18,.576,1.034,.409,.264,REDG,4)
        for k in range(5):
            m.bolt(s*(.83+.13*k),.35,1.177,.024,IRON)
    # Vertebrae and an incomplete restraining halo.
    for i in range(11):
        m.egg(0,.731+i*.072,.47+.085*cos(i*.31),.171,.047,.109,BONE,'Tissue')
    for z,r,thick,col in [(-.33,.892,.067,BRASS),(-.312,.786,.018,REDG),(.267,.787,.039,IRON),(.316,.785,.016,REDG)]:
        m.rim(0,1.662,z,r,thick,col,'Neon' if col==REDG else 'Hull',True,44)
    for i in range(24):
        t = i*tau/24
        x,y = .787*cos(t),1.662+.787*sin(t)
        m.tube((x,y,.24),(x,y,.355),.038,BRASS,steps=8)
        m.bolt(x,y,.36,.024,INK)
        if i%2:
            m.lathe([(1.11*x,1.662+1.11*(y-1.662),-.39),(x,y,.18),
                    (.93*x,1.662+.93*(y-1.662),.41),(.78*x,1.662+.78*(y-1.662),.473),
                    (.624*x,1.662+.624*(y-1.662),.393)],[.058,.037,.054,.042,.009],CERAMIC)
    m.egg(0,1.645,-.021,.684,.612,.56,BLOOD,'Tissue',22,15)
    for s in (-1,1):
        for i in range(12):
            # Unequal convolution ridges running from the occipital socket to a shared cornea.
            q = (i+.6)*pi/12
            p = []
            r = []
            for j in range(13):
                t = 2.54-j*.169
                a = q+.106*cos(7*t+q*5)+.028*sin(t*12)
                p.append((s*(.629*sin(t)*sin(a)+.047),1.628+.611*sin(t)*cos(a),.542*cos(t)))
                r.append(.056+.031*sin(t)+.012*cos(5*q+3*t))
            m.lathe(p,r,[MEAT,'bc6150','933638'][i%3],'Tissue',8)
    for r,th,z,col,mat in [(.325,.052,.481,'822737','Tissue'),(.294,.036,.55,BONE,'Tissue'),
                           (.267,.024,.574,GORE,'Tissue'),(.148,.013,.694,REDG,'Neon')]:
        m.rim(0,1.61,z,r,th,col,mat,True)
    m.egg(0,1.61,.534,.267,.261,.173,'e0b49c','Tissue',20,14)
    m.egg(0,1.61,.677,.159,.16,.054,'d72d13','Neon',20,14)
    m.egg(0,1.61,.711,.055,.132,.035,'1d060b','Tissue',16,9)
    for i in range(32):
        t = tau*i/32
        r = .126+.015*cos(t*7)
        m.lathe([(.157*cos(t),1.61+.157*sin(t),.692),(r*cos(t),1.61+r*sin(t),.721)],
                [.008,.003],GOLD,'Neon',5)
    m.egg(.069,1.681,.719,.033,.023,.012,PAPER,'Neon',7,5)
    m.finish('core')


def pod():
    m = Kit()
    # Reinforced capsule with ceramic compression seals and a partially frosted window.
    m.box(0,1.271,-.282,1.192,2.528,.613,GUN,bevel=.165)
    m.box(0,1.26,-.081,1.173,2.397,.343,IRON,bevel=.181)
    m.box(0,1.26,.084,.988,2.176,.163,RUBBER,bevel=.164)
    for s in (-1,1):
        m.box(s*.506,1.28,.196,.149,2.111,.441,CERAMIC,bevel=.058)
        m.box(s*.413,1.26,.283,.037,1.941,.162,BLUE,'Neon')
        m.box(s*.546,1.236,.433,.056,1.512,.032,GUN)
        for y in (.53,.67,1.428,2.05):
            m.box(s*.516,y,.263,.197,.089,.417,GUN)
            m.bolt(s*.507,y,.477,.033)
        for y in (.56,1.931):
            m.hose([(s*.554,y,-.423),(s*.595,y+.056,-.369),(s*.599,y+.132,-.156),
                    (s*.584,y+.2,.211),(s*.54,y+.238,.323)],.025,BRASS)
        m.hose([(s*.33,2.321,.134),(s*.313,2.124,.237),(s*.39,2.056,.241),
                (s*.38,1.71,.295),(s*.31,1.51,.265),(s*.307,.491,.213)],.021,OXIDE)
    for y,h in [(.204,.408),(2.377,.346)]:
        m.box(0,y,0,1.25,h,1.156,CERAMIC,bevel=.073)
        m.box(0,y,.56,1.089,h*.79,.067,GUN,bevel=.035)
        for i in range(6):
            for s in (-1,1):
                m.box(s*(.293+.037*i),y,.598,.017,.114,.004,INK)
    m.logo(0,2.375,.598,.181,BLUE)
    m.readout(0,.219,.564,.458,.215,BLUE)
    m.box(0,1.292,.514,.898,1.82,.018,BLUE,'Glass',.117)
    # Stranded occupant. Blank gauze, fixed facepiece, acoustic pickup in the throat.
    def cloth(pts,r,color):
        m.lathe(pts,r,color,'Cold',12,(1,0,0),.81)
    cloth([(0,1.074,.243),(0,1.235,.265),(0,1.42,.275),(0,1.575,.253),
           (0,1.643,.243),(0,1.699,.245)],[.142,.156,.153,.205,.18,.072],JADE)
    m.egg(0,1.835,.278,.134,.17,.138,'9c715c','Cold',16,11)
    m.egg(0,1.925,.261,.139,.109,.141,'41372f','Cold',14,8)
    m.egg(0,1.793,.312,.106,.119,.103,'bc987e','Cold',14,8)
    m.egg(0,1.822,.398,.026,.055,.037,'c69879','Cold',10,7)
    for s in (-1,1):
        x = s*.064
        m.egg(x,1.864,.404,.042,.021,.011,'583b32','Cold',9,6)
        m.egg(x,1.858,.412,.034,.012,.009,'bc977e','Cold',9,6)
        m.lathe([(s*.019,1.892,.406),(s*.059,1.903,.403),(s*.106,1.886,.375)],
                [.007,.013,.006],GORE,'Cold',6)
        m.egg(s*.132,1.847,.272,.043,.078,.072,IRON,'Cold')
        m.hose([(s*.144,1.842,.279),(s*.183,1.782,.252),(s*.166,1.701,.265),
                (s*.105,1.61,.301)],.013,INK,'Cold')
        cloth([(s*.074,1.177,.277),(s*.096,1.087,.245),(s*.116,.829,.277),
               (s*.109,.756,.285),(s*.114,.611,.278),(s*.116,.422,.294)],
              [.081,.101,.093,.077,.084,.063],JADE)
        cloth([(s*.158,1.59,.266),(s*.223,1.537,.275),(s*.263,1.312,.258),
               (s*.266,1.235,.267),(s*.284,1.125,.292),(s*.273,1.044,.317)],
              [.068,.092,.067,.071,.062,.052],JADE)
        m.egg(s*.268,.968,.322,.055,.094,.037,'ac8265','Cold')
        for i in range(4):
            x = s*(.233+i*.021)
            m.lathe([(x,.944,.337),(x,.873+i*.009,.359),(x-.013*s,.854+i*.008,.338)],
                    [.014,.011,.005],'ac8265','Cold',6)
        m.hose([(s*.076,1.762,.429),(s*.119,1.686,.459),(s*.243,1.617,.417),
                (s*.297,1.538,.331),(s*.343,1.401,.244),(s*.324,1.169,.211)],.018,RUBBER)
        m.box(s*.23,1.532,.354,.069,.089,.026,OCHRE,bevel=.014)
    m.egg(0,1.753,.415,.087,.064,.046,INK,'Cold')
    m.tube((0,1.749,.422),(0,1.749,.488),.046,IRON)
    m.bolt(0,1.749,.489,.036,GUN)
    for y,w in [(.661,.621),(1.163,.732),(1.447,.768)]:
        m.box(0,y,.431,w,.085,.032,'463e37',bevel=.014)
        m.box(.041,y,.453,.138,.093,.017,ALLOY,bevel=.019)
        m.box(.042,y,.466,.093,.056,.012,INK)
        m.box(.044,y,.476,.041,.039,.009,OCHRE)
    m.finish('pod')


def surgery():
    m = Kit()
    # Tilting autopsy gurney. Stirrups are still locked, the middle restraint has been cut.
    for i in (-1,1):
        x = i*.78
        m.box(x,.193,0,.184,.107,.926,GUN,bevel=.031)
        for j in (-1,1):
            z = j*.373
            m.tube((x,.097,z-.041),(x,.097,z+.041),.097,RUBBER,steps=14)
            m.tube((x,.097,z-.049),(x,.097,z+.049),.06,IRON,steps=14)
            m.box(x,.149,z,.07,.102,.108,GUN)
            m.tube((x,.266,z),(x*.681,.684,z),.052,IRON)
            m.tube((x*.774,.519,z),(x*.553,.733,z),.073,GUN)
            m.tube((x*.926,.624,z),(x*.73,.246,z),.036,BRASS)
    m.box(0,.292,0,1.86,.143,.533,CERAMIC,bevel=.054)
    m.box(0,.753,0,2.117,.153,.918,GUN,bevel=.071)
    for y,h,r,col in [(.42,.15,.24,INK),(.529,.151,.186,IRON),(.62,.118,.14,ALLOY)]:
        m.col(0,y,0,r,h,col,steps=20)
    m.box(0,.837,0,2.382,.085,.948,CERAMIC,bevel=.032)
    for x,w in [(-.936,.491),(-.241,.866),(.703,.945)]:
        m.box(x,.942,0,w,.149,.831,'58817b','Bed',.047)
        for s in (-1,1):
            m.box(x,.944,s*.42,w*.94,.017,.014,'9dafa3')
    m.box(-.947,1.054,0,.314,.112,.616,'cdc7b4','Bed',.054)
    for s in (-1,1):
        z = s*.49
        for x in (-1.04,-.54,.413,.964):
            m.col(x,.919,z,.023,.315,ALLOY)
            m.col(x,.829,z,.046,.118,INK,steps=8)
            m.bolt(x,.835,s*.539,.024)
        for x in (-1.04,.413):
            m.tube((x-.039,1.084,z),(x+.564,1.084,z),.028,IRON)
        for x in (-.52,.934):
            m.box(x,.99,s*.434,.143,.185,.036,'492d22',bevel=.012)
            m.box(x,1.036,0,.143,.037,.902,'492d22')
            for i in range(7):
                m.col(x,1.055,i*.035-.214,.009,.004,INK)
            m.box(x,1.059,.261,.163,.021,.105,ALLOY,bevel=.009)
            m.box(x,1.071,.261,.114,.011,.061,'492d22')
        m.hose([(-.069,.797,s*.39),(-.01,.64,s*.464),(.176,.437,s*.36),
                (.24,.409,s*.31),(.314,.515,s*.24),(.448,.762,s*.23)],.018,OXIDE)
    m.box(.112,.941,.422,.129,.186,.049,'591e1e')
    m.box(.112,.752,.456,.118,.257,.024,'4c2922')
    m.readout(-.332,.724,.469,.284,.127,REDG)
    # Blood trails reaching the wheels.
    for i in range(8):
        x = R.uniform(-.404,.132)
        h = R.uniform(.05,.232)
        m.box(x,.848-h*.5,.477,.007+R.random()*.011,h,.005,GORE)
        m.egg(x,.848-h,.478,.008,.017,.007,BLOOD,'Hull',6,4)
    # Torso harness, surgical tools, and specimen cup.
    for k in range(2):
        x = .347+k*.039
        m.tube((x,1.026,.244),(x+.129,1.026,.12),.009,ALLOY,steps=7)
        m.rim(x,1.028,.244,.022,.006,IRON,steps=10)
    m.col(.737,1.078,-.151,.059,.124,IRON,steps=12)
    m.col(.737,1.141,-.151,.052,.005,BLOOD,steps=12)
    m.box(-1.106,1.096,-.449,.077,.315,.064,IRON,bevel=.021)
    m.box(-1.104,1.209,-.431,.177,.181,.109,CERAMIC,bevel=.042)
    m.logo(-1.104,1.208,-.374,.093)
    m.finish('surgery')


def lamp():
    m = Kit()
    m.col(0,2.951,0,.19,.098,IRON,steps=18)
    m.col(0,2.858,0,.111,.094,GUN,steps=18)
    for s in (-1,1):
        x = s*.482
        z = s*.093
        m.hose([(0,2.867,0),(x*.62,2.839,z),(x,2.786,z),(x,2.596,z)],.049,CERAMIC)
        m.hose([(0,2.885,.099),(x*.782,2.876,z+.095),(x*1.109,2.819,z+.108),
                (x*1.06,2.56,z+.103),(x,2.487,z+.066)],.014,INK)
        m.egg(x,2.641,z,.097,.095,.109,GUN)
        m.col(x,2.544,z,.048,.173,IRON)
        m.egg(x,2.392,z,.371,.145,.371,CERAMIC,'Hull',24,9)
        m.col(x,2.34,z,.386,.078,GUN,steps=28)
        m.col(x,2.283,z,.351,.042,IRON,steps=28)
        m.rim(x,2.261,z,.344,.012,TEAL,'Neon')
        for j in range(7):
            t = tau*j/7
            a = x+.229*cos(t)
            b = z+.229*sin(t)
            m.col(a,2.25,b,.094,.047,INK,steps=12)
            m.col(a,2.225,b,.076,.018,'d4fff4','Neon',12)
            m.col(a,2.212,b,.032,.011,PAPER,'Neon',8)
        m.col(x,2.197,z,.041,.181,GUN)
        m.col(x,2.111,z,.052,.022,BRASS)
    m.finish('lamp')


def research():
    m = Kit()
    # Stainless lab bench with individually-pulled drawers, ventilated thermal unit and kickboard.
    m.box(0,.069,-.028,2.064,.138,.79,INK,bevel=.029)
    m.box(0,.479,-.027,2.126,.728,.819,IRON,bevel=.049)
    m.box(0,.866,0,2.2,.093,.949,CERAMIC,bevel=.027)
    m.box(0,.923,-.431,2.18,.079,.067,GUN)
    for s in (-1,1):
        x = s*.731
        for i in range(3):
            h = .257+i*.223
            m.box(x,h,.39,.612,.212,.064,SCALE,bevel=.022)
            m.box(x,h,.429,.263,.059,.018,GUN,bevel=.017)
            m.box(x,h,.447,.196,.018,.022,IRON)
            m.box(x-.235,h+.042,.425,.069,.043,.013,PAPER)
        m.hose([(s*.431,.918,-.321),(s*.28,1.083,-.283),(s*.21,1.12,-.339),
                (s*.132,1.211,-.334)],.016,RUBBER)
    m.box(0,.475,.402,.741,.652,.067,GUN,bevel=.037)
    m.readout(0,.626,.436,.486,.178,GOLD)
    for i in range(11):
        m.box((i-5)*.051,.334,.441,.024,.186,.017,INK)
    # CRT oscilloscope: wandering action potential and signal scales.
    x = .114
    m.box(x,1.289,-.216,.831,.664,.419,CERAMIC,bevel=.073)
    m.box(x,1.284,-.017,.767,.571,.094,GUN,bevel=.054)
    m.box(x-.055,1.29,.029,.588,.453,.032,RUBBER,bevel=.061)
    for i in range(6):
        m.box(x-.329,1.147+.055*i,.049,.018,.005,.005,SCALE)
    for i in range(8):
        m.box(x-.269+.058*i,1.105,.049,.005,.011,.005,SCALE)
    for j in range(3):
        y = 1.174+j*.114
        pts = []
        for k in range(34):
            h = (.089,-.045,.019)[k%12-4] if k%12 in (4,5,6) else .006*cos(k*1.794+j)
            pts.append((x-.308+k*.015,y+h*(1-.122*j),.052))
        m.lathe(pts,.0035,[GOLD,TEAL,REDG][j],'Neon',5)
    for j in range(4):
        m.bolt(x+.308,1.124+.117*j,.033,.043,IRON)
        m.bolt(x+.308,1.124+.117*j,.046,.023,OCHRE if j==0 else INK)
    m.box(.176,.948,.259,.591,.057,.269,GUN,bevel=.018)
    for k in range(10):
        for j in range(4):
            m.box(-.052+k*.051,.987,.184+j*.051,.044,.021,.043,SCALE if k<8 else OCHRE)
    # Binocular laboratory microscope, trimmable head, turret and separate stage.
    x = -.58
    m.box(x,.946,.025,.431,.062,.491,CERAMIC,bevel=.025)
    m.col(x,.992,.061,.091,.027,TEAL,'Neon')
    m.hose([(x,.973,-.137),(x,1.061,-.196),(x,1.279,-.169),(x,1.44,-.066),
            (x,1.437,.056)],.058,CERAMIC)
    m.box(x,1.116,.032,.371,.031,.259,INK)
    m.box(x,1.137,.033,.144,.014,.08,ALLOY)
    m.egg(x,1.148,.033,.039,.008,.021,MEAT)
    m.col(x,1.381,.052,.077,.156,GUN)
    m.col(x,1.298,.052,.086,.031,BRASS)
    m.col(x,1.224,.052,.027,.119,IRON)
    for s in (-1,1):
        m.tube((x+s*.053,1.305,.051),(x+s*.104,1.219,.051),.022,ALLOY)
        m.tube((x+s*.048,1.417,.067),(x+s*.054,1.591,.206),.034,CERAMIC)
        m.tube((x+s*.054,1.554,.173),(x+s*.054,1.622,.236),.044,INK)
        m.tube((x+s*.052,1.211,-.146),(x+s*.098,1.211,-.146),.049,IRON)
    # Sample rack with sealed red, amber and green vials.
    for y in (.931,1.057):
        m.box(.81,y,.17,.48,.032,.322,IRON)
    for i in range(4):
        for j in range(2):
            x,z = .638+i*.113,.101+j*.141
            h = R.uniform(.24,.38)
            m.col(x,.948+h*.5,z,.042,h,GORE if i%2 else JADE,steps=9)
            m.col(x,.977+h,z,.049,.068,[OXIDE,OCHRE,SCALE,JADE][i],steps=9)
            m.col(x,1.147,z,.043,.052,PAPER,steps=9)
    m.box(.817,1.177,-.246,.374,.531,.253,JADE,bevel=.044)
    m.logo(.813,1.293,-.115,.158,PAPER)
    m.finish('research')


def bunk():
    m = Kit()
    # Enclosed rescue berths. Both blankets drape over the lower rail, one far enough to hide a shoe.
    m.box(0,1.171,-.461,2.248,2.342,.127,GUN,bevel=.083)
    for s in (-1,1):
        x = 1.074*s
        m.box(x,1.19,-.034,.134,2.38,.944,IRON,bevel=.047)
        m.box(x,1.197,.441,.089,1.991,.039,GUN)
        for y in (.208,1.235,2.219):
            m.box(x,y,.446,.133,.164,.067,CERAMIC,bevel=.031)
            m.bolt(x,y,.485,.036,GUN)
        for y in (.752,1.811):
            m.box(x*1.06,y,-.036,.011,.527,.698,GUN)
            for j in range(5):
                m.box(x*1.064,y+.081*j-.162,-.036,.013,.028,.48,INK)
    m.box(0,2.322,-.046,2.206,.116,.932,CERAMIC,bevel=.042)
    for k in range(2):
        y = .211+1.052*k
        m.box(0,y,-.013,2.133,.164,.938,GUN,bevel=.059)
        m.box(0,y,.455,2.084,.071,.024,IRON)
        m.box(0,y+.15,-.03,2.023,.145,.829,CERAMIC,bevel=.061)
        m.egg(-.737,y+.266,-.03,.269,.094,.354,'d9d0b6','Hull',14,8)
        m.box(-.975,y+.764,-.109,.091,.172,.443,IRON,bevel=.031)
        m.box(-.922,y+.752,-.109,.017,.079,.348,'ffa258','Neon',.006)
        m.readout(-.864,y,.453,.264,.138,GOLD,k)
        for j in range(4):
            m.box(.614+j*.071,y,.476,.038,.042,.011,GUN)
        # Pleated folded blanket with a stitched ochre band and narrow edge hem.
        nx = 25
        for i in range(nx):
            def edge(a):
                t = a/nx
                x = -.49+1.407*t-.049*k
                h = .249+.019*cos(23.*t+k)+.015*sin(t*42+k)
                hang = .321+.083*cos(5*t+k) if k==0 else .286+.102*sin(12*t+k)
                fold = .013*cos(41*t+1.8*k)
                return [(x,y+h,-.382),(x+.014,y+h+.009,.086),(x,y+h+.008,.34),
                        (x,y+h-.017,.439+fold),(x,y+h-.086,.485+fold),
                        (x,y+h-hang,.49+fold),(x,y+h-hang-.026,.491+fold)]
            low, high = edge(i), edge(i+1)
            col = OCHRE if i in (2,4) else '355758' if k else '5d6355'
            for j in range(6):
                face = [low[j],low[j+1],high[j+1],high[j]]
                m.face(face,col if j!=5 else INK)
                m.face(face[::-1],GUN)
        # Recessed life-support plaque and a row of old personal photographs.
        m.box(.531,y+.658,-.381,.77,.324,.043,INK,bevel=.046)
        for i in range(3):
            x = .301+i*.216
            m.box(x,y+.658,-.351,.169,.213,.031,PAPER)
            m.box(x,y+.681,-.332,.128,.135,.011,[GUN,'6e5650',JADE][i])
            m.box(x,y+.773,-.327,.042,.041,.009,BRASS)
        m.box(.319,y+.184,.449,1.343,.044,.059,GUN)
        for x in (-.343,.956):
            m.col(x,y+.358,.449,.021,.379,IRON)
        m.tube((-.343,y+.534,.449),(.956,y+.534,.449),.023,IRON)
    for x in (.675,.984):
        m.col(x,.863,.484,.027,1.726,BRASS)
    for i in range(5):
        m.tube((.675,.281+i*.307,.484),(.984,.281+i*.307,.484),.023,IRON)
    m.finish('bunk')


def garden():
    m = Kit()
    # Capillary irrigators and an overgrown culture escaped from the lower nutrient tray.
    m.box(0,1.135,-.443,2.121,2.27,.101,GUN,bevel=.061)
    for s in (-1,1):
        x = s*1.039
        m.box(x,1.131,-.009,.122,2.262,.94,IRON,bevel=.047)
        m.box(x,1.12,.436,.052,2.059,.077,INK)
        for j in range(4):
            m.box(x,.168+j*.653,.44,.105,.104,.103,BRASS)
        m.col(x*.896,1.235,-.319,.031,2.059,'7fe795','Neon')
        m.hose([(x*.802,.154,-.182),(x*.832,.486,-.263),(x*.847,1.041,-.235),
                (x*.843,1.783,-.251),(x*.778,2.211,-.293)],.024,BRASS)
    m.box(0,2.22,0,2.2,.16,.993,CERAMIC,bevel=.058)
    m.box(0,.068,0,2.196,.136,.993,GUN)
    for j in range(2):
        y = .244+.978*j
        m.box(0,y,0,2.116,.203,.917,JADE,bevel=.054)
        m.box(0,y+.117,0,1.937,.079,.801,INK)
        m.box(0,y+.054,.441,2.114,.039,.097,SCALE)
        m.box(0,y+.875,-.089,1.903,.047,.406,'b4ffa1','Neon')
        m.readout(-.642,y,.452,.382,.15,'93ff65',j)
        for i in range(7):
            x = (i-3)*.267
            z = (.121 if i%2 else -.133)+R.uniform(-.051,.05)
            m.col(x,y+.18,z,.132,.131,IRON,steps=10)
            m.col(x,y+.242,z,.136,.039,GUN,steps=10)
            m.col(x,y+.265,z,.126,.013,'342419',steps=10)
            h = R.uniform(.328,.49)
            m.hose([(x,y+.242,z),(x+.021,y+.359,z+.027),(x-.019,y+h+.158,z),
                    (x+.019,y+h+.242,z)],.012,'70853b','Hull',5)
            for k in range(7):
                t = 2.397*k+i
                base = np.array([x,y+.289+k*h/7,z])
                size = R.uniform(.13,.242)*(1.0-.047*k)
                u = np.array((cos(t),0,sin(t)))
                v = np.array((-sin(t),0,cos(t)))
                color = R.choice(['679543','8ca04e','2f6542','508a31','507b43','995637'])
                for s in (-1,1):
                    # Ridged leaves, two-sided and curled toward the grow lamp.
                    edge, mid = [], []
                    for q in (0,.36,.71,1):
                        a = base+size*(q*u+(1.75*q-q*q*(1.67-.12*k))*np.array(Y))
                        mid.append(a)
                        edge.append(a+size*sin(pi*q)*(s*.281*v-.097*np.array(Y)))
                    for l in range(3):
                        f = [mid[l],mid[l+1],edge[l+1],edge[l]]
                        if l==0:
                            f = f[:-1]
                        elif l==2:
                            f = f[:2]+f[-1:]
                        m.face(f,color)
                        m.face(f[::-1],'334e31')
            if i in (1,4,6):
                for k in range(3):
                    m.egg(x+sin(tau*k/3)*.045,y+h+.202+sin(k)*.06,z+cos(tau*k/3)*.045,
                          .034,.057,.034,OXIDE if k else BLOOD,'Hull',7,5)
            if j==1 and i in (1,4):
                for k in range(5):
                    m.hose([(x,.29+y,.167),(x+.11*cos(k),.232+y,.432),(x+.08*cos(2*k),y+.121,.481),
                            (x+.079*sin(k),y-.239,.47),(x+.12*sin(k*3),y-.53+cos(k)*.145,.44)],.009,
                           '985e3c' if k%2 else '737339',steps=5)
    m.finish('garden')


if __name__ == '__main__':
    for fn in [tank, surgery, lamp, research, bunk, garden, pod, core]:
        if not sys.argv[1:] or fn.__name__ in sys.argv[1:]:
            R.seed(19304 + sum(map(ord, fn.__name__)))
            fn()


