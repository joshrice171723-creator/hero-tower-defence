-- Independent of the lane camera. Input remains the Room walk protocol.
local D=require(game:GetService("ReplicatedStorage").Shared.Selection)
local Court=require(script.Parent.DraftCourt)
local L={}
local courtX,courtZ
local yaw,pitch,distance,clearance
local function heading(seat)
    return math.deg(seat.angle or math.pi/2)-90
end
function L.reset(seat)
    if L.pen and L.pen~=0 then
        courtX,courtZ=Court.center(D.court[L.pen])
        L.yaw,L.pitch,L.distance=0,51,144
        return
    end
    L.yaw,L.pitch,L.distance=heading(seat),4,29
    if L.pen==0 then L.pitch,L.distance=8,16.5 end
end
function L.sync(lobby,seat,hub)
    local pen=hub and 0 or lobby and seat and seat.selecting and seat.choice~=nil and seat.pen or nil
    if pen==L.pen then return end
    L.pen,L.uid=pen,nil
    if pen then
        L.reset(seat)
        L.yaw=0
        if hub then
            local plaza=require(game:GetService("ReplicatedStorage").Shared.HubLayout)
            -- Aim beyond PLAY so offset joins retain both wings in frame.
            L.yaw=math.deg(math.atan2(seat.x,math.max(16,plaza.center-seat.y+370*16)))
        end
        yaw,pitch,distance,clearance=L.yaw,L.pitch,L.distance,L.distance
    end
end
function L.turn(dx,dy)
    L.yaw=(L.yaw+dx+180)%360-180
    L.pitch=L.pen==0 and math.clamp(L.pitch+dy,-4,56) or math.clamp(L.pitch+dy,27,71)
end
function L.zoom(d)
    L.distance=L.pen==0 and math.clamp(d,10,32) or math.clamp(d,28,160)
end
function L.direction(cam,h,v)
    -- Room accepts eight integer headings, including diagonals.
    local r=cam.CFrame.RightVector
    local angle=math.atan2(v*r.X-h*r.Z,h*r.X+v*r.Z)
    angle=math.round(angle/(math.pi/4))*(math.pi/4)
    return math.round(math.cos(angle)),math.round(math.sin(angle))
end

-- Only the social plaza camera needs a wall sweep.
local courtFilter=RaycastParams.new()
courtFilter.FilterType=Enum.RaycastFilterType.Include
local courtRoot
local function safeArm(center,x,z,reach,rise)
    local plaza=workspace:FindFirstChild("Crossroads")
    if not plaza then return reach end
    if courtRoot~=plaza then
        courtRoot=plaza
        courtFilter.FilterDescendantsInstances={plaza}
    end
    local hit=workspace:Raycast(center+Vector3.new(0,3.25,0),Vector3.new(x*reach,rise,z*reach),courtFilter)
    return hit and math.max(.2,hit.Distance*reach/math.sqrt(reach^2+rise^2)-.75) or reach
