from pathlib import Path
import re
folder=Path('towers/headless')
src=Path('DuelServer.luau').read_text()
src='''local Studio=true
local Drops={step=function() end}
local Access={allowed=function(_,code) return require("./HeroTiers").byCode[code]=="Free" end}
'''+src[src.index('local C=require'):]
src=re.sub(r'local Access=require.*','',src)
src=re.sub(r'require\((?:script.Parent.|S.)(\w+)\)',r'require("./\1")',src)
src=src.replace('require("./Engine")','require("./DuelEngine")')
src=src.replace('typeof(aim)=="Vector3"','typeof(aim)=="vector"').replace('aim.Unit:Dot(d.Unit)','vector.dot(vector.normalize(aim),vector.normalize(d))')
src=re.sub(r'(\([uv].pos-[uv].pos\)|[a-z]+)\.Magnitude',r'vector.magnitude(\1)',src)
src=re.sub(r'(\([uv].pos-[uv].pos\)|[a-z]+)\.Unit',r'vector.normalize(\1)',src)
(folder/'DuelServer.luau').write_text(src.replace('Vector3.new','vector.create'))
(folder/'DuelMap.luau').write_text(Path('DuelMap.luau').read_text().replace('Vector3.new','vector.create'))
s=(folder/'Engine.luau').read_text().replace('    function E.step()','    E.duelSwing=swing\n    function E.step()').replace('        Spells.step(E,.1)','        Spells.step(E,.1)\n        if E.heroDuel then E.heroDuel() return end')
(folder/'DuelEngine.luau').write_text(s)
f=folder/'DuelServer.luau'
f.write_text(f.read_text().replace('require("./HeroTiers").byCode[code]=="Free"', 'true'))
s=(folder/'duelrun.luau').read_text().replace('local a,b','for trial=1,25 do\nlocal a,b').replace('for _,o in latest[p].options do', 'for k=1,3 do local o=latest[p].options[(trial+k-2)%25+1]').replace('s:input(a,"swap",2)','s:input(a,"swap",2)').replace('for i=1,3200','for i=1,250').replace('local team=latest[p].teams','if i%40==0 then s:input(p,"swap",(i/40)%3+1) end\n  local team=latest[p].teams')
(folder/'duelall.luau').write_text(s+'\nend\n')
