local Routes=require(game:GetService("ReplicatedStorage").Shared.AtlasRoutes)
local RingStage=require(game:GetService("ReplicatedStorage").RingCommon.RingStage)
-- The server commits a receipt before opening this screen. Never mutate credit
-- while navigating away, replaying a fight or viewing a previous unlock.
local C = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local V = require(script.Parent.ArenaPanels)
local Campaign = require(script.Parent.ArenaCampaign)
local center = Enum.TextXAlignment.Center
local right = Enum.TextXAlignment.Right
local A = {}

local function rewards(s,n)
    -- A purchase is immediately usable. Skip it in the "next" suggestion.
    local last,nextCode
    for _,code in C.order do
        local need=C.levels[code]
        if need<=n then last=code
        elseif not s.owned[code] then nextCode=code break end
    end
    return last,nextCode
end
local function heroCard(v,p,name,code,tag,x,y,w,h,bright)
    local link=if code then v:link("hero",{code=code}) else v:link("shop")
    local b=v:hit(p,name,x,y,w,h,link)
    local slot=V.box(b,"Card",0,0,w,h,V.slate,9)
    V.hover(b,V.stroke(slot,if bright then V.gold else V.line,1.25,.17),V.cyan)
    if w<174 and h>=50 then
        local icon=math.min(h*.47,w*.31)
        if code then v:portraitAt(slot,code,5,5,icon,if bright then V.gold else V.line) end
        local left=if code then 9+icon else 4
        V.text(slot,"Flag",tag,left,4,w-left-4,icon,v.small,if bright then V.gold else V.cyan,center,true,true)
        V.text(slot,"Name",if code then C.names[code] else "All heroes owned",4,icon+5,w-8,h-icon-8,v.body,V.paper,center,true,true)
        return
    end
    local size=math.min(h-10,w*.32,75)
    local left=math.min(v.gap,8)
    if code then
        v:portraitAt(slot,code,left,(h-size)/2,size,if bright then V.gold else V.line)
        left+=size+math.min(v.gap,8)
    end
    local area=w-left-6
    V.text(slot,"Flag",tag,left,h*.07,area,h*.37,v.small,if bright then V.gold else V.cyan,nil,true)
    V.text(slot,"Name",if code then C.names[code] else "All heroes owned",left,h*.43,area,h*.45,v.body+2,V.paper,nil,true)
end
local function showcase(v,p,x,y,w,h,unlocks)
    local last,nextCode=rewards(v.s,C.level(v.s))
    local fresh=unlocks and unlocks[1]
    local left=if fresh then "UNLOCKED" elseif C.levels[last]==0 then "STARTER" else "LEVEL "..C.levels[last]
    local rightTag=if nextCode then "NEXT   ·   LV "..C.levels[nextCode] else "COMPLETE"
    local gap=v.gap
    local half=(w-gap)/2
    heroCard(v,p,"Latest",fresh or last,left,x,y,half,h,true)
    heroCard(v,p,"Next",nextCode,rightTag,x+half+gap,y,half,h,false)
end
local function source(v,parent,x,y,w,h,name,n,total,color,link)
    local b=v:hit(parent,"Track"..total,x,y,w,h,link)
    local plate=V.box(b,"Source",0,0,w,h,V.slate,8)
    local rim=V.stroke(plate,V.line,1,.36)
    if link then V.hover(b,rim,V.cyan) else b.Interactable=false end
    V.text(plate,"Label",name,10,1,w*.59,h-12,v.body,V.paper,nil,true)
    V.text(plate,"Amount",n.." / "..total..(if link then "  ›" else ""),w*.61,1,w*.39-10,h-12,v.body,color,right,true)
    V.meter(plate,10,h-11,w-20,5,n,total,color)
