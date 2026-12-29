import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
GREEN,DEEP,PINK,CREAM,BARK,MOUTH='93bd4c','3d6424','ee7f9d','e6f0a4','6b4a2f','2a1020'
root=start('briarmaw'); h=node('bounce_0',root,(0,0,1.35)); C,R=(0,0,1.38),(.98,.92,.9)
ball(h,GREEN,C,R,seg=28)
spines(h,C,R,64,(PINK,CREAM,CREAM),.5,.1,lambda d: d.y<-.45 and -.75<d.z<.62 or d.z<-.62 or d.z>.86)
grin(h,C,R,(0,1.13),(.62,.34),6,5,MOUTH,length=.27,fat=.075)
for s in(-1,1):
    p=on(C,R,s*.36,1.72); eye(h,p+Vector((0,.03,0)),.13,.4,iris='ff5d7a*.8',brow=DEEP,side=s,angry=28)
# roots to stand on; they stay put while the body bounces
for i,(a,L) in enumerate(((200,.95),(245,.75),(295,.75),(340,.95),(35,.95),(145,.95),(90,.8))):
    a=math.radians(a); c,d=math.cos(a),math.sin(a)
    tube(root,BARK,[(c*.35,d*.35,.85),(c*.75,d*.7,.62),(c*(L+.05),d*L,.2),(c*(L+.32),d*(L+.26),.04)],.15,.035,7)
    tube(root,BARK,[(c*.85,d*.8,.4),(c*1.0-d*.2,d*.95+c*.2,.16),(c*1.12-d*.38,d*1.05+c*.38,.03)],.07,.02,6)
# a second, hungrier mouth on a vine
v=node('swing_0',root,(.1,.15,2.2))
tube(v,DEEP,[(.1,.15,2.1),(.32,.2,2.62),(.02,-.1,2.92),(-.32,-.42,2.72)],.09,.06)
for x,y,z in((.27,.2,2.5),(.16,.05,2.84)): spike(v,CREAM,(x,y,z),(x+.2,y+.05,z+.14),.04)
B,Q=(-.4,-.55,2.62),(.36,.36,.31); ball(v,PINK,B,Q,seg=20); grin(v,B,Q,(-.4,2.58),(.25,.15),5,4,MOUTH,length=.13,fat=.035)
for s in(-1,1):
    for k in(0,1): plate(v,GREEN,[(0,0),(.16,.16),(.42,.2),(.3,.02),(.14,-.06)],0,.04,(-.4+s*.12,-.3+k*.12,2.82-k*.06),s)
finish(sys.argv[sys.argv.index('--')+1],.88)
