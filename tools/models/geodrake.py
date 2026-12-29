import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
ROCK,DARK,TEAL,ICE,CUT,BROW='b9a68c','8d7a64','4fd8b8*.7','d9fff2*.5','3a2430','6f5d4c'
root=start('geodrake')
def crystal(p,a,b,r,c=TEAL):
    a,b=Vector(a),Vector(b); m=a.lerp(b,.62); spike(p,c,a,m,r*.8,r,6); spike(p,c,m,b,r,0,6)
# body: a geode split down the chest
rock(root,ROCK,(0,.35,1.0),(.92,.95,.78),jitter=.07,seed=3)
ball(root,CUT,(0,-.42,.88),(.54,.3,.48),seg=14,smooth=False); ball(root,'1f8f80*.5',(0,-.5,.86),(.42,.26,.37),seg=12,smooth=False)
for i in range(11):
    a=i*2.4; q=.09+.029*i; x,z=math.cos(a)*q*1.1,math.sin(a)*q; crystal(root,(x,-.6,.86+z),(x*1.35,-.92+q*.35,.86+z*1.35),.065,TEAL if i%3 else ICE)
# legs and claws
for s in(-1,1):
    for y,f in((-.38,1.0),(.95,1.1)):
        rock(root,ROCK,(s*.78,y,.48),(.3*f,.33*f,.42),jitter=.08,seed=int(9+y*3+s)); rock(root,DARK,(s*.84,y-.1,.16),(.33,.36,.17),jitter=.06,seed=4)
        for k in(-1,0,1): spike(root,'4fd8b8*.7',(s*.84+k*.17,y-.36,.13),(s*.84+k*.2,y-.6,.04),.06,0,5)
# crystals along the back, then a tail curling round to the side
for y,z,L,r in((-.05,1.66,.6,.13),(.4,1.72,.85,.17),(.85,1.58,.62,.14)):
    crystal(root,(0,y,z-.12),(0,y+.22,z+L),r)
    for s in(-1,1): crystal(root,(s*.36,y+.05,z-.2),(s*.68,y+.2,z+L*.5),r*.72,ICE if y==.4 else TEAL)
for (x,y,z),r in(((.35,1.3,.72),.4),((.85,1.45,.5),.31),((1.25,1.25,.36),.23),((1.45,.92,.28),.16)): rock(root,ROCK,(x,y,z),(r,r,r*.9),jitter=.08,seed=int(r*50))
for k in(-1,0,1): crystal(root,(1.48,.82,.3),(1.6+k*.13,.42,.5+(1-abs(k))*.22),.08)
# head: the split jaw, now with horns
rock(root,DARK,(0,-.3,1.5),(.4,.45,.4),jitter=.05,seed=6)
H_=(0,-.72,1.72); half(root,ROCK,(0,-.74,1.62),(.62,.62,.38),False,seed=5,cap=CUT)
j=node('jaw_0',root,(0,-.2,1.72)); half(j,ROCK,(0,-.72,1.84),(.68,.66,.6),True,seed=7,cap=CUT)
n=9
for i in range(n):
    a=math.radians(200+140*i/(n-1)); x,y=math.cos(a),math.sin(a)
    spike(j,ICE if i%2 else TEAL,(x*.6,-.72+y*.58,1.86),(x*.6,-.72+y*.6,1.58),.07,0,5)
    if i<n-1:
        a+=math.radians(8.7); x,y=math.cos(a),math.sin(a); spike(root,TEAL if i%2 else ICE,(x*.55,-.74+y*.55,1.6),(x*.57,-.74+y*.58,1.83),.06,0,5)
for s in(-1,1):
    eye(j,(s*.3,-1.22,2.1),.115,.42,iris='ffb03a*.85',brow=BROW,side=s,angry=26)
    crystal(j,(s*.36,-.6,2.22),(s*.74,-.2,2.86),.13); crystal(j,(s*.54,-.62,2.05),(s*.98,-.36,2.32),.09,ICE)
crystal(j,(0,-.95,2.3),(0,-1.02,2.72),.09)
finish(sys.argv[sys.argv.index('--')+1],.88)
