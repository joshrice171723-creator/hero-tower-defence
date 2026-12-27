    -- Scale the clone and its saved pose pivots together. Keep attack contacts at chest height.
    local factor=math.clamp(5.85/math.max(size.Y,1),.43,1.08)
    m:ScaleTo(m:GetScale()*factor)
    local visited={}
    local function scaleJoint(j)
        if type(j)~="table" or not j.at or not j.group or visited[j] then return end
        visited[j]=true
        j.at=F(j.at.Position*factor)*j.at.Rotation
    end
    for _,j in rig or {} do scaleJoint(j) end
    for _,j in rig and rig.arms or {} do scaleJoint(j) end
    size*=factor center*=factor
