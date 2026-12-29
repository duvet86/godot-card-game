import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
SHELL,DEEP,CLAW,FOAM,NAVY,TOOTH,CORAL='58a9b8','2f7383','f7a23c','dff6ee','08202f','fffaf0','ff7d6b'
root=start('tidebastion'); C,R=(0,0,.5),(1.12,.92,.78)
half(root,SHELL,(0,0,.42),(1.14,.94,.8),True,sub=3,jitter=.025,seed=2); half(root,DEEP,(0,0,.44),(1.02,.84,.3),False,seed=3)
def barnacle(at,d,r,p=root):
    a=Vector(at); d=Vector(d).normalized(); spike(p,FOAM,a-d*r*.4,a+d*r*1.1,r,r*.55,7); ball(p,NAVY,a+d*r*1.1,(r*.42,r*.42,r*.42),seg=8)
# face under the wall
ball(root,NAVY,(0,-.68,.48),(.6,.32,.32))
MC,MR=(0,-.68,.48),(.6,.32,.32)
for n,sg in((7,1),(6,-1)):
    for i in range(n):
        x=(-.45+.9*i/(n-1))*(1 if sg>0 else .85); z=.48+sg*.27*math.sqrt(1-(x/.6)**2); p=on(MC,MR,x,z)+Vector((0,-.02,0)); L=(.2 if i%2 else .27) if sg>0 else .16
        q=on(MC,MR,x,z-sg*L)+Vector((0,-.05,0)); spike(root,TOOTH,p,q,.062 if sg>0 else .05)
for s in(-1,1): eye(root,(s*.32,-.82,.83),.13,.35,iris='ff8a2b*.85',brow=DEEP,side=s,angry=26)
# the reef: three towers with lit windows, battlements and coral
def tower(x,y,r,z0,z1):
    spike(root,FOAM,(x,y,z0),(x,y,z1),r*1.15,r*.9,9); spike(root,DEEP,(x,y,z1-.02),(x,y,z1+.12),r*1.12,r*1.16,9); ball(root,NAVY,(x,y,z1+.115),(r*.95,r*.95,.02),seg=9)
    for i in range(6): a=i*math.tau/6+.52; box(root,SHELL,(x+math.cos(a)*r*1.0,y+math.sin(a)*r*1.0,z1+.2),(r*.42,r*.42,.2),(0,0,a))
tower(0,.2,.42,.9,2.05); tower(-.62,.12,.29,.8,1.52); tower(.64,.16,.31,.8,1.68)
for x,y,z,k in((0,-.215,1.72,1.2),(-.62,-.175,1.28,.8),(.64,-.15,1.4,.85)):
    ball(root,NAVY,(x,y,z),(.13*k,.05,.19*k),seg=12); ball(root,'ffb52e*.9',(x,y-.03,z),(.085*k,.045,.14*k),seg=12)
for s in(-1,1): ball(root,NAVY,(s*.2,-.19,1.36),(.05,.05,.11),seg=8)
def coral(x,y,z,k,c):
    for dx,dz,r in((0,.5,.05),(-.2,.36,.04),(.2,.4,.04),(.34,.2,.03),(-.33,.18,.03)): tube(root,c,[(x,y,z),(x+dx*k*.5,y-.03,z+dz*k*.55),(x+dx*k,y-.02,z+dz*k)],r*k*1.3,r*k*.8,6,3)
coral(-.34,-.28,1.12,.8,CORAL); coral(.36,-.3,1.1,.7,CORAL); coral(.98,.1,.95,.7,CORAL); coral(-.98,.1,.9,.7,CORAL)
for at,d,r in(((-.75,-.45,.88),(-.5,-.6,.7),.13),((.78,-.42,.88),(.5,-.6,.7),.12),((-.5,-.62,.99),(-.2,-.7,.7),.09),((.52,-.62,1.0),(.2,-.7,.7),.085),((0,-.62,1.08),(0,-.6,.9),.11),((0,.75,1.1),(0,.6,.7),.16),((-.4,-.12,1.75),(-.4,-1,.2),.07),((.33,-.1,1.88),(.6,-1,.2),.06)): barnacle(at,d,r)
# banner
tube(root,DEEP,[(0,.2,2.1),(0,.2,2.78)],.03); f=node('sock_0',root,(0,.2,2.62)); plate(f,CLAW,[(0,.13),(.46,.02),(0,-.14)],0,.03,(.02,.19,2.62))
# legs
for s in(-1,1):
    for y,L in((-.1,1.0),(.3,1.05),(.68,.95)): tube(root,SHELL,[(s*.8,y*.8,.42),(s*(1.12+.1*L),y,.62),(s*(1.36+.1*L),y+.04,.03)],.1,.03,7)
# pincers, bigger and raised
for s,n in((-1,'swing_1'),(1,'swing_2')):
    c=node(n,root,(s*1.0,-.5,.42)); tube(c,DEEP,[(s*.85,-.35,.42),(s*1.12,-.62,.4),(s*1.26,-.7,.66)],.13,.12)
    ball(c,CLAW,(s*1.28,-.72,.86),(.31,.22,.31)); 
    tube(c,CLAW,[(s*1.4,-.72,.98),(s*1.56,-.74,1.32),(s*1.4,-.76,1.72)],.19,.015,8); tube(c,CLAW,[(s*1.12,-.72,1.0),(s*1.0,-.74,1.24),(s*1.1,-.76,1.5)],.13,.015,8)
    barnacle((s*1.3,-.92,.84),(0,-1,.1),.07,c)
finish(sys.argv[sys.argv.index('--')+1],.9)
