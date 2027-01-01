local Routes=require(game:GetService("ReplicatedStorage").Shared.AtlasRoutes)
local RingStage=require(game:GetService("ReplicatedStorage").RingCommon.RingStage)
-- These screens only propose actions. The server selects the field, supplies
-- both lineups and confirms queue membership, credit and cancellation.
local C = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local V = require(script.Parent.ArenaPanels)
local Campaign = require(script.Parent.ArenaCampaign)
local center = Enum.TextXAlignment.Center
local rgb = Color3.fromRGB
local M = {}
local formats = {"1v1   ·   TAG TEAM", "1v1   ·   THREE STOCKS", "4v4   ·   TEAM FIGHT"}
local objectives = {
    "Tag between three heroes. Knock out the rival trio.",
    "Launch your rival off the stage three times.",
    "Join three teammates. Reach 25 knockouts or lead at time.",
}
local titles = {"YOUR TRIO","YOUR TRIO","YOUR TEAM"}
local names={"HERO DUEL","SMASH","TEAM SLAYER"}

local function formatClock(seconds)
    return string.format("%d:%02d",math.floor(seconds/60),seconds%60)
end
local function modeLink(v,m)
    return v:link("mode",{mode=m})
end

local function masteryLink(v,m)
    return v:link("mode",{mode=m,view="mastery"})
end
local function fallbackSeal(host,w,h)
    -- Frame geometry stays readable even if all editable slots are occupied.
    local size=math.floor(h*.65)
    local cy=h*.50
    local cx=w*.5
    local diameter=math.clamp(size*.24,7,23)
    for _,direction in {-1,1} do
        local length=math.ceil(w/(diameter*1.5))
        local angle=math.deg(math.atan2(direction*h*.59,w))
        for k=1,length do
            local t=(k-.5)/length
            local thick=if k%2==0 then diameter*.64 else diameter
            local link=V.box(host,"Link",t*w-diameter,cy+direction*h*.59*(t-.5)-thick*.5,
                diameter*2,thick,nil,diameter)
            link.Rotation=angle
            V.stroke(link,if k%2==0 then V.line else V.quiet,math.max(1.5,diameter*.22))
        end
    end
    local bow=V.box(host,"Shackle",cx-size*.27,cy-size*.6,size*.54,size*.69,nil,size*.3)
    V.stroke(bow,V.cream,math.max(2,size*.12))
    local body=V.box(host,"Padlock",cx-size*.5,cy-size*.14,size,size*.75,Color3.new(1,1,1),size*.12)
    V.grad(body,V.cream,rgb(222,124,16),72)
    V.stroke(body,V.ink,1.6)
    V.box(body,"Keyhole",size*.4,size*.18,size*.2,size*.2,V.ink,size)
    V.box(body,"Stem",size*.44,size*.31,size*.12,size*.23,V.ink,2)
end
local function locked(v,button,w,h)
    -- v:hit received no action, so there is no hidden Activated callback.
    button.Interactable=false
    button.Forward.Visible=false
    button.Title.TextColor3=V.quiet
    button.TitleRelief.TextColor3=V.ink
    button.Subtitle.TextColor3=V.paper
    button.Progress.TextColor3=V.gold
    for _,label in {button.Title,button.TitleRelief,button.Subtitle,button.Progress} do
        label.Size=UDim2.fromOffset(w-2*label.Position.X.Offset,label.Size.Y.Offset)
    end
    local art=button:FindFirstChild("Illustration")
    if art then art.ImageColor3=rgb(111,119,147) end
    local room=math.max(1,button.Title.Position.Y.Offset-2)
    local height=math.max(1,math.round(math.min(w*.34,room)))
    local width=math.round(w)
    local middle=math.round(height*144/180)
    local left=math.floor((width-middle)*.5)
    local host=V.box(button,"Locked",0,(room-height)*.5,width,height)
    host.ClipsDescendants=true
    -- Each label owns a lease on the same atlas. No per-link animation or update loop.
    local function slice(name,x,span,u,du)
        local image=v.ctx.art(host,"seal")
        if not image then return false end
        image.Name=name
        image.Position=UDim2.fromOffset(x,0)
        image.Size=UDim2.fromOffset(span,height)
        image.ImageRectOffset=Vector2.new(u,0)
        image.ImageRectSize=Vector2.new(du,180)
        image.ScaleType=Enum.ScaleType.Stretch
        return true
    end
    if not (slice("LeftChain",0,left,0,216) and slice("Padlock",left,middle,216,144)
        and slice("RightChain",left+middle,width-left-middle,360,216)) then
        host:ClearAllChildren()
        fallbackSeal(host,width,height)
    end
