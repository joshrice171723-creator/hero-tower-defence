local Feedback=require(script.Parent.Feedback)
local Prices=require(script.Parent.ShopPrices)
-- A single lobby-only surface. No ownership is inferred from button clicks.
local S=game:GetService("ReplicatedStorage").Shared
local Run=game:GetService("RunService")
local T=require(S.HeroTiers)
local C=require(S.Catalog)
local D=require(S.Selection)
local U=require(script.Parent.FrostUI)
local Offer={}
local px,rgb=UDim2.fromOffset,Color3.fromRGB
local navy,steel,green=U.ink,rgb(56,78,113),rgb(108,238,170)
local paper,ice=rgb(245,251,255),rgb(207,230,249)
local function text(parent,title,x,y,w,h,size,color)
    return U.textAt(parent,title,x,y,w,h,size,color,Enum.Font.GothamBold,"left")
end
local function action(parent,title,x,y,w,h,color,fn)
    local b=U.button(parent,title,x,y,w,h,fn,color,navy,17)
    b.Caption.Font=Enum.Font.GothamBold
    b.UIStroke.Transparency=.82
    return b
end

function Offer.mount(layer,W,H,narrow,portrait,summary,explain,send,refresh,dismiss)
    local w=narrow and math.min(W-24,490) or 380
    local x=narrow and (W-w)/2 or 16
    local bottom=H-(narrow and 82 or 16)
    local card=U.panel(layer,"HeroOffer",x,bottom-184,w,184,paper,navy)
    U.shade(card,paper,ice,75)
    card.Visible=false
    local self={root=card}
    local passId
    local face=U.round(U.rect(card,"Crest",12,12,108,104,navy),14)
    local frame=U.stroke(face,U.sun,2)
    local aura=U.round(U.rect(face,"Halo",8,6,92,92,U.dark),46)
    U.stroke(aura,ice,1).Transparency=.5
    local tierText=text(card,"",134,11,w-180,21,14,steel)
    local title=text(card,"",134,32,w-186,29,23,navy)
    local state=text(card,"",134,63,w-148,23,16,navy)
    local line=text(card,"",134,88,w-148,22,15,steel)
    local hero,photo,epoch,mode,since,book,stats
    local function reset() mode=nil since=nil end
    function self.close()
        if mode then reset() refresh() else dismiss() end
    end
    action(card,"×",w-48,4,44,44,ice,self.close)
    local details=U.rect(card,"SkillDetails",12,120,w-24,106)
    local info=action(details,"",0,0,w-24,44,ice,function() if hero then explain(hero) end end)
    local skill=action(details,"",0,49,w-24,54,paper,function()
        if #book>0 then self.index=self.index%#book+1 end
        refresh()
    end)
    skill.Caption.TextWrapped=true
    function self.activate()
        if not (card.Visible or self.embedded) or not hero then return end
        if self.intent=="preview" then
            Feedback.cue("purchase_preview")
            mode="confirm"
            refresh()
        elseif self.intent=="choose" then
            local pad=D.showcase[hero]
            send("move",pad.x,pad.y)
        elseif self.intent=="stats" then explain(hero) end
    end
    local primary=action(card,"",120,124,w-132,48,green,self.activate)
    local skills=action(card,"Skills",12,124,100,48,ice,function()
        if not card.Visible then return end
        mode=mode~="skills" and "skills" or nil
        self.index=1
        refresh()
    end)
    -- Confirm is deliberately separated from the first tap.
    function self.confirm()
        if not (card.Visible or self.embedded) or mode~="confirm" or self.intent~="preview" then return end
        Feedback.cue("confirm")
        mode,since="pending",os.clock()
        if Run:IsStudio() then
            send("previewUnlock",hero,T.byCode[hero],epoch)
        elseif passId and Prices.read(passId,false) then
            local id=passId
            local ok=pcall(function()
                game:GetService("MarketplaceService"):PromptGamePassPurchase(game:GetService("Players").LocalPlayer,id)
            end)
            if not ok and id==passId then mode="retry" end
        end
        refresh()
    end
    local yes=action(card,"Confirm",12,124,100,48,green,self.confirm)
    local no=action(card,"Cancel",120,124,w-132,48,ice,self.close)

    function self.update(code,seat,s,embedded)
        local q=s.queue or {}
        if code~=hero or epoch~=q.epoch or self.embedded~=embedded then
            self.embedded=embedded
            reset()
            if photo then photo:Destroy() photo=nil end
            hero,epoch=code,q.epoch
            if hero then
                local d=C.units[hero]
                local accent=seat.pen==1 and U.sun or U.moon
                frame.Color=accent
                aura.BackgroundColor3=seat.pen==1 and rgb(119,73,41) or rgb(80,67,151)
                if not embedded then photo=portrait(face,hero,d.team,4,2,100) end
                title.Text=d.name
                local detail,values,_,list=summary(d)
                stats,book=detail,list
                info.Caption.Text=stats.."\n"..values.."   ›"
                info.Caption.TextWrapped=true
            end
        end
        card.Visible=hero~=nil and not embedded
        self.confirming=false
        if not hero then self.intent=nil return end
        local rights,tier=q.collection,T.byCode[hero]
        local selected=not seat.selecting and seat.code==hero
        local open=T.available(hero,rights,s.mode=="Enemy")
        local preview=Run:IsStudio() and rights and rights.test==true and s.phase=="lobby"
            and s.mode=="Regular" and seat.selecting and seat.choice~=nil and seat.pen==seat.t
            and T.team[hero]==seat.pen and not q.parked and q.position==0 and not s.preparation
        local pass=tier=="Pass"
        local faction=if T.team[hero]==1 then "Light" else "Dark"
        local price=preview and (pass and "250 Robux" or "100 Robux") or "Price unavailable"
        local name=pass and "Battle Pass" or tier
        passId=nil
        if not Run:IsStudio() and rights and s.phase=="lobby" and s.mode=="Regular" and seat.selecting
            and ((embedded and s.hub) or (seat.pen==seat.t and T.team[hero]==seat.pen)) and not q.parked and q.position==0 and not s.preparation then
            passId=if pass then rights.passIds and rights.passIds[T.team[hero]] else rights.legendaryIds and rights.legendaryIds[hero]
        end
        if passId then
            local current=Prices.read(passId,false)
            if current then price=current else passId=nil end
        end
        local offer=not open and tier~="Free" and (preview or passId~=nil)
        if mode=="pending" and os.clock()-since>2 then mode="retry" end
        if not offer and mode~="skills" then reset() end
        local asking=mode=="confirm" or mode=="pending"
        local expanded=mode=="skills"
        self.confirming=asking
        self.pending,self.retry=mode=="pending",mode=="retry"
        local h=expanded and 292 or 184
        card.Position,card.Size=px(x,bottom-h),px(w,h)
        details.Visible=expanded
        if expanded then
            local o=book[self.index]
            skill.Caption.Text=o and (o.name.."   "..self.index.."/"..#book.."  ›\n"..(o.desc or o.target or "")) or stats
        end
        skills.Caption.Text=expanded and "Back" or "Skills"
        skills.Visible,primary.Visible=not asking,not asking
        skills.Position,primary.Position=px(12,h-60),px(120,h-60)
        yes.Visible,no.Visible=asking,asking
        yes.Caption.Text=mode=="pending" and "Checking…" or "Confirm"
        self.intent=offer and "preview" or open and not selected and "choose" or "stats"
        tierText.Text=string.upper(name).."   /   "..(selected and "SELECTED" or open and
            (tier=="Free" and "OPEN" or rights.test and "STUDIO" or "OWNED") or "LOCKED")
        primary.BackgroundColor3=self.intent=="stats" and ice or green
        primary.Caption.Text=offer and (pass and "Buy "..faction.." Pass" or "Unlock hero") or self.intent=="choose" and "Select hero" or "Hero stats"
        if offer and passId then
            tierText.Text=pass and faction.." PASS" or "LEGENDARY"
            state.Text=pass and "10 "..faction.." heroes" or "One permanent hero"
            line.Text=price.." · Permanent"
        elseif asking then
            tierText.Text="STUDIO PREVIEW"
            state.Text=(pass and "10 "..faction.." heroes" or "Single hero").." · "..price
            line.Text="0 Robux charged · Session only"
        elseif offer then
            state.Text=price.."  ·  Studio preview"
            line.Text=mode=="retry" and "No unlock received · Retry" or pass and "10 "..faction.." heroes" or "One hero only"
        else
            state.Text=selected and "Your hero" or not open and (s.mode=="Enemy" and "Free heroes only" or "Unlock unavailable")
                or tier~="Free" and rights.test and "Unlocked this session" or "Lv 1  ·  Select hero"
            line.Text=stats:gsub("Primary: ",""):gsub("  %[%?%]","")
        end
    end
    return self
end
return Offer
