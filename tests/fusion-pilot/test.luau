local cases = {
    {"desktop",1440,900}, {"tablet",1024,768}, {"landscape",844,390},
    {"portrait",390,844}, {"small",360,800},
}
local variants = {
    {name="fixed",responsive=false},
    {name="diff",diff=true},
    {name="fusion",reactive=true},
}
local first = {78,53,0,2.36,0,0,0,0,0,0,0,0,5.12,0}
local frames = {}
for n=1,3600 do
    local f = table.clone(first)
    f[1] = 100-math.floor(n/90)%60
    f[2] = 40+math.floor(n/30)%60
    f[4] = math.max(0,3-(n%240)/60)
    f[13] = math.max(0,5-(n%420)/60)
    frames[n] = f
end

local function mount(v)
    local out = {writes=0,hits=0}
    local hud = Hud.mount(v.reactive and Fusion or nil,first,function(k,value)
        out[k] = value
        if k ~= "layout" then out.writes += 1 end
    end,function(id)
        out.last = id
        out.hits += 1
    end,v)
    assert(out.writes == 14 and out[4] == "2.4" and out[13] == "5.2")
    out.writes = 0
    return hud,out
end

local function overlaps(a,b)
    return a.x < b.x+b.w and b.x < a.x+a.w and a.y < b.y+b.h and b.y < a.y+a.h
end

local function check(v,c,emit)
    local device,w,h = unpack(c)
    local hud,out = mount(v)
    hud.resize(w,h)
    local g = out.layout
    local full, centers, collision = 0,0,0
    if emit then print("tray",v.name,device,w,h,g.left,g.top,g.width) end
    for i,b in g.boxes do
        if emit then print("box",v.name,device,Hud.names[i],b.x,b.y,b.w,b.h,if out[i]=="" then "_" else out[i] or "-") end
        for j=1,i-1 do assert(not overlaps(b,g.boxes[j])) end
        assert(b.y >= 0 and b.y+b.h <= h)
        if i>=3 then
            assert(b.w >= 44 and b.h >= 44)
            local visible = b.x>=0 and b.x+b.w<=w
            if visible then full += 1 end
            if hud.press(b.x+b.w/2,b.y+b.h/2) then
                centers += 1
                assert(out.last == Hud.names[i])
            else assert(not visible) end
            if visible then
                for _,x in {b.x,b.x+b.w-1} do
                    for _,y in {b.y,b.y+b.h-1} do
                        assert(hud.press(x,y) and out.last == Hud.names[i])
                    end
                end
            end
        end
        -- Reproduce the five lower touch rectangles from the DEV layout.
        local s = math.clamp(math.min(w/760,(h-204)/138),.82,1.3)
        for _,p in {{15,-113,108,108},{-95,-80,83,74},{-177,-61,75,55},{-177,-122,75,55},{-92,-138,77,52}} do
            local t = {x=(if p[1]<0 then w else 0)+math.round(p[1]*s),y=h-102+math.round(p[2]*s),
                w=math.round(p[3]*s),h=math.max(44,math.round(p[4]*s))}
            if overlaps(b,t) then collision += 1 end
        end
    end
    assert(not hud.press(g.boxes[3].x+44,g.top+4))
    if v.responsive ~= false or w>=440 then assert(full==13 and centers==13 and collision==0) end
    if emit then print("check",v.name,device,full,centers,collision) end
    hud.resize(1440,900)
    assert(out.layout.width==440 and hud.press(500+393,806))
    hud.destroy()
    hud.destroy()
    hud.update(frames[1])
    assert(out.writes==0 and not hud.press(893,806))
end

local models, outputs = {}, {}
for i,v in variants do
    for _,c in cases do check(v,c,true) end
    models[i],outputs[i] = mount(v)
    models[i].update(first)
    print("repeat",v.name,outputs[i].writes)
    assert(outputs[i].writes == (if i==1 then 14 else 0))
    outputs[i].writes = 0
end
for _,frame in frames do
    for _,model in models do model.update(frame) end
    for field=1,14 do
        assert(outputs[1][field]==outputs[2][field] and outputs[1][field]==outputs[3][field])
    end
end
assert(outputs[2].writes==outputs[3].writes)
for i,v in variants do
    print("writes",v.name,outputs[i].writes)
    models[i].destroy()
end
for width=360,450 do check(variants[3],{"sweep",width,800},false) end
print("pass","3600 frames","91 widths","15 device cases")

-- Precomputed inputs, no layout or mounting inside the timer. Rotate order.
for round=0,11 do
    for j=0,2 do
        local v = variants[1+(round+j)%3]
        local model,out = mount(v)
        local t = os.clock()
        for _,frame in frames do model.update(frame) end
        local us = (os.clock()-t)*1e6/#frames
        if round>0 then print("us/frame",v.name,round,us) end
        model.destroy()
    end
end
