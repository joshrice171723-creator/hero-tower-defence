import io,json,subprocess,base64,zlib,math
import numpy as np
from PIL import Image,ImageDraw,ImageFilter
from scipy.ndimage import gaussian_filter
from pathlib import Path
def emit(k,v):
    file={"FBX":"Oath.fbx","slash":"slash.gif","impact":"impact.gif","swatches":"swatches.jpg"}.get(k,k+".png")
    Path(file).write_bytes(v)
def save(k,im,fmt="PNG",**opts):
    data=io.BytesIO()
    im.save(data,fmt,**opts)
    emit(k,data.getvalue())
rig=Path("rig.py").read_text()
run=subprocess.check_output(['blender','-b','-t','2','--factory-startup','--python-expr',rig])
raw={x.split(b':')[0]:base64.b64decode(x.split(b':')[1]) for x in run.splitlines() if x.startswith((b'POSE:',b'FBX:'))}
emit('FBX',raw[b'FBX'])
frames,faces,colors=json.loads(zlib.decompress(raw[b'POSE']))
colors=np.array([list(bytes.fromhex(c)) for c in colors])
def norm(a):return a/np.maximum(1e-8,np.linalg.norm(a,axis=-1,keepdims=True))
eye=norm(np.array([-1,-.35,.32]))
right=norm(np.cross([0,0,1],eye))
proj=np.stack([right,-np.cross(eye,right),eye],axis=1)
def project(v):return (np.array(v)-[0,-.7,2.85])@proj*79+[288,260,0]
def scene(n):
    im=Image.new('RGB',(576,520),'#141b30')
    d=ImageDraw.Draw(im)
    def xy(v):return tuple(project(v)[:2])
    for a in range(-7,8):
        for t in range(2):
            d.line([xy((a,j,0) if t else (j,a,0)) for j in [-7,7]],'#293552',2)
    d.ellipse((158,433,401,475),fill='#0d1323')
    if 11<=n<=19:
        for j in range(max(9,n-5),n):
            q=[xy(frames[k][1][1]) for k in [j,j+1]]
            d.line(q,'#3cdedd',2+(j-n+5)*2)
    vertices=project(frames[n][0])
    for indices,i in sorted(faces,key=lambda face:vertices[face[0],2].mean()):
        pts=vertices[indices]
        normal=norm(np.cross(pts[1]-pts[0],pts[2]-pts[0]))
        if normal[2]>=0:continue
        strength=.56+.65*max(0,normal@[.4,.72,-.55])+.36*abs(normal[0])**8
        d.polygon([tuple(p[:2]) for p in pts],tuple(np.clip(colors[i]*strength,0,255).astype(int)))
    return im.resize((288,260),Image.Resampling.LANCZOS)
seq=[scene(n) for n in range(31)]
def strip(images):
    w,h=images[0].size
    pic=Image.new('RGB',(len(images)*w,h))
    for i,m in enumerate(images):pic.paste(m,(i*w,0))
    return pic
save("poses",strip([seq[i] for i in [0,7,13,16]]))
save("slash",seq[0],"GIF",save_all=True,append_images=seq[1:-1],duration=[30,30,40]*10,loop=0)

