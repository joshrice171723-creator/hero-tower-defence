-- Hero Wars | Guide 19.2. The same ink, lettering, joint poses and portrait crop as the film.
-- One motion layer. The owner destroys all allocated textures on release or cancellation.
local S=script.Parent
local Rep=game:GetService("ReplicatedStorage")
local Codec=game:GetService("EncodingService")
local Assets=game:GetService("AssetService")
local U=require(S.SeriesUI)
local R=require(S.ReelRegions)
local Tiers=require(Rep.Shared.HeroTiers)
local V,P=Vector2.new,UDim2.fromScale
local rgb=Color3.fromRGB
local sugar=rgb(255,245,212)
local ink=rgb(14,8,31)
local A={}
local function box(p,n,x,y,w,h,tint,z,r)
    return U.make("Frame",p,n,{BackgroundColor3=tint or ink,BackgroundTransparency=if tint then 0 else 1,
        Size=P(w,h),Position=P(x,y),AnchorPoint=V(.5,.5),BorderSizePixel=0,ZIndex=z or 1,Rotation=r or 0})
end
A.box=box
local function text(p,n,caption,x,y,w,h,tint,z)
    local label=U.make("TextLabel",p,n,{Text=caption,BackgroundTransparency=1,TextColor3=tint,TextScaled=true,
        Font=Enum.Font.GothamBlack,AnchorPoint=V(.5,.5),Position=P(x,y),Size=P(w,h),ZIndex=z})
    U.make("UIStroke",label,"Ink",{Color=ink,Thickness=2.6,LineJoinMode=Enum.LineJoinMode.Round})
    return label
end
A.text=text
local function decode(data)
    return Codec:DecompressBuffer(Codec:Base64Decode(buffer.fromstring(data)),Enum.CompressionAlgorithm.Zstd)
end
local function allocate(q,w,h,data,isCard)
    local dim=V(w,h)
    assert(buffer.len(data)==4*w*h)
    local image=assert(Assets:CreateEditableImage({Size=dim}))
    table.insert(if isCard then q.cards else q.images,image)
    image:WritePixelsBuffer(V(),dim,data)
    return Content.fromObject(image)
end
local frozen={}
local function bytes(kind)
    local spec=R[kind]
    local chunks={}
    for i=0,spec[3]-1 do chunks[i+1]=require(S["Reel"..kind..i]) end
    return decode(table.concat(chunks))
end
function A.prepare()
    for _,kind in {"Ink","Actor"} do
        if frozen[kind] then continue end
        local spec=R[kind]
        local shape=V(spec[1],spec[2])
        local pixels=bytes(kind)
        local tmp=Assets:CreateEditableImage({Size=shape})
        if not tmp then return end
        local ok,state,value=pcall(function()
            tmp:WritePixelsBuffer(V(),shape,pixels)
            return Assets:CreateDataModelContentAsync(Content.fromObject(tmp))
        end)
        tmp:Destroy()
        if ok and state==Enum.CreateContentResult.Success and value
            and value.SourceType==Enum.ContentSourceType.Opaque then frozen[kind]=value end
    end
end
local function load(q,kind)
    if frozen[kind] then return frozen[kind] end
    local ok,pixels=pcall(function()
        local s=R[kind]
        return allocate(q,s[1],s[2],bytes(kind))
    end)
    if ok then return pixels end
    q.gui:SetAttribute("Missing"..kind,true)
    return nil
end
local names={duel="TAG DUEL",ring="SMASH",slayer="SLAYER",winner="WINNER!",defeat="YOU LOST!",draw="DRAW",versus="VS"}
local function stamp(q,p,k,x,y,w,h,z,r)
    local s=R[k]
    if not q.ink then
        if names[k] then return text(p,k,names[k],x,y,w,h,sugar,z) end
        local o=box(p,k,x,y,w,h,if k=="halftone" then rgb(35,23,73) else nil,z,r)
        return o
    end
    return U.make("ImageLabel",p,k,{ImageContent=q.ink,BackgroundTransparency=1,
        ImageRectOffset=V(s[1],s[2]),ImageRectSize=V(s[3],s[4]),AnchorPoint=V(.5,.5),
        Size=P(w,h),Position=P(x,y),Rotation=r or 0,ZIndex=z})
