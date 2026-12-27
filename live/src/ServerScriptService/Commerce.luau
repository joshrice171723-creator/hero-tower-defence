-- Server only. Use the same configuration in every place in the experience.
local deployment=require(game:GetService("ReplicatedStorage").Shared:WaitForChild("Deployment"))
local config={
    enabled=deployment.enabled,universe=deployment.universe,
    lightPassId=2133679308,darkPassId=2133539791,repickProductId=3753136820,
    individualIds={HC10=2134006714,EC02=2134226314,HC24=2133615220,HC33=2134084663,EC14=2133546106,UC28=2134100724,OC32=2133968854,Udre=2133617225,HC22=2134140573,Ulic=2133800899},
}
local M={enabled=false}
if not config.enabled or game:GetService("RunService"):IsStudio()
    or config.universe<=0 or game.GameId~=config.universe then return M end
local tiers=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local seen={}
local function unique(id)
    if type(id)~="number" or not (id>0 and id<2^53 and id%1==0) or seen[id] then return false end
    seen[id]=true
    return true
end
if not unique(config.lightPassId) or not unique(config.darkPassId) or not unique(config.repickProductId) then return M end
for code in config.individualIds do if not tiers.isLegendary(code) then return M end end
for code,tier in tiers.byCode do
    if tier=="Legendary" and not unique(config.individualIds[code]) then return M end
end
local service=game:GetService("MarketplaceService")
local store=game:GetService("DataStoreService"):GetDataStore("HTD_RepickWallet_v1")
M.wallet=require(script.Parent.RepickWallet).new(store,config.repickProductId)
M.product=config.repickProductId
M.passes={config.lightPassId,config.darkPassId}
M.ids=config.individualIds
M.enabled=true

-- Configure only with a dedicated, repeatable 500 Robux developer product.
local slotProductId=0
if slotProductId>0 and not seen[slotProductId] then
    local presets=game:GetService("DataStoreService"):GetDataStore("HTD_DuelPresets_v1")
    service.ProcessReceipt=function(receipt)
        if receipt.ProductId~=slotProductId then return M.wallet.receipt(receipt) end
        local ok,row=pcall(function()
            return presets:UpdateAsync(tostring(receipt.PlayerId),function(old)
                old=old or {slots={},count=1}
                old.receipts=old.receipts or {}
                local key=tostring(receipt.PurchaseId)
                if not old.receipts[key] then
                    old.receipts[key]=true
                    old.count+=1
                end
                return old
            end)
        end)
        if not ok or not row then return Enum.ProductPurchaseDecision.NotProcessedYet end
        if M.onSlot then M.onSlot(receipt.PlayerId,row) end
        return Enum.ProductPurchaseDecision.PurchaseGranted
    end
    task.spawn(function()
        local ok,info=pcall(service.GetProductInfoAsync,service,slotProductId,Enum.InfoType.Product)
        if ok and info and info.PriceInRobux==500 and info.IsForSale then M.slotProduct=slotProductId end
    end)
else
    service.ProcessReceipt=M.wallet.receipt
end

function M.prompt(p)
    return pcall(function() service:PromptProductPurchase(p,M.product) end)
end
return M
