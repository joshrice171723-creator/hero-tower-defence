import re,subprocess,base64,json,tarfile
from pathlib import Path
from PIL import Image
p=Path('StarterPlayer/StarterPlayerScripts')
out=Path('art');out.mkdir(exist_ok=True)
data=[]
cat=Path('ReplicatedStorage/Shared/Catalog.luau').read_text()
names={}
for l in cat.splitlines():
 k=re.match(r'\s*(?:\["(\w+)"\]|(\w+))\s*=\s*\{',l)
 n=re.search(r'\bname\s*=\s*"([^"]+)"',l)
 if k and n:names[k[1] or k[2]]=n[1]
def add(group,key,w,h,encoded):
 b=subprocess.check_output(['zstd','-dc'],input=base64.b64decode(encoded))
 im=Image.frombytes('RGBA',(int(w),int(h)),b)
 file=f'{len(data):03}.png'
 im.save(out/file,compress_level=2)
 name=names.get(key,key)
 data.append([group,key,name,file,int(w),int(h)])
for k,d,b in re.findall(r'\["(\w+)"\]=\{(\d+),"([^"]+)"',(p/'PortraitData.luau').read_text()):
 add('Portraits',k,d,d,b)
for f in sorted((p/'ShopArt').glob('*.luau')):
 m=re.search(r'\{(\d+),(\d+),"([^"]+)"',f.read_text())
 if m:add('Shop',f.stem,*m.groups())
add('HUD','Crown',512,464,(p/'CrownArt.luau').read_text().split('"')[1])
(out/'catalog.js').write_text('window.assets='+json.dumps(data))
print(len(data),len(names),data[:2])
with tarfile.open('../gallery.tar','w') as t:t.add(out)
