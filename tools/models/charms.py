"""The power charms and newer traps. Pass which one after the file: ... -P charms.py -- fangs.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
WOOD,BARK,BONE,GREEN,LEAF,THORN,IRON,STONE,SLATE='8a5a38','5e3d2a','ffe9c4','4f7a34','8cc152','e6d6a8','6d7280m','a7a79f','74767c'
def vine(p,pts,r,n,colour=GREEN,seed=1):
    """A thorny stem."""
    tube(p,colour,pts,r,r*.75); rnd=random.Random(seed)
    for i in range(n):
        t=(i+.5)/n*(len(pts)-1); a,b=Vector(pts[int(t)]),Vector(pts[int(t)+1]); q=a.lerp(b,t%1); d=Vector((rnd.uniform(-1,1),rnd.uniform(-1,.4),rnd.uniform(-1,1))).normalized()
        spike(p,THORN,q+d*r*.6,q+d*r*3.4,r*.62,0,5)
def leaf(p,at,s,k,turn=0):
    x,y,z=at; plate(p,LEAF,[(0,0),(.22*k,.12*k),(.5*k,.34*k),(.62*k,.62*k),(.32*k,.52*k),(.08*k,.28*k)],0,.05*k,at,s)
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name)
if name=='fangs':          # a necklace of fangs
    n=node('swing_0',root,(0,0,1.75)); ring(n,BARK,(0,0,1.32),.55,.055,(math.radians(82),0,0),32)
    for i,(a,L) in enumerate(((-152,.3),(-128,.42),(-106,.55),(-90,.75),(-74,.55),(-52,.42),(-28,.3))):
        x,z=math.cos(math.radians(a))*.55,1.32+math.sin(math.radians(a))*.55; w=.075+L*.09
        ball(n,('c8452e','e8a33a')[i%2],(x,-.02,z),(w*1.15,w*1.1,w*.9),seg=12); tube(n,BONE,[(x,-.03,z-.03),(x*1.04,-.07,z-L*.5),(x*.98,-.01,z-L)],w,.008,8,4)
elif name=='thorncoat':    # a bramble cloak on a stand
    spike(root,BARK,(0,0,0),(0,0,1.35),.07,.05,7); ball(root,BARK,(0,0,.05),(.36,.36,.06)); ball(root,GREEN,(0,.05,.86),(.5,.34,.48)); ball(root,'2c4a22',(0,-.2,.8),(.2,.18,.42))
    for i in range(6): z=.42+i*.16; w=.56-abs(i-1.5)*.05; vine(root,[(-.16,-.36,z),(-w,-.1,z+.06),(-w*.7,.32,z),(w*.7,.32,z+.05),(w,-.1,z),(.16,-.36,z+.04)],.05,9,GREEN if i%2 else '3f6429',i)
    for s in(-1,1):
        ball(root,GREEN,(s*.44,.02,1.18),(.2,.2,.15)); spike(root,THORN,(s*.48,0,1.22),(s*.82,-.05,1.52),.09,0,5); leaf(root,(s*.1,-.2,1.3),s,.5)
elif name=='emberbrand':   # a branding iron, still hot
    n=node('wobble_0',root,(0,0,0)); rock(root,SLATE,(0,0,.1),(.5,.42,.17),jitter=.08); spike(n,WOOD,(0,0,.15),(0,0,.62),.09,.075,8); ring(n,IRON,(0,0,.62),.085,.03); spike(n,IRON,(0,0,.6),(0,0,.95),.05,.05,8)
    ring(n,'ff5a24*1.1',(0,-.02,1.3),.36,.065,(math.radians(90),0,0)); plate(n,'ffb03a*1.1',[(-.16,-.2),(.16,-.2),(.22,.0),(.1,.1),(.06,.3),(-.05,.12),(-.12,.2),(-.22,-.02)],-.06,.12,(0,0,1.28))
    for i,(x,z,h) in enumerate(((-.3,1.5,.34),(0,1.62,.46),(.3,1.5,.34))): flame('flame_%d'%i,n,(x,0,z),h)
elif name=='deeproots':    # a sprouting bulb
    ball(root,WOOD,(0,0,.62),(.42,.4,.4)); ball(root,'9be36a*.8',(0,-.3,.62),(.2,.14,.2)); ring(root,BARK,(0,-.36,.62),.21,.04,(math.radians(90),0,0))
    for i in range(8):
        a=i*math.tau/8+.2; x,y=math.cos(a),math.sin(a); tube(root,BARK if i%2 else WOOD,[(x*.25,y*.24,.42),(x*.55,y*.5,.34),(x*.75,y*.7,.12),(x*1.0,y*.95,.03)],.09,.02)
    s=node('swing_0',root,(0,0,.95)); tube(s,GREEN,[(0,0,.95),(.03,0,1.2),(0,0,1.42)],.06,.04)
    for q in(-1,1): leaf(s,(q*.02,-.02,1.36),q,.75); leaf(s,(q*.03,.0,1.12),q,.5)
elif name=='bramblewall':
    for x in(-.85,0,.85): spike(root,WOOD,(x,0,0),(x,0,1.15),.1,.085,7); spike(root,BONE,(x,0,1.13),(x,0,1.42),.09,0,7)
    for i in range(5): z=.2+i*.2; o=.14 if i%2 else -.14; vine(root,[(-1.1,o,z),(-.45,-o,z+.1),(0,o,z-.04),(.45,-o,z+.08),(1.1,o,z)],.06,13,GREEN if i%2 else '3f6429',i+3)
    for s in(-1,1): vine(root,[(s*1.05,-.12,.1),(s*.4,-.2,.6),(-s*.2,-.15,1.1)],.055,9,GREEN,8+s)
elif name=='mirrorpool':
    ball(root,'2a5870',(0,0,.06),(.92,.7,.08)); ball(root,'6fc4e6*.25',(0,-.01,.1),(.8,.6,.07),seg=28); 
    for R in(.25,.46): ring(root,'e8faff*.6',(0,-.02,.165),R,.014,seg=32,seg2=5)
    for i in range(13): a=i*math.tau/13; rock(root,(STONE,SLATE)[i%2],(math.cos(a)*.94,math.sin(a)*.73,.1),(.18,.16,.14+.05*(i%3)),(0,0,a),1,.12,i)
    h=node('hover_0',root,(0,.05,.95)); ring(h,'d8dce6m',(0,.05,.95),.42,.06,(math.radians(90),0,0),32); ball(h,'9fdcf2*.25',(0,.05,.95),(.4,.04,.4),seg=28); plate(h,'ffffff*1',[(-.2,-.05),(-.1,-.05),(.12,.26),(.02,.26)],-.03,.02,(0,.03,.95))
    for i in range(4): a=math.radians(45+90*i); spike(h,'d8dce6m',(math.cos(a)*.44,.05,.95+math.sin(a)*.44),(math.cos(a)*.66,.05,.95+math.sin(a)*.66),.07,0,5)
else:                      # spark leech: a fat coil with a round mouth, glowing with what it has drunk
    P='6d4a8c'; D='4a2f68'; pts=[(.55,.35,.18),(.0,.6,.2),(-.55,.3,.24),(-.5,-.2,.34),(.0,-.3,.55),(.3,-.1,.92),(.12,-.3,1.22)]; tube(root,P,pts,.2,.25,12,6); ball(root,P,pts[0],(.2,.2,.17)); tube(root,D,[(.6,.36,.16),(.9,.2,.1),(1.05,-.05,.06)],.15,.03)
    for i,(x,y,z) in enumerate(((-.34,.5,.24),(-.6,.05,.3),(-.26,-.3,.44),(.2,-.24,.74))): ball(root,'ffe14a*1.1',(x*1.08,y*1.05-.08,z+.12),(.15,.15,.13),seg=12)
    m=Vector((.1,-.5,1.26)); ball(root,D,m+Vector((0,.1,0)),(.33,.2,.33)); ball(root,'2a0f22',m,(.25,.13,.25))
    for i in range(9): a=i*math.tau/9; c,s=math.cos(a),math.sin(a); spike(root,BONE,m+Vector((c*.25,-.05,s*.25)),m+Vector((c*.1,-.13,s*.1)),.045,0,5)
    for i,(x,z,k) in enumerate(((-.5,1.0,.3),(.62,1.35,.26),(-.3,1.55,.22))): h=node('hover_%d'%i,root,(x,-.2,z)); plate(h,'ffe14a*1.2',[(a*k,b*k) for a,b in((-.2,0),(.05,.42),(-.12,.4),(.16,1),(.1,.58),(.3,.6),(.08,0))],0,.05,(x,-.2,z))
finish(sys.argv[-1],.88 if name=='emberbrand' else 1.0)
