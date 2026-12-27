local Prices=require(script.Parent.ShopPrices)
-- Lobby-only roster. One small atlas plus the current detailed portrait.
local S=game:GetService("ReplicatedStorage").Shared
local C=require(S.Catalog)
local T=require(S.HeroTiers)
local U=require(script.Parent.FrostUI)
local Gallery={}
local rgb=Color3.fromRGB
local px=UDim2.fromOffset
-- One authored atlas per visible roster. A missing image allocation uses the ID-specific vector face.
local function portraits(ids,faces)
    local texture,content
    local ok=pcall(function()
        local codec=game:GetService("EncodingService")
        local size=Vector2.new(400,80*math.ceil(#ids/5))
        local pixels=buffer.create(size.X*size.Y*4)
        for i,id in ids do
            local tile=faces[id]
            assert(tile[1]==160)
            local data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(tile[2])),Enum.CompressionAlgorithm.Zstd)
            local offset=((i-1)%5)*80+math.floor((i-1)/5)*80*400
            for y=0,79 do
                for x=0,79 do
                    buffer.writeu32(pixels,(offset+y*400+x)*4,buffer.readu32(data,(y*160+x)*8))
                end
            end
        end
        texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
        texture:WritePixelsBuffer(Vector2.zero,size,pixels)
        content=Content.fromObject(texture)
    end)
    if not ok and texture then texture:Destroy() texture=nil end
    return texture,content
end

-- One shared, lazily loaded sheet per visible premium tab. Validate code
-- order, dimensions and alpha-ready RGBA before binding any card.
local function galleryArt(ids,faces,side,tier)
    if tier~="Free" then
        local sheet,content
        local ok=pcall(function()
            local name="Premium"..(side==1 and "Sun" or "Moon")..tier
            local source=assert(script.Parent:FindFirstChild(name))
            local spec=require(source)
            assert(spec[1]==table.concat(ids,","))
            local codec=game:GetService("EncodingService")
            local size=Vector2.new(800,160*math.ceil(#ids/5))
            local rgba=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(spec[2])),Enum.CompressionAlgorithm.Zstd)
            assert(buffer.len(rgba)==size.X*size.Y*4)
            sheet=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
            sheet:WritePixelsBuffer(Vector2.zero,size,rgba)
            content=Content.fromObject(sheet)
        end)
        if ok and content then return sheet,content,160 end
        if sheet then sheet:Destroy() end
    end
    local atlas,image=portraits(ids,faces)
    return atlas,image,80
end

