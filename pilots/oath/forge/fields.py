import bpy as b,numpy as np,base64,zlib
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.engine='CYCLES'
s.cycles.samples=1
s.cycles.use_denoising=False
b.ops.mesh.primitive_plane_add(size=2)
o=b.context.object
m=b.data.materials.new("Vein and hammer fields")
o.data.materials.append(m)
m.use_nodes=True
nt=m.node_tree
def node(name,x,y):
    a=nt.nodes.new('ShaderNode'+name)
    a.location=x,y
    return a
uv=node("TexCoord",-900,0)
combine=node("CombineXYZ",-220,0)
for i,scale in enumerate([5,27,118]):
    noise=node('TexNoise',-560,430-i*430)
    noise.inputs['Scale'].default_value=scale
    noise.inputs['Detail'].default_value=3
    noise.inputs['Distortion'].default_value=.22
    nt.links.new(uv.outputs['UV'],noise.inputs[0])
    nt.links.new(noise.outputs['Fac'],combine.inputs[i])
emit=node("Emission",10,0)
nt.links.new(combine.outputs[0],emit.inputs['Color'])
nt.links.new(emit.outputs[0],nt.nodes.get('Material Output').inputs[0])
target=node("TexImage",0,400)
target.image=b.data.images.new("Foundry",512,512,float_buffer=True)
nt.nodes.active=target
b.ops.object.bake(type="EMIT",margin=0)
a=np.array(target.image.pixels[:]).reshape(512,512,4)[::-1,:,:3]
assert .1<a.mean()<.9
print("FIELD:"+base64.b64encode(zlib.compress(np.uint8(a*255))).decode())