end
A.stamp=stamp
function A.new(gui,what,kind,reduced)
    local q={what=what,kind=kind,images={},textures={},faces=0,reduce=reduced,begin=os.clock()}
    q.gui=U.layer(gui,"Comic"..what,67)
    q.gui.ScreenInsets=Enum.ScreenInsets.None
    q.gui.ClipToDeviceSafeArea=false
    q.gui:SetAttribute("Mode",kind)
    q.gui:SetAttribute("HoldSeconds",10)
    q.ink=load(q,"Ink")
    q.root=box(q.gui,"Camera",.5,.5,1,1,nil,1)
    q.canvas=box(q.root,"Frame",.5,.5,1,1,nil,3)
    -- Explicit fit leaves room for maximum impact recoil, including on wide phones.
    local function fit()
        local v=q.root.AbsoluteSize
        if not v or v.X<1 or v.Y<1 then return end
        -- Preserve the approved widescreen reference for every other mode.
        -- Smash's introductory comic can use its own vertical composition.
        local portraitClash=what=="Clash" and kind=="ring" and v.Y>v.X
        local changed=q.portraitClash~=portraitClash
        q.portraitClash=portraitClash
        local cw,ch=if portraitClash then 756 else 1344,if portraitClash then 1344 else 756
        local k=math.min(v.X/cw,v.Y/ch)
        q.canvas.Size=P(cw*k/v.X,ch*k/v.Y)
        if changed and q.refreshClashLayout then q.refreshClashLayout() end
    end
    fit()
    q.fitConnection=q.root:GetPropertyChangedSignal("AbsoluteSize"):Connect(fit)
    q.back=stamp(q,q.root,"halftone",.5,.5,1.06,1.08,1)
    q.wipe=stamp(q,q.gui,"sweep",-.4,.5,.133,1.92,11,36.9)
    q.wipe.Visible=false
    return q
end
-- Prep may correct the VS lineup. Only the portraits belong to a roster.
-- The background and the host stay alive until the whole plate closes.
local function releaseCards(q)
    if q.cards then
        for _,image in q.cards do image:Destroy() end
        table.clear(q.cards)
    end
    table.clear(q.textures)
    q.high=nil
    q.sheets=nil
    q.hdCount=0
end
function A.release(q)
    if not q then return end
    if q.fitConnection then q.fitConnection:Disconnect() end
    if q.frame then q.frame:Disconnect() end
    q.released=true
    q.gui:Destroy()
    for _,image in q.images do image:Destroy() end
    table.clear(q.images)
    releaseCards(q)
end
-- Only materialize the six (or eight) cards in this match. Temporary
-- modules avoid retaining the entire illustration catalogue as players rotate.
-- Each 96-pixel square has a 256-entry RGBA palette. The 384-square
-- index plane follows all sixteen palettes. Expand only the visible strip
-- of the card, directly into its final buffer, one palette span at a time.
local CARD_PLANE=16*256*4
local CARD_BYTES=CARD_PLANE+384*384
local function cardSpan(out,at,raw,y,x,count)
    local line=CARD_PLANE+y*384
    local row=math.floor(y/96)*4096
    local bias=(at-x)*4
    local last=x+count-1
    for tile=math.floor(x/96),math.floor(last/96) do
        local palette=row+tile*1024
        local finish=math.min(last,tile*96+95)
        for i=x,finish do
            local index=buffer.readu8(raw,line+i)
            buffer.writeu32(out,bias+i*4,buffer.readu32(raw,palette+index*4))
        end
        x=finish+1
    end
end
local function atlas(code)
    local source=script:FindFirstChild("HD"..code)
    if not source then return nil end
    local block=source:Clone()
    block.Parent=script
    local ok,payload=pcall(require,block)
    block:Destroy()
    if ok then
        local raw=decode(payload)
        if buffer.len(raw)==CARD_BYTES or buffer.len(raw)==384*384*4 then return raw end
    end
    return nil
