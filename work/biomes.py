from pathlib import Path
code=r'''
local verdant=false
local resetForest
local winterColors=setmetatable({},{__mode="k"})
local trees={["Blue spruce"]=true,["Wind pine"]=true,["Rime fir"]=true,["Layered fir"]=true}
local function blight(x,z)
    if z < -176 then return x > -112 end
    return z < 64
end
local turf={["Snowfield"]=true,["Snow silk"]=true,["Fir hollow"]=true,["Powder bank"]=true,
    Cornice=true,["Crest frost"]=true,["Snow cap"]=true,["Wind cornice"]=true}
local herbs={Holly=true,Bracken=true,["Winter heath"]=true,["Holly rime"]=true,["Ice reed"]=true}
local cliffs={["Rock shelf"]=true,Icefall=true,Scree=true,Basalt=true,["Moon schist"]=true,["Blue schist"]=true}
local tracks={["Settled snow"]=true,["Ribbon edge"]=true,["Snow ribbon"]=true,["Packed shoulder"]=true}
local function season(p)
    if not p:IsA("BasePart") or winterColors[p] then return end
    local n,q=p.Name,p.Position
    local dark=blight(q.X,q.Z)
    local t=.5+.5*math.sin(q.X*.73+q.Z*1.283)
    local c
    if trees[n] or n=="Larch mantle" or n=="Larch rime" then
        c=if dark then rgb(61,54,52) else rgb(53,164,64):Lerp(rgb(159,212,61),t)
    elseif n=="Moon snag" then c=rgb(75,66,69)
    elseif herbs[n] then
        c=if dark then rgb(116,71,127):Lerp(rgb(155,229,68),t^5) else rgb(103,207,48):Lerp(rgb(255,211,65),t^4)
    elseif tracks[n] then c=if dark then rgb(106,86,115) else rgb(190,154,97)
    elseif cliffs[n] then c=if dark then rgb(81,72,71) else rgb(170,178,122)
    elseif n=="Frozen pool" or n=="Lake glass" then c=if dark then rgb(33,104,83) else rgb(42,175,174)
    elseif n=="Moon shards" or n=="Frost bloom" then c=if dark then rgb(129,255,78) else rgb(255,193,67)
    elseif turf[n] or p.Material==M.Snow then
        if n=="Snow silk" then t=.5 end
        c=if dark then rgb(39,33,32):Lerp(rgb(72,61,56),t) else rgb(68,145,49):Lerp(rgb(137,189,69),t)
    end
    if c then
        winterColors[p]={p.Color,p.Material}
        p.Color=c
        if p.Material==M.Snow or n=="Snowfield" then p.Material=if dark then M.Slate else M.Grass end
    end
end
local function rupture(x,z,seed)
    if not verdant or not blight(x,z) then return end
    local dice=Random.new(seed)
    local function vein(a,b,w)
        local y1,y2=Surface.height(a.X,a.Z),Surface.height(b.X,b.Z)
        if not y1 or not y2 then return end
        a+=V(0,y1+.026,0)
        b+=V(0,y2+.026,0)
        local f=CFrame.lookAt((a+b)/2,b)
        local len=(b-a).Magnitude
        part("Fault",f,w*2.15,.039,len+.19,rgb(19,21,26),M.Slate)
        part("Soulfire",f+V(0,.021,0),w,.032,len+.11,rgb(166,255,9),M.Neon)
        local halo=part("Spill",f+V(0,.036,0),w*3.2,.012,len,rgb(94,255,0),M.Neon)
        halo.Transparency=.76
    end
    local p=V(x,0,z)
    local yaw=dice:NextNumber(-pi,pi)
    for j=1,5 do
        local t=yaw+dice:NextNumber(-.79,.79)
        local nextP=p+V(math.cos(t),0,math.sin(t))*dice:NextNumber(1.9,3.8)
        local w=.12+.32*math.sin(j*pi/6)
        vein(p,nextP,w)
        if j==2 or j==4 then
            local r=t+(if j==2 then 1.15 else -1.15)
            local tip=p+V(math.cos(r),0,math.sin(r))*2.34
            vein(p,tip,.18)
            vein(tip,tip+V(math.cos(r+.67),0,math.sin(r+.67))*1.83,.094)
        end
        p=nextP
    end
end
'''
api=r'''
function World.setBiome(enabled:boolean)
    if verdant==enabled then return end
    verdant=enabled
    if not resetForest then return end
    resetForest()
    if enabled then
        for _,p in root:GetDescendants() do season(p) end
    else
        for p,old in winterColors do
            if p.Parent then p.Color,p.Material=old[1],old[2] end
        end
        table.clear(winterColors)
    end
end

'''
def patch(data:bytes)->bytes:
    i=data.index(b'<![CDATA[',data.index(b'<string name="Name">World</string>'))+9
    j=data.index(b']]>',i)
    s=data[i:j].decode()
    def edit(a,b):
        nonlocal s
        assert s.count(a)==1,a
        s=s.replace(a,b)
    edit('local function disk(',code+'\nlocal function disk(')
    edit('    return Moon.put(Art,target,key,f,size,tint)', '''    if verdant and trees[key] then
        if blight(center.X,center.Z) and Art.has("Moon snag") then
            local pivot,unit=Art.bounds("Moon snag",CF(),V(1,1,1))
            local scale=box/unit
            return Art.put(target,"Moon snag",f+(center-f*(pivot*scale)),scale)
        end
        return Art.put(target,key,f,size)
    end
    return Moon.put(Art,target,key,f,size,tint)''')
    edit('if math.abs(v)<.58 and Pilot.', 'if not verdant and math.abs(v)<.58 and Pilot.')
    edit('local pending,elapsed={},1','''local pending,elapsed={},1
    resetForest=function()
        table.clear(pending)
        elapsed=1
        for _,chunk in chunks do
            if chunk.folder then chunk.folder:Destroy() chunk.folder=nil end
        end
        flakes:Clear()
        flakes.Speed=if verdant then NumberRange.new(.7,1.6) else NumberRange.new(5.6,7.8)
        flakes.Acceleration=if verdant then V(.46,.13,-.28) else V(.72,-.22,.25)
        flakes.EmissionDirection=if verdant then Enum.NormalId.Top else Enum.NormalId.Bottom
        flakes.LightEmission=if verdant then .83 else .11
        flakes.Color=ColorSequence.new(frost)
    end
    resetForest()''')
    edit('cloud.CFrame=CF(focus.X,27,focus.Z)','''cloud.CFrame=CF(focus.X,if verdant then .31 else 27,focus.Z)
            if verdant then
                flakes.Color=ColorSequence.new(if blight(focus.X,focus.Z) then rgb(133,255,61) else rgb(255,231,102))
            end''')
    edit('function World.build()',api+'function World.build()')
    edit('    root.Parent=workspace','''    local dice=Random.new(27293)
    for x=-368,368,24 do
        for z=-368,48,22 do
            local a,b=x+dice:NextNumber(-8,8),z+dice:NextNumber(-6,6)
            if blight(a,b) then detail(a,b,rupture,dice:NextInteger(1,9999999)) end
        end
    end
    if verdant then
        for _,p in root:GetDescendants() do season(p) end
    end
    root.DescendantAdded:Connect(function(p)
        if verdant then season(p) end
    end)
    root.Parent=workspace''')
    return data[:i]+s.encode()+data[j:]
if __name__=='__main__':
    d=patch(Path('work/biomes/World.luau').read_bytes())
    Path('work/biomes/test.luau').write_bytes(d.split(b'<![CDATA[')[1].split(b']]>')[0])

