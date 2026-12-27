local gui=game:GetService("GuiService")
local F,R=CFrame.new,CFrame.Angles
-- Preserve the existing idle. Lift only the poles that cross the foot plane.
local pole={HC06=.10,Hamg=.11,HC30=.11,H00S=.10,U008=.15,UC07=.06}
local function free(a,now,phase)
    return 0,0,0,pole[a.code] or 0,0
end

-- One slow inspection per cycle. The shoulder leads the lift and the
-- supporting hand settles last. Read the existing stand clock only.
local function pass(a,now,phase)
    local k=a.style
    local h=a.hand or 1
    local heavy=k=="axe" or k=="hammer"
    local angle=now*(heavy and 1.04 or 1.17)+phase
    local turn=.5+.5*math.cos(angle)
    local lift=.5+.5*math.cos(angle-.42)
    local settle=.5+.5*math.cos(angle-.91)
    turn=turn*turn*turn
    lift=lift*lift*lift
    settle=settle*settle*settle
    local yaw=-h*(.105*turn-.041*settle)
    local roll=h*.029*lift
    if k=="bow" then
        -- Static string and arrow stay fixed. Only turn the chest.
        return -.016*turn,.48*yaw,.42*roll,0,0
    end
    if (a.legs and a.legs.pairedGrip) or k=="crossbow" then
        local check=.083*lift
        return -.022*turn,.68*yaw,roll,check,check
    end
    if k=="staff" or k=="spell" then
        -- Lift the left shoulder with the pole instead of tipping it down.
        local raise=if a.code=="O00D" then .073 else .104
        return .012*lift,.72*yaw,h*.049*lift,raise*lift,.145*settle
    end
    if k=="fists" or k=="piston" then
        return -.035*turn,yaw,roll,.163*lift,.145*settle
    end
    if heavy then
        return -.018*turn+.019*lift,.82*yaw,h*.04*lift,.106*lift,.072*settle
    end
    if k=="gun" then
        return -.021*turn,.79*yaw,roll,.126*lift,.05*settle
    end
    return -.025*turn,yaw,roll,.15*lift,.088*settle
end

-- Showroom only. Add these angles to the resting pose, never to last frame.
local function legend(a,now,phase)
    local id=a.code
    local u=now*1.57+phase
    local rise,sway=math.sin(u),math.cos(u)
    local crest=(.5+.5*rise)^3
    if id=="HC10" then -- Coal: bank the blade, flare at the crest.
        return -.064+.043*crest,-.164+.055*sway,-.052+.029*rise,.29+.15*crest,.107-.054*sway
    elseif id=="EC02" then -- Seed: rooted staff, unfurl the open hand.
        return .037+.021*rise,.083+.032*sway,.026*sway,.064-.022*sway,.34+.182*crest
    elseif id=="HC24" then -- Forge: settle under the axe's weight.
        return -.108+.035*rise,.133-.041*sway,-.071-.022*rise,.37+.086*rise,.17-.066*sway
    elseif id=="HC33" then -- Feather: scan above the stationary bowstring.
        return .018+.019*rise,-.076+.057*sway,.034*rise,0,0
    elseif id=="EC14" then -- Fang: low stalking lean and a lifted signal hand.
        return -.056+.023*sway,-.145+.072*rise,-.053-.027*sway,.14+.046*sway,.227+.137*crest
    elseif id=="UC28" then -- Silk: alternate tension between pole and palm.
        return -.026+.026*rise,.112+.052*sway,.043*rise,.122+.067*rise,.323-.141*rise
    elseif id=="OC32" then -- Lantern: follow the suspended flame.
        return .017-.027*sway,-.082-.054*rise,-.045+.032*sway,.157+.059*sway,.267+.108*rise
    elseif id=="Udre" then -- Bat: unfold the cape side behind a raised sword.
        return .063+.021*rise,-.197-.063*sway,.055-.036*rise,.36+.122*rise,.20+.084*sway
    elseif id=="HC22" then -- Blood: a short pulse under the high guard.
        return -.058-.037*crest,.179+.036*sway,-.036-.04*crest,.423+.103*crest,.25-.072*rise
    elseif id=="Ulic" then -- Bone: keep the staff upright as the spell hand rises.
        return .049+.028*sway,.049-.061*rise,-.028*sway,.078+.022*rise,.427+.113*sway
    end
    return 0,0,0,0,0
end

local poleLift={H00U=.09,O00D=.16,OC04=.10,EC02=.03,EC14=.19,UC28=.07,Ulic=.04}
local gestures={Free=free,Pass=pass,Legendary=legend}
local function layer(j,delta,lift)
    if j then j.group:PivotTo(delta*j.group:GetPivot()*R(lift,0,0)) end
end

-- Only detailed social displays enter here, inside the existing six-pose budget.
return function(a,now,center,tier,idle)
    local still=gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true
    if still and a.galleryStill then
        a.idleDue=now+.25
        return
    end
    a.galleryStill=still
    local time=if still then 0 else now
    if still then a.idleDue=nil end
    idle(a,time,center)
    if still then a.idleDue=now+.25 end
    local gesture=gestures[tier]
    local r=a.legs
    if not gesture or not a.idling or not r.torso or not r.head then return end
    local pitch,yaw,roll,main,off=gesture(a,time,(a.motionId or 0)*2.39996)
    if tier=="Free" then
        if main~=0 then
            local arm=r.arms[a.hand].group
            arm:PivotTo(arm:GetPivot()*R(main,0,0))
        end
        return
    end
    if a.style=="staff" then main+=poleLift[a.code] or 0 end
    local root,hip=a.now,a.hip
    local upper=root*F(0,hip,0)*R(pitch,yaw,roll)*F(0,-hip,0)
    local delta=upper*root:Inverse()
    r.torso.group:PivotTo(upper*r.torso.at)
    layer(r.head,delta,-pitch*.4)
    -- The stand bow has independent string meshes. Keep both grips at rest.
    if a.style=="bow" then return end
    if r.pairedGrip then
        for _,joint in r.arms do
            joint.group:PivotTo(upper*joint.at*R(main,0,0))
        end
    else
        layer(r.arms[a.hand],delta,main)
        layer(r.arms[-a.hand],delta,off)
    end
end

