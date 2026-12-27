-- SpellBook determines target shape. Tags describe Spells.cast, onAttack and aura effects.
local book=require(game:GetService("ReplicatedStorage"):WaitForChild("Shared"):WaitForChild("SpellBook"))
local Intent={}
local dual={AHhb=true,AUdc=true,Alsh=true}
function Intent.selfDefault(id)
    local s=book[id]
    return s and (s.target=="ally" or (s.target=="unit" and dual[id]==true)) or false
end
function Intent.prompt(id)
    return dual[id] and "Target ally or enemy" or "Target ally"
end
local effects={}
local function group(tags,ids)
    for id in string.gmatch(ids,"%S+") do
        assert(book[id] and not effects[id],id)
        effects[id]=tags
    end
end
group("Buff · AoE","AEah AEar AHab AHad AOae ACac Aakb ACro Aroa")
group("Buff · Heal · AoE","AUau AUav")
group("Defense","AEev ACev")
group("Attack","AOcr ACbh ANbh AHca AHfa AEer AEmb AHtb ANfb ANfd")
group("Revive","AOre")
group("Vision","Ault AEst")
group("Inventory","AInv")
group("Attack · AoE","AEim AEsb AHtc AOws AOw2 AHbz ANrf AOeq AOsh AOs2 AUcs AUdd AUfn Alsh")
group("Attack · Chain","AOcl")
group("Buff · Attack · AoE","AOww")
group("Buff · Attack","AOwk")
group("Buff","AEme AHav ACds AUfu ACam ACbl Ablo ACif ACuf")
group("Heal · Buff","ACrj")
group("Heal · Attack","AHhb AUdc")
group("Heal · AoE","AEtq Ahwd")
group("Revive · AoE","AHre AUan")
group("Summon","AHwe AOmi AOsf AIfs AIir Arai ANdp")
group("Summon · Attack · AoE","AUin")
group("Dispel · Attack · AoE","Adis")
group("Debuff","AUsl ACcr ACcs ACcy ACsw")
function Intent.tags(id)
    local s=book[id]
    local tags=effects[id] or ""
    if s and s.target=="passive" then return "Passive · "..tags end
    if s and s.target=="point" then return "Ground · "..tags end
    if s and (s.target=="ally" or s.target=="unit" or s.target=="enemy") then return "Targeted · "..tags end
    return tags
end
return Intent
