-- One ground-anchored readout per priority field. All icons are local
-- strokes, so their shapes survive missing fonts and subdued team colors.
local book=require(game:GetService("ReplicatedStorage").Shared.SpellBook)
local Legend={}
local rgb=Color3.fromRGB
local styles={
    shield={rgb(43,153,249),{{2,4,9,1},{9,1,16,4},{2,4,3,12},{16,4,15,12},{3,12,9,17},{15,12,9,17}}},
    sword={rgb(255,120,47),{{3,16,15,3},{7,10,13,2},{9,12,16,5},{3,8,11,16}}},
    swift={rgb(254,183,18),{{11,1,4,10},{4,10,13,8},{13,8,6,17}}},
    heal={rgb(34,211,130),{{9,2,9,16,4},{2,9,16,9,4}}},
    mana={rgb(110,132,255),{{9,1,3,10},{3,10,9,17},{9,17,15,10},{15,10,9,1}}},
    reflect={rgb(44,197,177),{{2,6,14,6},{14,6,14,14},{14,14,7,14},{2,6,7,1},{2,6,7,11}}},
    ranged={rgb(248,121,98),{{2,16,16,2},{8,2,16,2},{16,2,16,10},{2,11,7,16}}},
    drain={rgb(249,77,138),{{2,8,9,16},{9,16,16,8},{2,8,5,3},{5,3,9,6},{9,6,13,3},{13,3,16,8}}},
    bonus={rgb(34,194,196),{{2,9,9,2},{9,2,16,9},{16,9,9,16},{9,16,2,9}}},
}
local order={"Aoar","AHad","ACac","Aakb","AEar","AOae","AUau","AHab","AUav","AEah","horn","thorns","leech"}
local function pct(v) return string.format("%g%%",v*100) end
local function describe(id,l)
    -- Item coefficients are the actual Economy.pulseAuras, attack
    -- reflection and melee leech rules, which have no SpellBook row.
    if id=="horn" then return "shield","+1 armor" end
    if id=="thorns" then return "reflect","10% melee reflect" end
    if id=="leech" then return "drain","20% melee leech" end
    local r=book[id].stats[l]
    if not r then return end
    if id=="AHad" then return "shield","+"..r.a.." armor" end
    if id=="ACac" or id=="Aakb" then return "sword","+"..pct(r.a).." damage" end
    if id=="AEar" then return "ranged","+"..pct(r.a).." ranged damage" end
    if id=="AOae" then return "swift","+"..pct(r.b).." attack speed  +"..pct(r.a).." move" end
    if id=="AUau" then return "heal","+"..r.b.." HP/s  +"..pct(r.a).." move" end
    if id=="AHab" then return "mana","+"..r.a.." mana/s" end
    if id=="AUav" then return "drain",pct(r.a).." melee lifesteal" end
    if id=="AEah" then return "reflect",pct(r.a).." melee reflect" end
    if id=="Aoar" then return "heal","+"..pct(r.a).." max HP/s" end
end
function Legend.same(a,b)
    if a==b then return true end
    if not a or not b then return false end
    for _,id in order do if a[id]~=b[id] then return false end end
    return true
end
-- Build the rows once per changed source. Combine multi-effect spells on
-- one line. The numbers describe the source, not stacking or final stats.
function Legend.read(tags)
    local rows={}
    if tags then
        for _,id in order do
            if not tags[id] then continue end
            local icon,text=describe(id,tags[id])
            if icon then table.insert(rows,{icon,text}) end
        end
    end
    if #rows==0 then rows[1]={"bonus","Ally bonus"} end
    return rows,styles[rows[1][1]][1]
end
local function ink(root,shape,color)
    for i,line in shape do
        local bar=root[i]
        if not bar then
            bar=Instance.new("Frame")
            bar.AnchorPoint=Vector2.new(.5,.5)
            bar.BorderSizePixel=0
            bar.Parent=root.frame
            root[i]=bar
        end
        local x,y,a,b=unpack(line)
        bar.Size=UDim2.fromOffset(math.sqrt((x-a)^2+(y-b)^2)+1,line[5] or 2)
        bar.Position=UDim2.fromOffset(1+(x+a)*.5,1+(y+b)*.5)
        bar.Rotation=math.deg(math.atan2(b-y,a-x))
        bar.BackgroundColor3=color
        bar.Visible=true
    end
    for i=#shape+1,#root do root[i].Visible=false end
end
-- No world text or hit target. One small medallion per distinct effect
-- family, capped at three. Reuse stroke objects across source changes.
function Legend.fit(j)
    local board=j.board
    if not board then
        board=Instance.new("BillboardGui")
        board.Name="Aura sigils"
        board.AlwaysOnTop=false
        board.LightInfluence=0
        board.Active=false
        board.Adornee=j.p
        board.Parent=j.p
        j.board,j.labels=board,{}
    end
    local seen={}
    local n=0
    for _,row in j.rows do
        local key=row[1]
        if seen[key] then continue end
        seen[key]=true
        n+=1
        local holder=j.labels[n]
        if not holder then
            local frame=Instance.new("Frame")
            frame.BackgroundColor3=rgb(15,34,53)
            frame.BackgroundTransparency=.26
            frame.BorderSizePixel=0
            frame.Size=UDim2.fromOffset(20,20)
            frame.Position=UDim2.fromOffset(22*(n-1),0)
            frame.Parent=board
            local corner=Instance.new("UICorner")
            corner.CornerRadius=UDim.new(.5,0)
            corner.Parent=frame
            holder={frame=frame}
            j.labels[n]=holder
        end
        holder.frame.Name=key
        local style=styles[key]
        ink(holder,style[2],style[1])
        holder.frame.Visible=true
        if n==3 then break end
    end
    for i=n+1,#j.labels do j.labels[i].frame.Visible=false end
    j.width=n*22-2
    board.Size=UDim2.fromOffset(j.width,20)
end
return Legend
