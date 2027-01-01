-- Player-facing slot order only. Simulation keys, bot kits, prices and FX remain canonical.
local Guide={}
local keys={"Q","E","R","T","extra1","extra2"}
local numbers={Q=1,E=2,R=3,T=4,extra1=5,extra2=6}
local kits={
    E00A={slot=3,tag={"Dash","Reveal","Weaken","Bash"},other={"Speed","Empower","Stealth","Dodge"},slayer={"Speed","Empower","Stealth","Dodge"}},
    E00B={slot=1,tag={"Slow","Leech","Empower","Shoot"},other={"Slow","Leech","Empower","Stun"},slayer={"Slow","Leech","Empower","Stun"}},
    E00C={slot=1,tag={"Weaken","Haste","Reveal","Slow"},other={"Strike","Morph","Empower","Weaken"},slayer={"Strike","Morph","Empower","Weaken"}},
    E00D={slot=2,tag={"Stealth","Thrust","Reflect","Heal"},other={"Stealth","Charge","Reflect","Heal"},slayer={"Stealth","Charge","Reflect","Heal"}},
    EC01={slot=1,tag={"Burst","Slow","Guard","Blind"},other={"Beam","Slow","Fortify","Blind"},slayer={"Chain","Slow","Fortify","Blind"}},
    EC02={slot=2,tag={"Root","Snare","Volley","Heal"},other={"Root","Snare","Volley","Heal"},slayer={"Root","Snare","Volley","Heal"}},
    EC11={slot=1,tag={"Trap","Drain","Leech","Sprint"},other={"Chill","Drain","Leech","Morph"},slayer={"Chill","Drain","Leech","Morph"}},
    EC14={slot=1,tag={"Pounce","Summon","Morph","Lift"},other={"Pounce","Summon","Morph","Lift"},slayer={"Pounce","Summon","Morph","Lift"}},
    EC29={slot=2,tag={"Drain","Rush","Slash","Guard"},other={"Drain","Stun","Crit","Empower"},slayer={"Drain","Stun","Crit","Empower"}},
    EC34={slot=1,tag={"Root","Slash","Heal","Slow"},other={"Root","Crit","Heal","Slow"},slayer={"Root","Crit","Heal","Slow"}},
    EC36={slot=1,tag={"Slow","Sprint","Haste","Slow"},other={"Slow","Dodge","Morph","Slow"},slayer={"Slow","Dodge","Morph","Slow"}},
    Edem={slot=1,tag={"Wave","Escape","Guard","Disrupt"},other={"Wave","Dodge","Fortify","Empower"},slayer={"Wave","Dodge","Fortify","Empower"}},
    Emoo={slot=2,tag={"Leech","Finish","Recoil","Slow"},other={"Decay","Wave","Empower","Slow"},slayer={"Decay","Wave","Empower","Slow"}},
    H00P={slot=4,tag={"Throw","Thrust","Guard","Rally"},other={"Reflect","Haste","Armor","Empower"},slayer={"Reflect","Haste","Armor","Empower"}},
    H00R={slot=1,tag={"Drain","Armor","Bleed","Leap"},other={"Drain","Dodge","Crit","Stun"},slayer={"Drain","Dodge","Crit","Stun"}},
    H00S={slot=1,tag={"Leech","Reveal","Guard","Recoil"},other={"Smite","Scout","Immune","Dodge"},slayer={"Smite","Scout","Immune","Dodge"}},
    H00U={slot=2,tag={"Shoot","Guard","Cleanse","Burst"},other={"Mana","Summon","Dispel","Summon"},slayer={"Mana","Summon","Dispel","Summon"}},
    HC06={slot=2,tag={"Heal","Stagger","Guard","Leech"},other={"Smite","Stun","Armor","Decay"},slayer={"Smite","Stun","Armor","Decay"}},
    HC08={slot=1,tag={"Charge","Reveal","Heal","Weaken"},other={"Charge","Empower","Revive","Blind"},slayer={"Charge","Empower","Revive","Blind"}},
    HC10={slot=3,tag={"Shove","Burn","Leap","Launch"},other={"Shove","Burn","Leap","Launch"},slayer={"Shove","Burn","Leap","Launch"}},
    HC22={slot=2,tag={"Smite","Launch","Decoys","Spin"},other={"Smite","Launch","Decoys","Spin"},slayer={"Smite","Launch","Decoys","Spin"}},
    HC23={slot=2,tag={"Smite","Stagger","Heal","Reflect"},other={"Smite","Stun","Revive","Decoys"},slayer={"Smite","Stun","Revive","Decoys"}},
    HC24={slot=2,tag={"Fortify","Boomerang","Charge","Stun"},other={"Fortify","Boomerang","Charge","Stun"},slayer={"Fortify","Boomerang","Charge","Stun"}},
    HC30={slot=1,tag={"Bind","Slow","Root","Burst"},other={"Beam","Chill","Root","Burn"},slayer={"Chain","Chill","Root","Burn"}},
    HC33={slot=1,tag={"Burst","Slow","Hail","Armor"},other={"Burst","Slow","Hail","Armor"},slayer={"Burst","Slow","Hail","Armor"}},
    Hamg={slot=2,tag={"Shoot","Split","Leech","Heal"},other={"Mana","Armor","Summon","Heal"},slayer={"Mana","Armor","Summon","Heal"}},
    Hmkg={slot=1,tag={"Rush","Guard","Slash","Empower"},other={"Stun","Armor","Crit","Empower"},slayer={"Stun","Armor","Crit","Empower"}},
    O009={slot=3,tag={"Rush","Empower","Stagger","Retreat"},other={"Wave","Empower","Stun","Revive"},slayer={"Wave","Empower","Stun","Revive"}},
    O00A={slot=1,tag={"Root","Cleave","Reflect","Empower"},other={"Root","Crit","Reflect","Fortify"},slayer={"Root","Crit","Reflect","Fortify"}},
    O00C={slot=1,tag={"Slow","Finish","Guard","Recoil"},other={"Slow","Crit","Fortify","Burn"},slayer={"Slow","Crit","Fortify","Burn"}},
    O00D={slot=1,tag={"Slash","Escape","Weaken","Stealth"},other={"Charge","Dodge","Decoys","Stealth"},slayer={"Charge","Dodge","Decoys","Stealth"}},
    OC03={slot=3,tag={"Drain","Uppercut","Slow","Finish"},other={"Drain","Crit","Stun","Spin"},slayer={"Drain","Crit","Stun","Spin"}},
    OC04={slot=2,tag={"Reflect","Slow","Barrage","Shield"},other={"Decoys","Beam","Barrage","Shield"},slayer={"Decoys","Chain","Barrage","Shield"}},
    OC25={slot=1,tag={"Stagger","Sprint","Heal","Shoot"},other={"Stun","Haste","Revive","Beam"},slayer={"Stun","Haste","Revive","Chain"}},
    OC26={slot=2,tag={"Heal","Smash","Thrust","Shoot"},other={"Revive","Cone","Crit","Stun"},slayer={"Revive","Cone","Crit","Stun"}},
    OC27={slot=2,tag={"Sprint","Stagger","Shoot","Empower"},other={"Dodge","Stun","Crit","Empower"},slayer={"Dodge","Stun","Crit","Empower"}},
    OC32={slot=1,tag={"Volley","Burn","Stealth","Dash"},other={"Volley","Burn","Stealth","Dash"},slayer={"Volley","Burn","Stealth","Dash"}},
    OC35={slot=1,tag={"Slow","Leech","Haste","Throw"},other={"Slow","Leech","Haste","Stun"},slayer={"Slow","Leech","Haste","Stun"}},
    Otch={slot=1,tag={"Charge","Slow","Throw","Guard"},other={"Wave","Stun","Haste","Revive"},slayer={"Wave","Stun","Haste","Revive"}},
    U005={slot=3,tag={"Reflect","Guard","Bite","Shoot"},other={"Reflect","Summon","Summon","Summon"},slayer={"Reflect","Summon","Summon","Summon"}},
    U006={slot=1,tag={"Decay","Burn","Heal","Leech"},other={"Decay","Burn","Heal","Summon"},slayer={"Decay","Burn","Heal","Summon"}},
    U008={slot=2,tag={"Finish","Slow","Reflect","Haste"},other={"Empower","Chill","Armor","Haste","Summon"},slayer={"Empower","Chill","Armor","Haste"}},
    UC00={slot=2,tag={"Rush","Stagger","Guard","Wave"},other={"Speed","Stun","Fortify","Empower"},slayer={"Speed","Stun","Fortify","Empower"}},
    UC07={slot=1,tag={"Slow","Retreat","Sleep","Leech"},other={"Chill","Mana","Sleep","Decay"},slayer={"Chill","Mana","Sleep","Decay"}},
    UC09={slot=1,tag={"Stagger","Slow","Leech","Shred"},other={"Cone","Stun","Leech","Quake"},slayer={"Cone","Stun","Leech","Quake"}},
    UC13={slot=2,tag={"Leech","Stagger","Leech","Weaken"},other={"Smite","Stun","Raise","Weaken"},slayer={"Smite","Stun","Raise","Weaken"}},
    UC28={slot=3,tag={"Summon","Freeze","Blast","Cone"},other={"Summon","Freeze","Blast","Cone"},slayer={"Summon","Freeze","Blast","Cone"}},
    UC31={slot=2,tag={"Wave","Stagger","Sprint","Guard"},other={"Cone","Stun","Speed","Raise"},slayer={"Cone","Stun","Speed","Raise"}},
    Udre={slot=2,tag={"Sleep","Spin","Barrage","Pull"},other={"Sleep","Spin","Barrage","Pull"},slayer={"Sleep","Spin","Barrage","Pull"}},
    Ulic={slot=1,tag={"Launch","Leech","Raise","Root"},other={"Launch","Leech","Raise","Root"},slayer={"Launch","Leech","Raise","Root"}},
}
function Guide.slot(code,display)
    local kit=kits[code]
    if not kit then return display end
    if display==4 then return kit.slot end
    if display==kit.slot then return 4 end
    return display
end
function Guide.key(code,button)
    local index=numbers[button]
    if not index then return button end
    return keys[Guide.slot(code,index)]
end
function Guide.word(code,raw,tag)
    local kit=kits[code]
    if not kit then return "" end
    local row=if tag==true then kit.tag elseif tag=="slayer" then kit.slayer else kit.other
    return row[numbers[raw] or raw] or ""
end
return table.freeze(Guide)
