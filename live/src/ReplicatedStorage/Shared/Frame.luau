-- Fixed 18-byte rows, independent snapshots, no reliance on instance replication.
local Frame={}
function Frame.encode(units,exclude)
    local n=0
    for _,u in units do if u.alive and not exclude[u.uid] then n+=1 end end
    local b=buffer.create(n*18)
    local i=0
    for _,u in units do
        if not u.alive or exclude[u.uid] then continue end
        buffer.writeu32(b,i,u.uid)
        buffer.writestring(b,i+4,u.selecting and "efon" or u.formCode or u.code,4)
        buffer.writei16(b,i+8,math.round(u.x))
        buffer.writei16(b,i+10,math.round(u.y))
        buffer.writeu16(b,i+12,math.clamp(math.ceil(u.hp/u.maxHp*65535),0,65535))
        buffer.writeu8(b,i+14,u.t+(u.hero and 4 or 0)+(u.building and 8 or 0)+(u.frozen and 16 or 0))
        buffer.writeu8(b,i+15,math.round(u.angle*128/math.pi)%256)
        buffer.writeu8(b,i+16,(u.strike or 0)%256)
        buffer.writeu8(b,i+17,u.level)
        i+=18
    end
    return b
end
function Frame.decode(b,C,heroes)
    local units={}
    local index={}
    for _,u in heroes do index[u.uid]=u end
    for i=0,buffer.len(b)-1,18 do
        local uid=buffer.readu32(b,i)
        local code=buffer.readstring(b,i+4,4)
        local bits=buffer.readu8(b,i+14)
        local info=index[uid]
        local def=C.units[code]
        local maxHp=info and info.maxHp or (def and def.hp or 1)
        local u={uid=uid,code=code,x=buffer.readi16(b,i+8),y=buffer.readi16(b,i+10),
            t=bits%4,hero=bit32.band(bits,4)>0,building=bit32.band(bits,8)>0,
            hp=info and info.hp or math.ceil(buffer.readu16(b,i+12)*maxHp/65535),maxHp=maxHp,
            angle=buffer.readu8(b,i+15)*math.pi/128,strike=buffer.readu8(b,i+16),level=buffer.readu8(b,i+17),
            name=info and info.name or def and def.name or code}
        table.insert(units,u)
    end
    return units
end
return Frame
