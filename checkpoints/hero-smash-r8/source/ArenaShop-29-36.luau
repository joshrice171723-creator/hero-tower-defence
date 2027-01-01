-- Hero Wars Arena • Dueling Ring collection and full-height lobby preview.
-- One authoritative server state supplies ownership. Checkout has no path to
-- local grants. A new server snapshot is required before Equip is enabled.
local S=script.Parent
local Shared=game:GetService("ReplicatedStorage").Shared
local C=require(Shared.ArenaConfig)
local Tiers=require(Shared.HeroTiers)
local V=require(S.ArenaPanels)
local movesFor=require(Shared.ArenaMoves)
local Icons=require(S.Icons)
local Run=game:GetService("RunService")
local Layout=require(S.ArenaShopLayout)
local Avatars=require(S.ArenaAvatar)
local Prices=require(S.CelestialPrices)
local Input=game:GetService("UserInputService")
local O,rgb,center=UDim2.fromOffset,Color3.fromRGB,Enum.TextXAlignment.Center
local white=Color3.new(1,1,1)
local Shop={}
Shop.__index=Shop

local function passFor(code)
    local tier=Tiers.byCode[code]
    if code=="Vesp" then return "Vesp","Vesper" end
    if tier=="Legendary" then return code,C.names[code] end
    if tier=="Pass" then
        local side=Tiers.team[code]
        return side,if side==1 then "Light Pass" else "Dark Pass"
    end
    return nil,nil
end

local cream,amber,edge=rgb(255,247,222),rgb(255,211,109),rgb(104,120,169)
local panel,night,lavender=rgb(19,26,64),rgb(9,12,40),rgb(193,202,237)
local tiers={"Free","Pass","Legendary","Celestial"}
local captions={Free="Base",Pass="Battle Pass",Legendary="Legendary",Celestial="Celestial"}
local function words(p,n,t,x,y,w,h,sz,col,align)
    local o=V.text(p,n,t,x,y,w,h,sz,col or cream,align or center)
    o.Font=Enum.Font.Garamond
    o.TextStrokeColor3=rgb(3,3,17)
    o.TextStrokeTransparency=.26
    return o
end
local function rim(obj,selected,weight)
    local stroke=V.stroke(obj,white,weight or 1.5)
    local g=V.grad(stroke,white,white,66)
    g.Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,if selected then rgb(255,166,47) else rgb(222,229,255)),
        ColorSequenceKeypoint.new(.39,if selected then rgb(255,252,184) else rgb(89,105,163)),
        ColorSequenceKeypoint.new(.67,if selected then rgb(255,153,26) else rgb(206,217,248)),
        ColorSequenceKeypoint.new(1,if selected then rgb(255,243,164) else rgb(94,99,146))
    })
    return stroke
end
local function section(host,n,x,y,w)
    local bar=V.box(host,n,x,y,w,1,white)
    V.grad(bar,edge,edge,0).Transparency=NumberSequence.new({
        NumberSequenceKeypoint.new(0,.9),NumberSequenceKeypoint.new(.2,.02),
        NumberSequenceKeypoint.new(.8,.02),NumberSequenceKeypoint.new(1,.9)})
end
local function diamond(p,x,y,d)
    local gem=V.box(p,"CelestialGem",x-d*.5,y-d*.5,d,d,white,1)
    gem.Rotation=45
    V.grad(gem,white,white,-45).Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0,rgb(255,88,75)),
        ColorSequenceKeypoint.new(.5,rgb(255,253,202)),
        ColorSequenceKeypoint.new(1,rgb(255,178,35))})
end
local function header(self,v,g)
    local x,y,w,h=g.left,g.cap,g.wide,g.head
    local s=self.ctx.state
    local closeW=math.max(44,math.round(h*.86))
    local sideW=math.clamp(math.floor(w*.090),if g.tall then 44 else 54,134)
    local sides=sideW*2+4
    local bundleW=math.clamp(math.round(w*.163),if g.tall then 74 else 108,248)
    local bundleX=x+w-closeW-g.gap-bundleW
    local sx=math.min(bundleX-g.gap-sides,math.round(g.w*.42-sides*.5))
    local titleW=sx-x-g.gap
    local title=words(v.root,"Title","HERO SHOP",x+g.gap,y,titleW-g.gap,h,h*.71,white,Enum.TextXAlignment.Left)
    title.FontFace=Font.new(Font.fromEnum(Enum.Font.Garamond).Family,Enum.FontWeight.Bold)
    V.grad(title,rgb(255,254,208),rgb(255,178,46))
    for side,name in {"Light","Dark"} do
        local on=self.side==side
        local b=v:hit(v.root,name,sx+(side-1)*(sideW+4),y,sideW,h,function()
            if self.side==side then return end
            self.side=side
            self:selectTier(self.tier)
        end)
        local inside=math.round(h*.12)
        local tint=V.box(b,"Faction",0,inside,sideW,h-inside*2,white,math.round(h*.4))
        V.grad(tint,if on then (side==1 and rgb(111,75,31) or rgb(78,42,130)) else panel,night)
        rim(tint,on,if on then 1.9 else 1)
        local text=words(b,"FactionName",name,3,1,sideW-6,h-2,h*.48,if on then amber else lavender)
        if on then text.TextStrokeTransparency=.05 end
    end
    local banner=v:hit(v.root,"FullPackage",bundleX,y,bundleW,h,function() self:package() end)
    local bh=math.floor(h*.83)
    local bannerFace=V.box(banner,"PassRibbon",0,(h-bh)/2,bundleW,bh,white,math.floor(bh*.22))
    V.grad(bannerFace,rgb(98,46,161),rgb(42,19,83))
    rim(bannerFace,true,1.6)
    local offset=if bundleW>=146 then math.round(bh*.65) else 4
    if offset>4 then diamond(bannerFace,offset*.6,bh*.50,bh*.27) end
    local full=V.text(bannerFace,"Title",if bundleW<105 then "Full\nPackage" else "Full Package",offset,0,bundleW-offset-3,bh,math.clamp(h*.32,11,22),cream,center,true,true)
    if bundleX-(sx+sides)>=64 then
        local start=sx+sides+g.gap
        local endX=bundleX-g.gap
        local count=0
        for _,id in C.order do if s.owned[id] then count+=1 end end
        local line=if endX-start<150 then "Lv. "..s.level else "Lv. "..s.level.."   ·   "..count.." / "..#C.order.." heroes"
        words(v.root,"Collection",line,start,y,endX-start,h,h*.43,cream,center)
    end
    local b=v:hit(v.root,"Close",x+w-closeW,y,closeW,h,self.ctx.back)
    local d=math.round(math.min(h*.72,closeW*.88))
    local bg=V.box(b,"Frame",(closeW-d)/2,(h-d)/2,d,d,white,5)
    V.grad(bg,panel,night)
    rim(bg,true,1.5)
    V.text(b,"X","×",0,-1,closeW,h,h*.62,amber,center,true)
    section(v.root,"HeaderRule",x,y+h,w)
