-- Client-local price quotes only. The native purchase dialog is authoritative.
local cache={}
local Prices={}
function Prices.read(id,product,done)
    if not id or game:GetService("RunService"):IsStudio() then return nil end
    local row=cache[id]
    if row and row.expires>os.clock() then return row.text end
    row={expires=os.clock()+12}
    cache[id]=row
    task.spawn(function()
        local ok,info=pcall(function()
            local kind=if product then Enum.InfoType.Product else Enum.InfoType.GamePass
            return game:GetService("MarketplaceService"):GetProductInfoAsync(id,kind)
        end)
        if cache[id]~=row then return end
        local n=ok and info and info.IsForSale==true and info.PriceInRobux
        if type(n)=="number" and n>0 and n%1==0 then
            row.text=tostring(n).." Robux"
            row.expires=os.clock()+120
        else
            row.expires=os.clock()+10
        end
        if done then done(row.text) end
    end)
    return row.text
end
function Prices.hero(rights,id,side,pass)
    if not rights then return end
    local asset=if pass then rights.passIds and rights.passIds[side] else rights.legendaryIds and rights.legendaryIds[id]
    return Prices.read(asset,false)
end
return Prices
