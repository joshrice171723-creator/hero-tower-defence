-- Eclipse Ring VFX
-- Three-stock platform mode only. This GUI never requires the regular Duel HUD.
local Players=game:GetService("Players")
local UIS=game:GetService("UserInputService")
local Gui=game:GetService("GuiService")
local Shared=game.ReplicatedStorage.RingCommon
local Stage=require(Shared.RingStage)
local Roster=require(Shared.RingRoster)
local Kits=require(Shared.RingKits)
local C=Color3.fromRGB
local U,O,S,P=UDim2.new,UDim2.fromOffset,UDim2.fromScale,Vector2.new
local ink,deep,navy=C(9,13,27),C(19,23,45),C(41,47,76)
local gold,ivory,mist=C(255,200,98),C(255,249,230),C(195,209,227)
local tones={C(255,97,93),C(67,213,255)}
local bold,black=Enum.Font.GothamBold,Enum.Font.GothamBlack
local HUD={}
HUD.__index=HUD
local function frame(parent,name,size,pos,color,alpha)
    local f=Instance.new("Frame")
    f.Name=name
    f.Size=size
    f.Position=pos or U()
    f.BorderSizePixel=0
    f.BackgroundColor3=color or ink
    f.BackgroundTransparency=if color then alpha or 0 else 1
    f.Parent=parent
    return f
end
local function center(f,x,y)
    f.AnchorPoint=P(x or .5,y or .5)
    return f
end
local function rim(f,color,width,fade)
    local r=Instance.new("UIStroke")
    r.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
    r.Color=color
    r.Thickness=width or 1
    r.Transparency=fade or 0
    r.Parent=f
    return r
end
local Pad=require(script.Parent.RingPad)
local Bindings=require(script.Parent.RingInput)
local options=script.Parent
local function round(f,n)
    local r=Instance.new("UICorner")
    r.CornerRadius=UDim.new(0,n or 8)
    r.Parent=f
end
local function paint(f,a,b,rotation)
    local g=Instance.new("UIGradient")
    g.Color=ColorSequence.new(a,b)
    g.Rotation=rotation or 90
    g.Parent=f
    return g
end
local function typeLine(parent,name,txt,size,pos,points,color,font)
    local t=Instance.new("TextLabel")
    t.Name=name
    t.Size,t.Position=size,pos or U()
    t.Text,t.Font,t.TextSize=txt,font or bold,points
    t.TextColor3=color or ivory
    t.BackgroundTransparency=1
    t.BorderSizePixel=0
    t.TextStrokeTransparency=.7
    t.TextStrokeColor3=ink
    t.Parent=parent
    return t
end
local function box(parent,name,txt,size,pos,points,color,fn)
    local b=Instance.new("TextButton")
    b.Name=name
    b.Position,b.Size=pos,size
    b.Text,b.Font,b.TextSize=txt,bold,points
    b.AutoButtonColor=true
    b.BorderSizePixel=0
    b.BackgroundColor3=if color==gold then gold else deep
    b.TextColor3=if color==gold then ink else color or ivory
    if color==gold then
        paint(b,C(255,255,255),C(253,202,162))
    end
    round(b,8)
    rim(b,if color==gold then ivory else color or mist,1.3,if color==gold then .18 else .36)
    b.Parent=parent
    if fn then b.Activated:Connect(fn) end
    return b
end
local function scaler(f)
    local s=Instance.new("UIScale")
    s.Parent=f
    return s
end
local function diamond(f,pos,n,col)
    local d=center(frame(f,"Stock",O(n,n),pos,col))
    d.Rotation=45
    rim(d,ivory,1,.25)
    return d
end
local Style=require(script.Parent.Parent.ArenaFightStyle)
local Visuals=require(script.Parent.DuelVisuals)
local Chooser=require(script.Parent.HeroChooser)
-- Authoritative damage number, smooth perceptual color ramp.
local function damageTone(value)
    local pct=math.max(0,value or 0)
    if options:GetAttribute("ColorblindDamage")==true then
        if pct<85 then return ivory:Lerp(C(88,192,255),math.clamp(pct/85,0,1)) end
        return C(88,192,255):Lerp(C(255,149,53),math.clamp((pct-85)/100,0,1))
    end
    if pct<85 then return ivory:Lerp(C(255,205,60),math.clamp(pct/85,0,1)) end
    return C(255,205,60):Lerp(C(255,76,65),math.clamp((pct-85)/100,0,1))