end
local function portrait(q,code,standard)
    if code=="Vesp" then
        local raw=assert(require(S.VesperPreview).cardPixels())
        return raw,384,384,0
    end
    if not standard then
        local ok,raw=pcall(atlas,code)
        if ok and raw then return raw,384,384,0 end
    end
    local tier=Tiers.byCode[code]
    local kind=if tier=="Legendary" then "Legendary" elseif tier=="Pass" or tier=="Battle Pass" then "Pass" else nil
    if not kind then
        local free=require(S.PortraitData)
        local spec=assert(free[code..tostring(Tiers.team[code])] or free[code])
        return decode(spec[2]),spec[1],spec[1],0
    end
    local sheet="Premium"..(if Tiers.team[code]==1 then "Sun" else "Moon")..kind
    if not q.sheets[sheet] then
        local spec=require(S[sheet])
        q.sheets[sheet]={string.split(spec[1],","),decode(spec[2])}
    end
    local data=q.sheets[sheet]
    local tile=assert(table.find(data[1],code))-1
    return data[2],160,800,(math.floor(tile/5)*800+tile%5)*160
end
local function cut(q,code,w,h,lean,side,standard)
    local key=code.."/"..w.."/"..side
    if q.textures[key] then return q.textures[key],q.high[key] end
    local raw,size,pitch,first=portrait(q,code,standard)
    local indexed=size==384 and buffer.len(raw)==CARD_BYTES
    local ratio=size/math.max(w,h)
    local a,b=math.round(w*ratio),math.round(h*ratio)
    local sx=math.floor((size-a)*.5)
    local sy=math.floor((size-b)*.5)
    local buf=buffer.create(a*b*4)
    local slope=math.round(lean*ratio)
    local edge=math.max(2,math.round(7*ratio))
    local tint=if side==1 then 0xff52cdff else 0xffff8cdc
    local pale=0xffd4f5ff
    for y=0,b-1 do
        local boundary=slope*(1-y/(b-1))
        local start=math.floor(boundary)
        local fraction=boundary-start
        local stop=a-1-slope+math.ceil(boundary)
        local len=stop-start+1
        local base=y*a
        if indexed then
            cardSpan(buf,base+start,raw,y+sy,sx+start,len)
        else
            buffer.copy(buf,(base+start)*4,raw,(first+(y+sy)*pitch+sx+start)*4,len*4)
        end
        if y<edge or y>=b-edge then
            local tone=if y==0 or y==b-1 then pale else tint
            for x=start,stop do buffer.writeu32(buf,(base+x)*4,tone) end
        else
            for j=0,edge-1 do
                local tone=if j==0 then pale else tint
                buffer.writeu32(buf,(base+start+j)*4,tone)
                buffer.writeu32(buf,(base+stop-j)*4,tone)
            end
        end
        if fraction>.0001 then
            buffer.writeu8(buf,(base+start)*4+3,math.round((1-fraction)*255))
            buffer.writeu8(buf,(base+stop)*4+3,math.round(fraction*255))
        end
    end
    local pixels=allocate(q,a,b,buf,true)
    q.textures[key]=pixels
    q.high[key]=size==384
    if size==384 then
        q.hdCount=(q.hdCount or 0)+1
        q.gui:SetAttribute("HDLoaded",q.hdCount)
    end
    return pixels,size==384
end
local function tile(q,p,code,side,x,y,w,h,lean,z)
    local ok,pixels,hd=pcall(cut,q,code,w,h,lean,side)
    if not ok then ok,pixels=pcall(cut,q,code,w,h,lean,side,true) end
    local pos=P((x+w*.5)/1344,(y+h*.5)/756)
    if not ok then
        local t=require(Rep.Shared.Catalog).units[code]
        box(p,"Mount",pos.X.Scale,pos.Y.Scale,w*.89/1344,h*.88/756,if side==1 then rgb(95,20,49) else rgb(42,25,90),z)
        text(p,"Name",if t then t.name or code else code,pos.X.Scale,pos.Y.Scale,w*.8/1344,.048,sugar,z+1)
        return
    end
    for pass=0,1 do
        local d=if pass==0 then 17 else 0
        U.make("ImageLabel",p,if pass==0 then "Keyline" else "Strike_"..code,{ImageContent=pixels,
            ImageColor3=if pass==0 then ink else rgb(255,255,255),BackgroundTransparency=1,
            Size=P((w+d)/1344,(h+d)/756),AnchorPoint=V(.5,.5),Position=pos,ZIndex=z+pass})
    end
    -- At display resolution the film's slanted ruling stays sharp even at 1440p.
    local len=math.sqrt(h*h+lean*lean)
    local angle=math.deg(math.atan2(h,-lean))
    local function line(name,cx,cy,length,angle)
        for j=0,1 do
            local color=if j==1 then sugar elseif side==1 then rgb(255,205,82) else rgb(220,140,255)
            box(p,name,cx/1344,cy/756,length/1344,(if j==0 then 6 else 2)/756,color,z+2+j,angle)
        end
    end
    line("L",x+lean*.5,y+h*.5,len,angle)
    line("R",x+w-lean*.5,y+h*.5,len,angle)
    line("T",x+(w+lean)*.5,y,w-lean,0)
    line("B",x+(w-lean)*.5,y+h,w-lean,0)
    q.faces+=1
    if hd==true then q.highSlots+=1 end
