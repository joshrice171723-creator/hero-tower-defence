from pathlib import Path
from PIL import Image,ImageDraw
import json,csv,hashlib,numpy as np
from collections import Counter
root=Path('arena-production-art')
out=Path('m6-final-arenas/roblox-upload-ready')
out.mkdir(exist_ok=True)
def sha(p):return hashlib.sha256(p.read_bytes()).hexdigest()
def export(im,p,maximum=1024):
 im=im.convert('RGB');im.thumbnail((maximum,maximum),Image.Resampling.LANCZOS)
 im.save(p,format='PNG',optimize=True)
 return list(im.size)
def compound_material(im,rects,rid):
 # Contact-sheet reviewed role order: cap, face, alternate/trim, base.
 # The dark cooled-stone strip is used instead of painted lava on the playable
 # surfaces in the volcanic and forge regions.
 selected=[0,1,2 if rid in (11,12) else 3]
 sizes=[24,108,28]
 tile=Image.new('RGB',(1024,sum(sizes)))
 y=0
 for i,h in zip(selected,sizes):
  r=rects[i]
  crop=im.crop((r['x'],r['y'],r['x']+r['w'],r['y']+r['h'])).convert('RGB')
  tile.paste(crop.resize((1024,h),Image.Resampling.LANCZOS),(0,y));y+=h
 # Blend only the outer 20 texels toward a shared seam. Keep original interior
 # illustration unchanged and make the wrapping boundary equal on both sides.
 a=np.asarray(tile,dtype=np.float32).copy()
 n=20
 left,right=a[:,:n,:].copy(),a[:,-n:,:][:,::-1,:].copy()
 average=(left+right)/2
 for i in range(n):
  weight=.5+.5*np.cos(np.pi*i/(n-1))
  a[:,i,:]=left[:,i,:]*(1-weight)+average[:,i,:]*weight
  a[:,-1-i,:]=right[:,i,:]*(1-weight)+average[:,i,:]*weight
 a=np.uint8(np.clip(np.rint(a),0,255))
 assert np.array_equal(a[:,0,:],a[:,-1,:])
 return Image.fromarray(a,'RGB')
rows=[];anchors={}
for manifest in sorted(root.glob('*/manifest.json')):
 data=json.loads(manifest.read_text());rid=data['region_id'];anchors[rid]=data.get('geography_anchor_proposals_on_new_image',[])
 for asset in data['assets']:
  role=asset['role'];src=manifest.parent/asset['file']
  if not src.is_file():raise FileNotFoundError(src)
  assert sha(src)==asset['sha256'],src
  image=Image.open(src)
  stage=asset.get('stage_id')
  if role=='region_overview':
   key=f'region_map_{rid:02d}'
  elif role=='terrain_material_master':
   key=f'region_material_{rid:02d}'
   image=compound_material(image,asset['source_strip_rectangles_approx_pixels'],rid)
  elif stage is not None:
   key=f'region_stage_{stage:02d}'
  else:continue
  dst=out/(key+'.png')
  dim=export(image,dst)
  rows.append(dict(region=rid,stage_id=stage or '',role=role,source=asset['file'],file=dst.name,roblox_attribute='MenuImage_'+key,width=dim[0],height=dim[1],bytes=dst.stat().st_size,sha256=sha(dst),asset_id='',status='UPLOAD PERMISSION PENDING'))
assert len(set(r['file'] for r in rows))==len(rows)
with (out/'UPLOAD-MANIFEST.csv').open('w',newline='') as stream:
 w=csv.DictWriter(stream,fieldnames=list(rows[0]));w.writeheader();w.writerows(rows)
(out/'REGION-ANCHORS.json').write_text(json.dumps(anchors,indent=2))
counts=Counter(r['role'] for r in rows)
(out/'READ-ME.txt').write_text('Prepared Roblox-ready PNGs. Each file is an optimized copy of the reviewed source master, not a new painting. Terrain materials are precomposed top / face / lower trim tiles with horizontally matched boundary pixels. Exact original masters are retained in Library. Upload assets only in the intended Roblox experience after upload-directory permission is granted, then bind each returned asset ID to the matching Shared attribute in UPLOAD-MANIFEST.csv. Verify actual moderation, native load and texture seams before approving. Region anchor positions are visual proposals, not yet validated in native UI. Stage 71 uses an intentionally vertical backdrop. No asset IDs have been invented.\n')
print(len(rows),dict(counts),sum(r['bytes'] for r in rows))
