import bpy,bmesh,os,math,random,struct,subprocess,base64,json
from mathutils import Vector,Euler,Matrix
from math import sin,cos,pi,atan2
from pathlib import Path
random.seed(48)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene=bpy.context.scene
materials={}
def material(c):
 if c in materials:return materials[c]
 m=bpy.data.materials.new(c); materials[c]=m
 rgba=tuple((int(c[i:i+2],16)/255)**2.2 for i in (0,2,4))+(1,)
 m.diffuse_color=rgba;m.use_nodes=True
 bs=m.node_tree.nodes.get('Principled BSDF')
 bs.inputs['Base Color'].default_value=rgba
 bs.inputs['Roughness'].default_value=.44
 if c in ('FFC459','BA7626','F7B548','FFE18A','E39B3C','FFDB78'):bs.inputs['Metallic'].default_value=.55
 if c in ('FFF0AA','FFCF51'):
  bs.inputs['Emission Color'].default_value=rgba;bs.inputs['Emission Strength'].default_value=4
 if c in woods+stones:
  ns=m.node_tree.nodes;ls=m.node_tree.links
  tex=ns.new('ShaderNodeTexNoise');tex.inputs['Scale'].default_value=6;tex.inputs['Detail'].default_value=3
  coord=ns.new('ShaderNodeTexCoord');mapping=ns.new('ShaderNodeMapping');mapping.inputs['Scale'].default_value=(1,3,9) if c in woods else (2,2,2)
  ls.new(coord.outputs['Generated'],mapping.inputs[0]);ls.new(mapping.outputs[0],tex.inputs[0])
  ramp=ns.new('ShaderNodeValToRGB');ramp.color_ramp.elements[0].color=tuple(k*.5 for k in rgba[:3])+(1,);ramp.color_ramp.elements[1].color=tuple(k*1.35 for k in rgba[:3])+(1,)
  ls.new(tex.outputs['Fac'],ramp.inputs[0]);ls.new(ramp.outputs[0],bs.inputs['Base Color'])
  bump=ns.new('ShaderNodeBump');bump.inputs['Strength'].default_value=.2;bump.inputs['Distance'].default_value=.05
  ls.new(tex.outputs['Fac'],bump.inputs['Height']);ls.new(bump.outputs[0],bs.inputs['Normal'])
 return m
def geo(n,v,f,c,bev=0):
 mesh=bpy.data.meshes.new(n);mesh.from_pydata(v,[],f);mesh.update()
 bm=bmesh.new();bm.from_mesh(mesh);bmesh.ops.recalc_face_normals(bm,faces=list(bm.faces));bm.to_mesh(mesh);bm.free()
 ob=bpy.data.objects.new(n,mesh);group.objects.link(ob);ob.parent=root;mesh.materials.append(material(c))
 if bev:
  mod=ob.modifiers.new("Edge highlights","BEVEL");mod.width=bev;mod.segments=2;mod.harden_normals=True
 return ob
def box(name,loc,dims,color,bevel=.025,rot=(0,0,0)):
 v=[(i*dims[0]/2,j*dims[1]/2,k*dims[2]/2) for k in (-1,1) for i,j in [(-1,-1),(1,-1),(1,1),(-1,1)]]
 ob=geo(name,v,[(0,3,2,1),(4,5,6,7)]+[(i,(i+1)%4,(i+1)%4+4,i+4) for i in range(4)],color,min(bevel,min(dims)*.27))
 ob.location=loc;ob.rotation_euler=rot;return ob
def cyl(name,loc,radius,depth,color,rot=(0,0,0),n=16):
 v=[(cos(i*2*pi/n)*radius,sin(i*2*pi/n)*radius,k*depth/2) for k in (-1,1) for i in range(n)]
 ob=geo(name,v,[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],color)
 ob.location=loc;ob.rotation_euler=rot;return ob
def beam(name,a,b,radius,color):
 d=Vector(b)-Vector(a);return cyl(name,(Vector(a)+Vector(b))/2,radius,d.length,color,d.to_track_quat('Z','Y').to_euler(),8)
def poly(name,points,depth,color):
 n=len(points);v=points+[(x,y+depth,z) for x,y,z in points]
 return geo(name,v,[tuple(range(n)),tuple(range(n,2*n))]+[(i,(i+1)%n,(i+1)%n+n,i+n) for i in range(n)],color)
exec(Path('crests.py').read_text())
exec(Path('stallprops.py').read_text())
woods=['653927','794632','8B5235','965D3F','754129','8F5839']
stones=['928C90','AAA1A0','958F9B','B4AA9F','A59CA3']
gold,light,dark,bronze='FFC459','FFE18A','392031','BA7626'
def flag(x,y,z,w,h,c):
 for k,tint in [(1,gold),(.88,c)]:
  a=w*k/2
  poly('Swallowtail',[(x+u,y-(1-k)*.42,z+v) for u,v in [(-a,0),(a,0),(a,-h*k*.76),(0,-h*k),(-a,-h*k*.76)]],.06,tint)