end
-- A portrait layout repositions the same six already-allocated card textures.
-- Each wrapper maps the authored reference coordinates to a new placement with
-- uniform scale. No new EditableImage allocation or crop on rotation.
function A.layoutClashCards(q)
    for _,card in q.clashCards or {} do
        local host=card.host
        if not q.portraitClash then
            host.Size=P(1,1)
            host.Position=P(.5,.5)
        else
            local scale=if card.reserve==0 then (if card.count==1 then 352 else 320)/card.w else 174/card.w
            local targetX=if card.reserve==0 then 378 elseif card.reserve==1 then 110 else 646
            local targetY=if card.side==1 then 340 else 993
            local sw,sh=1344*scale/756,756*scale/1344
            host.Size=P(sw,sh)
            host.Position=P(targetX/756+(.5-card.cx/1344)*sw,targetY/1344+(.5-card.cy/756)*sh)
        end
    end
end
local function clashTile(q,team,code,side,slot,count,x,y,w,h,lean,z)
    if q.kind~="ring" then tile(q,team,code,side,x,y,w,h,lean,z) return end
    local group=box(team,"HeroSlot"..slot,.5,.5,1,1,nil,z)
    q.clashCards[#q.clashCards+1]={host=group,side=side,reserve=slot-1,count=count,
        cx=x+w*.5,cy=y+h*.5,w=w}
    tile(q,group,code,side,x,y,w,h,lean,z)
end
function A.lineup(q,rows)
    if q.released or not rows or not rows[1] or not rows[2] then return false end
    local count=if q.kind=="slayer" then 4 elseif q.kind=="ring" and #rows[1]==1 then 1 else 3
    if #rows[1]~=count or #rows[2]~=count then return false end
    for _,row in rows do for _,code in row do if not Tiers.byCode[code] then return false end end end
    local key=table.concat(rows[1],",").."/"..table.concat(rows[2],",")
    if q.roster==key then return true end
    if q.teams then
        for _,team in q.teams do team:Destroy() end
        releaseCards(q)
        q.gui:SetAttribute("HDLoaded",0)
        q.faces=0
    end
    q.cards=q.cards or {}
    q.sheets={}
    q.high=q.high or {}
    q.highSlots=0
    q.teams={}
    q.clashCards={}
    for i=1,2 do
        local right=i==2
        local origin=if right then 658 else -36
        local team=box(q.canvas,"Team"..i,.5,.5,1,1,nil,4)
        q.teams[i]=team
        for n=0,count-2 do
            if count==3 then
                clashTile(q,team,rows[i][n+2],i,n+2,count,origin+(if right then 440-58*n else 66-58*n),68+n*317,280,299,52,1)
            else
                clashTile(q,team,rows[i][n+2],i,n+2,count,origin+(if right then 480-39*n else 80-38*n),60+n*210,229,195,38,1)
            end
        end
        if count==1 then
            clashTile(q,team,rows[i][1],i,1,count,origin+(if right then 103 else 146),61,469,631,109,6)
        else
            clashTile(q,team,rows[i][1],i,1,count,origin+(if right then 15 else 259),61,446,631,109,6)
        end
    end
    A.layoutClashCards(q)
    q.sheets=nil
    q.roster=key
    q.gui:SetAttribute("Portraits",q.faces)
    q.gui:SetAttribute("HDSlots",q.highSlots)
    q.gui:SetAttribute("ExpectedSlots",2*count)
    q.gui:SetAttribute("Roster",key)
    return true
