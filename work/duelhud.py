def patch(data):
    def part(a,b):
        start=data.index(a.encode())
        return data[start:data.index(b.encode(),start)].decode()
    def edit(a,b):
        nonlocal data
        assert data.count(a.encode())==1,a[:70]
        data=data.replace(a.encode(),b.encode())
    edit("h.skills[j]={name=spell","h.skills[j]={code=code,name=spell")
    edit("for j=1,6 do h.items[j]=u.items[j]", """h.itemCodes,h.itemCooldowns={},{}
        for j=1,6 do
            h.itemCodes[j]=u.items[j] and u.items[j].code or ""
            h.itemCooldowns[j]=math.max(0,(u.itemCds[j] or 0)-now)
            h.items[j]=u.items[j]""")
    hud=part("-- The HUD only submits intent.","local function glyphButton")
    def excerpt(a,b):
        i=hud.index(a)
        return hud[i:hud.index(b,i)]
    source="""
local function duelConsole(bar,teamId)
    local shared,input=S,UIS
    local C=require(shared.Catalog)
    local U=require(script.Parent.FrostUI)
    local Icons=require(script.Parent.Icons)
    local Art=require(script.Parent.ShopIllustration)
    local Crown=require(script.Parent.Crown)
    local rect,label,button=U.rect,U.textAt,U.button
    local min,max,clamp=math.min,math.max,math.clamp
    local theme=Crown.team(teamId)
    local keySlots={"Q","E","R","T","Y","U"}
    local function activate(action,i)
        if action=="cast" then fireSlot(i) else send("use",i) end
    end
"""
    source+=excerpt("local function nameOf(code)","local function spell(code)")
    source+=excerpt("local coal,navy,steel,ice,gold","local function hintFor")
    source+=hud[hud.index("local function legend("):]
    source+=part("local function meter(p,x,y,w,h,col,resource)","local tooltip")
    slot=part("local function crossbar(p,x,y,d,actionName,i)","local cue=b.UIStroke")
    slot=slot.replace("local theme=ui.theme","").replace('if not modal and (not hudTap or hudTap()) then show("bag") end','buttons.openBag()')
    slot=slot.replace("local timer=skill and Crown.timer(b,d)","")
    source+=slot+"""
        local last,icon
        return function(id,seconds)
            if id~=last then
                if icon then icon:Destroy() end
                icon=id and (not skill and Art.item(art,id) or Icons.draw(art,skill and "skill" or "item",id,0,0,d,d))
                last=id
            end
            shade.Visible=seconds>0
            shade.BackgroundTransparency=.38
            count.Visible=seconds>0
            count.Text=seconds>0 and string.format("%.1f",seconds) or ""
            b.Visible=not skill or id~=nil
        end
    end
    Crown.console(bar,910,142,theme,{312,506,742})
    local hero=well(bar,"Focus",12,18,106,106,gold)
    Crown.portrait(hero,106,theme)
    local title=legend(bar,"",123,18,179,32,16,theme.light)
    local hp=meter(bar,123,52,178,30,rgb(28,167,80),"HP")
    local mp=meter(bar,123,86,178,30,rgb(19,125,227),"MP")
    for i=1,3 do
        buttons["tag"..i]=button(bar,"",324,14+39*(i-1),171,36,function()send("swap",i)end,theme.field,theme.light,13).Caption
    end
    local spells,items={},{}
    local bag=rect(bar,"Inventory",751,0,154,142)
    button(bag,"BACKPACK [B]",0,12,150,20,function()buttons.openBag()end,theme.field,theme.light,13)
    for i=1,6 do
        local col,row=(i-1)%3,math.floor((i-1)/3)
        spells[i]=crossbar(bar,529+col*66,12+row*60,57,"cast",i)
        items[i]=crossbar(bag,2+col*50,35+row*49,47,"use",i)
    end
    local last,photo
    return function(h)
        if last~=h.code then
            if photo then photo:Destroy() end
            photo=portrait(hero,h.code,teamId,7,7,92)
            last=h.code
        end
        title.Text=h.name.."  ·  Lv "..h.level
        hp(h.hp,h.maxHp)
        mp(h.mp,h.maxMp)
        for i=1,6 do
            local sk=h.skills[i]
            spells[i](sk and sk.code,sk and sk.cd or 0)
            items[i](h.itemCodes[i]~="" and h.itemCodes[i] or nil,h.itemCooldowns[i])
        end
    end
end
"""
    edit("local function battle()\n    scene=",source+"local function battle()\n    scene=")
    edit(part('bar.Size=px(800,110)','buttons.status=text(screen'),"""bar.Size=px(910,142)
    bar.AnchorPoint=Vector2.new(.5,1) bar.Position=UDim2.new(.5,0,1,-2)
    buttons.zoom=Instance.new("UIScale",bar)
    buttons.updateHero=duelConsole(bar,state.side)
    """)
    edit('buttons.bag=text(screen','buttons.openBag=toggle\n            buttons.bag=text(screen')
    edit(part("for i=1,6 do\n        local sk=active.skills[i]","items(active) inventory()"),"buttons.updateHero(active)\n    ")
    edit('buttons.zoom.Scale=math.min(1,screen.AbsoluteSize.X/812)','buttons.zoom.Scale=math.min(1,screen.AbsoluteSize.X/918,screen.AbsoluteSize.Y/490)')
    edit('jump.Position=UDim2.new(1,-78,1,-150)','jump.Position=UDim2.new(1,-78,1,-208)')
    edit('shoot.Position=UDim2.new(1,-78,1,-92)','shoot.Position=UDim2.new(1,-78,1,-148)')
    edit('key.Position=UDim2.new(0,55+d.X*44,1,-150+d.Z*44)','key.Position=UDim2.new(0,55+d.X*44,1,-202+d.Z*44)')
    return data
