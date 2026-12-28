from pathlib import Path
import subprocess
s=next(Path('live').rglob('DuelClient.luau')).read_text()
layout=s[s.index('    local function layout()'):s.index('    buttons.mobileUpdate=function')]
q=Path('tests/duel/safe.luau')
q.write_text("""
local function px(x,y) return {x,y} end
local UDim2={new=function(a,x,b,y)return {x,y,a,b} end}
local base,attackKey,jump,view,motion,leave={},{},{},{},{},{}
local reserves={{},{}}
local buttons={guard={},step={},status={},board={},hints={},bag={}}
local screen={}
"""+layout+"""
for _,dim in {{440,320},{568,320},{750,369},{984,748},{1158,676},{844,320}} do
 local W,H=dim[1],dim[2]
 screen.AbsoluteSize={X=W,Y=H}
 layout()
 local rects={}
 local function add(name,x,y,w,h)
  assert(w>=44 and h>=44 and x>=0 and y>=0 and x+w<=W and y+h<=H,name)
  for other,r in rects do
   assert(x>=r[1]+r[3] or x+w<=r[1] or y>=r[2]+r[4] or y+h<=r[2],name.." overlaps "..other)
  end
  rects[name]={x,y,w,h}
 end
 for key,v in {move=base,attack=attackKey,jump=jump,guard=buttons.guard,dash=buttons.step,view=view,motion=motion,leave=leave,bag=buttons.bag,status=buttons.status,tag1=reserves[1],tag2=reserves[2]} do
  local p,d=v.Position,v.Size
  add(key,p[1]+(p[3] or 0)*W-(key=="status" and d[1]/2 or 0),p[2]+(p[4] or 0)*H,d[1],d[2])
 end
 add("loot",W/2-90,H-148,140,44)
 for i=0,5 do for j=0,1 do add("kit"..i..j,W/2-220+115+i*46,H-98+j*48,44,44) end end
 add("team",W/2-220+392,H-98,46,92)
 print("PASS Luau layout bounds and 26 disjoint targets",W,H)
end
""")
try:subprocess.run(['node','tests/duel/run.mjs',str(q)],check=True)
finally:q.unlink()
