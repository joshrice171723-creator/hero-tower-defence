local c=require("./Catalog").units
for _,a in require("./Positions") do
 if a[2]==1 then local d=c[a[1]] print(a[1],a[3],a[4],d.range,d.missileSpeed,d.sight,d.nightSight) end
end