end

local function tierBar(self,v,g)
    local x,y,w,h=g.x,g.ry,g.rw,g.tabs
    local cw=w/4
    for i,id in tiers do
        local on=self.tier==id
        local b=v:hit(v.root,"Tier_"..id,x+(i-1)*cw,y,cw,h,function()
            if self.tier~=id then self:selectTier(id) end
        end)
        if on then
            local active=V.box(b,"Current",2,1,cw-4,h-2,white,4)
            V.grad(active,rgb(51,40,103),night)
            if not Layout.sprite(b,"Underline",2,h-math.max(6,h*.22),cw-4,math.max(6,h*.22)) then
                V.box(b,"Gold",4,h-3,cw-8,2,amber)
            end
        elseif i>1 then
            V.box(b,"Rule",0,h*.2,1,h*.6,edge)
        end
        local icon=if cw>=112 then math.min(h*.72,cw*.23) else 0
        local left=if icon>0 then icon+cw*.060 else 2
        if icon>0 then
            if i==4 then diamond(b,cw*.053+icon*.5,h*.45,icon*.48)
            else Layout.sprite(b,id,cw*.04,h*.45-icon*.39,icon,icon*.78) end
        end
        local label=words(b,"TierName",captions[id],left,0,cw-left-3,h*.91,h*.55,if on then amber else cream)
        if cw<112 then
            label.Font=Enum.Font.GothamBold
            if cw<81 and i==2 then label.Text="Battle\nPass" label.TextWrapped=true end
            label:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=math.clamp(math.floor(cw*.162),10,15)
        end
    end
end

-- The same unmodified level-10 readout as the Dueling Ring's Base column.
-- No pass changes the values and no weapon or inventory is configured here.
local metrics={
    {"Health","health","%g"},{"Mana","mana","%g"},{"Attack","attack","%g"},{"Armor","armor","%.1f"},
    {"Strength","str","%g"},{"Agility","agi","%g"},{"Intelligence","int","%g"},
    {"Left range","low"},{"Left tap","leftAvg","%.2f"},{"Right tap","rightAvg","%.2f"},
    {"Full left","fullLeft","%.2f"},{"Full right","fullRight","%.2f"},{"Tome power","spellBonus","%+g"},
    {"Left interval","leftPeriod","%.3fs"},{"Right interval","rightPeriod","%.3fs"},
    {"Left charge","leftHold","%.3fs"},{"Right charge","rightHold","%.3fs"},
    {"Attacks / s","rate","%.2f"},{"Left DPS","dps","%.1f"},{"Attack speed","attackSpeed","%+.0f%%"},
    {"Secondary attack","secondaryDamage","%+g"},{"Crit chance","critChance","%g%%"},{"Crit power","critMultiplier","%g×"},
    {"Ring / Slayer crit","otherCritChance","%g%%"},{"Ring / Slayer power","otherCritMultiplier","%g×"},
    {"Dodge","dodgeChance","%g%%"},{"AGI bonus","agiChance","+%g%%"},
    {"3D defense","armorPercent","%.2f%%"},{"Ring defense","ringGuard","%.2f%%"},
    {"Run speed","speed","%.1f studs/s"},{"Leech / hit","drain","%.1f HP"},
    {"Tag HP / s","regen","%.2f"},{"Mana / s","manaRegen","%.2f"}
}
local function valueFor(code,row,key,pattern)
    if key=="low" then return string.format("%g–%g",row.low,row.high) end
    if key=="attack" then return tostring(C.preset[code][2]) end
    if row[key]==nil or (key=="critMultiplier" and row.critChance<=0)
        or (key=="otherCritMultiplier" and row.otherCritChance<=0) then return "—" end
    return string.format(pattern,row[key])
