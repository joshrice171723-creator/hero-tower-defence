local C=require("./Catalog")
for id,u in C.units do
 local count=0
 for _,c in u.shop or {} do if C.items[c] then count+=1 print(c,C.items[c].name,C.items[c].cost,C.items[c].wood) end end
 if count>0 then print("SHOP",id,u.name,count) end
end
