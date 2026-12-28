-- Duel-only foley. Consume replicated state, never predict a hit from input.
local SFX={}
local attack={blade="sword",heavy="axe",staff="staff",shot="cannon"}
local magic={frost="ice_spell",ember="ember",portal="portal",fault="stomp",halo="aura_on"}
-- Local Studio has no published universe. Shape short sections of bundled sounds
-- with pitch ramps and EQ. Authorized sessions use the project's reviewed cues.
-- source, gain, starting and ending speed, seconds, low/mid/high gain
local clips={
    draw={"action_get_up.mp3",.24,.56,1.35,.30,-15,3,-4},
    tension={"action_footsteps_plastic.mp3",.12,.73,1.67,.21,-20,-4,5},
    bow={"action_jump.mp3",.23,1.86,.92,.18,-17,2,4},
    snap={"action_jump_land.mp3",.12,2.15,1.32,.10,-12,1,5},
    sword={"action_jump.mp3",.19,1.12,2.05,.19,-15,1,4},
    axe={"action_jump.mp3",.26,.95,.56,.26,4,1,-6},
    hit={"action_jump_land.mp3",.26,1.15,.76,.21,4,1,-2},
    block={"action_get_up.mp3",.24,2.48,1.92,.16,-18,2,6},
    staff={"impact_water.mp3",.16,1.36,2.5,.26,-18,1,5},
    ice_spell={"impact_water.mp3",.18,2.45,1.72,.32,-16,-2,6},
    ember={"impact_explosion_03.mp3",.12,1.97,1.21,.34,0,2,1},
    portal={"impact_water.mp3",.16,.65,1.42,.39,1,1,-1},
    aura_on={"action_get_up.mp3",.17,1.33,2.32,.30,-12,1,4},
    stomp={"impact_explosion_03.mp3",.13,1.21,.69,.33,3,0,-6},
    cannon={"impact_explosion_03.mp3",.13,2.3,1.67,.18,-2,1,2},
}

function SFX.route(history,s,forms,families,play)
    for slot,h in s.fighters do
        local last=history[slot]
        local form=forms[h.code]
        local bow=form and form[4]=="bow"
        local same=last and last.code==h.code
        local drawing=bow and not h.out and (h.wind~=nil or h.charging~=nil)
        if drawing and not (same and last.drawing) then play("draw",h.pos,slot) end
        if same and form and h.strike>last.strike then
            play(bow and "bow" or attack[form[1]],h.pos,slot)
        elseif same and h.missed and not last.missed and h.melee then
            play("sword",h.pos,slot)
        end
        history[slot]={code=h.code,strike=h.strike,drawing=drawing,missed=h.missed}
    end
    for _,cue in s.cues or {} do
        local h=s.fighters[cue.source]
        if h and h.code==cue.sourceCode then
            play(magic[families[cue.code]] or "staff",cue.pos,cue.source)
        end
    end
    for _,e in s.fx or {} do
        if e.kind=="blocked" then
            play("block",e.pos,e.source)
        elseif e.kind=="contact" and e.amount>0 then
            play("hit",e.target,e.victim)
        end
    end
end

function SFX.new(forms,families,offset)
    local feedback=require(script.Parent.Feedback)
    local tween=game:GetService("TweenService")
    local debris=game:GetService("Debris")
    local history,voices,ready={},{},{}
    local function silence()
        for _,owner in voices do owner:Destroy() end
        table.clear(voices)
        table.clear(ready)
    end
    local function layer(key,pos)
        local spec=clips[key]
        for i=#voices,1,-1 do
            if not voices[i].Parent then table.remove(voices,i) end
        end
        if #voices>=10 then return end
        local at=Instance.new("Attachment")
        at.Name="Duel "..key
        at.Parent=workspace.Terrain
        at.WorldPosition=pos
        table.insert(voices,at)
        local sound=Instance.new("Sound")
        sound.SoundId="rbxasset://sounds/"..spec[1]
        sound.Volume=spec[2]
        sound.PlaybackSpeed=spec[3]
        sound.RollOffMode=Enum.RollOffMode.Linear
        sound.RollOffMinDistance=22
        sound.RollOffMaxDistance=95
        sound.Parent=at
        local eq=Instance.new("EqualizerSoundEffect")
        eq.LowGain,eq.MidGain,eq.HighGain=spec[6],spec[7],spec[8]
        eq.Parent=sound
        if key=="draw" or key=="staff" or key=="ice_spell" or key=="block" then
            local echo=Instance.new("EchoSoundEffect")
            echo.Delay=key=="draw" and .012 or .048
            echo.Feedback=.31 echo.WetLevel=-9
            echo.Parent=sound
        end
        local life=spec[5]
        debris:AddItem(at,life+.04)
        sound:Play()
        tween:Create(sound,TweenInfo.new(life,Enum.EasingStyle.Linear),{PlaybackSpeed=spec[4]}):Play()
        tween:Create(sound,TweenInfo.new(.06,Enum.EasingStyle.Linear,Enum.EasingDirection.Out,0,false,life-.06),{Volume=0}):Play()
    end
    local function play(key,point,slot)
        if not key or not point or not slot or script.Parent:GetAttribute("SoundsOn")==false then return end
        local id=key..slot
        local now=os.clock()
        if (ready[id] or 0)>now then return end
        ready[id]=now+.09
        local pos=offset+point+Vector3.new(0,2.4,0)
        if key=="draw" then
            layer("draw",pos)
            layer("tension",pos)
        elseif key=="block" or key=="hit" or key=="ember" then
            layer(key,pos)
        elseif not feedback.cue(key,pos) then
            layer(key,pos)
            if key=="bow" then layer("snap",pos) end
        end
    end
    local function reset()
        silence()
        table.clear(history)
    end
    local listener=script.Parent:GetAttributeChangedSignal("SoundsOn"):Connect(silence)
    script.Destroying:Connect(function() listener:Disconnect() reset() end)
    return {
        sync=function(s) SFX.route(history,s,forms,families,play) end,
        reset=reset,
    }
end
return SFX
