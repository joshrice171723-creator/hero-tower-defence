-- Team choices are drafts. Only the server response commits a team or locks a cup entry.
local ReplicatedStorage=game:GetService("ReplicatedStorage")
local Shared=ReplicatedStorage.Shared
local RingStage=require(ReplicatedStorage.RingCommon.RingStage)
local C=require(Shared.ArenaConfig)
local movesFor=require(Shared.ArenaMoves)
local V=require(script.Parent.ArenaPanels)
local U=require(script.Parent.SeriesUI)
local rgb=Color3.fromRGB
local mid=Enum.TextXAlignment.Center
local px=UDim2.fromOffset
local Editor={}
Editor.__index=Editor
local perks={
    {"Sun Gauntlets   ·   Stone Sling","+45 attack, +15% haste. Three stunning throws. Three primary tomes add 15 to your main stat."},
    {"Bastion Ring   ·   Heart Crystal","+20 armor, +900 HP and +2 regeneration. Ruby Draught heals 500. Four Giant's tomes add 20 strength."},
    {"Courier Boots   ·   Tide Locket","+60 movement, +50% mana recovery. Cinder Dart and Azure Draught. Five Dancer's tomes add 25 agility."},
}
local tower={
    {"Power","Your defenders deal 18% more damage with their active abilities."},
    {"Fortification","Your core takes 20% less damage from enemies that break through."},
    {"Recovery","Abilities recover 16% faster. Defenders can move again sooner."},
}
local function layer(gui,name,order,full)
    local o=Instance.new("ScreenGui")
    o.Name=name
    o.ResetOnSpawn=false
    o.Enabled=false
    o.DisplayOrder=order
    o.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    o.ScreenInsets=if full then Enum.ScreenInsets.None else Enum.ScreenInsets.CoreUISafeInsets
    o.ClipToDeviceSafeArea=not full
    o.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
    o.Parent=gui
    return o
end
function Editor.new(ctx)
    local self=setmetatable({ctx=ctx},Editor)
    self.dim=layer(ctx.gui,"RosterShade",76,true)
    local shade=V.box(self.dim,"Screen",0,0,1,1,V.ink,0,0)
    shade.Size=UDim2.fromScale(1,1)
    shade.Active=true
    self.gui=layer(ctx.gui,"ArenaLoadout",77,false)
    self.resize=self.gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if self.page and not self.waiting then
            self.waiting=true
            task.defer(function() self.waiting=false self:draw() end)
        end
    end)
    return self
end
function Editor:tip()
    if self.simple then
        return "Pick a slot, then an owned hero. Choose three different heroes for ranked Smash. Gear is not used, and saved builds stay unchanged."
    end
    if self.page=="training" then
        if self.mode==2 and self.team[1]=="Vesp" then
            return "Choose Original or Smash Edition before starting. All heroes are available. No XP or saved lineup changes."
        end
        return "Choose any hero, even a locked one. Practice gives no XP and leaves your lineup unchanged."
    end
    if self.tab=="Gear" then return "Pick one kit for your team. The gold border shows your choice." end
    if self.tab=="Stats" then
        if self.mode==4 then return "Choose a defender above to see their range and ability." end
        return if self.only then "Stats shows your hero’s moves. Open Heroes to change your pick."
            else "Tap a slot above to compare hero stats and cooldowns."
    end
    if self.mode==5 then return "Your lead plays all three rounds. Lock & register saves your trio and kit for the week." end
    if self.only then return "Pick one hero. Your lead fights this entire match." end
    return if self.advanced then "Pick a slot, then a hero. Choose a kit in Gear and tap Save lineup." else "Pick a slot, then a hero. Tap Start fight when your team is ready."
end
function Editor:reserve(show)
    if self.reserved==show then return end
    self.reserved=show
    self:draw()
end
function Editor:canPick(code)
    if self.page=="training" then return table.find(C.order,code)~=nil end
    local state=self.ctx.state
    local owned=if self.params.kind=="campaign" then state.campaignOwned else state.owned
    return owned~=nil and owned[code]==true
