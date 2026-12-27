-- Cosmetic sockets only. Look up each rig once. Never retain a model across a snapshot.
local FX={}
local V=Vector3.new
local cells={}
local stamp
local snapCell,snapCaster
local function cell(x,y,team)
    return (team*65536+math.round(x))*65536+math.round(y)
end
function FX.begin()
    table.clear(cells)
    snapCell,snapCaster=nil,nil
end
-- A cast can be followed by movement before serialization. Accept only
-- an exact previous cell for a single, still-visible, confirmed cast.
function FX.snap(a,uid,units)
    if snapCell then snapCaster=nil return end
    for _,prior in units or {} do
        if prior.uid==uid and prior.code==a.code and prior.t==a.artTeam then
            local k=cell(prior.x,prior.y,prior.t)
            for _,other in units do
                if other.uid~=uid and cell(other.x,other.y,other.t)==k then return end
            end
            snapCell,snapCaster=k,a
            return
        end
    end
end
function FX.observe(a,u,now)
    stamp=now
    local k=cell(u.x,u.y,u.t)
    if cells[k]~=nil then
        cells[k]=false
    else
        cells[k]=a
    end
end

local edges={"WeaponTip","Strike","BladeTip","AxeEdge","Impact","SwordTip","Tip","Maul","Hammer","Axe","Star","AxeEye"}
local function socket(m,key)
    local p=m:FindFirstChild(key,true)
    return p and p:IsA("Attachment") and p or nil
end
local function bind(a)
    local m=a.m
    local kind=a.legs and a.legs.kind
    local b={kind=kind}
    if kind=="staff" then
        b.tip=socket(m,"StaffTip") or socket(m,"Headpiece")
    elseif kind=="bow" then
        b.tip=socket(m,"ArrowRest")
        if not b.tip then
            b.tip=socket(m,"Grip")
            b.nock=socket(m,"Nock")
            b.arrow=socket(m,"ArrowTip")
        end
    elseif kind=="gun" or kind=="crossbow" or kind=="cart" then
        b.tip=socket(m,"Muzzle")
    elseif kind=="dual" or kind=="fists" then
        b.left=socket(m,"Tip.L") or socket(m,"LeftTip") or socket(m,"Strike.L") or socket(m,"Fist.L")
        b.right=socket(m,"Tip.R") or socket(m,"RightTip") or socket(m,"Strike.R") or socket(m,"Fist.R")
    else
        for _,key in edges do
            b.tip=socket(m,key)
            if b.tip then break end
        end
    end
    a.fxBinding=b
    return b
end

function FX.position(a)
    if not a.m or not a.m.Parent or not a.legs then return end
    if FX.anchor then
        local point,family=FX.anchor(a)
        if point then return point,family or a.legs.kind end
    end
    -- Sword / axe spells use the same posed edge as ContactArt.tip.
    if a.visualTier=="Legendary" and a.casting and a.typed and a.hand then
        local arm=a.legs.arms and a.legs.arms[a.hand]
        local offset=if a.hand<0 then a.legs.edgeL else a.legs.edgeR
        if arm and offset and arm.group.Parent then
            return (arm.group:GetPivot()*offset).Position,"edge"
        end
    end
    local b=a.fxBinding or bind(a)
    local p=b.tip
    if b.left or b.right then
        local hand=a.hand or 1
        if b.kind=="fists" and a.reverse then hand=-hand end
        p=if hand<0 then b.left else b.right
    end
    if p and p.Parent and p.Parent:IsA("BasePart") and p.Parent.Transparency<1 then
        local point=p.WorldPosition
        -- Rest is the shaft point nearest the moving grip, not the draw hand.
        if b.arrow and b.arrow.Parent and b.nock and b.nock.Parent then
            local n=b.nock.WorldPosition
            local axis=b.arrow.WorldPosition-n
            local length2=axis:Dot(axis)
            if length2>.001 then point=n+axis*math.clamp((point-n):Dot(axis)/length2,0,1) end
        end
        return point,b.kind
    end
    -- Figures.armament fallback cylinders run along local X after its Z quarter turn.
    local w=a.weapon
    if not w or not w.Parent or not w:IsA("BasePart") or w.Transparency>=1 then return end
    local size=a.size or 1
    if b.kind=="staff" then return w.CFrame:PointToWorldSpace(V(3.07*size,0,0)),b.kind end
    if b.kind=="bow" then return w.CFrame:PointToWorldSpace(V(0,0,.04*size)),b.kind end
    if b.kind=="axe" or b.kind=="hammer" then return w.CFrame:PointToWorldSpace(V(2.35*size,0,0)),b.kind end
end

-- Only current-frame visible events with one unambiguous rounded origin.
-- No nearest-neighbour/target search. A stationary flash is not a launch.
local spell={fire=true,frost=true,storm=true,beam=true,poison=true,heal=true}
function FX.launch(key,x,y,x2,y2,team)
    if not team or not x2 or not y2 or (x-x2)^2+(y-y2)^2<=41 then return end
    local k=cell(x,y,team)
    local a=cells[k]
    if a==nil and key=="frost" and k==snapCell then a=snapCaster end
    if not a or a.retired or not a.m or not a.m.Parent then return end
    local frost=key=="frost" and a.typed=="AUfn"
    if not frost and (a.pulse~=stamp or (key~="bolt" and not (spell[key] and a.casting))) then return end
    if key=="beam" and (a.typed=="AOsh" or a.typed=="AOs2") then return nil,"rift",a end
    if key=="poison" and a.typed=="AUcs" then return nil,"fan",a end
    local point,kind=FX.position(a)
    if key=="bolt" and not a.casting and (a.code=="EC11" or a.code=="EC36") then kind="shift" end
    if key=="frost" and a.typed=="AUfn" and kind=="fists" then kind="shift" end
    -- A uniquely identified visible pulse still owns its fallback trace
    -- when a model has no socket or the target is inside the weapon tip.
    if not point then return nil,a.style=="staff" and "staff" or nil,a end
    if (kind~="staff" and kind~="bow" and kind~="gun" and kind~="crossbow" and kind~="cart" and kind~="shift" and kind~="edge") then return end
    local line=V((x2-x)/16,0,-(y2-y)/16)
    local remaining=V(x2/16,2.85,-y2/16)-point
    if remaining.Magnitude<=.4 or (point-a.now.Position).Magnitude>30 then return nil,kind,a end
    if not (frost and kind=="staff") and remaining:Dot(line)<=0 then return nil,kind,a end
    return point,kind,a
end
-- Optional scenery socket. Keep the real muzzle and crystal pulse independent.
function FX.crystal(x,y,team)
    if not team then return end
    local a=cells[cell(x,y,team)]
    if not a or not a.m or not a.m.Parent then return end
    local p=a.m:FindFirstChild("TowerCrystal",true)
    if p and p:IsDescendantOf(workspace) and (p:IsA("Attachment") or (p:IsA("BasePart") and p.Transparency<1)) then return p end
end
return FX
