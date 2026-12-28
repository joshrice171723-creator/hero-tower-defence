"""Offline Quill pose study on the actual Cast meshes. Run from repo root with Python (numpy, Pillow, zstandard) + blender.
python tests/duel/quill_preview.py > Quill.gif
Blender constructs and keyframes the rig. A CPU painter previews the keyed vertices without Roblox lighting.
"""
import sys, subprocess, io, json
from PIL import Image,ImageDraw
import numpy as np, re, base64, zstandard as zs
from pathlib import Path
src=next(Path("live").rglob('CastData05.luau')).read_text()
def decode(row):
 return zs.ZstdDecompressor().decompress(base64.b64decode("".join(re.findall('"([^"]+)"',row.split('chunks={')[1]))))
def vec(row,key):
 return np.array([float(f) for f in row.split(key+'={')[1].split('}')[0].split(',')])
atlas=np.frombuffer(decode(next(x for x in src.splitlines() if x.startswith('HC08Color='))),dtype='u1').reshape(256,256,4)
def mesh(name):
 row=next(x for x in src.splitlines() if x.startswith('["HC08_'+name+'"]'))
 n=int(row.split('vertices=')[1].split(',')[0])
 raw=decode(row)
 pos=np.frombuffer(raw[:12*n],dtype='<f4').reshape(n,3)
 data=np.frombuffer(raw[12*n:],dtype='<u2').reshape(-1,3,3)
 faces=data[:,:,0].astype(int)-1
 uv=data[:,:,1:]/65535
 return pos+vec(row,'origin'),faces,uv,vec(row,'pivot')

