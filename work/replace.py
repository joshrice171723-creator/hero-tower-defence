if name=='DuelServer':
 before('local function purchase(m,t,index,code,sell)', '''local function replaceHero(m,t,index,code)
    if m.phase~="draft" or t.ready or not t.p or not slot(index) or index>3 or index>#t.heroes+1 then return end
    if type(code)~="string" or Tiers.team[code]~=t.side or not allowed(t.p,code) then return end
    for _,u in t.heroes do if u.code==code then return end end
    local old=t.heroes[index]
    local u=hero(m.E,t,code)
    if old then
        -- The slot keeps paid upgrades and their preset history. No sale or refund.
        u.items,u.itemTimers,u.itemCds=old.items,old.itemTimers,old.itemCds
        u.tomes,u.duelBooks,u.tomeCost=old.tomes,old.duelBooks,old.tomeCost
        old.items,old.itemTimers,old.itemCds={},{},{}
        old.tomes,old.duelBooks,old.tomeCost={},{},0
        Economy.gear(m.E,u)
        u.hp,u.mp=u.maxHp,u.maxMp
        m.E.remove(old)
        local at=table.find(m.E.heroes,old)
        if at then table.remove(m.E.heroes,at) end
    end
    t.heroes[index]=u
end

''')
 pickBranch='elseif action=="pick" then pick(m,t,a)'
 assert s.count(pickBranch)==2
 s=re.sub(r'(?m)^( +)'+re.escape(pickBranch),r'\g<0>\n\1elseif action=="replace" then replaceHero(m,t,a,b)',s)
