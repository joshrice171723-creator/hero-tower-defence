from PIL import Image, ImageDraw, ImageFont
import json
im=Image.new("RGB",(1440,1170),"#101926")
d=ImageDraw.Draw(im)
def txt(x,y,t,size=23,c='#ebf4ff',anchor='mm'):
 d.text((x,y),t,font=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',size),fill=c,anchor=anchor)
def p(x,y):return round(718+x*.126),round(463-y*.115)
def dot(x,y,c,r=7):
 x,y=p(x,y);d.ellipse((x-r,y-r,x+r,y+r),fill=c,outline='#101926',width=2)
txt(64,51,'Hero Tower Defence    /    Proposed tower placement',37,anchor='lm')
txt(64,104,'44 lane towers in tighter cross-road rows    •    4 corner towers and 1 gate defender per castle',23,'#abbdcf','lm')
path=[p(-4480,1664),p(-4272,1392),p(3792,1392),p(3792,-4240),p(-4272,-4208),p(-4480,-4480)]
for w,c in [(60,'#71839d'),(52,'#334359'),(2,'#8696ad')]:d.line(path,c,w,joint='curve')
for team,col in [(1,'#ffca62'),(2,'#d7a1ff')]:
 layer=Image.new('RGBA',im.size)
 rings=ImageDraw.Draw(layer)
 for code,t,x,y in json.load(open('work/towers/final.json')):
  if team==t and code!='h00M':
   rings.ellipse([p(x-800,y+800),p(x+800,y-800)],fill=col+'19',outline=col+'56',width=2)
 im.paste(layer,mask=layer)
for team,y,col,title in [(2,1664,'#d7a1ff','MOON CASTLE'),(1,-4480,'#ffca62','SUN CASTLE')]:
 a,b=p(-4720,y+320),p(-4240,y-320)
 d.rectangle([a,b],fill='#283548',outline=col,width=6)
 for x in [-4720,-4240]:
  for z in [y-320,y+320]:dot(x,z,col,11)
 dot(-4352,y,col,8)
 txt(158, p(0,y)[1]+(79 if team==2 else -80),title,20,col)
 for code,t,x,z in json.load(open('work/towers/final.json')):
  if team==t:dot(x,z,col if code!='h00M' else '#ffffff')
 for x,lab in [(-448,'7'),(2112,'6'),(4352,'3')]:
  txt(p(x,0)[0],169 if team==2 else 1089,lab+' towers',19,col)
 txt(1195,p(0,-512 if team==2 else -2112)[1]+(-67 if team==2 else 67),'6 towers',19,col)
txt(500,511,'Each row covers the road',33)
txt(500,563,'The shaded circles show the 50-stud attack radius',22,'#bfcede')
txt(500,597,'of each armed tower along the 18-stud road.',22,'#bfcede')
txt(500,662,'White dots mark the two passive Lantern Spires.',21,'#bfcede')
txt(720,1140,'Tower markers use map coordinates. Road width and castle walls are schematic.',18,'#9eb4cc')
im.resize((1152,936),Image.Resampling.LANCZOS).save('outputs/Tower-coverage.png')