end
function A.level(v)
    local s,w,h,d,g=v.s,v.w,v.h,v.pad,v.gap
    local n=C.level(s)
    local campaign,pvp,mastery=C.smashProgress(s)
    local legacy=C.legacyLevel(s)
    local previous=legacy>C.smashLevel(s)
    local limit=150
    local versus=C.unlocked(s,2) and s.rated~=false
    v:scene(2)
    v:head("COMBAT LEVEL   /   "..n.." OF "..limit,string.upper(C.title(n)),"‹  Plaza",v.ctx.close,"Heroes",v:link("shop"))
    local pw=w-2*d
    local ph=math.min(h-v.headH-d,math.max(213,h*(if v.portrait then .80 else .635)))
    local panel=V.card(v.root,"Progress",d,h-ph-d,pw,ph)
    local iw,ih=pw-2*d,ph-2*d
    local col=if v.portrait then iw else (iw-g*2)*.49
    local ht=if v.portrait then math.min(ih*.438,ih-3*44-4*g) else ih
    local tx=if v.portrait then d else d+col+g*2
    local ty=if v.portrait then d+ht+g*2 else d
    local badge=math.min(col*.226,ht*.40,110)
    local medal=V.box(panel,"Rank",d,d,badge,badge,V.ink,100)
    V.stroke(medal,V.gold,2.6)
    V.title(medal,"Level",tostring(n),1,0,badge-2,badge,badge*.46,V.cream,center)
    local x=d+badge+2*g
    local leftWidth=col-badge-2*g
    local milestone=if n>=limit then "Celestial achieved" else (limit-n).." levels to Celestial"
    V.text(panel,"Goal",milestone,x,d,leftWidth,badge*.5,v.body+2,V.cream,nil,true)
    V.meter(panel,x,d+badge*.52,leftWidth,6,n,limit)
    V.text(panel,"Roster",if previous then "Legacy level "..legacy.." retained" else "3 starters   ·   1 hero every 3 levels",x,d+badge*.57,leftWidth,badge*.43,v.small,V.quiet)
    local heroH=math.min(91,ht-badge-g)
    showcase(v,panel,d,d+ht-heroH,col,heroH)
    local lineW=pw-d-tx
    local lineH=(ph-ty-d-2*g)/3
    source(v,panel,tx,ty,lineW,lineH,"Smash Campaign (+3/clear)",campaign,15,V.cyan,v:link("difficulty",{mode=2}))
    source(v,panel,tx,ty+lineH+g,lineW,lineH,if versus then "Smash ranked (+5/100 XP)" else "Smash ranked · Locked",pvp,20,V.mint,v:link("pvp"))
    source(v,panel,tx,ty+(lineH+g)*2,lineW,lineH,"Full Smash mastery bonus",mastery,5,V.gold,nil)
end
local function resultActions(v,r,m)
    local rematch=r.rematch and v:action("rematch",{id=r.rematch})
    if m~=2 and r.kind~="cup" then
        return {{"Play Smash",v:link("difficulty",{mode=2})},{"Training",v:link("training")},
            {"Combat level",v:link("level")}}
    end
    if r.kind=="campaign" then
        local t,j=r.tier,r.stage
        local battles=v:link("battles",{mode=m,tier=t})
        local modes=v:link("map")
        local replay=rematch or Campaign.stageLink(v,m,t,j)
        if not r.win or r.inactive then
            return {{"Retry",replay},{"Battles",battles},{"Modes",modes}}
        end
        if j<5 and C.ready(v.s,m,t,j+1) then
            return {{"Next battle",Campaign.stageLink(v,m,t,j+1)},{"Battles",battles},
                if rematch then {"Rematch",rematch} else {"Modes",modes}}
        elseif j==5 and t<3 and C.tierOpen(v.s,m,t+1) then
            return {{"Play "..C.tiers[t+1],v:link("battles",{mode=m,tier=t+1})},{"Battles",battles},
                if rematch then {"Rematch",rematch} else {"Modes",modes}}
        end
        return {{"Modes",modes},{"Battles",battles},{"Play again",replay}}
    elseif r.kind=="cup" then
        if v.s.cup.complete then
            return {{"Standings",v:link("cup",{view="standings"})},{"Circuit",v:link("cup")},{"Rewards",v:link("cup",{view="rules"})}}
        end
        return {{"Circuit history",v:link("cup")},{"Standings",v:link("cup",{view="standings"})},{"Rules",v:link("cup",{view="rules"})}}
    elseif r.kind=="training" then
        if m==2 then
            local choose=v:link("trainingFighter",{mode=2,stage=r.ringStage or 1,
                code=r.trainingHero,vesperVariant=r.vesperVariant})
            return {{if rematch then "Rematch" else "Train again",rematch or choose},
                {"Choose hero",choose},{"Campaign",v:link("difficulty",{mode=2})}}
        end
        return {{"Train again",v:link("trainingFighter",{mode=m,code=r.trainingHero})},
            {"Training modes",v:link("training")},{"Campaign",v:link("map")}}
    end
    if r.kind=="practice" then
        return {{if rematch then "Practice again" else "Choose map",rematch or v:link("smashPractice")},
            {"Training",v:link("training")},{"Campaign",v:link("difficulty",{mode=2})}}
    elseif rematch and r.kind=="pvp" then
        return {{"Find rival",rematch},{"Lineup",v:link("mode",{mode=m})},{"Play",v:link("play")}}
    end
    return {{if r.kind=="practice" then "Rated lineup" else "Play again",v:link("mode",{mode=m})},
        {"Switch mode",v:link("pvp")},
        if C.level(v.s)>=100 and v.s.rated~=false then {"Tournament",v:link("cup")}
        else {"Combat level",v:link("level")}}
