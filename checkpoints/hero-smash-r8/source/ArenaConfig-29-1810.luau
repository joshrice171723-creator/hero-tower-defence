-- Shared by the player, profile validator and match hosts. Indices are one-based.
local C = {}
C.modes = {"Hero Duel","Smash","Team Slayer","Tower Defence"}
C.tiers = {"Easy","Medium","Hard"}
C.maps = {{"Crown Yard","Ember Gate","Red Bastion","Storm Raid","Ashen Throne"},{"Falling Sanctum","Wyrmglass Forge","Leviathan Choir","Foxfire Hollow","The Thirteenth Hour"},{"Cloud Pier","Sunlit Span","High Foundry","Windforge","Skybreaker Keep"},{"Meadow Gate","Pine Bend","Twin Roads","Iron Keep","Kingsfall Pass"}}
C.foes = {{"OC03","EC11","UC00","HC22","Udre"},{"E00A","U008","EC14","UC28","Vesp"},{"UC09","O00A","UC13","H00P","UC31"},{"Emoo","Hamg","HC30","HC24","EC02"}}
C.starters = {"Hmkg","H00P","Emoo"}
-- Three starters. Base through 51, Battle Pass 54-111, Legendary 114-141, Celestial 144.
C.order = {"Hmkg","H00P","Emoo","Hamg","Otch","E00A","U008","H00S","O00A","UC00","UC07","EC29","HC08","HC06","HC30","OC03","UC13","UC09","O00C","O009","OC27","Edem","H00U","OC26","H00R","OC04","EC01","E00C","E00D","EC11","U005","OC35","HC23","E00B","EC34","O00D","UC31","U006","EC36","OC25","HC10","EC14","HC24","HC22","EC02","HC33","Ulic","UC28","OC32","Udre","Vesp"}
C.levels = {["Hmkg"]=0,["H00P"]=0,["Emoo"]=0,["Hamg"]=3,["Otch"]=6,["E00A"]=9,["U008"]=12,["H00S"]=15,["O00A"]=18,["UC00"]=21,["UC07"]=24,["EC29"]=27,["HC08"]=30,["HC06"]=33,["HC30"]=36,["OC03"]=39,["UC13"]=42,["UC09"]=45,["O00C"]=48,["O009"]=51,["OC27"]=54,["Edem"]=57,["H00U"]=60,["OC26"]=63,["H00R"]=66,["OC04"]=69,["EC01"]=72,["E00C"]=75,["E00D"]=78,["EC11"]=81,["U005"]=84,["OC35"]=87,["HC23"]=90,["E00B"]=93,["EC34"]=96,["O00D"]=99,["UC31"]=102,["U006"]=105,["EC36"]=108,["OC25"]=111,["HC10"]=114,["EC14"]=117,["HC24"]=120,["HC22"]=123,["EC02"]=126,["HC33"]=129,["Ulic"]=132,["UC28"]=135,["OC32"]=138,["Udre"]=141,["Vesp"]=144}
C.names = {["OC27"]="Alehouse Adept",["Hmkg"]="Argent Knight",["H00P"]="Banner Lord",["O00A"]="Briar Axe",["HC10"]="Cinder Vow",["Emoo"]="Comet Archer",["HC23"]="Dawn Herald",["E00A"]="Dusk Ranger",["Edem"]="Gale Warden",["Hamg"]="Glass Magus",["H00R"]="Grove Beast",["E00D"]="Hollow Sprite",["HC30"]="Mire Oracle",["H00U"]="Pearl Mystic",["EC01"]="Powder Saint",["EC29"]="Rift Slayer",["EC11"]="Rime Trapper",["EC02"]="Root Elder",["H00S"]="Sky Marshal",["E00B"]="Stonepaw",["HC06"]="Sun Prelate",["EC34"]="Thorn Dancer",["HC24"]="Warren Chief",["HC33"]="Winter Hawk",["EC14"]="Wolf Binder",["OC25"]="Ash General",["HC22"]="Blood Regent",["Ulic"]="Bone Scribe",["E00C"]="Crypt Weaver",["UC07"]="Dream Eater",["U008"]="Frost Regent",["UC31"]="Grave Marshal",["OC26"]="Hoof Reaver",["Otch"]="Horn Warchief",["UC00"]="Iron Belly",["O00D"]="Mirror Imp",["Udre"]="Night Tyrant",["UC13"]="Oath Breaker",["OC04"]="Pitch Magus",["HC08"]="Quill Hunter",["OC35"]="Road Baron",["U006"]="Rot Giant",["OC03"]="Ruin Blade",["UC09"]="Siege Prince",["EC36"]="Silent Fang",["UC28"]="Silk Matron",["U005"]="Spirit Maw",["O009"]="Star Marauder",["O00C"]="Storm Rider",["OC32"]="Veil Walker",["Vesp"]="Vesper"}
C.kits = {"Assault","Guard","Tempo"}
C.portraits = {["OC27"]=0,["Hmkg"]=1,["H00P"]=2,["O00A"]=3,["HC10"]=4,["Emoo"]=5,["HC23"]=6,["E00A"]=7,["Edem"]=8,["Hamg"]=9,["H00R"]=10,["E00D"]=11,["HC30"]=12,["H00U"]=13,["EC01"]=14,["EC29"]=15,["EC11"]=16,["EC02"]=17,["H00S"]=18,["E00B"]=19,["HC06"]=20,["EC34"]=21,["HC24"]=22,["HC33"]=23,["EC14"]=24,["OC25"]=25,["HC22"]=26,["Ulic"]=27,["E00C"]=28,["UC07"]=29,["U008"]=30,["UC31"]=31,["OC26"]=32,["Otch"]=33,["UC00"]=34,["O00D"]=35,["Udre"]=36,["UC13"]=37,["OC04"]=38,["HC08"]=39,["OC35"]=40,["U006"]=41,["OC03"]=42,["UC09"]=43,["EC36"]=44,["UC28"]=45,["U005"]=46,["O009"]=47,["O00C"]=48,["OC32"]=49,["Vesp"]=-1}
C.base = {["OC27"]="700 HP at level 1. Deals 25-40 damage at range 128.",["Hmkg"]="775 HP at level 1. Deals 25-35 damage at range 100.",["H00P"]="670 HP at level 1. Deals 24-34 damage at range 100.",["O00A"]="595 HP at level 1. Deals 21-39 damage at range 110.",["HC10"]="600 HP at level 1. Deals 31-41 damage at range 100.",["Emoo"]="645 HP at level 1. Deals 27-37 damage at range 600.",["HC23"]="695 HP at level 1. Deals 29-39 damage at range 100.",["E00A"]="600 HP at level 1. Deals 24-30 damage at range 550.",["Edem"]="550 HP at level 1. Deals 28-50 damage at range 100.",["Hamg"]="550 HP at level 1. Deals 29-35 damage at range 550.",["H00R"]="650 HP at level 1. Deals 24-34 damage at range 100.",["E00D"]="500 HP at level 1. Deals 17-23 damage at range 100.",["HC30"]="500 HP at level 1. Deals 21-27 damage at range 550.",["H00U"]="450 HP at level 1. Deals 21-27 damage at range 550.",["EC01"]="725 HP at level 1. Deals 18-40 damage at range 550.",["EC29"]="575 HP at level 1. Deals 29-51 damage at range 100.",["EC11"]="595 HP at level 1. Deals 24-46 damage at range 100.",["EC02"]="600 HP at level 1. Deals 22-28 damage at range 600.",["H00S"]="650 HP at level 1. Deals 19-29 damage at range 550.",["E00B"]="775 HP at level 1. Deals 27-49 damage at range 100.",["HC06"]="705 HP at level 1. Deals 25-35 damage at range 100.",["EC34"]="495 HP at level 1. Deals 27-33 damage at range 550.",["HC24"]="720 HP at level 1. Deals 26-36 damage at range 100.",["HC33"]="550 HP at level 1. Deals 17-27 damage at range 550.",["EC14"]="575 HP at level 1. Deals 22-28 damage at range 550.",["OC25"]="725 HP at level 1. Deals 27-37 damage at range 128.",["HC22"]="525 HP at level 1. Deals 32-42 damage at range 100.",["Ulic"]="425 HP at level 1. Deals 22-28 damage at range 550.",["E00C"]="570 HP at level 1. Deals 20-30 damage at range 550.",["UC07"]="445 HP at level 1. Deals 27-33 damage at range 550.",["U008"]="445 HP at level 1. Deals 22-28 damage at range 550.",["UC31"]="745 HP at level 1. Deals 27-37 damage at range 100.",["OC26"]="575 HP at level 1. Deals 20-42 damage at range 100.",["Otch"]="725 HP at level 1. Deals 27-37 damage at range 128.",["UC00"]="800 HP at level 1. Deals 28-38 damage at range 100.",["O00D"]="775 HP at level 1. Deals 16-26 damage at range 128.",["Udre"]="600 HP at level 1. Deals 22-32 damage at range 100.",["UC13"]="675 HP at level 1. Deals 25-35 damage at range 100.",["OC04"]="500 HP at level 1. Deals 27-33 damage at range 550.",["HC08"]="550 HP at level 1. Deals 21-31 damage at range 550.",["OC35"]="600 HP at level 1. Deals 21-43 damage at range 100.",["U006"]="600 HP at level 1. Deals 20-30 damage at range 100.",["OC03"]="550 HP at level 1. Deals 24-46 damage at range 100.",["UC09"]="825 HP at level 1. Deals 29-39 damage at range 100.",["EC36"]="575 HP at level 1. Deals 24-46 damage at range 100.",["UC28"]="625 HP at level 1. Deals 23-29 damage at range 550.",["U005"]="600 HP at level 1. Deals 20-30 damage at range 100.",["O009"]="600 HP at level 1. Deals 22-32 damage at range 550.",["O00C"]="600 HP at level 1. Deals 22-28 damage at range 550.",["OC32"]="675 HP at level 1. Deals 32-38 damage at range 550.",["Vesp"]=""}

