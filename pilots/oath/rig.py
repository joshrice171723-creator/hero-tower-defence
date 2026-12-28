"""Blender 4.3.2 factory scene. Output a binary FBX and poses as base64 on stdout."""
import bpy as b, math, json, io, base64, zlib
from mathutils import Vector as V, Euler
b.ops.wm.read_factory_settings(use_empty=True)
s=b.context.scene
s.render.fps=30
s.frame_start,s.frame_end=1,31
b.ops.object.armature_add(enter_editmode=True)
rig=b.context.object
rig.name="Oath"
bones=rig.data.edit_bones
bones.remove(bones[0])
def bone(name,p,z,parent=None):
    a=bones.new(name)
    a.head=p
    a.tail=V(p)+V((0,0,z))
    if parent: a.parent=bones[parent]
bone("Root",(0,0,0),.15)
bone("Spine",(0,0,1.85),1.35,"Root")
bone("Helm",(0,0,3.2),.7,"Spine")
for side,x in [('R',-.94),('L',.94)]:
    bone(side,(x,0,3),-.83,"Spine")
    bone(side+"Wrist",(x,0,2.17),-.77,side)
bone("Grip",(-.94,0,1.4),.15,"RWrist")
bone("BladeTip",(-.94,-2.45,1.4),.1,"Grip")
b.ops.object.mode_set(mode='OBJECT')
colors=['192138','40527b','e8a851','a6c4df','69fcff','672e46']
mats=[]
for c in colors:
    m=b.data.materials.new(c)
    m.diffuse_color=tuple((v/255)**2.2 for v in bytes.fromhex(c))+(1,)
    mats.append(m)
parts=[]
def box(parent,x,y,z,w,d,h,i):
    b.ops.mesh.primitive_cube_add(size=1,location=(x,y,z))
    obj=b.context.object
    obj.dimensions=(w,d,h)
    b.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.data.materials.append(mats[i])
    bevel=obj.modifiers.new("Chamfer","BEVEL")
    bevel.width=min(.07,min(w,d,h)*.2)
    b.ops.object.modifier_apply(modifier=bevel.name)
    obj.vertex_groups.new(name=parent).add(list(range(len(obj.data.vertices))),1,'REPLACE')
    parts.append(obj)
for side,x in [('R',-.94),('L',.94)]:
    f=x*.55
    y=.22 if x<0 else -.22
    box('Root',f,y,1,.65,.69,1.68,1)
    box('Root',f,y-.13,.32,.74,1.1,.59,0)
    box('Root',f,y-.37,.98,.58,.18,.55,3)
    box(side,x,0,2.55,.46,.55,.94,0)
    box(side,x,0,3,.72,.91,.53,1)
    box(side,x,0,2.8,.75,.94,.12,2)
    box(side+'Wrist',x,0,1.82,.5,.61,.63,3)
    box(side+'Wrist',x,0,1.4,.44,.46,.4,0)
for args in [(0,0,2.52,1.36,.84,1.49,1),(0,0,2,1.52,.92,.25,2),(0,-.44,2.8,.29,.1,.66,2),(0,-.45,2.91,.88,.1,.17,2)]:
    box("Spine",*args)
for args in [(0,0,3.76,1.06,1,1,3),(0,-.5,3.76,.97,.13,.32,0),(0,-.58,3.8,.81,.05,.08,4),(0,-.6,3.68,.15,.09,.64,2),(0,.12,4.35,.19,1,.29,5)]:
    box('Helm',*args)
for y,z,w,d,h,i in [(0,1.4,.16,1,.15,2),(-.41,1.4,.25,.19,1.02,2),(-1.43,1.4,.13,2,.34,3),(-1.47,1.4,.16,2.03,.09,4),(.48,1.4,.3,.29,.3,2)]:
    box('Grip',-.94,y,z,w,d,h,i)
b.ops.object.select_all(action='DESELECT')
for obj in parts: obj.select_set(True)
b.context.view_layer.objects.active=parts[0]
b.ops.object.join()
mesh=b.context.object
mesh.name="OathPlate"
mesh.parent=rig
mesh.modifiers.new("Skin","ARMATURE").object=rig
# Facing -Y with +Z up. Global rest-space rotations expressed in parent frame.
poses=[(1,-8,-12,-16,-10),(8,-34,-69,-27,-13),(11,-28,-68,-23,-11),
       (14,16,-43,3,7),(17,47,-14,17,24),(21,41,-5,6,8),(26,9,-3,-7,0),(31,-8,-12,-16,-10)]
for frame,twist,lift,elbow,wrist in poses:
    for name,angles in {'Spine':(0,0,twist),'Helm':(0,0,-.76*twist),
            'R':(lift,0,0),'RWrist':(elbow,0,0),'Grip':(wrist,0,0),'L':(-28,0,-twist*.45)}.items():
        p=rig.pose.bones[name]
        basis=p.bone.matrix_local.to_3x3()
        p.rotation_quaternion=(basis.inverted() @ Euler(tuple(math.radians(a) for a in angles)).to_matrix() @ basis).to_quaternion()
        p.keyframe_insert('rotation_quaternion',frame=frame)
rig.animation_data.action.name="OathSlash"
for name,f in [('Draw',8),('Contact',14),('Follow',17)]: s.timeline_markers.new(name,frame=f)
def emit(k,data):
    print(k+':'+base64.b64encode(data).decode(),flush=True)
def xyz(p):return [round(c,4) for c in p]
frames=[]
for f in range(1,32):
    s.frame_set(f)
    ev=mesh.evaluated_get(b.context.evaluated_depsgraph_get()).data
    endpoints=[rig.pose.bones[n].head.copy() for n in ['Grip','BladeTip']]
    assert abs((endpoints[0]-endpoints[1]).length-2.45)<.001
    frames.append([[xyz(v.co) for v in ev.vertices],[xyz(p) for p in endpoints]])
faces=[[list(p.vertices),colors.index(mesh.data.materials[p.material_index].name)] for p in mesh.data.polygons]
emit("POSE",zlib.compress(json.dumps([frames,faces,colors]).encode()))
# Route Blender's bundled binary encoder into a memory stream.
import io_scene_fbx.encode_bin as enc
class Buffer(io.BytesIO):
    def __exit__(self,*args):pass
out=Buffer()
enc.open=lambda path,mode:out
try:
    b.ops.export_scene.fbx(filepath="Oath.fbx",axis_forward='-Z',axis_up='Y',add_leaf_bones=False,
        bake_anim_use_nla_strips=False,bake_anim_use_all_actions=False,bake_anim_simplify_factor=0,
        object_types={'ARMATURE','MESH'},use_mesh_modifiers=False)
finally:
    del enc.open
assert out.getvalue().startswith(b'Kaydara FBX Binary')
emit('FBX',out.getvalue())

from io_scene_fbx import parse_fbx
parse_fbx.open=lambda path,mode:io.BytesIO(out.getvalue())
try:
    root,version=parse_fbx.parse("Oath.fbx")
finally:
    del parse_fbx.open
objects=next(e for e in root.elems if e.id==b'Objects').elems
from collections import Counter
counts=Counter(e.id for e in objects)
assert counts[b'AnimationStack']==1 and counts[b'AnimationCurve'] and counts[b'Deformer']
assert any(e.id==b'Model' and e.props[1].startswith(b'BladeTip') for e in objects)
print(version,counts)
