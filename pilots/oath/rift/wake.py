"""Run with Blender 4.3.2 in a clean factory scene. Animated ribbons for ground projection."""
import bpy,math,json
from math import sin,cos,pi
s=bpy.context.scene
s.frame_start,s.frame_end,s.render.fps=1,16,20
ribbons=[]
for j,(start,span,scale) in enumerate([(-.67,3.22,1), (2.91,2.38,.87), (4.73,1.2,.72)]):
    vertices=[]
    for k in range(91):
        t=k/90
        a=start+span*t
        r=scale*(.95-.39*t*t+.027*sin(a*6)+.016*cos(a*11))
        w=(.013+.078*(1-t))*sin(t*pi)**.57
        for d in [-1,1]:
            vertices.append(((r+d*w)*cos(a),(r+d*w)*sin(a),0))
    mesh=bpy.data.meshes.new('Wake')
    mesh.from_pydata(vertices,[],[(i,i+1,i+3,i+2) for i in range(0,180,2)])
    obj=bpy.data.objects.new('Argent_%d'%j,mesh)
    s.collection.objects.link(obj)
    for f in range(1,17):
        u=min(1,(f-1)/13)
        size=.18+.81*(1-(1-u)**3)
        obj.scale=(size,size,1)
        obj.rotation_euler.z=.76*u
        obj.keyframe_insert('scale',frame=f)
        obj.keyframe_insert('rotation_euler',frame=f)
    ribbons.append(obj)
frames=[]
for f in range(1,17):
    s.frame_set(f)
    frames.append([[[round(q.x,5),round(q.y,5)] for v in obj.data.vertices for q in [obj.matrix_world@v.co]] for obj in ribbons])
print('CURVES='+json.dumps(frames))
