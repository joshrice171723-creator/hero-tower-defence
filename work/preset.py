def style_draft(src):
    def sub(old,new):
        nonlocal src
        assert old in src,old
        src=src.replace(old,new)
    sub('rgb(7,14,29), rgb(9,18,30), rgb(26,46,67)','rgb(5,5,24), rgb(22,30,90), rgb(38,57,134)')
    sub('rgb(63,103,153), rgb(109,231,255), U.card','rgb(131,151,217), rgb(148,231,255), rgb(119,45,190)')
    sub('line.Color = outline','''line.Color = outline
        if name~="Portrait" and name~="Art" then
            line.Thickness=1.4
            local rim=Instance.new("UIGradient",line)
            rim.Rotation=90
            rim.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.52,rgb(147,157,201)),
                ColorSequenceKeypoint.new(1,rgb(250,227,200))})
            local enamel=Instance.new("UIGradient",b)
            enamel.Rotation=90
            enamel.Color=ColorSequence.new({
                ColorSequenceKeypoint.new(0,rgb(171,188,254)),
                ColorSequenceKeypoint.new(.07,Color3.new(1,1,1)),
                ColorSequenceKeypoint.new(.49,rgb(202,213,255)),
                ColorSequenceKeypoint.new(.51,rgb(166,182,238)),
                ColorSequenceKeypoint.new(.93,rgb(100,117,192)),
                ColorSequenceKeypoint.new(1,rgb(59,65,133))})
        end''')
    sub('return function(parent,send)','''-- Stretch the two plain rails and the middle row only.
local function wingedBorder(host)
    local sheet=wingedSheet(host)
    if not sheet then return end
    local xs,ys={0,132,254,706,828,960},{0,130,235,346}
    local parts={}
    for j=1,3 do
        for i=1,5 do
            local p=Instance.new("ImageLabel")
            p.BackgroundTransparency=1
            p.ImageContent=sheet
            p.ImageRectOffset=Vector2.new(xs[i],ys[j])
            p.ImageRectSize=Vector2.new(xs[i+1]-xs[i],ys[j+1]-ys[j])
            p.Parent=host
            table.insert(parts,p)
        end
    end
    return function(w,h,k)
        local corner,half=math.round(132*k),math.round(226*k)
        local x={0,corner,math.floor(w/2)-half,math.floor(w/2)+half,w-corner,w}
        local y={0,math.round(130*k),h-math.round(111*k),h}
        for j=1,3 do
            for i=1,5 do
                place(parts[(j-1)*5+i],x[i],y[j],x[i+1]-x[i],y[j+1]-y[j])
            end
        end
    end
end
return function(parent,send)''')
    a=src.index('local banner =')
    b=src.index('local title =',a)
    src=src[:a]+'''root.Active=true
    local frame=box(root,"WingedBorder",night)
    frame.BackgroundTransparency=1
    local border
    '''+src[b:]
    sub('local timer = label(root','''title.Font=Enum.Font.GothamBlack
    title.TextStrokeTransparency=.3
    local timer = label(root''')
    a=src.index('local width = math.min(w-2*pad')
    b=src.index('factionLabel.Text=',a)
    src=src[:a]+'''local outer=math.min(w,1380)
        local k=math.min(outer/960,h/940,1.12)
        local margin=math.ceil(55*k)
        local width=outer-2*margin
        local x=math.floor((w-width)/2)
        place(frame,x-margin,0,outer,h)
        if border==nil then border=wingedBorder(frame) or false end
        if border then border(outer,h,k) end
        local y=math.ceil(100*k)+3
        local bar=compact and 33 or 45
        local top=y+bar+pad
        local bottom=h-margin-(compact and 44 or 56)
        local inset=math.ceil(30*k)
        local header=width-2*inset
        place(title,x+inset,y,header*.34,bar)
        place(timer,x+header*.35+inset,y,header*.30,bar)
        factionButton.Visible=state.editor==true
        timer.Visible=not state.editor
        place(factionButton,x+inset+header*.35,y,header*.30,bar)
        '''+src[b:]
    sub('place(balance,x+header*.66,5,header*.34,top-12)','place(balance,x+inset+header*.66,y,header*.34,bar)')
    sub('h-bottom-pad','h-bottom-margin')
    sub('place(ready,x+width-rw,','place(ready,x+width-rw-inset,')
    sub('place(notice,x,bottom+4,width-rw-9','place(notice,x+inset,bottom+4,width-rw-2*inset-9')
    sub('place(enemy,x,bottom+(h-bottom-margin)*.55,width-rw-9','place(enemy,x+inset,bottom+(h-bottom-margin)*.55,width-rw-2*inset-9')
    sub('i==page and lit or edge','i==page and gold or edge')
    sub('c.b.UIStroke.Color = on and lit or edge','c.b.UIStroke.Color = on and gold or edge')
    sub('ready.BackgroundColor3 = ok and gold or slate','ready.BackgroundColor3 = state.editor and teal or ok and gold or slate')
    sub('readyText.TextColor3 = ok and night or ink','readyText.TextColor3 = ok and not state.editor and night or ink')
    return src


