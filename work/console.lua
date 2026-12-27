    Crown.console(bar,1330,156,theme,{210,530,941})
    local map=rect(bar,"Court",17,17,183,122,navy)
    Crown.frame(map,183,122,theme)
    local floor=rect(map,"Floor",7,7,169,108,rgb(27,43,58))
    floor.ClipsDescendants=true
    local walls,markers={},{}
    for i,c in Map.cover do
        walls[i]=rect(floor,"Cover",(c.l+120)*169/240,(c.b+80)*108/160,c.w*169/240,c.d*108/160,rgb(88,109,127))
    end
    local hero=well(bar,"Focus",222,24,101,101,gold)
    Crown.portrait(hero,101,theme)
    local title=legend(bar,"",331,14,187,23,16,theme.light)
    local mp=meter(bar,332,39,185,22,rgb(19,125,227),"MP")
    local combat=legend(bar,"",329,64,191,21,14,ice)
    local stats=legend(bar,"",328,86,193,21,14,gold)
    local condition=legend(bar,"",328,109,193,23,14,ice)
    local spells,items={},{}
    button(bar,"EQUIPMENT     /     B   BACKPACK",546,16,378,24,function()buttons.openBag()end,theme.field,theme.light,14)
    legend(bar,"HERO ABILITIES",953,16,356,24,15,theme.light)
    for i=1,6 do
        spells[i]=crossbar(bar,958+(i-1)*59,48,55,"cast",i)
        items[i]=crossbar(bar,547+(i-1)*63,46,59,"use",i)
    end
    legend(bar,"Shift + 1–6   Use gear     •     B   Move gear",546,111,378,24,13,ice)
    local ready=legend(bar,"",953,111,357,24,13,ice)
    local top=rect(screen,"Team health",0,0,920,111)
    top.AnchorPoint=Vector2.new(.5,0) top.Position=UDim2.new(.5,0,0,5)
    local fit=Instance.new("UIScale",top)
    local vs=well(top,"Match",424,9,72,50,theme.edge)
    local count=legend(vs,"",1,0,70,49,20,gold)
    local function fighter(left,active,index)
        local w=active and 413 or 202
        local height=active and 59 or 35
        local x=active and 0 or (index-1)*209
        if not left then x=920-x-w end
        local row=well(top,"Roster",x,active and 3 or 66,w,height,left and ice or gold,left and function() send("swap",buttons["roster"..index]) end or nil)
        local d=height-6
        local host=rect(row,"Face",left and 3 or w-d-3,3,d,d)
        local ox=left and d+9 or 6
        local width=w-d-15
        local name=legend(row,"",ox,0,width,active and 21 or 16,active and 16 or 12,ice,left and "left" or "right")
        local function strip(y,h,col)
            local track=rect(row,"Track",ox,y,width,h,coal)
            local fill=rect(track,"Fill",0,0,width,h,col)
            U.shade(fill,col:Lerp(Color3.new(1,1,1),.34),col)
            if left then fill.Position=UDim2.fromScale(1,0) fill.AnchorPoint=Vector2.new(1,0) end
            return function(val,maxVal) fill.Size=UDim2.fromScale(clamp(val/max(1,maxVal),0,1),1) end
        end
        local shield=strip(active and 22 or 16,active and 9 or 5,rgb(24,167,255))
        local health=strip(active and 33 or 23,active and 20 or 8,left and rgb(31,183,92) or rgb(218,78,56))
        local digits=active and legend(row,"",ox,32,width,21,15,Color3.new(1,1,1))
        if digits then digits.TextStrokeTransparency=.17 end
        local faceCode,photo
        return function(h,slot)
            if left then buttons["roster"..index]=slot end
            if h.code~=faceCode then
                if photo then photo:Destroy() end
                photo=portrait(host,h.code,left and teamId or 3-teamId,0,0,d)
                faceCode=h.code
            end
            local shieldValue=math.ceil(h.shield)
            local title=(left and ("["..slot.."]  ") or "")..h.name
            name.Text=if h.hp<=0 then title.."   KO" elseif active then title.."     ◆ "..shieldValue.." / "..h.shieldMax else title
            name.TextColor3=h.hp<=0 and steel or left and ice or gold
            health(h.hp,h.maxHp) shield(h.shield,h.shieldMax)
            if digits then digits.Text=math.ceil(h.hp).." / "..h.maxHp.." HP" end
        end
    end
    local roster={}
    for i=1,2 do roster[i]={fighter(i==1,true,0),fighter(i==1,false,1),fighter(i==1,false,2)} end
    local last,photo
    return function(h)
        local s=state
        fit.Scale=math.min(1,(screen.AbsoluteSize.X-184)/920)
        count.Text=s.remaining[s.side].." v "..s.remaining[3-s.side]
        for side,t in s.teams do
            local draw=roster[if side==s.side then 1 else 2]
            draw[1](t.heroes[t.active],t.active)
            local n=2
            for j,k in t.heroes do if j~=t.active then draw[n](k,j) n+=1 end end
        end
        if last~=h.code then
            if photo then photo:Destroy() end
            photo=portrait(hero,h.code,teamId,6,6,89)
            last=h.code
        end
        title.Text=h.name.."   Lv "..h.level
        mp(h.mp,h.maxMp)
        combat.Text=string.format("ATK %d    DEF %.1f",h.damage,h.armor)
        stats.Text=string.format("STR %d   AGI %d   INT %d",h.str,h.agi,h.int)
        condition.Text=h.status
        ready.Text=string.format("C   Dash %s      Z / X   Assist %s",s.dash>0 and math.ceil(s.dash).."s" or "ready",s.assist>0 and math.ceil(s.assist).."s" or "ready")
        for i=1,6 do
            local sk=h.skills[i]
            spells[i](sk and sk.code,sk and sk.cd or 0)
            items[i](h.itemCodes[i]~="" and h.itemCodes[i] or nil,h.itemCooldowns[i])
        end
        for i,wall in walls do wall.Visible=not s.broken[i] end
        for i,u in s.fighters do
            local dot=markers[i]
            if not dot then
                dot=U.round(rect(floor,"Hero",0,0,8,8,i==s.slot and Color3.new(1,1,1) or u.side==s.side and ice or rgb(255,92,66)),4)
                markers[i]=dot
            end
            dot.Visible=not u.out and (u.side==s.side or Map.clear(h.pos+V(0,2.4,0),u.pos+V(0,2.4,0),s.broken))
            dot.Position=px((u.pos.X+120)*169/240-4,(u.pos.Z+80)*108/160-4)
        end
    end
end

