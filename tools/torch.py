"""Close-up rescue lamp with ribbed grip, sealed glove and reinforced sleeve.
Run uv run --with numpy tools/torch.py from the project root.
"""
from environment import INK, GUN, IRON, SCALE, BRASS, OXIDE, OCHRE, Mesh
from math import sin, cos, tau

def rescue_lamp():
    m = Mesh()
    def ring(z, thickness, r, color):
        m.tube((0,0,z),(0,0,z+thickness),r,color,steps=32)
    ring(-.116,.237,.034,GUN)
    for i in range(17):
        ring(-.062+i*.009,.005,.036,INK if i%4 else IRON)
    ring(.09,.036,.039,OXIDE)
    ring(.098,.012,.041,INK)
    ring(.121,.016,.036,GUN)
    ring(.135,.003,.032,IRON)
    ring(.137,.005,.021,INK)
    for i in range(20):
        t = i*tau/20
        x,y = .035*cos(t),.035*sin(t)
        m.tube((x,y,.115),(x,y,.132),.0021,INK,steps=6)
    ring(-.083,.034,.044,INK)
    ring(-.093,.024,.049,IRON)
    ring(-.145,.058,.057,'ce812f')
    for i in range(16):
        t = i*tau/16
        x,y = .056*cos(t),.056*sin(t)
        m.tube((x,y,-.146),(x,y,-.107),.0038,'4a3223',steps=6)
    for z in (-.155,-.139,-.099):
        ring(z,.009,.059,INK)
    ring(-.177,.024,.062,GUN)
    ring(-.172,.005,.063,SCALE)
    ring(-.183,.013,.064,'171b1b')
    ring(-.185,.002,.053,'bdd6cb')
    m.box(0,.045,-.075,.047,.024,.054,INK,bevel=.004)
    m.box(0,.058,-.075,.035,.009,.038,'616767',bevel=.003)
    for i in range(4):
        m.box(0,.063,-.088+i*.009,.029,.002,.003,GUN)
    # Rubber-coated work glove. Seams curve around the palm and knuckle pads.
    m.tube((.01,-.029,.01),(.038,-.061,.095),.051,'242628',steps=12)
    for i in range(4):
        z = -.031+.028*i
        pts = [(.051,-.033,z),(.019,-.054,z),(-.019,-.046,z),(-.039,-.02,z),(-.038,.006,z)]
        m.pipe(pts,.0165,'353736',steps=10)
        m.tube(pts[-2],pts[-1],.017,'23272a',steps=10)
        m.box(-.041,-.016,z,.012,.023,.024,'454544',bevel=.005)
    m.pipe([(.049,-.03,.062),(.05,.011,.029),(.036,.034,-.011),(.015,.037,-.034)],.021,'323433',steps=12)
    m.tube((.034,.036,-.014),(.014,.039,-.036),.0215,'252726',steps=12)
    m.tube((.034,-.053,.06),(.057,-.076,.11),.058,INK,steps=16)
    m.tube((.05,-.065,.092),(.16,-.155,.3),.071,'434641',steps=16)
    for i, color in enumerate((GUN,'5b584c','343531',OXIDE,INK)):
        x,y,z = .055+.008*i,-.067-.007*i,.102+.015*i
        m.tube((x,y,z),(x+.007,y-.006,z+.014),.074,color,steps=16)
    # Caged lens and four recessed charge tabs.
    for i in range(6):
        x,y = .063*cos(i*tau/6),.063*sin(i*tau/6)
        m.tube((x,y,-.103),(x,y,-.19),.0054,BRASS,steps=6)
    for i in range(4):
        m.box(.028,.047,-.109-i*.009,.008,.007,.006,'8ef2d5')
    m.export("rescue_lamp")

if __name__ == '__main__':
    rescue_lamp()
