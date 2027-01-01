-- One full-screen card picker per decision. The shared progression rules also
-- run on the server. Navigation never grants ownership or a clear.
local C = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local V = require(script.Parent.ArenaPanels)
local mid = Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local A = {}
local tips = {
    {"Step back when Ruin Blade starts spinning.","Jump over the frost trap before you rush in.","Tag out before your lead falls.",
        "Wait for the spin to end before you attack.","Save a dash for the captain’s pull."},
    {"Keep a jump in reserve.","Land on the upper platform to reset.","Dodge the wolves, then counter.",
        "Bait the storm on one side. Dash under the sleeping fox.","Stay near center. Dodge the spears before Vesper pulls you in."},
    {"Follow your teammates.","Take cover between shots.","Focus on the same enemy as your team.",
        "Use the high rails to break line of sight.","Dodge the hammer. Focus fire on Grave Marshal."},
    {"Walk onto a hero pad to join your army.","Use the bends for cover.","Defend both roads.",
        "Watch the side road behind the keep.","Follow your troops through the pass."},
}
function A.tip(mode,stage)
    return tips[mode][stage]
end
local function party(v,m,t,j)
    return v:link("loadout",{kind="campaign",mode=m,tier=t,stage=j})
end

function A.stageLink(v,m,t,j)
    if C.ready(v.s,m,t,j) then return party(v,m,t,j) end
    return v:link("battles",{mode=m,tier=t})
end

local function frame(v,m,tag,title,back,cols,rows)
    v:scene(m)
    v:head(tag,title,back,v.ctx.back,"Level "..C.level(v.s),v:link("level"))
    local w,h,g=v.w-2*v.pad,v.h-v.headH-v.pad,v.gap
    local panel=V.card(v.root,"CampaignCards",v.pad,v.headH,w,h)
    local pad=math.clamp(math.floor(v.pad*.72),6,16)
    local cw=(w-2*pad-(cols-1)*g)/cols
    local ch=(h-2*pad-(rows-1)*g)/rows
    return function(i)
        return panel,pad+(i-1)%cols*(cw+g),pad+math.floor((i-1)/cols)*(ch+g),cw,ch
    end
end