end
local function resultCopy(v,r,m)
    local level=C.level(v.s)
    local victory=if r.draw then "DRAW" elseif r.win then "VICTORY" else "DEFEAT"
    local name=string.upper(C.modes[m])
    if r.celestial then return "COMBAT LEVEL   /   150","CELESTIAL","You reached the highest combat level." end
    local gained=if r.before and r.level then math.max(0,r.level-r.before) else 0
    local levelCopy=if gained>0 then "+"..gained.." combat levels   ·   Level "..level else "First clear recorded   ·   Level "..level
    if r.kind=="campaign" then
        local place=C.tiers[r.tier].."   /   "..name.."   /   "..C.battleName(m,r.stage)
        if r.inactive then return place,"NO STAGE CREDIT",r.reason end
        if r.campaignClear then
            return "ALL 15 SMASH STAGES CLEARED","CAMPAIGN COMPLETE!",levelCopy
        elseif r.unlocked then
            local bossTitle=if r.tierClear then "ALL 5 SMASH EASY STAGES CLEARED" else "VICTORY   /   EASY BOSS"
            return bossTitle,"PvP UNLOCKED!",C.modes[m].."   ·   "..levelCopy
        elseif r.tierClear then
            return "5 OF 5 SMASH STAGES CLEARED",string.upper(C.tiers[r.tier]).." COMPLETE!",levelCopy
        elseif r.fresh and r.newHeroes and r.newHeroes[1] then
            return place,"HERO UNLOCKED!",C.names[r.newHeroes[1]].."   ·   Level "..level.."   ·   Available in Smash"
        elseif r.fresh and r.stage==5 then
            return place,"ROUTE COMPLETE!",levelCopy
        elseif r.fresh then
            local j=r.stage+1
            local nextName=if C.ready(v.s,m,r.tier,j) then C.battleName(m,j).." opened" else "First clear"
            return place,"VICTORY",nextName.."   ·   "..levelCopy
        end
        if not r.win and m==4 then
            return place,"BASE LOST",Campaign.tip(m,r.stage)
        end
        return place,if r.win then "REPLAY COMPLETE" else "TRY AGAIN",r.reason or Campaign.tip(m,r.stage)
    elseif r.kind=="cup" then
        local count=r.round or m
        return "ROUND 0"..count.."   /   "..name,victory,r.reason or ("+"..(r.points or 0).." pts   ·   "..v.s.cup.points.." / 3 this week")
    elseif r.kind=="training" or r.kind=="practice" then
        if r.lesson then
            return "UNRANKED   /   "..name,"PRACTICE COMPLETE","Jump • Recover • Launch rivals off the edge. No XP earned."
        end
        local stage=r.ringStage and RingStage.names[r.ringStage]
        return "UNRANKED   /   "..(stage or name),"PRACTICE COMPLETE",r.reason or "Practice does not grant XP."
    end
    local arena=Routes.name(C,m,r.map or 1)
    local earned=if r.level and r.before and r.level>r.before then "   ·   Combat level "..r.level else ""
    local credit="+"..(r.xp or 0).." XP   ·   Mode level "..math.floor(v.s.xp[m]/100).." / 20"..earned
    return name.."   /   "..(arena or "PvP"),victory,r.reason or credit