end
local function plate(self,i)
    local east=i==2
    local col=east and "Azure" or "Coral"
    local p=frame(self.roundUI,"Player"..i,O(316,108))
    local h={root=p,scale=scaler(p),stocks={}}
    self.art:ornament(p,"Plate"..col,1)
    h.portrait=self.art:picture(p,"Portrait",2,true)
    h.portrait.Size=O(82,82)
    h.portrait.Position=O(east and 222 or 12,12)
    Style.portraitFinish(p,h.portrait,east)
    local ribbon=frame(p,"Crest",O(60,18),O(east and 233 or 23,84),tones[i])
    ribbon.ZIndex=3
    round(ribbon,5)
    h.seat=typeLine(ribbon,"Seat","",S(1,1),U(),13,ink,black)
    h.seat.TextStrokeTransparency=1
    h.pct=typeLine(p,"Damage","0%",O(104,67),O(east and 116 or 96,12),58,ivory,black)
    h.pct.ZIndex=2
    h.pct.TextStrokeTransparency=.03
    h.pct.TextScaled=true
    local x=east and 54 or 202
    for n=1,3 do
        local life=self.art:ornament(p,"Life"..col,2)
        life.Size=O(20,20)
        life.Position=O(x+(n-1)*20,33)
        h.stocks[n]=life
    end
    for k,key in {"Jump","Rise"} do
        local icon=self.art:picture(p,key,2)
        self.art:glyph(icon,key)
        icon.Position=O(x+4+(k-1)*25,52)
        icon.Size=O(24,24)
        h[key]=icon
    end
    h.combo=center(typeLine(p,"Combo","",O(112,19),O(east and 168 or 148,115),16,gold,black),.5,0)
    h.combo.TextStrokeTransparency=.02
    h.combo.Visible=false
    h.meter=frame(p,"Charge",O(100,4),O(east and 116 or 100,82),gold)
    h.meter.ZIndex=3
    h.meter.Visible=false
    self.cards[i]=h
end
local function dial(self)
    local root=self.touch
    local joystick=frame(root,"Move",O(122,122),U(0,24,1,-20),ink,.42)
    center(joystick,0,1)
    round(joystick,70)
    joystick.Active=true
    rim(joystick,ivory,2,.3)
    local nub=center(frame(joystick,"Thumb",O(51,51),S(.5,.5),mist,.21))
    round(nub,30)
    rim(nub,ivory,1,.25)
    if self.art.trim then
        joystick.BackgroundTransparency=1
        joystick.UIStroke.Transparency=1
        nub.BackgroundTransparency=1
        nub.UIStroke.Transparency=1
        nub.ZIndex=2
        self.stickArt=self.art:ornament(joystick,"Stick",1)
        self.nubArt=self.art:ornament(nub,"Nub",1)
    end
    self.moves={}
    local group=center(frame(root,"Moves",O(207,166),U(1,-14,1,-12)),1,1)
    self.thumb,self.nub,self.moveGroup=joystick,nub,group
    self.keys={}
    local controls={{"jump","JUMP",138,19,66},{"attack","SHOT",117,92,70},{"special","RISE",70,9,59},
        {"heavy","SWEEP",47,85,61},{"guard","GUARD",3,25,55}}
    for _,row in controls do
        local name,word,x,y,w=table.unpack(row)
        local color=if name=="attack" then tones[1] elseif name=="jump" then tones[2] else ivory
        local b=box(group,name,word,O(w,w),O(x,y),w>61 and 15 or 12,color)
        b.UICorner.CornerRadius=UDim.new(.5,0)
        b.BackgroundTransparency=.17
        b.UIStroke.Thickness=2
        b.Text=""
        b.UIStroke.Transparency=1
        local label=typeLine(b,"Title",word,S(1,1),U(),13,ivory,black)
        local colors={attack="Coral",heavy="Violet",jump="Azure",special="Solar",guard="Jade"}
        local keys={attack="Shot",heavy="Sweep",jump="Jump",special="Rise",guard="Guard"}
        self.moves[name]=self.art:motion(b,label,colors[name],keys[name])
        -- The button's own corner does not clip the tinted child frame.
        local glow=self.mobile and b:FindFirstChild("InnerRim")
        if glow and not glow:FindFirstChildOfClass("UICorner") then
            b.UICorner:Clone().Parent=glow
        end
        self.keys[name]=b
    end
    self.moveScale=scaler(joystick)
    self.keyScale=scaler(group)
end
local function roster(self)
    self.book=Chooser.new(self.gui,"HeroChooser",Roster,self.art,function(i) self.command("select",i) end,
        function() self.command("back") end)
    self.picker=self.book.root
end
local function home(self)
    local layer=frame(self.gui,"Lobby",S(1,1))
    self.home=layer
    local title=center(frame(layer,"StageCard",O(398,75),U(.5,0,0,17),ink,.07),.5,0)
    rim(title,gold,1.2,.12)
    round(title,9)
    self.title=title
    self.titleScale=scaler(title)
    typeLine(title,"Brand","HERO DUEL     /     SMASH",U(1,0,0,18),O(0,8),12,gold,black)
    self.stageLine=typeLine(title,"Name","",U(1,-100,0,44),O(50,23),27,ivory,black)
    self.previous=box(title,"Previous","‹",O(48,55),O(9,10),32,ivory,function()self.command("stage",-1)end)
    self.next=box(title,"Next","›",O(48,55),U(1,-57,0,10),32,ivory,function()self.command("stage",1)end)
    local hub=center(frame(layer,"Ready",O(782,145),U(.5,0,1,-19),ink,.045),.5,1)
    self.hub,self.hubScale=hub,scaler(hub)
    round(hub,13)
    rim(hub,gold,1.2,.24)
    self.picks={}
    for i=1,2 do
        local f=box(hub,"Seat"..i,"",O(230,62),O(i==1 and 14 or 538,14),17,tones[i],function()self.command("pick",i)end)
        local pic=self.art:picture(f,"Hero",1)
        pic.Position,pic.Size=O(5,5),O(52,52)
        round(pic,7)
        local trim=self.art:ornament(f,"Selected",2)
        trim.Position,trim.Size=O(3,3),O(56,56)
        local t=typeLine(f,"Side","",O(162,18),O(62,5),13,tones[i],black)
        local h=typeLine(f,"Name","",O(158,23),O(64,27),18,ivory,black)
        h.TextScaled=true
        self.picks[i]={b=f,side=t,hero=h,pic=pic,trim=trim}
    end
    self.play=box(hub,"Fight","PLAY",O(266,62),O(258,14),24,gold,function()self.command("start")end)
    self.mode=box(hub,"Mode","",O(222,44),O(14,87),15,ivory,function()self.command("mode")end)
    self.help=box(hub,"How","Controls",O(128,44),O(640,87),15,ivory,function()self.command("help")end)
    local rule=typeLine(hub,"Goal","Three lives    /    Higher % launches farther",O(397,43),O(240,87),15,mist)
    self.rule=rule
    self.message=center(typeLine(layer,"Message","",U(.95,0,0,37),S(.5,.70),18,ivory,black))
    self.message.TextStrokeTransparency=.1