-- Saved routes keep their original stage numbers. Only the presentation and collision IDs change here.
C.campaignSlots={
    [1]={
        {key="D01",arena=1,layout=1},{key="D02",arena=2,layout=2},{key="D03",arena=3,layout=3},
        {key="D04",arena=9,layout=9,terrain="Lilyworks"},{key="D05",arena=10,layout=10,terrain="Glasswing Court"},
    },
    [3]={
        {key="S01",layout=4,terrain="Windforge"},{key="S02",layout=7,terrain="Splitwake Docks"},
        {key="S03",layout=8,terrain="Rootvault"},{key="S04",layout=6,terrain="Sunspire Exchange"},{key="S05",layout=9,terrain="Emberline Station"},
    },
}
function C.campaignSlot(mode,stage)
    local route=C.campaignSlots[mode]
    return route and route[stage]
end

-- Duel and Slayer values come from an unequipped level 10 server projection.
-- The catalogue test compares every preview against the real fighter.
C.preset={["Hmkg"]={1450,50,6.2},["H00P"]={1120,40,8.4},["Emoo"]={1095,43,10.9},["Hamg"]={950,55,7.3},["Otch"]={1425,53,5.9},["E00A"]={1150,31,8.3},["U008"]={795,50,4.9},["H00S"]={1250,33,7.8},["O00A"]={1045,37,8.8},["UC00"]={1350,48,6.1},["UC07"]={795,55,4.9},["EC29"]={1100,40,10},["HC08"]={975,32,7.6},["HC06"]={1380,50,10.2},["HC30"]={900,47,5.8},["OC03"]={1000,37,9.1},["UC13"]={1275,47,7.5},["UC09"]={1425,51,7.8},["O00C"]={1050,38,10.4},["O009"]={1050,33,8.9},["OC27"]={1400,50,6.9},["Edem"]={1000,39,9.7},["H00U"]={850,47,5.8},["OC26"]={1025,33,7.9},["HC10"]={1275,47,14.1},["H00R"]={1250,46,12},["OC04"]={950,52,6.4},["EC01"]={1250,29,7.7},["E00C"]={1020,36,7.6},["EC14"]={975,44,8.4},["E00D"]={900,28,6.4},["EC11"]={1120,35,8.5},["U005"]={1150,40,10},["OC35"]={1050,34,8.2},["HC24"]={1395,51,6.2},["HC23"]={1295,40,12},["E00B"]={1225,43,9.4},["EC34"]={895,38,9.4},["O00D"]={1475,25,5.9},["HC22"]={1125,43,12.9},["UC31"]={1295,47,6.1},["U006"]={1150,45,5.5},["EC36"]={1100,35,8.5},["OC25"]={1425,53,7.4},["EC02"]={1000,36,7.3},["HC33"]={975,38,7},["Ulic"]={775,50,4.9},["UC28"]={975,51,4.9},["OC32"]={1125,57,6.7},["Udre"]={1150,42,5.5},["Vesp"]={975,44,7.7}}
C.enemies={{{"OC03","Edem","H00U"},{"EC11","E00D","U005"},{"UC00","EC34","O00D"},{"HC22","Ulic","UC28"},{"Udre","Emoo","Hamg"}},{{"E00A","O00A","Hamg"},{"U008","HC08","OC03"},{"EC14","H00R","EC34"},{"UC28","Ulic","OC32"},{"Vesp","HC10","Udre"}},{{"UC09","Vesp","Hmkg","H00P"},{"O00A","H00S","UC00","UC07"},{"UC13","OC03","UC09","O00C"},{"H00P","H00R","OC04","EC01"},{"UC31","U005","OC35","HC24"}},{{"Emoo"},{"Hamg"},{"HC30"},{"HC24"},{"EC02"}}}
-- One 15-battle Smash campaign. Preserve the original Easy encounters and
-- the persistent (tier,stage) indices, but give every later encounter its
-- own authored trio. No stats, ownership, reward or arena geometry changes.
local smashCampaignRivals=table.freeze({
    C.enemies[2],
    table.freeze({
        table.freeze({"H00S","HC23","Emoo"}), -- aerial squad
        table.freeze({"EC01","OC25","OC27"}), -- forge squad
        table.freeze({"HC30","H00U","E00B"}), -- water and stone
        table.freeze({"U005","E00C","E00D"}), -- spirits and woodland
        table.freeze({"UC31","UC13","OC35"}), -- grave guard
    }),
    table.freeze({
        table.freeze({"HC06","EC11","Edem"}), -- sun, winter and gale
        table.freeze({"HC22","UC00","OC26"}), -- heavy forge
        table.freeze({"EC02","U006","O00C"}), -- roots and storm
        table.freeze({"EC36","UC07","O00D"}), -- stealth and mirrors
        table.freeze({"UC09","HC24","Hmkg"}), -- final siege
    }),
})
function C.smashCampaignRivals(tier,stage)
    if type(tier)~="number" or tier%1~=0 or type(stage)~="number" or stage%1~=0 then return nil end
    local route=smashCampaignRivals[tier]
    return route and route[stage] or nil
