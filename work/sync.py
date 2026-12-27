from pathlib import Path
import json,sys,hashlib,xml.etree.ElementTree as ET,subprocess,os
root=Path(__file__).resolve().parents[1]
os.chdir(root)
src=Path('live')
src.mkdir(exist_ok=True)
manifest=src/'baseline.json'
old=json.loads(manifest.read_text()) if manifest.exists() else {}
files={}
def visit(item,path):
 c=item.get('class')
 name=item.findtext('Properties/string[@name="Name"]')
 assert name and '/' not in name and '\\' not in name and name not in ['.','..']
 path=path/name
 obj={'$className':c,'$ignoreUnknownInstances':True}
 if c=='Workspace':
  obj['$properties']={'StreamingEnabled':False,'Gravity':196.2}
 if c.endswith('Script'):
  f=str(path).replace('\\','/')+{'Script':'.server','LocalScript':'.client','ModuleScript':''}[c]+'.luau'
  assert f not in files
  files[f]=item.findtext('Properties/string[@name="Source"]').encode()
  obj={'$path':f,'$ignoreUnknownInstances':True}
 for child in item.findall('Item'):
  n,d=visit(child,path)
  assert n not in obj
  obj[n]=d
 return name,obj
tree=dict([visit(i,Path('src')) for i in ET.parse(sys.argv[1]).findall('Item')])
tree['$className']='DataModel'
files['default.project.json']=json.dumps(dict(name='Hero Tower Defence',tree=tree),indent=1).encode()
sha=lambda b:hashlib.sha256(b).hexdigest()
new={k:sha(v) for k,v in files.items()}
assert not set(old)-set(new),'Review removed files first'
changes=[]
for k,v in files.items():
 p=src/k
 if p.exists():
  current=sha(p.read_bytes())
  if current==new[k]:continue
  if current!=old.get(k):raise RuntimeError('Local edit: '+k)
 changes.append(k)
for k in changes:
 p=src/k
 p.parent.mkdir(exist_ok=True,parents=True)
 tmp=p.with_suffix('.tmp')
 tmp.write_bytes(files[k])
 tmp.replace(p)
out=Path('outputs')/('Checked '+Path(sys.argv[1]).stem+'.rbxlx')
subprocess.run(['work/rojo/rojo.exe','build','live','-o',str(out)],check=True)
def sources(file):
 return sorted((i.get('class'),i.findtext('Properties/string[@name="Name"]'),next(x.text for x in i.find('Properties') if x.get('name')=='Source')) for i in ET.parse(file).iter('Item') if i.get('class').endswith('Script'))
assert sources(out)==sources(sys.argv[1]),'Rojo round trip failed'
manifest.write_text(json.dumps(new,indent=1))
print(len(files)-1,'scripts verified;',len(changes),'files updated')

