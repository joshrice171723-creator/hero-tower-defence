-- Showcase choices are source unit IDs, not order tokens, buildings from the map or player input.
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local waves=require(S.Layout).waves
local groups={
    {name="Towers",ids={"owtw","o002","o003","o001","hctw","h000","h002","h003","o004","h004","o000","h001",
        "o00E","o00F","o00K","o00L","h00M","h00D","h005","o007","o00J","o005","o008"}},
    {name="Troops",ids={table.unpack(waves[1])}},
    {name="Special",ids={"n004","n003","h00I","h00K","n00F","h00A","hrif","earc","e005","e004","e007","e008","e009",
        "o00G","uban","n00A","o00I","u004","n00H"}},
    {name="Guardians",ids={"eC17","uC18","e003","u003"}},
    {name="Summons",ids={"hwat","hwt2","hwt3","osw1","osw2","osw3","nbal","nfel","ninf","hmpr","ehpr","nrvi","ugar","ugrm"}},
}
for _,id in ipairs(waves[2]) do table.insert(groups[2].ids,id) end
local index={}
for _,group in ipairs(groups) do
    for _,id in ipairs(group.ids) do
        assert(C.units[id] and not C.units[id].hero and not index[id],id)
        index[id]=true
    end
end
return {groups=groups,index=index}