def turret(x,y,z,r):
 for j in range(4):
  cyl('Limestone course',(x,y,z+j*.61),r*(1.09 if j in (0,3) else 1),.585,stones[(j+1)%5],n=16)
 for j in range(8):
  a=pi*j/4
  box('Crenel',(x+cos(a)*r*.89,y+sin(a)*r*.89,z+2.38),(.46,.52,.62),stones[j%5],.045,(0,0,a))
 for j in (-1,0,1):
  a=j*pi/4
  box('Arrow loop',(x+sin(a)*r*.99,y-cos(a)*r*.99,z+.97),(.21,.055,.81),dark,.015,(0,0,a))
 beam('Standard',(x,y,z+2),(x,y,z+4.46),.06,gold)
 poly('Flying colors',[(x+u,y+.13*math.sin(u*3),z+v) for u,v in [(0,4.27),(.76,4.13),(1.78,4.11),(1.35,3.89),(1.88,3.55),(.75,3.48),(0,3.56)]],.048,'C52234')
def lantern(x,y,z):
 beam('Bracket',(x,y+.82,z+1.13),(x,y,z+1.13),.07,bronze)
 beam('Hanger',(x,y,z+1.13),(x,y,z+.7),.055,gold)
 cyl('Amber light',(x,y,z),.36,1.03,'FFF0AA',n=6)
 for k in (-1,1):
  cyl('Lamp frame',(x,y,z+.52*k),.48,.12,bronze,n=6)
  cyl('Lamp lip',(x,y,z+.61*k),.37,.11,gold,n=6)
  cyl('Lamp cap',(x,y,z+.73*k),.2,.17,dark,n=6)
 for i in range(6):
  a=i*pi/3;beam('Mullion',(x+cos(a)*.36,y+sin(a)*.36,z-.5),(x+cos(a)*.36,y+sin(a)*.36,z+.5),.033,bronze)
