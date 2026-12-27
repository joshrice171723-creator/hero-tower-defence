-- Lobby actors, never client-supplied rosters. Replace the immutable member
-- list on every change and invalidate old Ready messages via the hub epoch.
local Party={}
function Party.new(members,renew,reserve)
    local api={}
    local nonce=0
    local function reset(a)
        a.ready,a.ticket,a.invite,a.party=nil,nil,nil,nil
        renew(a)
    end
    local function install(list,team)
        local g={list=table.freeze(list),team=team}
        for _,a in list do
            reset(a)
            a.team=team
            if #list>1 then a.party=g end
        end
    end
    api.restore=install
    function api.leave(a,disband)
        if not a then return end
        local g=a.party
        if g then
            local rest={}
            for _,b in g.list do
                if disband then reset(b) elseif b~=a then table.insert(rest,b) end
            end
            if not disband then install(rest,g.team) end
        end
        reset(a)
    end
    function api.preference(a,team)
        local g=a.party
        if not g then a.team=team
        elseif not g.locked and g.list[1]==a and team~=g.team then install(table.clone(g.list),team) end
    end
    local function valid(a)
        local i=a.invite
        if i and i.untilAt>os.clock() and members[i.from.player]==i.from and i.epoch==i.from.epoch
            and not i.from.ticket and not a.party and not a.ticket then return i end
    end
    function api.command(a,op,arg)
        local g=a.party
        local lead=not g or g.list[1]==a
        if op=="leave" and g then api.leave(a,false)
        elseif op=="disband" and g and lead then api.leave(a,true)
        elseif op=="cancel" and g then
            if g.locked then install(table.clone(g.list),g.team) else a.ready=nil end
        elseif op=="ready" and g and not g.locked then a.ready=true
        elseif op=="start" and g and lead and not g.locked then
            for _,b in g.list do if not b.ready or members[b.player]~=b then return end end
            g.locked=true
            for _,b in g.list do reserve(b,g.team) end
        elseif op=="invite" and lead and not a.ticket and (not g or #g.list<5)
            and (a.inviteAfter or 0)<=os.clock() then
            for p,b in members do
                if b~=a and p.UserId==arg and not b.party and not b.ticket and not valid(b) then
                    nonce+=1
                    a.inviteAfter=os.clock()+1
                    b.invite={from=a,epoch=a.epoch,key=nonce,untilAt=os.clock()+30}
                    return
                end
            end
        elseif op=="accept" or op=="decline" then
            local i=valid(a)
            if not i or arg~=i.key then return end
            a.invite=nil
            if op=="decline" then return end
            local leader=i.from
            local list=leader.party and table.clone(leader.party.list) or {leader}
            if #list>=5 or list[1]~=leader then return end
            table.insert(list,a)
            install(list,leader.team)
        end
    end
    function api.view(a)
        local g=a.party
        local i=valid(a)
        local out={ready=a.ready,leader=g and g.list[1]==a,roster={},all=g~=nil,choices={}}
        if i then out.invite=i.key out.from=i.from.player.DisplayName end
        if g then
            for _,b in g.list do
                table.insert(out.roster,(b.ready and "✓ " or "")..b.player.DisplayName)
                if not b.ready then out.all=false end
            end
        end
        if a.browsing and not a.ticket and (not g or out.leader and #g.list<5) then
            for p,b in members do
                if a~=b and not b.party and not b.ticket then
                    table.insert(out.choices,{id=p.UserId,name=p.DisplayName.." @"..(p.Name or tostring(p.UserId))})
                end
            end
            table.sort(out.choices,function(x,y)return x.id<y.id end)
        end
        return out
    end
    return api
end

-- Each side holds one group >=3, plus up to one pair if size 3.
-- Remaining pairs take two per empty side. Singles can fill every gap.
function Party.plan(list)
    local groups,pairsLeft,large,threes={},0,0,0
    for _,a in list do
        if not a.party or a.party.list[1]==a then
            local group=a.party and a.party.list or {a}
            table.insert(groups,group)
            if #group>=3 then large+=1 end
            if #group==3 then threes+=1 end
            if #group==2 then pairsLeft+=1 end
        end
    end
    local k=math.max(math.ceil(#list/10),math.ceil((large+math.ceil(math.max(0,pairsLeft-threes)/2))/2))
    table.sort(groups,function(a,b)return #a>#b or #a==#b and a[1].ticket<b[1].ticket end)
    local bins={}
    for i=1,2*k do bins[i]={n=0,index=i,vote=0,actors={}} end
    for _,g in groups do
        local best
        for _,b in bins do
            if b.n+#g>5 then continue end
            if not best or b.n<best.n then best=b end
        end
        if not best then return end
        best.n+=#g
        for _,a in g do
            table.insert(best.actors,a)
            best.vote+=a.team==1 and 1 or a.team==2 and -1 or 0
        end
    end
    table.sort(bins,function(a,b)return a.n<b.n or a.n==b.n and a.index<b.index end)
    local batches={}
    for i=1,k do
        local x,y=bins[i],bins[2*k+1-i]
        if x.vote<y.vote then x,y=y,x end
        local b={players={}}
        for side,bin in {x,y} do
            for _,a in bin.actors do table.insert(b.players,{actor=a,side=side}) end
        end
        batches[i]=b
    end
    return batches
end
return Party