names=['Body','Head','Arm.L','Arm.R','Leg.L','Leg.R']
parts={name:mesh(name) for name in names}
rig={name:[(p-o).tolist(),f.tolist(),o.tolist()] for name,(p,f,uv,o) in parts.items()}
scene="""
import bpy,math,json,sys
from mathutils import Vector,Matrix
bpy.ops.wm.read_factory_settings(use_empty=True)
sc=bpy.context.scene
sc.render.fps=20
def ease(x):
 x=max(0,min(1,x))
 return x*x*(3-2*x)
def frame(p,yaw=0,tilt=0):
 return Matrix.Translation(Vector(p))@Matrix.Rotation(yaw,4,'Y')@Matrix.Rotation(tilt,4,'X')
actors={}
for name,(points,faces,o) in json.load(sys.stdin).items():
 mesh=bpy.data.meshes.new(name)
 mesh.from_pydata(points,[],faces)
 a=bpy.data.objects.new(name,mesh)
 sc.collection.objects.link(a)
 actors[name]=a
for i in range(75):
 t=i/20
 age=t-(.3 if t<.9 else 3.2)
 pull=ease((age+.30)/.24) if t<.9 else .44*ease((t-.9)/.18)+.56*ease((t-.9)/2)
 press=ease((age+.30)/.19) if t<.9 else ease((t-.9)/.20)
 weight=press*(1-ease((age-.13)/.34))
 draw=pull*(1-ease(age/.083))
 snap=ease(age/.06)*(1-ease((age-.06)/.23))
 chest=frame((0,-.17*weight,-.14*weight),-.59*weight+.16*snap)
 left=frame((-1.307,4.243,0)).lerp(frame((-1.69,4.64+.13*draw+.19*snap,-1.04-.32*draw+.16*snap),-1.24,.02*draw+.135*snap),weight)
 right=chest@frame((1.307,4.243,0))
 nock=left@Vector((.097+.65*draw,-.452,-1.663))
 hand=Vector((.58,-1.58,-.92))
 goal=nock+Vector((.96*snap+.62*(1-draw),-.50*(1-draw),1.11*snap))
 wrist=hand.rotation_difference(goal-right.translation).to_matrix().to_4x4()
 right=right.lerp(Matrix.Translation(right.translation)@wrist,weight)
 poses={'Body':chest,'Head':frame((0,4.65-.17*weight,-.14*weight),-.13*weight),'Arm.L':left,'Arm.R':right,
  'Leg.L':frame((-1,2.45,-.35*weight),-.28*weight),'Leg.R':frame((1,2.45,.29*weight),-.32*weight)}
 for name,a in actors.items():
  a.rotation_mode='QUATERNION'
  a.matrix_world=poses[name]
  for field in ('location','rotation_quaternion'): a.keyframe_insert(data_path=field,frame=1+i)
 sc.frame_set(i+1)
 print('POSE'+json.dumps([{name:[list(row) for row in a.matrix_world] for name,a in actors.items()},draw,snap,weight,age]))
"""
out=subprocess.run(['blender','-b','--factory-startup','-t','2','--python-exit-code','1','--python-expr',scene],input=json.dumps(rig),text=True,capture_output=True)
frames=[json.loads(line[4:]) for line in out.stdout.splitlines() if line.startswith("POSE")]
assert len(frames)==75,out.stdout[-550:]
W,H=456,264
def render(i,data):
 pose,draw,snap,weight,age=data
 camera=np.array([-10,6,10]) if i<18 else np.array([-5.1,7.4,14])
 focus=np.array([0,3.7,-3])
 forward=focus-camera
 forward/=np.linalg.norm(forward)
 side=np.cross(forward,[0,1,0])
 side/=np.linalg.norm(side)
 basis=np.array([side,np.cross(side,forward),forward])
 def project(p):
  z=(p-camera)@basis.T
  return z[...,:2]*[333,-333]/z[...,2:]+[W/2,H/2]
 def point(p): return tuple(project(p))
 im=Image.new('RGB',(W,H),'#1a2642')
 d=ImageDraw.Draw(im)
 for k in range(-12,13,3):
  d.line([point([k,0,-30]),point([k,0,4])],fill='#334466')
  d.line([point([-7,0,k-16]),point([8,0,k-16])],fill='#334466')
 faces=[]
 for name,(p,f,uv,o) in parts.items():
  mat=np.array(pose[name])
  pos=(p-o)@mat[:3,:3].T+mat[:3,3]
  screen=project(pos)
  triangles=pos[f]
  depth=(triangles.mean(1)-camera)@forward
  n=np.cross(triangles[:,1]-triangles[:,0],triangles[:,2]-triangles[:,0])
  n/=np.maximum(.0001,np.linalg.norm(n,axis=1))[:,None]
  light=.78+.36*np.maximum(0,n@[.33,.89,.31])
  tx=(uv.mean(1)*255).astype(int)
  cols=np.clip(atlas[tx[:,1],tx[:,0],:3]*light[:,None],0,255).astype('u1')
  faces.extend(zip(depth,screen[f].reshape(-1,6).tolist(),cols.tolist()))
 for depth,tri,color in sorted(faces,key=lambda x:-x[0]):
  d.polygon(tri,fill=tuple(color))
 mat=np.array(pose['Arm.L'])
 def socket(x,y,z):return (mat@[x,y,z,1])[:3]
 tip=socket(-2.925,-.452,-1.663)
 nock=socket(.097+.65*draw,-.452,-1.663)
 for pt in [socket(-.794,2.226,-1.453),socket(.988,-3.304,-1.453)]:
  d.line([point(pt),point(nock)],fill='#ffccff',width=2)
 if draw>.03:
  d.line([point(nock),point(tip)],fill='#b968ff',width=5)
  d.line([point(nock),point(tip)],fill='#fffae8',width=2)
 if -.001<=age<.32:
  start=np.array([-1.08,4.32,-4.25])
  line=np.array([1,0,-18])
  end=start+line*min(1,max(0,age/.21))
  tail=start+line*max(0,(age-.11)/.21)
  for w,col in [(7,'#361b56'),(4,'#9952f7'),(2,'#ffe0ff')]:
   d.line([point(tail),point(end)],fill=col,width=w)
 if -.001<=age<.21:
  t=max(0,age/.21)
  start=np.array([-1.08,4.32,-4.25])
  head=start+np.array([1,0,-18])*t
  for w,c in [(9,'#120c29'),(6,'#ba64ff'),(2,'#fff4b5')]:
   d.line([point(head+[0,0,min(4,18*t+1)]),point(head)],fill=c,width=w)
  for sign in [-1,1]:
   d.polygon([point(head),point(head+[sign*.61,.33,1.58]),point(head+[0,0,1.06])],fill='#ffbeff')
 if 0<=age<.18:
  start=np.array([-1.08,4.32,-4.25])
  for sign in (-1,1):
   wind=(1-age/.18)**3
   ray=start+np.array([sign*(1-wind)*1.85,sign*(1-wind)*.85,-.96*(1-wind)])
   d.polygon([point(ray),point(ray+[0,.24*wind,-1.45*wind]),point(ray+[sign*.26*wind,0,-.3*wind])],fill='#ffe6ff' if sign>0 else '#c688ff')
 d.text((9,8),'QUILL HUNTER    /    OFFLINE POSE STUDY    /    1x',fill='#eacfa2')
 d.text((9,240),'Quick shot' if i<18 else 'Razor Edge   /   hold and release',fill='white')
 return im
images=[render(i,f) for i,f in enumerate(frames)]
images[0].save(sys.stdout.buffer,format='GIF',save_all=True,append_images=images[1:],duration=50,loop=0)