end

local function chooser(v,isPvP)
    local w,h,d,g=v.w,v.h,v.pad,v.gap
    local s=v.s
    local n=C.level(s)
    local open=C.unlocked(s,2)
    local private=s.rated==false
    v:scene(2)
    local header=if isPvP then (if open and not private then "SMASH RANKED OPEN" else "SMASH RANKED LOCKED") else "HERO PLAZA"
    v:head(header,if isPvP then "PLAYER VS PLAYER" else "CHOOSE YOUR PATH",
        if isPvP then "‹  Play" else "‹  Plaza",if isPvP then v:link("play") else v.ctx.close,
        "Level "..n,v:link("level"))
    local count=if isPvP then C.routeCount else 5
    local cols=if isPvP then (if v.portrait or w<620 then 1 else count)
        elseif v.portrait and w<485 then 1 else 2
    local rows=math.ceil(count/cols)
    local area=h-v.headH-d
    local panel=V.card(v.root,"Choices",d,v.headH,w-2*d,area)
    local inset=math.clamp(d*.72,6,16)
    local cw=w-2*d-2*inset
    local ch=area-2*inset
    local tileH=math.max(98,math.floor((ch-(rows-1)*g-4)/rows))
    local tileW=(cw-8-(cols-1)*g)/cols
    local tiles=V.scroll(panel,"Choices",inset,inset,cw,ch,rows*tileH+(rows-1)*g+4)
    local destinations={"map","pvp","cup","training"}
    local paths={"CAMPAIGN","PLAYER VS PLAYER","TOURNAMENT","TRAINING","SMASH PRACTICE"}
    local info={
        "Smash   ·   "..C.routeTotal(s,2).." / 15 cleared • Earn levels",
        if open and not private then "Smash ranked open" else "Unlock ranked Smash in Campaign",
        "COMING SOON • Previous awards",
        "Smash • Try all "..#C.order.." heroes",
        #RingStage.names.." maps • 45-second lesson",
    }
    for m=1,count do
        local row,col=math.floor((m-1)/cols),(m-1)%cols
        local x,y=2+col*(tileW+g),2+row*(tileH+g)
        local title,subtitle,detail,action
        if isPvP then
            title=names[m]
            if m~=2 then
                subtitle,detail="COMING SOON","Previous progress retained"
            elseif not C.unlocked(s,m) then
                local boss=C.names[C.foes[m][5]]
                subtitle="Beat "..boss.." on Easy"
                detail="LOCKED   ·   Campaign "..s.done[1][m].." / 5"
            elseif private then
                subtitle,detail="Join a public server","LOCKED   ·   Private server"
            else
                action=modeLink(v,m)
                subtitle=formats[m]
                detail="Level "..math.floor(s.xp[m]/100).." / 20   ·   "..s.wins[m].." wins"
            end
        else
            title,subtitle=paths[m],info[m]
            if m==5 then
                detail="Unranked • No XP"
                action=v:link("smashPractice")
            elseif m==2 then
                if private then detail="View mode • Public server required"
                elseif not open then detail="View mode • Campaign unlock required" end
                action=v:link("mode",{mode=2})
            elseif m==3 then
                detail="View archive"
                action=v:link("cup")
            else
                action=v:link(destinations[m])
            end
        end
        local artKey=if not isPvP and m==5 then 2 else m
        local tile=v:tile(tiles,(if isPvP then "Mode" else "Path")..m,artKey,x,y,tileW,tileH,title,subtitle,detail,action)
        if isPvP and m~=2 then
            tile.Interactable=false
            tile.Selectable=false
            tile.Forward.Visible=false
            tile.Title.TextColor3=V.quiet
        elseif not action then locked(v,tile,tileW,tileH) end
    end
