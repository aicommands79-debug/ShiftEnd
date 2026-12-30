"""Run blender -b --factory-startup -P tools/brood.py to rebuild the two nest creatures."""
from pathlib import Path
import sys
from math import sin, cos, pi
sys.path.insert(0, str(Path(__file__).resolve().parent))
from characters import (Biped, Model, X, Y, Z, V, rot, MATS, TOOTH, TENDON, MEAT,
                        INK, BONE, TISSUE, SCAR, organic, socket, gum, fang)

SHELL, JOINT, SCALE = '151622', '4c2c3c', '385153'
NODE = '@CoreChitin'
MATS['CoreChitin'] = (.18, .24, '83ffe8', '24ffca')


def skitter():
    """Alternating tripod gait, six hooked limbs, split jaws and paired light organs."""
    m = Model('skitter')
    m.joint('Body', (0,.37,0), 'Anchor')
    m.oval((0,.39,.13), (.48,.49,.86), JOINT, rot(12))
    m.oval((0,.45,.16), (.40,.43,.71), NODE, rot(12))
    for j in range(5):
        z = -.14+j*.13
        m.oval((0,.48+.06*sin(j*.8),z),(.58-.03*j,.31,.30), SHELL if j%2 else SCALE, rot(-30))
        m.cable([(0,.52,z),(0,.65,z+.06),(0,.69,z+.21)],[.05,.029,.002],BONE)
    m.oval((0,.37,-.26),(.42,.30,.43),SHELL)
    gum(m,(0,.394,-.498),.124,.014,.024,.021)
    gum(m,(0,.247,-.474),.094,.031,.007,.016)
    for i in range(-3,4):
        fang(m,V((i*.023,.252,-.476)),(-.006*i,.051+.023*sin(i),-.016),.011)
    for s in [-1,1]:
        m.joint('Body')
        socket(m,(s*.122,.44,-.407),.044,NODE,-s*28)
        for j in range(3):
            a=V((s*(.091-.033*j),.491+.014*j,-.405+.015*j))
            m.oval(a,(.046,.061,.062),JOINT)
            m.oval(a-Z*.022,(.026,.029,.032),NODE)
            m.cable([a,a+V((s*.024,.047,.036)),a+V((s*.062,.099,.181))],
                    [.013,.011,.001],SCALE)
        for j in range(3):
            a=V((s*.177,.403,-.14+.14*j))
            m.cable([a,a+X*s*.147+Y*.095,a+X*s*.243+Y*(.29+.03*j)-Z*.077],
                    [.044,.034,.002],BONE if j%2 else MEAT)
        m.joint('Feeler'+str(s),(s*.09,.43,-.29),'Body')
        m.cable([(s*.09,.43,-.29),(s*.22,.59,-.41),(s*.31,.65,-.62),(s*.37,.61,-.84)],
                [.025,.017,.007,.001],JOINT)
        for j in range(5):
            a=V((s*(.213+.023*j),.59+j*.015,-.41-.053*j))
            m.cable([a,a+V((s*.012,.047,.03)),a+V((s*.023,.075,.098))],
                    [.005,.003,.0006],BONE,5)
        for j in range(3):
            m.joint('Body')
            m.oval((s*.222,.395,.05+j*.115),(.066,.115,.06),NODE,rot(22))
            root = V((s*.15,.35,-.22+j*.24))
            m.joint(f'L{s}_{j}', root, 'Body')
            knee = root + V((s*(.32+.11*(j%2)),.16,(j-1)*.23))
            toe = knee + V((s*.135,-.49,(j-1)*.16))
            m.tube(root,knee,.072,SCALE,TENDON,7)
            m.oval(knee,(.12,.125,.12),SHELL,sides=7)
            m.cable([knee,knee.lerp(toe,.37)+X*s*.076,toe],[.067,.052,.004],TOOTH)
            for i in range(3):
                thorn=knee.lerp(toe,.31+.09*i)+X*s*.075
                m.cable([thorn,thorn+V((s*.043,.013,.017)),thorn+V((s*.065,.068,.041))],
                        [.014,.008,.001],SCALE,5)
        m.joint('Jaw'+str(s),(s*.16,.32,-.36),'Body')
        m.cable([(s*.16,.32,-.36),(s*.24,.27,-.54),(s*.18,.22,-.67),(s*.04,.25,-.75)],
                [.071,.058,.035,.003],BONE)

    m.joint('Body')
    m.oval((0,.324,-.462),(.233,.189,.099),'100612')
    for s in (-1,1):
        m.joint('Body')
        for i in range(5):
            a=V((s*(.013+i*.023),.399,-.498))
            m.cable([a,a-Z*.041-Y*.052,a-Y*(.085+.028*sin(i+1))-Z*.022],
                    [.014,.01,.001],TOOTH,6)
        m.joint('Jaw'+str(s))
        for i in range(5):
            a=V((s*(.22-.032*i),.23,-.625-i*.027))
            m.cable([a,a-X*(s*.03)+Y*.055,a+Y*.102],[.018,.011,.001],MEAT)
    for name, period in [('Idle',1.7),('Walk',.65),('Sprint',.255)]:
        def step(t):
            stride = 0 if name=='Idle' else 1
            pose = {'Body':rot(3*sin(t), 4*sin(t), 4*stride*cos(t))}
            for s in [-1,1]:
                pose['Jaw'+str(s)] = rot(3*cos(t+s),s*(2+13*sin(t+s*.23)),s*5*cos(t))
                pose['Feeler'+str(s)] = rot(12*sin(2*t+s),s*11*cos(t+s),4*cos(t))
                for j in range(3):
                    phase = t + (pi if s*(-1)**j < 0 else 0)
                    pose[f'L{s}_{j}'] = rot(0, s*stride*sin(phase)*29, s*stride*max(0,cos(phase))*17)
            return (0,.017+.015*cos(t*(2 if stride else 1)),0),pose
        m.clip(name,period,18,step)
    return m