-- Gallery and walk-up cards share a single selection and preview controller.
Gallery.art=galleryArt
function Gallery.open(layer,W,H,team,close,faces,freeFirst,offer,portrait,summary,refresh,initial,social,scale)
    local w,h=math.min(W-28,1160),math.min(H-30,705)
    local small=w<740
    local target=game:GetService("UserInputService").TouchEnabled and math.clamp(math.ceil(44/(scale or 1)),44,80) or 0
    local hh=(social and freeFirst) and 68 or small and 110 or math.clamp(math.floor(h*.12),62,77)
    local tabY=math.max(56,target+5)
    hh=math.max(hh,small and (tabY+math.max(target,44)+7) or target+12)
    local lw=math.floor(w*(small and .44 or .33))
    local bx,top=lw+29,hh+12
    local rw,bh=w-bx-11,h-top-11
    local navy,deep,gold,cyan=rgb(9,18,30),rgb(26,46,67),rgb(255,211,118),rgb(109,231,255)
    local edge=rgb(63,103,153)
    local panel=U.panel(layer,"HeroShop",(W-w)/2,(H-h)/2,w,h,navy,gold)
    panel.Active,panel.ZIndex=true,14
    U.shade(panel,deep,navy)
    local function text(root,str,x,y,a,b,sz,color,bold)
        return U.textAt(root,str,x,y,a,b,sz,color,bold and Enum.Font.GothamBold or Enum.Font.GothamMedium)
    end
    local function button(root,str,x,y,a,b,fn,bg,fg,sz)
        local v=U.button(root,str,x,y,a,b,fn,bg,fg,sz)
        v.Caption.Font=Enum.Font.GothamBold
        v.UIStroke.Color=edge
        return v
    end
    local header=U.round(U.rect(panel,"Header",3,3,w-6,hh-3,deep),14)
    U.shade(header,rgb(117,58,48),deep)
    U.rect(header,"Edge",4,hh-5,w-14,2,U.edge)
    U.gem(panel,w/2,0,16,U.frost)
    U.gem(panel,w/2,h,14,U.frost)
    U.rect(panel,"Divider",lw+18,hh+3,2,h-hh-6,U.card)
    local right=math.max(target,math.min(51,hh-13))
    local x=button(header,"×",w-right-14,small and 0 or (hh-right)/2-2,right,right,close,rgb(224,51,49),U.text,32)
    x.Name="Close" x.UIStroke.Color=rgb(255,162,126) x.UIStroke.Thickness=2
    local tw,cap=small and w-right-30 or lw,small and 52 or hh-5
    local pickOnly=social and freeFirst
    text(header,pickOnly and (team==1 and "Light heroes" or "Dark heroes") or "Hero Shop",9,2,tw,cap*.56,small and 21 or 25,U.text,true)
    local scope=text(header,"",9,cap*.55,tw,cap*.43,15,U.text)
    local side,tier=team,T.byCode[initial] or (freeFirst and "Free" or "Pass")
    local gallery={shade=panel,team=team}
    local tabs,cards={},{}
    local atlas,image,grid,details,selected,cellSize
    local atlasKey,requestNo=nil,0
    local function socialSheetKey(side,tier,list)
        return tostring(side).."/"..tier.."/"..table.concat(list,",")
    end
    local redraw
    panel.Destroying:Connect(function() if atlas then atlas:Destroy() atlas=nil end end)
    local offset=small and 9 or bx-4
    local usable=(small and w-20 or w-right-27-offset)-24
    local filters={{"Free","Free",.16},{"Pass","Battle Pass",.26},{"Legendary","Legendary",.26},{1,"Light",.145},{2,"Dark",.175}}
    if social then
        filters=pickOnly and {} or {{"Free","Free",.15},{"Pass","Pass",.16},{"Legendary","Legendary",.31},{1,"Light",.19},{2,"Dark",.19}}
    end
    for _,tab in filters do
        local id,caption=tab[1],tab[2]
        local width=math.floor(usable*tab[3])
        tabs[id]=button(header,caption,offset,small and tabY or (hh-math.max(target,44)-3)/2,width,math.max(target,44),function()
            if type(id)=="number" then side=id else tier=id end
            redraw()
            refresh()
        end,navy,U.text,16)
        offset+=width+6
    end
    local ah=math.max(target,math.clamp(math.floor(bh*.118),48,66))
    local function submit()
        if offer.intent=="choose" then
            offer.activate()
            close()
        elseif offer.intent=="preview" then offer.activate() end
    end
    local action=button(panel,"",10,h-11-ah,lw,ah,submit,U.card,U.text,21)
    local half=(lw-6)/2
    local yes=button(panel,"Confirm",10,h-11-ah,half,ah,offer.confirm,U.mint,navy,17)
    local no=button(panel,"Cancel",16+half,h-11-ah,half,ah,offer.close,deep,U.text,17)
    local status=text(panel,"",9,h-51-ah,lw,39,16,gold,true)
    local function tileAt(parent,id,i,x,y,d)
        local tile=U.rect(parent,"Portrait_"..id,x,y,d,d,nil,"ImageLabel")
        tile.ImageRectSize=Vector2.new(cellSize,cellSize)
        tile.ImageRectOffset=Vector2.new((i-1)%5*cellSize,math.floor((i-1)/5)*cellSize)
        tile.ImageContent=image
        if cellSize==160 then U.round(tile,7) end
    end
    local function choose(id)
        selected=id
        if details then details:Destroy() end
        details=U.scroll(panel,9,top,lw,bh-ah-43)
        details.Name="Details"
        local width=lw-9
        local height=math.clamp(math.floor(bh*.33),88,185)
        local host=U.round(U.rect(details,"Face",0,0,width,height,navy),11)
        U.shade(host,side==1 and rgb(85,57,44) or rgb(53,45,102),rgb(3,10,28))
        local d=math.min(height-4,width-4)
        if cellSize==160 then
            tileAt(host,id,table.find(T.groups[side][tier],id),(width-d)/2,2,d)
        else
            portrait(host,id,side,(width-d)/2,2,d)
        end
        local def=C.units[id]
        local role,values,_,book=summary(def)
        text(details,def.name,0,height+3,width,26,22,U.text,true)
        text(details,role:gsub("  %[%?%]",""):gsub("Primary: ",""),0,height+29,width,22,16,gold,true)
        text(details,values,0,height+52,width,24,16,U.text,true)
        local y=height+82
        for _,spell in book do
            local desc=spell.desc or spell.target or ""
            local bodySize=math.clamp(math.ceil(13/(scale or 1)),14,21)
            local measured=game:GetService("TextService"):GetTextSize(desc,bodySize,Enum.Font.GothamMedium,Vector2.new(width-22,1000))
            local dh=math.max(20,measured.Y+4)
            local row=U.round(U.rect(details,"Ability",1,y,width-2,dh+30,deep),7)
            U.gem(row,12,14,9,U.frost)
            U.textAt(row,spell.name,25,2,width-33,23,16,U.text,Enum.Font.GothamBold,"left")
            U.textAt(row,desc,10,25,width-22,dh,bodySize,U.muted,Enum.Font.GothamMedium,"left",true)
            y+=dh+34
        end
        details.CanvasSize=px(0,y)
        for code,c in cards do
            local active=code==id
            c.line.Color=active and cyan or edge
            c.line.Thickness=active and 2 or 1
            c.cell.BackgroundColor3=active and U.card or deep
            c.check.Visible=active
        end
    end
    redraw=function()
        header.UIGradient.Color=ColorSequence.new(side==1 and rgb(117,58,48) or rgb(76,57,129),deep)
        for key,tab in tabs do
            local on=key==side or key==tier
            tab.BackgroundColor3=on and U.card or navy
            tab.UIStroke.Color=on and cyan or edge
            tab.Caption.TextColor3=on and cyan or U.text
        end
        if details then details:Destroy() details=nil end
        if grid then grid:Destroy() end
        if not social and atlas then atlas:Destroy() end
        table.clear(cards)
        local list=T.groups[side][tier]
        if social then
            -- Keep only the current full-quality sheet. Cards and ownership
            -- labels still refresh independently of the shared artwork.
            requestNo+=1
            local key=socialSheetKey(side,tier,list)
            if key~=atlasKey or not atlas or not image or (tier~="Free" and cellSize~=160) then
                local request=requestNo
                if atlas then atlas:Destroy() end
                atlas,image,atlasKey=nil,nil,nil
                local nextAtlas,nextImage,nextSize=galleryArt(list,faces,side,tier)
                -- A first require may yield across a tab change or close.
                if request~=requestNo or not panel.Parent or key~=socialSheetKey(side,tier,T.groups[side][tier]) then
                    if nextAtlas then nextAtlas:Destroy() end
                    return
                end
                atlas,image,cellSize,atlasKey=nextAtlas,nextImage,nextSize,key
            end
        else
            atlas,image,cellSize=galleryArt(list,faces,side,tier)
        end
        local cols=math.clamp(math.floor(rw/(target>55 and 164 or 127)),2,4)
        local gap=7
        local cw=math.floor((rw-7)/cols)-gap
        local ch=math.clamp(math.floor((bh-6)/math.ceil(#list/cols))-gap,136,217)
        grid=U.scroll(panel,bx,top,rw,bh)
        grid.Name="Offers"
        grid.CanvasSize=px(0,6+math.ceil(#list/cols)*(ch+gap))
        for i,id in list do
            local x=3+((i-1)%cols)*(cw+gap)
            local y=3+math.floor((i-1)/cols)*(ch+gap)
            local cell=U.round(U.rect(grid,id,x,y,cw,ch,deep,"TextButton"),13)
            cell.Text="" cell.AutoButtonColor=false
            local line=U.stroke(cell,edge,1)
            local art=U.round(U.rect(cell,"Portrait",4,4,cw-8,ch-79,navy),10)
            U.shade(art,tier=="Legendary" and rgb(90,57,42) or rgb(28,57,93),rgb(3,10,26))
            local d=math.min(cw-10,ch-81)
            local ax,ay=(cw-8-d)/2,(ch-79-d)/2
            if image then
                tileAt(art,id,i,ax,ay,d)
            else
                require(script.Parent.Icons).draw(art,"hero",id,ax,ay,d,d)
            end
            local check=text(cell,"✓",cw-26,4,22,22,18,navy,true)
            check.BackgroundColor3=cyan check.BackgroundTransparency=0 U.round(check,8)
            text(cell,C.units[id].name,3,ch-74,cw-6,23,18,U.text,true)
            local price=text(cell,"",3,ch-51,cw-6,21,16,gold,true)
            local strip=U.round(U.rect(cell,"State",5,ch-29,cw-10,24,navy),7)
            U.stroke(strip,edge,1)
            local access=text(strip,"",1,0,cw-12,24,14,U.text)
            cards[id]={cell=cell,line=line,check=check,price=price,access=access}
            cell.Activated:Connect(function()
                if selected~=id then choose(id) refresh() end
            end)
        end
        choose(table.find(list,initial) and initial or list[1])
        initial=nil
    end
    function gallery.step(seat,s)
        local rights=s.queue and s.queue.collection
        local preview=game:GetService("RunService"):IsStudio() and rights and rights.test
        local taken={}
        for _,p in s.players do if p.code then taken[p.code]=true end end
        local viewOnly=side~=seat.pen
        local shop=social and not pickOnly and tier~="Free" and not preview and rights and rights.passIds
            and not T.available(selected,rights,false) and s.queue.position==0
        local allowed=shop or (not social and not viewOnly and not taken[selected] and not (s.queue and s.queue.position>0))
        offer.update(allowed and selected or nil,seat,s,true)
        local free=tier=="Free"
        local faction=side==1 and "Light" or "Dark"
        local function quote(id)
            if free then return "Free  ·  Lv 1" end
            if preview then return tier=="Pass" and "250 Robux" or "100 Robux" end
            return Prices.hero(rights,id,side,tier=="Pass") or "Price unavailable"
        end
        local price=quote(selected)
        scope.Text=social and free and "Free · Browse only" or pickOnly and "Free · Choose one" or free and "Choose your hero" or (tier=="Pass" and faction.." Pass · 10 heroes" or "Single hero")..(preview and "  ·  Studio preview" or "")
        for id,c in cards do
            local open=T.available(id,rights,s.mode=="Enemy")
            c.price.Text=quote(id)
            c.access.Text=taken[id] and "Taken" or not open and "Locked" or free and "Available" or preview and "Test unlock" or "Owned"
            c.access.TextColor3=taken[id] and U.muted or open and U.mint or U.text
        end
        local asking=offer.confirming
        action.Visible,yes.Visible,no.Visible=(not social or (shop and offer.intent=="preview") or false) and not asking,asking,asking
        yes.Caption.Text=offer.pending and "Checking…" or "Confirm"
        local blocked=social and not shop and "Browse only" or viewOnly and not shop and "Change team first" or taken[selected] and "Taken" or not allowed and "In queue"
        action.Caption.Text=blocked or offer.intent=="choose" and "Select hero" or offer.intent=="preview"
            and (tier=="Pass" and "Buy "..faction.." Pass" or "Unlock hero") or "Locked"
        action.BackgroundColor3=offer.intent=="choose" and U.card or offer.intent=="preview" and U.mint or deep
        action.Caption.TextColor3=offer.intent=="preview" and navy or U.text
        status.Text=not preview and offer.intent=="preview" and price.." · Permanent" or asking and price.."  ·  0 Robux charged" or blocked and (social and free and "Pick after joining" or blocked) or offer.retry and "No unlock received · Retry"
            or offer.intent=="choose" and (free and "Lv 1  ·  Free" or preview and "Unlocked this session" or "Owned")
            or offer.intent=="preview" and price.."  ·  Preview" or "Unavailable"
    end
    redraw()
    return gallery
end
return Gallery
