from pathlib import Path
import io,json,base64,subprocess,zlib,hashlib
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter,distance_transform_edt
def run(code,payload=b''):
    out=subprocess.run(['blender','-b','-t','8','--factory-startup','--python-exit-code','1','--python-expr',code],input=payload,stdout=subprocess.PIPE,stderr=subprocess.PIPE)
    if out.returncode: raise RuntimeError(out.stdout[-850:])
    return {l.split(b':')[0].decode():base64.b64decode(l.split(b':')[1]) for l in out.stdout.splitlines() if l.startswith((b'FIELD:',b'FBX:',b'RENDER:',b'DATA:'))}
def write(file,data):
    print(file,len(data),hashlib.sha256(data).hexdigest(),hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest())
    Path(file).write_bytes(data)
def save(file,im,fmt="PNG"):
    f=io.BytesIO()
    im.save(f,fmt,quality=95)
    write(file,f.getvalue())
def sat(x):return np.clip(x,0,1)
def unit(x):return x/np.maximum(np.linalg.norm(x,axis=-1,keepdims=True),1e-8)
def mix(a,b,t):return np.array(a)+(np.array(b)-np.array(a))*t[...,None]
channels=['Color','Normal','Roughness','Metalness']
field=np.frombuffer(zlib.decompress(run(Path("fields.py").read_text())['FIELD']),np.uint8).reshape(512,512,3)
a,b,c=(field.astype(float).transpose(2,0,1)-127)/28
y,x=np.mgrid[:512,:512]
u,v=x%256,y%256
index=x//256+2*(y//256)
edge=np.minimum.reduce([u,v,255-u,255-v])
def ornament(armor):
    im=Image.new('L',(512,512))
    d=ImageDraw.Draw(im)
    for j in range(4):
        X,Y=256*(j%2),256*(j//2)
        def line(points,w=4):
            for k in [-1,1]:
                d.line([(X+128+k*i,Y+h) for i,h in points],255,width=w,joint='curve')
        if armor and j==0:
            for k in range(3):
                line([(13,149+k*15),(36,107+k*23),(77-k*6,92+k*24),(103,42+k*29),(66,78+k*25),(32,87+k*22),(4,136+k*14)],6)
            line([(0,35),(23,80),(0,124)],6)
            line([(0,62),(8,81),(0,101)],6)
            line([(0,117),(0,214),(18,179)],5)
            line([(105,139),(70,187),(0,225)],4)
        elif armor and j==1:
            for k in range(3):
                line([(0,199-38*k),(57,141-34*k),(97,129-32*k)],9)
            line([(0,123),(0,37),(21,66),(0,95)],5)
        elif armor:
            for i in range(-90,110,45):
                d.line([(X+128+i,Y+125),(X+150+i,Y+66),(X+173+i,Y+125),(X+150+i,Y+184),(X+128+i,Y+125)],255,5)
        elif j==0:
            line([(0,24),(85,127),(0,230),(0,175),(40,127),(0,76),(0,24)],11)
            line([(0,97),(20,127),(0,157)],7)
        elif j==1:
            for k in range(2):
                line([(80-k*27,33),(80-k*27,223)],8)
            line([(0,54),(31,125),(0,202),(0,54)],6)
        elif j==2:
            for k in [-1,1]:
                d.line([(X+30+i*49,Y+127+k*(-1)**i*53) for i in range(5)],255,12)
        else:
            line([(87,42),(87,211)],7)
    return np.array(im)>0
def surface(armor):
    etched=ornament(armor)
    dist=distance_transform_edt(~etched)-distance_transform_edt(etched)
    if armor:
        band=(index==3)|(edge<19)|((edge>23)&(edge<27))
        gilt=band|etched
        near=distance_transform_edt(~gilt)-distance_transform_edt(gilt)
        groove=np.exp(-((near-2)/1.4)**2)
        wear=sat((12-edge)*.4+.26*b+.15*c)*sat(.55+a*.6)
        line=sat(1-abs(near)*.4)
        steel=mix([.061,.097,.17],[.22,.32,.47],sat(.38+a*.05+.02*b))
        gold=mix([.52,.268,.073],[1,.81,.45],sat(.55+.07*a+.034*b+.35*line))
        color=mix(steel,gold,sat(.5-near*.42))
        color=mix(color,[1,.87,.64],wear*.62)
        color*=1-.48*groove[...,None]
        rough=.38-.12*gilt+.019*b+.017*c-.076*wear+.14*groove
        metal=.87+.11*gilt-.33*groove
        h=1.42*sat(.5-near/5)-.48*groove+.023*c+.09*b
    else:
        fracture=sat((1.16-b)*.56)*sat((25-edge+6*a)/17)
        cut=sat(.5-(dist+.42*c+.52*b)/5)
        chips=sat((b+.65*c-1.4)*1.6)*(fracture+.22)
        pale=sat(.55+.12*a+.044*b+.032*c+.16*(index==2)-.14*(index==3))
        color=mix([.26,.27,.31],[.79,.72,.58],pale)
        stain=sat((v-125)/120+.27*a+.14*b-.21)
        color=mix(color,[.21,.245,.18],stain*.54)
        color*=1-(.49*cut+.29*fracture+.22*chips)[...,None]
        color+=.088*np.exp(-((dist-4)/2.7)**2)[...,None]
        rough=.76+.06*b+.03*c+.09*cut
        metal=np.zeros_like(x)
        h=-4.1*cut-2*chips-2.2*fracture+.33*a+.15*b+.066*c
    dy,dx=np.gradient(gaussian_filter(h,.62))
    n=unit(np.dstack([-dx,dy,np.ones_like(dx)]))
    # Extend the boundary into each tile gutter.
    q=(y//256*256+np.clip(v,8,247),x//256*256+np.clip(u,8,247))
    result=[np.round(sat(t[q])*255).astype(np.uint8) for t in [color,n*.5+.5,rough,metal]]
    decoded=result[1].astype(float)/127.5-1
    assert np.max(abs(np.linalg.norm(decoded,axis=2)-1))<.008 and np.min(decoded[:,:,2])>0
    assert result[2].std()>1 and (np.min(result[3])>0 if armor else not result[3].any())
    return result

for armor in [True,False]:
    name="Aegis" if armor else "Lintel"
    old="bronze" if armor else "slate"
    baseline=[np.array(Image.open('../'+old+k+'.png')) for k in channels]
    maps=surface(armor)
    for ch,val in zip(channels,maps):save(name+ch+".png",Image.fromarray(val))
    payload=json.dumps([armor,[[base64.b64encode(zlib.compress(val.tobytes())).decode() for val in arr] for arr in [baseline,maps]]]).encode()
    obj=run(Path("model.py").read_text(),payload)
    print(name,obj["DATA"])
    write(name+".fbx",obj['FBX'])
    pixels=np.frombuffer(zlib.decompress(obj['RENDER']),np.uint8).reshape(512,1024,3)
    im=Image.fromarray(pixels)
    save(name+"Pair.jpg",im,'JPEG')
    save(name+"Distance.png",im.resize((256,128),Image.Resampling.LANCZOS))
