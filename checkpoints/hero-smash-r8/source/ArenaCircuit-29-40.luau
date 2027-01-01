-- Tournament entry and eligibility are reported by the server. The final
-- award can arrive during a later session, so provisional and final rows stay
-- separate. A player never places or scores a round on the client.
local C = require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local V = require(script.Parent.ArenaPanels)
local middle = Enum.TextXAlignment.Center
local right = Enum.TextXAlignment.Right
local E={}
local function weekOf(n)
    -- The server uses full weeks from 1970-01-05 UTC for its data keys.
    local date=os.date("!*t",(n*7+4)*86400)
    local months={"Jan","Feb","Mar","Apr","May","Jun","Jul","Aug","Sep","Oct","Nov","Dec"}
    return months[date.month].." "..date.day
end
local function cupLink(v,view)
    return v:link("cup",{view=view})
end
local function bracket(v,c)
    local w,h,d,g=v.w,v.h,v.pad,v.gap
    local earned=if c.last then "Last award   +"..c.last.gained.." levels" else "Lifetime best   "..v.s.best.." / 10"
    v:head(earned,"ARCHIVED CIRCUIT RULES","‹ History",cupLink(v),"Standings",cupLink(v,"standings"))
    local panel=V.card(v.root,"Rules",d,v.headH,w-d*2,h-v.headH-d)
    local iw=w-4*d
    local textH=if v.portrait then 69 else 47
    local rowH=math.max(41,v.body*2.8)
    local total=textH*4+6*(rowH+g)+8
    local list=V.scroll(panel,"RulesList",d,d,iw,h-v.headH-3*d,total)
    local lines={
        "Tournament is coming soon. Historical rules: one weekly roster; Duel, Smash and Slayer rounds.",
        "Finish all three rounds. Win for 1 point or draw for ½. Leaving a round forfeits your entry.",
        "Ties use opponent points, averaging the four Slayer opponents. Exact ties share the better place.",
        "Monday 00:00 UTC closes the event. Only an improved finish adds levels. The top award needs at least 10 finishers.",
    }
    for i,msg in lines do
        V.text(list,"Rule"..i,msg,4,(i-1)*textH,iw-14,textH-3,v.body,V.paper,nil,nil,true)
    end
    local y=4*textH
    V.text(list,"BandTitle","FINAL PLACEMENT   /   BEST AWARD",4,y,iw-14,rowH,v.body,V.gold,middle,true)
    local cell=(iw-12-g)/2
    for i=1,10 do
        local x=2+(if i>5 then cell+g else 0)
        local dy=y+(1+(i-1)%5)*(rowH+g)
        local item=V.box(list,"Band"..i,x,dy,cell,rowH,V.slate,7)
        local band=if i==1 then "Top 10%" else string.format(">%d–%d%%",(i-1)*10,i*10)
        V.text(item,"Rank",band,6,0,cell*.67,rowH,v.small,V.quiet)
        V.text(item,"Levels",tostring(11-i),cell*.68,0,cell*.32-7,rowH,v.body+2,V.cream,right,true)
    end