end
function M.play(v) chooser(v,false) end
function M.pvp(v) chooser(v,true) end

-- The main lobby button has only two destinations. Both reuse the real
-- Campaign and all-hero practice entry points; no match starts here.
function M.smashPlayChoice(v)
    v:scene(2)
    v:head("CHOOSE HOW TO PLAY","PLAY SMASH","‹ Plaza",v.ctx.back,"Help")
    local d,w,h,g=v.pad,v.w,v.h,v.gap
    local panelW,panelH=w-2*d,h-v.headH-d
    local panel=V.card(v.root,"SmashChoices",d,v.headH,panelW,panelH)
    local inset=math.max(6,math.min(14,d))
    local areaW,areaH=panelW-2*inset,panelH-2*inset
    local wide=not v.portrait and areaW>=520
    local columns=if wide then 2 else 1
    local rows=2/columns
    local cardW=math.floor((areaW-8-(columns-1)*g)/columns)
    local cardH=math.max(54,math.floor((areaH-(rows-1)*g)/rows))
    local list=V.scroll(panel,"PlayOptions",inset,inset,areaW,areaH,rows*cardH+(rows-1)*g)
    local options={
        {"SmashCampaign","CAMPAIGN","Earn levels and unlock heroes","First clears earn progress",v:link("difficulty",{mode=2})},
        {"SmashPractice","PRACTICE","Try any hero on any Smash map","17 maps • 51 heroes • No XP",v:link("smashTrainingMaps",{fromPlaySmash=true})},
    }
    for i,option in options do
        local col,row=(i-1)%columns,math.floor((i-1)/columns)
        local button=v:tile(list,option[1],2,col*(cardW+g),row*(cardH+g),cardW,cardH,
            option[2],option[3],option[4],option[5])
        if i==1 then V.stroke(button,V.gold,2,.04) end
    end
end