end
function L.render(cam,center,dt,reduced)
    local k=reduced and 1 or 1-math.exp(-dt*16)
    yaw+=((L.yaw-yaw+180)%360-180)*k
    pitch+=(L.pitch-pitch)*k
    distance+=(L.distance-distance)*k
    local x,z=math.sin(math.rad(yaw)),math.cos(math.rad(yaw))
    local flat=math.cos(math.rad(pitch))*distance
    if L.pen~=0 then
        -- Only the draft uses an overhead view. Move the focus to the walker
        -- continuously as the player zooms in. Preserve the plaza orbit.
        local overview=math.clamp((distance-54)/90,0,1)
        local near=center+Vector3.new(0,4,0)
        local focus=near+(Vector3.new(courtX,2,courtZ+4)-near)*overview
        local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
        cam.FieldOfView=math.clamp(math.deg(2*math.atan(.76/math.max(.1,aspect))),51,86)
        cam.CFrame=CFrame.lookAt(focus+Vector3.new(x*flat,math.sin(math.rad(pitch))*distance,z*flat),focus)
        cam.Focus=CFrame.new(focus)
        return
    end
    -- Blend by position, never time. Orbit and zoom remain available
    -- immediately. The extra reach fades on close zoom so the effective
    -- boom still tracks the wheel monotonically in the 10–32 stud range.
    local arrival=math.clamp((center.Z+534)/28,0,1)
    local panorama=arrival*math.clamp((z-.6)/.36,0,1)
    local zoomWeight=math.clamp((distance-10)/6.5,0,1)
    -- At the zoom-out stop, show both returns from the arrival apron.
    -- Walking into the square, orbiting or zooming in releases the panorama.
    local overview=math.clamp((distance-23)/9,0,1)
    overview=overview*overview*(3-2*overview)*panorama*math.clamp((center.Z+519)/13,0,1)
    overview*=math.clamp((24-math.abs(pitch-8))/16,0,1)
    local boom=distance+panorama*zoomWeight*math.max(2.5,18-(center.Z+506)*.43)
    local extra=math.max(0,145-(center.Z+550)-boom)
    boom+=overview*extra
    flat=math.cos(math.rad(pitch))*boom
    local riseExtra=panorama*zoomWeight*(6.25-boom*math.sin(math.rad(pitch)))*math.clamp(1-math.abs(pitch-8)/11,0,1)
    local limit=safeArm(center,x,z,flat,math.sin(math.rad(pitch))*boom+riseExtra)
    clearance=math.min(limit,clearance+(limit-clearance)*k)
    -- Lift over tight corners instead of placing the camera inside the pawn.
    local height=math.sin(math.rad(pitch))*math.min(boom,clearance/math.cos(math.rad(pitch)))+math.max(0,8-clearance)
    height+=riseExtra*math.min(1,clearance/math.max(1,flat))
    -- Raise the sightline on approach to elevated exhibits while keeping
    -- the player in the lower third. Fade this out on an orbit or close zoom.
    local toward=math.max(0,z)*math.clamp((clearance-9)/16,0,1)
    local rise=math.clamp((center.Y-8)*.86,0,7)
    local focus=center+Vector3.new(0,3.25+toward*rise,0)
    local arm=math.max(.2,clearance)
    -- Protect the PLAY sign and adjacent board on narrow screens.
    local aspect=cam.ViewportSize.X/math.max(1,cam.ViewportSize.Y)
    local normal=math.clamp(math.deg(2*math.atan(.52/math.max(.1,aspect))),67,94)
    local wide=math.clamp(86+(16/9-aspect)*14,72,94)
    local open=math.clamp((arm-10)/6,0,1)
    cam.FieldOfView=normal+math.max(0,wide-normal)*panorama*open
    cam.FieldOfView+=math.max(0,84-cam.FieldOfView)*overview
    -- Keep the eye above the crowd while aiming toward the vaults.
    local lift=arrival*math.max(0,z)*open*(3.15+8.8*panorama)
    focus=focus+Vector3.new(0,lift,0)
    local eye=focus+Vector3.new(x*arm,height-lift,z*arm)
    -- A voluntary full zoom on the arrival apron frames the two wings.
    -- Use a wall sweep on the actual interpolated path from the walker.
    if overview>0 then
        local blend=overview*math.clamp(1-math.abs(pitch-8)/10,0,1)
        local heading=math.deg(math.atan2(center.X,math.max(1,920+center.Z)))
        blend*=math.clamp(1-math.abs((yaw-heading+180)%360-180)/20,0,1)
        local anchor=Vector3.new(0,12.25,-418)
        local look=Vector3.new(0,18,-577)
        local planned=eye:Lerp(anchor,blend)
        local delta=planned-(center+Vector3.new(0,3.25,0))
        local reach=math.sqrt(delta.X*delta.X+delta.Z*delta.Z)
        if reach>.2 then
            local clear=safeArm(center,delta.X/reach,delta.Z/reach,reach,delta.Y)
            eye=planned-delta*(1-clear/reach)
            focus=focus:Lerp(look,blend)
            cam.FieldOfView+=math.max(0,89-cam.FieldOfView)*blend
        end
    end
    cam.CFrame=CFrame.lookAt(eye,focus)
    cam.Focus=CFrame.new(focus)
end
return L