end
local function standings(v,c)
    local w,h,d,g=v.w,v.h,v.pad,v.gap
    v:head("WEEK OF "..string.upper(weekOf(c.week)).."   /   PROVISIONAL","STANDINGS","‹  Circuit",cupLink(v),"Rewards",cupLink(v,"rules"))
    local panel=V.card(v.root,"Standings",d,v.headH,w-2*d,h-v.headH-d)
    local iw=w-4*d
    local row=math.clamp(h*.092,42,63)
    local list=V.scroll(panel,"Board",d,d,iw,h-v.headH-3*d,(4+math.max(#c.top,1))*(row+g))
    local position=if c.place then "You   ·   #"..c.place.." / "..c.total.."   ·   "..c.points.." pts"
        elseif c.forfeit then "Entry forfeited" elseif c.complete then "Placement pending"
        else c.total.." finished   ·   Complete all three rounds to place"
    V.text(list,"YourRank",position,2,0,iw-10,row,v.body+3,V.gold,middle,true)
    local y=row+g
    if #c.top==0 then
        V.text(list,"Waiting","No completed entries yet",3,y,iw-10,row,v.body,V.quiet,middle)
        y+=row+g
    end
    for i,r in c.top do
        local slot=V.box(list,"Leader"..i,2,y,iw-10,row,V.slate,8)
        V.text(slot,"Rank","#"..r.place,6,0,iw*.17,row,v.body,if r.place==1 then V.gold else V.cyan,middle,true)
        V.text(slot,"Player",r.name or "Player",iw*.205,0,iw*.52,row,v.body,V.paper)
        V.text(slot,"Score",r.points.." pts",iw*.735,0,iw*.265-18,row,v.body,V.cream,right,true)
        y+=row+g
    end
    local final=if c.pending then "Previous result pending" else "Best award   "..v.s.best.." / 10"
    if c.last then
        final="Week of "..weekOf(c.last.week).."   ·   #"..c.last.place.." / "..c.last.total.."   ·   Award "..c.last.award.."   ·   +"..c.last.gained.." levels"
    end
    V.text(list,"Previous",final,2,y,iw-10,row,v.body,V.mint,middle,true,true)
    V.text(list,"Reset","Final standings close Monday at 00:00 UTC",2,y+row,iw-10,row,v.small,V.quiet,middle)
    v:button(list,"Refresh","Refresh",iw*.25,y+row*2,iw*.5,v.tap,function() v.ctx.send("sync",{}) end)
end
local function rounds(v,p,c,x,y,w,h)
    local g=v.gap
    local width=(w-2*g)/3
    local outcomes={W="Win",D="Draw",L="Loss"}
    for i=1,3 do
        local focus=c.round==i and c.registered and not c.forfeit
        local card=V.box(p,"Round"..i,x+(i-1)*(width+g),y,width,h,V.plate,9)
        v:art(card,i,9)
        V.backdrop(card,width,h,.90,.02,9)
        V.stroke(card,if focus then V.gold else V.line,if focus then 2 else 1)
        local nameH=math.min(h*.38,v.body+9)
        local tagH=math.min(h*.34,v.small+6)
        local text=outcomes[c.results[i]] or (if focus then "PAUSED" else "ROUND 0"..i)
        V.text(card,"Mark",text,6,h-nameH-tagH-4,width-12,tagH,v.small,if focus then V.gold else V.cyan,nil,true)
        V.text(card,"Mode",C.modes[i],6,h-nameH-4,width-12,nameH,v.body+4,V.cream,nil,true)
    end
end
function E.cup(v)
    local c=v.s.cup
    local w,h,d,g,t=v.w,v.h,v.pad,v.gap,v.tap
    local level=C.level(v.s)
    -- No new mixed-mode tournament starts while Duel and Slayer are archived.
    v:scene(3)
    if v.p.view=="rules" then bracket(v,c) return end
    if v.p.view=="standings" then standings(v,c) return end
    local tag="COMING SOON • PREVIOUS AWARDS RETAINED"
    v:head(tag,"TOURNAMENT ARCHIVE","‹ Plaza",v.ctx.close,
        "Standings",cupLink(v,"standings"))
    local ph=math.min(h-v.headH-d,math.max(230,h*(if c.registered then .735 else .607)))
    local pw=w-2*d
    local panel=V.card(v.root,"WeeklyEntry",d,h-d-ph,pw,ph)
    local iw=pw-2*d
    local text=if c.forfeit then "Entry forfeited"
        elseif c.complete then "Finished   ·   "..c.points.." / 3 pts"
        elseif c.registered then "Previous entry   ·   "..c.points.." pts"
        else "New registration coming soon"
    local labelH=math.min(ph*.134,v.body+10)
    V.text(panel,"Status",text,d,d*.54,iw*.64,labelH,v.body,V.cream,nil,true)
    V.text(panel,"Best","Best   "..v.s.best.." / 10",d+iw*.64,d*.54,iw*.36,labelH,v.small,V.cyan,right,true)
    local top=d*.54+labelH+3
    V.meter(panel,d,top,iw,5,if c.registered then #c.results else level,if c.registered then 3 else 100)
    top+=g+6
    local portrait=v.portrait
    local by=ph-d-(if portrait then 2*t+g else t)
    local rem=by-top-g
    local cardsH=rem*(if c.registered then .53 else .67)
    rounds(v,panel,c,d,top,iw,cardsH)
    local y=top+cardsH+g
    local room=by-y-g*.5
    if c.registered and c.team then
        local size=math.min(67,room,iw*.12)
        for i,code in c.team do
            v:portraitAt(panel,code,d+(i-1)*(size+g),y+(room-size)/2,size,i==1 and V.gold or V.line)
        end
        local x=d+3*(size+g)
        local info=if v.p.reason then v.p.reason else "Lead   "..C.names[c.team[1]].."   ·   "..(if v.s.customKits and v.s.customKits[5] then "Custom gear" else C.kits[c.kit].." kit")
        V.text(panel,"Roster",info,x,y,pw-d-x,room,v.body,V.paper,nil,nil,portrait)
    else
        local message=if v.p.reason then v.p.reason else "Previous placements and earned awards remain available."
        V.text(panel,"Entry",message,d,y,iw,room,v.body,V.paper,middle,nil,portrait)
    end
    local title,action="View placement",cupLink(v,"standings")
    local mainW=if portrait then iw else iw*.448
    v:button(panel,"CircuitAction",title,d,by,mainW,t,action,"gold")
    local x=if portrait then d else d+mainW+g
    local rowY=by+(if portrait then t+g else 0)
    local extraW=(pw-x-d-g)/2
    v:button(panel,"Rules","Rules & rewards",x,rowY,extraW,t,cupLink(v,"rules"))
    v:button(panel,"Level","Combat level",x+extraW+g,rowY,extraW,t,v:link("level"))
end
return E