-- Training uses the same roster editor and artwork as the rest of Arena.
-- No selection on this page sends a server command or changes a saved team.
function M.training(v)
    v:scene(2)
    v:head("ALL "..#C.order.." HEROES AVAILABLE • NO XP","TRAINING","‹ Back",v.ctx.back,"Help")
    local d,w,h,g=v.pad,v.w,v.h,v.gap
    local panelW,panelH=w-2*d,h-v.headH-d
    local panel=V.card(v.root,"TrainingModes",d,v.headH,panelW,panelH)
    local inset=math.max(6,math.min(14,d))
    local area=panelW-2*inset
    local height=panelH-2*inset
    local wide=not v.portrait and area>=650
    local cols=if wide then 3 else 1
    local rows=math.ceil(3/cols)
    local cw=math.floor((area-8-(cols-1)*g)/cols)
    local ch=math.max(94,math.floor((height-(rows-1)*g-2)/rows))
    local list=V.scroll(panel,"ModeList",inset,inset,area,height,rows*(ch+g))
    local cards={
        {"TrainingSmash",2,"SMASH","Jump, recover and launch rivals","17 maps • Recommended",v:link("smashTrainingMaps")},
        {"TrainingDuel",1,"HERO DUEL","COMING SOON","Previous progress retained"},
        {"TrainingSlayer",3,"TEAM SLAYER","COMING SOON","Previous progress retained"},
    }
    for i,card in cards do
        local col,row=(i-1)%cols,math.floor((i-1)/cols)
        local button=v:tile(list,card[1],card[2],col*(cw+g),row*(ch+g),cw,ch,
            card[3],card[4],card[5],card[6])
        if i==1 then
            V.stroke(button,V.gold,2,.04)
        else
            button.Interactable=false
            button.Selectable=false
            button.Forward.Visible=false
            button.Title.TextColor3=V.quiet
        end
    end
end

local function smashMaps(v,training)
    v:scene(2)
    if training then
        local fromPlay=v.p and v.p.fromPlaySmash
        v:head("ALL HEROES AVAILABLE • NO XP",if fromPlay then "SMASH PRACTICE" else "SMASH TRAINING","‹ Back",v.ctx.back,
            #RingStage.names.." maps",false)
    else
        v:head("UNRANKED • NO XP","SMASH PRACTICE","‹ Play",v.ctx.back,
            "45s lesson",v:action("smashLesson"))
    end
    local d,w,h,g=v.pad,v.w,v.h,v.gap
    local panelW,panelH=w-2*d,h-v.headH-d
    local panel=V.card(v.root,"PracticeMaps",d,v.headH,panelW,panelH)
    local labelH=math.min(32,panelH*.18)
    local description=if training then "Choose a map. Next, choose any hero."
        else "Choose an arena for a full match against bots."
    V.text(panel,"Description",description,d,4,panelW-2*d,labelH,
        v.body,V.paper,center,nil,true)
    local top=labelH+8
    local area=panelW-2*d
    local cols=if v.portrait or w<600 then 1 else 2
    local rowH=math.max(44,v.tap)
    local rows=math.ceil(#RingStage.names/cols)
    local tileW=(area-8-(cols-1)*g)/cols
    local scroll=V.scroll(panel,"MapList",d,top,area,math.max(1,panelH-top-d),rows*(rowH+g))
    for id,name in RingStage.names do
        local col,row=(id-1)%cols,math.floor((id-1)/cols)
        local choose=if training then v:link("trainingFighter",{mode=2,stage=id,fromPlaySmash=v.p and v.p.fromPlaySmash})
            else v:action("smashPractice",{stage=id})
        v:button(scroll,"Map"..id,name,col*(tileW+g),row*(rowH+g),tileW,rowH,choose)
    end
end
function M.smashPractice(v) smashMaps(v,false) end
function M.smashTrainingMaps(v) smashMaps(v,true) end

local function mastery(v,m)
    local w,h,d,g=v.w,v.h,v.pad,v.gap
    local n=math.floor(v.s.xp[m]/100)
    local progress=if n==20 then 100 else v.s.xp[m]%100
    v:scene(m)
    v:head("PVP   /   "..names[m],"MODE LEVELS","‹  Lineup",modeLink(v,m),"Combat level",v:link("level"))
    local ph=math.min(h-v.headH-d,math.max(204,h*.59))
    local pw=w-2*d
    local panel=V.card(v.root,"Mastery",d,h-ph-d,pw,ph)
    local inner=pw-2*d
    local top=ph*.23
    local summary="Level "..n.." / 20    ·    "..(if n==20 then "Mastered" else (100-progress).." XP to next level")
    V.text(panel,"Progress",summary,d,3,inner,top-4,v.body+5,V.cream,center,true)
    V.meter(panel,d,top,inner,6,progress,100)
    local rewardW=(inner-g*2)/3
    local rh=ph*.28
    for i,name in {"WIN","DRAW","ACTIVE LOSS"} do
        local item=V.box(panel,"Outcome"..i,d+(i-1)*(rewardW+g),top+g+6,rewardW,rh,V.slate,8)
        V.text(item,"Type",name,4,1,rewardW-8,rh*.45,v.small,V.cyan,center,true)
        V.text(item,"Gain","+"..(60-10*i).." XP",4,rh*.41,rewardW-8,rh*.54,v.body+5,V.cream,center,true)
    end
    local txt="Each 100 ranked XP counts for five combat levels. Practice, inactivity and early exits earn no XP."
    local y=top+rh+2*g+6
    local rem=ph-y-d
    V.text(panel,"Eligibility",txt,d,y,inner,rem*.58,v.body,V.paper,center,nil,true)
    V.text(panel,"Matches",v.s.wins[m].." wins   ·   "..v.s.plays[m].." matches   ·   Skill rating is separate",d,y+rem*.58,inner,rem*.42,v.small,V.quiet,center)
end

-- The tapered inner edges keep VS legible without placing an opaque card over
-- the arena. Number of circles is driven by the actual mode, including 4v4.
local function team(v,side,m,heroes,x,y,w,h,count,search,found)
    local enemy=side==2
    local tint=if enemy then V.red else V.cyan
    local band=V.box(v.root,enemy and "Rival" or "Allies",x,y,w,h)
    local plate=V.box(band,"Pennant",0,0,w,h,Color3.new(1,1,1))
    local g=V.grad(plate,if enemy then rgb(69,14,47) else rgb(5,81,151),
        if enemy then rgb(162,34,56) else rgb(9,27,64),9)
    g.Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,if enemy then 1 else .08),
        NumberSequenceKeypoint.new(.061,if enemy then 1 else .13),
        NumberSequenceKeypoint.new(.064,if enemy then .16 else .13),
        NumberSequenceKeypoint.new(.936,if enemy then .13 else .16),
        NumberSequenceKeypoint.new(.939,if enemy then .13 else 1),
        NumberSequenceKeypoint.new(1,if enemy then .08 else 1),
    })
    local inner=w*.875
    local origin=if enemy then w-inner else 0
    for _,iy in {0,h-2} do
        V.box(band,"Piping",origin,iy,inner,2,tint,nil,.18)
    end
    local labelH=math.min(h*.23,v.body+13)
    local namesH=math.min(h*.19,v.small+10)
    local cap=if enemy then (m==3 and "ENEMY TEAM" or "RIVAL") else titles[m]
    local inset=math.min(v.gap,inner*.036)
    local width=inner-2*inset
    local portraitGap=math.clamp(width*.025,3,10)
    local diameter=math.floor(math.min((width-(count-1)*portraitGap)/count,
        h-labelH-namesH-2*inset-6,126))
    local size=math.max(18,diameter)
    local first=origin+(inner-count*size-(count-1)*portraitGap)*.5
    local mid=(h-size+labelH-namesH)*.5
    V.title(band,"Team",cap,origin+inset,(mid-labelH)*.5,width,labelH,v.body+6,tint,center)
    local lineup={}
    for i=1,count do
        local code=heroes and heroes[i]
        local xx=first+(i-1)*(size+portraitGap)
        if code and C.names[code] then
            v:portraitAt(band,code,xx,mid,size,if enemy then V.red else V.gold)
            table.insert(lineup,C.names[code])
        else
            local open=V.box(band,"OpenSlot"..i,xx,mid,size,size,Color3.new(1,1,1),size)
            V.grad(open,if enemy then rgb(128,49,63) else rgb(26,81,136),V.ink)
            V.stroke(open,tint,1.4,.13)
            V.title(open,"Unknown",enemy and "?" or "+",0,0,size,size-2,size*.65,V.cream,center)
        end
    end
    local text
    if enemy and not found then
        text=if search then "Searching…" elseif not C.unlocked(v.s,m) then "Complete this Easy route" else "Assigned in queue"
    elseif m==3 and not found then text=(lineup[1] or "Lead hero").."   ·   3 open slots"
    elseif m==3 and found and width<465 then
        text=if enemy then "4 opponents matched" else (lineup[1] or "Lead").."  +  3 allies"
    elseif #lineup>=3 and width<270 and not v.portrait then
        text=lineup[1].."  +  "..(#lineup-1).." more"
    elseif #lineup>0 then text=table.concat(lineup,"  ·  ")
    else text=if found then "Matched" else "Edit your lineup" end
    local endY=mid+size
    V.text(band,"Lineup",text,origin+inset,endY,width,h-endY-2,v.small,V.paper,center,nil,v.portrait)
end
local function battleLine(v,m,search,found,y,h)
    local p=v.p
    local teamIndex=if p.kind=="cup" then 5 else m
    local roster=v.s.teams[teamIndex]
    local left=if found then p.allies elseif search and p.team then p.team else roster
    local right=if found then p.enemies else nil
    local n=({3,3,4,3})[m]
    if not found and m==3 then left={roster[1]} end
    if v.portrait then
        local row=(h-20)/2
        team(v,1,m,left,0,y,v.w,row,n,search,found)
        team(v,2,m,right,0,y+row+20,v.w,row,n,search,found)
        V.title(v.root,"Versus","VS",0,y+row-8,v.w,36,29,V.gold,center)
    else
        local sw=math.floor(v.w*.448)
        team(v,1,m,left,0,y,sw,h,n,search,found)
        team(v,2,m,right,v.w-sw,y,sw,h,n,search,found)
        V.title(v.root,"Versus","VS",sw-6,y,v.w-2*sw+12,h,math.min(v.display*1.36,v.w*.071),V.gold,center)
    end
end
local function match(v)
    local m,p,s=v.p.mode or 1,v.p,v.s
    local q,found=v.page=="queue",v.page=="found"
    local cup=p.kind=="cup"
    local gated=not C.unlocked(s,m) and not cup and not q and not found
    local d,w,h,t,g=v.pad,v.w,v.h,v.tap,v.gap
    local level=math.floor(s.xp[m]/100)
    local goMode=modeLink(v,m)
    local back=v:link("pvp")
    local display=if found then "MATCH FOUND!" elseif q then "IN QUEUE" elseif m==2 then "SMASH PVP" else names[m]
    local rightText=if cup then "Round "..(p.round or m).." / 3" else "Lv "..level.." / 20"
    local kit=if cup then s.cup.kit else s.kits[m]
    local sub=if q or found then names[m].."   /   "..formats[m]
        elseif m==2 then "1v1   /   THREE HEROES • THREE STOCKS"
        else formats[m].."   /   "..(if m~=4 and s.customKits and s.customKits[m] then "CUSTOM GEAR" else string.upper(C.kits[kit or 1]))
    v:scene(m)
    if q or found then
        local context=if found then "found" elseif cup then "cup" else "queue"
        -- Loading, cancellation and acceptance must be acknowledged remotely.
        v:head(sub,display,"Help",function() v.ctx.help(context) end,rightText,false)
        v.owner.backHandler=if q then v:action("cancel") elseif not p.accepted then v:action("decline",{id=p.id}) else nil
    else
        v:head(sub,display,"‹  PvP modes",back,rightText,masteryLink(v,m))
    end
    local stack=v.portrait or h>=444
    local mainH=math.max(t,math.min(74,math.floor(h*.098)))
    local bottom=math.max(7,d*.66)
    local rowH=if stack then mainH+g+t else mainH
    local lineH=math.max(22,math.min(38,h*.068))
    local by=h-bottom-rowH
    local statusY=by-lineH-g
    local room=statusY-v.headH
    local bandH=math.min(room-2*g,if v.portrait then h*.56 else h*.414)
    local bandY=v.headH+math.max(0,(room-bandH)*.48)
    battleLine(v,m,q,found,bandY,bandH)
    local info=V.text(v.root,"MatchInfo","",d,statusY,w-d*2,lineH,v.body,V.paper,center,nil,v.portrait)
    local secondaryW=if stack then math.min(270,w*.68) else math.min(226,w*.274)
    local primaryW=if stack then math.min(540,w*.83) else math.min(w*.55,456)
    local xx=if stack then (w-primaryW)/2 else (w-primaryW-secondaryW-g)/2
    local secX=if stack then (w-secondaryW)/2 else xx+primaryW+g
    local secY=if stack then by+mainH+g else by+(mainH-t)/2
    local function primary(label,fn)
        return v:button(v.root,"Play",label,xx,by,primaryW,mainH,fn,"fight")
    end
    local function secondary(label,fn)
        return v:button(v.root,"Secondary",label,secX,secY,secondaryW,t,fn)
    end
    if q then
        local practice=p.practice and not cup and m==3
        local cancel=secondary("Cancel search",v:action("cancel"))
        local clock=V.box(v.root,"Searching",xx,by,primaryW,mainH,V.slate,10,.07)
        V.stroke(clock,V.cyan,1.5,.17)
        local timer=V.text(clock,"Elapsed","",5,0,primaryW-10,mainH,v.body+3,V.cyan,center,true)
        local extra=if practice then primary("BOT PRACTICE  ·  0 XP",v:action("practice")) else nil
        local start=p.queuedAt or workspace:GetServerTimeNow()
        local function tick(now)
            local current=v.owner.params
            local elapsed=math.max(0,math.floor(now-start))
            local number=current.count or 1
            local needed=current.needed or (m==3 and 8 or 2)
            local hint=if elapsed>=45 then "All ratings" elseif elapsed>=15 then "Wider search" else "Searching"
            local slots=number.." / "..needed.." players"
            local alternative=extra and elapsed>=15
            clock.Visible=not alternative
            timer.Text=hint.."    "..formatClock(elapsed)
            info.Text=if alternative then "Still searching  ·  "..formatClock(elapsed).."  ·  "..slots.."  ·  Practice leaves the queue"
                else slots.."   ·   "..(if cup then "Tournament" else "Rated PvP").."   ·   Random arena"
            if extra then extra.Visible=alternative end
        end
        cancel.Selectable=true
        v.owner.clock=tick
        tick(workspace:GetServerTimeNow())
    elseif found then
        local field=Routes.name(C,m,p.map) or "Arena assigned"
        local accepted=p.accepted
        local button=primary(if accepted then "ACCEPTED" else "ACCEPT FIGHT  ›",if not accepted then v:action("accept",{id=p.id}) else nil)
        local decline=if not accepted then secondary("Decline",v:action("decline",{id=p.id})) else nil
        if accepted then
            V.text(v.root,"Wait","Waiting for players…",secX,secY,secondaryW,t,v.body,V.cyan,center,true)
        end
        local deadline=p.deadline or (workspace:GetServerTimeNow()+(p.seconds or 15))
        local function tick(now)
            local cur=v.owner.params
            local remaining=math.max(0,math.ceil(deadline-now))
            info.Text=field.."    ·    "..(cur.acceptedCount or 0).." / "..(cur.needed or 2).." ready    ·    "..remaining.."s"
            if remaining==0 then
                button.Surface.Label.Text="CONFIRMING…"
                button.Active=false
                button.Selectable=false
                if decline then decline.Visible=false end
            end
        end
        v.owner.clock=tick
        tick(workspace:GetServerTimeNow())
    elseif gated then
        local cleared=s.done[1][m]
        info.Text="Locked   ·   Beat "..C.names[C.foes[m][5]].." on Easy   ·   "..cleared.." / 5 stages"
        info.TextColor3=V.gold
        primary("CONTINUE EASY  ›",Campaign.stageLink(v,m,1,cleared+1))
        secondary("View battles",v:link("battles",{tier=1,mode=m}))
    elseif s.rated==false then
        info.Text="Rated matches require a public server."
        primary("TRAINING",v:link("training"))
        secondary("Campaign",v:link("difficulty",{mode=2}))
    elseif p.reason and p.reason~="" then
        info.Text=p.reason
        primary(if m==2 then "CHOOSE TRIO  ›" else "SEARCH AGAIN  ›",
            if m==2 then v:link("loadout",{mode=2,kind="pvp"}) else v:action("queue",{mode=m}))
        secondary("Lineup",goMode)
    else
        info.Text=objectives[m].."   ·   Random arena"
        primary(if m==2 then "CHOOSE TRIO  ›" else "JOIN THE FIGHT  ›",
            if m==2 then v:link("loadout",{mode=2,kind="pvp"}) else v:action("queue",{mode=m}))
        if m==2 then secondary("Ranked progress",masteryLink(v,2))
        else secondary("Edit loadout",v:link("loadout",{mode=m,kind="pvp"})) end
    end
end
function M.mode(v)
    if v.p.view=="mastery" then mastery(v,v.p.mode or 1) else match(v) end
end
M.queue=match
M.found=match
return M
