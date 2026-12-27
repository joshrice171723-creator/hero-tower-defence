local Engine=require("./Engine")
for _,code in {"o002","h001","HC08","Emoo","earc","e000"} do
 local E,shooter,v,launch,travel
 E=Engine.new({{player=true,code=if code=="HC08" or code=="Emoo" then code else "Hmkg",t=1}},"Regular",nil,function(key,x,y,x2,y2,t,dt)
  if key=="bolt" and x==shooter.x and y==shooter.y and not launch then
   launch=E.time travel=dt assert(v.alive and v.hp==1)
  end
 end)
 for _,u in E.units do
  if not shooter and u.code==code and u.t==1 then shooter=u else u.frozenUntil=100 end
 end
 if not shooter then shooter=E.spawn(code,1,-1000,-4224) end
 if shooter.hero then E.warp(shooter,-1000,-4224) end
 v=E.spawn("n007",2,shooter.x+475,shooter.y)
 v.frozenUntil=20 v.hp=1
 if shooter.hero then E.attack(shooter,v) end
 for i=1,25 do E.step() if not v.alive then break end end
 print(code,launch,travel,E.time,v.alive)
 assert(launch and not v.alive and E.time>=launch+travel+.125)
end


