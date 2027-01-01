-- Public design IDs only. A visible model's tier never describes a player's purchase history.
local C=require(game:GetService("ReplicatedStorage").SlayerCommon.Catalog)
local groups={
    {
        Free={"Hmkg","H00P","HC06","Emoo","E00A","EC29","Hamg","HC30","H00S","O00A"},
        Pass={"OC27","HC23","Edem","H00R","E00D","H00U","EC01","EC11","E00B","EC34"},
        Legendary={"HC10","EC02","HC24","HC33","EC14"},
    },
    {
        Free={"Otch","UC00","UC13","HC08","O00C","OC03","UC09","U008","UC07","O009"},
        Pass={"OC25","E00C","UC31","OC26","O00D","OC04","OC35","U006","EC36","U005"},
        Legendary={"UC28","OC32","Udre","HC22","Ulic"},
    },
}
local byCode,team={},{}
for side,list in groups do
    assert(#C.heroes[side]==25 and #list.Free==10 and #list.Pass==10 and #list.Legendary==5)
    for tier,ids in list do
        for _,id in ids do
            assert(not byCode[id] and table.find(C.heroes[side],id),id)
            byCode[id],team[id]=tier,side
        end
        table.freeze(ids)
    end
    list.Celestial=table.freeze({"Vesp"})
    table.freeze(list)
end
byCode.Vesp,team.Vesp="Celestial",0
local T={groups=table.freeze(groups),byCode=table.freeze(byCode),team=table.freeze(team)}
function T.isLegendary(code)
    return byCode[code]=="Legendary"
end
function T.inFaction(code,side)
    return (side==1 or side==2) and (team[code]==side or code=="Vesp")
end
function T.available(code,rights,enemyDraft)
    if code=="Vesp" then
        return not enemyDraft and rights~=nil and (rights.vesper==true or rights.eclipseBundle==true)
    end
    local tier=byCode[code]
    if tier=="Free" then return true end
    if not rights or (enemyDraft and not (rights.test and game:GetService("RunService"):IsStudio())) then return false end
    if tier=="Pass" then return rights.passes~=nil and rights.passes[team[code]]==true end
    return tier=="Legendary" and rights.individual~=nil and rights.individual[code]==true
end
return table.freeze(T)
