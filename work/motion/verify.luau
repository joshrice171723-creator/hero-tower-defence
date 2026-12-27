local function F(x,y,z) return y end
local Motion={}
local clamp,abs,tau=math.clamp,math.abs,math.pi*2
local function attack() end
local roster={{"Hmkg","sunblade"},{"HC10","sword"},{"HC24","axe"},{"HC30","staff"},{"HC06","staff"},{"HC23","hammer"},{"OC27","hammer"},{"EC14","staff"},{"Edem","sword"},{"EC11","fists"},{"O00A","axe"},{"EC29","sword"},{"EC34","bow"},{"HC33","bow"},{"EC02","staff"},{"Emoo","bow"},{"Hamg","staff"},{"EC01","gun"},{"E00A","bow"},{"H00P","hammer"},{"E00B","fists"},{"H00R","axe"},{"H00S","staff"},{"E00D","sword"},{"H00U","staff"},{"HC08","bow"},{"UC31","axe"},{"OC03","sword"},{"O009","gun"},{"UC07","staff"},{"UC28","staff"},{"OC35","sword"},{"OC26","hammer"},{"OC25","axe"},{"HC22","sword"},{"UC13","hammer"},{"UC09","hammer"},{"OC32","staff"},{"UC00","fists"},{"Udre","sword"},{"Ulic","staff"},{"OC04","staff"},{"EC36","sword"},{"O00C","gun"},{"O00D","staff"},{"E00C","bow"},{"U005","fists"},{"U006","axe"},{"Otch","hammer"},{"U008","staff"}}
local function ease(x)
    x = clamp(x,0,1)
    return x*x*(3-2*x)
end

local function foot(phase,span,weight)
    local z = (phase < .5 and phase or phase-1)*span
    if abs(z) > .5 then
        local f = (phase*span-.5)/(span-1)
        local w = (span-1)*f*(1-f)
        z = .5-f*f*(3-2*f) + (1-2*f)*w/(1+5*w)
    end
    local sine = -z*weight
    return math.asin(sine),sine
end

-- hfoo and hmil share a flat boot. The toe and heel are .819 and
-- .519 studs from a hip axis 1.98 studs above the sole at unit scale.
-- Project the lower corner of each turning foot into the ground plane.
local function bootLift(sine)
    return math.sqrt(1-sine*sine)-1+math.max(-.819*sine,.519*sine)/1.98
end

-- Confirmed visible HP loss only. Do not attribute a hit to an attacker.
function Motion.hit(a,now,fraction,critical)
    if not a.legs or not a.legs.torso or a.retired or a.style=="cart" or a.style=="fixed"
        or (a.hitTime and now-a.hitTime<.18) then return end
    a.hitTime,a.hitForce=now,clamp(.32+fraction*3.2,.32,1)
    a.criticalHit=critical==true
    a.motionActive=true
end

