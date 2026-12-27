import bpy, bmesh, math, json, subprocess, struct, base64
from mathutils import Vector
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
ink='090E26'
steel=['94ADE9','F8FCFF','516AAE','253665']
gold=['FFBD19','FFF495','EA7A08','863A10']
blue=['172957','39569A','0D1743',ink]
def mat(c):
 m=bpy.data.materials.get(c)
 if not m:
  m=bpy.data.materials.new(c)
  m.diffuse_color=(*( (v/255)**2.2 for v in bytes.fromhex(c)),1)
  m.metallic=.23;m.roughness=.36
 return m
def obj(n,d):
 o=bpy.data.objects.new(n,d);scene.collection.objects.link(o);return o
def finish(o,pal,b=0):
 m=o.data
 bm=bmesh.new();bm.from_mesh(m)
 bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.0001)
 bmesh.ops.recalc_face_normals(bm,faces=bm.faces[:])
 if b:
  edges=[e for e in bm.edges if e.is_manifold and e.calc_face_angle()>.65]
  bmesh.ops.bevel(bm,geom=edges,offset=b,segments=1,affect='EDGES',clamp_overlap=True)
 bm.to_mesh(m);bm.free();m.update()
 if type(pal)==str:pal=[pal]*4
 for c in pal:m.materials.append(mat(c))
 for f in m.polygons:
  x,y,z=f.normal
  f.material_index=0 if y<-.96 else 3 if y>-.12 else 1 if z-.4*x>.07 else 2
 return o
def poly(n,P,d,t,c,b=0):
 m=bpy.data.meshes.new(n)
 N=len(P)
 m.from_pydata([(x,-a,z) for a in (d-t,d) for x,z in P],[],[list(range(N)),list(range(N,2*N))]+[(i,(i+1)%N,(i+1)%N+N,i+N) for i in range(N)])
 return finish(obj(n,m),c,b)
def sym(P):return P+[(-x,z) for x,z in P[::-1] if x]
def scale(P,f):return [(x*f,z*f) for x,z in P]
for s in (-1,1):
 def wing(P,d,c,b=.035):poly('Pinion',[(s*x,z) for x,z in P],d,.28,c,b)
 wing([(3.4,-2),(7.5,-.43),(6.23,-1.86),(3.6,-2.84)],-.43,ink)
 wing([(3.4,-2.1),(7.34,-.55),(6.17,-1.74),(3.6,-2.74)],-.34,gold,.08)
 wing([(4,-2.15),(7.32,-.56),(6.21,-1.28)],-.30,'FFF1A1',0)
 wing([(7.38,-.52),(6.18,-1.75),(5.92,-1.12)],-.25,steel,.045)
 wing([(3.45,-2.56),(5.98,-2.11),(5.29,-2.84),(3.3,-2.94)],-.36,gold,.075)
shape=sym([(0,4.18),(2.23,3.83),(4,3.36),(4,1.36),(5.15,.7),(6.1,.97),(5.51,-.37),(4.99,-.91),(4.47,-2.88),(2.41,-3.22),(0,-5)])
poly('Forged outline',shape,-.08,.65,ink,.085)
poly('Silver plate',scale(shape,.966),.13,.39,steel,.15)
face=sym([(0,3.56),(2.16,3.26),(3.5,2.94),(3.5,1.08),(4.8,.33),(4.28,-2.44),(2.15,-2.82),(0,-4.36)])
poly('Shadow',face,.18,.17,ink,.05)
poly('Enamel',scale(face,.957),.27,.15,blue,.072)
for s in (-1,1):
 wing([(5.94,.84),(5,.52),(4.51,-2.25),(5.01,-.51)],.215,steel,.064)
 wing([(5.94,.84),(5,.52),(5.11,.35)],.218,'FFFFFF',0)
crown=sym([(0,5),(.38,4.94),(.38,4.57),(.88,4.5),(.88,4.85),(1.53,4.69),(1.4,3.61),(1.11,3.39),(1.1,3.1),(0,3.29)])
poly('Castle shadow',crown,.32,.44,ink,.045)
poly('Castle',[(x*.92,4+(z-4)*.9) for x,z in crown],.5,.28,steel,.08)
poly('Battlement sill',sym([(0,3.9),(1.31,3.72),(1.18,3.48),(0,3.65)]),.55,.14,steel,.044)
poly('Arch',[(-.15,3.36),(0,3.59),(.15,3.36)],.51,.05,ink)
# Folded enamel ribbon
azure=['154EC1','559BFF','0F3186','081C54']
for s in (-1,1):
 def tail(n,P,d,c,b=.04):poly(n,[(x*s,z) for x,z in P],d,.135,c,b)
 tail('Tail outline',[(4.1,-.77),(5.16,-.74),(6.11,-1.4),(5.39,-1.68),(5.7,-2.64),(4,-2.18)],.28,ink)
 tail('Swallowtail',[(4.13,-.85),(5.1,-.84),(5.93,-1.37),(5.26,-1.63),(5.56,-2.5),(4.14,-2.09)],.33,steel)
 tail('Swallowtail silk',[(4.21,-.97),(5.1,-.93),(5.72,-1.34),(5.14,-1.57),(5.4,-2.36),(4.23,-2)],.35,azure)
 tail('Turnback',[(4.19,-.65),(5.14,-.97),(4.86,-2.66),(4.33,-2.12)],.38,blue)