end
-- Post-campaign solo challenges reuse the genuine three-player-stock engine.
-- Server-defined opponent stocks and existing arena IDs, no gear or stat boosts.
local endgameModes=table.freeze({
    boss=table.freeze({name="Boss Rush",tier=3,stage=7,heroes=table.freeze({"HC22","Ulic","UC28","Udre","Vesp"}),xpPerWave=10,timeLimit=300}),
    survival=table.freeze({name="Survival",tier=2,stage=3,heroes=table.freeze({"Hmkg","Emoo","E00A","U008","HC08","EC14","HC30","EC34","UC31","HC33"}),xpPerWave=5,timeLimit=480}),
})
function C.endgame(key)
    if type(key)~="string" then return nil end
    return endgameModes[key]
end
function C.regionalClears(s)
    local n=s.regionalClears or (s.commerce and s.commerce.regionProgress and s.commerce.regionProgress.clears) or 0
    return math.clamp(n,0,75)
end
function C.regionalReady(s,node)
    return type(node)=="number" and node%1==0 and node>=1 and node<=75 and node<=C.regionalClears(s)+1
end
function C.regionalTier(node) return math.min(3,math.floor((node-1)/25)+1) end
function C.endgameUnlocked(s)
    return (s.done[1][2]==5 and s.done[2][2]==5 and s.done[3][2]==5) or C.regionalClears(s)==75