# One shared sheet per requested tier, released on faction change or exit.
def illustrated_slots(src):
    src=src.replace('local Pieces = require(script.Parent.Pieces)\n','')
    a=src.index('local atlas,image,unit,atlasKey')
    b=src.index('root.Destroying:Connect(release)',a)
    src=src[:a]+'''local sheets,artSide={},nil
    local function release()
        for _,sheet in sheets do
            if sheet.texture then sheet.texture:Destroy() end
        end
        table.clear(sheets)
        artSide=nil
        for _,c in ipairs(cards) do
            if c.face then c.face:Destroy() c.face=nil end
            c.code=nil
        end
    end
    local function drawHero(host,code,ax,ay,d)
        local tier=Tiers.byCode[code]
        local list=Tiers.groups[state.side][tier]
        local index=table.find(list,code)
        local sheet=sheets[tier]
        if not sheet then
            local texture,image,unit=Gallery.art(list,Faces,state.side,tier)
            sheet={texture=texture,image=image,unit=unit}
            sheets[tier]=sheet
        end
        if sheet.image then
            local unit=sheet.unit
            local portrait=place(Instance.new("ImageLabel"),ax,ay,d,d)
            portrait.BackgroundTransparency=1
            portrait.ImageRectSize=Vector2.new(unit,unit)
            portrait.ImageRectOffset=Vector2.new((index-1)%5*unit,math.floor((index-1)/5)*unit)
            portrait.ImageContent=sheet.image
            portrait.Parent=host
        else
            Icons.draw(host,"hero",code,ax,ay,d,d)
        end
    end
    '''+src[b:]
    a=src.index('if code ~= c.code')
    b=src.index('local px = stacked',a)
    src=src[:a]+'''if code~=c.code or c.diameter~=a then
                if c.face then c.face:Destroy() c.face=nil end
                c.code,c.diameter=code,a
                if code then
                    c.face=place(box(c.art,"HeroArt",night),0,0,a,a)
                    c.face.BackgroundTransparency=1
                    drawHero(c.face,code,0,0,a)
                end
            end
        end
        '''+src[b:]
    src=src.replace('local selected = {}','''if artSide~=state.side then
            release()
            artSide=state.side
        end
        local selected = {}''')
    a=src.index('local nextKey = state.side..tier')
    b=src.index('cols=math.clamp',a)
    src=src[:a]+src[b:]
    a=src.index('if image then')
    b=src.index('place(label(b,v.name,ink,17',a)
    src=src[:a]+'''drawHero(art,code,ax,ay,d)
                '''+src[b:]
    assert src.count('Gallery.art(')==1 and 'Pieces.preview' not in src and 'artSide~=state.side' in src
    return src

if name=='DuelDraft':
    s=illustrated_slots(style_draft(s))
    change('root.Visible = state.phase=="draft"', '''root.BackgroundTransparency=state.editor and .72 or 0
        root.Visible = state.phase=="draft"''')
elif name=='DuelClient':
    change('if phase=="draft" then draft(s) return end','''if phase=="draft" then
        leave.Visible=not s.editor
        draft(s)
        return
    end''')

