-- Execute the real optional adapter with a small GUI test double.
local rootFrame, callback, buttons, meters, labels = nil,nil,{},{},{}
local function rect(parent,name,x,y,w,h)
    local o = {Name=name,Position=UDim2.fromOffset(x,y),Size=UDim2.fromOffset(w,h),UIStroke={}}
    function o:Destroy() self.destroyed=true end
    if name=="Pilot" then rootFrame=o end
    return o
end
local U = {
    text="white",rect=rect,round=function(o) return o end,shade=function() end,stroke=function() end,
    button=function(p,s,x,y,w,h,activate)
        local b=rect(p,s,x,y,w,h)
        b.activate=activate
        table.insert(buttons,b)
        return b
    end,
    textAt=function(p,s)
        local label={Text=s}
        labels[p]=label
        return label
    end,
}
local Crown = {
    team=function() return {field=1,light=2,edge=3} end,
    meter=function(p)
        local fill={}
        meters[p.Name]=fill
        return fill
    end,
}
local parent = {AbsoluteSize={X=390,Y=844}}
function parent:GetPropertyChangedSignal(key)
    assert(key=="AbsoluteSize")
    return {Connect=function(_,fn)
        callback=fn
        return {Disconnect=function() callback=nil end}
    end}
end
local fired = {}
local widget = Widget(Hud,Fusion,U,Crown,parent,first,function(id) table.insert(fired,id) end)
assert(rootFrame.Visible and buttons[1].Position.X==34 and #buttons==13)
for i,b in buttons do
    b.activate()
    assert(fired[i]==Hud.names[i+2])
end
assert(labels[buttons[2]].Text=="2.4")
widget.update(frames[200])
assert(labels[buttons[2]].Text=="" and meters.HP.Size.X==108*98/100)
parent.AbsoluteSize={X=1440,Y=900}
callback()
assert(buttons[13].Position.X==892)
widget.destroy()
assert(callback==nil and rootFrame.destroyed)
print("widget","13 button callbacks","resize","meter","cooldown","cleanup")
