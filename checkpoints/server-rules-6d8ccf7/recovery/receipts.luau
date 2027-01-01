--profile --repository
--profile --repository
local now,count,retries,writes=1780000000,0,0,0
local db={rows={}}
function db:GetAsync(k)return Progress.copy(self.rows[k])end
function db:UpdateAsync(k,fn)
 local row=fn(self:GetAsync(k))
 if row then self.rows[k]=Progress.copy(row) writes+=1 end
 if retries>0 then retries-=1 error("lost acknowledgement") end
 return row
end
local function server()
 return Repo.new({db=db,legacy={GetAsync=function()return nil end},
    guid=function()count+=1 return "worker-"..count end,now=function()return now end,
    wait=function(n)now+=n end,spawn=function(f)f()end,report=function()end,lost=function()end,
    committed=function()end},P,Progress.copy,{})
end

local repo=server()
local a,b=assert(repo:open(17)),assert(repo:open(18))
local p,q={UserId=17},{UserId=18}
local sessions={[p]={account=a},[q]={account=b}}
local Players={GetPlayerByUserId=function(_,id)return ({[17]=p,[18]=q})[id] end}
local Enum={ProductPurchaseDecision={PurchaseGranted="ok",NotProcessedYet="wait"}}
local Commerce,service={},{}
local M=Commerce
local productRows={}
local function add(key,name,kind,price,heroes,qty)productRows[qty]={key=key,kind=kind}end
add("xp5","Campaign XP Boost","product",49,nil,5,"+50% XP for 5 eligible campaign wins; no combat stats")
add("tokens2","2 Hero Choice Tokens","product",99,nil,2,"First token pack doubles once")
add("tokens6","6 Hero Choice Tokens","product",249,nil,6,"First token pack doubles once")

local legacyReceipt=function()return "legacy"end
service.ProcessReceipt=function(receipt)
    if type(receipt)~="table" then return Enum.ProductPurchaseDecision.NotProcessedYet end
    local row=productRows[receipt.ProductId]
    if row then
        if not M.onShopReceipt then return Enum.ProductPurchaseDecision.NotProcessedYet end
        return M.onShopReceipt(receipt,row)
    end
    return legacyReceipt(receipt)
end

local broken,errors=false,0
local function snapshot()if broken then error("view fault")end end
local function warn()errors+=1 end
local elapsed=0
local os={clock=function()return elapsed end}
local task={wait=function(n)elapsed+=n end}
    function Commerce.onShopReceipt(receipt,row)
        local pending=Enum.ProductPurchaseDecision.NotProcessedYet
        local granted=Enum.ProductPurchaseDecision.PurchaseGranted
        local id,user=receipt.PurchaseId,receipt.PlayerId
        if type(id)~="string" or #id<1 or #id>96 or not Progress.int(user,1,2^53-1) then return pending end
        local p=Players:GetPlayerByUserId(user)
        local u=p and sessions[p]
        local h=u and u.account
        if not repo:usable(h) or h.id~=user then return pending end
        if repo:paidReceipt(h,id,row.key) then return granted end
        local c=h.data.commerce
        if c and c.receipts[id] and c.receipts[id]~=row.key then return pending end
        if not c or not c.receipts[id] then
            if not P.grantShop(h.data,row,id) then return pending end
            repo:changed(h,true)
        end
        -- The platform must never see success for a merely queued save.
        -- Wait briefly for the existing fenced, durable profile write.
        local deadline=os.clock()+10
        repeat
            if repo:paidReceipt(h,id,row.key) then
                -- A view failure cannot invalidate a confirmed payment.
                if sessions[p]==u and u.account==h and not pcall(snapshot,p) then
                    warn("Shop snapshot failed after receipt commit")
                end
                return granted
            end
            if not repo:usable(h) then break end
            task.wait(0.15)
        until os.clock()>=deadline
        return pending
    end
local function buy(id,qty,user)return service.ProcessReceipt({PurchaseId=id,ProductId=qty,PlayerId=user or 17})end
assert(buy("off",2,19)=="wait" and buy("unmapped",10)=="legacy")
retries=3
assert(buy("one",2)=="wait" and not repo:paidReceipt(a,"one","tokens2"))
assert(buy("one",2)=="wait" and buy("one",6)=="wait" and a.data.commerce.tokens==4)
assert(buy("other",5,18)=="ok" and b.data.commerce.xpBoost==5)
now+=5 repo:step()
assert(buy("one",2)=="ok" and buy("one",6)=="wait")
assert(buy("two",6)=="ok" and a.data.commerce.tokens==10)
local before=writes
assert(buy("two",6)=="ok" and writes==before)
broken=true
local ok,res=pcall(buy,"three",5)
assert(db.rows[a.key].data.commerce.xpBoost==5 and buy("three",5)=="ok")
broken=false
sessions[p].account=b
local wrong=buy("wrong",2)
assert(ok and res=="ok" and errors==1 and wrong=="wait" and b.data.commerce.tokens==0)
print("RECEIPTS PASS durable grant, 3 lost acknowledgments, duplicate, wrong product, session mismatch, view fault, independent second account")