end
function C.presetText(code,mode)
    if mode==2 then return "1 life per hero   ·   Higher damage means longer launches" end
    local row=C.preset[code]
    return string.format("%d HP   ·   %d attack   ·   %.1f armor",row[1],row[2],row[3])
end
-- Slot four is reserved in saved profiles. Only released modes can start,
-- count toward the current campaign or unlock their own competitive queues.
C.routeCount = 3
C.tierTotal = C.routeCount * 5
C.campaignTotal = C.tierTotal * #C.tiers
C.pvpTotal = C.routeCount * 20
function C.active(mode)
    return type(mode)=="number" and mode<=C.routeCount and C.modes[mode]~=nil
end
function C.routeTotal(s,t)
    local row=s.done[t]
    local n=0
    for mode=1,C.routeCount do n+=row[mode] end
    return n
end

function C.title(level)
    if level >= 150 then return "Celestial" end
    if level >= 100 then return "Master" end
    if level >= 60 then return "Champion" end
    if level >= 20 then return "Knight" end
    return "Recruit"
end

function C.unlocked(s,mode)
    return C.active(mode) and (s.done[1][mode] == 5 or (mode==2 and C.regionalClears(s)>=5))
end

function C.openModes(s)
    local open,best=0,0
    for mode=1,C.routeCount do
        if C.unlocked(s,mode) then open+=1 end
        best=math.max(best,s.done[1][mode])
    end
    return open,best
