-- Client only. Anchor is the winning hero's center in world space.
return function(anchor,style,atlas,reducedMotion)
    if reducedMotion or (style~="Crownflight" and style~="Sunthread") then return end
    local center=anchor+Vector3.new(0,4.5,0)
    local holder=Instance.new("Part")
    holder.Name="Crownflight"
    holder.Transparency=1
    holder.Size=Vector3.new(.1,.1,.1)
    holder.Anchored=true
    holder.CanCollide=false
    holder.CanTouch=false
    holder.CanQuery=false
    holder.CFrame=CFrame.new(center)
    holder.Parent=workspace
    game:GetService("Debris"):AddItem(holder,1.7)
    local root=Instance.new("Attachment",holder)
    local light=Instance.new("PointLight",root)
    light.Color=Color3.fromRGB(255,192,79)
    light.Range=10
    light.Brightness=1.6
    game:GetService("TweenService"):Create(light,TweenInfo.new(1),{Brightness=0}):Play()
    if style=="Crownflight" and atlas then
        local e=Instance.new("ParticleEmitter")
        e.Enabled=false
        e.Texture=atlas
        e.FlipbookLayout=Enum.ParticleFlipbookLayout.Grid4x4
        e.FlipbookMode=Enum.ParticleFlipbookMode.OneShot
        e.FlipbookStartRandom=false
        e.LightEmission=.65
        e.LightInfluence=0
        e.Brightness=1.4
        e.Speed=NumberRange.new(0)
        e.Lifetime=NumberRange.new(16/12)
        e.Size=NumberSequence.new(7)
        e.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.15,0),NumberSequenceKeypoint.new(.69,0),NumberSequenceKeypoint.new(1,1)})
        e.Parent=root
        e:Emit(1)
    end
    local strands={}
    for i=1,6 do
        local a,b=Instance.new("Attachment",holder),Instance.new("Attachment",holder)
        local trail=Instance.new("Trail")
        trail.Attachment0,trail.Attachment1=a,b
        trail.LightEmission=.9
        trail.Lifetime=.22
        trail.Color=ColorSequence.new(Color3.fromRGB(255,218,101),Color3.fromRGB(68,229,238))
        trail.Transparency=NumberSequence.new(.12,1)
        trail.WidthScale=NumberSequence.new(1,0)
        trail.Parent=holder
        strands[i]={a,b}
    end
    local start=os.clock()
    local connection
    connection=game:GetService("RunService").RenderStepped:Connect(function()
        local t=(os.clock()-start)/1.1
        if not holder.Parent or t>=1 then connection:Disconnect() return end
        for i,pair in strands do
            local theta=i*math.pi/3+t*3
            local radius=.12+math.sin(t*math.pi)*(2.25+i*.12)
            local pos=Vector3.new(math.cos(theta)*radius,-3.7+t*(4.7+i*.14),math.sin(theta)*radius)
            pair[1].Position=pos
            pair[2].Position=pos+Vector3.new(0,.16*math.sin(t*math.pi),0)
        end
    end)
    return holder
end
