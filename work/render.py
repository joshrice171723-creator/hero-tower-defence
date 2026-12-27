def export():
 deps=bpy.context.evaluated_depsgraph_get()
 for j,grp in enumerate(groups):
  chunks=[];verts=[];faces=[];colors=[]
  def flush():
   if not faces:return
   raw=struct.pack('<HHH',len(verts),len(faces),len(colors))+b''.join(bytes.fromhex(c) for c in colors)+b''.join(struct.pack('<hhh',*p) for p in verts)+b''.join(struct.pack('<HHHB',*f) for f in faces)
   chunks.append(base64.b64encode(subprocess.check_output(['zstd','-q','-8','-c'],input=raw)).decode())
   verts.clear();faces.clear();colors.clear()
  for ob in grp.objects:
   if ob.type not in ('MESH','FONT'):continue
   c=ob.data.materials[0].name
   if ob.type=='FONT':continue
   mesh=ob.data;mesh.calc_loop_triangles()
   if len(faces)+len(mesh.loop_triangles)>13000:flush()
   if c not in colors:colors.append(c)
   idx=colors.index(c)
   start=len(verts)
   for v in mesh.vertices:
    x,y,z=ob.matrix_local@v.co
    verts.append(tuple(round(a*1000) for a in (x,z,-y)))
   for tri in mesh.loop_triangles:
    if tri.area>1e-7:faces.append((*[i+start for i in tri.vertices],idx))
  flush()
  Path('stall'+str(j+1)+'.json').write_text(json.dumps(chunks))
  print('stall',j+1,len(grp.objects),len(chunks),sum(len(c) for c in chunks),flush=True)
export()
group=bpy.data.collections.new('Presentation');scene.collection.children.link(group)
root=bpy.data.objects.new('Paving',None);group.objects.link(root)
box('Plinth',(0,1,-.34),(110,100,.62),'8E8898',.04)
for i in range(-10,11):
 for j in range(-4,4):
  box("Plaza",((i+.5*(j%2))*2.2,-7+j*1.45,-.175),(2.185,1.439,.32),random.choice(['777A8D','777B8F','898896','808496']),.038)
def lightObj(n,t,pos,power,col,sz):
 d=bpy.data.lights.new(n,t);d.energy=power;d.color=col
 ob=bpy.data.objects.new(n,d);group.objects.link(ob);ob.location=pos
 if t=='AREA':d.shape='DISK';d.size=sz;ob.rotation_euler=(Vector((0,0,5))-Vector(pos)).to_track_quat('-Z','Y').to_euler()
 else:d.shadow_soft_size=sz
lightObj('Sun','AREA',(-12,-19,29),11300,(1,.85,.69),14)
lightObj('Blue sky','AREA',(21,-11,17),8700,(.65,.77,1),16)
lightObj('Rim','AREA',(0,8,24),16500,(.79,.87,1),10)
for x in (-9.1,9.1):
 for s in (-1,1):lightObj('Hearth','POINT',(x+s*5.65,-4.25,7.2),68,(1,.47,.11),.68)
 lightObj('Inside','POINT',(x,0,6.5),160,(1,.62,.32),1.25)
cam=bpy.data.objects.new('Concept view',bpy.data.cameras.new('Lens'));group.objects.link(cam);scene.camera=cam
cam.location=(2.8,-54,17.35);cam.rotation_euler=(Vector((0,0,7.8))-cam.location).to_track_quat('-Z','Y').to_euler();cam.data.lens=52
scene.world=bpy.data.worlds.new('Sky');scene.world.color=(.14,.19,.31)
scene.render.engine='CYCLES';scene.cycles.samples=40;scene.cycles.use_denoising=False;scene.cycles.max_bounces=3
scene.render.resolution_x=1760;scene.render.resolution_y=990;scene.render.resolution_percentage=100
scene.view_settings.view_transform='AgX';scene.view_settings.look='AgX - Medium High Contrast'
scene.render.filepath='/workspace/duel/Signups.png'
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath='/workspace/duel/Stalls.blend',compress=True)
bpy.ops.render.render(write_still=True)