end

function C.battleName(mode,stage)
    local slot=C.campaignSlot(mode,stage)
    return (slot and slot.terrain) or C.maps[mode][stage]
end
function C.tierOpen(s,mode,tier)
    if not C.active(mode) or not C.tiers[tier] then return false end
    return tier==1 or s.done[tier-1][mode]==5
end
function C.ready(s,mode,tier,stage)
    if not C.active(mode) or not C.maps[mode][stage] or not C.tiers[tier] then return false end
    local cleared=s.done[tier][mode]
    -- Preserve replays for a player who started the old per-stage difficulty gates.
    return stage<=cleared or (stage==cleared+1 and C.tierOpen(s,mode,tier))
end

-- Preserve all earlier campaign, ranked and tournament credit, including archived modes.
function C.legacyLevel(s)
    local level = math.clamp(s.best,0,10)
    for i=1,4 do
        for t=1,3 do level += math.clamp(s.done[t][i],0,5) end
        level += math.floor(math.clamp(s.xp[i],0,2000)/100)
    end
    return level
end

-- Smash has five first-clears at each of three difficulties and twenty
-- combined 100-XP Campaign/rated steps. Practice and training award neither.
function C.smashProgress(s)
    local clears = 0
    for tier=1,3 do
        clears += math.clamp(s.done[tier][2],0,5)
    end
    -- The new route gives one clear-equivalent per completed five-arena
    -- region. Preserve legacy progression credit, never sum both routes.
    clears=math.max(clears,math.floor(C.regionalClears(s)/5))
    -- Campaign XP is a separate persisted source of convenience progress.
    -- Rated records, rating and their original award formula stay intact.
    local campaignXp=if s.commerce then math.clamp(s.commerce.campaignXp or 0,0,2000) else 0
    local soloXp=if s.commerce and s.commerce.endgame then math.clamp(s.commerce.endgame.xp or 0,0,2000) else 0
    local earnedSteps=math.floor(math.min(2000,math.clamp(s.xp[2],0,2000)+campaignXp+soloXp)/100)
    local masteryBonus = if clears==15 and earnedSteps==20 then 5 else 0
    return clears,earnedSteps,masteryBonus
end
function C.smashLevel(s)
    local clears,ratedSteps,masteryBonus = C.smashProgress(s)
    return 3*clears + 5*ratedSteps + masteryBonus
end
function C.level(s)
    return math.max(C.legacyLevel(s),C.smashLevel(s))
end

-- Recommend only the live Smash route. Archived preferences remain in
-- the profile, but never send a player to Duel, Slayer or Tower Defence.
function C.recommend(s,tier,mode)
    local last=s.lastCampaign
    local selected=tier or (last and last.mode==2 and last.tier) or 1
    if not C.tiers[selected] then selected=1 end
    local function nextStage(d)
        local count=s.done[d][2]
        if count<5 and C.ready(s,2,d,count+1) then
            return {mode=2,tier=d,stage=count+1}
        end
    end
    -- Favor the chosen difficulty and then the next open Smash difficulty.
    -- If the choice is locked, return the earlier unfinished prerequisite.
    for d=selected,3 do
        local pick=nextStage(d)
        if pick then return pick end
    end
    for d=1,selected-1 do
        local pick=nextStage(d)
        if pick then return pick end
    end
    -- All campaign stages are clear. Offer an explicit replay rather than
    -- recommending an archived mode or another first-clear reward.
    local stage=if last and last.mode==2 and last.tier==selected
        and C.ready(s,2,selected,last.stage) then last.stage else 5
    return {mode=2,tier=selected,stage=stage,replay=true}
end
function C.unlockAt(s,n)
    for _,k in C.order do
        if C.levels[k]==n and not s.owned[k] then return k end
    end
