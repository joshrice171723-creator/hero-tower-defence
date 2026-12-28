-- Both paths use the same unmodified widget, with a plain diff or Fusion presenter.
local devices = {{"Phone",390,844},{"Tablet",1024,768},{"Desktop",1440,900}}
local frames = {}
for n=0,179 do
    local f = table.create(14,0)
    f[1] = if n<50 then 100 elseif n<85 then 54 else 84
    f[2] = if n<20 then 90 else 54+math.floor((n-20)/5)
    if n>=20 then f[4] = math.max(0,140-n)/60 end
    if n>=85 then f[13] = math.max(0,169-n)/60 end
    frames[n+1] = f
end

local function mount(mode)
    local a = {writes=0,buttons={},hits=0}
    local function rect(parent,name,x,y,w,h)
        local o = {Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),UIStroke={}}
        function o:Destroy() self.destroyed=true end
        if name=="Pilot" then a.root=o end
        if name=="Cooldown" then parent.overlay=o end
        if name=="DuelKit" then a.tray=o end
        return o
    end
    local U = {
        text="white", rect=rect, round=function(o) return o end,
        shade=function() end, stroke=function() end,
        button=function(p,s,x,y,w,h,activate)
            local b=rect(p,s,x,y,w,h)
            b.activate=activate
            table.insert(a.buttons,b)
            return b
        end,
        textAt=function(p,s)
            local label={Text=s}
            p.label=label
            return label
        end,
    }
    local Crown = {
        team=function() return {field=1,light=2,edge=3} end,
        meter=function(p)
            a[p.Name]=p
            p.fill={}
            return p.fill
        end,
    }
    local parent={AbsoluteSize={X=390,Y=844}}
    function parent:GetPropertyChangedSignal(key)
        assert(key=="AbsoluteSize")
        return {Connect=function(_,fn)
            a.resize=function(w,h)
                parent.AbsoluteSize={X=w,Y=h}
                fn()
            end
            return {Disconnect=function() a.resize=nil end}
        end}
    end
    local adapter={names=Hud.names}
    function adapter.mount(api,first,write,action)
        local function track(key,value)
            if key=="layout" then a.layout=value else a.writes+=1 end
            write(key,value)
        end
        a.presenter=Hud.mount(api,first,track,action,{diff=true})
        return a.presenter
    end
    a.widget=Widget(adapter,mode=="fusion" and Fusion or nil,U,Crown,parent,frames[1],function(id)
        a.hits+=1
        a.last=id
    end)
    assert(a.writes==14)
    a.writes=0
    return a
end

local function describe(o)
    return table.concat({o.Position.X,o.Position.Y,o.Size.X,o.Size.Y},",")
end
local function snapshot(a)
    local fields={a.HP.label.Text,a.MP.label.Text}
    for i=1,12 do
        local b=a.buttons[i]
        assert(b.overlay.Visible==(b.label.Text~=""))
        table.insert(fields,if b.overlay.Visible then b.label.Text else "_")
    end
    return table.concat(fields,"|")
end
for _,mode in {"diff","fusion"} do
    local a=mount(mode)
    for _,device in devices do
        local name,w,h=unpack(device)
        a.resize(w,h)
        local rects={describe(a.tray),describe(a.HP),describe(a.MP)}
        assert(#a.buttons==13 and a.root.Visible)
        for i,b in a.buttons do
            local id=Hud.names[i+2]
            local box=a.layout.boxes[i+2]
            assert(b.Size.X>=44 and b.Size.Y>=44 and box.x==b.Position.X and box.y==b.Position.Y)
            assert(box.x>=0 and box.y>=0 and box.x+box.w<=w and box.y+box.h<=h)
            table.insert(rects,describe(b))
            local hits=a.hits
            b.activate()
            assert(a.hits==hits+1 and a.last==id)
            assert(a.presenter.press(box.x+box.w/2,box.y+box.h/2) and a.last==id and a.hits==hits+2)
        end
        print("geometry",mode,name,w,h,table.concat(rects,"|"))
        for i,f in frames do
            local n=i-1
            if n==20 then a.buttons[2].activate() assert(a.last=="E") end
            if n==85 then a.buttons[11].activate() assert(a.last=="5") end
            a.widget.update(f)
            assert(a.HP.fill.Size.X==108*f[1]/100 and a.MP.fill.Size.X==108*f[2]/100)
            print("frame",mode,name,n,a.writes,snapshot(a))
        end
    end
    assert(a.hits==84)
    print("summary",mode,a.writes,a.hits)
    a.widget.destroy()
    assert(a.root.destroyed and a.resize==nil and not a.presenter.press(893,806))
end

-- Time both widget update paths with UI table doubles, excluding mount and resize.
for run=0,11 do
    for _,mode in if run%2==0 then {"diff","fusion"} else {"fusion","diff"} do
        local a=mount(mode)
        local start=os.clock()
        for cycle=1,30 do
            for _,frame in frames do a.widget.update(frame) end
        end
        local dt=(os.clock()-start)*1e6/5400
        if run>0 then print("timing",mode,run,dt,a.writes) end
        a.widget.destroy()
    end
end
