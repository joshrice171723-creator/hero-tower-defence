-- Original-resolution YCoCg. Each color pair is shared by four pixels.
-- The Cg and Co planes follow the full-size row-delta luminance plane.
local function unpackImage(data,w,h,pause)
    local stride=w+w%2
    local total=stride*h
    local count=stride*math.ceil(h/2)/2
    local alpha=total+2*count
    assert(w>=1 and h>=1 and (buffer.len(data)==alpha or buffer.len(data)==alpha+w*h),"Invalid texture size")
    local out=buffer.create(w*h*4)
    local c=total
    local function rgba(y,dr,dg,db)
        return 4278190080+math.clamp(y+dr,0,255)
            +math.clamp(y+dg,0,255)*256+math.clamp(y+db,0,255)*65536
    end
    for row=0,h-1,2 do
        local last=row+1==h
        local u,v=0,0
        if pause and row%32==0 then pause() end
        local i=row*w
        for x=row*stride,(row+1)*stride-1,2 do
            local co=buffer.readi8(data,c)
            local cg=buffer.readi8(data,c+count)
            local dr,db=co-cg,-cg-co
            local bias=4278190080+dr+cg*256+db*65536
            local low=-math.min(dr,cg,db)
            local high=255-math.max(dr,cg,db)
            c+=1
            u=bit32.band(u+buffer.readu8(data,x),255)
            buffer.writeu32(out,i*4,(if u>=low and u<=high then bias+u*65793 else rgba(u,dr,cg,db)))
            u=bit32.band(u+buffer.readu8(data,x+1),255)
            if w==stride or i+1<(row+1)*w then
                buffer.writeu32(out,i*4+4,(if u>=low and u<=high then bias+u*65793 else rgba(u,dr,cg,db)))
            end
            if not last then
                local j=x+stride
                v=bit32.band(v+buffer.readu8(data,j),255)
                buffer.writeu32(out,(i+w)*4,(if v>=low and v<=high then bias+v*65793 else rgba(v,dr,cg,db)))
                v=bit32.band(v+buffer.readu8(data,j+1),255)
                if w==stride or i+1<(row+1)*w then
                    buffer.writeu32(out,(i+w)*4+4,(if v>=low and v<=high then bias+v*65793 else rgba(v,dr,cg,db)))
                end
            end
            i+=2
        end
    end
    if buffer.len(data)>alpha then
        for row=0,h-1 do
            if pause and row%64==0 then pause() end
            for j=row*w,(row+1)*w-1 do
                buffer.writeu8(out,j*4+3,buffer.readu8(data,alpha+j))
            end
        end
    end
    return out
end
return unpackImage
