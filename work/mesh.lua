        local fallback=model:GetChildren()
        task.defer(function()
            local built=packedParts(model,packed[index],index==2,function(p,center)
                p.Name="Blender stall"
                p.CFrame=base*F(0,0,-7)*F(center)
            end)
            if not built then return end
            for _,p in fallback do hits[p]=nil p:Destroy() end
            for _,p in built do register(p) p.Parent=model end
            local sign=part("Inscription",F(0,9.69,-3.3),12.7,1.52,.035,ink)
            sign.Transparency=1
            inscription(sign,g.title,linen)
            -- Keep the fabric independent of the baked stone and metal.
            local lamps,flags,emitters={},{},{}
            local duel=index==1
            local warm=rgb(255,172,78)
            local accent=if duel then rgb(185,91,255) else rgb(255,185,57)
            local function motes(p,tint,rate,spread)
                local e=Instance.new("ParticleEmitter")
                e.Name="Firelight"
                e.Texture="rbxasset://textures/particles/sparkles_main.dds"
                e.Color=ColorSequence.new(linen,tint)
                e.LightEmission=1
                e.LightInfluence=0
                e.Rate=rate
                e.Speed=NumberRange.new(.45,1.25)
                e.SpreadAngle=Vector2.new(spread,spread)
                e.Lifetime=NumberRange.new(.65,1.6)
                e.Rotation=NumberRange.new(-180,180)
                e.RotSpeed=NumberRange.new(-70,70)
                e.Size=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.32,.26),NumberSequenceKeypoint.new(1,0)})
                e.Transparency=NumberSequence.new(.13,.9)
                e.Parent=p
                table.insert(emitters,e)
            end
            local function glow(p,tint,range,brightness)
                local l=Instance.new("PointLight",p)
                l.Color,l.Range,l.Brightness=tint,range,brightness
                return l
            end
            local crest=part("Crest shimmer",F(0,13.48,if duel then -2.04 else -2.52),2.2,1.8,.06,accent,M.Neon)
            crest.Transparency=1
            crest.CanQuery=false
            local shine=glow(crest,accent,5,1)
            motes(crest,accent,6,46)
            local hearth=part("Counter glow",F(0,7.72,-4.38),.1,.1,.1,linen,M.Neon)
            hearth.Transparency=1
            hearth.CanQuery=false
            glow(hearth,if duel then rgb(168,192,255) else linen,6,.76)
            for _,s in {-1,1} do
                local lamp=part("Lantern",F(s*5.77,7.32,-3.21),.54,.91,.54,linen,M.Neon)
                table.insert(lamps,glow(lamp,warm,7,1.3))
                motes(lamp,warm,3,22)
                -- Snow rests on the roof's outer slopes, away from the lettering.
                local function roof(x)
                    return 10.77+(if duel then 4.85*(1-x/7.66)^1.55 else math.max(0,4.25-.635*x))
                end
                for j=4,8 do
                    local a,b=j*7.66/9,(j+1)*7.66/9
                    local za,zb=roof(a),roof(b)
                    local length=math.sqrt((b-a)^2+(za-zb)^2)
                    local f=F(s*(a+b)/2,(za+zb)/2+.19,-4.13)*R(0,0,s*math.atan2(zb-za,b-a))
                    part("Snow drift",f,length+.07,.16+.055*math.cos(j*4+s),1.33+.26*math.cos(j*5),snow,M.Snow)
                end
                if duel then continue end
                local strips={}
                for i=1,12 do
                    local gap=math.max(0,(i-8)/4)*.38
                    local h=.86+.025*math.sin(i*.7)
                    local clothColor=rgb(202+math.floor(22*math.sin(i*.85)),24,49)
                    local function ribbon(height,y)
                        local panel=part("Windblown silk",F(),.201,height,.034,clothColor,M.Fabric)
                        panel.CanQuery=false
                        table.insert(strips,{panel=panel,i=i,y=y})
                    end
                    if gap==0 then ribbon(h,0) else
                        ribbon((h-gap)/2,(h+gap)/4)
                        ribbon((h-gap)/2,-(h+gap)/4)
                    end
                end
                table.insert(flags,{pole=base*F(s*6.48,14.46,-4.79),side=s,strips=strips})
            end
            local nextTick=0
            local function breeze()
                local now=os.clock()
                if now<nextTick or not model.Parent then return end
                local cam=workspace.CurrentCamera
                local distance=cam and (cam.CFrame.Position-base.Position).Magnitude or 0
                nextTick=now+1/(if distance<80 then 24 else 8)
                for _,e in emitters do e.Enabled=distance<105 end
                if distance>145 then return end
                shine.Brightness=1.03+.38*math.sin(now*1.82+index)
                for i,l in lamps do
                    l.Brightness=1.42+.31*math.noise(now*6,i,index)+.13*math.sin(now*7+i)
                end
                for _,flag in flags do
                    local function wave(i)
                        local u=i/12
                        local a=now*4.1+flag.side*.52-u*6.3
                        return V(i*.173,u*(.12*math.sin(a)-.07),u*(.29*math.sin(a)+.088*math.sin(1.9*a)))
                    end
                    for _,v in flag.strips do
                        local a,b=wave(v.i-1),wave(v.i)
                        local x=(b-a).Unit
                        v.panel.Size=V((b-a).Magnitude+.014,v.panel.Size.Y,.034)
                        v.panel.CFrame=flag.pole*F((a+b)*.5+V(0,v.y,0))*R(0,math.atan2(-x.Z,x.X),0)
                    end
                end
            end
            breeze()
            local wind=game:GetService("RunService").Heartbeat:Connect(breeze)
            model.Destroying:Once(function() wind:Disconnect() end)
        end)