end
local function showStats(self,v,g,code)
    local w,h=g.sw,g.ph
    local thin=w<199
    local pad=math.clamp(math.round(w*.044),4,14)
    local pane=V.box(v.root,"HeroStats",g.sx,g.y,w,h,white,10)
    self.statPanel=pane
    rim(pane,false,1.35)
    V.grad(pane,rgb(23,27,66),rgb(6,9,37),77)
    local head=math.clamp(math.floor(h*.091),26,52)
    local band=V.box(pane,"Crest",1,1,w-2,head,white,9)
    V.grad(band,rgb(55,43,106),rgb(21,20,59))
    words(pane,"StatTitle","Base stats",pad,0,w*.66-pad,head,head*.66,amber,Enum.TextXAlignment.Left)
    V.text(pane,"BaseLevel","Lv. 10",w*.64,0,w*.36-pad,head,math.clamp(head*.39,10,16),cream,Enum.TextXAlignment.Right)
    section(pane,"Rule",2,head,w-4)
    local info=Layout.stats[code]
    local rh=math.clamp(math.round(h*.06),if thin then 21 else 24,34)
    local tail=math.clamp(math.round(h*.05),18,29)
    local list=V.scroll(pane,"StatList",2,head+3,w-4,h-head-tail-5,0)
    list.Active=true
    list.ScrollBarThickness=if thin then 4 else 6
    list.ScrollBarImageColor3=amber
    local split=code=="E00D" or code=="O00D"
    local n=0
    for _,item in metrics do
        local text,key,fmt=table.unpack(item)
        if not split and (key=="otherCritChance" or key=="otherCritMultiplier") then continue end
        if split and key=="critChance" then text="Tag crit" end
        if split and key=="critMultiplier" then text="Tag crit power" end
        local value=valueFor(code,info,key,fmt)
        local line=V.box(list,"Stat_"..key,0,n*rh,w-9,rh,if n%2==0 then rgb(40,48,92) else night,0,if n%2==0 then .55 else .44)
        local tone=if n==0 then rgb(255,139,128) elseif n==1 then rgb(130,214,255) elseif n<4 then amber else lavender
        local indent=pad+2
        local valW=math.floor((w-11-pad)*.37)
        local font=math.clamp(math.floor(rh*.58),11,19)
        if n<4 then V.box(line,"Gem",1,3,2,rh-6,tone,1) end
        local keyLabel=V.text(line,"Label",text,indent,0,w-10-indent-pad-valW,rh,font,tone,nil,nil,true)
        if thin then keyLabel:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize=9 end
        V.text(line,"Value",value,w-9-pad-valW,0,valW,rh,font,cream,Enum.TextXAlignment.Right,true)
        n+=1
    end
    list.CanvasSize=O(0,n*rh)
    local note=V.text(pane,"ScrollHint","More stats  ↓",4,h-tail-1,w-8,tail,math.clamp(tail*.6,10,14),amber,center)
    list:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
        note.Text=if list.CanvasPosition.Y+list.AbsoluteSize.Y+4>=n*rh then "↑  Back to top" else "More stats  ↓"
    end)
    local jump=v:hit(pane,"ScrollStats",0,h-tail-2,w,tail+2,function()
        local y=list.CanvasPosition.Y
        local max=math.max(0,n*rh-list.AbsoluteSize.Y)
        list.CanvasPosition=Vector2.new(0,if y>=max-4 then 0 else math.min(max,y+list.AbsoluteSize.Y-rh))
    end)
end


-- One anchored explanation at a time, with a real touch target for closing it.
-- Ability descriptions come from the same catalogue as the Campaign picker.
function Shop:dismiss()
    if self.tip then
        self.tip:Destroy()
        self.tip,self.selectedTip,self.offer=nil,nil,nil
    end
end
local function skillArt(parent,skill,size)
    local host=V.box(parent,"Icon",0,0,size,size,night,7)
    host.ClipsDescendants=true
    local ok=pcall(Icons.draw,host,"skill",skill.id,0,0,size,size)
    if not ok then
        V.text(host,"Glyph",string.sub(skill.label,1,1),0,0,size,size,size*.64,amber,center,true)
    end
    return host
end
local function skillInfo(spec)
    if spec.innate then return "Innate  ·  Always active" end
    if spec.passive then return "Passive  ·  Always active" end
    local cd=if (spec.cd or 0)>0 then tostring(spec.cd).."s cooldown" else "No cooldown"
    return cd.."   ·   "..tostring(spec.fee or 0).." MP in PvP"
