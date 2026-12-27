-- All accents use the same vendor hit test, transform and lifetime as their host.
-- Ambient effects rely on native emitters. No per-frame tasks or uploaded textures.
local D={}
local F,R,C=CFrame.new,CFrame.Angles,Color3.fromRGB
local pi=math.pi
local M=Enum.Material
local gold,bronze,ivory=C(254,187,59),C(162,87,39),C(255,237,158)
local ink,slate,steel,snow=C(20,31,58),C(81,99,131),C(166,197,218),C(232,247,255)
local oak,leather=C(133,69,35),C(73,39,25)
local mint,ember,violet=C(70,253,203),C(255,115,27),C(203,124,255)

local function motes(anchor,color,hot)
    local effect=Instance.new("ParticleEmitter")
    effect.Name=hot and "Sparks" or "Stardust"
    effect.Texture="rbxasset://textures/particles/sparkles_main.dds"
    effect.LightEmission=.48
    effect.LightInfluence=0
    effect.Color=ColorSequence.new(color,ivory)
    effect.Size=NumberSequence.new(hot and .56 or .71,.18)
    effect.Transparency=NumberSequence.new(.31,1)
    effect.Rate=hot and 3 or 2
    effect.Speed=NumberRange.new(1.3,hot and 4 or 2.4)
    effect.Lifetime=NumberRange.new(.65,1.35)
    effect.SpreadAngle=Vector2.new(22,22)
    effect.RotSpeed=NumberRange.new(-70,70)
    effect.Parent=anchor
end

function D.uniform(p,f,col,role)
    local knight=role==2 or role==4 or role=="anvil"
    local mystic=role=="potion" or role=="eye"
    local cap=knight and slate or role==1 and gold or role==5 and C(32,129,98) or col
    p(f*F(0,3.41,0),1.46,.56,1.43,cap,knight and M.Metal or M.Fabric,"c")
    p(f*F(0,3.23,0),mystic and 2.16 or 1.56,.16,mystic and 2.16 or 1.54,knight and gold or ivory,nil,"c")
    if mystic then
        p(f*F(.15,3.85,0)*R(0,0,-.41),.84,.84,.85,col,M.Fabric,"c")
        p(f*F(.46,4.27,0),.49,.49,.49,mint,M.Neon,"s")
    elseif knight then
        p(f*F(0,3.82,0),.37,.51,1.23,col,M.Fabric)
        p(f*F(0,2.9,.58),.18,.71,.12,gold,M.Metal)
    elseif role==3 or role==6 then
        p(f*F(0,2.43,.51),1.1,.59,.41,role==6 and snow or leather,nil,"s")
    end
    p(f*F(0,1.86,.44)*R(0,0,.69),.27,1.41,.16,leather)
end

function D.flag(p,f,col,edge)
    -- Folded fabric at two angles to keep the silhouette even from high above.
    p(f*F(.98,0,.24)*R(0,-.25,0),2,1.57,.16,col,M.Fabric)
    local endFold=f*F(2.69,.1,.28)*R(0,.27,0)*R(0,0,.13)
    p(endFold,1.66,1.56,.16,col:Lerp(ink,.26),M.Fabric)
    p(endFold*F(.75,0,0),.18,1.6,.23,gold)
    p(f*F(.94,0,.38)*R(0,-.25,.785),.81,.81,.18,edge)
end

local function blade(p,f)
    p(f*F(0,-1.05,0),.29,1.34,.31,leather,M.Wood)
    p(f*F(0,-.56,0),1.48,.31,.43,gold,M.Metal)
    p(f*F(0,.76,0),.48,2.43,.25,steel,M.Metal)
    p(f*F(0,2,0)*R(0,0,.785),.36,.36,.24,snow)
end

