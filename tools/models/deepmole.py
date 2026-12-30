"""The burrowing moles. Pass which one after the file: ... -P deepmole.py -- quakemaw.glb"""
import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
FUR,DEEP,BELLY,STONE,SLATE,PINK,BONE,MOUTH,DIRT='6e4a3c','4e332b','b98f72','b3aa9c','827a70','f08a86','ffe9c4','3a1620','4a3628'
def hand(p,s,a,b,c,r,claw,n=4):
    """An arm ending in a digging paw with long claws pointing down and forward."""
    tube(p,FUR,[a,b,c],r,r*1.1); rock(p,PINK,c,(r*1.7,r*1.3,r*1.5),sub=1,jitter=.05)
    for i in range(n):
        k=(i-(n-1)/2)/(n-1)*2; m=(c[0]+k*r*1.7,c[1]-r*1.1-claw*.45,c[2]+r*.35)
        spike(p,BONE,(c[0]+k*r*1.15,c[1]-r*.7,c[2]),m,r*.42,r*.36,5); spike(p,BONE,m,(c[0]+k*r*2.0,m[1]-claw*.4,c[2]-claw*.5),r*.36,0,5)
def plates(p,spots,seed=3):
    for i,(x,y,z,r) in enumerate(spots): rock(p,(STONE,SLATE)[i%2],(x,y,z),(r,r,r*.75),(0,.3*x,0),1,.12,seed+i)
def rubble(n,R,k,seed):
    rnd=random.Random(seed)
    for i in range(n): a=i*math.tau/n; q=k*rnd.uniform(.6,1.2); rock(root,(DIRT,SLATE,DIRT)[i%3],(math.cos(a)*R,.1+math.sin(a)*R,q*.45),(q,q,q*.8),(0,0,a),1,.15,i)
def drill(p,at,L,r):
    x,y,z=at; spike(p,STONE,at,(x,y-L,z),r,0,12); ring(p,SLATE,(x,y,z),r*.98,r*.16,(math.radians(90),0,0))
    tube(p,SLATE,[(x+math.cos(t*19)*(r*(1-t)+.01),y-L*t*.97,z+math.sin(t*19)*(r*(1-t)+.01)) for t in[i/30 for i in range(31)]],r*.13,.012,6,2)
name=os.path.splitext(os.path.basename(sys.argv[-1]))[0]; root=start(name)
if name=='delvit':
    ball(root,FUR,(0,.08,.56),(.48,.45,.54)); ball(root,BELLY,(0,-.1,.44),(.34,.33,.38)); rubble(9,.62,.17,1)
    ball(root,FUR,(0,-.16,.92),(.38,.36,.32)); spike(root,FUR,(0,-.36,.86),(0,-.72,.8),.24,.1,10,True)
    ball(root,PINK,(0,-.74,.8),(.12,.09,.11))
    for i in range(8): a=i*math.tau/8; spike(root,PINK,(math.cos(a)*.07,-.78,.8+math.sin(a)*.07),(math.cos(a)*.2,-.84,.8+math.sin(a)*.2),.035,0,5)
    for s in(-1,1):
        eye(root,(s*.2,-.42,1.02),.075,.42,iris='ffc53d*.85',brow=DEEP,side=s,angry=16); spike(root,BONE,(s*.06,-.58,.7),(s*.06,-.62,.54),.045,0,5)
        hand(root,s,(s*.4,-.02,.66),(s*.62,-.2,.56),(s*.52,-.44,.42),.1,.26); ball(root,PINK,(s*.24,-.26,.08),(.14,.24,.08))
    plates(root,((0,-.02,1.22,.22),(-.2,.14,1.12,.17),(.22,.14,1.12,.17),(0,.34,1.02,.24),(0,.5,.72,.22)))
