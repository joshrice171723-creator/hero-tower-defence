"""Client battle visuals. Preserve the existing six-part pool and shot clock."""
def patch(data: bytes) -> bytes:
    def swap(old, new):
        nonlocal data
        old, new = old.encode(), new.encode()
        assert data.count(old)==1, (old[:60],data.count(old))
        data=data.replace(old,new)
    def span(a,b,new):
        i=data.index(a.encode())
        k=data.index(b.encode(),i)
        swap(data[i:k].decode(),new)
    swap('local function paint(p,f,size,color,alpha)\n    p.CFrame=f','''local function paint(p,f,size,color,alpha)
    p.Shape=Enum.PartType.Block
    p.CFrame=f''')
    swap('local function slash(j,age)', '''-- Ellipsoid sections overlap along the sampled cutting edge.
local function blade(p,at,w,length,tint,fade)
    p.Shape=Enum.PartType.Ball
    p.Material=Enum.Material.Neon
    p.Size=V(.42*w,1.82*w,length*1.24+.14)
    p.CFrame=at
    p.Color=tint
    p.Transparency=fade
end
local function slash(j,age)''')
    swap('paint(j.parts[i],CFrame.lookAt((old+tip)*.5,tip),V(w,w*.58,length+.075),','blade(j.parts[i],CFrame.lookAt((old+tip)*.5,tip),w,length,')
    swap('paint(j.parts[i],at,V(width*.64,width,(tip-edge).Magnitude+.1),','blade(j.parts[i],at,width,(tip-edge).Magnitude,')
    span('    -- Tower shots retain their own muzzle','-- A launch/arrival accent','''    -- Crystal bolt with a brass collar and paired swept vanes.
    local s=launchScale(j.a)
    j.scale=s
    local r=math.min(s,.32+j.length*t*.26)
    local quiet=castGui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local bank=f*R(0,0,if quiet then .65 else .65+4*t)
    local head=bank*F(0,0,1.25*r)
    solid(p[1],ball,metal,head,V(1.51,1.51,2.46)*r,steel,0)
    solid(p[2],cylinder,metal,head*R(0,math.pi/2,0),V(.45,1.72,1.72)*r,brass,0)
    for i=1,2 do
        local fin=head*R(0,0,i*math.pi)
        solid(p[2+i],wedge,glow,fin*F(0,.74*r,.46*r)*R(.24,0,0),
            V(.45,1.19,2.98)*r,c,.08)
        if t<.31 and not quiet then
            local center=j.a
            local crystal=j.crystal
            if crystal and crystal:IsDescendantOf(workspace) then
                if crystal:IsA("Attachment") then center=crystal.WorldPosition
                elseif crystal:IsA("BasePart") then center=crystal.Position end
            end
            local k=t/.31
            local spark=F(center)*R(0,math.pi*i+k*1.6,.64)*F(0,0,2.2*(1-k))
            solid(p[4+i],wedge,glow,spark,V(.48,.94,1.41)*s,c,.16+.84*k)
        else
            local q=math.max(0,t-.055*i)
            local at=point(j,q,rise)
            bead(p[4+i],F(at),(1.51-.47*i)*r,if i==1 then hot else c,.18+.21*i)
        end
    end
    Ribbon.wake(j,t,rise,c)
    return true
end

''')
    swap('local function draw(j,now)','''-- A banked crescent contracts into the reported melee point.
local function meleeArc(j,age)
    local u=age/.29
    if u>=1 then return false end
    local delta=j.b-j.a
    local yaw=if delta.Magnitude>.1 then math.atan2(-delta.X,-delta.Z) else j.b.X*.37
    local frame=F(j.b)*R(0,yaw,-.52)
    local quiet=castGui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")
    local sweep=if quiet then .5 else math.min(1,u*2.6)
    local fade=math.max(0,(u-.32)/.68)
    for i=1,4 do
        local angle=-1.55+1.76*sweep+(i-2.5)*.46
        local arc=frame*F(0,0,3.25)*R(0,angle,0)*F(0,0,-3.25)*R(.12,math.pi/2,.49)
        blade(j.parts[i],arc,if i==2 or i==3 then .81 else .37,1.64,
            if i==4 then hot else j.team,.09+.91*fade)
    end
    for i=5,6 do
        local k=math.clamp((u-.21)/.79,0,1)
        local scatter=if quiet then .4 else 1-(1-k)^2
        local at=frame*R(0,(i-5.5)*2.31,0)*F(0,3*k*(1-k),-scatter*2.9)*R(.58+k,0,.7)
        solid(j.parts[i],wedge,glow,at,V(.4,.68,2.03-1.8*k),j.color,if k==0 then 1 else .1+.9*k)
    end
    return true
end
local function draw(j,now)''')
    swap('    if j.veil and age<j.travel then','''    if key=="melee" and not j.source and not j.legend then return meleeArc(j,age) end
    if j.veil and age<j.travel then''')
    swap('paint(p,at,V(.56,.56,.45+2.7*pulse),','solid(p,wedge,if i%3==0 then metal else glow,at,V(.44,.88,.45+2.7*pulse),')
    swap('''        paint(p[1],roll,V(1.24,1.24,1.24),ink,.04)''','''        solid(p[1],ball,matte,roll,V(1.78,1.78,1.78),ink,.21)''')
    span('        paint(p[2],roll*R(.64,.68,0)','        return true','''        bead(p[2],roll*F(0,0,-.47),1.32,c,.03)
        for i=1,2 do
            local wing=roll*R(0,0,i*math.pi)
            solid(p[2+i],wedge,glow,wing*F(0,1,.42)*R(.34,0,0),V(.37,.98,1.74),j.team,.09)
            solid(p[4+i],ball,glow,wing*F(0,.64,.48+len*.32)*R(-.21,0,0),
                V(.34,.64,.19+len*.64),c,.26+.42*t)
        end
''')
    swap('    local u=math.max(0,t-.41)\n    local function point(q)','''    -- Bound the wake in world units even on long cross-lane flights.
    local u=math.max(0,t-math.min(.34,11/math.max(1,j.length)))
    local function point(q)''')
    swap('if j.link and u<.21 then\n        local weight=1-u/.21','if j.link and u<.21 and (j.link-tail).Magnitude<5 then\n        local weight=1-u/.21')
    swap('local p=part(parent,V(.27,.27,1.8),CFrame.lookAt(start,finish+V(0,.001,0)),col,neon)','''local aim=if (finish-start).Magnitude>.01 then CFrame.lookAt(start,finish) else cf(start)
        local p=part(parent,V(1.21,1.21,2.04),aim,col,neon,"s")
        local a,b=Instance.new("Attachment"),Instance.new("Attachment")
        a.Position,b.Position=V(-.53,0,0),V(.53,0,0)
        a.Parent,b.Parent=p,p
        local trail=Instance.new("Trail")
        trail.Attachment0,trail.Attachment1=a,b
        trail.FaceCamera=true
        trail.Color=ColorSequence.new(col,col:Lerp(rgb(53,42,93),.68))
        trail.Lifetime=.065
        trail.WidthScale=NumberSequence.new(1,0)
        trail.Transparency=NumberSequence.new(.24,1)
        trail.Parent=p''')
    swap('local b=part(parent,V(.42,.83,.42),cf(finish),col,neon)','local b=part(parent,V(.46,1.32,.79),cf(finish)*rot(.56,i*2.4,.68),col,neon,"w")')
    swap('V(s*.28,s*.3,s*2.12),Enum.PartType.Block','V(s*.41,s*.64,s*2.12),Enum.PartType.Wedge')
    swap('V(s*.7,s*.7,s*1.8),Enum.PartType.Block','V(s*.81,s*.91,s*1.8),Enum.PartType.Wedge')
    swap('V(s*.36,s*.36,s*2.5),Enum.PartType.Block','V(s*.74,s*.74,s*2.5),Enum.PartType.Ball')
    swap('    orb.Transparency=.19','''    orb.Transparency=.38
    orb.Material=Enum.Material.SmoothPlastic''')
    swap('dimensions*.55,facing*spin,spec.accent,kind','dimensions*V(.72,.72,1.11),facing*spin,spec.accent,kind')
    swap('            job.core.CFrame=pose\n','''            local phase=if job.still then 0 else t*4.3
            job.core.CFrame=pose*R(0,0,phase)
            job.orb.Transparency=.38+.13*math.sin(phase*2)\n''')
    swap('        if fang then\n            part.Size=V(.39,.34,2.35)','''        part.Shape=Enum.PartType.Wedge
        if not bright then part.Material=Enum.Material.Metal end
        if fang then
            part.Size=V(.45,.69,2.35)''')
    return data