def booth(duel):
 accent='7320AB' if duel else 'A51F2B'
 roofs=['292573','393887','413889','262963','433D96'] if duel else ['9F3026','BF412A','B23925','CC4F32','A13628']
 box('Stone base',(0,.4,.48),(14.8,8.75,.96),stones[0],.09)
 for j in range(3):
  for i in range(6):
   box('Cut stair',((i-2.5)*1.94,-5.36+j*.64,.155+j*.315),(1.925,.82,.31),random.choice(stones),.045)
 for i in range(19):
  box('Oak lining',((i-9)*.71,4.21,5.41),(.702,.34,9.05),random.choice(woods),.02)
 for s in (-1,1):
  for j in range(3):
   box('Side rail',(6.57*s,-5.26+.66*j,.39+j*.18),(1.12,.74,.79+j*.36),random.choice(stones),.06)
  for j in range(4):
   box('Ashlar footing',(6.55*s,-2.79,1.22+.57*j),(1.57-.08*j,1.64-.08*j,.56),random.choice(stones),.05)
  for y in [-2.65,3.99]:
   box('Carved post',(6.52*s,y,6.16),(.93,1,8.44),woods[2],.078)
   for k in (-1,1):box('Reed',(6.52*s+.32*k,y-.5,6.17),(.085,.095,6.7),woods[4])
   for z in (3.31,8.8,10.49):
    box('Post cap',(6.52*s,y,z),(1.18,1.22,.34),bronze,.052)
    box('Cap edge',(6.52*s,y,z+.14),(1.21,1.25,.075),light)
  for z in (3.5,8.53):box('Side sleeper',(6.58*s,.83,z),(.68,6.4,.4),woods[0])
  box('Brace',(5.56*s,-2.59,8.06),(.37,.52,2.93),woods[3],.04,(0,s*.8,0))
  lantern(5.77*s,-3.79,7.32)
  flag(6.72*s,-3.44,7.24,1.06,3.2,accent)
  box('Banner clasp',(6.72*s,-3.55,7.28),(1.22,.16,.18),gold)
  box('Banner jewel',(6.72*s,-3.56,5.83),(.48,.13,.48),gold,.04,(0,.785,0))
  if not duel:turret(6.48*s,-2.21,10.64,1.14)
 box('Desk',(0,-1.52,2.35),(12.52,1.85,2.72),woods[0],.07)
 for i in range(18):box('Panel',((i-8.5)*.683,-2.476,2.38),(.656,.16,2.49),random.choice(woods),.028)
 for z in (1.16,3.62):box('Apron',(0,-2.59,z),(12.39,.24,.23),woods[2],.038)
 box('Writing surface',(0,-1.55,3.79),(12.73,2.29,.32),woods[3],.07)
 for s in (-1,1):flag(s*4.45,-2.79,3.95,1.99,2.14,accent)
 shield(duel,0,-2.69,2.38,.452)
 for s in (-1,1):
  for i in range(5):
   box('Gilt leaf',(s*(1.1+.22*i),-2.78,1.62+.12*i+.023*i*i),(.14,.11,.53),gold,.045,(0,s*.6,0))
 box('Signboard',(0,-2.89,9.69),(13.68,.96,1.94),woods[0],.08)
 for z in (8.77,10.58):
  box('Gilt molding',(0,-3.43,z),(13.78,.24,.14),gold,.028)
  box('Cove',(0,-3.38,z+.13),(13.88,.2,.1),bronze)
 for s in (-1,1):
  box('Sign end',(s*6.59,-3.39,9.69),(.32,.24,1.87),bronze)
  for z in (9.12,10.26):cyl('Rivet',(6.59*s,-3.54,z),.087,.1,light,(pi/2,0,0),8)
 txt=bpy.data.curves.new('Lettering','FONT');txt.body='HERO DUEL' if duel else 'TOWER DEFENCE';txt.align_x='CENTER';txt.align_y='CENTER';txt.extrude=.048;txt.bevel_depth=.012;txt.bevel_resolution=1;txt.resolution_u=4
 txt.font=font;txt.materials.append(material('FFE18A'))
 ob=bpy.data.objects.new('Gold inscription',txt);group.objects.link(ob);ob.parent=root;ob.location=(0,-3.49,9.64);ob.rotation_euler=(pi/2,0,0)
 bpy.context.view_layer.update();fac=min(11.87/ob.dimensions.x,1.22/ob.dimensions.y);ob.scale=(fac,fac,fac)
 for i in range(5):
  x=(i-2)*2.39
  tint=([accent,'3A328D'] if duel else [accent,'E99729'])[i%2]
  if duel:
   pts=[(x-1.19,-3.27,8.76),(x+1.19,-3.27,8.76)]+[(x+1.19*cos(k*pi/10),-3.33,8.03-.54*sin(k*pi/10)) for k in range(11)]
   poly('Swag',pts,.09,tint)
   for k in range(2,12):beam('Braid',pts[k],pts[k+1],.048,gold)
   for dx in (-1.17,1.17):cyl('Tassel',(x+dx,-3.36,7.83),.08,.61,light,n=8)
  else:flag(x,-3.27,8.74,2.39,1.32,tint)
 def roof(x):return 10.77+(4.85*(1-x/7.66)**1.55 if duel else max(0,4.25-.635*x))
 for s in (-1,1):
  for i in range(9):
   a=i*7.66/9;b=(i+1)*7.66/9;z=roof(a);w=roof(b)
   slope=s*atan2(z-w,b-a);length=math.hypot(b-a,w-z)
   x=s*(a+b)/2
   for j in range(10):
    box('Shingle',(x,-3.1+j*.875,(z+w)/2-.026*i),(length+.22,.862,.185),random.choice(roofs),.041,(0,slope,0))
   beam('Sweep',(s*a,-3.58,z+.04),(s*b,-3.58,w+.04),.185,gold)
   beam('Under trim',(s*a,-3.5,z-.25),(s*b,-3.5,w-.25),.159,bronze)
   poly('Gable',[(s*a,-3.19,10.41),(s*b,-3.19,10.41),(s*b,-3.19,w),(s*a,-3.19,z)],.26,random.choice(roofs))
  beam('Eave',(s*7.6,-3.54,10.67),(s*7.6,5.21,10.67),.23,gold)
  if duel:
   for k in range(9):
    def point(i):
     t=i*.41;return (s*(7.64+.52*sin(t)),-3.57,11.34-.52*cos(t))
    beam('Volute',point(k),point(k+1),.154,gold)
 for row in range(7):
  z=10.74+row*.61
  for k in range(-7,8):
   x=(k+(.5 if row%2 else 0))*1.06
   if abs(x)>7 or roof(abs(x)+.34)<z+.4:continue
   yy=-3.32+.043*row
   box('Shingle face',(x,yy,z+.23),(1.045,.145,.69),random.choice(roofs),.05,(-.15,0,0))
   box('Tile lip',(x,yy-.115,z-.035),(.99,.06,.075),random.choice(roofs[:2]),.015)
 for side in (-1,1):
  for i in range(3):
   for k in (-1,1):
    pt=(side*(1.44+i*.27),-2.82,1.84+i*.26)
    beam('Leaf',pt,(pt[0]+side*(.18+k*.23),-2.82,pt[2]+.24-k*.16),.063,light)
  for j in range(4):
   for v in (-1,1):
    box('Banner hem',(side*6.72+v*.474,-3.53,6.84-j*.59),(.052,.04,.615),gold,.005)
 beam('Ridge',(0,-3.58,roof(0)),(0,5.16,roof(0)),.18,gold)
 crest(duel);props(duel)
font=bpy.data.fonts.load('/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf')
groups=[]
for j,duel in enumerate((True,False)):
 group=bpy.data.collections.new('Hero Duel' if duel else 'Tower Defence')
 scene.collection.children.link(group);groups.append(group)
 root=bpy.data.objects.new(group.name,None);group.objects.link(root);root.location.x=(-9.1 if duel else 9.1)
 booth(duel)
bpy.context.view_layer.update()
