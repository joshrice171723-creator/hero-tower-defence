"""Patch the v03.33 World module in place before the release is assembled."""
effects = r"""
-- Vents live in the same folders as the streamed foliage.
local vents={}
local acid=rgb(48,255,19)
local function breathe(focus)
    local now=os.clock()
    local lights=0
    for anchor,v in vents do
        if not anchor.Parent then vents[anchor]=nil continue end
        local offset=anchor.WorldPosition-focus
        local d=offset.X^2+offset.Z^2
        local near=d<85^2
        local pulse=.5+.5*math.sin(now*3.7+v.phase+.42*math.sin(now*6+v.phase))
        v.flame.Enabled=near
        v.ember.Enabled=near
        v.glow.Transparency=.74-.31*pulse
        local lit=d<42^2 and lights<5
        v.light.Enabled=lit
        if lit then
            lights+=1
            v.light.Brightness=1.5+pulse*2.8
        end
    end
end
local function vent(core,glow,phase)
    local a=Instance.new("Attachment")
    a.Name="Fel vent"
    a.Position=V(0,.18,0)
    a.Parent=core
    local light=Instance.new("PointLight")
    light.Enabled=false
    light.Color=acid
    light.Range=9
    light.Parent=a
    local function plume(sparks)
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Texture="rbxasset://textures/particles/"..(if sparks then "sparkles_main.dds" else "fire_main.dds")
        e.Color=ColorSequence.new(rgb(207,255,68),rgb(0,255,74))
        e.LightEmission=1
        e.LightInfluence=0
        e.Size=if sparks then NumberSequence.new(.42,.04) else NumberSequence.new(3.6,.35)
        e.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.72),NumberSequenceKeypoint.new(.17,if sparks then .04 else .21),
            NumberSequenceKeypoint.new(.64,.52),NumberSequenceKeypoint.new(1,1)})
        e.Lifetime=if sparks then NumberRange.new(.85,1.54) else NumberRange.new(.48,.87)
        e.Speed=if sparks then NumberRange.new(3,6) else NumberRange.new(1,3)
        e.Rate=if sparks then 4 else 10
        e.SpreadAngle=Vector2.new(24,21)
        e.RotSpeed=NumberRange.new(-62,62)
        e.Acceleration=V(1,2,0)
        e.Parent=a
        return e
    end
    vents[a]={flame=plume(false),ember=plume(true),light=light,glow=glow,phase=phase}
end
local function meadow(x,z,seed)
    if not verdant or blight(x,z) then return end
    local r=Random.new(seed)
    local bloom=if seed%3==0 then rgb(244,153,121) else rgb(255,221,82)
    for i=1,4 do
        local u,v=x+r:NextNumber(-3,3),z+r:NextNumber(-2,2)
        local y=Surface.height(u,v)
        if not y then continue end
        local f=CF(u,y,v)*rot(0,r:NextNumber(-pi,pi),0)
        local h=r:NextNumber(.48,1.18)
        for k=-1,1 do
            part("Sedge",f*rot(0,k*1.7,.44*k)*CF(0,h*.39,0),.21,h,.38,
                rgb(65,138,42):Lerp(rgb(193,224,67),(k+1)/2),M.Grass,"WedgePart")
        end
        if i<4 then
            local head=part("Wildflower",f*CF(0,h*.94,0),.59,.36,.59,bloom,M.SmoothPlastic)
            head.Shape=Enum.PartType.Ball
        end
    end
end
"""

def patch(data:bytes)->bytes:
    a=data.index(b'<![CDATA[',data.index(b'<string name="Name">World</string>'))+9
    b=data.index(b']]>',a)
    s=data[a:b].decode()
    def edit(old,new):
        nonlocal s
        assert s.count(old)==1,old
        s=s.replace(old,new)
    edit('local function rupture(',effects+'\nlocal function rupture(')
    edit('local function vein(a,b,w)','''local fed=false
    local function vein(a,b,w)
        if not blight(a.X,a.Z) or not blight(b.X,b.Z) then return end''')
    i=s.index('        part("Fault"')
    j=s.index('    end\n    local p=V(x,0,z)',i)
    s=s[:i]+'''        part("Scorched lip",f,w*3.7,.046,len+.34,rgb(15,17,20),M.Basalt)
        local core=part("Soulfire",f+V(0,.032,0),w,.042,len+.18,acid,M.Neon)
        if not fed and w>.51 then
            fed=true
            local glow=part("Spill",f+V(0,.057,0),w*3.1,.023,len+.36,rgb(35,255,14),M.Neon)
            glow.Transparency=.64
            part("White heat",f+V(0,.081,0),w*.39,.024,len,rgb(211,255,91),M.Neon)
            vent(core,glow,seed%71)
        elseif w>.48 then
            part("Cinder",f*CF(w*1.57,.09,0)*rot(.12,.39,.26),w,.48,len*.64,rgb(43,39,44),M.Slate,"WedgePart")
        end
'''+s[j:]
    edit('.12+.32*math.sin(j*pi/6)', '.09+.61*math.sin(j*pi/6)')
    edit('vein(p,tip,.18)','vein(p,tip,.29)')
    edit('        table.clear(pending)\n        elapsed=1','        table.clear(vents)\n        table.clear(pending)\n        elapsed=1')
    edit('local vp=camera.ViewportSize','if verdant then breathe(focus) end\n            local vp=camera.ViewportSize')
    edit('    local dice=Random.new(27293)','''    local meadowDice=Random.new(92722)
    for x=-368,368,24 do
        for z=-368,368,22 do
            local a,b=x+meadowDice:NextNumber(-8,8),z+meadowDice:NextNumber(-6,6)
            if not blight(a,b) then detail(a,b,meadow,meadowDice:NextInteger(1,9999999)) end
        end
    end
    local dice=Random.new(27293)''')

    edit('if wave>-.3 and Pilot.whitepineZone','if not verdant and wave>-.3 and Pilot.whitepineZone')
    edit('rgb(106,86,115) else rgb(190,154,97)','rgb(79,73,75) else rgb(208,163,97)')
    edit('rgb(81,72,71) else rgb(170,178,122)','rgb(73,67,79):Lerp(rgb(99,92,82),t) else rgb(163,159,117):Lerp(rgb(206,189,143),t)')
    edit('rgb(39,33,32):Lerp(rgb(72,61,56),t) else rgb(68,145,49):Lerp(rgb(137,189,69),t)','rgb(27,24,34):Lerp(rgb(62,55,59),t) else rgb(54,138,54):Lerp(rgb(149,208,72),t)')
    edit('rgb(116,71,127):Lerp(rgb(155,229,68),t^5)','rgb(77,71,69):Lerp(rgb(128,255,37),t^3)')
    return data[:a]+s.encode()+data[b:]

if __name__=='__main__':
    from pathlib import Path
    data=patch(Path('outputs/Hero Tower Defence v03.33.rbxlx').read_bytes())
    Path('work/greenfire-test.luau').write_bytes(data.split(b'<string name="Name">World</string>')[1].split(b'<![CDATA[')[1].split(b']]>')[0])

