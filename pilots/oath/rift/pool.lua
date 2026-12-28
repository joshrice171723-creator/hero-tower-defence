-- Execute with the sibling module inlined at the BODY marker in luau-web.
local count,clears,destroyed=0,0,0
local Instance={new=function(kind)
    count+=1
    return {Clear=function()clears+=1 end,Destroy=function()destroyed+=1 end}
end}
local vec=setmetatable({},{__mul=function(a,b)return a end})
local function value()return vec end
local v={fromRGB=value,fromScale=value,new=value}
local Vector2,Vector3,CFrame,UDim2,Color3,ColorSequence,NumberSequence=v,v,v,v,v,v,v
local Enum={PartType={},Material={},NormalId={},SurfaceGuiSizingMode={}}
local Rift=(function()
-- BODY
end)()
local fx=Rift.new({},'rbxassetid://1','rbxassetid://2')
local initial=count
assert(initial==92)
local attempts=0
for cycle=1,100 do
    local ids={}
    for i=1,4 do ids[i]=assert(fx:cast(vec,i%2==0)) end
    for i=1,10 do assert(not fx:cast(vec,false)) attempts+=1 end
    for i,id in ids do assert(fx:sample(id,vec,true)) end
    fx:step(.1)
    assert(fx.pool[1].trail.Enabled and not fx.pool[2].trail.Enabled)
    for _,id in ids do
        assert(fx:impact(id,vec) and not fx:impact(id,vec))
        assert(not fx:sample(id,vec,true))
    end
    fx:step(.15)
    assert(fx.pool[1].sparks[1].Transparency<1 and fx.pool[2].sparks[1].Transparency==1)
    fx:step(.7)
    assert(fx.pool[1].seal.label.Visible and not fx.pool[1].wake.label.Visible)
    fx:step(.61)
    for _,s in fx.pool do
        assert(not s.id and not s.model.Parent and not s.trail.Enabled and not s.seal.label.Visible)
    end
    local id=fx:cast(vec,true)
    fx:cancel(ids[1])
    assert(fx:sample(id,vec,false))
    fx:cancel(id)
    assert(not fx:impact(id,vec))
end
assert(fx:cast(vec,false))
fx:step(3)
assert(not fx.pool[1].id and count==initial)
fx:destroy()
assert(destroyed==4 and #fx.pool==0)
print('PASS',initial,'instances, 400 impacts,',attempts,'dropped, 100 cancels, stalled cast, shutdown')
