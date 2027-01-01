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
const tests=String.raw`
S.RingApp=nil
for _,sizes in {{1512,750},{1280,720},{1024,680},{844,390},{390,844},{640,360},{640,300},{320,568}} do
 width,height=sizes[1],sizes[2]
 local gui=Instance.new("PlayerGui")
 local layer=Instance.new("ScreenGui");layer.Parent=gui
 local curtain,title,detail=Menu.loadingCurtain(layer)
 local tip=curtain:FindFirstChild("LoadingTip",true)
 local heading=tip:FindFirstChild("TipHeading")
 local note=tip:FindFirstChild("TipText")
 local rail=curtain:FindFirstChild("LoadingRail")
 local spark=rail:FindFirstChild("Activity")
 ok(heading.ZIndex>tip.ZIndex and note.ZIndex>tip.ZIndex,"tip visible in global order")
 ok(spark.ZIndex>rail.ZIndex,"activity light visible")
 ok(heading.Text~="" and note.Text~="","real tip populated")
 ok(not outside(heading,tip) and not outside(note,tip),"tip text stays inside")
 curtain:Destroy();layer:Destroy()
 print("PASS",width,height)
end
return n
`
const adjusted=setup.replace('local Color3={fromRGB=function(r,g,b) return {r=r,g=g,b=b} end,new=function(r,g,b)return {r=r*255,g=g*255,b=b*255}end}', 'local function rgb(r,g,b) local o={r=r,g=g,b=b};function o:Lerp(v,t)return rgb(r+(v.r-r)*t,g+(v.g-g)*t,b+(v.b-b)*t)end;return o end local Color3={fromRGB=rgb,new=function(r,g,b)return rgb(r*255,g*255,b*255)end}')
console.log('SOURCE ASSERTIONS',await vm.loadstring(adjusted+tests,"move guide",true)())
