-- Marked lines are filled with unchanged pinned DEV source by run.py.
local function launch(code,x,speed)
    local d={missileSpeed=speed*16}
    local C={units={[code]=d}}
    local u={x=0,y=0,code=code,t=1,range=800,nextHit=0,cooldown=1}
    local v={x=x*16,y=0,uid=1,alive=true}
    local timers={}
    local E={time=0,phase="fight",units={v},hits=0}
    function E.fx(key,_,_,dest,_,_,flight)
        assert(key=="bolt")
        E.travel=flight
        E.x=dest/16
    end
    function E.hit(_,target)
        assert(target==v)
        E.hits+=1
        E.impact=E.time
        E.z=-v.y/16
        return 1
    end
    local CombatMath={attackDamage=function() return 1 end}
    local Ground,Economy,Spells={confirm=noop},{onAttack=noop},{onAttack=noop}
    local function roll() return 0 end
    -- ENGINE 63
    -- ENGINE 115
    -- ENGINE 342
    swing(u,v)
    function E.tick(t,z)
        E.time=t
        v.y=-z*16
        -- ENGINE 589
    end
    E.pending=timers
    return E,v
end

local FX,active,clock={}, {},0
do
    local RS={IsClient=function() return true end,RenderStepped=RS.RenderStepped}
    local os={clock=function() return clock end}
    local Profiles=modules.TowerSpellProfiles
    local maxActive,gui,neon=9,{},nil
    local folds,foldDraw,addCard,request=noop,noop,noop,noop
    -- FX 108
    -- FX 159
    -- FX 281
    -- Only flight, landing time and retirement are measured.
    local function land(job,now) job.landed=now end
    -- FX 387
    end)
end
