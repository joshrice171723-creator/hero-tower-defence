-- Shared by the combat simulation and the offer inspector.
local CombatMath = {}
function CombatMath.armorFactor(armor)
    return armor>=0 and 1/(1+.06*armor) or 2-.94^(-armor)
end
function CombatMath.attackInterval(d,agi,haste)
    return math.max(.1,(d.cooldown or 1.5)/math.clamp(1+(haste or 0)+.02*(agi or 0),.2,5))
end
function CombatMath.baseInterval(d)
    local agi=math.floor((d.agi or 0)+((d.level or 1)-1)*(d.agiGain or 0)+.00001)
    return CombatMath.attackInterval(d,agi,0)
end
-- Armed tower profiles only. The Lantern and Jail Sentinel are not on this list.
local towers={
    owtw=true,o002=true,o003=true,o001=true,o004=true,
    hctw=true,h000=true,h002=true,h003=true,h004=true,
    o000=true,h001=true,o00E=true,o00F=true,o00K=true,o00L=true,
    h00D=true,h005=true,o007=true,o00J=true,o005=true,o008=true,
}
function CombatMath.attackDamage(d,base,rolled)
    if not d.building or not towers[d.id] then return base+rolled end
    -- Scale the rolled weapon once by 1.055 before mitigation. Flat bonuses stay flat.
    return (d.damage+rolled)*211/200+(base-d.damage)
end
function CombatMath.damageBounds(d,base)
    local n=(d.sides or 0)>0 and d.dice or 0
    return CombatMath.attackDamage(d,base,n),CombatMath.attackDamage(d,base,n*(d.sides or 0))
end
function CombatMath.baseDps(d)
    local mean=CombatMath.attackDamage(d,d.damage,d.sides>0 and d.dice*(1+d.sides)*.5 or 0)
    return mean/CombatMath.baseInterval(d)
end
return CombatMath
