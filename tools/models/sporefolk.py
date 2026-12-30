"""The mushroom colony. Pass which one after the file: ... -P sporefolk.py -- mycelord.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
CAP,RIM,GILL,STEM,SHADE,SPORE,DARK,BONE='b8406a','7d2648','f0c9a0','efe2c4','cdb894','ffb84a*1','3a1a2c','fffaf0'
def cap(p,at,r,h,spots=9,seed=1,colour=CAP,small=False):
    x,y,z=at; half(p,colour,at,(r,r,h),True,2 if small else 3,.025,seed,None if small else GILL); ring(p,RIM,(x,y,z+.01),r*.95,r*.07,seg=12 if small else 24,seg2=5 if small else 6)
    for i in range(0 if small else 16):
        a=i*math.tau/16; spike(p,SHADE,(x+math.cos(a)*r*.86,y+math.sin(a)*r*.86,z-.03),(x+math.cos(a)*r*.3,y+math.sin(a)*r*.3,z-.09),.025,.025,4)
    for i in range(spots):
        u=.92-.68*(i+.5)/spots; a=i*2.39996+seed; q=math.sqrt(1-u*u); k=r*(.1+.05*(i%3))
        ball(p,SPORE,(x+q*math.cos(a)*r*.98,y+q*math.sin(a)*r*.98,z+u*h*.98),(k,k,k*.7),seg=6 if small else 9)
def shroom(p,at,k,lean=0,seed=2):
    x,y,z=at; t=(x+lean*k,y,z+k*.8); spike(p,STEM,at,t,k*.24,k*.17,8,True); cap(p,t,k*.5,k*.42,4,seed,small=True)
def spores(p,places):
    for i,(x,y,z,r) in enumerate(places): ball(node('hover_%d'%i,p,(x,y,z)),SPORE,(x,y,z),(r,r,r),seg=8,smooth=False)
def arm(p,s,a,b,c,r):
    tube(p,STEM,[a,b,c],r,r*.7); 
    for k in(-1,0,1): spike(p,SHADE,c,(c[0]+k*r*1.3+s*.03,c[1]-r*1.6,c[2]-r*2.4),r*.5,0,5)
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name)
if name=='puffkin':
    c,r=(0,0,.5),(.43,.4,.47); ball(root,STEM,c,r); ball(root,SHADE,(0,.02,.2),(.46,.43,.2))
    for s in(-1,1):
        ball(root,SHADE,(s*.22,-.2,.09),(.17,.24,.1)); eye(root,(s*.18,-.33,.66),.095,.35,iris='ff9a3c*.85',brow=SHADE,side=s,angry=12)
        arm(root,s,(s*.38,-.05,.55),(s*.56,-.15,.45),(s*.55,-.32,.36),.055)
    grin(root,c,r,(0,.4),(.19,.1),4,3,DARK,length=.1,fat=.035)
    cap(root,(0,.02,.88),.76,.52,11); shroom(root,(.5,.38,0),.55,.15); spores(root,((-.8,-.2,.95,.05),(.86,-.1,1.15,.04),(-.62,.1,1.5,.035)))
elif name=='sporrel':
    c,r=(0,0,.78),(.56,.5,.72); ball(root,STEM,c,r); ball(root,SHADE,(0,.02,.24),(.6,.55,.24))
    for s in(-1,1):
        tube(root,SHADE,[(s*.3,0,.3),(s*.5,-.2,.16),(s*.62,-.5,.05)],.13,.05); tube(root,SHADE,[(s*.2,.2,.3),(s*.55,.4,.14),(s*.8,.45,.04)],.12,.04)
        eye(root,(s*.23,-.4,1.06),.115,.38,iris='ff9a3c*.85',brow=RIM,side=s,angry=25)
        arm(root,s,(s*.48,-.05,.95),(s*.86,-.2,.95),(s*.88,-.52,.72),.09); shroom(root,(s*.62,-.08,.98),.5,s*.3,3+s)
    grin(root,c,r,(0,.68),(.34,.2),6,5,DARK,length=.19,fat=.05)
    cap(root,(0,.04,1.32),1.0,.6,14,2); shroom(root,(-.42,.0,1.76),.42,-.2,5); shroom(root,(.8,.55,0),.7,.1,6); shroom(root,(-.85,.5,0),.5,-.1,7)
    spores(root,((-1.15,-.2,1.3,.06),(1.2,-.2,1.65,.05),(-.9,.1,2.0,.045),(.75,-.7,1.05,.045)))
else:
    c,r=(0,0,1.05),(.82,.72,.98); ball(root,STEM,c,r); ball(root,SHADE,(0,.03,.32),(.9,.82,.32))
    for i in range(9):   # roots spread like a skirt
        a=i*math.tau/9+.35; x,y=math.cos(a),math.sin(a); tube(root,SHADE,[(x*.6,y*.55,.42),(x*1.0,y*.95,.2),(x*1.35,y*1.2,.04)],.17,.04)
    for s in(-1,1):
        eye(root,(s*.32,-.58,1.46),.15,.38,iris='ff7a2c*1',brow=RIM,side=s,angry=30)
        arm(root,s,(s*.7,-.05,1.3),(s*1.25,-.25,1.35),(s*1.22,-.72,.95),.14)
        shroom(root,(s*.98,-.12,1.36),.6,s*.25,8+s); shroom(root,(s*1.15,.65,0),.8,s*.1,3+s)
        for k,(x,y) in enumerate(((.95,-.45),(.7,-.75),(1.1,.05))):   # threads hang from the rim
            n=node('swing_%d'%(k+(3 if s>0 else 0)),root,(s*x,y,1.84)); tube(n,GILL,[(s*x,y,1.86),(s*x*1.02,y-.02,1.62),(s*x*.98,y,1.45)],.035,.018,6,3); ball(n,SPORE,(s*x*.98,y,1.42),(.06,.06,.06),seg=8,smooth=False)
    grin(root,c,r,(0,.9),(.52,.3),8,7,DARK,length=.28,fat=.07)
    cap(root,(0,.05,1.86),1.3,.62,18,3); cap(root,(0,.08,2.5),.72,.42,9,5,'d65a78')
    for i in range(5): a=-2.7+i*.56; shroom(root,(math.cos(a)*.84,.05+math.sin(a)*.84,2.3),.42,math.cos(a)*.3,i+1)
    spores(root,((-1.5,-.3,1.5,.07),(1.55,-.3,2.0,.06),(-1.2,.1,2.6,.05),(1.0,-.9,1.35,.05),(.95,.1,2.85,.05)))
finish(sys.argv[-1],{'puffkin':.95,'sporrel':.86,'mycelord':.82}[name])
