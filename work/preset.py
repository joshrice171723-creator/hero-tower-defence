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