end
-- Only this allowlisted registry may control scenario entry, map, roster
-- and objective. LaunchData is a shareable hint, never proof of a paid click.
local adScenarios={
    RINGOUT={key="RINGOUT",id="ad_ringout_v1",headline="KNOCK THEM OFF",kind="ringout",mapId=2,fallback={3,4,6,7},hero="Hmkg",rivals={"OC03"},rivalPct=120,limit=60,enabled=true,required={"ringout","open_edges"},creative={"RINGOUT_A","RINGOUT_B"}},
    HERO_UNLOCK={key="HERO_UNLOCK",id="ad_hero_unlock_v1",headline="UNLOCK 51 HEROES",kind="ringout",mapId=2,fallback={},hero="Hmkg",rivals={"OC03"},rivalPct=65,limit=90,enabled=true,firstOnly=true,required={"ringout","balanced"},creative={"HERO_UNLOCK_A","HERO_UNLOCK_B"}},
    LAVA_SURVIVAL={key="LAVA_SURVIVAL",id="ad_lava_survival_v1",headline="THE FLOOR IS LAVA",kind="survive",mapId=71,fallback={76},lavaHigh=4,hero="Hmkg",rivals={"O00A"},rivalPct=0,limit=30,enabled=true,required={"rising_lava"},creative={"LAVA_SURVIVAL_A","LAVA_SURVIVAL_B"}},
    ONE_VS_THREE={key="ONE_VS_THREE",id="ad_one_vs_three_v1",headline="1v3 IMPOSSIBLE FIGHT",kind="ringout",mapId=18,fallback={2},hero="Hmkg",rivals={"OC03","Edem","H00U"},rivalPct=60,limit=120,enabled=true,required={"ringout","open_edges"},creative={"ONE_VS_THREE_A","ONE_VS_THREE_B"}},
    TIME_TRIAL={key="TIME_TRIAL",id="ad_time_trial_v1",headline="BEAT THE RECORD",kind="targets",mapId=62,fallback={77,92},hero="Emoo",rivals={"H00P"},rivalPct=0,limit=45,targetHP=1,enabled=true,required={"destructible_targets"},creative={"TIME_TRIAL_A","TIME_TRIAL_B"}},
    COMEBACK={key="COMEBACK",id="ad_comeback_v1",headline="MAKE THE COMEBACK",enabled=false},
    DESTRUCTION={key="DESTRUCTION",id="ad_destruction_v1",headline="BREAK EVERYTHING",enabled=false},
    LAST_STANDING={key="LAST_STANDING",id="ad_last_standing_v1",headline="LAST HERO STANDING",enabled=false},
    CAMPAIGN={key="CAMPAIGN",id="ad_campaign_v1",headline="CONQUER THE WORLD",enabled=false},
    HERO_MASTERY={key="HERO_MASTERY",id="ad_hero_mastery_v1",headline="MASTER YOUR HERO",enabled=false},
    COLLAPSE={key="COLLAPSE",id="ad_collapse_v1",headline="THE ARENA COLLAPSES",enabled=false},
    FRIEND_BATTLE={key="FRIEND_BATTLE",id="ad_friend_battle_v1",headline="CHALLENGE A FRIEND",enabled=false},
}
local function freezeScenario(t)
    for _,v in t do if type(v)=="table" then freezeScenario(v) end end
    table.freeze(t)
end
freezeScenario(adScenarios)
C.adScenarios=adScenarios
function C.scenario(key)
    return if type(key)=="string" then adScenarios[key] else nil
end
function C.parseLaunchData(value)
    if type(value)~="string" or #value>200 then return nil,"invalid" end
    local key,creative=value:match("^hsa:v1:([A-Z_]+):([A-Z_]+)$")
    local def=C.scenario(key)
    if not def or not def.enabled or not table.find(def.creative,creative) then return nil,"unrecognized" end
    return def,creative
end
local legacyCapabilities={ [2]={ringout=true,open_edges=true,balanced=true},[3]={ringout=true,open_edges=true},[4]={ringout=true,open_edges=true},
    [6]={ringout=true,open_edges=true},[7]={ringout=true,open_edges=true},[11]={ringout=true,open_edges=true,rising_lava=true} }
function C.scenarioCapabilities(Stage,id)
    local d=Stage.regional(id)
    if not d then return legacyCapabilities[id] end
    local caps={ringout=true,open_edges=true}
    if d.archetype=="balanced" then caps.balanced=true end
    if d.mechanic=="lava" then caps.rising_lava=true end
    if d.mechanic=="target" then caps.destructible_targets=true end
    return caps