function D.armory(p,f,col)
    p(f*F(0,.78,0),3.25,1.45,1.76,oak,M.Wood)
    p(f*F(0,1.37,0),3.5,.33,1.9,bronze,M.Metal)
    for _,k in {-1,1} do blade(p,f*F(k*.69,1.92,0)*R(0,0,-k*.32)) end
    p(f*F(0,.96,1)*R(0,0,.785),1.43,1.43,.28,gold)
    p(f*F(0,.96,1.19)*R(0,0,.785),1.09,1.09,.19,col)
end

function D.hall(p,index,count,col)
    if index~=1 and index~=count then return end
    -- End towers break the long roofline. Their inner edges clear the six seals.
    local side=index==1 and -1 or 1
    local f=F(5.88*side,0,-1.94)
    p(f*F(0,7.09,0),4.08,6.48,4.06,slate,M.Slate)
    p(f*F(0,10.25,0),4.4,.71,4.37,ink)
    p(f*F(0,10.65,0),4.32,.29,4.4,gold)
    for _,k in {-1,1} do
        p(f*F(k*.94,11.28,0),.59,1.79,2.76,ivory,M.Neon)
    end
    p(f*F(0,11.51,0),3.64,1.57,2.56,slate,M.Slate)
    p(f*F(0,12.34,0),4.44,.47,4.14,col)
    p(f*F(0,12.6,0),4.56,.32,4.21,snow)
    for _,k in {-1,1} do
        p(f*F(k*1.55,13,0),1.41,.81,4,col)
        p(f*F(k*1.55,13.43,0),1.5,.3,4.11,snow)
    end
    p(f*F(0,14.3,0),.24,4,.24,gold)
    D.flag(p,f*F(0,15.34,0),col,ivory)
end

function D.citadel(p,col,sign,accent)
    for _,k in {-1,1} do
        local f=F(k*6.26,9.94,-1.81)
        p(f,3.31,2.34,2.85,col)
        p(f*F(0,1.11,0),3.54,.41,3.14,gold)
        if sign=="moon" then
            p(f*F(0,2.17,0)*R(.49,.22,.785),1.84,1.84,1.84,accent,M.Neon)
            p(f*F(0,2,0)*R(.49,.22,.785),2.26,2.26,2.26,col,M.Glass).Transparency=.52
        else
            for _,j in {-1,1} do
                p(f*F(j,1.8,0),1.07,1.23,2.91,col)
                p(f*F(j,2.4,0),1.26,.39,3,snow)
            end
        end
    end
end

function D.stock(p,f,sign,side)
    if sign=="shirt" and side==1 then
        D.armory(p,f,C(40,108,192))
        return
    end
    if sign=="anvil" or sign=="fire" then
        p(f*F(0,1.1,0),2.46,2.2,2.21,slate,M.Slate)
        p(f*F(0,2.17,0),2.81,.47,2.46,ink,M.Metal)
        local coal=p(f*F(0,2.51,0),2.26,.47,1.98,ember,M.Neon)
        for _,k in {-1,1} do
            p(f*F(k*.48,2.91,0)*R(0,.44,k*.67),.86,1.15,1.31,ink,M.Slate)
        end
        if side==1 then motes(coal,ember,true) end
        return
    end
    p(f*F(0,1.39,0),2.11,2.52,2.11,oak,M.Wood,"c")
    for _,y in {.52,2.25} do p(f*F(0,y,0),2.29,.28,2.29,ink,nil,"c") end
    p(f*F(0,2.65,0),2.28,.31,2.28,snow,nil,"c")
end

local function furnace(p,f,h)
    p(f*F(0,h-3,0),3,6,3,slate,M.Slate)
    p(f*F(0,h-2.34,0),3.16,.43,3.16,bronze,M.Metal)
    p(f*F(0,h-.67,0),3.35,.66,3.32,ink,M.Metal)
    p(f*F(0,h-.23,0),3.64,.38,3.65,bronze,M.Metal)
    for _,k in {-1,1} do
        p(f*F(k*.6,h-1.55,1.51),.47,1.01,.18,ember,M.Neon)
    end
    local fire=p(f*F(0,h,0),2.74,.26,2.7,ember,M.Neon)
    motes(fire,ember,true)
    local smoke=Instance.new("Smoke")
    smoke.Color=slate
    smoke.Size=1.91
    smoke.RiseVelocity=2
    smoke.Opacity=.105
    smoke.Parent=fire
