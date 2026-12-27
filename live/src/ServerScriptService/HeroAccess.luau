local M=require(script.Parent.Commerce)
local T=require(game:GetService("ReplicatedStorage").Shared.HeroTiers)
local Run=game:GetService("RunService")
local active={}
local Access={}
local function verify(state,id,code,purchase)
    local p=state.player
    for i=1,4 do
        if active[p.UserId]~=state then return end
        local ok,owned=pcall(function()
            return game:GetService("MarketplaceService"):UserOwnsGamePassAsync(p.UserId,id)
        end)
        if active[p.UserId]~=state then return end
        if ok and owned==true then
            if type(code)=="number" then state.rights.passes[code]=true
            else state.rights.individual[code]=true end
            return
        end
        if ok and owned==false and not purchase then return end
        if i<4 then task.wait(2^(i-1)) end
    end
end
if M.enabled then
    game:GetService("MarketplaceService").PromptGamePassPurchaseFinished:Connect(function(p,id,success)
        local state=active[p.UserId]
        if not success or not state or state.player~=p then return end
        for side,pass in M.passes do
            if id==pass then verify(state,id,side,true) return end
        end
        for code,pass in M.ids do
            if id==pass then verify(state,id,code,true) return end
        end
    end)
end
function Access.join(p,waitForRights)
    local state={player=p,rights={passes={false,false},individual={}}}
    active[p.UserId]=state
    local rights=state.rights
    if Run:IsStudio() then
        local mode=script:GetAttribute("HeroTestMode")
        local code=script:GetAttribute("HeroTestIndividual")
        rights.test=true
        rights.passes[1]=mode=="Light" or mode=="Both"
        rights.passes[2]=mode=="Dark" or mode=="Both"
        if (mode=="Individual" or mode=="PassAndIndividual") and T.isLegendary(code) then
            rights.individual[code]=true
        end
        return
    end
    if not M.enabled then return end
    M.wallet.join(p)
    local pending=12
    local function check(id,code)
        verify(state,id,code,false)
        pending-=1
    end
    for side,id in M.passes do task.defer(check,id,side) end
    for code,id in M.ids do task.defer(check,id,code) end
    if waitForRights then
        local deadline=os.clock()+12
        while pending>0 and active[p.UserId]==state and os.clock()<deadline do task.wait() end
    end
end
-- Private Studio play session only. Use the same per-connection test table as
-- HeroTestMode. No client-supplied product, price, player or ownership value.
function Access.preview(p,code,side,tier)
    if not Run:IsStudio() or type(code)~="string" or #code~=4 then return false end
    local state=active[p.UserId]
    if not state or state.player~=p or state.rights.test~=true then return false end
    if T.team[code]~=side or T.byCode[code]~=tier then return false end
    local rights=state.rights
    if T.available(code,rights,false) then return false end
    if tier=="Pass" then rights.passes[side]=true
    elseif tier=="Legendary" then rights.individual[code]=true
    else return false end
    return true
end
function Access.leave(p)
    if M.enabled then M.wallet.leave(p) end
    local state=active[p.UserId]
    if state and state.player==p then active[p.UserId]=nil end
end
function Access.view(p)
    local state=active[p.UserId]
    if not state or state.player~=p then return nil end
    local rights=state.rights
    return {passIds=M.passes,legendaryIds=M.ids,test=rights.test,passes=table.clone(rights.passes),individual=table.clone(rights.individual)}
end
function Access.allowed(userId,code,team,enemyDraft)
    local state=active[userId]
    return T.team[code]==team and T.available(code,state and state.rights,enemyDraft)
end
return Access