def ribbon(w,top,bottom):
 P=[(w*i/10,top-.019*(w*i/10)**2) for i in range(-10,11)]
 return P+[(w-.17,-.93)]+[(w*i/10,bottom-.019*(w*i/10)**2) for i in range(10,-11,-1)]+[(-w+.17,-.93)]
poly('Ribbon shadow',ribbon(4.93,.65,-2.23),.405,.14,ink,.034)
poly('Silver piping',ribbon(4.81,.57,-2.14),.47,.14,steel,.052)
poly('Royal blue silk',ribbon(4.64,.445,-2.015),.52,.12,azure,.045)
def diamond(r):return [(0,-3.53+r),(r,-3.53),(0,-3.53-r),(-r,-3.53)]
poly('Socket',diamond(1.22),.36,.4,ink,.05)
poly('Setting',diamond(1.076),.47,.24,steel,.092)
poly('Inset',diamond(.87),.5,.11,'360867')
P=diamond(.77);Q=[(x-.1,z+.14) for x,z in diamond(.33)]
for i,c in enumerate(['EC83FF','930BFA','C72CFF','FFC8FF']):
 j=(i+1)%4
 m=bpy.data.meshes.new('Facet')
 m.from_pydata([(x,-d,z) for (x,z),d in zip([P[i],P[j],Q[j],Q[i]],[.51,.51,.81,.81])],[],[(3,2,1,0)])
 obj('Amethyst',m);m.materials.append(mat(c))
poly('Table',Q,.814,.05,'F05BFF')
font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf')
for word,w,h,mid,pal in [('HERO',6.22,1.76,1.66,['FFAD11','FFFF98','EC8205','9B4308']),('WARS',8.13,1.84,-.68,['C5D6F8','FFFFFF','90AFE8','41558C'])]:
 curve=bpy.data.curves.new(word,'FONT');curve.font=font;curve.body=word;curve.resolution_u=5;curve.extrude=.05;curve.bevel_depth=.021;curve.bevel_resolution=0
 o=obj(word,curve);bpy.context.view_layer.update()
 mesh=bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
 bpy.data.objects.remove(o,do_unlink=True)
 X,Y,Z=zip(*(v.co for v in mesh.vertices))
 for v in mesh.vertices:
  x,y,z=v.co
  x=w*((x-min(X))/(max(X)-min(X))-.5)
  v.co=(x,-.51-z*3.4-(.245 if word=="WARS" else 0),mid+h*((y-min(Y))/(max(Y)-min(Y))-.5))
 for shadow in (True,False):
  m=mesh.copy()
  if shadow:
   bm=bmesh.new();bm.from_mesh(m);bmesh.ops.remove_doubles(bm,verts=bm.verts[:],dist=.0001);bm.normal_update()
   for v in bm.verts:
    normal=Vector((v.normal.x,0,v.normal.z)).normalized()
    v.co+=normal*.11+Vector((0,.23,-.075))
   bm.to_mesh(m);bm.free()
  finish(obj(word+(' Shadow' if shadow else ''),m),ink if shadow else pal,0)
  for v in m.vertices:v.co.z-=.019*v.co.x**2
  m.update()
chunks=[];verts=[];faces=[];colors=[]
def flush():
 if not faces:return
 raw=struct.pack('<HHH',len(verts),len(faces),len(colors))+b''.join(bytes.fromhex(c) for c in colors)+b''.join(struct.pack('<hhh',*p) for p in verts)+b''.join(struct.pack('<HHHB',*f) for f in faces)
 chunks.append(base64.b64encode(subprocess.check_output(['zstd','-q','-c','--no-check','--stream-size='+str(len(raw))],input=raw)).decode())
 print('Chunk',len(faces),len(verts),len(colors),len(chunks[-1]),flush=True)
 verts.clear();faces.clear();colors.clear()
for o in scene.objects:
 m=o.data;m.calc_loop_triangles()
 if len(faces)+len(m.loop_triangles)>=12500:flush()
 start=len(verts)
 for v in m.vertices:
  x,y,z=v.co;verts.append(tuple(round(a*1000) for a in (x,z,-y)))
 for tri in m.loop_triangles:
  c=m.materials[tri.material_index].name
  if c not in colors:colors.append(c)
  if tri.area>1e-7:faces.append((*[start+i for i in tri.vertices],colors.index(c)))
flush()
Path('shield.json').write_text(json.dumps(chunks))
for p,power,size in [((-5,-9,10),1850,7),((7,-8,3),800,5),((0,-4,-7),280,4)]:
 l=obj('Softbox',bpy.data.lights.new('Studio','AREA'));l.location=p;l.data.energy=power;l.data.size=size;l.rotation_euler=(-Vector(p)).to_track_quat('-Z','Y').to_euler()
cam=obj('Front',bpy.data.cameras.new('Lens'));scene.camera=cam;cam.location=(0,-30,0);cam.rotation_euler=(math.pi/2,0,0);cam.data.type='ORTHO';cam.data.ortho_scale=16.3
scene.world=bpy.data.worlds.new('Sky');scene.world.color=(.065,.09,.19)
scene.render.engine='CYCLES';scene.cycles.samples=24;scene.cycles.use_denoising=False;scene.cycles.max_bounces=2
scene.render.resolution_x=1170;scene.render.resolution_y=810;scene.render.resolution_percentage=100
scene.view_settings.view_transform='Standard'
scene.render.filepath='/workspace/duel/HeroWars.png'
bpy.ops.wm.save_as_mainfile(filepath='/workspace/duel/HeroWars.blend',compress=True)
bpy.ops.render.render(write_still=True)
