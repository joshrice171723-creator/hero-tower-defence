            elseif action=="dash" then
                if E.time<(t.dashAt or 0) or math.max(u.stunUntil,u.frozenUntil,u.channelUntil,u.rootUntil)>E.time then return end
                local dir=t.dir
                if dir.Magnitude<.1 or t.expires<E.time then
                    if typeof(a)~="Vector3" or not (math.abs(a.Magnitude-1)<.05) then return end
                    dir=V(a.X,0,a.Z)
                end
                if dir.Magnitude<.1 then return end
                t.dashAt=E.time+3
                u.dash=dir.Unit*4 u.dashSteps=2
            elseif action=="assist" then
                if (a~=1 and a~=2) or (t.assistAt or 0)>E.time or math.max(u.stunUntil,u.frozenUntil,u.channelUntil)>E.time then return end
                local partner=t.heroes[(t.active-1+a)%3+1]
                if not partner or partner.hp<=0 or not visible(E,u,v) then return end
                local diff=v.pos-u.pos
                if diff.Magnitude>math.max(16,(partner.range+24)/scale) then return end
                if typeof(b)~="Vector3" or not (math.abs(b.Magnitude-1)<.05) or (diff.Magnitude>.1 and b:Dot(diff.Unit)<.91) then return end
                t.assistAt=E.time+9
                local offset=V(-diff.Z,0,diff.X)
                local pos=Map.move(u.pos,u.pos+(if offset.Magnitude>.1 then offset.Unit*3 else V(3,0,0)),E.broken)
                table.insert(m.fx,{kind="assist",side=u.t,code=partner.code,pos=pos,target=v.pos})
                local start=pos
                local at=v.pos
                table.insert(m.assists,{from=start,to=at,by=u,target=v,power=partner.damage*.8,time=E.time+.3})
