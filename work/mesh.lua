        local fallback=model:GetChildren()
        task.defer(function()
            local built={}
            local ok,err=pcall(function()
                local Static=require(script.Parent.StaticArt)
                local enc=game:GetService("EncodingService")
                for _,str in packed[index] do
                    local b=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(str)),Enum.CompressionAlgorithm.Zstd)
                    local nv,nt,nc=buffer.readu16(b,0),buffer.readu16(b,2),buffer.readu16(b,4)
                    local m=assert(game:GetService("AssetService"):CreateEditableMesh())
                    local colors,pts,ids={},{},{}
                    local off=6
                    for i=0,nc-1 do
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
                        local k=colors[buffer.readu8(b,off+6)] off+=7
                        local n=(pts[d]-pts[a]):Cross(pts[c]-pts[a])
                        if n.Magnitude>0 then
                            local face=m:AddTriangle(ids[a],ids[d],ids[c])
                            local norm=m:AddNormal(n.Unit)
                            m:SetFaceNormals(face,{norm,norm,norm})
                            m:SetFaceColors(face,{k,k,k})
                        end
                    end
                    local p=Static.part({mesh=m},true)
                    table.insert(built,p)
                    p.Name="Blender stall"
                    p.Color=Color3.new(1,1,1)
                    p.CFrame=base*F(0,0,-7)*F(center)
                end
            end)
            if not ok or not model.Parent then
                for _,p in built do p:Destroy() end
                if not ok then warn("Stall fallback",err) end
                return
            end
            for _,p in fallback do hits[p]=nil p:Destroy() end
            for _,p in built do register(p) p.Parent=model end
            local sign=part("Inscription",F(0,9.69,-3.3),12.7,1.52,.035,ink)
            sign.Transparency=1
            inscription(sign,g.title,linen)
            for _,x in {-5.77,5.77} do
                local lamp=part("Lantern",F(x,7.32,-3),.28,.64,.28,linen,M.Neon)
                local light=Instance.new("PointLight",lamp)
                light.Color=rgb(255,180,95) light.Range=7 light.Brightness=1.3
            end
        end)
