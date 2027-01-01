import fs from 'node:fs';
const {LuauState}=await import(process.env.LUAU_WEB_MODULE || 'luau-web')
const src=k=>fs.readFileSync((k==='ArenaShell'?'base/':'../kit/exact/')+k+'.luau','utf8');
const patched=fs.readFileSync('ArenaShell.luau','utf8')
const vm=await LuauState.createAsync({print:(...items)=>{if(items[0]==="PASS")console.log(...items)}})
vm.loadstring(patched,'ArenaShell',true)
console.log("ArenaShell Luau compile PASS")
const wrap=s=>'(function()\n'+s+'\nend)()'
const [cfg,kits,terrains,motion,stage,ui,guide,arenaExit]=["ArenaConfig","RingKits","RingTerrains","RingMotion","RingStage","SeriesUI","CombatGuide","ArenaExit"].map(k=>wrap(src(k)))
const shell=wrap(patched)
const keys='local portraitKey='+src("ArenaArt").split('local portraitKey=')[1].split('local Embedded=')[0]
const dimensions=Object.fromEntries(Array.from(src("ArenaArt").matchAll(/\["([^"]+)"\]=\{(\d+),(\d+),"/g),m=>[m[1],Number(m[2])*Number(m[3])*4]))
const dimLua="{"+Object.entries(dimensions).map(([k,v])=>"["+JSON.stringify(k)+"]="+v).join(",")+"}"
const bindings=JSON.parse(fs.readFileSync("../kit/m6-art-binding-audit.json","utf8")).runtime_attributes
const idLua="{"+Object.entries(bindings).map(([k,v])=>"["+JSON.stringify(k.slice(10).replaceAll("_","-"))+"]="+JSON.stringify("rbxassetid://"+v)).join(",")+"}"
const harness=fs.readFileSync("../kit/qa/verify-m5.mjs","utf8")
const built=harness.slice(harness.indexOf('const setup='),harness.indexOf('local function dump')).replace(/local Leave=[\s\S]*?S.RingApp=RingApp/,'S.RingApp=Instance.new("Folder")')
const values={cfg,kits,terrains,motion,stage,ui,keys,dimLua,idLua,guide,arenaExit,shell}
const setup=String.raw`local NumberSequence= {new=function(...)return {...} end} local NumberSequenceKeypoint=NumberSequence
`+built.slice(built.indexOf('String.raw`')+11).replace(/`\+(\w+)\+String\.raw`/g,(_,name)=>values[name]).replace("local Instance={}","function Node:GetAttributeChangedSignal(key) return self:GetPropertyChangedSignal(key) end\nlocal Instance={}")
const tests=String.raw`S.RingMechanics=${wrap(src('RingMechanics'))}
rep.RingCommon.RingEngine=${wrap(fs.readFileSync('../r6/source/RingEngine.luau','utf8'))}
S.RingApp=nil
function Input:GetPropertyChangedSignal(key) return sig() end
local all=state(5,150)
for _,code in C.order do all.owned[code]=true end
for _,sizes in {{1512,750},{1280,720},{1024,680},{844,390},{390,844},{640,360},{640,300},{320,568}} do
 width,height=sizes[1],sizes[2]
 local gui=Instance.new("PlayerGui")
 local m=Menu.new(gui,{FireServer=function() error("move book must not send") end})
 m.lobby={}
 m.ctx.state=state(0,0)
 local locked
 for _,code in C.order do if not m.ctx.state.owned[code] then locked=code break end end
 if locked then ok(m:openMoves(locked)==nil,"locked access") end
 m.ctx.state=all
 local heroes=if width==1512 or width==390 then C.order else table.clone(C.starters)
 for _,code in heroes do
  local watched=0
  local book=m:openMoves(code,{watch=function(value) ok(value==code,"real Watch hero"); watched+=1 end})
  ok(book and book.root.Name=="MoveBook","opened")
  local expected={"NEUTRAL","SIDE","UP","DOWN",nil,"RECOVERY"}
  for d,device in {"KEYBOARD","GAMEPAD","TOUCH"} do
   local tab=book.root:FindFirstChild("MoveDevice"..d,true)
   ok(tab and not outside(tab,book.root),"in-bounds device tab")
   tab.Activated:Fire()
   ok(book.device==device,"device tab selection")
   for _,key in pairs(expected) do ok(book.root:FindFirstChild("Featured_"..key,true),"family "..key) end
   ok(book.root:FindFirstChild("Featured_SPECIAL",true) or book.root:FindFirstChild("Featured_CHARGE",true),"actual active skill or charge")
   local guide=book.root:FindFirstChild("FeaturedMoveRows",true)
   ok(guide and #guide:GetChildren()==6,"exactly six authored families")
   for _,card in guide:GetChildren() do
    for _,o in card:GetDescendants() do
     if o:IsA("TextLabel") and not o.Name:find("Label") then ok(o.AbsoluteSize.X>0 and o.AbsoluteSize.Y>0,"readable layout "..o.Name.." "..width) end
    end
   end
   local allButton=book.root:FindFirstChild("FullMoveList",true)
   ok(allButton and not outside(allButton,book.root),"accessible detailed book")
   allButton.Activated:Fire()
   ok(book.full,"full view")
   local actual=Menu.moveRows(code,device)
   for i,row in actual do ok(book.root:FindFirstChild("Move"..i.."_"..row.key,true),"preserve real move "..row.key) end
   local back=book.root:FindFirstChild("CloseMoveList",true)
   ok(back and back:GetAttribute("ReturnsToQuickGuide"),"full returns to quick")
   back.Activated:Fire()
   ok(not book.full and book.root:FindFirstChild("FeaturedMoveRows",true),"return to quick")
  end
  local watch=book.root:FindFirstChild("WatchMoves",true)
  ok(watch and not outside(watch,book.root),"watch button")
  watch.Activated:Fire()
  ok(watched==1 and book.closed and not m.movesOverlay,"watch action once")
 end
 m:destroy()
 print("PASS",width,height)
end
return n
`
const adjusted=setup.replace('local Color3={fromRGB=function(r,g,b) return {r=r,g=g,b=b} end,new=function(r,g,b)return {r=r*255,g=g*255,b=b*255}end}', 'local function rgb(r,g,b) local o={r=r,g=g,b=b};function o:Lerp(v,t)return rgb(r+(v.r-r)*t,g+(v.g-g)*t,b+(v.b-b)*t)end;return o end local Color3={fromRGB=rgb,new=function(r,g,b)return rgb(r*255,g*255,b*255)end}')
console.log('SOURCE ASSERTIONS',await vm.loadstring(adjusted+tests,"move guide",true)())
