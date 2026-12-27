-- Shattered keystone. Consume one already-visible building disappearance
-- only when the same network frame also delivered a matching fall cue.
local Fall={}
local gui=game:GetService("GuiService")
local input=game:GetService("UserInputService")
local V,F,R=Vector3.new,CFrame.new,CFrame.Angles
local rgb=Color3.fromRGB
local stone={rgb(65,74,103),rgb(119,141,169),rgb(199,218,235)}
local brass=rgb(242,173,63)
local sky={rgb(81,205,255),rgb(197,125,255)}
local pending,jobs={},{}
local lifetime=1.12

function Fall.begin(phase)
    table.clear(pending)
    if phase~="fight" and phase~="ended" then
        for _,job in jobs do job.folder:Destroy() end
        table.clear(jobs)
    end
end

function Fall.removed(actor,phase)
    if phase~="fight" and phase~="ended" then return end
    if not actor.siteX or not actor.m.Parent or #pending>=36 then return end
    table.insert(pending,{x=actor.siteX,y=actor.siteY,team=actor.artTeam,code=actor.code})
end

-- The cornice breaks outward. Heavy masonry settles in a short second
-- bounce, while the crystal splinters spin up and disintegrate.
local function pose(i,t)
    local spark=i>12
    local a=i*2.399963
    local q=math.max(0,t-(i%4)*.016)
    local flight=.41+(i%5)*.048
    local f=math.min(1,q/flight)
    local bounce=math.clamp((q-flight)/.18,0,1)
    local r=1.14+(i%4)*.33+f*(1.23+i%3*.48)+bounce*.36
    local height=.42+(1-f)*(2.8+i%3*.79)+f*(1-f)*6.7+bounce*(1-bounce)*1.65
    local fade=math.clamp((q-.61-(i%4)*.031)/.27,0,1)
    local spin=f*2.6+bounce*.54
    if spark then
        r=.32+q*(4+i%5)
        height=1.85+q*(10+i%4)-5*q*q
        fade=math.clamp((q-.23)/.43,0,1)
        spin=q*6
    end
    return r*math.cos(a),height,r*math.sin(a),spin*.87,a+spin*.45,spin*.26,fade
end

local function draw(job,t)
    for i,p in job.parts do
        local x,y,z,rx,ry,rz,fade=pose(i,t)
        p.CFrame=job.origin*F(x*job.scale,y*job.scale,z*job.scale)*R(rx,ry,rz)
        p.Transparency=fade
    end
end

function Fall.render(now)
    for i=#jobs,1,-1 do
        local job=jobs[i]
        if now-job.start>=lifetime or not job.folder.Parent then
            job.folder:Destroy()
            table.remove(jobs,i)
        else
            draw(job,math.max(0,now-job.start))
        end
    end
end

function Fall.play(parent,x,y,team,ground,now)
    if #jobs>=2 or #pending==0 then return end
    if gui.ReducedMotionEnabled or script.Parent:GetAttribute("ReducedMotion")==true or workspace:GetAttribute("LowPortalFX")==true then return end
    if input.TouchEnabled and #jobs>0 then return end
    for index,row in pending do
        if row.team~=team or row.x~=math.round(x) or row.y~=math.round(y) then continue end
        table.remove(pending,index)
        local large=row.code=="hhou" or row.code=="uzig"
        local scale=if large then 1.58 else 1
        local folder=Instance.new("Folder")
        folder.Name="Shattered keystone"
        local job={folder=folder,parts={},start=now,scale=scale,origin=F(x/16,ground,-y/16)}
        for i=1,(if input.TouchEnabled then 9 else 19) do
            local p=Instance.new(if i%3==1 or i>12 then "WedgePart" else "Part")
            p.Name=if i>12 then "Crystal splinter" else "Broken cornice"
            p.Size=(if i>12 then V(.19,.68+i%3*.28,.18) else V(.87+i%3*.26,.44+i%2*.24,.61+i%4*.15))*scale
            p.Color=if i>12 then sky[team] or brass elseif i%4==0 then brass else stone[i%3+1]
            p.Material=if i>12 then Enum.Material.Neon elseif i%4==0 then Enum.Material.Metal else Enum.Material.Slate
            p.Anchored=true
            p.CanCollide,p.CanTouch,p.CanQuery,p.CastShadow=false,false,false,false
            p.Parent=folder
            job.parts[i]=p
        end
        draw(job,0)
        folder.Parent=parent
        table.insert(jobs,job)
        return
    end
end
return Fall
