local E=require("./Engine").new({{player=true,code="HC08",t=1},{player=true,code="Hmkg",t=2},{player=true,code="Emoo",t=2}},"Regular")
local a,b,c=table.unpack(E.heroes)
local function move(u,d) E.warp(u,-1000+d,-4224) u.invulnUntil=0 u.nextHit=100 end
move(a,0) move(b,1000) move(c,1100)
local mob=E.spawn("n007",2,-880,-4224)
mob.frozenUntil=100 b.frozenUntil=100 c.frozenUntil=100
local function check(name,target)
 E.step()
 print(name,a.target,target.uid)
 assert(a.target==target.uid)
end
check("mob outside hero reach",mob)
move(b,480) move(c,315)
check("switch to nearest hero",c)
check("retain hero",c)
c.invulnUntil=100
check("skip invulnerable",b)
E.attack(a,mob)
check("manual mob order",mob)
a.manual=nil a.hold=true
check("hold and prioritize",b)
move(b,900)
check("return to mob",mob)
