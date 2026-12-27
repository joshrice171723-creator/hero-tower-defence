import teamplay as t,re,shutil
from pathlib import Path
p=Path('work/teamtest')
p.mkdir(exist_ok=True)
(p/'src').mkdir(exist_ok=True)
t.patch(next(Path('outputs').glob('*03.33.rbxlx')).read_bytes())
for f in Path('work/towers/headless').glob('*.luau'):
    if f.name[0].isupper():shutil.copy(f,p)
for n,fn in [('DuelServer',t.server),('DuelClient',t.client),('DuelDrops',t.drops),('DuelMap',str),('Engine',str)]:
    s=fn(Path('work/release/'+n+'.luau').read_text(encoding='utf8'))
    (p/'src'/(n+'.luau')).write_text(s,encoding='utf8')
    if n=='DuelClient':continue
    s=re.sub(r'local S=game.*','',s)
    s=re.sub(r'local Studio=.*','local Studio=true',s)
    s=re.sub(r'local Access=require.*','local Access={allowed=function(_,code) return Tiers.byCode[code]=="Free" end}',s)
    s=re.sub(r'require\((?:script.Parent.|S.|game.ReplicatedStorage.Shared.)(\w+)\)',r'require("./\1")',s)
    s=s.replace('Vector3.new','vector.create').replace('Vector3.yAxis','vector.create(0,1,0)').replace('typeof(aim)=="Vector3"','typeof(aim)=="vector"').replace('aim.Unit:Dot(d.Unit)','vector.dot(vector.normalize(aim),vector.normalize(d))')
    s=s.replace('Random.new()','{NextInteger=function(_,a) return a end,NextNumber=function(_,a) return a end}')
    s=re.sub(r'(\([a-zA-Z.]+-[a-zA-Z.]+\)|[a-zA-Z.]+)\.Magnitude',r'vector.magnitude(\1)',s)
    s=re.sub(r'(\([a-zA-Z.]+-[a-zA-Z.]+\)|[a-zA-Z.]+)\.Unit\b',r'vector.normalize(\1)',s)
    s=s.replace('    return server','    server.targetFor=targetFor server.players=players\n    return server')
    (p/(n+'.luau')).write_text(s,encoding='utf8')