end
-- The medal shows 5/5 for the finished road. Other modes keep their own locks.
local function crest(v,area,m)
    local space=area-v.headH
    if space<32 then return end
    local size=math.clamp(math.floor(space*.69),23,95)
    local y=v.headH+space*.5
    local x=v.w*.5
    local group=V.box(v.root,"RouteCrest",x,y,1,1)
    local n=size*.14
    for _,side in {-1,1} do
        for r=1,3 do
            local length=size*(1.3-.22*r)
            local start=if side==1 then size*.32 else -size*.32-length
            local feather=V.box(group,"Feather",start,(r-2)*n*1.38-n*.5,length,n,Color3.new(1,1,1),4)
            V.grad(feather,V.cream,V.gold)
            V.stroke(feather,Color3.fromRGB(131,66,13),1,.1)
            feather.Rotation=-side*13
        end
    end
    local coin=V.box(group,"Medallion",-size*.5,-size*.5,size,size,Color3.new(1,1,1),100)
    V.grad(coin,V.accents[m]:Lerp(V.ink,.38),V.ink)
    V.stroke(coin,V.gold,math.clamp(size*.06,1.5,4))
    V.title(coin,"Clears","5/5",1,0,size-2,size,size*.39,V.cream,center)
    local scale=Instance.new("UIScale")
    scale.Scale=.64
    scale.Parent=group
    game:GetService("TweenService"):Create(scale,TweenInfo.new(.34,Enum.EasingStyle.Back,Enum.EasingDirection.Out),{Scale=1}):Play()
end
function A.result(v)
    local r=v.p
    local m=r.mode or 1
    local w,h,d,g,t=v.w,v.h,v.pad,v.gap,v.tap
    local level=C.level(v.s)
    local tag,title,copy=resultCopy(v,r,m)
    v:scene(m)
    local ph=math.min(h-v.headH-d,math.max(172,h*(if v.portrait then .66 else .49)))
    if r.unlocked or r.fresh or (r.newHeroes and #r.newHeroes>0) then
        V.burst(v.root,w,math.min(h,(h-ph-d+v.headH)*1.25))
    end
    if r.unlocked then crest(v,h-ph-d,m) end
    v:head(tag,title,"‹  Plaza",v.ctx.close,"Level "..level,v:link("level"))
    local pw=w-2*d
    local panel=V.card(v.root,"MatchReceipt",d,h-ph-d,pw,ph)
    local inner=pw-2*d
    local bottom=ph-d-(if v.portrait then 2*t+g else t)
    local heroH=math.min(91,(bottom-d-g)*.56)
    local lineH=bottom-heroH-d-g
    local progress=r.kind=="pvp" and not r.reason
    V.text(panel,"Credit",copy,d,d-2,inner,lineH-(if progress then 7 else 1),v.body+5,if r.unlocked then V.gold else V.cream,center,true,v.portrait)
    if progress then
        local xp=v.s.xp[m]
        V.meter(panel,d,d+lineH-7,inner,5,if xp==2000 or xp>0 and xp%100==0 then 100 else xp%100,100,V.cyan)
    end
    showcase(v,panel,d,bottom-g-heroH,inner,heroH,r.newHeroes)
    local buttons=resultActions(v,r,m)
    local mw=if v.portrait then inner else inner*.394
    local aux=(if v.portrait then inner-g else inner-mw-2*g)/2
    local pos=if v.portrait then d else d+mw+g
    local at=if v.portrait then bottom+t+g else bottom
    v:button(panel,"Continue",buttons[1][1],d,bottom,mw,t,buttons[1][2],"gold")
    v:button(panel,"Alternate",buttons[2][1],pos,at,aux,t,buttons[2][2])
    v:button(panel,"Explore",buttons[3][1],pos+aux+g,at,aux,t,buttons[3][2])
end
return A
