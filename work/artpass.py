from pathlib import Path
p=Path('work/stalls.py')
s=p.read_text()
a=s.index(" beam('Ridge'")
s=s[:a]+''' for row in range(7):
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
''' +s[a:]
p.write_text(s)
p=Path('work/render.py')
s=p.read_text().replace('samples=8','samples=40').replace('use_denoising=True','use_denoising=False').replace('1440','1760').replace('resolution_y=800','resolution_y=990').replace('14000','11300').replace("cam.location=(2.6,-54,15.8)","cam.location=(2.8,-54,17.35)").replace("scene.world.color=(.34,.42,.61)","scene.world.color=(.14,.19,.31)").replace("scene.render.filepath='/workspace/duel/Stalls-render.png'","scene.render.filepath='/workspace/duel/Signups.png'")
s=s.replace('def lightObj', '''for i in range(-10,11):
 for j in range(-4,4):
  box("Plaza",((i+.5*(j%2))*2.2,-7+j*1.45,-.175),(2.185,1.439,.32),random.choice(['777A8D','777B8F','898896','808496']),.038)
def lightObj''')
p.write_text(s)
