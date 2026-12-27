function Crown.wingedSheet(host,archer)
    local sheet
    local ok,err=pcall(function()
        local codec=game:GetService("EncodingService")
        local raw=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring("__ARCHER_TEXTURE__")),Enum.CompressionAlgorithm.Zstd)
        local pixels=buffer.create(960*640*4)
        buffer.copy(pixels,0,raw,0,buffer.len(pixels))
        if archer then
            for y=0,232 do
                local dst=((y+68)*960+48)*4
                local src=buffer.len(pixels)+y*302*4
                for x=0,301 do
                    local a=math.min(1,x/12,(301-x)/28,y/14,(232-y)/12)
                    for c=0,2 do
                        local j=dst+4*x+c
                        local bg=buffer.readu8(pixels,j)
                        buffer.writeu8(pixels,j,bg+(buffer.readu8(raw,src+4*x+c)-bg)*a)
                    end
                end
            end
        end
        local size=Vector2.new(960,640)
        sheet=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
        sheet:WritePixelsBuffer(Vector2.zero,size,pixels)
    end)
    if not ok or not host.Parent then
        if sheet then sheet:Destroy() end
        if not ok then warn("Winged panel artwork unavailable",err) end
        return nil
    end
    host.Destroying:Once(function() sheet:Destroy() end)
    return Content.fromObject(sheet)
end
