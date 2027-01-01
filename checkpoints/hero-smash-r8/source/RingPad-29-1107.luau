-- Logical pixels and world studs are independent. The target is always on the fight plane.
local Pad={}
local clamp,round=math.clamp,math.round
local function calculate(w,h,count,phoneMode,scale)
    count=count or 4
    local phone=math.min(w,h)<530
    local pad=if phone then clamp(round(w*.009),5,9) else clamp(round(w*.021),16,27)
    local bottom=if phone then clamp(round(h*.018),5,9) else clamp(round(h*.034),18,28)
    local sz=if phone then clamp(round(math.min(w/13.4,h/6.12)),44,58) else clamp(round(math.min(w/13.3,h/8.4)),58,74)
    if scale~=1 then sz=clamp(round(sz*scale),44,if phone then 70 else 89) end
    local gap=clamp(round(sz*.11),4,9)
    local group=sz*3+2*gap
    local primary=math.floor((group-gap)/2)
    local right=w-pad-group
    local y=h-bottom-primary
    local result={buttons={},stick={},gap=gap}
    local function box(x,t,width,height) return {x=round(x),y=round(t),w=width,h=height or width} end
    local b=result.buttons
    b.guard=box(right,y-gap-sz,sz)
    b.special=box(right+sz+gap,y-gap-sz,sz)
    b.jump=box(right+2*(sz+gap),y-gap-sz,sz)
    b.heavy=box(right,y,primary)
    b.attack=box(right+primary+gap,y,primary)
    if phoneMode=="duel" or phoneMode=="slayer" then
        local inset=round((primary-sz)*.5)
        b.special=box(right+inset,y-gap-sz,sz)
        b.jump=box(right+primary+gap+inset,y-gap-sz,sz)
    end
    local stick=clamp(round(sz*(if phone then 1.92 else 2.03)),84,145)
    result.stick=box(pad,h-bottom-stick,stick)
    local available=right-pad-stick-2*gap
    local cols=if available>=count*44+(count-1)*gap then count else math.max(2,math.min(count,math.floor((available+gap)/(44+gap))))
    if count==4 and cols==3 then cols=2 end
    local rows=math.ceil(count/cols)
    local cell=clamp(math.floor((available-gap*(cols-1))/cols),44,if phone then 112 else 134)
    local height=if rows>1 then clamp(math.floor((primary+sz)/2)-gap,44,58) else clamp(round(sz*1.13),47,if phone then 68 else 84)
    local panelW,panelH=cell*cols+gap*(cols-1),height*rows+gap*(rows-1)
    local left=clamp(math.floor((w-panelW)/2),pad+stick+gap,math.max(pad+stick+gap,right-gap-panelW))
    -- For a narrow portrait window the ability strip goes above both thumbs.
    if panelW>available or w<395 then
        cols=math.max(2,math.min(count,math.floor((w-2*pad+gap)/(44+gap))))
        rows=math.ceil(count/cols)
        cell=clamp(math.floor((w-2*pad-(cols-1)*gap)/cols),44,85)
        height=46
        panelW,panelH=cell*cols+gap*(cols-1),height*rows+gap*(rows-1)
        left=round((w-panelW)/2)
        bottom=bottom+primary+sz+2*gap
    end
    result.panel=box(left,h-bottom-panelH,panelW,panelH)
    result.cell,result.height,result.cols=cell,height,cols
    return result
end
function Pad.touchSize(value)
    if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then return 1 end
    return clamp(value,.85,1.2)
end
function Pad.touchOpacity(value)
    if type(value)~="number" or value~=value or value==math.huge or value==-math.huge then return .83 end
    return clamp(value,.55,1)
end
-- Keep labels and ability indicators at native contrast.
function Pad.decorTransparency(base,value)
    return clamp(1-(1-base)*Pad.touchOpacity(value)/.83,0,1)
end
local function fits(layout,w,h)
    local rects={layout.stick,layout.panel}
    for _,r in layout.buttons do table.insert(rects,r) end
    for i,r in rects do
        if r.x<0 or r.y<0 or r.x+r.w>w or r.y+r.h>h then return false end
        for j=i+1,#rects do
            local q=rects[j]
            if r.x<q.x+q.w and r.x+r.w>q.x and r.y<q.y+q.h and r.y+r.h>q.y then return false end
        end
    end
    return true
end
function Pad.layout(w,h,count,phoneMode,scale)
    local requested=Pad.touchSize(scale)
    local baseline=calculate(w,h,count,phoneMode,1)
    if requested==1 then return baseline end
    -- Never make an existing control overlap or leave the safe viewport.
    local desired=calculate(w,h,count,phoneMode,requested)
    if fits(desired,w,h) then return desired end
    local smaller=if requested>1 then 1+(requested-1)*.5 else 1-(1-requested)*.5
    desired=calculate(w,h,count,phoneMode,smaller)
    return if fits(desired,w,h) then desired else baseline
end
-- A short swipe sets the direction of a projectile. Distance controls point casts.
-- Reach the entire stage without requiring a gesture outside the device's edge.
function Pad.target(x,y,dir,dx,dy,startX,startY,w,h,range)
    local len=math.sqrt(dx*dx+dy*dy)
    if len<7 then return nil,nil,false end
    local a,b=dx/len,-dy/len
    local radius=clamp(math.min(w,h)*.151,44,96)
    if a>.02 then radius=math.min(radius,(w-startX-5)/a)
    elseif a<-.02 then radius=math.min(radius,(startX-5)/(-a)) end
    if b>.02 then radius=math.min(radius,(startY-5)/b)
    elseif b<-.02 then radius=math.min(radius,(h-startY-5)/(-b)) end
    local distance=range or 36
    if a>.0001 then distance=math.min(distance,(80-x)/a)
    elseif a<-.0001 then distance=math.min(distance,(-80-x)/a) end
    if b>.0001 then distance=math.min(distance,(45-y)/b)
    elseif b<-.0001 then distance=math.min(distance,(-45-y)/b) end
    local fraction=clamp((len-6)/math.max(10,radius-6),0,1)
    distance=math.max(0,distance)*fraction
    return clamp(x+distance*a,-80,80),clamp(y+distance*b,-45,45),true
end
-- This is the simulation's groundPoint rule, including the half-stud tolerance.
function Pad.land(floors,x,y)
    local best,bx,by=math.huge,x,y
    for _,seg in floors do
        local a=clamp(x,seg.a,seg.b)
        local b=seg.c+(seg.d-seg.c)*(a-seg.a)/(seg.b-seg.a)
        local d=math.abs(a-x)*3+math.abs(b-y)+(b>y+.5 and 50 or 0)
        if d<best then bx,by,best=a,b,d end
    end
    return bx,by
end
return table.freeze(Pad)
