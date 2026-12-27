"""Patch the assembled place after teamplay."""
commerce = """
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
"""
server = """
local Commerce=require(script.Parent.Commerce)
local store
if not Studio then
    pcall(function() store=game:GetService("DataStoreService"):GetDataStore("HTD_DuelPresets_v1") end)
end
local profiles,editors={},{}
local function capture(t)
    local build={side=t.side,heroes={},bag={}}
    for index,u in ipairs(t.heroes) do
        local h={code=u.code,books=table.clone(u.duelBooks),gear={}}
        for i=1,6 do h.gear[i]=u.items[i] and u.items[i].code or "" end
        build.heroes[index]=h
    end
    for i,item in ipairs(t.bag) do build.bag[i]=item.code end
    return build
end
-- Build a replacement alongside the old draft. Discard failures before changing the player's squad.
local function restore(m,t,build)
    if not build or build.side~=t.side or #build.heroes~=3 then return false end
    local temp=team(t.p,t.side)
    local function discard(squad)
        for _,u in squad.heroes do
            m.E.remove(u)
            local at=table.find(m.E.heroes,u)
            if at then table.remove(m.E.heroes,at) end
        end
    end
    local function rebuild()
        local seen={}
        for i,h in ipairs(build.heroes) do
            if seen[h.code] or Tiers.team[h.code]~=t.side or not allowed(t.p,h.code) then return false end
            seen[h.code]=true
            temp.heroes[i]=hero(m.E,temp,h.code)
        end
        for i,code in ipairs(build.bag) do
            if Rules.tomes[code] or not purchase(m,temp,1,code,false) then return false end
            transfer(m,temp,"stash",1,1)
            if #temp.bag~=i then return false end
        end
        for i,h in ipairs(build.heroes) do
            local u=temp.heroes[i]
            for _,code in ipairs(h.books) do
                if not Rules.tomes[code] or not purchase(m,temp,i,code,false) then return false end
            end
            for j=1,6 do
                local code=h.gear[j]
                if code=="" then continue end
                if Rules.tomes[code] or not purchase(m,temp,i,code,false) then return false end
                if not u.items[j] then
                    for k=1,j-1 do
                        if h.gear[k]=="" and u.items[k] then
                            if not Economy.reorder(m.E,u,k,j) then return false end
                            break
                        end
                    end
                end
                if not u.items[j] or u.items[j].code~=code then return false end
            end
        end
        return temp.gold>=0
    end
    local ok,valid=pcall(rebuild)
    if not ok or not valid then discard(temp) return false end
    discard(t)
    t.heroes,t.bag,t.gold=temp.heroes,temp.bag,temp.gold
    return true
end
local function annotate(packet,t)
    local f=profiles[t.p]
    packet.presets={}
    packet.message=f and f.message or ""
    packet.slotSale=Commerce.slotProduct~=nil
    if not f or not f.row then return end
    for i=1,f.row.count do
        local b=f.row.slots[tostring(i)]
        local names={}
        if b then
            for _,h in ipairs(b.heroes) do table.insert(names,C.units[h.code] and C.units[h.code].name or "?") end
        end
        packet.presets[i]={side=b and b.side or 0,label=table.concat(names," / ")}
    end
end
"""
inside = """
    local function display(p)
        local m=editors[p]
        if not m then
            if players[p] then players[p].dirty=true end
            return
        end
        local t=m.owner
        local packet={editor=true,phase="draft",time=0,side=t.side,teams={},options=t.options,shop=shop,fx={},loot={}}
        packet.teams[t.side]=view(t,m.E.time)
        packet.teams[3-t.side]={name="",heroes={},bag={}}
        annotate(packet,t)
        event:FireClient(p,packet)
    end
    local function profile(p)
        if profiles[p] then return profiles[p] end
        local f={message="Loading presets…",nextSave=0}
        profiles[p]=f
        task.defer(function()
            local ok,row=pcall(function()
                if Studio then return nil end
                return store:GetAsync(tostring(p.UserId))
            end)
            if profiles[p]~=f or f.row then return end
            if ok then
                f.row=row or {slots={},count=1}
                f.message=Studio and "Studio presets last for this session." or ""
            else
                f.message="Preset storage unavailable. Rejoin to retry."
            end
            display(p)
        end)
        return f
    end
    Commerce.onSlot=function(id,row)
        local p=game.Players:GetPlayerByUserId(id)
        if p and profiles[p] then
            profiles[p].row=row
            profiles[p].message="Extra preset unlocked."
            display(p)
        end
    end
    local function presets(p,m,t,action,i)
        local f=profile(p)
        if not f.row or f.busy then return end
        if action=="extraSlot" and Commerce.slotProduct and os.clock()>=f.nextSave then
            f.nextSave=os.clock()+3
            pcall(function() game:GetService("MarketplaceService"):PromptProductPurchase(p,Commerce.slotProduct) end)
            return
        end
        if type(i)~="number" or i%1~=0 or i<1 or i>f.row.count then return end
        local key=tostring(i)
        if action=="loadPreset" then
            f.message=restore(m,t,f.row.slots[key]) and "Loaded preset "..i or "Check faction, hero access and current prices."
        elseif action=="savePreset" and #t.heroes==3 then
            if os.clock()<f.nextSave then f.message="Wait a few seconds before saving again." return end
            local build=capture(t)
            f.busy,f.message,f.nextSave=true,"Saving…",os.clock()+6
            task.defer(function()
                local ok,row=pcall(function()
                    local function write(old)
                        old=old or {slots={},count=1}
                        if i>old.count then return nil end
                        old.slots[key]=build
                        return old
                    end
                    if Studio then return write(f.row) end
                    return store:UpdateAsync(tostring(p.UserId),write)
                end)
                f.busy=false
                if ok and row then
                    if f.row.count<=row.count then f.row=row else f.row.slots[key]=build end
                    f.message="Saved preset "..i..(Studio and " for this session." or ".")
                else f.message="Save failed. Try again." end
                if profiles[p]==f then display(p) end
            end)
        end
    end
    local function edit(p,action,a,b)
        local m=editors[p]
        if not m then
            local user=queue.users[p]
            if players[p] or not queue.hub or not user or user.match~=queue.hub or not user.inLobby or user.ticket
                or (queue.cluster and queue.cluster.tickets and queue.cluster.tickets[p]) then return end
            m={phase="draft",teams={},owner=team(p,1),nextInput=0}
            initDraft(m)
            queue.hub.leave(p)
            user.inLobby=nil
            editors[p]=m
            profile(p)
        elseif action=="leave" then
            editors[p]=nil
            if queue.users[p] then queue.hub.join(p) event:FireClient(p,false) end
            return
        elseif os.clock()<m.nextInput then return end
        m.nextInput=os.clock()+.06
        local t=m.owner
        if action=="changeFaction" then m.owner=team(p,3-t.side) initDraft(m)
        elseif action=="pick" then pick(m,t,a)
        elseif action=="stash" or action=="equip" then transfer(m,t,action,a,b)
        elseif action=="buy" or action=="sell" then purchase(m,t,a,b,action=="sell")
        else presets(p,m,t,action,a) end
        display(p)
    end
"""
ui = """
        if page==4 then
            cols,cell,row=1,pw-10,compact and 54 or 64
            section("One free preset  •  Save three heroes, tomes, gear and backpack")
            for index,build in ipairs(state.presets or {}) do
                local b=entry("Preset"..index,false)
                local bw=math.min(82,cell*.23)
                local tw=cell-2*bw-22
                local faction=build.side==1 and "Light" or "Dark"
                place(label(b,"#"..index.."  "..(build.side==0 and "Empty" or faction),gold,16),7,2,tw,row*.44)
                place(label(b,build.label,ink,14),7,row*.45,tw,row*.49)
                action(b,"Load",cell-2*bw-10,bw,build.side==state.side,function() send("loadPreset",index) end)
                action(b,build.side==0 and "Save" or "Replace",cell-bw-5,bw,#heroes==3,function() send("savePreset",index) end)
            end
            local extra=entry("ExtraSlot",false)
            action(extra,state.slotSale and "Add preset  •  500 Robux" or "Extra preset  •  500 Robux  •  Unavailable",5,cell-10,state.slotSale,function() send("extraSlot") end)
        elseif page==1 then
"""

