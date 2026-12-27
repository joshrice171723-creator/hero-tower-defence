    local function texture(encoded,width,height,offset)
        local enc=game:GetService("EncodingService")
        local raw=enc:DecompressBuffer(enc:Base64Decode(buffer.fromstring(encoded)),Enum.CompressionAlgorithm.Zstd)
        if offset then
            -- Remove matte pixels from the three reusable shields and stat icons.
            if offset==0 then
                for _,cy in {330,507,683} do
                    for y=cy-32,cy+33 do
                        for x=72,125 do
                            local dx=math.abs(x-98)
                            local dy=y-cy
                            if dx>21 or dy< -24+dx*.32 or dy>27-dx*.58 then
                                buffer.writeu8(raw,(y*width+x)*4+3,0)
                            end
                        end
                    end
                end
                for y=376,406 do
                    for x=291,444 do
                        if x<320 or x>=421 then
                            local off=(y*width+x)*4
                            local r,g,b=buffer.readu8(raw,off),buffer.readu8(raw,off+1),buffer.readu8(raw,off+2)
                            local signal=x<320 and (r-70) or (math.max(b,g)-125)
                            buffer.writeu8(raw,off+3,math.clamp(signal*4,0,255))
                        end
                    end
                end
            end
            local crest={{0,16},{35,50},{65,52},{101,44},{152,31},{157,34},{160,49},{215,49},{224,54},{660,55},{681,46},{748,46},{758,52},{808,100},{813,103}}
            local function boundary(x)
                for i=2,#crest do
                    local v=crest[i]
                    if x<=v[1] then
                        local u=crest[i-1]
                        return math.ceil(u[2]+(v[2]-u[2])*(x-u[1])/(v[1]-u[1]))
                    end
                end
                return 941
            end
            for i=0,width-1 do
                local x=math.abs(i+offset-836)
                local top=math.max(boundary(x),x>750 and x-703 or 0)
                local bottom=math.min(925-x,925)
                bottom=math.max(bottom,x<92 and 894 or 889,x>711 and 893 or 889)
                if x>757 then bottom=math.min(bottom,1651-x) end
                if x>812 then bottom=0 end
                for j=0,math.min(top-1,940) do buffer.writeu8(raw,(j*width+i)*4+3,0) end
                for j=bottom+1,940 do buffer.writeu8(raw,(j*width+i)*4+3,0) end
            end
        end
        local im=assert(game:GetService("AssetService"):CreateEditableImage({Size=Vector2.new(width,height)}))
        im:WritePixelsBuffer(Vector2.zero,Vector2.new(width,height),raw)
        root.Destroying:Once(function() im:Destroy() end)
        return Content.fromObject(im)
    end
    local freeArt={}
    local function illustrated(side)
        if not freeArt[side] then
            freeArt[side]=texture(side==1 and "__SUN__" or "__MOON__",1000,400)
        end
        return freeArt[side]
    end
    local function plates()
        return {texture("__LEFT__",836,941,0),texture("__RIGHT__",836,941,836)}
    end
