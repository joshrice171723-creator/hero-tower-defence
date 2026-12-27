-- One source for server purchases and client previews.
local R = {}
R.bags = {I00J=250,I00I=500,I00V=1000}
R.tomes = {
    tdx2={agi=5},tin2={int=5},tst2={str=5},tdex={agi=1},tint={int=1},tstr={str=1},
    tpow={agi=1,int=1,str=1},I000={agi=2,int=2,str=2},tgxp={xp=100},
}
R.equipment = {
    rat9={damage=9},ratf={damage=15},bspd={speed=60},ofir={damage=5,fire=1},
    ofro={damage=6,frost=1},olig={damage=6,lightning=1},ckng={str=5,agi=5,int=5},
    cnob={str=2,agi=2,int=2},clfm={flames=10},rde4={armor=5},rwiz={sobi=1},
    ciri={int=12,agi=6,str=6},evtl={evasion=0.15,thorns=0.1},rlif={regen=2},
    lgdh={horn=1},rhth={hp=900,regen=2},I001={str=10,agi=10},I002={damage=60},
    I003={armor=20},I004={haste=0.15,damage=45},I005={damage=30,lightning=1},
    I006={int=20},I007={leech=0.2},I008={detect=1},I00C={evasion=0.15},I00F={thorns=0.1},
}
-- Reinforcement and shop gates in match seconds. Other clocks run independently.
local first,siege,late=540,675,810
R.first,R.siege,R.late=first,siege,late
R.unlock = {o006=first,n00G=first,h009=siege,ogru=siege,n000=siege,nhea=siege,n005=late,h00D=late,o00L=late}
R.retire = {e000=siege,nvlk=siege,hmtm=siege,n007=siege,n000=late,o00K=late}
function R.stage(s)
    return if s.time>=late then 3 elseif s.time>=first then 2 else 1
end
R.waves = {
    n005={"h00I","h00K",5,2},n00G={"n00F","n00F",5,1},n000={"h00A","h00A",5,2},
    nvlk={"hrif","hrif",5,2},e000={"earc","e005","e004"},e006={"e007","e008","e009"},
    n00D={{"o00G","uban","n00A"},{"o00I","u004","n00H"}},
}
R.casts = {
    pghe={mana=0,cd=40,range=100,power=500}, -- AIh2
    pman={mana=0,cd=20,range=100,power=150}, -- AIm1
    pgma={mana=0,cd=40,range=100,power=300}, -- AIm2
    whwd={mana=0,cd=0,range=500,life=30,heroLife=30}, -- AIhw
    wneg={mana=0,cd=0,range=500,area=200}, -- AIdi
    I00H={mana=125,cd=12,range=800,area=200,power=6}, -- ACbz
    I00L={mana=120,cd=9,range=700,area=500,power=100}, -- ACcl
    I00M={mana=75,cd=8,range=800,power=400}, -- ACdc
    I00N={mana=125,cd=12,range=800,area=300,life=3,heroLife=3,power=9}, -- ACrg
    I00O={mana=220,cd=10,range=500,life=25,heroLife=25,power=5}, -- ACpy
    I00P={mana=125,cd=5,range=400,life=12,heroLife=12,power=400}, -- ACrj
    I00Q={mana=50,cd=0,range=300,life=120,heroLife=120}, -- Aivs
    I00R={mana=75,cd=8,range=800,life=2,heroLife=2,power=100}, -- Awfb
    I00S={mana=100,cd=8,range=700,area=150,power=75}, -- ACsh
    I00T={mana=125,cd=6,range=800,life=10,heroLife=5,power=2}, -- ACsl
    I00U={mana=90,cd=6,area=250,life=4,heroLife=2,power=70}, -- ACt2
    I00B={mana=90,cd=6,area=250,life=3,heroLife=2,power=25}, -- Awrs
    I00A={mana=150,cd=8,range=600,life=30,heroLife=6,power=1}, -- SCc1
    I00D={mana=50,cd=0,range=500,life=90,heroLife=90}, -- ACam
    I00E={mana=75,cd=8,range=800,life=2,heroLife=2,power=100}, -- ACtb
    I00G={mana=0,cd=16,range=500,life=12,heroLife=3,power=0.6}, -- Aens
    I00V={mana=100,cd=0,area=500,life=45,heroLife=45,power=0.25}, -- ACro
    I00I={mana=100,cd=0,area=500,life=45,heroLife=45,power=0.25}, -- ACro
    I00J={mana=100,cd=0,area=500,life=45,heroLife=45,power=0.25}, -- ACro
    I00K={mana=50,cd=9,range=450,power=100}, -- Ambb
    I00W={mana=175,cd=10,range=600,life=60,heroLife=10,power=0.75}, -- ACcr
    I00X={mana=0,cd=20,range=900,area=250,life=4,heroLife=2,power=50}, -- AIin
    I00Y={mana=125,cd=60,life=10,heroLife=10}, -- ACds
}
R.radius = 600
R.foodLimit = 15
return R