def patch(data):
    def change(old,new):
        nonlocal data
        assert data.count(old.encode())==1,(old,data.count(old.encode()))
        data=data.replace(old.encode(),new.encode())
    change('service.ProcessReceipt=M.wallet.receipt',commerce)
    change('    u.tomeCost=0','    u.tomeCost=0\n    u.duelBooks={}')
    change('        if Economy.buy(E,u,code,stall.uid) and Rules.tomes[code] then','''        if not Economy.buy(E,u,code,stall.uid) then return false end
        if Rules.tomes[code] then
            table.insert(u.duelBooks,code)''')
    change('    t.gold=u.gold\n    u.hp,u.mp=u.maxHp,u.maxMp\nend','    t.gold=u.gold\n    u.hp,u.mp=u.maxHp,u.maxMp\n    return true\nend')
    change('function Server.new(queue,event)',server+'\nfunction Server.new(queue,event)')
    change('    local function send(m)\n        local state={phase=m.phase',inside+'\n    local function send(m)\n        local state={phase=m.phase')
    change('packet.options=t.options','profile(t.p) annotate(packet,t) packet.options=t.options')
    change('function server:contains(p) return players[p]~=nil','function server:contains(p) return editors[p]~=nil or players[p]~=nil')
    change('function server:leave(p) depart(p,false)','function server:leave(p) editors[p],profiles[p]=nil,nil depart(p,false)')
    anchor='function server:input(p,action,a,b)'
    change(anchor,anchor+'\n        if editors[p] or action=="presets" then edit(p,action,a,b) return end')
    change('            if action=="pick" then pick(m,t,a)','''            if action=="savePreset" or action=="loadPreset" or action=="extraSlot" then presets(p,m,t,action,a)
            elseif action=="pick" then pick(m,t,a)''')
    change('local tabs = {"Hero Shop","Item Shop","Backpack"}','local tabs = {"Hero Shop","Item Shop","Backpack","Presets"}')
    change('local offsets,filters = {},{1,1,1}','local offsets,filters = {},{1,1,1,1}')
    change('local bw = (pw-16)/3','local bw = (pw-24)/4')
    change('if not team.ready and #team.heroes == 3 then send("ready") end','if state.editor then send("leave") elseif not team.ready and #team.heroes == 3 then send("ready") end')
    change('local readyText = label(ready,"Ready",night,17,center)','''local readyText = label(ready,"Ready",night,17,center)
    local factionButton=box(root,"ChangeFaction",panel,edge,function() send("changeFaction") end)
    local factionLabel=label(factionButton,"",gold,14,center)
    factionLabel.Size=UDim2.fromScale(1,1)''')
    change('place(timer,x+header*.43,5,header*.23,top-12)','''place(timer,x+header*.43,5,header*.23,top-12)
        factionButton.Visible=state.editor==true
        timer.Visible=not state.editor
        place(factionButton,x+header*.40,7,header*.28,top-16)
        factionLabel.Text=state.side==1 and "Switch to Dark" or "Switch to Light"
        title.Text=state.editor and "Duel presets" or "Hero Duel"''')
    change('readyText.Text = team.ready and','readyText.Text = state.editor and "Close" or team.ready and')
    change('local signature = table.concat(key,"/")','''if page==4 then
            table.insert(key,tostring(state.slotSale))
            for _,v in ipairs(state.presets or {}) do table.insert(key,v.side..v.label) end
            target.Text="Load a matching faction. Replace overwrites the saved squad."
        end
        local signature = table.concat(key,"/")''')
    change('if page==1 then\n\t\t\tlocal tier = tiers[filters[1]]',ui.strip()+'\n\t\t\tlocal tier = tiers[filters[1]]')
    change('enemy.Text = other.name..','enemy.Text = state.editor and "Switching factions clears unsaved changes." or other.name..')
    return data
