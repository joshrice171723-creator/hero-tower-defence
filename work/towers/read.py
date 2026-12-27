import re,sys
from pathlib import Path
def read(p):
    x=Path(p).read_bytes()
    pattern=rb'<string name="Name">([^<]+)</string>\s*<string name="Source"><!\[CDATA\[(.*?)\]\]></string>'
    a={k.decode():v.decode() for k,v in re.findall(pattern,x,re.S)}
    return a
old,new=map(read,sys.argv[1:])
for k,v in new.items():
    if any(s in v for s in ['Layout.placed','Layout.sites','3536','-3978','-4490','4048','-2720','-2112','3776','roadside','x=3776']) and len(v)<400000:
        print(k,len(v))
        Path("work/towers/"+k+".luau").write_text(v,encoding='utf8')
        if k in old:Path("work/towers/old_"+k+".luau").write_text(old[k],encoding='utf8')
def units(s):
    return re.findall(r'\{"(\w+)",([0-9]+),([-0-9.]+),([-0-9.]+),([^,]+),"(\w+)"\}',s)
u,w=units(old['Layout']),units(new['Layout'])
print(len(u),len(w))
for i,(a,b) in enumerate(zip(u,w)):
    if a!=b:print(i,a[0],a[1],a[2:4],b[:4])