def matriarch():
    """A walking nest with a hinged radial maw and two rows of translucent egg sacs."""
    m = Biped('matriarch', (1.04,.55,.102), .15, (0,1.75,-.30),
              (.398,1.68,-.08),(.623,1.07,-.07),(.57,.52,-.52))
    organic(m,True)
    m.joint('Spine')
    m.tube((0,1,0),(0,1.86,-.085),(.41,.34),SHELL,[(0,.42),(.46,.81),(.77,1),(1,.62)],16)
    m.oval((0,1.48,-.29),(.43,.62,.32),NODE)
    for s in [-1,1]:
        m.joint('Spine')
        for j in range(6):
            h = 1.21+j*.09
            w = .22+.029*j
            m.cable([(0,h,.16),(s*w,h+.095,.04),(s*w,h+.08,-.26),(s*.087,h-.03,-.43)],
                    [.067,.055,.029,.005],BONE)
        for j in range(4):
            a = V((s*.18,1.48+j*.105,.09))
            b = a+V((s*(.75-.105*j),.23+j*.062,.14))
            c = b+V((s*.12,.22,-.18))
            m.cable([a,b,c,c+V((-s*.14,.085,-.18))],[.142,.091,.049,.002],JOINT,10)
            m.oval(a.lerp(b,.81),(.19,.28,.22),NODE if j%2 else MEAT,rot(0,0,-s*25))
        m.joint('Upper'+str(s))
        shoulder=m.pivot['Upper'+str(s)]
        m.oval(shoulder,(.43,.45,.52),SCALE)
        for j in range(3):
            a = shoulder + V((s*.13,-j*.1,.03))
            m.cable([a,a+V((s*.19,.07,.11)),a+V((s*.36,.28,.09))],[.098,.052,.002],TOOTH)
        m.joint('Lower'+str(s))
        el,wrist=m.pivot['Lower'+str(s)],m.pivot['Hand'+str(s)]
        m.tube(el,wrist,.135,JOINT,TENDON,10)
        m.joint('Hand'+str(s))
        m.cable([wrist,wrist+V((s*.126,-.1,-.18)),wrist+V((s*.075,-.32,-.3)),
                 wrist+V((-s*.039,-.42,-.25))],[.097,.063,.043,.003],BONE)
    m.joint('Head')
    m.oval((0,1.84,-.42),(.55,.53,.52),INK)
    m.joint('Oculus',(0,1.83,-.628),'Head')
    m.oval((0,1.83,-.642),(.246,.253,.155),NODE,sides=24)
    m.oval((0,1.83,-.705),(.061,.198,.048),'080309',sides=16)
    m.oval((.019,1.871,-.731),(.019,.029,.012),TOOTH)
    # Pigmented strands taper inward to a slit pupil.
    for j in range(37):
        a=2*pi*j/37
        d=V((.113*cos(a),.121*sin(a),0))
        p=V((0,1.83,-.642))
        m.cable([p+d-Z*.031,p+d*.82-Z*.058,p+d*(.42+.16*cos(j*2))-Z*.076],
                [.009,.005,.001],MEAT if j%3 else SCAR,5)
    m.joint('Head')
    for j in range(26):
        a=2*pi*j/26
        out=X*cos(a)+Y*sin(a)
        root=V((0,1.83,-.631))+out*.115
        m.cable([root+Z*.038,root-Z*.038,root-out*(.026+.012*sin(j*1.7))-Z*.093],
                [.019,.011,.001],BONE if j%3 else MEAT)
    for i in range(10):
        angle = i*pi/5
        out = X*cos(angle)+Y*sin(angle)
        pt = V((0,1.84,-.48))+out*.19
        m.joint('Petal'+str(i),pt,'Head')
        m.cable([pt,pt+out*.119-Z*.14,pt+out*.19-Z*.33,pt+out*.14-Z*.46],
                [.09,.107,.072,.002],SCALE if i%2 else MEAT,10)
        for j in range(3):
            a = pt+out*(.026+.03*j)-Z*(.139+.061*j)
            m.cable([a,a-out*.05-Z*.04,a-out*.117-Z*.05],[.029,.02,.002],TOOTH)
        # Barbed crown and trailing sensory threads move with the petals.
        root=pt+out*.15-Z*.235
        m.cable([root,root+out*.19+Z*.051,root+out*.335+Z*.22,root+out*.48+Z*.16],
                [.055,.039,.028,.002],BONE,9)
        m.cable([root,root+out*.21-Z*.08,root+out*.24-Z*.24,root+out*.17-Z*.37],
                [.022,.016,.009,.002],MEAT)
        root=pt+out*.168-Z*.233
        tangent=V((-out.y,out.x,0))
        # Secondary eyes are sunk into the membrane of each hinged petal.
        m.oval(root,(.085,.085,.088),TISSUE)
        m.oval(root-Z*.036,(.046,.046,.046),NODE)
        for s in (-1,1):
            m.cable([pt-out*.013-Z*.061,pt+out*.073-Z*.162+tangent*s*.085,
                     root+tangent*s*.067-Z*.057,pt+out*.141-Z*.459],
                    [.011,.022,.015,.002],SCAR if i%3 else BONE)
    m.animate()
    for clip,(times,tracks) in m.animations.items():
        angles=[t/times[-1]*2*pi for t in times]
        tracks[('Oculus','rotation')]=[
            list(q)[1:]+[q.w] for q in
            (rot(7*sin(a),16*sin(2*a)**9,12*cos(a)) for a in angles)]
        for i in range(10):
            angle=i*pi/5
            tracks[('Petal'+str(i),'rotation')] = [
                list(rot(0,0,angle*180/pi) @ rot(0,-9*sin(a+i*.63)+9*max(0,cos(a))**8,0) @ rot(0,0,-angle*180/pi))
                for a in angles]
            # Convert mathutils quaternions (wxyz) to glTF rotation order (xyzw).
            key=('Petal'+str(i),'rotation')
            tracks[key]=[q[1:]+q[:1] for q in tracks[key]]
    return m


if __name__ == '__main__':
    skitter().save()
    matriarch().save()
