import numpy as np,io,subprocess,json,math
from pathlib import Path
from PIL import Image,ImageDraw,ImageFilter,ImageFont
from math import pi,cos,sin
def write(name,img):
    img.save(name+'.png')
out=subprocess.check_output(['blender','-b','--factory-startup','-t','2','--python-expr',Path('wake.py').read_text()])
frames=json.loads(out.split(b'CURVES=')[1].splitlines()[0])
def glow(im):
    c=np.asarray(im,dtype=float)
    for blur,amount in [(4,1.18),(13,1.32)]:
        c+=np.asarray(im.filter(ImageFilter.GaussianBlur(blur)))*amount
    alpha=np.max(c,axis=2,keepdims=True)
    return Image.fromarray(np.clip(np.concatenate((255*c/np.maximum(1,alpha),alpha),axis=2),0,255).astype('uint8'))
atlas=Image.new('RGBA',(1024,1024))
for i,curves in enumerate(frames):
    layer=Image.new('RGB',(512,512))
    d=ImageDraw.Draw(layer)
    for j,ribbon in enumerate(curves):
        pts=[(256+224*x,256-224*y) for x,y in ribbon]
        d.polygon(pts[::2]+pts[1::2][::-1],['#0986ff','#3356ec','#e69042'][j])
        d.line(pts[1::2],['#aaffff','#58fcff','#ffeea1'][j],4)
        for a,b in [(7,30),(35,48),(59,62)]:
            d.line([(256+(x-256)*.85,256+(y-256)*.85) for x,y in pts[2*a:2*b:2]],'#84cfff',2)
    im=glow(layer)
    im.putalpha(im.getchannel('A').point(lambda x:x*(1-(i/15)**2)))
    atlas.paste(im.resize((244,244),Image.Resampling.LANCZOS),(256*(i%4)+6,256*(i//4)+6))
write("master",atlas)
atlas=atlas.resize((512,512),Image.Resampling.LANCZOS)
write('wake',atlas)
# Rune and soot, broken gold inlay, dissolve in eroded pockets
y,x=np.mgrid[-128:128,-128:128]
r=np.hypot(x,y)
noise=np.random.default_rng(5).normal(0,1,r.shape)
from scipy.ndimage import gaussian_filter
field=gaussian_filter(noise,4)*10
mark=Image.new('RGBA',(256,256),(15,11,39,0))
mark.putalpha(Image.fromarray(np.uint8(190*np.clip((107-r+field*13)/48,0,1))))
d=ImageDraw.Draw(mark)
for R,a,b in [(81,19,137),(78,195,336),(86,211,252),(63,15,104),(62,139,167),(84,282,303)]:
    d.arc((128-R,128-R,128+R,128+R),a,b,'#ffbc6c',3)
for side in [-1,1]:
    d.line([(128+side*xx,128+yy) for xx,yy in [(0,-62),(33,-5),(0,48),(0,67)]],'#8ddfff',6)
    d.line([(128+side*xx,128+yy) for xx,yy in [(57,-20),(48,11),(19,32)]],'#ffcc87',4)
d.polygon([(128,99),(140,124),(128,144),(116,124)],'#fff4ad')
runes=Image.new('RGBA',(512,512))
for i in range(16):
    copy=mark.copy()
    copy.putalpha(Image.fromarray(np.uint8(np.array(mark.getchannel('A'))*np.clip(1+field*.28+r*.001-i/12,0,1)*(1-(i/15)**4))))
    runes.paste(copy.resize((120,120),Image.Resampling.LANCZOS),(128*(i%4)+4,128*(i//4)+4))
write("seal",runes)
for sheet in [atlas,runes]:
    a=np.array(sheet)[:,:,3]
    assert not a[::128].any() and not a[:,::128].any() and not a[-128:,-128:].any()

old=Image.open('../atlas.png').convert('RGBA')
def cell(sheet,n):
    a,b=n%4*128,n//4*128
    return sheet.crop((a,b,a+128,b+128))
W,H=448,252
ground=Image.new('RGB',(W,H),'#20223b')
d=ImageDraw.Draw(ground)
for i in range(9):
    for j in range(-1,10):
        X,Y=59*j+(i%2)*28,60+i*25
        k=int(42+10*sin(j*5+i)+i*2)
        d.rounded_rectangle((X,Y,X+57,Y+23),2,(k,k+9,k+29),outline=(k+11,k+20,k+39))
for i in range(7):
    X=i*76-17
    d.rectangle((X,0,X+60,59),'#373851')
    d.rectangle((X+4,0,X+56,45),'#24263f')
    d.rectangle((X+5,38,X+55,39),'#85684c')
for X,Y,color in [(59,204,'#416dc4'),(344,160,'#ab3d55')]:
    d.ellipse((X-28,Y-6,X+28,Y+5),'#171930')
    for side in (-1,1):
        d.rectangle((X+side*9-6,Y-34,X+side*9+6,Y-1),'#1e2334')
        d.rectangle((X+side*17-6,Y-64,X+side*17+6,Y-34),'#746276')
    d.rectangle((X-16,Y-70,X+16,Y-32),color,outline='#ba9567',width=2)
    d.rectangle((X-12,Y-94,X+12,Y-71),'#9194a8')
    d.rectangle((X-11,Y-86,X+10,Y-80),'#19223b')
    d.rectangle((X-7,Y-84,X+7,Y-83),'#f9cd84')
d.line((79,174,91,85),'#ce9e69',5)
d.rectangle((87,83,95,94),'#d0ffff')
font=ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',12)
def point(t):
    u=min(1,max(0,(t-.25)/.45))
    return (91+232*u,85+81*u-48*sin(pi*u))
def paste(im,layer,x,y,w,h,alpha=1):
    tile=layer.resize((w,h),Image.Resampling.LANCZOS)
    im.paste(tile,(int(x-w/2),int(y-h/2)),tile.getchannel('A').point(lambda n:n*alpha))
def frame(i,mode):
    im=ground.copy()
    t=i/20
    age=(i-14)/20
    x,y=point(t)
    reduced=mode==2
    paint=Image.new('RGB',im.size)
    d=ImageDraw.Draw(paint)
    if mode==0 and 0<=i-14<16:
        paste(im,cell(old,i-14),x,y,80,80)
        for j in range(3):
            a=j*2*pi/3
            d.line([(x+u*cos(a),y+.43*u*sin(a)) for u in [5,19]],'#389bba',1)
    if mode and age<0:
        size=(.2+.8*min(1,t/.25))*(8 if reduced else 12)
        if not reduced:
            for j in range(2):
                tail=[]
                for k in range(27):
                    q=k/26
                    px,py=point(t-q*.13)
                    off=cos(t*22+q*4+j*pi)
                    tail.append((px+off*(1+q*22) if t<.25 else px,py+(1-2*j)*size*.55+off*9))
                for k in range(1,27):d.line(tail[k-1:k+1],('#4287f4','#65dbff')[j],max(1,5-k//5))
        for scale,c in [(1.17,'#092045'),(1,'#55eeff'),(.83,'#0628a0'),(.58,'#1289e1'),(.37,'#ffffe9')]:
            r=size*scale
            d.ellipse((x-r,y-r,x+r,y+r),c)
        d.arc((x-size,y-size,x+size,y+size),204,292,'white',2)
    if mode and 0<=age<1.45:
        if age>=.1:
            paste(im,cell(runes,min(15,int((age-.1)*12))),x,y,95,43,.62 if reduced else 1)
        if age<.8:
            paste(im,cell(atlas,i-14),x,y,122 if reduced else 174,55 if reduced else 78,.56 if reduced else 1)
        if reduced and age<.18:
            r=7*(1-age/.21)
            d.ellipse((x-r,y-r,x+r,y+r),'#69cfff')
        if age<.1 and not reduced:
            r=13 if age==0 else 6
            d.ellipse((x-r,y-r,x+r,y+r),'#fdffea')
            d.ellipse((x-r*2,y-2,x+r*2,y+2),'#bbffff')
        if not reduced:
            for j in range(7):
                u=(age-j*.038)/.59
                if 0<=u<1:
                    px=x+cos(2.4*j)*(33+j*5)*u
                    py=y-(26+8*(j%4))*4*u*(1-u)+sin(2.4*j)*u*21
                    d.line((px,py,px-3*cos(2.4*j),py+6*(1-2*u)),'#ffbf57',2)
    light=glow(paint)
    im.paste(light,(0,0),light)
    d=ImageDraw.Draw(im)
    d.rectangle((0,0,W,23),'#0e1426')
    d.text((10,4),['OATH  /  ORIGINAL','ARGENT RIFT  /  FULL','ARGENT RIFT  /  REDUCED'][mode],font=font,fill='#dfe8f1')
    d.text((388,4),'%.2fs'%t,font=font,fill='#ffe5a4')
    return im
def grid(rows):
    im=Image.new('RGB',(W*len(rows[0]),H*len(rows)))
    for a,row in enumerate(rows):
        for b,p in enumerate(row): im.paste(p,(W*b,H*a))
    return im
write('review',grid([[frame(i,m) for m in [0,1,2]] for i in [9,14,18,25,32]]))
for mode,name in [(1,'compare'),(2,'reduced')]:
    seq=[grid([[frame(i,mode-1),frame(i,mode)]]) for i in range(46)]
    seq[0].save(name+'.gif',save_all=True,append_images=seq[1:],duration=50,loop=0)