end
function Editor:selectHero(code)
    if not self:canPick(code) then
        U.playUI("ui-click.wav",.5)
        if self.simple then
            self.ctx.toast("Choose an owned hero. Training lets you try locked heroes for free.")
        elseif self.params.kind=="campaign" and self.ctx.state.owned[code] then
            self.ctx.toast("Campaign unlocks this hero at level "..C.levels[code]..".")
        else
            self.ctx.go("hero",{code=code})
        end
        return
    end
    U.playUI("hero-lock.wav",.7,1)
    if self.page~="training" then
        local old=table.find(self.team,code)
        if old then self.team[old]=self.team[self.slot] end
    end
    if self.page=="training" and self.team[self.slot]~=code then self.vesperVariant="original" end
    self.team[self.slot]=code
    if self.params.kind=="campaign" or self.simple then self.slot=self.slot%3+1 end
    self:draw()
end
local function validOwnedTeam(self,team)
    if type(team)~="table" or #team~=3 then return false end
    local seen={}
    for i=1,3 do
        local code=team[i]
        if not table.find(C.order,code) or not self:canPick(code) or seen[code] then return false end
        seen[code]=true
    end
    return true
end
local function ownedTeam(self,state)
    local saved=state.teams and state.teams[2]
    if validOwnedTeam(self,saved) then return table.clone(saved) end
    local team={}
    for _,order in {C.starters,C.order} do
        for _,code in order do
            if self:canPick(code) and not table.find(team,code) then table.insert(team,code) end
            if #team==3 then return team end
        end
    end
end

function Editor:submit()
    if self.pending then return end
    if self.simple and not validOwnedTeam(self,self.team) then
        self.ctx.toast("Choose three different owned heroes.")
        return
    end
    if self.params.kind=="campaign" then
        for _,code in self.team do
            if not self:canPick(code) then
                self.ctx.toast("Choose heroes unlocked by level or purchase.")
                return
            end
        end
    end
    U.playUI("ui-confirm.wav")
    self.pending=true
    self:draw()
    local p=self.params
    if self.simple then
        self.ctx.send("queue",{mode=2,team=table.clone(self.team)})
    elseif self.page=="training" then
        local code=self.team[1]
        local request={code=code}
        if self.mode==2 then
            request.mode,request.stage=2,p.stage
            if code=="Vesp" then request.vesperVariant=self.vesperVariant end
        elseif self.mode==3 then
            request.mode=3
        end
        self.ctx.send("training",request)
    elseif p.kind=="campaign" then
        self.ctx.send("campaign",{mode=self.mode,tier=p.tier,stage=p.stage,team=self.team})
    else
        self.ctx.send("team",{mode=self.mode,team=self.team,kit=self.kit})
    end
end
local function teamStrip(self,v,x,y,w,h)
    local g=v.gap
    local n=if self.only then 1 else 3
    local cw=(w-(n-1)*g)/n
    for i=1,n do
        local code=self.team[i]
        local selected=i==self.slot
        local b=v:hit(v.root,"Slot"..i,x+(i-1)*(cw+g),y,cw,h,function()
            self.slot=i
            if self.tab=="Gear" then self.tab="Heroes" end
            self:draw()
        end)
        local card=V.box(b,"Frame",0,0,cw,h,Color3.new(1,1,1),9)
        V.grad(card,selected and rgb(31,95,126) or rgb(31,53,89),V.ink)
        V.stroke(card,selected and V.gold or V.line,selected and 2 or 1)
        local d=math.max(26,math.min(h-10,cw*.31,80))
        local left=d+15
        v:portraitAt(card,code,6,(h-d)/2,d,selected and V.gold or V.quiet)
        local label=if self.page=="training" then "TRAINING" elseif self.mode==4 then "DEFENDER "..i
            elseif i==1 then "LEAD HERO"
            elseif self.simple or (self.params.kind=="campaign" and (self.mode==2 or self.mode==3)) then "RESERVE "..(i-1)
            else "SLOT "..i
        if cw<140 and self.params.kind~="campaign" then
            label=if i==1 then "LEAD" elseif self.simple then "RES "..(i-1) else "#"..i
        end
        if self.params.kind=="campaign" and cw<130 then
            V.text(card,"Role",label,left,h*.03,cw-left-3,h*.32,v.small,selected and V.gold or V.quiet)
            V.text(card,"Hero",C.names[code],left,h*.34,cw-left-3,h*.62,v.body,V.paper,nil,true,true)
            continue
        end
        V.text(card,"Role",label,left,h*.07,cw-left-6,h*.34,v.small,selected and V.gold or V.quiet)
        V.text(card,"Hero",C.names[code],left,h*.4,cw-left-6,h*.51,v.body+2,V.paper,nil,true,cw<158)
        if self.only and cw>=404 then
            card.Hero.Size=px(cw*.45,h*.50)
            local desc=if self.page=="training" then "ALL "..#C.order.." HEROES" else "ONE HERO   ·   NO SWAPS"
            V.text(card,"Format",desc,cw*.58,0,cw*.385,h,v.small,V.cyan,Enum.TextXAlignment.Right,true)
        end
    end