# Argent rift. Original RGBA bake, individual rectangular cells with clear borders.
rng=np.random.default_rng(238)
shards=rng.uniform(size=(36,4))
atlas=Image.new("RGBA",(1024,1024))
flash=[]
for i in range(16):
    t=i/15
    u=max(0,(t-.18)/.82)
    core=Image.new('RGB',(512,512))
    d=ImageDraw.Draw(core)
    def point(angle,r):
        return (256+math.cos(angle)*r,256+math.sin(angle)*r)
    def spear(a,r,length,w,c):
        d.polygon([point(a,r+length),point(a+w,r),point(a-.04,r-length*.38),point(a-w,r)],c)
    if i<3:
        for a in np.arange(6)*math.pi/3+t*3:
            spear(a,145-700*t,38,.041,'#44bbff')
    else:
        radius=26+175*u**.44
        for j in range(3):
            a=j*math.tau/3+u*1.7
            for k in range(2):
                line=[point(a+p*1.84,radius*(.98-.43*p**2)+k*8) for p in np.linspace(0,1,65)]
                d.line(line,['#328bff','#94fffb'][k],int(10-7*u) if k==0 else 3)
            spear(a,radius,27,.065,'#fff5b8')
        for j,(a,b,c,e) in enumerate(shards):
            a=a*math.tau+u*(.1+b*.45)
            r=(55+142*c)*min(1,.17+u**.48)
            spear(a,r,(4+e**3*41)*(1-u),.035+e*.04,['#3acfff','#fff2aa','#76feff'][j%3])
    for j in range(8):
        angle=j*math.pi/4+.15
        spear(angle,9,((185 if j%2==0 else 73)*math.exp(-u*6) if i>=3 else 15+i*12),.55,'#fcffff')
    rgb=np.asarray(core)*1.+np.asarray(core.filter(ImageFilter.GaussianBlur(7)))*1.34+np.asarray(core.filter(ImageFilter.GaussianBlur(24)))*1.13
    alpha=np.max(rgb,axis=2)/255
    rgba=np.dstack([rgb/np.maximum(alpha[:,:,None],1),255*np.minimum(1,alpha)*(1-u**2.7)*min(1,(i+1)/3)])
    cell=Image.fromarray(np.clip(rgba,0,255).astype('uint8')).resize((244,244),Image.Resampling.LANCZOS)
    atlas.paste(cell,(i%4*256+6,i//4*256+6))
    frame=Image.new('RGB',(256,256),'#11162b')
    frame.paste(cell,(6,6),cell)
    flash.append(frame)
save('master',atlas)
save('atlas',atlas.resize((512,512),Image.Resampling.LANCZOS))
save('impact',flash[0],"GIF",save_all=True,append_images=flash[1:],duration=[50]*15+[450],loop=0)
save('stages',strip([flash[j] for j in [1,3,6,11]]))
# Periodic stone and warm metal maps, OpenGL tangent normals
N=256
y,x=np.mgrid[:N,:N]/N
def noise(size):
    a=gaussian_filter(rng.normal(size=(N,N)),size,mode='wrap')
    return a/a.std()
def arr(a):return np.clip(255*a,0,255).astype('uint8')
def mask(a):return np.clip(a,0,1)
pairs=[]
for metal in [False,True]:
    grit=noise(.62)
    grain=noise(3)
    clouds=noise(11)
    if metal:
        edge=np.minimum(abs(x-.5),abs(y-.5))
        rivet=np.hypot(abs(x-.5)-.12,abs(y-.5)-.12)
        height=.064*mask(edge*28)+.047*mask((.043-rivet)*70)+.00048*grain+.00016*grit
        wear=mask((.065-edge)*13+.19*grain+.2*clouds+mask((.05-rivet)*120))
        cut=mask((abs(noise(1.3))-.0)*-12+1)*mask(grit+.35)
        height-=.0012*cut
        color=np.array([.53,.29,.117])+(.36*wear+.021*grit+.034*clouds+.12*cut)[:,:,None]
        rough=mask(.54-.32*wear+.067*grain)
        metallic=mask(.93-.54*mask(-clouds-.93))
        name='bronze'
    else:
        X=(x*2+.5*np.floor(y*4))%1
        Y=y*4%1
        border=np.minimum(np.minimum(X,1-X)*2,np.minimum(Y,1-Y))+.009*grain+.004*grit
        chisel=abs(abs(X-.5)*2+abs(Y-.5)-.29)
        height=.042*mask(border*10)-.017*mask((.05-chisel)*33)+.0011*grain+.00034*grit
        color=np.array([.42,.47,.56])+(.029*grain+.021*grit+.047*clouds-.25*mask(1-border*15)-.13*mask((.04-chisel)*45))[:,:,None]
        rough=mask(.75+.08*grain)
        metallic=np.zeros_like(x)
        name='slate'
    def diff(k):return (np.roll(height,-1,k)-np.roll(height,1,k))*46
    normal=norm(np.dstack([-diff(1),diff(0),np.ones_like(x)]))
    for key,data in [('Color',color),('Normal',normal*.5+.5),('Metalness',metallic),('Roughness',rough)]:
        save(name+key,Image.fromarray(arr(data)))
    def light(n,c,r,m):
        L=norm(np.array([-.54,.63,.54]))
        H=norm(L+[0,0,1])
        F=.04*(1-m[:,:,None])+c**2.2*m[:,:,None]
        spec=mask(n@H)**(2/np.maximum(.08,r)**2)
        radiance=c**2.2*(.32+.93*mask(n@L)[:,:,None])*(1-.56*m[:,:,None])+F*spec[:,:,None]*2.2
        return Image.fromarray(arr(radiance**(1/2.2)))
    pairs.append(strip([light(np.broadcast_to([0,0,1],normal.shape),color.mean((0,1))+normal*0,rough*0+.6,metallic*0+int(metal)),light(normal,mask(color),rough,metallic)]))
sheet=Image.new('RGB',(512,512))
for i,p in enumerate(pairs):sheet.paste(p,(0,i*256))
save('swatches',sheet,'JPEG',quality=93)
