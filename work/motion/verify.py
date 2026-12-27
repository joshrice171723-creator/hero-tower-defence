from pathlib import Path
import re,sys
sys.path.insert(0,'work')
import movement
P=Path('work/motion')
d=next(Path('outputs').glob('*v03.31.rbxlx')).read_bytes()
new=movement.patch(d)
def extract(data):
    i=data.index(b'local WolfBinder=require',data.index(b'>UnitMotion</string>'))
    return data[i:data.index(b'return Motion',i)+13]
s=extract(new)
assert new.replace(s,extract(d))==d
(P/'new.luau').write_bytes(s)
roster=re.findall(r'(\w{4})=\{"\w+","(\w+)"',d[d.index(b'local dress = {'):].split(b'-- Fixed looks')[0].decode())
assert len(roster)==50,len(roster)
src=s.decode()
test='''local function F(x,y,z) return y end
local Motion={}
local clamp,abs,tau=math.clamp,math.abs,math.pi*2
local function attack() end
local roster={'''+','.join('{"%s","%s"}'%r for r in roster)+'''}
'''+src[src.index('local function ease('):src.index('-- Query after pose')]+src[src.index('local function foot('):src.index('-- Free roster.')]+'''
local mt={__mul=function(x,y) return y end}
local function root(x) return setmetatable({Position=vector.create(x,0,0),Rotation=0},mt) end
for _,entry in roster do
 for _,fps in {30,60,120} do
  for _,speed in {6,18} do
   local a={code=entry[1],style=entry[2],wasHero=true,weight=0,hip=2,stride=7,cycle=0,turnStart=0,turn=0,travelTime=0,now=root(0),motionActive=true,runTarget=if speed==6 then 0 else 1}
   local low,high=0,0
   for t=1,fps*3 do
    a.to=root(speed*t/fps)
    local y=Motion.advance(a,t/fps)
    assert(y>=0 and y<.19 and math.abs(a.left)<1.1 and math.abs(a.right)<1.1)
    low=math.min(low,a.stepLift)
    high=math.max(high,a.stepLift)
   end
   assert(low<-.1 and high>.1)
   if speed==18 then assert(a.runBlend>.99 and high>.28) else assert(a.runBlend==0 and high<.14) end
   Motion.advance(a,3.2)
   assert(a.weight==0 and a.stepLift==0 and a.left==0 and a.right==0)
  end
 end
end
print(#roster,"roster profiles x 3 fps x walk/run + stop passed")
'''
(P/'verify.luau').write_text(test)
