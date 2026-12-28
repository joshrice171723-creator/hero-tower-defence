import bpy as b,sys,numpy as np,io,json,zlib,base64
from mathutils import Vector
from math import pi,cos,sin
armor,images=json.loads(sys.stdin.buffer.read())
def emit(k,v):print(k+':'+base64.b64encode(v).decode(),flush=True)
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.use_denoising=False
s.cycles.samples=24
s.cycles.sample_clamp_indirect=4
P,F,U=[],[],[]
def slab(fn,depth,tile,n=4,bevel=.058,chip=0):
    # CCW front in x,z, then perimeter bands and a closed back.
    def pos(u,v,z):
        cut=max(0,1-(u+1-v)*6)*chip
        x,y,h=fn(u+cut,v-cut)
        P.append((x,y+z,h))
        return len(P)-1
    def quad(ids,coords):
        F.append(ids)
        U.extend([((tile%2*256+9+237*u)/512,1-(tile//2*256+246-237*v)/512) for u,v in coords])
    seq=[(i/n,0) for i in range(n)]+[(1,i/n) for i in range(n)]+[(1-i/n,1) for i in range(n)]+[(0,1-i/n) for i in range(n)]
    rings=[]
    for inset,z in [(bevel,0),(0,bevel*.74),(0,depth)]:
        rings.append([pos(inset+(1-2*inset)*u,inset+(1-2*inset)*v,z) for u,v in seq])
    for k in range(2):
        for i in range(len(seq)):
            j=(i+1)%len(seq)
            u=i%n/n
            quad([rings[k+1][i],rings[k+1][j],rings[k][j],rings[k][i]],[(u,.005),(u+1/n,.005),(u+1/n,.031 if k==0 else .135),(u,.031 if k==0 else .135)])
    for side in [0,2]:
        grid={(round(u*n),round(v*n)):idx for (u,v),idx in zip(seq,rings[side])}
        for i in range(1,n):
            for j in range(1,n):
                t=0 if side else bevel
                grid[i,j]=pos(t+(1-2*t)*i/n,t+(1-2*t)*j/n,depth if side else 0)
        for i in range(n):
            for j in range(n):
                cells=[(i,j),(i+1,j),(i+1,j+1),(i,j+1)][::(-1 if side else 1)]
                quad([grid[c] for c in cells],[(a/n,b/n) for a,b in cells])
def block(x,z,w,h,y,t,chip=0):
    slab(lambda u,v:(x+(u-.5)*w,y,z+(v-.5)*h),.76,t,3,.057,chip)
if armor:
    slab(lambda u,v:((u-.5)*(1.93+.79*v),-.4+.39*(2*u-1)**2-.17*sin(v*pi),.02+1.88*v+.48*abs(2*u-1)**1.6),.42,0,14,.043)
    for i in range(3):
        slab(lambda u,v:((u-.5)*(1.94-.06*i),-.29+.33*(2*u-1)**2+.046*i,-.32-.285*i+.39*v+.38*abs(2*u-1)),.44,2,6,.08)
    for sign in [-1,1]:
        for i in [2,1,0]:
            slab(lambda u,v:(sign*(1.55+.074*i)+(u-.5)*(1.28-.07*i)*(1-.29*v),-.32+.36*(2*u-1)**2+.18*v+.04*i,1.35+.79*v-.38*i-.19*(2*u-1)**2-sign*(u-.5)*.45),.7,1 if i==0 else 2,8,.065)
    slab(lambda u,v:((u-.5)*1.65,-.29+.34*(2*u-1)**2,1.76+.31*v+.39*(2*u-1)**2),.35,3,8,.08)
else:
    for side in [-1,1]:
        X=side*1.44
        block(X,-1.98,1.32,.32,-.17,2)
        block(X,-1.71,1.15,.24,-.098,3)
        for i in range(3):
            block(X,-1.34+i*.595,.9,.602,-.03*(i%2),1 if i==1 else 3,.096*((i+int(side)+1)%3))
        block(X,.205,1.22,.303,-.17,2)
    for i in range(11):
        def wedge(u,v):
            angle=(i+1.002-u*1.004)*pi/11
            r=.99+v*(1.22 if i==5 else .94)-(.16 if i==5 else 0)
            return (cos(angle)*r,-.19 if i==5 else -.017*(i%3),.35+sin(angle)*r)
        slab(wedge,.83,0 if i==5 else (1 if i%2 else 3),4,.07,.122*(i%2))
mesh=b.data.meshes.new("Aegis" if armor else "Lintel")
mesh.from_pydata(P,[],F)
uv=mesh.uv_layers.new(name='UVMap')
uv.data.foreach_set('uv',np.array(U,dtype=np.float32).ravel())
assert not mesh.validate() and min(map(min,U))>0 and max(map(max,U))<1
mesh.calc_loop_triangles()
areas=[]
for tri in mesh.loop_triangles:
    a,d,e=[uv.data[i].uv for i in tri.loops]
    areas.append(abs((d-a).cross(e-a)))
assert min(areas)>1e-8 and min(t.area for t in mesh.loop_triangles)>0
obj=b.data.objects.new(mesh.name,mesh)
s.collection.objects.link(obj)
mat=b.data.materials.new('Finish')
mat.use_nodes=True
mesh.materials.append(mat)
emit('DATA',json.dumps([len(P),len(mesh.loop_triangles),min(areas)]).encode())
import io_scene_fbx.encode_bin as enc
class Buffer(io.BytesIO):
    def __exit__(self,*args):pass
out=Buffer()
enc.open=lambda path,mode:out
try:
    b.ops.export_scene.fbx(filepath='Piece.fbx',axis_forward='-Z',axis_up='Y',bake_anim=False,object_types={'MESH'},use_triangles=True,use_tspace=True)
finally:del enc.open
from io_scene_fbx import parse_fbx
parse_fbx.open=lambda path,mode:io.BytesIO(out.getvalue())
try:root,version=parse_fbx.parse('Piece.fbx')
finally:del parse_fbx.open
objects=next(e for e in root.elems if e.id==b'Objects').elems
geom=[e for e in objects if e.id==b'Geometry']
assert len(geom)==1 and len([e for e in objects if e.id==b'Material'])==1
tags={e.id for e in geom[0].elems}
assert {b'LayerElementUV',b'LayerElementNormal',b'LayerElementTangent'}<=tags,tags
assert sum(i<0 for i in next(e for e in geom[0].elems if e.id==b'PolygonVertexIndex').props[0])==len(mesh.loop_triangles)
emit("FBX",out.getvalue())
nt=mat.node_tree
shader=nt.nodes.get("Principled BSDF")
tex=[]
for j,channel in enumerate(['Base Color','Normal','Roughness','Metallic']):
    n=nt.nodes.new('ShaderNodeTexImage')
    n.location=(-730,400-j*370)
    tex.append(n)
    port=n.outputs[0]
    if j==1:
        normal=nt.nodes.new('ShaderNodeNormalMap')
        normal.location=(-380,10)
        nt.links.new(port,normal.inputs['Color'])
        port=normal.outputs[0]
    nt.links.new(port,shader.inputs[channel])
s.world=b.data.worlds.new("Softbox")
s.world.color=(.11,.132,.19)
def lamp(loc,power,size,tint):
    b.ops.object.light_add(type='AREA',location=loc)
    p=b.context.object
    p.rotation_euler=(-p.location).to_track_quat('-Z','Y').to_euler()
    p.data.energy,p.data.size,p.data.color=power,size,tint
lamp((-3,-4,5),550,3.7,(1,.85,.69))
lamp((4,-2,2),330,2.4,(.58,.73,1))
lamp((0,1,4),680,2,(1,.69,.39))
b.ops.mesh.primitive_plane_add(size=5.1 if armor else 5.55,location=(2,-9,2 if armor else 1.2))
o=b.context.object
look=Vector((0,0,.69 if armor else .17))
o.rotation_euler=(look-o.location).to_track_quat('Z','Y').to_euler()
m=b.data.materials.new("Orthographic collector")
m.use_nodes=True
o.data.materials.append(m)
nt=m.node_tree
g=nt.nodes.new('ShaderNodeBsdfAnisotropic')
g.inputs['Roughness'].default_value=0
g.inputs['Color'].default_value=(1,1,1,1)
nt.links.new(g.outputs[0],nt.nodes.get('Material Output').inputs[0])
t=nt.nodes.new('ShaderNodeTexImage')
N=512
t.image=b.data.images.new('Proof',N,N,float_buffer=True)
nt.nodes.active=t
result=[]
for j,inputs in enumerate(images):
    size=512 if j else 256
    for i,buf in enumerate(inputs):
        img=b.data.images.new(str((i,j)),size,size,float_buffer=True)
        img.colorspace_settings.name='Non-Color'
        data=np.frombuffer(zlib.decompress(base64.b64decode(buf)),dtype=np.uint8).reshape(size,size,-1)[::-1]/255.
        if i==0:data=np.where(data<=.04045,data/12.92,((data+.055)/1.055)**2.4)
        rgba=np.ones((size,size,4),dtype=np.float32)
        rgba[:,:,:3]=data
        img.pixels.foreach_set(rgba.ravel())
        img.update()
        tex[i].image=img
    b.ops.object.bake(type='COMBINED',margin=0)
    rgb=np.array(t.image.pixels[:]).reshape(N,N,4)[::-1,:,:3]
    result.append(np.uint8(255*np.clip(rgb/(rgb+.69),0,1)**.4545))
emit('RENDER',zlib.compress(np.hstack(result).tobytes()))
