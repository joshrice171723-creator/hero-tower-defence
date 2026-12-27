"""Extract the same 5-column RGBA sheets used by HeroGallery."""
from pathlib import Path
import base64,subprocess,re,json
from PIL import Image
src=Path('live/src/StarterPlayer/StarterPlayerScripts')
out=Path('design/premium')
out.mkdir(parents=True,exist_ok=True)
tiles={}
for side in ['Sun','Moon']:
 for tier,count in [('Pass',10),('Legendary',5)]:
  module='Premium'+side+tier
  ids,blob=re.search(r'return\s*\{"([^"]+)","([^"]+)"',(src/(module+'.luau')).read_text()).groups()
  ids=ids.split(',')
  assert len(ids)==count
  raw=subprocess.check_output(['zstd','-dc'],input=base64.b64decode(blob))
  assert len(raw)==count*160*160*4
  sheet=Image.frombytes('RGBA',(800,160*(count//5)),raw)
  for i,key in enumerate(ids):
   assert key not in tiles and key.isalnum()
   x,y=i%5*160,i//5*160
   file=out/(key+'.png')
   sheet.crop((x,y,x+160,y+160)).save(file)
   sheet.paste(Image.open(file),(x,y))
   tiles[key]=module
  assert sheet.tobytes()==raw
(out/'sources.json').write_text(json.dumps(tiles,indent=2))
print(len(tiles),'tiles verified byte for byte')