if name=='DuelDraft':
    change('rgb(22,30,90), rgb(38,57,134)','rgb(14,21,58), rgb(23,36,82)')
    change('rgb(131,151,217)','rgb(80,102,158)')
    change('local page,slot,state = 1,1,nil','''local page,slot,state = 1,1,nil
    local pinned=false
    local function goldTrim(b)
        local inset=box(b,"GoldInset",night)
        inset.BackgroundTransparency=1
        inset.Position=UDim2.fromOffset(4,4)
        inset.Size=UDim2.new(1,-8,1,-8)
        Instance.new("UICorner",inset).CornerRadius=UDim.new(0,4)
        local stroke=Instance.new("UIStroke",inset)
        stroke.Color=gold
        stroke.Transparency=.32
        return inset
    end''')
    a=s.index('for i=1,3 do\n',s.index('local function switch('))
    b=s.index('local buttons = {}',a)
    s=s[:a]+'''local function focusSlot(i)
        slot,pinned=i,true
        refresh(false)
    end
    local remove=box(squad,"RemoveHero",rgb(85,26,51),rgb(218,128,145),function()
        local team=state.teams[state.side]
        local current=team.heroes[slot]
        if current and not team.ready then
            pinned=false
            send("pick",current.code)
        end
    end)
    local removeLabel=label(remove,"Remove",ink,14,center)
    removeLabel.Size=UDim2.fromScale(1,1)
    for i=1,3 do
        local b=box(squad,"Hero"..i,slate,edge,function()
            if state.teams[state.side].heroes[i] then
                focusSlot(i)
            else
                pinned=false
                switch(1)
            end
        end)
        local art=box(b,"Portrait",night,edge)
        local badge=box(b,"Number",panel,gold)
        local number=label(badge,tostring(i),gold,15,center)
        number.Size=UDim2.fromScale(1,1)
        cards[i]={b=b,art=art,badge=badge,number=number,trim=goldTrim(b),
            name=label(b,"",ink,20),stats=label(b,"",rgb(207,223,255),16)}
    end
    '''+s[b:]
    change('slot = math.clamp(slot,1,math.max(1,#heroes))','''if artSide~=state.side or slot>#heroes then pinned=false end
        slot = math.clamp(slot,1,math.max(1,#heroes))
        local replacing=#heroes==3 or pinned
        local destination=replacing and slot or #heroes+1''')
    change('local head = compact and 25 or 34','local head = compact and 33 or 42')
    change('place(heading,10,2,sw-20,head-4)','''local rw=math.min(108,math.floor(sw*.42))
        remove.Visible=hero~=nil and not team.ready and page==1 and replacing
        removeLabel.Text="Remove "..slot
        place(remove,sw-rw-8,4,rw,head-9)
        place(heading,10,2,sw-20-(remove.Visible and rw or 0),head-4)''')
    a=s.index('local on = u and i==slot')
    b=s.index('if u then selected[u.code]=i end',a)
    s=s[:a]+'''local on=i==(page==1 and destination or slot)
            c.trim.Visible=on
            c.b.BackgroundColor3=on and rgb(76,43,145) or u and slate or panel
            c.b.UIStroke.Color=on and gold or edge
            c.b.UIStroke.Thickness=on and 2.5 or 1
            c.badge.BackgroundColor3=on and gold or panel
            c.number.TextColor3=on and night or ink
            c.name.TextColor3=on and gold or ink
            local a=math.max(1,stacked and math.min(ch-46,cw-16) or math.min(ch-16,math.floor(cw*.38)))
            c.art.Visible=u~=nil
            place(c.art,stacked and (cw-a)/2 or 8,stacked and 7 or (ch-a)/2,a,a)
            local n=math.clamp(math.floor(ch*.28),17,26)
            place(c.badge,6,6,n,n)
            local tx=stacked and 6 or a+16
            local tw=cw-tx-7
            place(c.name,tx,stacked and ch-38 or ch*.16,tw,stacked and 17 or ch*.35)
            place(c.stats,tx,stacked and ch-21 or ch*.52,tw,stacked and 14 or ch*.29)
            c.name.TextXAlignment=stacked and center or Enum.TextXAlignment.Left
            c.stats.TextXAlignment=c.name.TextXAlignment
            c.name.Text=u and u.name or (on and "Pick hero" or "Open slot")
            c.stats.Text=u and (u.maxHp.." HP   "..u.maxMp.." MP") or ""
            '''+s[b:]
    change('b.UIStroke.Color = i==page and gold or edge','''b.UIStroke.Color = i==page and gold or edge
            b.UIStroke.Thickness=i==page and 2 or 1
            b:FindFirstChildOfClass("TextLabel").TextColor3=i==page and gold or ink''')
    change('v.button.UIStroke.Color = on and gold or edge','''v.button.UIStroke.Color = on and gold or edge
                v.button.UIStroke.Enabled=on
                v.button.BackgroundTransparency=on and .12 or .62''')
    change('"Choose 3 in battle order. Tap again to remove."','''(replacing and ("Replacing slot "..slot.."   •   "..hero.name) or ("Choose a hero for slot "..destination))''')
    change('scrollKey(),slot,table.concat','scrollKey(),slot,destination,table.concat')
    a=s.index('local canPick=not team.ready')
    b=s.index('local art=place(box(b,"Portrait"',a)
    s=s[:a]+'''local canPick=not team.ready and not v.locked
                local b=entry(code,pick,function()
                    if pick then
                        focusSlot(pick)
                    elseif canPick then
                        if replacing then send("replace",slot,code)
                        else send("pick",code) end
                    end
                end)
                b.AutoButtonColor=canPick or pick~=nil
                b.UICorner.CornerRadius=UDim.new(0,9)
                b.UIStroke.Color=pick and gold or edge
                b.UIStroke.Thickness=pick and 2 or 1
                '''+s[b:]
    a=s.index('local strip=place(box(b,"State"')
    b=s.index('elseif page==2 then',a)
    s=s[:a]+'''local status=pick and ("Slot "..pick) or v.locked and "Locked"
                    or team.ready and "Ready" or replacing and ("Replace "..slot) or "Select hero"
                place(label(b,status,pick and gold or canPick and lit or dim,14,center),3,row-29,cell-6,23)
            end
        '''+s[b:]
