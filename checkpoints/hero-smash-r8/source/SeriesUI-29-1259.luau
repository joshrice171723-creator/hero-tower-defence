-- Shared visual language across the guided flythrough and Crossroads.
local U={}
local reel=script.Parent:WaitForChild("ReelSound",12)
local SFX=if reel and reel:IsA("ModuleScript") then require(reel).SFX else nil
if not SFX then warn("SeriesUI: ReelSound unavailable; UI clicks disabled.") end
local rgb=Color3.fromRGB
U.night=rgb(9,16,36)
U.deep=rgb(16,32,56)
U.fog=rgb(148,187,213)
U.paper=rgb(250,246,226)
U.teal=rgb(84,232,211)
U.gold=rgb(255,205,109)
U.blue=rgb(54,99,127)
U.iris=rgb(180,152,255)
U.brick=rgb(249,138,107)
function U.make(kind,host,name,attributes)
    local o=Instance.new(kind)
    o.Name=name
    for key,v in attributes do o[key]=v end
    o.Parent=host
    return o
end
function U.layer(parent,name,order)
    return U.make("ScreenGui",parent,name,{ResetOnSpawn=false,DisplayOrder=order,ScreenInsets=Enum.ScreenInsets.DeviceSafeInsets,
        ClipToDeviceSafeArea=true,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
end
function U.box(host,name,color,opacity)
    return U.make("Frame",host,name,{BorderSizePixel=0,Size=UDim2.fromScale(1,1),BackgroundColor3=color or U.night,BackgroundTransparency=opacity or 0})
end
function U.at(o,x,y,w,h)
    o.Position=UDim2.fromScale(x,y)
    o.Size=UDim2.fromScale(w,h)
    return o
end
function U.rect(o,x,y,w,h)
    o.Position=UDim2.fromOffset(x,y)
    o.Size=UDim2.fromOffset(w,h)
    return o
end
function U.round(obj,r)
    U.make("UICorner",obj,"Radius",{CornerRadius=UDim.new(0,r or 9)})
    return obj
end
function U.line(obj,c,t,a)
    return U.make("UIStroke",obj,"Border",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Thickness=t or 1,Color=c or U.blue,Transparency=a or .22})
end
function U.grad(obj,a,b,angle)
    return U.make("UIGradient",obj,"Luster",{Color=ColorSequence.new(a,b),Rotation=angle or 90})
end
function U.panel(host,name)
    local p=U.round(U.box(host,name,Color3.new(1,1,1),.065),10)
    U.grad(p,U.deep,U.night,66)
    U.line(p,U.blue)
    return p
end
function U.label(host,name,copy,sz,color,align)
    local o=U.make("TextLabel",host,name,{BackgroundTransparency=1,Font=Enum.Font.GothamBold,
        TextColor3=color or U.paper,Text=copy,TextSize=sz or 16,TextXAlignment=align or Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd})
    return o
end
-- Shared tactile cues use only provisioned authored asset IDs. The bank
-- silently declines missing, muted or over-budget sounds.
local lastHover=-math.huge
function U.playUI(key,volume,priority,scope)
    if key=="ui-hover.wav" then
        local now=os.clock()
        -- Mouse hover and gamepad selection can describe the same focus change.
        if now-lastHover<.10 then return false,"rate" end
        lastHover=now
    end
    if not SFX then return false end
    return SFX.play(key,{scope=if scope=="result" then "result" else "ui",volume=volume or .7,priority=priority or 0})
end
function U.buttonCue(name,primary)
    local label=string.lower(name or "")
    for _,word in {"back","cancel","close","return","decline","‹"} do
        if string.find(label,word,1,true) then return "ui-back.wav" end
    end
    if primary then return "ui-confirm.wav" end
    for _,word in {"submit","confirm","accept","start","find rival","retry","save lineup","continue"} do
        if string.find(label,word,1,true) then return "ui-confirm.wav" end
    end
    return "ui-click.wav"
end
function U.button(host,name,copy,callback,primary,cue)
    local b=U.make("TextButton",host,name,{Text=copy,TextSize=15,TextColor3=primary and U.night or U.paper,
        BackgroundColor3=primary and U.gold or U.deep,Font=Enum.Font.GothamBold,BorderSizePixel=0,AutoButtonColor=true})
    U.round(b,9)
    U.line(b,primary and U.paper or U.blue,1,.2)
    local sound=if cue==nil then U.buttonCue(tostring(name).." "..tostring(copy or ""),primary) else cue
    b.Activated:Connect(function(...)
        if sound then U.playUI(sound) end
        callback(...)
    end)
    if sound then
        local function hover()
            if b.Visible and b.Interactable then U.playUI("ui-hover.wav",.4) end
        end
        b.MouseEnter:Connect(hover)
        b.SelectionGained:Connect(hover)
    end
    return b
end
function U.compass(host,name)
    local dial=U.box(host,name,nil,1)
    local function ring(s,c,alpha,width)
        local o=U.at(U.round(U.box(dial,"Orbit",nil,1),1000),.5-.5*s,.5-.5*s,s,s)
        U.line(o,c,width or 1,alpha)
        return o
    end
    ring(.95,U.teal,.25,2)
    ring(.91,U.paper,.35)
    ring(.72,U.gold,.26)
    for i=1,32 do
        local a=math.pi*i/16
        local n=i%8==0 and .13 or (i%4==0 and .062 or .026)
        local tick=U.at(U.box(dial,"Index",i%4==0 and U.gold or U.teal),.5+.398*math.sin(a),.5+.398*math.cos(a),i%8==0 and .025 or .009,n)
        tick.AnchorPoint=Vector2.new(.5,.5)
        tick.Rotation=-math.deg(a)
    end
    local mark=U.at(U.box(dial,"Polaris",U.gold),.5,.5,.15,.15)
    mark.AnchorPoint=Vector2.new(.5,.5)
    mark.Rotation=45
    U.line(mark,U.paper,2,.25)
    return dial
end
return U