function A.map(v)
    local gen=frame(v,2,"CAMPAIGN","CHOOSE YOUR MODE","‹  Back",2,2)
    for m=1,C.routeCount do
        local name=C.modes[m]
        local parent,x,y,w,h=gen(m)
        local cleared=0
        for t=1,3 do cleared+=v.s.done[t][m] end
        local active=m==2
        local b=v:tile(parent,"Mode"..m,m,x,y,w,h,string.upper(name),
            if active then cleared.." / 15 battles cleared" else "COMING SOON",
            if not active then cleared.." / 15 previous clears retained" else nil,
            if active then v:link("difficulty",{mode=m}) else nil)
        if active and cleared==15 then b.Subtitle.TextColor3=V.mint end
        if not active then
            b.Interactable=false
            b.Selectable=false
            b.Forward.Visible=false
            b.Title.TextColor3=V.quiet
        end
    end
    local parent,x,y,w,h=gen(4)
    v:tile(parent,"Training",4,x,y,w,h,"TRAINING",
        "Practice with all "..#C.order.." heroes",nil,v:link("training"))
end

-- A different slice of the same arena spans each group of cards.
local function slice(tile,k,n,w,h)
    local art=tile:FindFirstChild("Illustration")
    if not art then return end
    local crop=math.clamp(math.floor(288*w/h+.5),math.floor(512/n),512)
    local x=math.floor((512-crop)*(k-1)/(n-1)+.5)
    art.ImageRectOffset=art.ImageRectOffset+Vector2.new(x,0)
    art.ImageRectSize=Vector2.new(crop,288)
end
local function chip(parent,label,x,y,w,h,ink,body)
    local p=V.box(parent,"Status",x,y,w,h,V.ink,math.floor(h*.33),.08)
    V.stroke(p,ink,1,.14)
    V.text(p,"StatusText",label,3,1,w-6,h-2,body,ink,mid,true)
    return p
end
local function inactive(b)
    local art=b:FindFirstChild("Illustration")
    if art then art.ImageColor3=rgb(124,137,165) end
    b.Forward.Text=""
    b.Title.TextColor3=V.quiet
end

function A.difficulty(v)
    local m=v.p.mode
    local rows=if v.portrait then 3 else 1
    local gen=frame(v,m,string.upper(C.modes[m]),"CHOOSE DIFFICULTY","‹  Back",3/rows,rows)
    local accent={V.mint,V.gold,V.red}
    for t,name in C.tiers do
        local parent,x,y,w,h=gen(t)
        local cleared=v.s.done[t][m]
        local open=C.tierOpen(v.s,m,t) or cleared>0
        local subtitle=if open then cleared.." / 5 battles cleared" else "Beat "..C.tiers[t-1].." first"
        local b=v:tile(parent,"Tier"..t,m,x,y,w,h,string.upper(name),subtitle,nil,
            if open then v:link("battles",{mode=m,tier=t}) else nil)
        slice(b,t,3,w,h)
        local tone=if open then accent[t] else V.quiet
        local pad=math.clamp(h*.062,7,18)
        local mark=math.clamp(h*.083,18,34)
        if h>81 then
            local state=if not open then "LOCKED" elseif cleared==5 then "CLEARED" else "OPEN"
            chip(b,state,pad,pad,math.min(w-2*pad,mark*3.5),mark,tone,v.small)
        end
        if open then
            b.Subtitle.TextColor3=if cleared==5 then V.mint else V.paper
            if h>110 and w>145 then
                for j=1,t do
                    local dia=math.clamp(mark*.36,6,13)
                    local gem=V.box(b,"Rank"..j,w-pad-dia-(j-1)*dia*1.95,pad+mark*.34,dia,dia,tone,2)
                    V.stroke(gem,V.ink,1.5)
                    gem.Rotation=45
                end
            end
        else inactive(b) end
    end
end

local function battleCard(v,m,t,j,layout,wide)
    local parent,x,y,w,h=layout(j)
    local code=C.foes[m][j]
    local clear=v.s.done[t][m]>=j
    local open=C.ready(v.s,m,t,j)
    local boss=j==5 and m~=4
    local color=if not open then V.quiet elseif boss then V.gold elseif clear then V.mint else V.cyan
    local b=v:hit(parent,"Battle"..j,x,y,w,h,if open then party(v,m,t,j) else nil)
    local surface=V.box(b,"Card",0,0,w,h,V.plate,10)
    local art=v:art(surface,m,10)
    if not wide then slice(surface,j,5,w,h) end
    if art and not open then art.ImageColor3=rgb(119,129,154) end
    V.backdrop(surface,w,h,.83,.002,10)
    local rim=V.stroke(surface,if open and (boss or not clear) then color else V.line,
        if open and (boss or not clear) then 2 else 1,.05)
    if open then V.hover(b,rim,V.gold) end
    local label=if boss then "BOSS  5" else "BATTLE  "..j
    local status=if clear then "Cleared" elseif open then "Ready" elseif not C.tierOpen(v.s,m,t) then "Beat "..C.tiers[t-1] else "Win battle "..(j-1)
    local map=string.upper(C.battleName(m,j))
    if wide then
        local sz=math.min(h-12,w*.194,104)
        local x0=sz+16
        local right=math.min(114,w*.275)
        local avail=w-x0-right-13
        v:portraitAt(surface,code,7,(h-sz)/2,sz,color)
        V.text(surface,"Stage",label,x0,3,avail,h*.25,v.small,color,nil,true)
        V.title(surface,"Arena",map,x0,h*.27,avail,h*.37,v.body+4)
        V.text(surface,"Rival",if m==4 then "5 vs 5" else C.names[code],x0,h*.64,avail,h*.29,v.body,V.paper)
        chip(surface,status,w-right-8,(h-25)/2,right,25,color,v.small)
        return
    end
    local gap=math.clamp(h*.026,3,12)
    local badge=math.clamp(h*.102,17,32)
    local top=math.clamp(h*.066,5,24)
    local main=math.clamp(h*.109,17,44)
    local sub=math.clamp(h*.09,15,34)
    local footer=math.clamp(h*.098,17,32)
    local bw=math.min(w-12,math.max(79,badge*3.7))
    chip(surface,label,(w-bw)/2,top,bw,badge,if boss then V.gold else V.cream,v.small)
    local endY=h-gap-footer
    local nameY=endY-sub-gap
    local titleY=nameY-main
    local bottom=titleY-gap
    local start=top+badge+gap
    local size=math.floor(math.min(w*.75,(bottom-start)*.83,165))
    if size>=22 then
        local face=v:portraitAt(surface,code,(w-size)/2,(start+bottom-size)/2,size,color)
        local host=face:FindFirstChild("Face_"..code)
        if not open and host and host:FindFirstChild("Portrait") then host.Portrait.ImageColor3=rgb(162,170,193) end
    end
    V.title(surface,"Arena",map,5,titleY,w-10,main,math.min(v.display*.63,w*.12),nil,mid)
    V.text(surface,"Rival",if m==4 then "5 vs 5" else C.names[code],4,nameY,w-8,sub,v.body,V.paper,mid)
    V.text(surface,"Availability",if open then status.."   ›" else status,4,endY,w-8,footer,v.small+1,color,mid,true)
end

function A.battles(v)
    local m,t=v.p.mode,v.p.tier
    local wide=v.portrait or (v.w<570 and v.h>390)
    local gen=frame(v,m,string.upper(C.modes[m].."   /   "..C.tiers[t]),"CHOOSE A BATTLE",
        "‹  Difficulty",if wide then 1 else 5,if wide then 5 else 1)
    for j=1,5 do battleCard(v,m,t,j,gen,wide) end
end
return A
