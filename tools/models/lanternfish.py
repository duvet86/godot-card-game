"""The anglerfish. Pass which one after the file: ... -P lanternfish.py -- dreadlure.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
SKIN,DARK,FIN,INSIDE,GLOW,LAMP,TOOTH='8a4a66','5a2d48','d9788a','2a0f22','5ff0dc*1','fff0a0*1.3','fffaf0'
def lure(p,n,pts,r,lamp):
    tube(p,DARK,pts,r,r*.55); e=Vector(pts[-1]); w=node('swing_%d'%n,p,e); b=e+Vector((0,0,-lamp*1.3))
    tube(w,DARK,[e,b],r*.5,r*.5,6,2); ball(w,LAMP,b+Vector((0,0,-lamp*.5)),(lamp,lamp,lamp*1.15),seg=14)
    for i in range(5): a=i*math.tau/5; spike(w,GLOW,b+Vector((math.cos(a)*lamp*.6,math.sin(a)*lamp*.6,-lamp*1.2)),b+Vector((math.cos(a)*lamp*1.1,math.sin(a)*lamp*1.1,-lamp*2.5)),lamp*.2,0,4)
def fin(p,name,s,at,k):
    w=node(name,p,at); pts=[(0,.16*k),(.45*k,.42*k),(.8*k,.4*k),(.68*k,.16*k),(.8*k,-.04*k),(.56*k,-.1*k),(.52*k,-.32*k),(0,-.16*k)]
    plate(w,DARK,pts,0,.06,at,s); plate(w,FIN,shrink(pts,.8),-.02,.1,at,s)
def tail(p,y,z,k):
    tube(p,SKIN,[(0,y,z),(0,y+.35*k,z+.05*k),(0,y+.6*k,z+.2*k)],.24*k,.1*k)
    for a in(-.5,-.1,.35,.8,1.2): spike(p,FIN,(0,y+.55*k,z+.2*k),(0,y+(.6+.5*math.cos(a))*k,z+(.2+.75*math.sin(a))*k),.09*k,.02,5)
def dorsal(p,rows,r):
    for y,z,L in rows: spike(p,FIN,(0,y,z),(0,y+.16,z+L),r,0,5)
def spots(p,c,r,n,k):
    for s in(-1,1):
        for i in range(n):
            a=-.35+1.5*i/max(1,n-1); q=.92; ball(p,GLOW,(c[0]+s*r[0]*math.cos(.25*(i%2))*q,c[1]+math.sin(a)*r[1]*.75,c[2]+r[2]*(.22 if i%2 else -.12)),(k,)*3,seg=8)
def jaws(c,r,low,n,L,fat):
    """A huge split head: the lower half is fixed, the upper half opens."""
    x,y,z=c; half(root,SKIN,c,(r[0],r[1],low),False,3,.03,4,INSIDE); j=node('jaw_0',root,(x,y+r[1]*.6,z)); half(j,SKIN,(x,y,z+.08),r,True,3,.03,6,INSIDE)
    ball(root,'1c8f8a*.7',(x,y-.1,z+.03),(r[0]*.5,r[1]*.5,.05),seg=14)
    for i in range(n):
        t=i/(n-1); a=math.radians(192+156*t); X,Y=math.cos(a),math.sin(a); q=L*(1 if i%2 else .62)
        spike(root,TOOTH,(x+X*r[0]*.94,y+Y*r[1]*.94,z-.03),(x+X*r[0]*1.0,y+Y*r[1]*1.05,z+q),fat,0,5)
        if i<n-1:
            a+=math.radians(78/(n-1)); X,Y=math.cos(a),math.sin(a); q=L*(.55 if i%2 else .85)
            spike(j,TOOTH,(x+X*r[0]*.9,y+Y*r[1]*.9,z+.12),(x+X*r[0]*.93,y+Y*r[1]*.95,z+.08-q),fat*.9,0,5)
    return j
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name)
if name=='glimble':
    h=node('hover_0',root,(0,0,.6)); c,r=(0,.08,.66),(.54,.56,.5); ball(h,SKIN,c,r); ball(h,FIN,(0,-.02,.42),(.42,.42,.3))
    grin(h,c,r,(0,.52),(.36,.17),6,7,INSIDE,TOOTH,.2,.045); spots(h,c,r,4,.05); tail(h,.55,.66,.7); dorsal(h,((.0,1.1,.2),(.22,1.08,.24),(.42,.98,.18)),.08)
    for s in(-1,1): eye(h,(s*.25,-.36,.9),.115,.38,iris='7dffe8*.8',brow=DARK,side=s,angry=10); fin(h,'swing_%d'%(s+5),s,(s*.48,.12,.62),.55)
    lure(h,0,[(0,-.12,1.1),(0,-.2,1.44),(0,-.5,1.56),(0,-.72,1.42)],.05,.11)
elif name=='lurefang':
    c,r=(0,-.05,.86),(.72,.74,.6); ball(root,SKIN,(0,.45,.86),(.58,.72,.6)); j=jaws(c,r,.5,11,.42,.06); spots(root,(0,.42,.86),(.6,.7,.55),5,.06); tail(root,1.05,.9,.95)
    dorsal(root,((.45,1.4,.4),(.75,1.32,.36),(1.0,1.15,.28)),.12)
    for s in(-1,1):
        eye(j,(s*.36,-.52,1.32),.13,.45,iris='7dffe8*.85',brow=DARK,side=s,angry=26); fin(root,'swing_%d'%(s+5),s,(s*.62,.45,.8),.95)
        tube(root,DARK,[(s*.35,.15,.5),(s*.62,-.05,.28),(s*.62,-.3,.06)],.13,.09)
        for k in(-1,0,1): spike(root,FIN,(s*.62,-.28,.07),(s*.62+k*.17,-.56,.03),.07,.02,5)
        spike(j,FIN,(s*.5,.1,1.38),(s*.82,.2,1.72),.1,0,5)
    lure(j,0,[(0,-.2,1.5),(0,-.2,1.92),(0,-.62,2.1),(0,-.98,1.9)],.07,.16)
else:
    c,r=(0,-.1,1.12),(1.02,.98,.8); ball(root,SKIN,(0,.6,1.12),(.86,.95,.85)); j=jaws(c,r,.72,13,.62,.08); spots(root,(0,.55,1.12),(.88,.95,.8),7,.08); tail(root,1.4,1.2,1.2)
    dorsal(root,((.55,1.9,.6),(.9,1.82,.55),(1.25,1.6,.42)),.17)
    for s in(-1,1):
        eye(j,(s*.52,-.7,1.74),.165,.48,iris='7dffe8*1',brow=DARK,side=s,angry=30); eye(j,(s*.8,-.4,1.6),.085,.85,iris='7dffe8*1',side=s); fin(root,'swing_%d'%(s+5),s,(s*.88,.55,1.1),1.3)
        for y in(-.15,.85):
            tube(root,DARK,[(s*.55,y+.2,.6),(s*.98,y,.42),(s*1.0,y-.25,.09)],.2,.13)
            for k in(-1,0,1): spike(root,FIN,(s*1.0,y-.22,.1),(s*1.0+k*.24,y-.62,.04),.1,.03,5)
        for x,y,z,L in((.62,-.05,1.78,.55),(.8,.25,1.6,.5)): tube(j,FIN,[(s*x,y,z),(s*(x+.16),y+.05,z+L*.5),(s*(x+.12),y+.1,z+L)],.1,.05); spike(j,FIN,(s*(x+.15),y+.05,z+L*.45),(s*(x+.42),y,z+L*.85),.07,.02,5)
        lure(j,1+(s>0),[(s*.3,-.2,1.95),(s*.5,-.3,2.35),(s*.95,-.7,2.45),(s*1.15,-1.0,2.2)],.06,.13)
    lure(j,0,[(0,-.2,1.95),(0,-.2,2.55),(0,-.75,2.85),(0,-1.25,2.55)],.1,.23)
finish(sys.argv[-1],{'glimble':1.0,'lurefang':.86,'dreadlure':.78}[name])
