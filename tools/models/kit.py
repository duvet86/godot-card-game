# Building blocks for Kithwild creatures. Blender axes: front is -Y, up is Z.
import bpy, bmesh, math, random
from mathutils import Vector, Matrix
_parts={}   # (parent, colour) -> bmesh ; joined per colour, like the existing models
_nodes={}
def start(name):
    bpy.ops.wm.read_factory_settings(use_empty=True); _parts.clear(); _nodes.clear()
    return node(name,None,(0,0,0))
def node(name,parent,at):
    o=bpy.data.objects.new(name,None); bpy.context.scene.collection.objects.link(o)
    if parent: o.parent=parent; o.location=Vector(at)-world(parent)
    else: o.location=at
    _nodes[name]=o; return o
def world(o):
    v=Vector(o.location)
    while o.parent: o=o.parent; v+=o.location
    return v
def _bm(parent,colour): return _parts.setdefault((parent.name,colour),bmesh.new())
def _add(parent,colour,src,m,smooth):
    m=Matrix.Translation(-world(parent))@m
    dst=_bm(parent,colour); vs={v:dst.verts.new(m@v.co) for v in src.verts}
    for f in src.faces:
        n=dst.faces.new([vs[v] for v in f.verts]); n.smooth=smooth
    src.free()
def ball(parent,colour,at,r,rot=(0,0,0),seg=20,smooth=True):
    b=bmesh.new(); bmesh.ops.create_uvsphere(b,u_segments=seg,v_segments=max(4,seg*2//3),radius=1)
    _add(parent,colour,b,Matrix.Translation(at)@_rot(rot)@Matrix.Diagonal((*r,1)),smooth)
def rock(parent,colour,at,r,rot=(0,0,0),sub=2,jitter=0.0,seed=1):
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=sub,radius=1); rnd=random.Random(seed)
    for v in b.verts: v.co*=1+rnd.uniform(-jitter,jitter)
    _add(parent,colour,b,Matrix.Translation(at)@_rot(rot)@Matrix.Diagonal((*r,1)),False)
def box(parent,colour,at,size,rot=(0,0,0)):
    b=bmesh.new(); bmesh.ops.create_cube(b,size=1)
    _add(parent,colour,b,Matrix.Translation(at)@_rot(rot)@Matrix.Diagonal((*size,1)),False)
def spike(parent,colour,a,b_,r,r2=0.0,seg=6,smooth=False):
    a,b_=Vector(a),Vector(b_); d=b_-a; b=bmesh.new()
    bmesh.ops.create_cone(b,cap_ends=True,segments=seg,radius1=r,radius2=r2,depth=d.length)
    _add(parent,colour,b,Matrix.Translation((a+b_)/2)@d.to_track_quat('Z','Y').to_matrix().to_4x4(),smooth)
def tube(parent,colour,pts,r,r2=None,seg=8,steps=5):
    pts=[Vector(p) for p in pts]; P=[pts[0]*2-pts[1]]+pts+[pts[-1]*2-pts[-2]]; path=[]
    for i in range(1,len(P)-2):
        for s in range(steps):
            t=s/steps; p0,p1,p2,p3=P[i-1:i+3]
            path.append(.5*((2*p1)+(p2-p0)*t+(2*p0-5*p1+4*p2-p3)*t*t+(3*p1-p0-3*p2+p3)*t**3))
    path.append(pts[-1]); r2=r if r2 is None else r2; b=bmesh.new(); rings=[]; q=None
    for i,p in enumerate(path):
        d=(path[min(i+1,len(path)-1)]-path[max(i-1,0)]).normalized(); q=(q@Vector((0,0,1))).rotation_difference(d)@q if q else d.to_track_quat('Z','Y'); rr=r+(r2-r)*i/(len(path)-1)
        rings.append([b.verts.new(p+q@Vector((math.cos(k*math.tau/seg)*rr,math.sin(k*math.tau/seg)*rr,0))) for k in range(seg)])
    for x,y in zip(rings,rings[1:]):
        for k in range(seg): b.faces.new((x[k],x[(k+1)%seg],y[(k+1)%seg],y[k]))
    b.faces.new(rings[0][::-1]); b.faces.new(rings[-1]); _add(parent,colour,b,Matrix(),True)
def plate(parent,colour,outline,y,thick,origin,flip=1,bevel=0.0):
    """A flat shape in the XZ plane, given as (x,z) points from origin."""
    b=bmesh.new(); vs=[b.verts.new((flip*x,0,z)) for x,z in outline]
    f=b.faces.new(vs); ext=bmesh.ops.extrude_face_region(b,geom=[f])
    for v in ext['geom']:
        if isinstance(v,bmesh.types.BMVert): v.co.y+=thick
    bmesh.ops.triangulate(b,faces=[f for f in b.faces if len(f.verts)>4]); bmesh.ops.recalc_face_normals(b,faces=b.faces)
    _add(parent,colour,b,Matrix.Translation((origin[0],origin[1]+y,origin[2])),False)
def shrink(outline,k,to=None):
    c=to or (sum(p[0] for p in outline)/len(outline),sum(p[1] for p in outline)/len(outline))
    return [(c[0]+(x-c[0])*k,c[1]+(z-c[1])*k) for x,z in outline]
def ring(parent,colour,at,R,r,rot=(0,0,0),seg=28,seg2=8):
    b=bmesh.new(); g=[[b.verts.new(((R+r*math.cos(j*math.tau/seg2))*math.cos(i*math.tau/seg),(R+r*math.cos(j*math.tau/seg2))*math.sin(i*math.tau/seg),r*math.sin(j*math.tau/seg2))) for j in range(seg2)] for i in range(seg)]
    for i in range(seg):
        for j in range(seg2): b.faces.new((g[i][j],g[(i+1)%seg][j],g[(i+1)%seg][(j+1)%seg2],g[i][(j+1)%seg2]))
    _add(parent,colour,b,Matrix.Translation(at)@_rot(rot),True)
def flame(name,parent,at,h):
    n=node(name,parent,at); x,y,z=at; w=h*.27
    spike(n,'ff6a2b*1',(x,y,z+h*.28),(x,y,z+h),w,0,6); spike(n,'ff6a2b*1',(x,y,z+h*.28),(x,y,z),w,w*.45,6)
    ball(n,'ffe58a*1.2',(x,y-w*.62,z+h*.2),(w*.55,w*.5,w*.7),seg=6,smooth=False)
def eye(parent,at,r,turn,socket='15151b',iris='ffb52e*.85',pupil='1d1016',brow=None,side=1,angry=25):
    x,y,z=at; f=Matrix.Rotation(turn*side,4,'Z')@Vector((0,-1,0))
    a=Vector(at); ball(parent,socket,a,(r*1.3,r*.8,r*1.3),(0,0,turn*side)); ball(parent,iris,a+f*r*.42,(r,r*.6,r),(0,0,turn*side))
    ball(parent,pupil,a+f*r*.86,(r*.2,r*.22,r*.72),(0,0,turn*side),seg=10)
    if brow: box(parent,brow,a+f*r*.65+Vector((0,0,r*1.0)),(r*2.9,r*1.0,r*.62),(0,math.radians(-angry)*side,turn*side))
def _rot(r): return Matrix.Rotation(r[2],4,'Z')@Matrix.Rotation(r[1],4,'Y')@Matrix.Rotation(r[0],4,'X')
def _mat(c):
    hexa,_,glow=c.partition('*'); metal=hexa.endswith('m'); hexa=hexa[:6]
    lin=[(v/12.92 if v<=.04045 else ((v+.055)/1.055)**2.4) for v in (int(hexa[i:i+2],16)/255 for i in(0,2,4))]
    m=bpy.data.materials.new('m_'+hexa+('_glow' if glow else '')); m.use_nodes=True; b=m.node_tree.nodes['Principled BSDF']
    b.inputs['Base Color'].default_value=(*lin,1); b.inputs['Roughness'].default_value=.35 if metal else .8; b.inputs['Metallic'].default_value=.6 if metal else 0
    if glow: b.inputs['Emission Color'].default_value=(*lin,1); b.inputs['Emission Strength'].default_value=float(glow)
    return m
def finish(path,scale=1.0):
    at={n:world(o) for n,o in _nodes.items()}
    for b in _parts.values():
        for v in b.verts: v.co*=scale
    for o in _nodes.values(): o.location*=scale
    mats={}; tris=0; lo=Vector((9,9,9)); hi=-lo
    for i,((parent,c),b) in enumerate(_parts.items()):
        me=bpy.data.meshes.new('mesh_%d'%i); b.normal_update(); tris+=sum(len(f.verts)-2 for f in b.faces); b.to_mesh(me); b.free()
        o=bpy.data.objects.new('mesh_%d'%i,me); bpy.context.scene.collection.objects.link(o); o.parent=_nodes[parent]
        me.materials.append(mats.setdefault(c,None) or mats.__setitem__(c,_mat(c)) or mats[c])
        for v in me.vertices:
            p=v.co+world(_nodes[parent]); lo=Vector(map(min,lo,p)); hi=Vector(map(max,hi,p))
    bpy.ops.export_scene.gltf(filepath=path,export_format='GLB',export_yup=True,export_animations=False,export_cameras=False,export_lights=False)
    print('BUILT',path,'tris',tris,'low',[round(x,2) for x in lo],'high',[round(x,2) for x in hi])
def half(parent,colour,at,r,top=True,sub=2,jitter=0.06,seed=1,cap=None):
    """The upper or lower half of a rock, with a flat face where it was split."""
    b=bmesh.new(); bmesh.ops.create_icosphere(b,subdivisions=sub,radius=1); rnd=random.Random(seed)
    for v in b.verts: v.co*=1+rnd.uniform(-jitter,jitter)
    bmesh.ops.bisect_plane(b,geom=b.verts[:]+b.edges[:]+b.faces[:],plane_co=(0,0,0),plane_no=(0,0,1),clear_inner=top,clear_outer=not top)
    bmesh.ops.holes_fill(b,edges=[e for e in b.edges if e.is_boundary]); bmesh.ops.triangulate(b,faces=b.faces[:]); bmesh.ops.recalc_face_normals(b,faces=b.faces)
    _add(parent,colour,b,Matrix.Translation(at)@Matrix.Diagonal((*r,1)),False)
    if cap: ball(parent,cap,(at[0],at[1],at[2]+(-.01 if top else .01)),(r[0]*.93,r[1]*.93,.03),seg=16)
def on(c,r,x,z,out=1.0):
    """The front of an ellipsoid at this x and z."""
    t=max(0,1-((x-c[0])/r[0])**2-((z-c[2])/r[2])**2); return Vector((x,c[1]-r[1]*math.sqrt(t)*out,z))
def grin(parent,c,r,at,size,up,down,inside,tooth='fffaf0',length=.2,fat=.055):
    """A mouth on an ellipsoid (c, r): `at` is its (x, z), `up` and `down` the number of teeth."""
    m=on(c,r,*at); ball(parent,inside,m+Vector((0,r[1]*.16,0)),(size[0],r[1]*.24,size[1]))
    for n,s in((up,1),(down,-1)):
        for i in range(n):
            a=math.radians(24+132*(i/(n-1) if n>1 else .5)); L=length*(1 if i%2==0 else .72)
            p=on(c,r,at[0]+math.cos(a)*size[0],at[1]+s*math.sin(a)*size[1]*.95,1.0)+Vector((0,-r[1]*.07,0)); q=on(c,r,p.x*.97+at[0]*.03,p.z-s*L,1.0)+Vector((0,-r[1]*.16,0))
            spike(parent,tooth,p,q,fat)
def spines(parent,c,r,n,colours,length,fat,skip,seed=2):
    rnd=random.Random(seed)
    for i in range(n):
        z=1-2*(i+.5)/n; a=i*2.39996; q=math.sqrt(1-z*z); d=Vector((q*math.cos(a),q*math.sin(a),z))
        if skip(d): continue
        p=Vector(c)+Vector((d.x*r[0],d.y*r[1],d.z*r[2]))*.95; spike(parent,colours[i%len(colours)],p,p+d*length*rnd.uniform(.7,1.25),fat)
