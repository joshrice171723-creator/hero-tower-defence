-- The shield and both stalls use the same packed, vertex-coloured mesh format.
local function packedParts(owner,chunks,skipFlag,place)
    local rgb=Color3.fromRGB
    local built,pending={},{}
    local ok,err=pcall(function()
        local Static=require(script.Parent.StaticArt)
        local enc=game:GetService("EncodingService")
        for _,str in chunks do
            local b=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(str)),Enum.CompressionAlgorithm.Zstd)
            local nv,nt,nc=buffer.readu16(b,0),buffer.readu16(b,2),buffer.readu16(b,4)
            local m=assert(game:GetService("AssetService"):CreateEditableMesh())
            pending.mesh=m
            local colors,pts,ids={},{},{}
            local off=6
            local flagColor
            for i=0,nc-1 do
                if skipFlag and buffer.readu8(b,off)==197 and buffer.readu8(b,off+1)==34 and buffer.readu8(b,off+2)==52 then flagColor=i end
                colors[i]=m:AddColor(rgb(buffer.readu8(b,off),buffer.readu8(b,off+1),buffer.readu8(b,off+2)),1)
                off+=3
            end
            local lo,hi=V(100,100,100),V(-100,-100,-100)
            for i=0,nv-1 do
                local v=V(buffer.readi16(b,off),buffer.readi16(b,off+2),buffer.readi16(b,off+4))/1000
                pts[i]=v lo=lo:Min(v) hi=hi:Max(v) off+=6
            end
            local center=(lo+hi)/2
            for i=0,nv-1 do ids[i]=m:AddVertex(pts[i]-center) end
            for i=1,nt do
                local a,d,c=buffer.readu16(b,off),buffer.readu16(b,off+2),buffer.readu16(b,off+4)
                local slot=buffer.readu8(b,off+6) off+=7
                if slot==flagColor then continue end
                local k=colors[slot]
                local n=(pts[d]-pts[a]):Cross(pts[c]-pts[a])
                if n.Magnitude>0 then
                    local face=m:AddTriangle(ids[a],ids[d],ids[c])
                    local norm=m:AddNormal(n.Unit)
                    m:SetFaceNormals(face,{norm,norm,norm})
                    m:SetFaceColors(face,{k,k,k})
                end
            end
            local p=Static.part(pending,true)
            table.insert(built,p)
            pending.part=nil
            local editable=pending.mesh
            if editable then
                p.Destroying:Once(function() editable:Destroy() end)
                pending.mesh=nil
            end
            if not owner.Parent then return end
            p.Color=Color3.new(1,1,1)
            place(p,center)
        end
        assert(#built>0,"No mesh chunks")
    end)
    if not ok or not owner.Parent then
        if pending.mesh then pending.mesh:Destroy() end
        if pending.part then pending.part:Destroy() end
        for _,p in built do p:Destroy() end
        if not ok then warn(owner.Name.." mesh fallback",err) end
        return nil
    end
    return built
end

local function mountCrest(root)
    local F,R=CFrame.new,CFrame.Angles
    local base=F(0,31,-Plaza.center/16-22)
    local scale=2.1
    local model=Instance.new("Model")
    model.Name="Hero Wars shield"
    model.WorldPivot=CFrame.identity
    model.Parent=root
    task.defer(function()
        local parts=packedParts(model,packed[3],false,function(p,center)
            p.Name="Shield"
            p.Anchored=true
            p.CanCollide,p.CanQuery,p.CanTouch=false,false,false
            p.CastShadow=false
            p.Size*=scale
            p.CFrame=F(center*scale)
        end)
        if not parts then model:Destroy() return end
        for _,p in parts do p.Parent=model end
        local function swivel()
            local yaw=math.rad(10)*math.sin(os.clock()*.42)
            model:PivotTo(base*R(0,yaw,0)*R(math.rad(11),0,0))
        end
        swivel()
        local fallback=root:FindFirstChild("Hero Wars fallback")
        if fallback then fallback:Destroy() end
        local motion=game:GetService("RunService").Heartbeat:Connect(swivel)
        model.Destroying:Once(function() motion:Disconnect() end)
    end)
end
