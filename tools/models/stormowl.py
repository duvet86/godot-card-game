"""The storm owls. Pass which one after the file: ... -P stormowl.py -- thundrowl.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
NAVY,INK,PALE,FACE,BOLT,GOLD,CLOUD,GREY='3d4a86','262d5c','aab6ee','f1f3ff','ffe14a*1','ffc44a','dfe4f5','8d95b8'
WING=[(0,.12),(.4,.48),(.9,.74),(1.34,.78),(1.14,.5),(1.28,.32),(1.0,.18),(1.08,-.02),(.76,-.06),(.78,-.28),(.42,-.2),(0,-.16)]
def bolt(p,at,h,flip=1,up=1):
    x,y,z=at; plate(p,BOLT,[(a*h,b*h*up) for a,b in((-.1,0),(.0,.42),(-.12,.4),(.16,1.0),(.1,.58),(.24,.6),(.08,0))],-.03,.06,at,flip)
def wing(p,name,s,at,k,tips):
    w=node(name,p,at); pts=[(x*k,z*k) for x,z in WING]; plate(w,INK,pts,0,.07,at,s); plate(w,NAVY,shrink(pts,.84),-.025,.12,at,s); plate(w,PALE,shrink(pts,.5,(.35*k,.12*k)),-.045,.16,at,s)
    if tips:
        for x,z in((1.34,.78),(1.28,.32),(1.08,-.02)): spike(w,BOLT,(at[0]+s*(x-.12)*k,at[1]+.03,at[2]+(z-.05)*k),(at[0]+s*(x+.16)*k,at[1]+.03,at[2]+(z+.08)*k),.06*k,0,4)
def face(p,at,k,brow,ear):
    """Two pale discs, huge eyes, a hooked beak and ear tufts."""
    x,y,z=at
    for s in(-1,1):
        ball(p,FACE,(s*.23*k,y,z),(.29*k,.13*k,.31*k),(0,0,s*.3)); eye(p,(s*.22*k,y-.1*k,z+.02*k),.15*k,.22,iris='ffd23d*.9',brow=INK,side=s,angry=brow)
        spike(p,NAVY,(s*.28*k,y+.16*k,z+.3*k),(s*(.3+ear*.45)*k,y+.24*k,z+(.32+ear)*k),.16*k,0,5); spike(p,PALE,(s*.28*k,y+.08*k,z+.3*k),(s*(.3+ear*.38)*k,y+.17*k,z+(.3+ear*.72)*k),.09*k,0,4)
    spike(p,GOLD,(0,y-.08*k,z-.02*k),(0,y-.3*k,z-.16*k),.1*k,.05*k,6); spike(p,GOLD,(0,y-.29*k,z-.13*k),(0,y-.29*k,z-.32*k),.055*k,0,6)
def feathers(p,c,r,rows,k):
    for i in range(rows):
        z=c[2]+r[2]*(.34-.8*i/rows); n=5-i%2
        for q in range(n): x=(q-(n-1)/2)*r[0]*.34; a=on(c,r,x,z,1.0); spike(p,('56649f','7583bd')[i%2],a+Vector((0,.03,.08*k)),a+Vector((0,-.03*k,-.13*k)),.1*k,.02*k,5)
def talons(p,x,z,k):
    for s in(-1,1):
        tube(p,GOLD,[(s*x,0,z+.18*k),(s*x,-.03,z)],.06*k,.05*k)
        for q in(-1,0,1): tube(p,GOLD,[(s*x,-.03,z),(s*x+q*.1*k,-.17*k,z-.02*k),(s*x+q*.13*k,-.26*k,z-.12*k)],.045*k,.01,6,3)
def cloud(p,at,k,seed,colours=(CLOUD,GREY)):
    rnd=random.Random(seed)
    for i in range(11): a=i*2.4; q=.3+.06*i; r=k*rnd.uniform(.26,.4); ball(p,colours[i%3==0],(at[0]+math.cos(a)*q*k,at[1]+math.sin(a)*q*k*.7,at[2]+rnd.uniform(-.08,.08)*k),(r,r,r*.75),seg=12)
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name); h=node('hover_0',root,(0,0,.6))
if name=='hushlet':      # a ball of fluff with stubby wings
    c,r=(0,0,.72),(.5,.46,.52); ball(h,NAVY,c,r); spines(h,c,r,60,(NAVY,INK,PALE),.13,.09,lambda d:d.y<-.55 and d.z>-.3)
    feathers(h,c,r,3,.9); face(h,(0,-.36,.88),.9,10,.24); talons(h,.17,.16,.9)
    for s in(-1,1): wing(h,'wing_%d'%(s+1),s,(s*.42,.05,.75),.5,False)
    bolt(h,(-.03,-.1,1.2),.3)
elif name=='duskhoot':
    c,r=(0,.02,.98),(.56,.48,.68); ball(h,NAVY,c,r); feathers(h,c,r,6,1.1); ball(h,NAVY,(0,-.08,1.62),(.55,.44,.42)); face(h,(0,-.42,1.6),1.05,24,.42); talons(h,.24,.26,1.2)
    for i in range(13): a=i*math.tau/13; ball(h,(CLOUD,GREY)[i%3==0],(math.cos(a)*.5,.0+math.sin(a)*.42,1.28),(.17,.17,.13),seg=12)
    for s in(-1,1): wing(h,'wing_%d'%(s+1),s,(s*.48,.12,1.05),1.0,False); spike(h,INK,(s*.12,.3,.55),(s*.22,.62,.12),.15,.05,4)
    bolt(h,(-.04,-.3,1.92),.42)
else:                    # rides its own thundercloud
    c,r=(0,.02,1.42),(.68,.56,.74); ball(h,INK,c,r); feathers(h,c,r,6,1.3); ball(h,NAVY,(0,-.1,2.14),(.66,.52,.5)); face(h,(0,-.5,2.12),1.28,32,.55); talons(h,.3,.72,1.4)
    for i in range(16): a=i*math.tau/16; ball(h,(CLOUD,GREY)[i%3==0],(math.cos(a)*.66,.02+math.sin(a)*.54,1.72),(.22,.22,.17),seg=12)
    for s in(-1,1): wing(h,'wing_%d'%(s+1),s,(s*.58,.14,1.6),1.32,True); spike(h,INK,(s*.15,.35,1.0),(s*.32,.8,.62),.2,.07,4); bolt(h,(s*.3,-.2,2.5),.52,s)
    bolt(h,(-.05,-.36,2.54),.7); cloud(root,(0,0,.52),1.1,4,('6c749c','4c5380'))
    for i,x in enumerate((-.75,-.25,.3,.78)): b=node('swing_%d'%i,root,(x,-.25,.42)); bolt(b,(x,-.3,.42),.42,1 if i%2 else -1,-1)
finish(sys.argv[-1],{'hushlet':.95,'duskhoot':.84,'thundrowl':.78}[name])
