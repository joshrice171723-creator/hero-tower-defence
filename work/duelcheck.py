from pathlib import Path
p=Path('DuelServer.luau')
s=p.read_text().replace('Each bout gets its own timers, units and effects.', 'Reserve heroes retain health, mana and cooldowns.').replace('for _,list in C.heroes do','for _,list in {C.heroes[side]} do').replace('or not allowed(t.p,code)','or Tiers.team[code]~=t.side or not allowed(t.p,code)').replace('act(E,u,v,action,i)','act(E,u,v,action,i,aim,human)').replace('    local seen=visible(E,u,v)','''    local seen=visible(E,u,v)
    if human and seen and (action=="attack" or action=="cast") then
        local d=v.pos-u.pos
        local tolerance=math.rad(7)+math.atan2(2.5,math.max(1,d.Magnitude))
        seen=typeof(aim)=="Vector3" and math.abs(aim.Magnitude-1)<.05
            and (d.Magnitude<.1 or aim.Unit:Dot(d.Unit)>=math.cos(tolerance))
    end''').replace('and not t.ready then','and not t.ready then\n            m.dirty=true')
p.write_text(s)
s=s.replace('local C=require(S.Catalog)','local Drops=require(script.Parent.DuelDrops)\nlocal C=require(S.Catalog)').replace('then 5 else 90','then 8 else 90').replace('E.time+5','E.time+.6').replace('    local lost,score','    local a,b=m.E.contestants[1],m.E.contestants[2]\n    Drops.step(m,.1,a,b,a.pos,b.pos)\n    local lost,score').replace('fx=m.fx,teams={}','fx=m.fx,teams={},drops=m.drops').replace('skills={},items={},level=u.level','skills={},items={},level=u.level,strike=u.strike or 0,facing=u.facing or V(math.cos(u.angle),0,math.sin(u.angle))').replace('    place(u,pos)\n    E.fx','    place(u,pos)\n    if old then u.frozenUntil=math.max(u.frozenUntil,E.time+.6) end\n    E.fx').replace('            E.duelSwing(u,v)','            u.facing=if dist>0 then (v.pos-u.pos).Unit else u.facing\n            E.duelSwing(u,v)').replace('    local pos=u.pos','    if dir.Magnitude>.01 then u.facing=dir.Unit end\n    local pos=u.pos').replace('local scale=16','local scale=12').replace('    u.vy=if y<=ground','    u.vy=if y<=ground')
p.write_text(s)