end
function C.resolveScenario(Stage,key,requestedMap)
    local def=C.scenario(key)
    if not def or not def.enabled then return nil,"disabled" end
    local function compatible(id)
        if type(id)~="number" or not Stage.names[id] then return false end
        local caps=C.scenarioCapabilities(Stage,id)
        if not caps then return false end
        for _,needed in def.required do if not caps[needed] then return false end end
        return true
    end
    -- An explicit request is permitted only for an authored equivalent.
    if requestedMap~=nil then
        if requestedMap~=def.mapId and not table.find(def.fallback,requestedMap) then return nil,"unapproved map" end
        return if compatible(requestedMap) then requestedMap else nil
    end
    if compatible(def.mapId) then return def.mapId end
    for _,id in def.fallback do if compatible(id) then return id end end
    return nil,"no compatible map"
end

-- Authored 3-hero pilot: distinct map and objective combinations. Signature
-- trials use the actual configured skills; Argent has no declared ultimate,
-- so his signature Quake Step is tested rather than inventing one.
local mastery={
    {key="argent_crystals",hero="Hmkg",name="Shatter the Relics",kind="targets",mapId=62,limit=60,targetHP=1,rivalPct=0,rivals={"H00P"},gold=5.4,silver=7.5,platinum=3.6,tip="Destroy three crystal targets using melee attacks."},
    {key="argent_crossing",hero="Hmkg",name="Eagle Eyrie Crossing",kind="traverse",mapId=49,limit=50,rivalPct=0,rivals={"H00P"},gold=3.4,silver=6,platinum=2.3,tip="Reach all three marked checkpoints in order.",waypoints={{x=-30,y=-10,r=8},{x=3,y=11,r=9},{x=32,y=-10,r=8}}},
    {key="argent_chain",hero="Hmkg",name="Argent Guard Cuts",kind="combo",mapId=18,limit=45,rivalPct=0,rivals={"H00P"},goal=3,window=180,gold=6.5,silver=8.9,platinum=4.3,tip="Land three real hits within three seconds."},
    {key="argent_ringout",hero="Hmkg",name="Cast from the Sanctum",kind="ringout",mapId=2,limit=60,rivalPct=120,rivals={"OC03"},gold=7.9,silver=10.8,platinum=5.2,tip="Ring out the weakened rival before time expires."},
    {key="argent_magma",hero="Hmkg",name="Basalt Survivor",kind="survive",mapId=71,limit=25,lavaHigh=4,rivalPct=0,rivals={"O00A"},damageMedals={platinum=0,gold=5,silver=15},gold=25,silver=25,platinum=25,tip="Survive the magma surge; take less damage for better medals."},
    {key="argent_nemesis",hero="Hmkg",name="Break the Siege Prince",kind="ringout",mapId=61,limit=75,rivalPct=60,rivals={"UC09"},gold=19.2,silver=26.4,platinum=12.8,tip="Defeat the heavy Siege Prince."},
    {key="argent_quake",hero="Hmkg",name="Quake Step Discipline",kind="signature",mapId=19,skillKey="Q",skillName="Quake Step",limit=40,rivalPct=0,rivals={"H00P"},gold=5.0,silver=6.9,platinum=3.4,tip="Land Quake Step on the rival."},

    {key="comet_crystals",hero="Emoo",name="Forge Marksman",kind="targets",mapId=77,limit=45,targetHP=2,targetXs={-38,-22,30},rivalPct=0,rivals={"H00P"},gold=8.6,silver=11.9,platinum=5.8,tip="Destroy three reinforced crystals with arrows."},
    {key="comet_crossing",hero="Emoo",name="Sandstone Flight",kind="traverse",mapId=55,limit=50,rivalPct=0,rivals={"H00P"},gold=7.8,silver=10.7,platinum=5.2,tip="Reach the three sandstone markers in order.",waypoints={{x=-32,y=-10,r=9},{x=0,y=-10,r=10},{x=32,y=-10,r=9}}},
    {key="comet_chain",hero="Emoo",name="Meteor Volley",kind="combo",mapId=63,limit=45,rivalPct=0,rivals={"OC03"},goal=4,window=240,gold=6.2,silver=8.5,platinum=4.1,tip="Land four real hits within four seconds."},
    {key="comet_ringout",hero="Emoo",name="Tidal Star Lance",kind="ringout",mapId=4,limit=60,rivalPct=95,rivals={"H00P"},gold=11.2,silver=15.4,platinum=7.5,tip="Launch the rival from the tidal decks."},
    {key="comet_magma",hero="Emoo",name="Furnace Escape",kind="survive",mapId=76,limit=30,lavaHigh=5,rivalPct=0,rivals={"UC09"},damageMedals={platinum=0,gold=5,silver=15},gold=30,silver=30,platinum=30,tip="Stay alive as the furnace fills; avoid damage for a better medal."},
    {key="comet_nemesis",hero="Emoo",name="Outrange Silent Fang",kind="ringout",mapId=48,limit=75,rivalPct=65,rivals={"EC36"},gold=62.1,silver=74,platinum=41.4,tip="Beat Silent Fang with ranged positioning."},
    {key="comet_ultimate",hero="Emoo",name="Withering Field Mastery",kind="signature",mapId=58,skillKey="Q",skillName="Withering Field",limit=40,rivalPct=0,rivals={"H00P"},gold=6.6,silver=9.0,platinum=4.4,tip="Land the actual Withering Field ultimate."},

    {key="vesper_crystals",hero="Vesp",name="Twilight Crystals",kind="targets",mapId=92,limit=50,targetHP=2,targetXs={-44,-31,-15},rivalPct=0,rivals={"Udre"},gold=4.1,silver=6,platinum=2.7,tip="Shatter three reinforced crystals with Vesper's attacks."},
    {key="vesper_triplejump",hero="Vesp",name="Celestial Ascent",kind="triplejump",mapId=89,limit=30,rivalPct=0,rivals={"H00P"},goal=3,gold=3,silver=6,platinum=1.5,tip="Complete one ground jump and two airborne jumps before landing."},
    {key="vesper_chain",hero="Vesp",name="Eclipse Chain",kind="combo",mapId=88,limit=50,rivalPct=0,rivals={"Udre"},goal=3,window=240,gold=6.0,silver=8.3,platinum=4.0,tip="Land three real hits within four seconds."},
    {key="vesper_ringout",hero="Vesp",name="Thirteenth Hour Eclipse",kind="ringout",mapId=6,limit=65,rivalPct=140,rivals={"UC13"},gold=6.0,silver=8.2,platinum=4.0,tip="Ring out the rival from the moving clockwork decks."},
    {key="vesper_survival",hero="Vesp",name="Closing Ward",kind="survive",mapId=91,limit=35,rivalPct=0,rivals={"Udre"},damageMedals={platinum=0,gold=5,silver=15},gold=35,silver=35,platinum=35,tip="Survive for 35 seconds while the ward closes."},
    {key="vesper_nemesis",hero="Vesp",name="Defeat the Night Tyrant",kind="ringout",mapId=90,limit=90,rivalPct=65,rivals={"Udre"},gold=46.2,silver=63.6,platinum=30.8,tip="Defeat Vesper's rival on the fading Eclipse Steps."},
    {key="vesper_crownfall",hero="Vesp",name="Crownfall Mastery",kind="signature",mapId=88,skillKey="R",skillName="Crownfall",limit=45,rivalPct=0,rivals={"H00P"},gold=4.4,silver=6,platinum=2.9,tip="Land Vesper's real Crownfall ability."},
}
local masteryByKey={}
local masteryByHero={}
for _,d in mastery do
    d.headline=d.name
    masteryByKey[d.key]=d
    masteryByHero[d.hero]=masteryByHero[d.hero] or {}
    table.insert(masteryByHero[d.hero],d)
