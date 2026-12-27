-- Art direction keyed only by public design. HeroTiers remains the sole
-- authority for rarity. A motif never supplies an ability or a hit.
local rgb=Color3.fromRGB
local function art(name,cut,dark,light,span,lift,bend,spin)
    local low=rgb(unpack(dark))
    local high=rgb(unpack(light))
    return {name=name,cut=cut,low=low,high=high,span=span,lift=lift,bend=bend,spin=spin,
        thread=ColorSequence.new(low,high)}
end
local designs={
    HC10=art("coal","hook",{116,35,34},{255,113,21},.99,.15,.66,1.25),
    EC02=art("seed","leaf",{57,97,52},{255,197,65},1.06,.31,1.13,-.73),
    HC24=art("forge","heavy",{159,57,12},{255,202,54},1.12,.08,.78,.62),
    HC33=art("feather","wing",{29,91,163},{118,238,255},1.13,.34,1.02,-1.05),
    EC14=art("fang","tooth",{108,68,56},{255,198,81},1.08,.22,.45,.83),
    UC28=art("web","silk",{67,16,129},{206,115,255},1.14,.18,-.58,-.62),
    OC32=art("lantern","flame",{48,28,106},{63,229,232},.94,.32,1.04,.61),
    Udre=art("bat","hook",{47,20,105},{169,84,255},1.18,.28,-.39,-.82),
    HC22=art("blood","hook",{115,13,85},{255,60,112},1.09,.17,.95,1.17),
    Ulic=art("bone","tooth",{73,44,153},{229,231,202},1.01,.22,.92,-.65),
    OC27=art("foam","heavy",{178,86,13},{255,231,143},1.08,.21,1.21,.66),
    HC23=art("sunrise","heavy",{183,66,14},{255,216,59},1.05,.34,.73,-.72),
    Edem=art("sail","hook",{22,105,108},{109,255,198},1.04,.14,1.05,1.25),
    H00R=art("bark","heavy",{74,71,43},{163,211,73},1.1,.18,.46,-.8),
    E00D=art("opal","leaf",{165,73,130},{236,198,255},.98,.24,1.09,.98),
    H00U=art("pearl","orb",{36,119,136},{177,248,236},1,.25,1.12,.68),
    EC01=art("brass","shot",{126,57,30},{255,167,49},.94,.29,.63,-1.08),
    EC11=art("rime","knuckle",{30,91,145},{74,218,251},1.17,.12,.49,-.92),
    E00B=art("ochre","knuckle",{135,56,17},{254,169,69},1.12,.18,.57,.69),
    EC34=art("thorn","wing",{145,39,78},{255,105,133},1.09,.22,.43,.95),
    OC25=art("ash","heavy",{76,44,90},{247,136,76},1.12,.15,.81,-.66),
    E00C=art("needle","silk",{71,36,147},{236,138,255},1.09,.23,-.37,1.06),
    UC31=art("pennant","heavy",{78,66,113},{206,218,232},1.15,.31,.54,.72),
    OC26=art("iron","heavy",{48,60,112},{125,182,238},1.13,.32,.68,-.73),
    O00D=art("mirror","orb",{64,43,153},{137,234,251},.93,.14,-.55,-1.3),
    OC04=art("ink","orb",{44,22,105},{164,109,253},.97,.24,1.23,.83),
    OC35=art("rust","hook",{100,38,72},{237,94,76},.98,.12,.42,-.79),
    U006=art("furnace","heavy",{36,86,73},{132,215,83},1.02,.1,1.11,.61),
    EC36=art("silver","tooth",{60,68,142},{178,225,254},1,.25,.46,1.26),
    U005=art("soul","knuckle",{25,89,124},{75,248,201},1.15,.18,1.04,-1),
}
local role={
    AHav="plate",ACbl="bands",ACam="ward",AOmi="mirror",AUsl="sleep",AEme="shift",
    AHtc="quake",AOw2="quake",ACro="cry",AUfn="frost",AHca="nock",
    ACcr="curse",ACcs="curse",ACcy="wind",ACrj="bloom",ACsw="bind",ACuf="bands",
    AEer="bind",AEim="fire",AEmb="pierce",AEsb="star",AEtq="bloom",AHbz="storm",
    AHhb="bloom",AHre="star",AHtb="storm",AHwe="gate",AIfs="gate",AIir="gate",
    ANdp="web",ANfb="fire",ANfd="pierce",ANrf="fire",AOcl="storm",AOs2="rift",
    AOsf="pack",AOsh="rift",AOwk="veil",AOww="wind",AUan="bone",AUcs="gale",
    AUdc="curse",AUdd="curse",AUin="fire",Adis="veil",Ahwd="bloom",Arai="bone",
}
local P={designs=designs,roles=role}
function P.get(a)
    if a and a.visualTier~="Free" then return designs[a.code] or (a.code=="E002" and a.visualTier=="Legendary" and designs.EC14 or nil) end
end
-- These offsets are radians on top of the existing pose envelopes. Each
-- row sets shoulder lift, arc, chest turn and recoil for one authored rig.
-- Leave weapon hand, ground plane, travel, phase and release time alone.
local motion={
    HC10={.18,.22,.11,.12}, EC02={.14,-.13,.10,.18}, HC24={.23,-.16,.13,.15},
    HC33={.09,.21,.08,.11}, EC14={-.09,.14,-.13,.15},
    UC28={.16,-.16,-.11,.13}, OC32={-.07,.20,.15,.09}, Udre={.12,-.26,-.14,.11},
    HC22={-.16,.25,.12,.07}, Ulic={.11,-.14,.18,.16},
    OC27={.19,.12,-.14,.23}, HC23={.12,-.08,.16,.13}, Edem={-.12,.24,-.12,.14},
    H00R={.08,.18,-.15,.17}, E00D={-.11,-.18,.14,.11}, H00U={.13,.18,-.09,.17},
    EC01={.04,-.08,.10,.21}, EC11={.14,.16,-.04,.15}, E00B={.08,-.16,.12,.17},
    EC34={.15,-.15,.14,.13}, OC25={.08,.14,.18,.15}, E00C={.14,.18,-.12,.09},
    UC31={.18,-.09,-.15,.13}, OC26={-.11,.23,.13,.17}, O00D={.12,.21,.17,.10},
    OC04={.21,.19,-.17,.18}, OC35={-.17,-.12,.06,.12}, U006={.05,.20,.16,.22},
    EC36={-.14,.09,-.13,.08}, U005={.16,.23,-.11,.11},
}
local wolf={.11,-.24,.13,.11}
function P.motion(a)
    if not a.wasHero then return end
    if a.code=="E002" then return wolf end
    return motion[a.code]
end
return P