end

-- Ring's chooser, team reserves and match HUD share this art instance only.
local function addVesper(art)
    local defaultFace,defaultGlyph=art.face,art.glyph
    local function paint(image,id)
        local old=image:FindFirstChild("EclipseArt")
        if old and old:GetAttribute("Code")~=id then
            old:Destroy()
            image.ImageTransparency=0
            old=nil
        end
        if not id then return false end
        if not old then
            local preview=require(script.Parent.Parent.VesperPreview)
            local drawing=if id=="Vesp" then preview.draw(image,0,0,100,100,image.ZIndex)
                else preview.skill(image,id,0,0,100,100,image.ZIndex)
            drawing.Name="EclipseArt"
            drawing:SetAttribute("Code",id)
            -- Convert the original square portrait to relative units so all
            -- inlays inherit the card's existing UIScale without update loops.
            for _,part in drawing:GetChildren() do
                if part:IsA("GuiObject") then
                    part.Size=S(part.Size.X.Offset/100,part.Size.Y.Offset/100)
                    part.Position=S(part.Position.X.Offset/100,part.Position.Y.Offset/100)
                end
            end
            drawing.Size=S(1,1)
        end
        image.ImageTransparency=1
        image.Visible=true
        return true
    end
    function art:face(image,code)
        if paint(image,if code=="Vesp" then "Vesp" else nil) then return true end
        return defaultFace(self,image,code)
    end
    function art:glyph(image,key,code)
        local m=code=="Vesp" and Kits.get(code).skills[key]
        if paint(image,if m then m.id else nil) then return true end
        return defaultGlyph(self,image,key,code)
    end
end

