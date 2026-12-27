import subprocess as sp,base64,json,pathlib
for i in [1,2]:
 p=pathlib.Path(f'stall{i}.json')
 chunks=[]
 for c in json.loads(p.read_text()):
  raw=sp.check_output(['zstd','-dc'],input=base64.b64decode(c))
  comp=sp.check_output(['zstd','-q','--no-check','--stream-size='+str(len(raw)),'-c'],input=raw)
  assert sp.check_output(['zstd','-dc'],input=comp)==raw
  chunks.append(base64.b64encode(comp).decode())
 p.write_text(json.dumps(chunks))
