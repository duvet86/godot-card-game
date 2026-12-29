import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
DARK,ASH,ORANGE,CREAM,BONE,BLACK,HOT='3b2029','2a1a20','f59a3d','ffe0a8','ffe9c4','15151b','ff5a24*1'
root=start('ashmantle'); h=node('hover_0',root,(0,0,1.4))
# body: furnace chest, then a segmented tail with heat showing between the plates
ball(h,DARK,(0,0,1.45),(.46,.42,.52)); ball(h,HOT,(0,-.13,1.33),(.27,.32,.31))
for x in(-.18,-.09,0,.09,.18): ball(h,BLACK,(x,-.13,1.33),(.03,.345,.36-abs(x)*.35),seg=12)
for z,r in((.98,.35),(.7,.28),(.46,.2)):
    ball(h,DARK,(0,.03,z),(r,r,.17)); ball(h,HOT,(0,.03,z-.14),(r*.72,r*.72,.09))
spike(h,HOT,(0,.02,.36),(0,-.06,-.02+.08),.13,0,8)
for s in(-1,1):
    for z,r in((.98,.35),(.7,.28)): spike(h,BONE,(s*r*.9,.03,z),(s*(r+.2),.05,z-.12),.05)
# mantle: a ruff with ragged points
ball(h,CREAM,(0,0,1.84),(.6,.5,.17))
for i in range(14):
    a=i*math.tau/14+.22; c,d=math.cos(a),math.sin(a); L=.34 if i%2 else .24
    spike(h,CREAM,(c*.46,d*.38,1.82),(c*(.46+L*.75),d*(.38+L*.75),1.82-L*.85),.13,0,5)
# head
ball(h,DARK,(0,-.04,2.13),(.42,.38,.36))
for s in(-1,1):
    eye(h,(s*.2,-.33,2.17),.115,.38,brow=ASH,side=s,angry=26)
    spike(h,BONE,(s*.16,-.44,1.92),(s*.1,-.6,1.5),.075)
    tube(h,CREAM,[(s*.24,-.02,2.4),(s*.42,-.02,2.72),(s*.72,-.06,2.86),(s*.9,-.1,2.72)],.05,.022)
    for t,(x,z) in enumerate(((.4,2.68),(.55,2.8),(.72,2.86))): spike(h,CREAM,(s*x,-.05,z),(s*(x+.02+.05*t),-.05,z+.2),.03)
    # arms
    tube(h,DARK,[(s*.38,-.1,1.6),(s*.68,-.3,1.5),(s*.62,-.58,1.3)],.075,.055)
    rock(h,DARK,(s*.62,-.6,1.27),(.11,.11,.11),sub=1)
    for k in(-1,0,1): spike(h,BONE,(s*.62+k*.06,-.64,1.24),(s*.56+k*.09,-.84,1.1),.035)
# crown
ring(h,'8c8f97m',(0,0,2.42),.26,.045)
flame('flame_0',h,(0,-.04,2.42),.62)
for s,n in((-1,'flame_1'),(1,'flame_2')): flame(n,h,(s*.2,.02,2.4),.42)
# wings: charred rim, burning inside
upper=[(0,.12),(.2,.55),(.45,.92),(.75,1.2),(1.1,1.38),(1.45,1.44),(1.78,1.36),(1.66,1.08),(1.42,.98),(1.72,.74),(1.5,.55),(1.28,.55),(1.42,.24),(1.02,.2),(.55,.02),(0,-.08)]
lower=[(0,.02),(.55,.06),(1.0,.1),(1.32,-.08),(1.42,-.32),(1.12,-.36),(1.25,-.68),(.94,-.62),(.92,-1.06),(.66,-.74),(.4,-.62),(.12,-.36)]
for s,a,b in((-1,'wing_1','wing_2'),(1,'wing_3','wing_4')):
    for nm,pts,oz,oy,spot,sp in((a,upper,1.62,.14,(1.12,.98),.2),(b,lower,1.4,.24,(.88,-.2),.15)):
        o=(s*.2,oy,oz); w=node(nm,h,o)
        plate(w,ASH,pts,0,.07,o,s); inner=shrink(pts,.8)
        plate(w,ORANGE,inner,-.022,.114,o,s)
        for tip in((1.05,1.12),(1.3,.72),(1.0,.36)) if nm==a else((1.02,-.12),(.92,-.42),(.6,-.5)):  # glowing veins
            d=Vector((tip[0],0,tip[1])); q=Vector((.16,0,.1 if nm==a else -.08))
            tube(w,'ff5a30*.8',[(o[0]+s*q.x,o[1]-.03,o[2]+q.z),(o[0]+s*(q.x+d.x)/2,o[1]-.03,o[2]+(q.z+d.z)/2+.05),(o[0]+s*d.x,o[1]-.03,o[2]+d.z)],.026,.01,6,4)
        c=(o[0]+s*spot[0],o[1]+.035,o[2]+spot[1])
        ball(w,BLACK,c,(sp,.09,sp)); ball(w,'ff5a30*.7',c,(sp*.62,.12,sp*.62)); ball(w,'ffd84a*.9',c,(sp*.26,.145,sp*.26),seg=12)
        x,z=pts[6] if nm==a else pts[8]; e=pts[5] if nm==a else pts[9]
        spike(w,BONE,(o[0]+s*(x-(.2 if nm==a else .04)),o[1]+.03,o[2]+z-(.12 if nm==a else -.16)),(o[0]+s*(x+(.26 if nm==a else .08)),o[1],o[2]+z+(.22 if nm==a else -.2)),.06)
finish(sys.argv[sys.argv.index('--')+1],.86)