-- Return a root for the existing model pivot. No horizontal attack lunge.
function Motion.advance(a,now)
    if not a.motionActive then return nil end
    local age = math.max(0,now-(a.time or now))
    local alpha = if a.travelTime > 0 then math.min(age/a.travelTime,1) else 1
    local spin = ease((now-a.turnStart)/.10)
    local pos = if alpha >= 1 then a.to.Position
        else a.from.Position + (a.to.Position-a.from.Position)*alpha
    local distance = vector.magnitude(pos-a.now.Position)
    if spin < 1 and a.turn ~= 0 then
        a.now = a.from.Rotation * R(0,a.turn*spin,0) + pos
    elseif alpha < 1 then
        a.now = a.to.Rotation + pos
    else
        a.now = a.to
    end
    a.bank = (a.startBank or 0)*(1-spin) + clamp(a.turn,-1,1)*4*spin*(1-spin)
    if distance > .000001 then
        if a.style == "cart" then
            a.wheel = ((a.wheel or 0)-distance/a.hip)%tau
        elseif a.style ~= "fixed" then
            local stride=a.stride
            if a.wasHero then
                local blend=a.runBlend or 0
                blend+=((a.runTarget or 0)-blend)*(1-math.exp(-distance/a.hip*2))
                a.runBlend=blend
                stride*=1+.37*blend
            end
            a.cycle = (a.cycle + distance/stride) % 1
            a.weight = math.min(1,a.weight+distance/(.27*a.hip))
            a.lastMove, a.release = now, a.weight
        end
    elseif a.lastMove and alpha >= 1 then
        a.weight = a.release * (1-ease((now-a.lastMove-.022)/.085))
        if a.weight == 0 then a.lastMove = nil end
    end
    attack(a,now)
    if a.hitTime then
        local u=(now-a.hitTime)/.27
        local peak=if a.criticalHit then .16 else .22
        local force=if a.criticalHit then 1.13 else a.hitForce
        a.flinch=force*ease(u/peak)*(1-ease((u-peak)/(1-peak)))
        if u>=1 then a.hitTime,a.flinch=nil,0 end
    end
    a.motionActive = a.hitTime~=nil or alpha < 1 or (spin < 1 and (a.turn ~= 0 or a.bank ~= 0))
        or a.primeUntil~=nil or a.weight > 0 or (a.pulse ~= nil and now-a.pulse < a.duration)
    if a.regentSpin then Regent.advance(a,now) end
    if a.weight == 0 then
        a.right, a.left = 0, 0
        a.runBlend,a.stepLift=0,0
        return a.now
    end
    local span = a.stride/a.hip
    -- Scale the contact arc with stride length so stance speed stays
    -- matched to travel. Rigid boots tuck under the coat on recovery.
    if a.wasHero then
        local blend=a.runBlend or 0
        local reach=1+.23*blend
        local arc=span*(1+.37*blend)/reach
        local amount=a.weight*reach
        a.right=foot(a.cycle,arc,amount)
        a.left=foot((a.cycle+.5)%1,arc,amount)
        local support=math.cos(tau*a.cycle)
        a.stepLift=(.066+.091*blend)*a.weight*a.hip*support*math.abs(support)
        local load=if a.guard or a.style=="hammer" or a.style=="axe" then .81 else 1
        local bounce=(.045+.043*blend)*(1-support*support)*load
        return a.now*F(0,bounce*a.weight*a.hip,0)
    end
    local rightSine,leftSine
    a.right,rightSine = foot(a.cycle,span,a.weight)
    a.left,leftSine = foot((a.cycle+.5)%1,span,a.weight)
    if (a.code=="hmil" or a.code=="hfoo") and a.legs and a.legs.head and a.legs[1] and a.legs[-1] then
        -- Move only the returned visual pivot. Never alter a.now or the step clock.
        local lift=math.max(0,bootLift(rightSine),bootLift(leftSine))*a.hip
        return if lift==0 then a.now else a.now*F(0,lift,0)
    end
    local style = a.style
    if style == "cart" or style == "fixed" or style == "none" then return a.now end
    local rise = if style=="wing" or style=="glider" or style=="tide" or style=="trident"
        then .065*math.sin(tau*a.cycle) else .053*(1-math.cos(2*tau*a.cycle))
    local height = rise*a.weight*a.hip
    return if height == 0 then a.now else a.now * F(0,height,0)
end


local mt={__mul=function(x,y) return y end}
local function root(x) return setmetatable({Position=vector.create(x,0,0),Rotation=0},mt) end
for _,entry in roster do
 for _,fps in {30,60,120} do
  for _,speed in {6,18} do
   local a={code=entry[1],style=entry[2],wasHero=true,weight=0,hip=2,stride=7,cycle=0,turnStart=0,turn=0,travelTime=0,now=root(0),motionActive=true,runTarget=if speed==6 then 0 else 1}
   local low,high=0,0
   for t=1,fps*3 do
    a.to=root(speed*t/fps)
    local y=Motion.advance(a,t/fps)
    assert(y>=0 and y<.19 and math.abs(a.left)<1.1 and math.abs(a.right)<1.1)
    low=math.min(low,a.stepLift)
    high=math.max(high,a.stepLift)
   end
   assert(low<-.1 and high>.1)
   if speed==18 then assert(a.runBlend>.99 and high>.28) else assert(a.runBlend==0 and high<.14) end
   Motion.advance(a,3.2)
   assert(a.weight==0 and a.stepLift==0 and a.left==0 and a.right==0)
  end
 end
end
print(#roster,"roster profiles x 3 fps x walk/run + stop passed")
