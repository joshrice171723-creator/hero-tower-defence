import hashlib,zipfile,re
from pathlib import Path
p=Path('outputs')
data=(p/'Hero Tower Defence v03.33.rbxlx').read_bytes()
with zipfile.ZipFile(p/'update.zip') as z:
 for k in z.namelist():
  if k=='sha':continue
  m=re.search(rb'<string name="Name">'+k.encode()+rb'</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]>',data,re.S)
  data=data[:m.start(1)]+z.read(k)+data[m.end(1):]
 data=data.replace(b'v03.33',b'v03.37')
 assert hashlib.sha256(data).hexdigest()==z.read('sha').decode()
 print('Cloud SHA256 matches')
 (p/'Hero Tower Defence v03.37.rbxlx').write_bytes(data)



