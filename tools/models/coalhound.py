"""The coal hounds. Pass which one after the file: ... -P coalhound.py -- pyremane.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
COAL,DARK,HOT,GOLD,BONE,BLACK='454552','2c2b36','ff5a24*1','ffb03a*.9','ffe9c4','15151b'
def coal(p,c,r,n,size,seed=1):
    """Lumps of coal packed round a fire, which shows between them."""
    rnd=random.Random(seed); ball(p,HOT,c,[x*.93 for x in r])
    for i in range(n):
        z=1-2*(i+.5)/n; a=i*2.39996; q=math.sqrt(1-z*z); d=(q*math.cos(a),q*math.sin(a),z)
        k=size*rnd.uniform(.88,1.12)
        rock(p,DARK if i%4==0 else COAL,[c[j]+d[j]*r[j]*.8 for j in range(3)],(k,k,k),(rnd.random()*3,rnd.random()*3,0),1,.1,seed*50+i)
def leg(p,x,y,top,r,back):
    """One leg: a lump at the hip, a hot joint, a shin and a clawed paw."""
    s=1 if x>0 else -1; knee=(x+s*r*.15,y+(.12 if back else -.04)*top*1.4,top*.52)
    rock(p,COAL,(x,y,top*.95),(r*1.15,r*1.35,top*.36),jitter=.09,seed=int(9+s+y*7),sub=1)
    ball(p,HOT,knee,(r*.66,)*3,seg=12)
    spike(p,DARK,knee,(x+s*r*.15,y-.03,.1),r*.72,r*.55,7)
    rock(p,COAL,(x+s*r*.15,y-r*.45,r*.42),(r*.95,r*1.25,r*.5),jitter=.07,seed=4,sub=1)
    for k in(-1,0,1): spike(p,BONE,(x+s*r*.15+k*r*.5,y-r*1.4,r*.38),(x+s*r*.15+k*r*.6,y-r*2.1,.03),r*.2,0,5)
def head(at,k,ear,teeth,brow=26,muzzle=1.0):
    """The lower jaw stays put; everything above it is in jaw_0, which opens."""
    x,y,z=at; P=lambda a,b,c:(a*k,y+b*k*(muzzle if b<-.4 else 1),z+c*k)
    rock(root,DARK,P(0,-.5,-.3),(.27*k,.56*k*muzzle,.13*k),jitter=.05,seed=6); ball(root,HOT,P(0,-.45,-.17),(.21*k,.45*k*muzzle,.07*k))
    j=node('jaw_0',root,P(0,.05,-.12))
    rock(j,COAL,P(0,0,.1),(.5*k,.46*k,.42*k),jitter=.06,seed=7)
    rock(j,COAL,P(0,-.58,.0),(.3*k,.5*k*muzzle,.21*k),jitter=.05,seed=8)
    rock(j,BLACK,P(0,-1.04,.1),(.13*k,.09*k,.09*k),sub=1)
    ball(j,HOT,P(0,-.36,-.08),(.24*k,.4*k*muzzle,.08*k))
    for s in(-1,1):
        eye(j,P(s*.25,-.37,.24),.105*k,.42,iris='ffd23d*.85',brow=DARK,side=s,angry=brow)
        a,b=P(s*.3,.08,.38),P(s*(.3+ear*.28),.2,.38+ear); spike(j,DARK,a,b,.19*k,0,5)
        spike(j,HOT,P(s*.29,-.03,.42),P(s*(.3+ear*.24),.1,.38+ear*.76),.1*k,0,4)
        rock(j,DARK,P(s*.42,-.1,-.08),(.16*k,.22*k,.2*k),sub=1,jitter=.08,seed=3)   # cheek
        for i in range(teeth):
            t=-.42-i*(.52/max(1,teeth-1)); L=.3 if i==teeth-1 else .17
            w=lambda t: .28*math.sqrt(max(.05,1-((t+.58)/.5)**2))   # follows the muzzle to its tip
            spike(j,BONE,P(s*w(t),t,-.06),P(s*(w(t)+.02),t-.03,-.1-L),.05*k,0,5)
            if i<teeth-1: spike(root,BONE,P(s*w(t-.06)*.85,t-.08,-.24),P(s*w(t-.06)*.88,t-.09,-.06),.042*k,0,5)
    return j,P
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name)
if name=='smudgel':      # all head and paws, one little flame for a tail
    coal(root,(0,.22,.5),(.34,.42,.3),16,.17)
    for s in(-1,1): leg(root,s*.23,-.02,.32,.12,False); leg(root,s*.25,.5,.32,.12,True)
    j,P=head((0,-.2,.86),.72,.42,2,brow=12,muzzle=.72)
    tube(root,DARK,[(0,.58,.6),(0,.8,.72),(0,.84,.92)],.07,.04); flame('flame_0',root,(0,.84,.9),.4)
    flame('flame_1',j,P(0,-.02,.46),.32)
elif name=='coalhowl':   # long legs, long jaw, fire along its back
    coal(root,(0,-.08,.98),(.42,.46,.42),20,.165,2); coal(root,(0,.62,.92),(.33,.42,.33),16,.15,3)
    for s in(-1,1): leg(root,s*.34,-.2,.72,.15,False); leg(root,s*.32,.82,.72,.15,True)
    j,P=head((0,-.52,1.34),.78,.62,4)
    for i,(y,z,h) in enumerate(((-.18,1.36,.5),(.14,1.32,.62),(.46,1.2,.52),(.76,1.16,.4))): flame('flame_%d'%i,root,(0,y,z),h)
    tube(root,DARK,[(0,.96,1.0),(0,1.3,1.1),(0,1.46,1.4)],.09,.05); flame('flame_4',root,(0,1.46,1.38),.55)
else:                    # a mane of fire, coal shoulders and two burning tails
    coal(root,(0,-.05,1.2),(.62,.62,.58),26,.205,4); coal(root,(0,.86,1.05),(.44,.52,.42),18,.185,5)
    for s in(-1,1):
        leg(root,s*.54,-.22,.86,.21,False); leg(root,s*.44,1.08,.8,.19,True)
        for y,z,L in((-.2,1.62,.5),(.16,1.58,.4)): spike(root,DARK,(s*.44,y,z),(s*(.6+L*.7),y+.14,z+L),.15,0,5); 
    j,P=head((0,-.72,1.72),.98,.6,5,brow=30)
    for i in range(9):     # the mane fans out behind the head
        a=math.radians(-28+236*i/8); c,d=math.cos(a),math.sin(a)
        flame('flame_%d'%i,root,(c*.6,-.36+.06*(i%2),1.62+d*.46),.62+.3*max(0,d))
    for i,(y,z,h) in enumerate(((.25,1.66,.62),(.62,1.42,.52),(1.0,1.34,.44))): flame('flame_%d'%(i+9),root,(0,y,z),h)
    for s in(-1,1):
        tube(root,DARK,[(s*.1,1.28,1.15),(s*.4,1.62,1.3),(s*.55,1.7,1.72)],.1,.05); flame('flame_%d'%(12+(s>0)),root,(s*.55,1.7,1.7),.62)
    ring(root,'8c8f97m',(0,-.52,1.42),.56,.075,(math.radians(58),0,0))
finish(sys.argv[-1],.84 if name=='pyremane' else 1.0)