function HUD.new(command)
    local self=setmetatable({command=command,cards={}},HUD)
    -- Lock one layout for this session. A keyboard on a tablet supplements touch.
    self.mobile=UIS.TouchEnabled and UIS.PreferredInput==Enum.PreferredInput.Touch
    self.controller=not self.mobile and UIS.PreferredInput==Enum.PreferredInput.Gamepad
    local gui=Instance.new("ScreenGui")
    gui.Name="Ringout"
    gui.ResetOnSpawn=false
    gui.IgnoreGuiInset=true
    gui.ScreenInsets=Enum.ScreenInsets.None
    gui.DisplayOrder=8
    gui.ZIndexBehavior=Enum.ZIndexBehavior.Sibling
    gui.Parent=Players.LocalPlayer:WaitForChild("PlayerGui")
    self.gui=gui
    self.art=Visuals.new(gui)
    addVesper(self.art)
    self.masks={}
    for j=1,4 do self.masks[j]=frame(gui,"Matte"..j,U(),nil,ink) end
    self.roundUI=frame(gui,"Round",S(1,1))
    for i=1,2 do plate(self,i) end
    self.leave=center(box(self.roundUI,"Exit","Leave",O(72,44),U(.5,0,0,10),16,ivory,function()command("leave")end),.5,0)
    self.leave.BackgroundTransparency=.22
    self.touch=frame(self.roundUI,"Touch",S(1,1))
    dial(self)
    if self.mobile then
        self.hitWater=Style.liquid(self.keys.attack,self.moves.attack.label,"Coral")
        self.sweepWater=Style.liquid(self.keys.heavy,self.moves.heavy.label,"Violet")
    elseif not self.controller then
        self.mouse=Style.mouse(self.roundUI)
        local Enamel=require(script.Parent.Parent.DuelEnamel)
        local jump=frame(self.roundUI,"MovementHint",O(178,89))
        self.jumpHint=jump
        self.jumpScale=scaler(jump)
        Enamel.mount(jump,"feathers",0,0,178,89)
        self.plume=Enamel.mount(jump,"plume",52,1,76,62)
        self.jumpText=typeLine(jump,"Space","Space   Jump",O(164,20),O(7,60),14,ivory,black)
        self.jumpText.ZIndex=4
    end
    self.pulse=center(typeLine(self.roundUI,"Call","",O(520,95),S(.5,.35),58,gold,black))
    self.pulse.TextStrokeTransparency=.08
    self.reserveBanner=center(typeLine(self.roundUI,"ReserveEntry","",O(280,30),U(.5,0,0,130),19,gold,black),.5,0)
    self.reserveBanner.BackgroundColor3=ink
    self.reserveBanner.BackgroundTransparency=.16
    self.reserveBanner.TextStrokeTransparency=.05
    self.reserveBanner.ZIndex=7
    round(self.reserveBanner,8)
    rim(self.reserveBanner,gold,1.4,.15)
    self.reserveBanner.Visible=false
    self.boundaryFlash=frame(self.roundUI,"KnockoutEdge",O(1,1),O(),gold,1)
    self.boundaryFlash.ZIndex=1
    self.boundaryFlash.Visible=false
    self.boundaryGradient=Instance.new("UIGradient")
    self.boundaryGradient.Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(1,1)})
    self.boundaryGradient.Parent=self.boundaryFlash
    self.combos={}
    self.combatNote=nil
    self.roundUI.Visible=false
    home(self)
    self.home.Visible=false
    roster(self)
    local help=frame(gui,"Controls",S(1,1),nil,ink,.27)
    local hint=center(frame(help,"Keys",O(530,403),S(.5,.5),deep))
    round(hint,14)
    rim(hint,gold,1.5)
    self.hintPanel=hint
    self.controls=help
    typeLine(hint,"Header","SMASH    /    CONTROLS",U(1,0,0,46),O(0,6),18,gold,black)
    self.tips={}
    self.keyboardTips={}
    for i,tip in {"WASD move / direct attacks   Space + attack short hop", "Space   Jump ×2   ·   Mages and wings ×3   ·   S twice   Drop",
        "Left / right click or J / K     Tap or hold and release", "1  2  3  4     Skills     ·     Y     Soul Pact (Frost Regent)",
        "Q recover   E / Shift guard   E + attack grab   WASD throw",
        "Tap guard just before a hit to parry",
        "Steer while launched to bend knockback",
        "Gamepad     A / X / Y / B / LT     ·     LB / RB / RT / LS / RS"} do
        local t=typeLine(hint,"Tip"..i,tip,U(1,-22,0,32),O(11,49+(i-1)*34),15,ivory)
        self.tips[i]=t
        self.keyboardTips[i]=tip
    end
    self.got=box(hint,"Done","Got it",O(204,48),O(163,339),18,gold,function()command("back")end)
    help.Visible=false
    local result=frame(gui,"Result",S(1,1))
    self.result=result
    local banner=center(frame(result,"Banner",O(472,88),U(.5,0,0,24),ink,.08),.5,0)
    round(banner,12)
    rim(banner,gold,2,.22)
    self.bannerScale=scaler(banner)
    self.winLabel=typeLine(banner,"Victor","",U(1,0,0,41),O(0,7),26,ivory,black)
    self.winDetail=typeLine(banner,"Summary","",U(1,0,0,25),O(0,48),14,gold,black)
    local replay=center(frame(result,"Options",O(386,58),U(.5,0,1,-32)),.5,1)
    self.retry=box(replay,"Replay","Rematch",O(184,56),O(0,0),18,gold,function()command("again")end)
    box(replay,"Choose","Change hero",O(184,56),O(202,0),18,ivory,function()command("back")end)
    self.replayScale=scaler(replay)
    result.Visible=false
    self.veil=frame(gui,"Loading",S(1,1),nil,ink)
    self.veil.Active=false
    self.veil.Visible=false
    self.spin=center(typeLine(self.veil,"Mode","H E R O   D U E L     /     R I N G O U T",U(1,0,0,26),U(.5,0,.5,-34),14,gold,black))
    self.status=center(typeLine(self.veil,"Status","Preparing the stage",U(.9,0,0,68),U(.5,0,.5,10),23,ivory,black))
    self.status.TextWrapped=true
    self.returnButton=center(box(self.veil,"Return","Back",O(172,48),U(.5,0,.5,85),16,gold,function()command("back")end))
    self.returnButton.Visible=false
    self:layout()
    gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() self:layout() end)
    return self
end
-- The arena projects into the whole screen. Only controls use device-safe bounds.
function HUD:safeRect()
    local exit=self.seriesLeave
    if exit and exit.Parent and exit.Parent.AbsoluteSize.X>1 then
        local pos=exit.Parent.AbsolutePosition-self.roundUI.AbsolutePosition
        local size=exit.Parent.AbsoluteSize
        return pos.X,pos.Y,pos.X+size.X,pos.Y+size.Y
    end
    local sz=self.roundUI.AbsoluteSize
    return 0,0,sz.X,sz.Y
end
function HUD:touchLayout(count)
    local x,y,right,bottom=self:safeRect()
    local r=Pad.layout(math.max(320,right-x),math.max(240,bottom-y),count or self.skillCount,nil,options:GetAttribute("TouchSize"))
    local function shift(rect) rect.x+=x rect.y+=y end
    shift(r.stick) shift(r.panel)
    for _,rect in r.buttons do shift(rect) end
    return r
