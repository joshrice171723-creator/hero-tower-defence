-- Cosmetic presentation for the exact TowerProfiles roster. No gameplay values.
-- family selects shared baked shape, tone is an authored shader tint.
-- shape controls the visible fantasy projectile only, size and lift are studs.
local rgb=Color3.fromRGB
local function p(family,shape,tone,accent,size,travel,lift,mark)
    return {family=family,shape=shape,tone=tone,accent=accent,size=size,travel=travel,lift=lift,mark=mark}
end
return {
    owtw=p("ice","diamond",rgb(52,204,255),rgb(222,250,255),1.05,.22,.30,3.6),
    o002=p("ice","diamond",rgb(62,189,255),rgb(226,249,255),1.18,.23,.45,3.9),
    o003=p("ice","diamond",rgb(78,172,255),rgb(229,244,255),1.32,.24,.60,4.3),
    o001=p("ice","diamond",rgb(110,152,255),rgb(246,248,255),1.45,.24,.75,4.7),
    o004=p("ice","diamond",rgb(42,224,242),rgb(242,255,255),1.58,.25,.8,5.1),
    hctw=p("fire","orb",rgb(255,105,33),rgb(255,228,161),1.5,.32,2.4,6.0),
    h000=p("fire","orb",rgb(255,117,28),rgb(255,224,138),1.62,.33,2.8,6.6),
    h002=p("fire","orb",rgb(255,140,36),rgb(255,243,180),1.75,.34,3.0,7.0),
    h003=p("fire","orb",rgb(255,95,24),rgb(255,241,189),1.90,.35,3.3,7.4),
    h004=p("fire","orb",rgb(255,148,38),rgb(255,246,202),2.05,.36,3.7,7.8),
    o000=p("fire","orb",rgb(228,62,78),rgb(255,171,157),1.65,.30,2.1,5.8),
    h001=p("ice","shard",rgb(53,196,255),rgb(231,255,255),1.75,.34,2.6,6.1),
    o00E=p("ice","lance",rgb(244,181,54),rgb(255,245,182),1.02,.24,.95,3.7),
    o00F=p("fire","sunbolt",rgb(255,104,31),rgb(255,241,141),1.28,.25,1.20,4.2),
    o00K=p("ice","lance",rgb(163,86,255),rgb(234,198,255),1.45,.30,1.8,4.9),
    o00L=p("ice","fang",rgb(26,219,143),rgb(192,255,173),1.60,.29,1.1,5.6),
    -- h00M Lantern Spire is deliberately absent: Catalog.enabledWeapons=0.
    h00D=p("fire","orb",rgb(255,137,49),rgb(255,225,156),1.9,.38,4.0,6.8),
    h005=p("fire","orb",rgb(255,70,21),rgb(255,239,162),2.30,.40,4.4,8.5),
    o007=p("ice","cube",rgb(203,65,255),rgb(243,204,255),1.28,.21,.60,4.8),
    o00J=p("fire","comet",rgb(141,238,45),rgb(231,255,164),1.52,.31,2.0,5.5),
    o005=p("fire","comet",rgb(124,58,220),rgb(208,142,255),1.82,.34,2.6,6.1),
    o008=p("fire","shard",rgb(231,41,72),rgb(255,183,164),2.05,.35,2.8,7.1),
}
