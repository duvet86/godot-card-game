import sys,os; sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from kit import *
CORAL,PALE,PURPLE,DEEP,GOLD,OCHRE='ff8a68','efeaff','6b5bb0','4a3a96','ffd257','d9822b'
root=start('galehook'); h=node('hover_0',root,(0,0,1.85))
def kite(p,cs,c,w,up,dn,y,t):
    a,b,d,e=(0,up),(w,0),(0,-dn),(-w,0); o=(c[0],c[1],c[2])
    for tri,col in zip((((0,0),a,b),((0,0),b,d),((0,0),d,e),((0,0),e,a)),cs): plate(p,col,list(tri),y,t,o)
kite(h,(DEEP,)*4,(0,0,1.85),1.0,1.05,1.25,.1,.07)            # rim
kite(h,(CORAL,PALE,CORAL,PALE),(0,0,1.85),.86,.9,1.08,0,.1)   # sail
kite(h,(PURPLE,GOLD,PURPLE,GOLD),(0,0,2.28),.3,.42,.24,-.05,.06)
for a,b in(((0,.21,.62),(0,.21,2.88)),((-.98,.21,1.85),(.98,.21,1.85))): tube(h,PURPLE,[a,b],.045)
# crest
for x,L in((-.3,.36),(-.14,.5),(0,.62),(.14,.5),(.3,.36)): spike(h,CORAL if abs(x)==.14 else GOLD,(x*.6,.08,2.72-abs(x)*.6),(x*1.7,.2,2.72+L),.075,0,4)
# face
for s in(-1,1): eye(h,(s*.27,-.06,2.0),.135,.1,iris='ffd23d*.85',brow=DEEP,side=s,angry=30)
tube(h,GOLD,[(0,-.02,1.88),(0,-.36,1.86),(0,-.6,1.7),(0,-.68,1.44)],.17,.02,6); spike(h,OCHRE,(0,-.08,1.68),(0,-.34,1.46),.1,0,5)
# wings: three long pennants each side, joined at a gold knuckle
F=(([(0,.12),(.5,.62),(1.42,1.12),(1.0,.5),(.62,.2),(0,-.06)],CORAL,0),([(0,.06),(.7,.3),(1.6,.42),(1.05,.04),(.5,-.06),(0,-.1)],PALE,.05),([(0,.02),(.6,0),(1.32,-.3),(.8,-.3),(.36,-.24),(0,-.14)],CORAL,.1))
for s,n in((-1,'wing_1'),(1,'wing_2')):
    o=(s*.9,.05,1.85); w=node(n,h,o)
    for pts,c,y in F:
        plate(w,DEEP,pts,y+.012,.045,o,s); plate(w,c,shrink(pts,.84),y-.012,.085,o,s)
    ball(w,GOLD,(s*.92,.06,1.85),(.13,.13,.13),seg=10)
# hooked claws hanging below
for s in(-1,1):
    k=node('swing_%d'%(s+2),h,(s*.42,.05,1.35))
    tube(k,OCHRE,[(s*.42,.08,1.4),(s*.52,-.02,1.1),(s*.5,-.16,.92)],.065,.055)
    ball(k,GOLD,(s*.5,-.16,.9),(.1,.1,.09),seg=10)
    for q in(-1,0,1): tube(k,GOLD,[(s*.5+q*.05,-.18,.9),(s*.5+q*.16,-.42,.86),(s*.5+q*.18,-.52,.66),(s*.5+q*.17,-.46,.46)],.05,.01,6)
# ribbon tail
p=h; at=Vector((0,.12,.62)); step=[(.1,.06,-.13),(.14,.08,-.1),(.15,.05,-.09),(.12,-.02,-.07),(.1,-.06,-.04),(.08,-.08,-.02)]
for i,d in enumerate(step):
    p=node('sock_%d'%(i+3),p,at); nx=at+Vector(d); tube(p,PALE,[at,nx],.03,.03,6,2); c=(GOLD,CORAL)[i%2]; k=.19-.015*i
    for s in(-1,1): spike(p,c,nx,nx+Vector((s*k*.8,0,s*k*.55+.02)),.0+.02,k*.5,4)
    at=nx
finish(sys.argv[sys.argv.index('--')+1],.79)
