-- Owner-only command card. Hero input and the hero inventory stay on the normal HUD.
local Shared=game:GetService("ReplicatedStorage").Shared
local C=require(Shared.Catalog)
local Sites=require(Shared.BuildSites)
local Panel={}

local function find(rows,uid)
    for i,a in rows do if a.uid==uid then return a,i end end
end

-- One local highlight. It cannot block input, pathfinding or collisions.
local function disc()
    local p=Instance.new("Part")
    p.Name="HireSelection"
    p.Anchored,p.CanTouch,p.CanCollide=true,false,false
    p.CanQuery,p.CastShadow=false,false
    p.Shape=Enum.PartType.Cylinder
    p.Material=Enum.Material.Neon
    p.Transparency=.44
    return p
end

function Panel.mount(layer,W,y,U,Art,send,focus,openShop,note,clearInspection,touchScale)
    local api={}
    local s,unit,row,choice,intent,face,marker
    local faceSize=53
    local hintX,hintY
    local cancelTarget,confirmBuild,targetHint
    local proposal
    local hires={}
    local w=math.min(W-24,362)
    local card=U.round(U.rect(layer,"HiredUnit",12,y,w,184,U.ink),10)
    card.Active=true
    card.Visible=false
    U.stroke(card,U.frost,1)
    local function label(x,top,width,h,size,color)
        return U.textAt(card,"",x,top,width,h,size,color,U.bold,"left")
    end
    local title=label(66,4,w-209,23,17,U.sun)
    local hp=label(66,27,w-209,21,15,U.text)
    local stats=label(66,47,w-73,20,14,U.muted)
    local status=label(9,67,w-18,20,15,U.mint)
    local function highlight(x,z,r,color)
        marker=marker or disc()
        marker.Size=Vector3.new(.12,r,r)
        marker.CFrame=CFrame.new(x/16,.36,-z/16)*CFrame.Angles(0,0,math.pi/2)
        marker.Color=color
        marker.Parent=workspace
    end
    card.Destroying:Connect(function() if marker then marker:Destroy() end end)

    local entry,flip,action,repair
    local keys={}
    local compact=false
    local function draw()
        entry.Visible=api.enabled and not api.inspecting and #hires>0 and not unit
        entry.Caption.Text="My Units  "..#hires..(touchScale and "" or " [U]")
        card.Visible=api.enabled and unit~=nil
        if proposal and (not card.Visible or not choice or choice~=proposal.id or row.uid~=proposal.uid
            or row.key~=proposal.key or row.role~="builder") then proposal=nil end
        confirmBuild.Visible=proposal~=nil
        cancelTarget.Visible=confirmBuild.Visible or (card.Visible and compact and (choice~=nil or intent~=nil))
        targetHint.Visible=cancelTarget.Visible and not confirmBuild.Visible
        if not card.Visible then
            if marker then marker.Parent=nil end
            return
        end
        flip.Visible=#hires>1
        local _,selected=find(hires,unit.uid)
        title.Text=C.units[unit.code].name..(#hires>1 and selected and ("  "..selected.."/"..#hires) or "")
        hp.Text=math.ceil(row.hp).." / "..math.ceil(row.maxHp).." HP"
        local work=row.role=="builder" and "Build • Auto repair" or "Auto repair"
        stats.Text="Armor "..math.floor(row.armor).."    "..(row.low and
            ("Attack "..row.low.."–"..row.high.."   Range "..row.range) or work)
        action.Visible=row.role=="builder" or row.low~=nil
        action.Caption.Text=row.role=="builder" and (choice and "Change" or compact and "Build" or "Build towers") or "Attack"
        -- The active outline follows local targeting or a replicated order.
        for _,key in keys do
            local active=key==action and choice or key.Name==(intent or (not choice and row.mode))
            key.UIStroke.Color=active and U.mint or U.ink
            key.Caption.TextColor3=active and U.mint or U.text
        end
        repair.Visible=row.role=="builder" or row.role=="repair"
        local worker=row.role=="builder" or row.role=="repair"
        if choice then
            status.Text=C.units[choice].name..(touchScale and " • Tap a site" or " • Click a site")
        elseif intent=="Repair" then
            status.Text="Repair • Pick a damaged building"
        elseif intent=="Move" then
            status.Text="Move • Pick a destination"
        elseif intent=="Attack" then
            status.Text="Attack • Pick an enemy"
        elseif worker and row.mode=="Repair" then
            -- Only the order is confirmed. The worker may still be travelling.
            local target=find(s.units,row.repairUid)
            local info=target and C.units[target.code]
            status.Text=info and ("Repair order • "..info.name) or "Repair order accepted"
        elseif worker then
            status.Text=row.mode=="Stop" and "Stopped • Auto repair off" or row.mode.." • Auto repair on"
        else
            status.Text=row.mode..(touchScale and "   •   Tap ground to move" or "   •   Click ground to move")
        end
        if cancelTarget.Visible then
            card.Visible=false
            local target=choice and "Tap a site" or intent=="Move" and "Tap ground"
                or intent=="Attack" and "Tap enemy" or "Tap building"
            targetHint.Text=target
        end
        hintX,hintY=nil,nil
        if proposal then
            -- A new tap can move the preview. Never commit from a world tap.
            local reason=Sites.blocked(unit,proposal.x,proposal.z,s.units)
            confirmBuild.Caption.Text=reason and "Pick another site" or "Build "..C.units[choice].name
            confirmBuild.BackgroundColor3=reason and U.card or U.mint
            confirmBuild.Caption.TextColor3=reason and U.sun or U.ink
            highlight(proposal.x,proposal.z,5.6,reason and U.sun or U.mint)
            return
        end
        highlight(unit.x,unit.y,4.6,U.frost)
        if choice then
            -- Highlight one possible tile, never issue an automatic build.
            for ring=1,3 do
                for i=0,11 do
                    local angle=i*math.pi/6
                    local r=64+ring*96
                    local x,z=Sites.point(unit.x+math.cos(angle)*r,unit.y+math.sin(angle)*r)
                    if x and not Sites.blocked(unit,x,z,s.units) then
                        hintX,hintY=x,z
                        highlight(x,z,4.8,U.mint)
                        return
                    end
                end
            end
            status.Text="Try open ground past the gate"
        end
    end
    function api.clear()
        if not unit then return false end
        unit,row,choice,intent=nil,nil,nil,nil
        if face then face:Destroy() face=nil end
        draw()
        if not s.duel or s.self.inDuel then focus(s.self.x,s.self.y,true) end
        return true
    end
    local function selectHire(a,r)
        clearInspection()
        api.inspecting=false
        unit,row,choice,intent=a,r,nil,nil
        if face then face:Destroy() end
        face=U.round(U.rect(card,"Face",7,7,faceSize,faceSize,U.card),8)
        U.shade(face,U.card,U.dark,70)
        Art.draw(face,a.code,a.t,{artId=a.code})
        focus(a.x,a.y,true)
        draw()
    end
    function api.cycle()
        if not api.enabled or #hires==0 then return false end
        local _,index=find(hires,unit and unit.uid)
        local nextRow=hires[(index or 0)%#hires+1]
        local a=find(s.units,nextRow.uid)
        if not a then return false end
        selectHire(a,nextRow)
        return true
    end
    function api.place(uid,id)
        local a,r=find(s.units,uid),find(hires,uid)
        if not a or not r or r.role~="builder" or not table.find(C.units[a.code].builds,id) then
            note("Builder unavailable.")
            return
        end
        if a~=unit then selectHire(a,r) end
        choice,intent,proposal=id,nil,nil
        draw()
    end
    local function request(op,x,z)
        if not api.enabled or not row then return end
        send("unitOrder",row.uid,row.key,op,x,z,choice)
        choice,intent=nil,nil
        draw()
    end
    confirmBuild=U.button(layer,"Confirm build",12,y,178,44,function()
        local p=proposal
        if not p or not api.enabled or not row or row.role~="builder" or not unit
            or p.uid~=row.uid or p.key~=row.key or p.id~=choice then return end
        local reason=Sites.blocked(unit,p.x,p.z,s.units)
        if reason then note(reason) return end
        proposal=nil
        request("Build",p.x,p.z)
    end,U.mint,U.ink,16)
    confirmBuild.Visible=false
    confirmBuild.ZIndex=3
    cancelTarget=U.button(layer,"Cancel target",12,y,148,44,function()
        choice,intent=nil,nil
        draw()
    end,U.dark,U.sun,16)
    cancelTarget.Caption.Text="Cancel"
    targetHint=U.textAt(layer,"",168,y,148,44,17,U.text,U.bold,"left")
    targetHint.Name="Target instruction"
    targetHint.Active=false
    targetHint.Visible=false
    targetHint.ZIndex=3
    targetHint.TextStrokeTransparency=.15
    cancelTarget.Visible=false
    cancelTarget.ZIndex=3
    entry=U.button(layer,"My Units",12,y,168,44,api.cycle,U.dark,U.frost,16)
    entry.Visible=false
    if touchScale then
        for _,node in ipairs({entry,card,cancelTarget,confirmBuild,targetHint}) do
            local factor=Instance.new("UIScale")
            factor.Scale=touchScale
            factor.Parent=node
        end
        card.ZIndex=3
    end
    flip=U.button(card,"Next",w-139,4,62,42,api.cycle,U.card,U.text,15)
    local returnHero=U.button(card,"Hero",w-73,4,66,42,api.clear,U.dark,U.sun,16)
    local function button(i,name,cb)
        local stride=(w-10)/3
        local col=(i-1)%3
        local line=math.floor((i-1)/3)
        local b=U.button(card,name,7+col*stride,89+line*46,stride-4,44,cb,U.card,U.text,15)
        keys[i]=b
        return b
    end
    button(1,"Move",function() choice,intent=nil,"Move" draw() end)
    action=button(2,"Attack",function()
        if not row then return end
        choice=nil
        if row.role=="builder" then
            if not openShop(row.uid) then note("Builder menu unavailable. Select the builder again.") end
        else intent="Attack" draw() end
    end)
    repair=button(3,"Repair",function() choice,intent=nil,"Repair" draw() end)
    for i,op in {"Follow","Defend","Stop"} do button(i+3,op,function() request(op) end) end

    -- Keep the command surface above the persistent hero rack. Short
    -- landscape screens use one row, retaining all six original handlers.
    local lastTop,lastBottom
    function api.layout(top,bottom)
        if top==lastTop and bottom==lastBottom then return end
        lastTop,lastBottom=top,bottom
        local factor=touchScale or 1
        local y=math.max(0,top)
        compact=touchScale~=nil and bottom-y<184*factor+4
        local tight=compact and (W-24)/factor>=414 and bottom-y<137*factor+4
        if touchScale then
            if tight then factor=math.clamp((bottom-y-3)/96,touchScale*.76,touchScale) end
            card.UIScale.Scale=factor
        end
        local width=tight and math.min(510,(W-24)/factor) or w
        local height=tight and 96 or compact and 137 or 184
        local start=tight and 48 or 89
        if tight then
            title.Position,title.Size=UDim2.fromOffset(51,1),UDim2.fromOffset(113,22)
            hp.Position,hp.Size=UDim2.fromOffset(51,23),UDim2.fromOffset(113,21)
            stats.Position,stats.Size=UDim2.fromOffset(168,1),UDim2.fromOffset(width-311,22)
            status.Position,status.Size=UDim2.fromOffset(168,23),UDim2.fromOffset(width-311,21)
        else
            title.Position,title.Size=UDim2.fromOffset(66,4),UDim2.fromOffset(w-209,23)
            hp.Position,hp.Size=UDim2.fromOffset(66,27),UDim2.fromOffset(w-209,21)
            stats.Position,stats.Size=UDim2.fromOffset(66,47),UDim2.fromOffset(w-73,20)
            status.Position,status.Size=UDim2.fromOffset(9,67),UDim2.fromOffset(w-18,20)
        end
        flip.Position=UDim2.fromOffset(width-139,4)
        returnHero.Position=UDim2.fromOffset(width-73,4)
        faceSize=tight and 38 or 53
        if face then face.Size=UDim2.fromOffset(faceSize,faceSize) end
        y=math.max(0,math.min(y,bottom-height*factor-3))
        card.Position=UDim2.fromOffset(12,y)
        entry.Position=UDim2.fromOffset(12,math.max(0,math.min(top,bottom-44*factor-3)))
        cancelTarget.Position=entry.Position
        confirmBuild.Position=UDim2.fromOffset(12+156*(touchScale or 1),entry.Position.Y.Offset)
        targetHint.Position=confirmBuild.Position
        card.Size=UDim2.fromOffset(width,height)
        local cols=compact and 6 or 3
        local step=(width-10)/cols
        for i,key in keys do
            key.Position=UDim2.fromOffset(7+(i-1)%cols*step,start+math.floor((i-1)/cols)*46)
            key.Size=UDim2.fromOffset(step-4,44)
            key.Caption.Size=UDim2.fromOffset(step-14,42)
        end
    end

    function api.update(state,enabled,inspecting)
        api.inspecting=inspecting
        s,api.enabled=state,enabled or false
        hires=s.self.hires or {}
        if unit then
            local a,r=find(s.units,unit.uid),find(hires,unit.uid)
            if not a or not r or a.code~=unit.code then api.clear()
            else unit,row=a,r end
        end
        draw()
    end
    function api.actor() return unit end
    function api.click(best,x,z,order,touch)
        if not api.enabled or #hires==0 then return false end
        if choice then
            if hintX and (x-hintX)^2+(z-hintY)^2<38^2 then x,z=hintX,hintY end
            local sx,sz=Sites.point(x,z)
            if not sx then
                if proposal then proposal=nil draw() end
                note("Choose a site on the map.")
                return true
            end
            local reason=Sites.blocked(unit,sx,sz,s.units)
            if reason then
                if proposal then proposal=nil draw() end
                note(reason)
            elseif touch or proposal then
                proposal={x=sx,z=sz,id=choice,uid=row.uid,key=row.key}
                draw()
            else
                request("Build",sx,sz)
            end
            return true
        end
        local r=best and find(hires,best.uid)
        if r and not intent and (not order or touch) then selectHire(best,r) return true end
        if not unit then return false end
        if intent=="Repair" then
            if best and best.t==s.self.t and best.building and best.hp<best.maxHp then
                request("Repair",best.uid)
            else note("Select a damaged friendly building.") end
        elseif intent=="Move" then
            request("Move",x,z)
            return true,"Move"
        elseif best and best.uid==s.self.uid then api.clear()
        elseif best and best.t~=s.self.t and best.t>0 then
            if row.low then request("Attack",best.uid) else note("This worker does not attack.") end
        elseif intent=="Attack" then note("Select a visible enemy.")
        elseif best and (not order or touch) then
            -- Keep inspection and owned structure shops on their original route.
            api.clear()
            return false
        else
            request("Move",x,z)
            return true,"Move"
        end
        return true
    end
    return api
end
return Panel