end

local function still(p,f,col)
    p(f*F(0,9.38,0),4.22,4.65,4.22,bronze,M.Metal,"s")
    p(f*F(0,9.44,0),4.29,.39,4.29,gold,nil,"c")
    p(f*F(0,11.78,0),1.41,1.89,1.41,bronze,M.Metal,"c")
    p(f*F(0,12.52,0),1.87,.39,1.87,gold,nil,"c")
    p(f*F(1.41,12.13,0)*R(0,0,pi/2),.65,2.55,.65,bronze,M.Metal,"c")
    p(f*F(2.61,11.07,0),.71,2.75,.71,bronze,M.Metal,"c")
    local brew=p(f*F(0,12.82,0),1.42,.28,1.42,mint,M.Neon,"c")
    motes(brew,mint,false)
    for i=1,3 do
        local size=1.15-.19*i
        p(f*F(i%2-.53,12.59+i*.93,0),size,size,size,i==2 and col:Lerp(snow,.52) or mint,M.Neon,"s")
    end
end

function D.market(p,col,sign,side)
    if sign=="potion" then
        still(p,F(-side*.8,0,-1.73),col)
        local f=F(side*.78,9.25,-1.79)
        p(f,4.34,3.65,4.34,ink,nil,"c")
        p(f*F(0,1.83,0),4.64,.36,4.64,gold,nil,"c")
        for i=1,4 do
            local w=5.85-i*1.12
            p(f*F(i*i*.064,1.79+i*.72,0)*R(0,0,-.095*i),w,1.28,w,col:Lerp(ink,.13*i),nil,"c")
        end
        p(f*F(1.29,5.38,0)*R(0,0,.785),.9,.9,.9,mint,M.Neon)
    elseif sign=="fire" or sign=="anvil" then
        furnace(p,F(side*.82,0,-1.9),sign=="fire" and 14.74 or 12.28)
        if sign=="fire" then
            furnace(p,F(-side*.83,0,-1.9),12.13)
        else
            local f=F(-side*.76,10.53,-1.31)*R(0,0,.55)
            p(f,1,6.72,1,oak,M.Wood)
            p(f*F(0,2.11,0),4.49,2.67,2.77,ink,M.Metal)
            p(f*F(0,2.11,0),1.37,2.91,2.95,gold,M.Metal)
        end
    elseif sign=="eye" then
        for _,k in {-1,1} do
            local f=F(k*side*.81,9.32,-1.34)
            p(f,3.71,1.68,3.71,ink,nil,"c")
            p(f*F(0,.86,0),3.91,.46,3.91,gold,nil,"c")
            p(f*F(0,1.15,0),3.42,.13,3.42,mint,M.Neon,"c")
            local gem=p(f*F(0,3.54,0)*R(.58,0,.785),2.4,2.4,2.4,k<0 and mint or violet,M.Neon)
            motes(gem,mint,false)
        end
    else
        for _,k in {-1,1} do
            local f=F(k*side*.8,0,-1)
            p(f*F(0,10.56,0),.29,6.52,.29,gold)
            D.flag(p,f*F(0,12.71,0),col,ivory)
            p(f*F(0,10.23,1.33)*R(0,0,.785),2.65,2.65,.49,bronze)
            p(f*F(0,10.28,1.65)*R(0,0,.785),2.18,2.18,.3,col)
            p(f*F(0,10.28,1.89)*R(0,0,.785),.87,.87,.21,ivory)
        end
    end
end

return D