end
freezeScenario(mastery)
-- The shared tables refer to already frozen definitions; freeze only maps/lists.
for _,v in masteryByHero do table.freeze(v) end
C.masteryByHero=table.freeze(masteryByHero)
C.masteryOrder=table.freeze({"Hmkg","Emoo","Vesp"})
C.masteryDefinitions=mastery
function C.mastery(key) return if type(key)=="string" then masteryByKey[key] else nil end
function C.resolveMastery(Stage,key)
    local d=C.mastery(key)
    if not d or not Stage.names[d.mapId] then return nil end
    local caps=C.scenarioCapabilities(Stage,d.mapId)
    if d.kind=="targets" and not (caps and caps.destructible_targets) then return nil end
    if d.lavaHigh and not (caps and caps.rising_lava) then return nil end
    if (d.kind=="traverse" or d.kind=="triplejump") and not Stage.regional(d.mapId) then return nil end
    return d.mapId
end
function C.masteryMedal(def,seconds,damage)
    if def.damageMedals then
        local d=damage or math.huge
        return if d<=def.damageMedals.platinum then 4 elseif d<=def.damageMedals.gold then 3 elseif d<=def.damageMedals.silver then 2 else 1
    end
    return if seconds<=def.platinum then 4 elseif seconds<=def.gold then 3 elseif seconds<=def.silver then 2 else 1
end

return table.freeze(C)
