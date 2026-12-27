-- One account key in the same experience for every place and device.
-- Never derive currency or a product grant from a client message.
local Wallet={}
local function valid(n)
    return type(n)=="number" and n>=0 and n<2^53 and n%1==0
end
local function check(row)
    assert(row.version==1 and valid(row.left) and valid(row.rev)
        and type(row.receipts)=="table" and type(row.holds)=="table","Invalid wallet")
end

function Wallet.new(store,product)
    local api={}
    local sessions={}
    local function publish(uid,row)
        local s=sessions[uid]
        if s and row.rev>s.rev then
            s.rev=row.rev
            s.left=row.left
        end
    end
    local function update(uid,change)
        local ok,row=pcall(function()
            return store:UpdateAsync("u"..uid,function(old)
                if old==nil then old={version=1,left=0,rev=0,receipts={},holds={}} end
                check(old)
                -- UpdateAsync can replay the callback against a competing server.
                local nextRow=table.clone(old)
                nextRow.holds=table.clone(old.holds)
                local now=os.time()
                for id,expiry in nextRow.holds do
                    assert(valid(expiry))
                    if expiry<=now then
                        nextRow.holds[id]=nil
                        nextRow.left+=1
                    end
                end
                change(nextRow,now)
                nextRow.rev+=1
                check(nextRow)
                return nextRow
            end)
        end)
        if not ok or not row then return nil end
        publish(uid,row)
        return row
    end
    function api.join(p)
        local uid=p.UserId
        local s={player=p,rev=-1}
        sessions[uid]=s
        task.defer(function()
            while sessions[uid]==s do
                local ok,row=pcall(function()
                    local current=store:GetAsync("u"..uid)
                    if current==nil then return {left=0,rev=0} end
                    check(current)
                    for _,expires in current.holds do
                        if expires<=os.time() then return update(uid,function() end) end
                    end
                    return current
                end)
                if ok and row and sessions[uid]==s then publish(uid,row) end
                task.wait(if ok and row then 90 else 15)
            end
        end)
    end
    function api.leave(p)
        local s=sessions[p.UserId]
        if s and s.player==p then sessions[p.UserId]=nil end
    end
    function api.balance(p)
        local s=sessions[p.UserId]
        if s and s.player==p then return s.left end
    end
    function api.receipt(info)
        local retry=Enum.ProductPurchaseDecision.NotProcessedYet
        local uid,id=info.PlayerId,info.PurchaseId
        if info.ProductId~=product or not valid(uid) or uid==0
            or type(id)~="string" or #id==0 or #id>256 then return retry end
        local row=update(uid,function(r)
            if r.receipts[id] then return end
            r.receipts=table.clone(r.receipts)
            r.receipts[id]=product
            r.left+=10
        end)
        if row and row.receipts[id]==product then return Enum.ProductPurchaseDecision.PurchaseGranted end
        return retry
    end
    -- A short, unique server reservation prevents concurrent spending. On a
    -- failure or crash before delivery, the next account update restores it.
    function api.reserve(p,id)
        if (api.balance(p) or 0)<1 then return false end
        local row=update(p.UserId,function(r,now)
            if r.left>0 and not r.holds[id] then
                r.holds[id]=now+120
                r.left-=1
            end
        end)
        return row~=nil and (row.holds[id] or 0)>os.time()+30
    end
    function api.finish(uid,id,delivered)
        for i=1,4 do
            local row=update(uid,function(r)
                if not r.holds[id] then return end
                r.holds[id]=nil
                if not delivered then r.left+=1 end
            end)
            if row then return true end
            if i<4 then task.wait(2^i) end
        end
        warn("Repick settlement unavailable. Reservation will expire.")
        return false
    end
    return api
end
return Wallet