end
function HUD:layout()
    local v=self.gui.AbsoluteSize
    local w,h=math.max(1,v.X),math.max(1,v.Y)
    local cell=math.min(w/160,h/90)
    local x,y=math.max(0,(w-cell*160)/2),math.max(0,(h-cell*90)/2)
    local touch=self.mobile
    self.masks[1].Size=U(0,x,1,0)
    self.masks[2].Position=U(1,-x,0,0)
    self.masks[2].Size=U(0,x,1,0)
    self.masks[3].Size=U(1,0,0,y)
    self.masks[4].Position=U(0,0,1,-y)
    self.masks[4].Size=U(1,0,0,y)
    local compact=w<685 or h<395
    self.hubScale.Scale=math.min(1.2,(w-18)/782,math.max(.55,h/450))
    self.hub.Position=U(.5,0,1,-math.min(20,h*.026))
    self.titleScale.Scale=math.max(.51,math.min(1.15,(w-18)/398,h/460))
    self.title.Position=U(.5,0,0,w<750 and 52 or 12)
    self.message.Position=U(.5,0,1,-(self.hubScale.Scale*146+42))
    self.hintPanel.Size=O(math.min(530,w-20),math.min(403,h-15))
    local height=self.hintPanel.Size.Y.Offset
    for k,t in self.tips do
        t.Position=O(10,42+(k-1)*(height-108)/#self.tips)
        t.Size=U(1,-20,0,(height-108)/#self.tips)
        t.TextSize=math.min(15,math.max(10,math.floor((w-50)/29)))
    end
    self.got.AnchorPoint=P(.5,1)
    self.got.Position=U(.5,0,1,-11)
    if touch then
        local words={"Drag the stick to steer on the ground or in the air.",
            "Jump ×2. Mages and wings ×3. Tap down twice to drop.",
            "Tap either attack. Hold it to charge. Lift to fire.",
            "Tap RISE for extra height once in the air.",
            "Hold a direction, then attack or use an ability.",
            "GUARD + attack grabs. Stick throws. Tap to strike.",
            "Tap GUARD just before a hit to parry.",
            "Steer while launched to bend knockback."}
        for j,line in words do self.tips[j].Text=line end
    else
        local label=Bindings.keyLabel
        local move=label("left").." / "..label("right").." / "..label("up").." / "..label("down")
        self.jumpKey=label("jump")
        local tips={move.." move / direct attacks   "..self.jumpKey.." + attack short hop",
            self.jumpKey.." Jump ×2   ·   Mages and wings ×3   ·   "..label("down").." twice Drop",
            "Mouse clicks or "..label("attack").." / "..label("heavy").."   Tap or hold",
            label("Q").."  "..label("E").."  "..label("R").."  "..label("T").." Skills · "..label("extra1").." Extra",
            label("special").." recover   "..label("guard").." guard / grab + attack"}
        local customized=false
        for _,action in {"left","right","up","down","jump","attack","heavy","special","guard","Q","E","R","T","extra1"} do
            if options:GetAttribute("Key_"..action)~=nil then customized=true break end
        end
        for j,line in self.keyboardTips do self.tips[j].Text=if customized and tips[j] then tips[j] else line end
    end
    self.book:layout(w,h,touch)
    local l,t,r,bottom=self:safeRect()
    local usable=math.max(1,r-l)
    local phone=touch and math.min(usable,bottom-t)<530
    local scale=math.min(math.max(.36,(usable*.5-8)/316),if phone then math.clamp((bottom-t)/506,.54,.745) else math.clamp(usable/1170,.70,1.12))
    local margin=if phone then 5 elseif touch then 12 else 18
    for i,c in self.cards do
        c.scale.Scale=scale
        c.root.AnchorPoint=P(i-1,0)
        c.root.Position=O(if i==1 then l+margin else r-margin,t+52)
        c.Jump.Visible=touch
        c.Rise.Visible=touch
    end
    if self.mouse then
        local pad=if usable<=840 then 12 else 20
        local wide=if usable<=840 then 96 else 128
        self.mouse:place(r-pad-wide,bottom-pad-math.round(wide*.844),wide)
        local wing=math.min(178,math.max(88,(usable-math.min(710,usable-2*(pad+wide+10)))*.5-pad-6))
        self.jumpHint.Position=O(l+pad,bottom-pad-wing*.5)
        self.jumpScale.Scale=wing/178
    end
    self.leave.Position=U(.5,-71,0,7)
    self.leave.Size=O(if compact then 58 else 72,44)
    self.touch.Visible=self.canInput==true and touch
    self.keyScale.Scale=1
    self.moveScale.Scale=1
    if touch then
        local panel=self:touchLayout()
        local opacity=options:GetAttribute("TouchOpacity")
        if self.stickArt then
            self.stickArt.ImageTransparency=Pad.decorTransparency(0,opacity)
            self.nubArt.ImageTransparency=Pad.decorTransparency(0,opacity)
        else
            self.thumb.BackgroundTransparency=Pad.decorTransparency(.42,opacity)
            self.nub.BackgroundTransparency=Pad.decorTransparency(.21,opacity)
        end
        self.moveGroup.AnchorPoint=Vector2.zero
        self.moveGroup.Position=O(0,0)
        self.moveGroup.Size=S(1,1)
        self.thumb.AnchorPoint=Vector2.zero
        self.thumb.Size=O(panel.stick.w,panel.stick.h)
        self.thumb.Position=O(panel.stick.x,panel.stick.y)
        self.nub.Size=O(math.round(panel.stick.w*.41),math.round(panel.stick.h*.41))
        for k,rect in panel.buttons do
            local b=self.keys[k]
            b.Position=O(rect.x,rect.y)
            b.Size=O(rect.w,rect.h)
            b.TextSize=math.clamp(math.floor(rect.w*.21),10,17)
            b.BackgroundTransparency=if self.art.trim then 1 else Pad.decorTransparency(.17,opacity)
            self.moves[k].circle.ImageTransparency=Pad.decorTransparency(0,opacity)
        end
    end
    self.pulse.TextSize=math.clamp(math.floor(w*.058),28,64)
    self.bannerScale.Scale=math.clamp((w-16)/475,.6,1.15)
    if self.reserveBanner then self:placeReserve() end
    self.replayScale.Scale=math.clamp((w-16)/386,.68,1.05)
    self:fitMatch()
end
-- Only borrow the existing series button for this round. Its layer uses
-- device-safe coordinates, while the combat layer fills the viewport.
function HUD:restoreMatch()
    local exit,original=self.seriesLeave,self.exitOriginal
    if exit and exit.Parent and original then
        exit.Position,exit.Size=original.position,original.size
    end
end
function HUD:fitMatch()
    local exit,settings=self.seriesLeave,self.settings
    if not exit or not exit.Parent or not settings then return end
    local function panel(left,top,small)
        -- Retain the status line and all 48-pixel aim targets on short displays.
        local y=if small then 19 else 39
        settings.panel.Position=O(left,top)
        settings.panel.Size=O(282,if small then 71 else 100)
        settings.title.Size=U(1,0,0,y-1)
        settings.straight.Position=O(9,y)
        settings.free.Position=O(settings.free.Position.X.Offset,y)
        settings.auto.Position=O(194,y)
    end
    local origin=exit.Parent.AbsolutePosition-self.gui.AbsolutePosition
    local size=self.gui.AbsoluteSize
    local safe=exit.Parent.AbsoluteSize.X
    if safe<300 or size.Y<220 then return end
    local compact=safe<639
    local inset=if compact then 51 else 5
    local top=origin.Y+inset
    local meterW=if compact then 65 else 78
    local aimW=if compact then 106 else 118
    local leaveW=if compact then 63 else 72
    local start=math.floor((safe-meterW-aimW-leaveW-10)*.5)
    local left=origin.X+start
    if self.clock then
        self.clock.Size=O(meterW,44)
        self.clock.Position=O(left+meterW*.5,top)
    end
    settings.button.Size=O(aimW,44)
    settings.button.Position=O(left+meterW+5,top)
    exit.Size=O(leaveW,44)
    exit.Position=O(start+meterW+aimW+10,inset)
    local cardTop=top+47
    local margin=if self.mobile then 6 else 18
    for i,c in self.cards do
        c.root.Position=O(origin.X+(if i==1 then margin else safe-margin),cardTop)
    end
    self:placeReserve()
    local scale=self.cards[1].scale.Scale
    local panelTop=cardTop+3
    if (size.X-282)*.5<14+316*scale then
        panelTop=math.min(cardTop+math.ceil(113*scale)+4,math.max(panelTop,size.Y-180))
    end
    local button=self.keys.guard.Position
    local leftPanel=(size.X-282)*.5
    local small=self.mobile and leftPanel+288>button.X.Offset and panelTop+105>button.Y.Offset
    if small then leftPanel=math.min(leftPanel,button.X.Offset-286) end
    panel(leftPanel,panelTop,small)
end
function HUD:bind(input)
    input.mobile=self.mobile
    input.controller=self.controller
    for name,f in self.keys do input:bind(f,name) end
    input:joystick(self.thumb,self.nub)
end
local function focus(button)
    if UIS.PreferredInput==Enum.PreferredInput.Gamepad then Gui.SelectedObject=button end
end
function HUD:hideAll()
    self.home.Visible=false
    self.result.Visible=false
    self.roundUI.Visible=false
    self.controls.Visible=false
    self.book:hide()
    self.veil.Visible=false
    self.canInput=false
    self.touch.Visible=false
    self.pulse.Text=""
    if Gui.SelectedObject and Gui.SelectedObject:IsDescendantOf(self.gui) then Gui.SelectedObject=nil end
end
function HUD:lock(message,cancelable,visible)
    self:hideAll()
    self.veil.BackgroundTransparency=visible and .35 or 0
    self.status.Text=message
    self.veil.Visible=cancelable==true
    self.returnButton.Visible=cancelable or false
    if cancelable then focus(self.returnButton) end
end
function HUD:menu(stage,ids,paired,message,idle)
    self.reserveCursor,self.reserveUntil=nil,nil
    self.reserveBanner.Visible=false
    table.clear(self.combos)
    self.boundaryFlash.Visible=false
    self:hideAll()
    self.stageLine.Text=Stage.names[stage]
    self.mode.Text=if paired then "Matchmaking    ›" elseif idle then "Idle rival    ›" else "Choose rival    ›"
    self.play.Text=paired and "FIND RIVAL" or "FIGHT"
    self.message.Text=message or ""
    for i,btn in self.picks do
        btn.side.Text=if i==1 then "YOUR HERO" else "RIVAL"
        btn.hero.Text=if paired and i==2 then "Rival" else Roster[ids[i]].name.."    ›"
        btn.trim.Visible=not paired or i==1
        if paired and i==2 then btn.pic.Visible=false else self.art:face(btn.pic,Roster[ids[i]].code) end
        btn.b.Active=not paired or i==1
        btn.b.Selectable=btn.b.Active
    end
    self.home.Visible=true
    focus(self.play)
end
function HUD:selectHero(seat,index)
    self.book:show(index,seat==1 and "Choose a hero" or "Choose a rival",false)
end
function HUD:showHelp()
    self.controls.Visible=true
    focus(self.got)
end
function HUD:placeReserve()
    if not self.reserveBanner then return end
    local w,h=self.roundUI.AbsoluteSize.X,self.roundUI.AbsoluteSize.Y
    local bottom=0
    for _,card in self.cards do
        local p=card.root.AbsolutePosition-self.roundUI.AbsolutePosition
        bottom=math.max(bottom,p.Y+card.root.AbsoluteSize.Y)
    end
    local width=math.clamp(w*.64,172,290)
    self.reserveBanner.Size=O(width,if h<480 then 23 else 30)
    self.reserveBanner.TextSize=if h<480 then 14 else 19
    self.reserveBanner.Position=O(w*.5,math.min(bottom+7,h*.36))
end
function HUD:reserves(codes,cursor)
    if codes and cursor then
        local previous=self.reserveCursor
        local first=previous and (cursor[1] or 0)>(previous[1] or 0)
        local second=previous and (cursor[2] or 0)>(previous[2] or 0)
        if first or second then
            self.reserveBanner.Text=if first and second then "BOTH RESERVES ENTER" elseif (first and self.playerSlot==1) or (second and self.playerSlot==2) then "YOUR RESERVE ENTERS" else "RIVAL RESERVE ENTERS"
            self.reserveUntil=os.clock()+3.0
            self.reserveBanner.Visible=true
            self:placeReserve()
        end
        self.reserveCursor={cursor[1] or 0,cursor[2] or 0}
    end
    for i,h in self.cards do
        if not h.reserve then
            h.reserve={}
            for j=1,2 do
                local pic=self.art:picture(h.root,"Reserve"..j,4,true)
                pic.Size=O(32,32)
                pic.Position=O(i==1 and 102+(j-1)*35 or 182-(j-1)*35,81)
                rim(pic,tones[i],1.7)
                h.reserve[j]=pic
            end
        end
        for j,v in h.reserve do
            local id=codes and cursor and codes[i] and codes[i][cursor[i]+j]
            if id then self.art:face(v,id) else v.Visible=false end
        end
    end
    if not self.clock then
        self.clock=center(typeLine(self.roundUI,"Timer","",O(84,44),U(.5,-71,0,7),19,ivory,black),.5,0)
        self.clock.BackgroundColor3=ink
        self.clock.BackgroundTransparency=.14
        round(self.clock,9)
        rim(self.clock,gold,1)
        self:fitMatch()
    end
end
function HUD:round(actors,ids,seat,cpu,idle)
    self.playerSlot=seat
    table.clear(self.combos)
    self.combatNote,self.boundary=nil,nil
    self.boundaryFlash.Visible=false
    self.reserveBanner.Visible=false
    for _,card in self.cards do card.combo.Visible=false end
    self.moves.attack.label.Text=if Kits.get(Roster[ids[seat]].code).ranged then "SHOT" else "HIT"
    self:hideAll()
    self.roundUI.Visible=true
    for i,card in self.cards do
        self.art:face(card.portrait,Roster[ids[i]].code)
        card.seat.Text=if i==seat then "YOU" elseif idle then "IDLE" else "RIVAL"

    end
end
function HUD:input(on)
    self.canInput=on
    if not on then
        if self.hitWater then self.hitWater:set(nil) self.sweepWater:set(nil) end
        if self.mouse then self.mouse:set(nil,nil) end
    end
    self:layout()
end
function HUD:draw(state)
    if self.clock then
        local sec=math.ceil(state.remaining or 0)
        self.clock.Text=state.remaining and string.format("%d:%02d",math.floor(sec/60),sec%60) or "Smash"
    end
    for i,p in state.players do
        local h=self.cards[i]
        if i==self.playerSlot then
            local kit=Kits.get(p.code)
            local ranged=p.form=="ranged" or (kit.ranged and p.form~="E002")
            if p.code=="Vesp" then
                local ready=(p.charge or 0)>=.99999
                self.moves.attack.label.Text=if p.action=="attackCharge" then (if ready then "FIRE" else "LANCE") else "SPARK"
                self.moves.heavy.label.Text=if p.action=="heavyCharge" then (if ready then "FIRE" else "PULL") else "HALO"
                self.eclipseLabels=true
            else
                self.moves.attack.label.Text=if ranged then "SHOT" else "HIT"
                if self.eclipseLabels then
                    self.moves.heavy.label.Text="SWEEP"
                    self.eclipseLabels=nil
                end
            end
            self.moves.attack:set(ranged and "Shot" or "Hit",p.code)
            local left=if p.action=="attackCharge" then p.charge or 0 else nil
            local right=if p.action=="heavyCharge" then p.charge or 0 else nil
            if self.hitWater then
                self.hitWater:set(left)
                self.sweepWater:set(right)
            elseif self.mouse then
                self.mouse:set(left,right,if p.code=="Vesp" then "Spark" elseif ranged then "Shot" else "Hit",if p.code=="Vesp" then "Halo" else "Sweep")
                self.jumpText.Text=if p.ground then (self.jumpKey or "Space").."   Jump" elseif p.airJump then (self.jumpKey or "Space").."   Air jump" else "Land to jump"
                if self.plume then self.plume.ImageTransparency=if p.airJump or p.ground then 0 else .68 end
            end
        end
        local val=math.floor(p.pct+.5)
        if h.lastDamage~=val then
            h.lastDamage=val
            h.pct.Text=val.."%"
            h.pct.TextColor3=damageTone(p.pct)
        end
        local stocks=if state.total then state.total[i] else p.stocks
        if h.lastStocks~=stocks then
            h.lastStocks=stocks
            for j,v in h.stocks do
                v.ImageTransparency=if j<=stocks then 0 else .8
            end
        end
        h.Jump.ImageTransparency=if p.airJump then 0 else .73
        h.Rise.ImageTransparency=if p.recovery then 0 else .73
        h.meter.Visible=p.action=="heavyCharge" or p.action=="attackCharge" or p.action=="skillCharge"
        if h.meter.Visible then h.meter.Size=O(math.max(1,100*p.charge),3) end
    end
end
-- A combo counts only consecutive confirmed non-pet damage while the
-- same authoritative target is still in hit-stun; it never invents hits.
function HUD:combatFeedback(e,state,t)
    if e.kind=="ko" and e.slot then
        self.boundary={x=e.x or 0,y=e.y or 0,slot=e.slot,at=t}
        for i,c in self.combos do
            if c.target==e.slot or i==e.slot then c.open=false end
        end
        return
    end
    if e.kind=="block" and e.parry then
        self.combatNote={slot=e.target,text="PARRY",at=t}
        return
    elseif e.kind=="shieldBreak" then
        self.combatNote={slot=e.slot,text="SHIELD BREAK",at=t}
        return
    end
    if e.kind~="hit" or e.pet or not e.slot or not e.target or (e.damage or 0)<=0 then return end
    local target=state.players[e.target]
    if not target or target.concealed or target.stocks<=0 or (target.respawn or 0)>0 then return end
    local chain=self.combos[e.slot]
    local stunned=target.action=="hit" and ((target.stun or 0)>0 or (target.hitstop or 0)>0)
    local same=chain and chain.open and chain.target==e.target and chain.stock==target.stocks and t-chain.at<.85
    self.combos[e.slot]={count=if same then chain.count+1 else 1,target=e.target,stock=target.stocks,at=t,open=stunned}
    if same then self.combos[e.slot].open=stunned end
end
function HUD:stepPresentation(state,t,quiet)
    if self.reserveBanner.Visible then
        self.reserveBanner.Visible=t<(self.reserveUntil or 0) and self.roundUI.Visible
    end
    if not self.roundUI.Visible then self.boundaryFlash.Visible=false return end
    for i,c in self.cards do
        local chain=self.combos[i]
        local show=false
        if chain then
            local target=state.players[chain.target]
            if not target or target.stocks~=chain.stock or target.action~="hit" or ((target.stun or 0)<=0 and (target.hitstop or 0)<=0) then chain.open=false end
            show=chain.count>=2 and t-chain.at<.7 and state.winner==nil
            if show then c.combo.Text=tostring(chain.count).." HIT COMBO" end
            if t-chain.at>=.85 then self.combos[i]=nil end
        end
        local note=self.combatNote
        if note and note.slot==i and t-note.at<.65 then
            show=true
            c.combo.Text=note.text
        end
        c.combo.Visible=show
    end
    local cue=self.boundary
    local age=cue and t-cue.at or 1
    if not cue or age>=.25 then self.boundaryFlash.Visible=false return end
    local cam=workspace.CurrentCamera
    if not cam then self.boundaryFlash.Visible=false return end
    local w,h=self.roundUI.AbsoluteSize.X,self.roundUI.AbsoluteSize.Y
    local point=cam:WorldToViewportPoint(Vector3.new(cue.x,cue.y,0))
    local dx,dy=(point.X-w*.5)/math.max(w,.01),(point.Y-h*.5)/math.max(h,.01)
    local horizontal=math.abs(dx)>=math.abs(dy)
    local f=self.boundaryFlash
    quiet=quiet or options:GetAttribute("ReducedFlashes")==true
    local depth=if quiet then 9 else 24
    f.BackgroundColor3=tones[cue.slot] or gold
    f.BackgroundTransparency=1-(if quiet then .25 else .52)*(1-age/.25)
    f.Size=if horizontal then O(depth,h) else O(w,depth)
    f.Position=if horizontal then O(if dx<0 then 0 else w-depth,0) else O(0,if dy<0 then 0 else h-depth)
    self.boundaryGradient.Rotation=if horizontal then (if dx<0 then 0 else 180) else (if dy<0 then 90 else 270)
    f.Visible=true
end
function HUD:win(index,ids,state,paired)
    self:hideAll()
    if index and index>0 and state.total and state.total[3-index]==0 and state.total[index]>0 then
        self.result.Visible=false
        return
    end
    self.result.Visible=true
    self.winLabel.Text=if index==0 then "DOUBLE KNOCKOUT" else Roster[ids[index]].name.." wins"
    self.winDetail.Text=if index==0 then "DRAW" else string.format("%d     /     %d        •        %d%%",state.players[1].stocks,state.players[2].stocks,state.players[index].pct)
    self.retry.Parent.Visible=false
    self.winDetail.Text="Slayer is next"
end
return HUD
