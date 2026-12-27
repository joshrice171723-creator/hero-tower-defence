# Applied only to the arena modules by extras.py.
if name=='DuelServer':
 before('    E.duelContact=function', '''    local resolveHit=E.hit
    function E.hit(a,b,amount,kind,...)
        if b and b.guardUntil and E.time<b.guardUntil and b.alive and b.inDuel
            and a and a.pos and a.t~=b.t and amount>0 and kind~="pure" then
            local delta=a.pos-b.pos
            local flat=V(delta.X,0,delta.Z)
            if flat.Magnitude>.01 and b.guardDir:Dot(flat.Unit)>=.5 then
                if not b.guardFlash and #m.fx<40 then
                    b.guardFlash=true
                    table.insert(m.fx,{kind="blocked",source=b.duelSlot,pos=b.pos,dir=b.guardDir})
                end
                return 0
            end
        end
        return resolveHit(a,b,amount,kind,...)
    end
''')
 before('            elseif action=="dash" then','''            elseif action=="guard" then
                if E.time<(t.guardAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time
                    or (u.dashSteps or 0)>0 or typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                local flat=V(a.X,0,a.Z)
                if flat.Magnitude<.05 then return end
                t.guardAt=E.time+3.5
                u.guardUntil,u.guardDir,u.guardFlash,u.chargeStart=E.time+.55,flat.Unit,false,nil
                if #m.fx<40 then table.insert(m.fx,{kind="guard",source=t.slot,pos=u.pos,dir=u.guardDir}) end
''')
 after('            if t.out or not u.alive then return end\n','''            if (u.guardUntil or 0)>E.time and action~="move" and action~="cancel" then return end
''')
 before('            packet.dash=', '''            packet.guard=math.max(0,(t.guardAt or 0)-(m.E and m.E.time or 0))
''')
if name=='DuelClient':
 after('local function effect(e)\n','''    if e.kind=="guard" or e.kind=="blocked" then
        local hit=e.kind=="blocked"
        local at=Map.offset+e.pos+V(0,2.7,0)
        local frame=CFrame.lookAt(at,at+e.dir)
        for i=-4,4 do
            local arc=frame*R(0,i*.23,0)*F(0,0,-3)
            local shard=gem(scene,V(.63,4-math.abs(i)*.45,.08),hit and gold or ice,arc,Enum.PartType.Block)
            shard.Transparency=hit and .36 or .74
            game:GetService("TweenService"):Create(shard,TweenInfo.new(hit and .24 or .55),
                {Transparency=1,Size=V(.58,.2,.06)}):Play()
            game.Debris:AddItem(shard,.56)
        end
        if hit and e.source==state.slot then
            buttons.combo.Text="BLOCKED" buttons.combo.TextColor3=gold
            buttons.combo.Visible=true buttons.comboUntil=os.clock()+.6
        end
        return
    end
''')
 before('    elseif k==keys.C then', '''    elseif k==keys.G and not bagOpen then send("guard",aim)
''')
 before('        local jump=text(screen,"Jump"', '''        buttons.guard=text(screen,"Guard",0,0,64,46,ice,function()send("guard",aim)end)
        buttons.guard.Position=UDim2.new(1,-148,1,-208)
        buttons.step=text(screen,"Dash",0,0,64,52,ice,function()send("dash",aim)end)
        buttons.step.Position=UDim2.new(1,-148,1,-148)
        buttons.view=text(screen,"View",0,0,58,44,ice,function()firstPerson=not firstPerson end)
        buttons.view.Position=UDim2.new(1,-164,0,7)
        buttons.hints.Visible=false
''')
 change('C  Step %s     Z / X  Assist %s     V  View     RMB  Charge",s.dash', 'G Guard %s   C Dash %s   Z/X Assist %s   V View   RMB Charge",s.guard>0 and math.ceil(s.guard).."s" or "",s.dash')
 before('    buttons.updateHero(active)', '''    if buttons.guard then
        buttons.guard.Text=s.guard>0 and ("Guard "..math.ceil(s.guard)) or "Guard"
        buttons.step.Text=s.dash>0 and ("Dash "..math.ceil(s.dash)) or "Dash"
        for _,control in {buttons.guard,buttons.step,buttons.view} do control.Visible=not bagOpen end
    end
''')