elif name=='tunnelgar':
    ball(root,FUR,(0,.22,.86),(.66,.64,.74)); ball(root,BELLY,(0,-.12,.66),(.46,.42,.5)); rubble(10,.86,.2,2)
    c,r=(0,-.36,1.3),(.46,.46,.38); ball(root,FUR,c,r); ball(root,DEEP,(0,-.6,1.06),(.27,.34,.13)); ball(root,MOUTH,(0,-.62,1.15),(.23,.32,.07))
    j=node('jaw_0',root,(0,-.25,1.24)); spike(j,FUR,(0,-.55,1.36),(0,-1.08,1.32),.32,.17,10,True); ball(j,FUR,(0,-.5,1.38),(.4,.36,.28))
    ball(j,PINK,(0,-1.1,1.34),(.16,.11,.14))
    for i in range(10): a=i*math.tau/10; spike(j,PINK,(math.cos(a)*.1,-1.14,1.34+math.sin(a)*.09),(math.cos(a)*.28,-1.22,1.34+math.sin(a)*.27),.045,0,5)
    for s in(-1,1):
        eye(j,(s*.26,-.72,1.52),.095,.45,iris='ffc53d*.85',brow=DEEP,side=s,angry=26)
        for t in range(3): spike(j,BONE,(s*(.2-.03*t),-.68-t*.14,1.16),(s*(.2-.03*t),-.7-t*.14,1.0),.045,0,5)
        spike(root,BONE,(s*.12,-.86,1.1),(s*.12,-.92,1.3),.05,0,5)
        hand(root,s,(s*.56,.0,1.08),(s*.98,-.22,.98),(s*.86,-.62,.66),.16,.46); ball(root,PINK,(s*.36,-.3,.1),(.2,.34,.1))
        spike(root,STONE,(s*.6,.1,1.24),(s*.95,.14,1.6),.17,0,5)
    plates(root,((0,-.05,1.62,.27),(-.3,.2,1.52,.25),(.3,.2,1.52,.25),(0,.42,1.6,.32),(-.32,.66,1.2,.28),(.32,.66,1.2,.28),(0,.8,1.0,.3)))
    for y,z,L in((.05,1.72,.38),(.45,1.78,.46),(.78,1.3,.36)): spike(root,SLATE,(0,y,z),(0,y+.12,z+L),.14,0,5)
else:
    ball(root,FUR,(0,.35,1.12),(.92,.86,.98)); ball(root,BELLY,(0,-.12,.82),(.62,.52,.62)); rubble(13,1.15,.27,3)
    ball(root,FUR,(0,-.38,1.72),(.6,.56,.48)); rock(root,DEEP,(0,-.78,1.36),(.42,.5,.18),jitter=.04); ball(root,MOUTH,(0,-.8,1.5),(.35,.45,.1))
    j=node('jaw_0',root,(0,-.25,1.62)); ball(j,FUR,(0,-.62,1.84),(.52,.55,.36)); d=node('spin_0',j,(0,-1.1,1.86)); drill(d,(0,-1.1,1.86),.95,.33)
    for s in(-1,1):
        eye(j,(s*.36,-.98,2.08),.12,.5,iris='ffc53d*.9',brow=SLATE,side=s,angry=30)
        for t in range(4): spike(j,BONE,(s*(.36-.05*t),-.68-t*.14,1.6),(s*(.37-.05*t),-.7-t*.14,1.33),.06,0,5)
        for t in range(3): spike(root,BONE,(s*(.33-.07*t),-.84-t*.16,1.44),(s*(.33-.07*t),-.88-t*.16,1.68),.055,0,5)
        hand(root,s,(s*.8,.05,1.42),(s*1.4,-.2,1.32),(s*1.22,-.82,.86),.24,.7); ball(root,PINK,(s*.5,-.38,.13),(.28,.46,.13))
        for y,z,L in((-.02,1.72,.62),(.42,1.72,.56)): spike(root,STONE,(s*.72,y,z-.05),(s*(.8+L*.6),y+.1,z+L),.22,0,5)
        plates(root,((s*.78,.1,1.66,.33),(s*.42,.55,1.95,.36),(s*.55,1.0,1.5,.36)),20+s)
    plates(root,((0,-.32,2.2,.33),(0,.2,2.16,.4),(0,.72,2.0,.42),(0,1.14,1.4,.4)),30)
    for y,z,L in((-.2,2.32,.4),(.28,2.4,.52),(.78,2.24,.5)): spike(root,SLATE,(0,y,z),(0,y+.18,z+L),.2,0,5)
finish(sys.argv[-1],{'delvit':1.0,'tunnelgar':.86,'quakemaw':.8}[name])
