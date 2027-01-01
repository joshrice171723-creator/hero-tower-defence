--!native
-- Three levels of integer 5/3 lifting. Each layer stores horizontal,
-- vertical, then diagonal details. Alpha, when present, is byte-exact.
local function unpackImage(data,w,h,pause,scale)
    scale=scale or 1
    assert(scale==1 or scale==2 or scale==4 or scale==8,"Bad scale")
    assert(w>=1 and h>=1 and w<=2048 and h<=2048 and w%1==0 and h%1==0,"Bad image dimensions")
    local floor,clamp=math.floor,math.clamp
    local W,H=math.ceil(w/16)*16,math.ceil(h/16)*16
    local total=4+(W*H*3/2)*65/64
    local len=buffer.len(data)
    assert((len==total or len==total+w*h) and buffer.readu16(data,0)==13655 and buffer.readu8(data,2)==51,"Bad painting")
    local quality=buffer.readu8(data,3)
    assert(quality>=3 and quality<=64,"Bad precision")
    local alpha=len>total
    local offset=4
    local function plane(width,height,step)
        local x,y=width/8,height/8
        local low=buffer.create(x*y*2)
        buffer.copy(low,0,data,offset,x*y*2)
        offset+=x*y*2
        for _,q in {math.max(2,floor(step*2/5)),math.max(3,floor(step*3/5)),step} do
            if x==width/scale then
                -- A coarse preview needs only the coarser frequency bands.
                offset+=width*height-x*y
                break
            end
            local n=x*y
            local inter=buffer.create(8*n)
            local result=buffer.create(8*n)
            -- Reconstruct columns. Store both halves together for each row.
            for i=0,x*2-1 do
                if pause and i%8==0 then pause() end
                local left=i<x
                local base=if left then i else i-x
                local src=offset+base
                local detail=src+(if left then n else 2*n)
                local dest=i*2
                local prevD=buffer.readi8(data,detail)*q
                local prevL=0
                for j=0,y-1 do
                    local ix=j*x
                    local d=buffer.readi8(data,detail+ix)*q
                    local s=if left then buffer.readi16(low,2*(ix+base)) else buffer.readi8(data,src+ix)*q
                    local l=s-floor((prevD+d+2)*.25)
                    buffer.writei16(inter,dest,l)
                    if j>0 then buffer.writei16(inter,dest-4*x,prevD+floor((prevL+l)*.5)) end
                    prevL,prevD=l,d
                    dest+=8*x
                end
                buffer.writei16(inter,dest-4*x,prevD+prevL)
            end
            for j=0,y*2-1 do
                if pause and j%8==0 then pause() end
                local row=4*x*j
                local detail=row+2*x
                local prevD=buffer.readi16(inter,detail)
                local prevL=0
                for i=0,x-1 do
                    local d=buffer.readi16(inter,detail+i*2)
                    local l=buffer.readi16(inter,row+i*2)-floor((prevD+d+2)*.25)
                    buffer.writei16(result,row+4*i,l)
                    if i>0 then buffer.writei16(result,row+4*i-2,prevD+floor((prevL+l)*.5)) end
                    prevL,prevD=l,d
                end
                buffer.writei16(result,row+4*x-2,prevD+prevL)
            end
            offset+=3*n
            x,y,low=x*2,y*2,result
        end
        return low
    end
    local luma=plane(W,H,quality)
    local c=math.max(3,floor(quality*2/3))
    local co=plane(W/2,H/2,c)
    local cg=plane(W/2,H/2,c)
    assert(offset==total,"Invalid coefficient offsets")
    local sourceWidth=w
    W,w,h=W/scale,math.ceil(w/scale),math.ceil(h/scale)
    local output=buffer.create(w*h*4)
    for y=0,h-1 do
        if pause and y%4==0 then pause() end
        local p=y*w
        local lum=y*W
        local chroma=floor(y*.5)*W
        for x=0,w-1 do
            local i=2*floor(x*.5)+chroma
            local v=buffer.readi16(luma,2*(lum+x))
            local u,g=buffer.readi16(co,i),buffer.readi16(cg,i)
            local a=if alpha then buffer.readu8(data,offset+(y*sourceWidth+x)*scale) else 255
            buffer.writeu32(output,4*(p+x),clamp(v-g+u,0,255)+clamp(v+g,0,255)*256+clamp(v-g-u,0,255)*65536+a*16777216)
        end
    end
    return output
end

return unpackImage