end
local function roster(self,v,x,y,w,h)
    local g=v.gap
    local cols=math.clamp(math.floor(w/(if v.short then 100 else 132)),3,8)
    local cw=math.floor((w-12-(cols-1)*g)/cols)
    local ch=math.max(66,math.min(if v.short then 100 else 157,h-4,cw*1.16))
    local order={}
    for _,code in C.order do
        if self:canPick(code) then table.insert(order,code) end
    end
    if self.page~="training" then
        for _,code in C.order do if not self:canPick(code) then table.insert(order,code) end end
    end
    local list=V.scroll(v.root,"Heroes",x,y,w,h,math.ceil(#order/cols)*(ch+g)+4)
    self.list=list
    list.ScrollBarThickness=4
    for i,code in order do
        local xx=2+(i-1)%cols*(cw+g)
        local yy=2+math.floor((i-1)/cols)*(ch+g)
        local slot=table.find(self.team,code)
        local now=slot==self.slot
        local owns=self:canPick(code)
        local equipped=slot and (not self.only or slot==1)
        local b=v:hit(list,"Pick_"..code,xx,yy,cw,ch,function() self:selectHero(code) end)
        local card=V.box(b,"PortraitCard",0,0,cw,ch,Color3.new(1,1,1),10)
        V.grad(card,if now then rgb(105,77,41) elseif owns then rgb(32,72,104) else rgb(24,31,52),V.ink)
        local stroke=V.stroke(card,now and V.gold or equipped and V.cyan or V.line,now and 2 or 1,owns and .03 or .44)
        V.hover(b,stroke,V.cream)
        local nameH=math.min(ch*.26,v.body+8)
        local d=math.floor(math.min(cw*.76,ch-nameH-8))
        local pic=self.ctx.portrait(card,code,d)
        pic.Position=px(cw*.5,(ch-nameH)*.5+1)
        if not owns then
            if pic:FindFirstChild("Portrait") then pic.Portrait.ImageColor3=rgb(122,130,152) end
            local badge=V.box(card,"Locked",3,3,math.min(cw-6,64),math.min(19,ch*.24),V.ink,6,.04)
            V.text(badge,"Level","Lv. "..C.levels[code],2,0,badge.Size.X.Offset-4,badge.Size.Y.Offset,v.small,V.quiet,mid,true)
        elseif equipped then
            local badge=V.box(card,"Equipped",3,3,22,20,now and V.gold or V.cyan,6)
            V.text(badge,"Slot",if self.only then "✓" else tostring(slot),0,0,22,20,14,V.ink,mid,true)
        end
        V.text(card,"Name",C.names[code],3,ch-nameH-2,cw-6,nameH,v.body,now and V.gold or owns and V.paper or V.quiet,mid,true)
    end
    list.CanvasPosition=Vector2.new(0,self.scroll or 0)
end
local function stats(self,v,x,y,w,h,host)
    local code=self.team[self.slot]
    local note=C.presetText(code,self.mode)
    if self.advanced and self.mode~=4 then
        note=(if self.mode==2 then "Smash   ·   " else "Lv 10 base   ·   ")..note.."   ·   "..C.kits[self.kit or 1]
    end
    local g=v.gap
    local line=math.max(17,v.body+4)
    local cellH=math.max(if v.short then 57 else 72,(h-line-2*g-4)/2)
    local list=V.scroll(host or v.root,"Details",x,y,w,h,line+2*cellH+2*g+4)
    local banner=V.box(list,"Summary",2,0,w-12,line,V.ink,7,.08)
    if self.mode==4 and self.page~="training" then
        local rules=require(Shared.TowerRules)
        local def=rules.roles[code]
        V.text(banner,"Profile",def.title.."   ·   "..def.damage.." per hit   ·   "..def.range.." range",2,0,w-14,line,v.body,V.cream,mid)
        local box=V.card(list,"TowerAbility",2,line+g,w-12,cellH*2)
        V.text(box,"Attack",def.cast.."   ·   "..(def.cool/rules.HZ).."s",9,2,w-32,line+3,v.body+2,V.gold,nil,true)
        V.text(box,"Ability",def.hint,9,line+7,w-32,cellH-line-5,v.body,V.paper,nil,false,true)
        V.text(box,"Deploy","Defenders fire automatically. Tap a hero, then a pedestal to move them. Select Cast when a target is in range.",9,cellH,w-32,cellH-4,v.body,V.cyan,nil,false,true)
        return
    end
    V.text(banner,"Profile",note,2,0,w-14,line,v.body,V.cream,mid)
    local cw=math.floor((w-g-12)/2)
    local moves=movesFor(self.mode,code)
    if #moves>4 then list.CanvasSize=px(0,line+math.ceil(#moves/2)*(cellH+g)+4) end
    for i,s in moves do
        local card=V.card(list,"Move"..i,2+(i-1)%2*(cw+g),line+g+math.floor((i-1)/2)*(cellH+g),cw,cellH)
        local cost=if self.advanced and self.mode~=4 and s.fee>0 then "  ·  "..s.fee.." MP" else ""
        local stat=if s.passive then "Passive" elseif s.cd==0 then "Ready"..cost else tostring(s.cd).."s"..cost
        V.text(card,"Attack",s.label,8,3,cw*.58-8,line,v.body+1,V.gold,nil,true)
        V.text(card,"Recovery",stat,cw*.58,3,cw*.42-8,line,v.small,V.cyan,Enum.TextXAlignment.Right)
        V.text(card,"Ability",if self.advanced then s.desc else (s.campaign or s.desc),8,line+2,cw-16,cellH-line-6,v.body,V.paper,nil,false,true)
    end
end
local function gear(self,v,x,y,w,h,host)
    local g=v.gap
    local cw=(w-12-2*g)/3
    local ch=math.max(103,h-6)
    local list=V.scroll(host or v.root,"Kits",x,y,w,h,ch+6)
    local copy=if self.mode==4 then tower else perks
    for i,k in C.kits do
        local picked=self.kit==i
        local b=v:hit(list,"Kit"..i,2+(i-1)*(cw+g),2,cw,ch,function()
            if self.ring then
                self.ring.dirty=self.ring.dirty or self.kit~=i
                self.ring.confirm=nil
            end
            self.kit=i
            self:draw()
        end)
        local surface=V.box(b,"Equipment",0,0,cw,ch,Color3.new(1,1,1),9)
        V.grad(surface,if picked then rgb(23,83,98) else V.slate,V.ink)
        V.stroke(surface,if picked then V.gold else V.line,picked and 2 or 1)
        V.title(surface,"Name",(picked and "✓  " or "")..k,5,3,cw-10,ch*.24,math.min(28,v.display),V.gold,mid)
        V.text(surface,"Equipment",copy[i][1],6,ch*.26,cw-12,ch*.22,v.body,V.cyan,mid,true,true)
        V.text(surface,"Detail",copy[i][2],7,ch*.49,cw-14,ch*.47,v.body,V.paper,mid,false,true)
    end
end
-- Keep Campaign on one screen. The selected stage resolves the same roster
-- that supplies the featured opponent on its card.
local function campaignRoster(self,v,w,h)
    local m,t,j=self.mode,self.params.tier,self.params.stage
    local root,d,g=v.root,math.min(v.pad,math.max(6,math.floor(h*.027))),v.gap
    local zone=w-2*d
    local portrait=h>w*1.06
    local compact=h<340
    local single=m==3
    v.headH=if portrait then math.clamp(h*.155,90,126) else math.clamp(h*.15,48,94)
    v.portrait=portrait
    v.pad=d
    v:head(string.upper(C.modes[m].."  /  "..C.tiers[t].." "..j.."  /  "..C.battleName(m,j)),
        "CHOOSE YOUR HEROES","‹  Battles",self.ctx.back,"Level "..C.level(v.s),false)
    local enemies=C.enemies[m][j]
    local n=#enemies
    local rows=if portrait and n>2 then 2 else 1
    local cols=math.ceil(n/rows)
    local rowH=math.floor(math.clamp(h*.13,34,78))
    local headerW=if portrait then 0 else math.min(170,math.floor(zone*.177))
    local headY=v.headH
    local enemyH=rows*rowH+(if portrait then 20 else 0)
    local rivals=V.box(root,"Opponents",d,headY,zone,enemyH,rgb(39,20,41),10,.025)
    V.grad(rivals,Color3.new(1,1,1),rgb(141,168,214),0)
    V.stroke(rivals,rgb(195,102,89),1,.22)
    local tag=if m==4 then "FINAL CAPTAIN" elseif n>1 then "OPPONENTS" else "OPPONENT"
    V.text(rivals,"Facing",tag,3,0,(if portrait then zone else headerW)-6,if portrait then 20 else enemyH,
        v.small+1,V.red,mid,true)
    local cell=(zone-headerW)/cols
    for i,code in enemies do
        local col,row=(i-1)%cols,math.floor((i-1)/cols)
        local x=headerW+col*cell
        local y=row*rowH+(if portrait then 20 else 0)
        local size=math.floor(math.min(rowH-8,cell*.30,64))
        local tx=x+size+11
        if col>0 or not portrait then V.box(rivals,"Divider",x,y+rowH*.16,1,rowH*.68,V.red,0,.7) end
        v:portraitAt(rivals,code,x+6,y+(rowH-size)/2,size,V.red)
        V.text(rivals,"Rival"..i,C.names[code],tx,y+1,cell-size-14,rowH-2,v.body+1,V.cream,nil,true,cell<160)
    end
    local y=headY+enemyH+g
    local teamH=math.clamp(math.floor(h*.158),44,95)
    if portrait then teamH=math.min(99,h*.16) end
    teamStrip(self,v,d,y,zone,teamH)
    y+=teamH+g
    local buttonH=math.clamp(v.tap,44,56)
    local foot=h-d-buttonH
    local detail=if single then "Only your lead fights. Pick a slot, then a hero." elseif m==2 then "Three heroes, one life each. Your reserve enters after a knockout." else "Pick a slot, then a hero."
    local shelf=math.max(34,foot-y-g)
    roster(self,v,d,y,zone,shelf)
    if compact or portrait then
        v:button(root,"Submit",self.pending and "Please wait…" or "PLAY",d,foot,zone,buttonH,
            function() self:submit() end,"fight")
    else
        local actionW=math.floor(zone*.36)
        local footnote=V.box(root,"Hint",d,foot,zone-actionW-g,buttonH,V.ink,9,.12)
        V.text(footnote,"Guide",detail,7,1,zone-actionW-g-14,buttonH-2,v.body,V.paper,mid,false,true)
        v:button(root,"Submit",self.pending and "Please wait…" or "PLAY",w-d-actionW,foot,actionW,buttonH,
            function() self:submit() end,"fight")
    end
end
-- Arena uses the original Dueling Ring editor. Edits stay on the server
-- until commit, including changes to presets. Never submit a local inventory.
local function sendShop(self,op,a,b)
    local shop=self.ring
    if not shop or shop.pending then return end
    shop.pending=op or "open"
    shop.confirm=nil
    self:drawShop()
    local command=op and {op=op,a=a,b=b} or nil
    if self.mode==4 and op=="commit" then command.kit=self.kit end
    self.ctx.send("shop",{mode=self.mode,revision=shop.revision,command=command})
end

function Editor:shopAction(op,a,b)
    local shop=self.ring
    if not shop or shop.pending then return end
    if op=="leave" then op="close" end
    if shop.locked and op~="close" then return end
    if (op=="close" and shop.dirty) or (op=="reset" and not a) or (op=="commit" and self.mode==5) then
        shop.confirm=op
        self:drawShop()
    else
        sendShop(self,op,a,b)
    end
end

function Editor:back()
    if not self.ring then return false end
    if self.ring.confirm then
        self.ring.confirm=nil
        self:drawShop()
    else
        self:shopAction("close")
    end
    return true
end

function Editor:drawShop()
    local shop=self.ring
    local size=self.gui.AbsoluteSize
    local w,h=math.floor(size.X),math.floor(size.Y)
    if not shop or w<180 or h<150 then return end
    local v=V.new(self,self.current,w,h)
    local barH=v.tap+6
    local area=h-barH
    shop.body.Size=px(w,area)
    if shop.controls then shop.controls:Destroy() end
    local layer=V.box(self.current,"Controls",0,0,w,h)
    layer.ZIndex=10
    shop.controls=layer
    local bar=V.box(layer,"Actions",0,area,w,barH,V.ink)
    local g=5
    local function button(name,text,x,width,fn,style)
        return v:button(bar,name,text,x,3,width,v.tap,fn,style)
    end
    if shop.pending or shop.confirm then
        local block=V.box(layer,"Busy",0,0,w,area,V.ink,0,shop.pending and 1 or .2)
        block.Active=true
        local action=shop.confirm
        if action=="defender" then
            V.text(block,"Title",C.names[self.team[self.slot]],g,0,w-2*g,38,v.body+2,V.cream,mid,true)
            stats(self,v,g,39,w-2*g,area-42,block)
            button("Cancel","Back to defenders",g,w-2*g,function() self:back() end)
        elseif action=="tower" then
            V.text(block,"Title","Tower uses your defenders and one upgrade. Gear has no effect.",g,0,w-2*g,38,v.body+2,V.cream,mid,true,true)
            gear(self,v,g,39,w-2*g,area-42,block)
            button("Cancel","Back to defenders",g,w-2*g,function() self:back() end)
        elseif action then
            local copy=if action=="commit" then "Save & register? Your three heroes and gear lock for the week. Your lead plays Smash and Slayer."
                elseif action=="reset" then "Refund all gear and tomes? Your heroes stay selected."
                else "Discard all unsaved changes to your lineup, gear and presets?"
            V.text(block,"Question",copy,w*.1,area*.12,w*.8,area*.76,v.body+6,V.cream,mid,true,true)
            local half=(w-3*g)/2
            button("Cancel","Go back",g,half,function() self:back() end)
            local label=if action=="commit" then "Save & register" elseif action=="reset" then "Refund all" else "Discard"
            button("Confirm",label,2*g+half,half,function()
                if self.ring~=shop or shop.confirm~=action then return end
                shop.confirm=nil
                if action=="reset" then shop.selectSlot("reset") else sendShop(self,action) end
            end,"gold")
        else
            local status=if shop.pending=="commit" then "Saving…" elseif shop.pending=="open" then "Opening loadout…" else "Updating…"
            V.text(bar,"Status",status,0,0,w,barH,v.body,V.cream,mid,true)
        end
        return
    end
    if shop.locked or not shop.snapshot then
        button("Close","Close",g,88,function() self:back() end)
        V.text(bar,"Status",shop.locked and "Tournament roster locked" or "Loadout unavailable",98,0,w-104,barH,v.body,V.cream,mid,true)
        return
    end
    local team=shop.snapshot.teams[shop.snapshot.side]
    local full=#team.heroes==3
    local unit=(w-5*g)/10
    button("Back","Back",g,unit*1.6,function() self:back() end)
    if self.mode==4 then
        button("TowerUpgrade","Upgrade · "..C.kits[self.kit],2*g+unit*1.6,unit*2.5,function()
            shop.confirm="tower"
            self:drawShop()
        end,"teal")
        button("TowerStats","Defender stats",3*g+unit*4.1,unit*2.2,function()
            self.slot=shop.selectSlot("slot")
            self.team={}
            for index,hero in team.heroes do self.team[index]=hero.code end
            if not self.team[self.slot] then return end
            shop.confirm="defender"
            self:drawShop()
        end)
    else
        button("Lead","Set lead",2*g+unit*1.6,unit*2.2,function()
            if self.ring==shop and not shop.pending then shop.selectSlot("lead") end
        end,"teal")
        button("Reset","Refund gear",3*g+unit*3.8,unit*2.5,full and function() self:shopAction("reset") end or nil)
    end
    local title=if not full then "Pick 3 heroes" elseif self.mode==5 then "Save & register" else "Save loadout"
    button("Submit",title,4*g+unit*6.3,unit*3.7,full and function() self:shopAction("commit") end or nil,full and "gold" or nil)
end

function Editor:openShop()
    local shop={}
    self.ring=shop
    self.kit=self.ctx.state.kits[self.mode] or 1
    self.pending=false
    self.current=V.box(self.gui,"RingLoadout",0,0,1,1,V.ink)
    self.current.Size=UDim2.fromScale(1,1)
    shop.body=V.box(self.current,"Editor",0,0,1,1)
    shop.body.ClipsDescendants=true
    self.dim.Enabled,self.gui.Enabled=true,true
    sendShop(self)
end

function Editor:updateShop(op,p)
    local shop=self.ring
    if op=="error" then
        shop.pending=nil
        if not shop.snapshot then self.ring=nil self.ctx.back() else self:drawShop() end
        return
    end
    if op~="shop" or p.mode~=self.mode then return end
    local pending=shop.pending
    shop.pending=nil
    shop.revision=p.revision or shop.revision
    if p.closed or not (p.snapshot or shop.snapshot) then
        self.ring=nil
        self.ctx.back()
    else
        if p.snapshot then
            local snapshot=p.snapshot
            shop.locked=p.locked==true
            snapshot.arenaShop=true
            snapshot.arenaTower=self.mode==4
            if snapshot.arenaTower then snapshot.quick=nil end
            if shop.locked then
                snapshot.teams[snapshot.side].ready=true
                snapshot.quick=nil
            end
            shop.snapshot=snapshot
            if pending and pending~="open" and pending~="changeFaction" and not p.error then shop.dirty=true end
            local ok,why=pcall(function()
                if not shop.render then
                    shop.render,shop.selectSlot=require(script.Parent.DuelDraft)(shop.body,function(...)
                        if self.ring==shop then self:shopAction(...) end
                    end)
                end
                shop.render(snapshot)
            end)
            if not ok then
                warn("Arena loadout",why)
                self.ctx.gui:SetAttribute("ArenaError",tostring(why))
                self.ctx.back()
                self.ctx.toast("The loadout could not open. Please try again.")
                return
            end
        end
        self:drawShop()
    end
    if p.error and p.error~="" and not p.closed then self.ctx.toast(p.error) end
end

function Editor:draw()
    if self.ring then self:drawShop() return end
    if not self.page then return end
    local size=self.gui.AbsoluteSize
    if size.X<180 or size.Y<150 then return end
    if self.list then self.scroll=self.list.CanvasPosition.Y self.list=nil end
    local short=size.Y<440
    local margin=0
    local w,h=math.floor(size.X),math.floor(size.Y)
    local top=(size.Y-h)/2
    if self.reserved then
        top=if short then 67 else math.max(82,top)
        h=math.floor(math.min(h,size.Y-top-margin))
    end
    local old=self.current
    local root=V.box(self.gui,"Roster",(size.X-w)/2,top,w,h)
    root.ClipsDescendants=true
    self.current=root
    local v=V.new(self,root,w,h)
    v.portrait=false
    v.headH=if self.reserved then 0 else math.clamp(h*.15,48,94)
    v:scene(if self.mode==5 then 2 else self.mode)
    if self.params.kind=="campaign" then
        campaignRoster(self,v,w,h)
        if old then old:Destroy() end
        return
    end
    local d,g,t=v.pad,v.gap,v.tap
    if self.reserved then d=math.min(9,d) end
    local training=self.page=="training"
    local title=if self.simple then "SMASH PVP LINEUP" elseif training then
        (if self.mode==2 then (if self.params.fromPlaySmash then "SMASH PRACTICE" else "SMASH TRAINING") elseif self.mode==3 then "SLAYER TRAINING" else "DUEL TRAINING")
        else "LOADOUT"
    local tag=if self.simple then "THREE OWNED HEROES • RANKED" elseif training then
        (if self.mode==2 then RingStage.names[self.params.stage].."  /  ALL HEROES • NO XP"
            else "ALL HEROES AVAILABLE  ·  NO XP")
        elseif self.mode==5 then "TOURNAMENT   ·   LOCK YOUR TEAM"
        elseif self.advanced then C.modes[self.mode].."   ·   PvP"
        else C.modes[self.mode].."   ·   "..C.tiers[self.params.tier].." "..self.params.stage
    if not self.reserved then v:head(string.upper(tag),title,"‹  Back",self.ctx.back) end
    local foot=h-t-d
    local teamH=math.clamp(math.floor(h*.17),44,94)
    local ty=if self.reserved then d else v.headH
    if foot-ty-teamH-2*g<50 then teamH=math.max(44,foot-ty-2*g-49) end
    local content=ty+teamH+g
    local wh=w-2*d
    teamStrip(self,v,d,ty,wh,teamH)
    local wardrobe=training and self.mode==2 and self.team[1]=="Vesp"
    local compactWardrobe=wardrobe and foot-content < 2*t+2*g
    local function chooseVariant(value)
        if not self.pending then self.vesperVariant=value self:draw() end
    end
    if wardrobe and not compactWardrobe then
        -- Two explicit alternatives in the normal layout. The selected gold
        -- button shows the temporary appearance, never an ownership change.
        local bw=math.floor((wh-g)/2)
        v:button(root,"VariantOriginal","Original",d,content,bw,t,
            function() chooseVariant("original") end,self.vesperVariant=="original" and "gold" or nil)
        v:button(root,"VariantSmash","Smash Edition",d+bw+g,content,wh-bw-g,t,
            function() chooseVariant("smash") end,self.vesperVariant=="smash" and "gold" or nil)
        content+=t+g
    end
    local draw=if self.tab=="Gear" then gear elseif self.tab=="Stats" then stats else roster
    draw(self,v,d,content,wh,math.max(32,foot-content-g))
    local tabs=if self.advanced then {"Heroes","Stats","Gear"} elseif compactWardrobe then {"Heroes","Stats","Variant"} else {"Heroes","Stats"}
    local action=if self.simple then "Find rival" elseif training then (if self.params.fromPlaySmash then "Practice" else "Train") elseif self.mode==5 then "Lock & register"
        elseif self.advanced then "Save lineup" else "Start fight"
    local buttonW=math.min(324,math.floor(wh*(if #tabs==3 then .35 else .41)))
    local bw=math.min(170,math.floor((wh-buttonW-g*#tabs)/#tabs))
    for i,tab in tabs do
        if tab=="Variant" then
            local label=if self.vesperVariant=="smash" then "Smash Ed. ↔" else "Original ↔"
            v:button(root,"VariantToggle",label,d+(i-1)*(bw+g),foot,bw,t,
                function() chooseVariant(if self.vesperVariant=="smash" then "original" else "smash") end,"gold")
        else
            v:button(root,"Tab"..tab,tab,d+(i-1)*(bw+g),foot,bw,t,function()
                self.tab=tab
                if self.reserved then self.ctx.dismiss() else self:draw() end
            end,self.tab==tab and "teal" or nil)
        end
    end
    v:button(root,"Submit",self.pending and "Please wait…" or action,w-d-buttonW,foot,buttonW,t,
        function() self:submit() end,"fight")
    if old then old:Destroy() end
end
function Editor:show(page,p)
    self.params=p or {}
    self.page=page
    self.mode=self.params.mode or 1
    self.simple=page=="loadout" and self.params.kind=="pvp" and self.mode==2
    if page=="loadout" and not self.simple and (self.params.kind=="pvp" or self.params.kind=="cup") then
        self:openShop()
        return
    end
    self.only=not self.simple and (page=="training" or (self.params.kind~="campaign" and (self.mode==2 or self.mode==3)))
    self.advanced=not self.simple and page~="training" and self.params.kind~="campaign"
    local s=self.ctx.state
    self.slot,self.kit,self.tab,self.scroll=1,s.kits[self.mode] or 1,"Heroes",0
    if self.simple then
        self.team=ownedTeam(self,s)
        if not self.team then
            self.ctx.toast("Your owned heroes are not ready. Try again when your profile loads.")
            self.ctx.go("mode",{mode=2})
            return
        end
    elseif page=="training" then
        local code=self.params.code or s.avatar
        if not table.find(C.order,code) then code=C.order[1] end
        self.team={code}
        self.vesperVariant=if self.mode==2 and code=="Vesp" and self.params.vesperVariant=="smash" then "smash" else "original"
    elseif self.advanced then self.team=table.clone(s.teams[self.mode])
    else self.team=table.clone(s.campaignTeams[self.mode]) end
    self.pending,self.reserved=false,false
    self.dim.Enabled,self.gui.Enabled=true,true
    self:draw()
end
function Editor:update(op,p)
    if self.ring then self:updateShop(op,p) return end
    if not self.page then return end
    if op=="teamSaved" and self.pending and p.mode==self.mode then
        if self.mode==5 then
            self.ctx.go("cup")
            self.ctx.send("register",{revision=p.revision})
        else self.ctx.go("mode",{mode=self.mode}) end
    elseif op=="error" then
        self.pending=false
        self:draw()
    elseif op=="state" and not self.pending then self:draw() end
end
function Editor:hide()
    local shop=self.ring
    self.ring=nil
    if shop and shop.revision and shop.pending~="close" and shop.pending~="commit" then
        self.ctx.send("shop",{mode=self.mode,revision=shop.revision,command={op="close"}})
    end
    V.clearScene(self)
    self.page,self.list=nil,nil
    self.pending=false
    self.dim.Enabled,self.gui.Enabled=false,false
    if self.current then self.current:Destroy() self.current=nil end
end
function Editor:destroy()
    self:hide()
    self.resize:Disconnect()
    self.dim:Destroy()
    self.gui:Destroy()
end
return Editor