end
function A.splash(q)
    local colors={sugar,rgb(255,118,83),rgb(255,231,102),rgb(119,238,255),rgb(253,79,163)}
    q.rays={}
    for i=1,38 do
        local a=i*2.399963
        local o=box(q.canvas,"Spark",.5,.5,.01,.005,colors[1+i%5],8,math.deg(a))
        o.Visible=false
        q.rays[i]={o,math.cos(a),math.sin(a),.35+.34*(i*7%23)/23,.14*(i*9%17)/17}
    end
end
function A.spray(q,t)
    if q.reduce or q.spent then return end
    for _,r in q.rays do
        local o=r[1]
        local u=(t-r[5])/.77
        o.Visible=u>=0 and u<.96
        if o.Visible then
            local d=(.13+.94*(1-(1-u)^3))*r[4]
            o.Position=P(.5+r[2]*d*.86,.48+r[3]*d+.26*u*u)
            o.Size=P(.027*(1-u),.004*(1-u))
        end
    end
    if t>1 then q.spent=true end
end
function A.rider(q,reverse,large)
    q.reverse,q.large=reverse,large
    local content=load(q,"Actor")
    if not content then return end
    q.cel=U.make("ImageLabel",q.canvas,"TavernRaptor",{BackgroundTransparency=1,ImageContent=content,
        AnchorPoint=V(if reverse then 158/340 else 182/340,.95),ResampleMode=Enum.ResamplerMode.Pixelated,
        ImageRectSize=V(if reverse then -340 else 340,200),Size=P(.25,.27),ZIndex=10})
    q.sparkles={}
    for i=1,7 do
        q.sparkles[i]=stamp(q,q.canvas,"glint",.5,.5,.02,.023,9)
        if q.ink then q.sparkles[i].ImageColor3=if i%2==0 then rgb(255,207,81) else rgb(154,247,255) end
    end
end
local function unit(t) return math.clamp(t,0,1) end
function A.perform(q,t,jaw)
    local actor=q.cel
    if not actor then return end
    local air=if q.reduce then 1 else unit((t-.035)/.54)
    local rise=4*air*(1-air)
    local hop=if q.reduce then 0 else unit((t-4.55)/.72)
    local spring=4*hop*(1-hop)
    local z=(if q.large then 1.42 else 1.06)-.08*hop
    local x=if q.large then 316 else 212
    x=(x-52*(1-air)+97*(.5-.5*math.cos(math.pi*hop)))/1344
    if q.reverse then x=1-x end
    local y=(741+260*(1-air)-119*rise-96*spring)/756
    if not q.reduce then y+=.0035*math.sin(t*5.8) end
    local lose=q.outcome=="defeat"
    if lose and not q.reduce then
        local recoil=unit((t-.62)/.28)*(1-unit((t-1.24)/.44))
        y+=recoil*.019
        actor.Rotation=(if q.reverse then -1 else 1)*7*recoil
    end
    local face=if t<.99 then 0 elseif t<1.52 then 1 elseif t<2.75 then 2 else 3
    if t>3.1 and not q.reduce then face=if math.cos(t*2.5)>.66 then 2 else 3 end
    local k=3+face*3+(if jaw>6 then 2 elseif jaw>1 then 1 else 0)
    if air<1 or spring>.25 then k=if rise+spring>.68 then 1 else 0
    elseif not q.reduce and (t<.678 or hop==1 and t<5.36) then k=2 end
    if lose and not q.reduce and t>.96 and t<1.35 then k=2 end
    if q.pose~=k then
        q.pose=k
        actor.ImageRectOffset=V((k%3+(if q.reverse then 1 else 0))*340,math.floor(k/3)*200)
    end
    actor.Size=P(z*340/1344,z*200/756)
    actor.Position=P(x,y)
    for i,o in q.sparkles do
        local p=math.max(rise,spring)
        o.Visible=p>.02
        if o.Visible then
            o.Position=P(x+(i-4)*.034*p,y-(.026+.020*math.sin(i*4+t*6))*p)
            o.Size=P(.022*p,.035*p)
        end
    end
end
return A
