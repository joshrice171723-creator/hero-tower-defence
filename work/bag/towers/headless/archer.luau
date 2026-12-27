for k,d in require("./Catalog").units do if d.name and (d.name:find("Quill Hunter") or d.name:find("Archer")) then print(k,d.name,d.range,d.missileSpeed) end end