end
function Shop:explain(key,entries)
    local v,g=self.view,self.geometry
    local closing=self.selectedTip==key
    self:dismiss()
    if closing or not v then return end
    self.selectedTip=key
    local solo=#entries==1
    local w=math.min(g.w-2*g.left,math.clamp(math.floor(g.w*.42),315,520))
    local piece=math.clamp(math.round(g.h*.18),105,135)
    local h=math.min(g.ph-4,math.max(128,46+piece*#entries))
    if h<120 then h=math.min(g.h-8,145) end
    local x=math.min(g.sx,g.w-w-g.left)
    local y=math.max(2,g.y+g.ph-h-2)
    local tip=V.box(v.root,"AbilityTooltip",x,y,w,h,white,12)
    self.tip=tip
    tip.Active=true
    tip.ZIndex=22
    V.grad(tip,rgb(37,36,89),rgb(7,11,34))
    rim(tip,true,2)
    local head=if solo then entries[1].label else "Innate abilities"
    words(tip,"Heading",head,12,0,w-68,43,29,amber,Enum.TextXAlignment.Left)
    local close=v:hit(tip,"CloseTip",w-46,0,46,44,function() self:dismiss() end)
    V.text(close,"Close","×",0,0,46,43,26,cream,center,true)
    section(tip,"GoldRule",6,42,w-12)
    local list=V.scroll(tip,"Descriptions",5,44,w-9,h-48,#entries*piece)
    list.ScrollBarImageColor3=amber
    for i,skill in entries do
        local row=V.box(list,"Description"..i,2,(i-1)*piece,w-22,piece)
        local icon=skillArt(row,skill,46)
        icon.Position=O(5,8)
        rim(icon,true,1)
        local tx=61
        local infoH=solo and 0 or 25
        if not solo then
            V.text(row,"Name",skill.label,tx,1,w-tx-23,24,16,cream,nil,true)
        end
        V.text(row,"Timing",skillInfo(skill),tx,infoH+3,w-tx-23,21,14,V.cyan)
        local description=skill.desc or skill.campaign or skill.simple or ""
        local desc=V.text(row,"Effect",description,tx,infoH+27,w-tx-23,piece-32-infoH,if solo then 18 else 16,cream,nil,false,true)
        desc.TextYAlignment=Enum.TextYAlignment.Top
        if i<#entries then section(row,"Line",4,piece-2,w-25) end
    end
end

local function abilities(self,v,g,code,outer,y,height)
    local skills=movesFor(1,code)
    local innate=Layout.innates[code]
    local w=g.pw
    local small=height<88
    local headH=if small then 21 else 30
    local strip=V.box(outer,"Abilities",0,y,w,height,night,8)
    local color=V.box(strip,"Heading",0,0,w,headH,white,4)
    V.grad(color,rgb(95,53,175),rgb(36,25,83))
    local headW=if innate then w*.55 else w
    V.text(strip,"Title","Abilities",3,0,headW-5,headH,if small then 12 else 16,cream,center,true)
    if innate then
        local more=v:hit(strip,"Innate",headW,0,w-headW,headH,function() self:explain("Innate",innate) end)
        V.box(more,"Split",0,3,1,headH-6,lavender)
        V.text(more,"Inspect","Innate  ›",2,0,w-headW-4,headH,if small then 11 else 15,amber,center,true)
    end
    local space=math.round(w*.012)
    local cw=w/4
    local ch=height-headH
    local nameH=if ch<60 then 13 else 20
    for i,skill in skills do
        local b=v:hit(strip,"Ability_"..i,(i-1)*cw,headH,cw,ch,function()
            self:explain(i,{skill})
        end)
        local d=math.clamp(math.floor(math.min(cw-2*space-4,ch-nameH-6)),22,68)
        local icon=skillArt(b,skill,d)
        icon.Position=O((cw-d)*.5,3)
        local line=V.stroke(icon,if skill.passive then rgb(197,158,255) else amber,1.4)
        V.hover(b,line,V.cyan)
        local short=if cw<79 then skill.word or skill.label else skill.label
        local caption=V.text(b,"Caption",short,1,d+5,cw-2,nameH,if small then 11 else 15,cream,center)
        caption:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize=8
    end
end


-- The viewer stages a combat fitting on a separate clone. Framing
-- includes carried props, so a full rotation keeps every extremity in view.
local function preview(self,v,g,code)
    local x,y=g.left,g.y
    local width,height=g.pw,g.ph
    local outer=V.box(v.root,"HeroDetails",x,y,width,height,night,11)
    self.detail=outer
    rim(outer,false,1.6)
    local stats=math.clamp(math.round(height*.21),68,119)
    local nameH=math.clamp(math.round(height*.083),22,51)
    local hintH=math.clamp(math.round(height*.05),13,24)
    local inset=math.max(2,math.floor(height*.012))
    local stage=V.box(outer,"Dais",1,1,width-2,height-stats-1,night,10)
    height-=stats
    local pedestal=height-nameH-1
    Layout.chamber(stage,0,nameH,width-2,pedestal,false)
    local plate=V.box(stage,"Nameplate",0,0,width-2,nameH,white,8,.07)
    V.grad(plate,rgb(48,33,98),rgb(18,18,55),11)
    words(plate,"HeroName",C.names[code],4,0,width-10,nameH,nameH*.82,amber)
    section(stage,"NameRule",1,nameH,width-4)
    local floorY=nameH+pedestal*.769
    V.box(stage,"GroundShadow",width*.34,floorY-1,width*.32,math.max(3,height*.026),night,24,.28)
    local viewport=Instance.new("ViewportFrame")
    viewport.Name="HeroViewer"
    viewport.BackgroundTransparency=1
    viewport.Position,viewport.Size=O(inset,nameH),O(width-2*inset,pedestal*.916)
    viewport.Ambient=rgb(174,184,213)
    viewport.LightColor=rgb(255,234,199)
    viewport.LightDirection=Vector3.new(-.42,-.68,.83)
    viewport.Parent=stage
    local loading=V.box(stage,"Fitting",inset,nameH,width-2*inset,pedestal*.84)
    local d=math.floor(math.min(width*.60,pedestal*.57))
    local face=self.ctx.portrait(loading,code,d)
    face.AnchorPoint=Vector2.new(.5,.5)
    face.Position=UDim2.fromScale(.5,.44)
    V.text(loading,"Progress","Loading hero…",0,pedestal*.75,width-2*inset,math.max(14,hintH),
        math.clamp(hintH*.76,11,16),cream,center)
    viewport:GetAttributeChangedSignal("Ready"):Connect(function()
        loading.Visible=not viewport:GetAttribute("Ready")
    end)
    local viewer=Avatars.preview(viewport,code)
    self.viewer=viewer
    -- Pin the projected feet to the platform, independent of outfit width.
    -- A late-arriving detailed model can have a different bounding box.
    local function ground()
        if not viewport.Parent then return end
        local cam=viewport.CurrentCamera
        local figure=viewport:FindFirstChildWhichIsA("Model")
        if not figure or not cam then return end
        local bottom=0
        local half=math.tan(math.rad(cam.FieldOfView*.5))
        for _,p in figure:GetDescendants() do
            if not p:IsA("BasePart") or p.Transparency>=1 then continue end
            local localFrame=cam.CFrame:ToObjectSpace(p.CFrame)
            for i=0,7 do
                local d=Vector3.new(if bit32.btest(i,1) then .5 else -.5,if bit32.btest(i,2) then .5 else -.5,if bit32.btest(i,4) then .5 else -.5)
                local point=localFrame*(p.Size*d)
                if point.Z<-.001 then bottom=math.max(bottom,.5+point.Y/(2*point.Z*half)) end
            end
        end
        local offset=math.clamp(floorY-viewport.AbsoluteSize.Y*bottom,nameH-pedestal*.08,nameH+pedestal*.09)
        viewport.Position=O(inset,math.round(offset))
    end
    viewport.ChildAdded:Connect(function(child)
        if child:IsA("Model") then task.defer(ground) end
    end)
    task.defer(ground)
    V.text(stage,"Hint","Drag to turn",5,height-hintH-1,width-10,hintH,math.max(10,hintH*.75),lavender,center)
    abilities(self,v,g,code,outer,height,stats)
    showStats(self,v,g,code)
    local drag=V.box(stage,"Rotate",0,0,width,height)
    drag.Active=true
    local pointer,x,mouse
    drag.InputBegan:Connect(function(input)
        if pointer then return end
        if input.UserInputType~=Enum.UserInputType.Touch and input.UserInputType~=Enum.UserInputType.MouseButton1 then return end
        mouse=input.UserInputType==Enum.UserInputType.MouseButton1
        pointer,x=input,input.Position.X
    end)
    self.drags=Input.InputChanged:Connect(function(input)
        if not pointer or (input~=pointer and not (mouse and input.UserInputType==Enum.UserInputType.MouseMovement)) then return end
        local nextX=input.Position.X
        viewer.turn((x-nextX)*math.pi*1.45/width)
        x=nextX
    end)
    self.release=Input.InputEnded:Connect(function(input)
        if input==pointer then pointer=nil end
    end)
end


-- Only the ten portraits in the visible tier are mounted. Changing a hero
-- leaves those images in place and replaces the single 3D view.
local function portrait(self,v,host,code,x,y,w,h)
    local frame=V.box(host,"PortraitWindow",x,y,w,h,night,math.min(10,h*.11))
    frame.ClipsDescendants=true
    local size=math.round(math.min(math.max(w,h),math.min(w,h)*1.52))
    local f=self.ctx.portrait(frame,code,size)
    if f then
        for _,o in {f,f:FindFirstChild("Portrait")} do
            local c=o and o:FindFirstChildWhichIsA("UICorner")
            if c then c.CornerRadius=UDim.new(0,math.min(9,h*.105)) end
        end
    end
end

local function drawCard(self,v,p,code,x,y,w,h)
    local b=v:hit(p,"Hero_"..code,x,y,w,h,function()
        if self.code~=code then
            self.code=code
            self:focus(v)
        end
    end)
    local r=math.clamp(math.round(h*.084),5,12)
    local bg=V.box(b,"Hero",0,0,w,h,white,r)
    V.grad(bg,rgb(38,45,90),rgb(8,11,38),75)
    rim(bg,false,math.clamp(w*.012,1,2.2))
    local nameH=math.clamp(math.floor(h*.17),14,32)
    local space=h-nameH-2
    local imageH=math.min(space,math.floor(w*1.22))
    local imageY=math.max(2,math.floor((space-imageH)*.5))
    portrait(self,v,b,code,2,imageY,w-4,imageH)
    local name=words(b,"Name",C.names[code],2,h-nameH-1,w-4,nameH,nameH*.89,cream)
    local nameFit=name:FindFirstChildOfClass("UITextSizeConstraint")
    nameFit.MinTextSize=8
    -- Leave room for the gold selection border, including long Garamond names.
    nameFit.MaxTextSize=math.clamp(math.floor((w-10)*1.96/#C.names[code]),8,math.max(8,math.floor(nameH*.86)))
    if w<=96 or nameH<20 then name.Font=Enum.Font.GothamBold end
    local mark=V.box(b,"Selected",0,0,w,h,nil,r)
    rim(mark,true,math.clamp(w*.023,2,4))
    V.stroke(V.box(mark,"Glow",-2,-2,w+4,h+4,nil,r+2),rgb(255,171,19),3,.65)
    local badgeH=math.clamp(math.round(math.min(h*.17,w*.235)),14,28)
    local bw=math.min(w-4,math.clamp(math.floor(w*.50),43,76))
    local flag=V.box(b,"UnlockLevel",2,2,bw,badgeH,night,5,.018)
    V.stroke(flag,amber,1,.34)
    local cap=V.text(flag,"Level","Lv. "..C.levels[code],1,0,bw-2,badgeH,math.clamp(badgeH*.61,10,16),amber,center,true)
    cap:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize=8
    local tagD=math.max(12,math.min(w-bw-6,badgeH))
    local tag=V.box(b,"Equipped",w-tagD-2,2,tagD,tagD,rgb(15,74,84),tagD)
    V.stroke(tag,V.cyan,1,.05)
    V.text(tag,"Check","✓",0,-1,tagD,tagD,math.clamp(tagD*.72,10,20),V.cyan,center,true)
    local lock=V.box(b,"Locked",w-tagD-2,2,tagD,tagD,night,4,.06)
    local shackle=V.box(lock,"Latch",tagD*.34,tagD*.17,tagD*.32,tagD*.43,nil,tagD*.2)
    V.stroke(shackle,amber,1.4)
    V.box(lock,"Gold",tagD*.22,tagD*.45,tagD*.56,tagD*.40,amber,2)
    self.cards[code]={mark=mark,tag=tag,lock=lock,name=name,level=flag}
    local function hover(on)
        if self.code~=code then name.TextColor3=if on then amber else cream end
    end
    b.MouseEnter:Connect(function() hover(true) end)
    b.MouseLeave:Connect(function() hover(false) end)
    b.SelectionGained:Connect(function() hover(true) end)
    b.SelectionLost:Connect(function() hover(false) end)
end

-- Match Campaign order without reordering any shared catalog table.
local function shopOrder(side,tier,owned)
    local group=Tiers.groups[side][tier]
    local list,locked={},{}
    for _,code in C.order do
        if table.find(group,code) then
            table.insert(if owned[code] then list else locked,code)
        end
    end
    for _,code in locked do table.insert(list,code) end
    return list
end

local function roster(self,v,g)
    self.cards={}
    local ids=shopOrder(self.side,self.tier,self.ctx.state.owned)
    local gap=math.max(5,g.gap)
    local cols=if #ids==5 then 3 else 5
    local rows=math.ceil(#ids/cols)
    local available=g.rowH
    local needed=rows*(if g.tall then 60 else 49)+gap*(rows+1)
    local list=if available<needed then V.scroll(v.root,"Roster",g.x,g.rowY,g.rw,available,needed)
        else V.box(v.root,"Roster",g.x,g.rowY,g.rw,available)
    local width=g.rw-(if available<needed then 6 else 0)
    local height=math.max(needed,available)
    if #ids==1 then
        local featured=V.box(list,"Celestial",gap,gap,width-gap*2,height-gap*2,white,11)
        V.grad(featured,rgb(79,26,55),rgb(18,14,52),18)
        local fw,fh=width-gap*2,height-gap*2
        local art=Layout.chamber(featured,0,0,fw,fh,true)
        if art then art.ImageTransparency=.54 end
        V.backdrop(featured,fw,fh,.42,.14,11)
        rim(featured,true,2)
        local d=math.min(fh-gap*2,math.floor(fw*.425))
        local left=math.floor((fw*.49-d)*.5)
        local face=v:hit(featured,"Hero_Vesp",left,(fh-d)*.5,d,d,function() self:focus(v) end)
        portrait(self,v,face,"Vesp",0,0,d,d)
        rim(V.box(face,"Rim",0,0,d,d,nil,math.min(10,d*.11)),true,2)
        local top=fh*.21
        V.text(featured,"Factions","LIGHT   +   DARK",fw*.49,top,fw*.49,fh*.14,math.clamp(fh*.091,12,22),amber,center,true)
        words(featured,"Name",C.names.Vesp,fw*.49,fh*.345,fw*.49,fh*.30,math.clamp(fh*.29,24,68),cream)
        words(featured,"Tier",if self.ctx.state.owned.Vesp then "Celestial" else "Celestial  ·  Lv. "..C.levels.Vesp,fw*.49,fh*.65,fw*.49,fh*.16,math.clamp(fh*.125,15,34),amber)
        return
    end
    local cw=math.floor((width-gap*(cols+1))/cols)
    local ch=math.min(math.floor((height-gap*(rows+1))/rows),math.floor(cw*1.49))
    local sx=math.floor((width-cols*cw-(cols-1)*gap)/2)
    local sy=math.floor((height-rows*ch-(rows-1)*gap)/2)
    for i,code in ids do
        local spare=if #ids==5 and i>3 then (cw+gap)/2 else 0
        local x=sx+spare+((i-1)%cols)*(cw+gap)
        local y=sy+math.floor((i-1)/cols)*(ch+gap)
        drawCard(self,v,list,code,x,y,cw,ch)
    end
end


-- The existing Eclipse pass grants exactly the 31 paid heroes. Keep
-- duplicate coverage visible before the player ever reaches a Roblox prompt.
local function prices(self)
    if not self.prices then self.prices=Prices.new(function() self:refresh() end) end
    return self.prices
end

local function purchase(self,key,shown)
    if not self.prices then return end
    local live=self.prices:status(key)
    if shown.id==live.id and live.price==shown.price and live.canBuy and not live.studio then
        self.prices:buy(key)
    end
end

local function packageAction(self)
    local offer=self.offer
    if not offer then return end
    local v=self.view
    local owned=0
    for _,code in C.order do
        if Tiers.byCode[code]~="Free" and self.ctx.state.wearable[code] then owned+=1 end
    end
    local n=31-owned
    local note=if n==0 then "You can already wear all 31 heroes in the lobby."
        elseif owned>0 then n.." new lobby avatars  ·  "..owned.." owned  ·  No credit for duplicates"
        else "Play and wear all 31 heroes immediately."
    offer.note.Text=note
    local a=offer.actions
    a:ClearAllChildren()
    local function put(label,fn)
        v:button(a,"BundleAction",label,0,0,offer.w,offer.h,fn,if fn then "gold" else "teal")
    end
    if n==0 then put("All 31 avatars unlocked") return end
    local r=prices(self):status("EclipseBundle")
    if r.owned or r.pending then
        put("Verifying pass…")
    elseif r.canBuy and not r.studio and r.price and r.id then
        put("Buy full package   ·   R$ "..r.price,function()
            if self.offer~=offer then return end
            purchase(self,"EclipseBundle",r)
            packageAction(self)
        end)
    elseif r.studio and r.price then
        put("R$ "..r.price.."   ·   Studio preview")
    else
        put(r.label or "Checking…")
    end
end

function Shop:package()
    local v,g=self.view,self.geometry
    self:dismiss()
    local veil=v:hit(v.root,"PackageBackdrop",0,0,g.w,g.h,function() self:dismiss() end)
    self.tip=veil
    veil.ZIndex=28
    veil.BackgroundColor3=rgb(3,5,19)
    veil.BackgroundTransparency=.20
    local w,h=math.min(688,g.w-24),math.min(445,g.h-14)
    local panel=v:hit(veil,"EclipsePackage",(g.w-w)*.5,(g.h-h)*.5,w,h,function() end)
    panel.BackgroundTransparency=0
    panel.BackgroundColor3=night
    Instance.new("UICorner",panel).CornerRadius=UDim.new(0,14)
    rim(panel,true,2.4)
    local pad=math.clamp(math.floor(w*.045),10,26)
    local heroH=math.clamp(math.floor(h*.22),42,81)
    local barH=math.clamp(math.floor(h*.15),44,60)
    local bottom=h-pad-barH
    local close=v:hit(panel,"ClosePackage",w-49,2,46,46,function() self:dismiss() end)
    V.text(close,"Close","×",0,0,46,44,32,cream,center,true)
    words(panel,"Title","Eclipse Collection",pad,1,w-2*pad,heroH*.67,math.floor(heroH*.59),amber)
    V.text(panel,"Subtitle","FULL PACKAGE   ·   31 HEROES",pad,heroH*.67,w-2*pad,heroH*.33,math.clamp(h*.045,11,17),lavender,center,true)
    local descH=math.clamp(h*.116,30,52)
    local rowH=math.floor((bottom-heroH-descH-6)/3)
    for i,entry in {
        {"20 Battle Pass heroes","Both Light and Dark passes","OC27"},
        {"10 Legendary heroes","All five from each faction","HC10"},
        {"Vesper","Celestial hero for both factions","Vesp"},
    } do
        local line=V.box(panel,"Included"..i,pad,heroH+3+(i-1)*rowH,w-pad*2,rowH-2,white,7)
        V.grad(line,if i==3 then rgb(69,28,91) else rgb(30,44,92),night,5)
        local d=math.max(18,rowH-8)
        v:portraitAt(line,entry[3],6,3,d,amber)
        local tx=d+17
        local width=w-pad*2-tx-3
        V.text(line,"Included",entry[1],tx,0,width,rowH*.55,math.clamp(rowH*.37,12,21),cream,nil,true)
        V.text(line,"Description",entry[2],tx,rowH*.52,width,rowH*.42,math.clamp(rowH*.26,10,16),lavender)
    end
    local note=V.text(panel,"Coverage","",pad,bottom-descH,w-2*pad,descH,math.clamp(h*.043,11,16),amber,center,true,true)
    local actions=V.box(panel,"Actions",pad,bottom,w-2*pad,barH)
    self.offer={note=note,actions=actions,w=w-2*pad,h=barH}
    packageAction(self)
end


-- The only purchase entry point is a fresh, priced pass quote. A preview,
-- an equip request or a purchase prompt cannot make a hero locally owned.
local function actions(self,v,g)
    local state,code=self.ctx.state,self.code
    local key,product=passFor(code)
    local owned=state.owned[code]==true
    local wearable=state.wearable[code]==true
    local active=wearable and state.avatar==code
    local status=if active then "Equipped" elseif wearable then "Lobby avatar unlocked"
        elseif owned then "Unlocked for matches" elseif key then "Play at level "..C.levels[code]
        else "Unlock at level "..C.levels[code]
    local sub=if self.tier=="Celestial" then "Light + Dark" else (if self.side==1 then "Light" else "Dark")
    local area=self.footer
    area:ClearAllChildren()
    local w,h=g.rw,g.action
    local bw=math.floor(w*(if w<530 then .54 else .51))
    local left=w-bw-g.gap
    local base=V.box(area,"Bar",0,0,w,h,white,10)
    V.grad(base,rgb(32,35,81),night)
    V.stroke(base,edge,1,.45)
    local function action(label,fn,style)
        local b=v:button(base,"Action",label,w-bw+1,1,bw-2,h-2,fn,style)
        b.Surface.Label.TextWrapped=true
        b.Surface.Label:FindFirstChildOfClass("UITextSizeConstraint").MaxTextSize=math.clamp(math.round(h*.41),14,29)
    end
    local required=C.levels[code]
    local origin=if required==0 then "Starter" else "Lv. "..required
    local meta=if wearable then sub.."  ·  "..captions[self.tier].."  ·  "..(if key then "Purchased" else origin)
        elseif owned then "Purchase to wear in the lobby"
        elseif self.tier=="Pass" then "Play and wear all 10 "..sub.." heroes now"
        elseif key then "Buy to play now and wear in the lobby" else "Earn to play and wear in the lobby"
    if self.equipping==code then
        action("Equipping…")
    elseif active then
        action("Equipped as Avatar",nil,"teal")
    elseif wearable then
        action("Equip as Avatar",function()
            local now=self.ctx.state
            if self.equipping or self.code~=code or now.avatar==code or not now.wearable[code] then return end
            self.equipping=code
            self:refresh()
            self.ctx.send("avatar",{code=code})
        end,"gold")
    elseif not key then
        action("Locked")
    else
        local row=prices(self):status(key)
        if row.canBuy and not row.studio and row.id and row.price then
            local title=if Tiers.byCode[code]=="Pass" then product else C.names[code]
            action("Buy "..title.."  ·  R$ "..row.price,function()
                if self.code~=code or self.ctx.state.wearable[code] or not self.prices then return end
                purchase(self,key,row)
                self:refresh()
            end,"gold")
        elseif row.pending or row.owned then
            action("Verifying pass…")
        elseif row.studio and row.price then
            action(product.."  ·  R$ "..row.price.."  ·  Preview")
        else
            action(if row.label=="Checking…" then row.label else "Unavailable")
        end
    end
    if self.failure then meta=self.failure end
    local accent=if active then V.cyan elseif owned then V.mint else amber
    V.text(base,"Access",status,4,2,left-6,h*.5,math.clamp(h*.32,12,23),accent,center,true)
    local info=V.text(base,"Info",meta,3,h*.5,left-4,h*.46,math.clamp(h*.245,10,18),if self.failure then V.red else cream,center,false,true)
    info:FindFirstChildOfClass("UITextSizeConstraint").MinTextSize=8
end

local function screen(parent,name,order,insets)
    local layer=Instance.new("ScreenGui")
    layer.Name,layer.ResetOnSpawn,layer.Enabled=name,false,false
    layer.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    layer.DisplayOrder,layer.ScreenInsets=order,insets
    layer.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
    layer.ClipToDeviceSafeArea=insets~=Enum.ScreenInsets.None
    layer.Parent=parent
    return layer
end

function Shop.new(ctx)
    local self=setmetatable({ctx=ctx,side=1,tier="Free"},Shop)
    self.dim=screen(ctx.gui,"HeroShopShade",76,Enum.ScreenInsets.None)
    local shade=V.box(self.dim,"Shade",0,0,1,1,V.ink,nil,0)
    shade.Size,shade.Active=UDim2.fromScale(1,1),true
    self.layer=screen(ctx.gui,"HeroShop",77,Enum.ScreenInsets.CoreUISafeInsets)
    local safe=V.box(self.layer,"SafeArea",0,0,1,1)
    safe.Size=UDim2.fromScale(1,1)
    self.safe=safe
    self.resize=safe:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
        if self.page and not self.queued then
            self.queued=true
            task.defer(function()
                self.queued=false
                if self.page then self:draw() end
            end)
        end
    end)
    return self
end


function Shop:dropPreview()
    self:dismiss()
    if self.statPanel then self.statPanel:Destroy() self.statPanel=nil end
    if self.viewer then
        self.drags:Disconnect()
        self.release:Disconnect()
        self.viewer.destroy()
        self.viewer=nil
    end
    if self.detail then self.detail:Destroy() self.detail=nil end
end

function Shop:clear()
    self:dropPreview()
    self.view,self.footer,self.cards=nil,nil,nil
    if self.trim then self.trim:Destroy() self.trim=nil end
    if self.current then self.current:Destroy() self.current=nil end
end

function Shop:refresh()
    local v=self.view
    if not v or not self.page or self.current~=v.root then return end
    local state=self.ctx.state
    for id,cell in self.cards do
        local active=state.avatar==id
        cell.mark.Visible=self.code==id
        cell.tag.Visible=active
        cell.lock.Visible=not state.owned[id]
        cell.level.Visible=cell.lock.Visible
        cell.name.TextColor3=if self.code==id then amber else cream
    end
    actions(self,v,self.geometry)
    packageAction(self)
end

function Shop:focus(v)
    if v~=self.view then return end
    self:dropPreview()
    self.failure=nil
    preview(self,v,self.geometry,self.code)
    self:refresh()
end

function Shop:selectTier(tier)
    local ids=shopOrder(self.side,tier,self.ctx.state.owned)
    self.tier=tier
    local active=self.ctx.state.avatar
    self.code=if table.find(ids,active) then active else ids[1]
    self:draw()
end

function Shop:draw()
    local size=self.safe.AbsoluteSize
    if not self.page or size.X<100 or size.Y<100 then return end
    self:clear()
    local w,h=math.floor(size.X),math.floor(size.Y)
    local root=V.box(self.safe,"Sheet",0,0,w,h)
    self.current=root
    local v=V.new(self,root,w,h)
    local g=Layout.measure(w,h,math.max(0,self.safe.AbsolutePosition.Y-self.dim.AbsolutePosition.Y))
    self.view,self.geometry=v,g
    self.trim=Layout.frame(self.dim,g)
    header(self,v,g)
    tierBar(self,v,g)
    roster(self,v,g)
    self.footer=V.box(root,"HeroAction",g.x,g.buttonY,g.rw,g.action)
    self:focus(v)
end

function Shop:show(page,params)
    self.params=params or {}
    self.page=page
    local id=self.params.code
    if not id or not Tiers.byCode[id] then id=self.ctx.state.avatar end
    if not id or not Tiers.byCode[id] then id=Tiers.groups[1].Free[1] end
    self.code,self.tier=id,Tiers.byCode[id]
    self.side=if Tiers.team[id]==2 then 2 elseif Tiers.team[id]==1 then 1 else self.side
    self.layer.Enabled,self.dim.Enabled=true,true
    self:draw()
end

function Shop:update(op,payload)
    if op=="state" then
        self.equipping,self.failure=nil,nil
        if self.page then
            local v=self.view
            local stable=v and v.s.level==self.ctx.state.level
            if stable then
                for _,id in Tiers.groups[self.side][self.tier] do
                    if v.s.owned[id]~=self.ctx.state.owned[id] then stable=false break end
                end
            end
            if stable then
                v.s=self.ctx.state
                self:refresh()
            else
                self:draw()
            end
        end
    elseif op=="error" and self.equipping then
        local id=self.equipping
        self.equipping=nil
        if id==self.code then self.failure=(payload and payload.message) or "Try again" end
        self:refresh()
    end
end

function Shop:back()
    if self.tip then self:dismiss() return true end
    return false
end

function Shop:hide()
    self.page=nil
    self.layer.Enabled,self.dim.Enabled=false,false
    self:clear()
    if self.prices then self.prices:destroy() self.prices=nil end
    V.clearScene(self)
end

function Shop:destroy()
    self:hide()
    self.resize:Disconnect()
    self.layer:Destroy()
    self.dim:Destroy()
end
return Shop
