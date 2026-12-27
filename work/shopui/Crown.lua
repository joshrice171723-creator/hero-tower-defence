-- Hand-built flat relief for the battle HUD. Static GUI geometry, no assets or render loop.
local U=require(script.Parent:WaitForChild("FrostUI"))
local Crown={}
local rgb,box=Color3.fromRGB,U.rect
local ink,white,glacier,slate=rgb(4,10,19),rgb(255,255,255),rgb(176,229,255),rgb(52,83,117)
local sun={
	light=rgb(255,244,185),edge=rgb(255,191,72),shadow=rgb(122,56,11),
	stone=rgb(255,142,6),fire=rgb(219,62,12),field=rgb(57,34,17),steel=rgb(91,65,34),
}
local moon={
	lunar=true,light=rgb(223,249,255),edge=rgb(139,202,255),shadow=rgb(52,76,140),
	stone=rgb(168,103,255),fire=rgb(70,25,205),field=rgb(27,21,67),steel=rgb(55,66,133),
}
function Crown.team(t)
	return t==2 and moon or sun
end

-- The two designs share one small local atlas, using ShopIllustration's RGBA path.
-- Fall back to the GUI relief if decoding, allocation or display is unavailable.
local texture,content,consumers,retryAt=nil,nil,0,0
local function openAtlas()
	local codec=game:GetService("EncodingService")
	local packed=require(script.Parent.CrownArt)
	local data=codec:DecompressBuffer(codec:Base64Decode(buffer.fromstring(packed)),Enum.CompressionAlgorithm.Zstd)
	assert(buffer.len(data)==512*464*4)
	local size=Vector2.new(512,464)
	texture=assert(game:GetService("AssetService"):CreateEditableImage({Size=size}))
	texture:WritePixelsBuffer(Vector2.zero,size,data)
	content=Content.fromObject(texture)
end
local function release()
	if consumers==0 and texture then
		texture:Destroy()
		texture,content=nil,nil
	end
end
local function plate(p,t,x,y,w,h,sx,sy,sw,sh,z)
	-- Retry only on a future plate request, never in a background loop.
	if not content and os.clock()<retryAt then return false end
	if not content and not pcall(openAtlas) then
		release()
		retryAt=os.clock()+10
		return false
	end
	local f=box(p,"EngravingAtlas",x,y,w,h,nil,"ImageLabel")
	f.ImageRectOffset=Vector2.new(sx,sy+(t.lunar and 208 or 0))
	f.ImageRectSize=Vector2.new(sw,sh)
	f.ImageContent=content
	f.Active=false
	f.ZIndex=z or 1
	consumers+=1
	f.Destroying:Connect(function()
		consumers-=1
		release()
	end)
	return true
end

-- Multi-stop reflections stay attached to the object when it is rotated.
local function enamel(f,colors,angle)
	local points={}
	for i,c in colors do points[i]=ColorSequenceKeypoint.new((i-1)/(#colors-1),c) end
	local g=Instance.new("UIGradient")
	g.Rotation=angle or 90
	g.Color=ColorSequence.new(points)
	g.Parent=f
	return f
end
local function slab(p,x,y,w,h,colors,r)
	local f=box(p,"Enamel",x,y,w,h,white)
	if r then U.round(f,r) end
	return enamel(f,colors)
end
local function rod(p,x,y,w,h,a,col,shade)
	local f=box(p,"Engraving",x-w/2,y-h/2,w,h,col)
	if shade then U.shade(f,col,shade) end
	f.Rotation=a
	return f
end
local function orb(p,x,y,d,col,b)
	local f=U.round(box(p,"Cabochon",x-d/2,y-d/2,d,d,col),d/2)
	if b then U.shade(f,col,b,58) end
	return f
end
local function spark(p,x,y,d,c)
	rod(p,x,y,d,1,0,c)
	rod(p,x,y,1,d*1.4,0,c)
	rod(p,x,y,d*.31,d*.31,45,c)
end
local function jewel(p,x,y,d,t)
	rod(p,x,y,d,d,45,ink)
	rod(p,x,y,d*.88,d*.88,45,t.light,t.shadow)
	rod(p,x,y,d*.68,d*.68,45,t.fire,t.stone)
	rod(p,x,y-d*.11,d*.41,d*.41,45,white,t.stone)
end
-- Opposing half-planes give a pointed, faceted feather or hanging ice tooth.
local mask=NumberSequence.new({
	NumberSequenceKeypoint.new(0,0),NumberSequenceKeypoint.new(.49,0),
	NumberSequenceKeypoint.new(.51,1),NumberSequenceKeypoint.new(1,1),
})
local function wedge(p,x,y,w,h,angle,a,b)
	local f=U.shade(box(p,"Facet",x,y,w,h,a),a,b,angle)
	f.UIGradient.Transparency=mask
end
local function tooth(p,x,y,d)
	wedge(p,x-d*.22,y,d*.22,d,315,glacier,slate)
	wedge(p,x,y,d*.24,d,45,white,glacier)
end

local function seal(p,x,y,d,t)
	local r=d*.5
	if t.lunar then
		orb(p,x,y,d*.83,white,t.edge)
		orb(p,x+r*.31,y-r*.25,d*.7,t.field)
		spark(p,x+r*.5,y-r*.24,d*.45,t.light)
	else
		for i=0,3 do rod(p,x,y,d*.13,d,i*45,t.edge,t.light) end
		orb(p,x,y,d*.69,t.shadow)
		orb(p,x,y,d*.56,t.light,t.stone)
	end
end

-- A spreading sun eagle or a pair of upswept lunar blades. The crest is not a button.
local function wings(p,x,y,s,t)
	local w=182*s
	if plate(p,t,x-w/2,y-w*.265,w,w*98/280,0,0,280,98) then return end
	for _,side in {-1,1} do
		local function quill(dx,dy,length,height,tilt,a,b)
			rod(p,x+side*dx*s,y+dy*s,length*s,height*s,-side*tilt,a,b)
		end
		if t.lunar then
			for i=0,2 do
				local dx,dy=23+17*i,3-i*3
				local tilt=60-i*12
				quill(dx,dy,37,10,tilt,ink)
				quill(dx,dy-1,34,7,tilt,t.light,t.shadow)
				quill(dx-1,dy-1,27,3,tilt,t.stone,t.fire)
			end
			quill(40,6,73,8,14,ink)
			quill(40,5,72,5,14,t.edge,t.shadow)
			spark(p,x+side*39*s,y-16*s,8*s,t.light)
		else
			for i=2,0,-1 do
				local dx,dy=43-7*i,1+i*7
				local len,tilt=70-16*i,17-i*4
				quill(dx,dy,len+2,10,tilt,ink)
				quill(dx,dy-1,len,7,tilt,t.light,t.shadow)
				quill(dx,dy-2,len-5,2,tilt,t.edge)
			end
			quill(20,0,48,7,47,t.shadow)
			quill(20,-2,46,5,47,t.light,t.edge)
		end
	end
	orb(p,x,y,36*s,ink)
	orb(p,x,y,33*s,t.light,t.shadow)
	orb(p,x,y,28*s,t.field)
	seal(p,x,y,25*s,t)
	jewel(p,x,y+17*s,10*s,t)
end

function Crown.console(p,w,h,t,breaks)
	slab(p,0,0,w,h,{t.field,rgb(19,35,55),rgb(9,20,35),ink})
	slab(p,0,0,w,10,{ink,t.light,t.edge,t.shadow,ink})
	slab(p,0,h-7,w,7,{ink,t.shadow,t.edge,ink})
	local count=math.ceil(w/(1.85*h))
	for i=1,count do
		local x0=math.floor(w*(i-1)/count)
		if not plate(p,t,x0,0,math.floor(w*i/count)-x0,h,320,100,192,108) then break end
	end
	for _,x in breaks do
		local bar=box(p,"Buttress",x-4,5,8,h-9,white)
		enamel(bar,{ink,t.shadow,t.light,t.steel,ink},0)
		jewel(p,x,6,17,t)
		jewel(p,x,h-6,12,t)
	end
	for _,side in {-1,1} do
		local x=side==1 and 0 or w
		local left=side==1
		local size=math.min(96,w*.12)
		if plate(p,t,left and x or x-size,-14,size,size*102/156,left and 0 or 156,102,156,102,2) then
			rod(p,x+side*2,h/2,4,h,0,t.edge,t.shadow)
			continue
		end
		local function edge(dx,y,len,ht,a,c,b)
			rod(p,x+side*dx,y,len,ht,a*side,c,b)
		end
		edge(3,h/2,7,h-6,0,t.light,t.shadow)
		edge(25,1,53,12,9,glacier,slate)
		edge(18,0,39,6,8,white,glacier)
		edge(15,14,36,6,-45,t.light,t.shadow)
		edge(13,h-14,32,6,45,t.light,t.shadow)
		tooth(p,x+side*9,1,22)
		tooth(p,x+side*25,4,11)
		tooth(p,x+side*43,6,7)
	end
end

function Crown.portrait(b,d,t)
	local r=d/2
	b.UICorner.CornerRadius=UDim.new(0,r)
	b.UIStroke.Color=t.shadow
	slab(b,-3,-3,d+6,d+6,{ink,t.edge,t.shadow,t.light,ink},r+3)
	orb(b,r,r,d-2,ink)
	orb(b,r,r,d-6,t.light,t.shadow)
	orb(b,r,r,d-10,ink)
	for _,side in {-1,1} do
		jewel(b,r+side*(r-2),r,math.min(13,d*.11),t)
	end
	local crest=box(b,"Heraldry",0,0,d,d)
	crest.ZIndex=2
	wings(crest,r,0,math.min(1.08,d/142),t)
end

function Crown.score(b,w,t,small)
	slab(b,0,0,w,40,{glacier,ink,slate,ink},6)
	slab(b,2,2,w*.36,36,{sun.steel,sun.field,ink},5)
	slab(b,w*.64-2,2,w*.36,36,{moon.steel,moon.field,ink},5)
	seal(b,21,20,25,sun)
	seal(b,w-21,20,26,moon)
	local clock=slab(b,w*.325,-3,w*.35,46,{slate,rgb(14,28,49),ink},7)
	U.stroke(clock,t.edge,1.5)
	if not small and plate(b,t,w/2-64,40,128,40,288,0,224,70) then return end
	if small then jewel(b,w/2,43,10,t)
	else
		for _,side in {-1,1} do
			rod(b,w/2+side*24,47,48,6,-side*13,t.light,t.shadow)
			rod(b,w/2+side*30,49,35,2,-side*16,t.edge)
		end
		jewel(b,w/2,49,21,t)
	end
end

function Crown.frame(p,w,h,t)
	-- Inset riveted cartography frame.
	slab(p,0,0,w,h,{t.light,t.shadow,t.edge,t.shadow},6)
	slab(p,3,3,w-6,h-6,{ink,slate,ink},4)
	for _,x in {4,w-4} do for _,y in {4,h-4} do
		jewel(p,x,y,9,t)
	end end
end

function Crown.meter(p,w,h,col)
	local rim=slab(p,0,0,w,h,{glacier,slate,ink,slate},4)
	U.stroke(rim,ink,1)
	local track=box(p,"Track",2,2,w-4,h-4,ink)
	local fill=slab(track,0,0,w-4,h-4,{col:Lerp(white,.42),col,col:Lerp(ink,.5),col},2)
	fill.Name="Fill"
	for i=1,9 do
		local groove=box(track,"Scale",i*(w-4)/10,0,1,h-4,ink)
		groove.BackgroundTransparency=.54
	end
	return fill
end

function Crown.key(b,w,h,t,raised)
	local c=raised and t.steel or rgb(48,77,105)
	local f=slab(b,1,1,w-2,h-2,{c:Lerp(white,.28),c,c:Lerp(ink,.5),ink},4)
	local bevel=slab(f,1,1,w-4,h-5,{c,c:Lerp(ink,.64),c:Lerp(ink,.82)},3)
	U.stroke(bevel,ink,1)
	b.Caption.ZIndex=2
	b.MouseEnter:Connect(function() bevel.BackgroundTransparency=.42 end)
	b.MouseLeave:Connect(function() bevel.BackgroundTransparency=0 end)
end

-- Icons in a 24-unit local coordinate system. Captions remain the source of truth.
local glyph={move=0,stop=1,hold=2,attack=3,advance=4,skills=5,ATK=6,AGI=7,STR=8,INT=9,Armor=2}
function Crown.mark(p,k,x,y,d,c)
	if glyph[k] and plate(p,sun,x-d/2,y-d/2,d,d,48*glyph[k],416,48,48) then return end
	local s=d/24
	local function line(dx,dy,w,h,a,t,b)
		rod(p,x+dx*s,y+dy*s,w*s,h*s,a,t or c,b)
	end
	local function dot(dx,dy,r,t,b)
		orb(p,x+dx*s,y+dy*s,r*s,t or c,b)
	end
	local function book()
		for _,a in {-1,1} do
			line(a*5.5,1,10,15,-a*9,c,slate)
			line(a*5.5,-1,9,14,-a*9,white,c)
			line(a*5.4,-3,6,1,-a*9,slate)
			line(a*5.4,0,6,1,-a*9,slate)
		end
	end
	if k=="move" or k=="advance" then
		for i=0,k=="advance" and 1 or 0 do
			local u=i==1 and -6 or k=="advance" and 3 or 0
			line(4+u,-4,13,5,45,white,c)
			line(4+u,4,13,5,-45,c,slate)
		end
		if k=="move" then line(-3,0,15,5,0,c,slate) end
	elseif k=="hold" or k=="Armor" then
		line(0,-3,18,11,0,white,c)
		line(0,3,12,12,45,c,slate)
		line(0,-2,12,8,0,slate)
		line(0,2,8,8,45,slate)
		line(0,-1,2,12,0,c)
	elseif k=="attack" or k=="ATK" then
		for i=1,k=="attack" and 2 or 1 do
			local a=i==1 and 1 or -1
			line(a*2,-2,20,4,-45*a,white,c)
			line(-a*7,7,9,3,-45*a,c)
			line(-a*5,5,11,3,45*a,c,slate)
		end
	elseif k=="stop" then
		dot(0,0,22,c,slate) dot(0,0,17,ink)
		line(0,0,13,3,45) line(0,0,13,3,-45)
	elseif k=="skills" or k=="INT" then book()
	elseif k=="STR" then
		line(-1,2,15,12,-17,c,slate)
		for i=0,3 do line(-9+4.5*i,-5-i%2,4,8,-12,white,c) end
		line(5,0,10,5,-48)
	elseif k=="AGI" then
		line(1,-2,11,13,36,c,slate)
		line(0,0,3,26,36,white,c)
		for i=0,2 do line(4-i*3,-2+i*4,7,2,-15) end
	elseif k=="Hero" then
		dot(0,0,18,c) dot(0,0,14,ink)
		line(0,0,24,2,0) line(0,0,2,24,0) dot(0,0,6,white)
	elseif k=="Ping" then
		line(-6,0,3,22,-9) line(1,-5,14,10,-9,white,c)
	elseif k=="Bag" or k=="Shop" then
		dot(0,-4,14,c) dot(0,-4,9,ink)
		line(0,3,20,14,0,c,slate) line(0,0,19,2,0,white)
		line(0,2,4,5,0,c)
	elseif k=="HP" then
		dot(-4,-3,12,c) dot(4,-3,12,c) line(0,1,13,13,45)
	elseif k=="MP" then
		line(0,-3,11,11,45) dot(0,3,16,c,glacier)
	end
end

function Crown.timer(b,d)
	local ticks={}
	local function create()
		for i=1,16 do
			local a=(i-.5)*math.pi/8
			local f=rod(b,d*(.5+.34*math.sin(a)),d*(.5-.34*math.cos(a)),d*.107,3,math.deg(a),U.frost)
			f.Name="Recharge"
			ticks[i]=f
		end
	end
	local last=0
	return function(remaining,duration)
		local n=duration and duration>0 and math.clamp(math.ceil(16*remaining/duration),0,16) or 0
		if n==last then return end
		if #ticks==0 then create() end
		for i,f in ticks do f.Visible=i<=n end
		last=n
	end
end
-- Behind the champion. Each plume ends in a diamond that lifts free on the salute.
local function laurels(host,team,still)
    local rgb,px=Color3.fromRGB,UDim2.fromOffset
    local moon=team==2
    local bright=moon and rgb(220,250,255) or rgb(255,246,186)
    local edge=moon and rgb(141,191,255) or rgb(255,193,72)
    local silk=moon and rgb(143,107,238) or rgb(222,118,24)
    local function tile(name,tint)
        local f=U.rect(host,name,68,82,1,1,tint)
        f.BackgroundTransparency=1
        f.Active=false
        return f
    end
    local fans={}
    for _,side in {-1,1} do
        for k=1,3 do
            local tint=if k==1 then silk elseif k==2 then edge else bright
            fans[#fans+1]={
                side=side,rank=k,
                shaft=tile("Silk",tint),tip=tile("Finial",k==1 and edge or bright),
                fleck=k==1 and tile("Glint",bright) or nil,
            }
        end
    end
    local function smooth(x)
        x=math.clamp(x,0,1)
        return x*x*(3-2*x)
    end
    local function place(f,x,y,w,h,rotation,alpha)
        if alpha<=0 then
            f.BackgroundTransparency=1
            return
        end
        f.Size=px(w,h)
        f.Position=px(x-w*.5,y-h*.5)
        f.Rotation=rotation
        f.BackgroundTransparency=1-alpha
    end
    local function draw(t)
        for _,p in fans do
            local s,k=p.side,p.rank
            local age=t-.42-.052*(k-1)-(s==1 and .035 or 0)
            local open=smooth(age/.34)
            local release=smooth((age-.23)/.74)
            local fade=1-smooth((age-1.17)/.81)
            local angle=s*(9+open*(7+18*k)-release*3)+2
            local ray=math.rad(angle)
            local dx,dy=math.sin(ray),-math.cos(ray)
            local x,y=68+s*(4+3*k),84+2*k
            local length=(75-12*k)*open*(1-.14*release)
            local a=open*fade
            place(p.shaft,x+dx*length*.5,y+dy*length*.5,8-2*k,length,angle,a*(.63-.31*release))
            local tx,ty=x+dx*(length+5),y+dy*(length+5)-release*(12-2*k)
            local d=(8-k)*(1-.44*release)
            place(p.tip,tx,ty,d,d,angle+45+release*s*34,a*.95)
            if p.fleck then
                local drift=smooth((age-.18)/1.16)
                place(p.fleck,tx+s*(6+8*drift),ty+3-15*drift,3,3,45+s*drift*70,
                    a*smooth((age-.14)/.22)*(1-drift))
            end
        end
    end
    if still then
        draw(.98)
        return function() end
    end
    return draw
end

-- All geometry is local to this transient receipt. There is no clickable layer.
function Crown.champion(host,result,heroName,isMine,still,model)
    local team=result.t
    local palette=Crown.team(team)
    local edge,light=palette.edge,palette.light
    local base=team==1 and rgb(45,27,24) or rgb(26,22,55)
    local plate=U.round(box(host,"Victory",0,4,342,112,base),14)
    plate.Active=false
    U.shade(plate,palette.shadow,ink,18)
    U.stroke(plate,edge,1.65)
    local inset=U.round(box(plate,"Inset",3,3,336,106,base),11)
    U.shade(inset,palette.field,rgb(9,15,33),-8)
    local art=box(host,"Champion",0,0,136,120)
    local glint=laurels(art,team,still)
    local pane=box(art,"Portrait",0,0,136,120)
    local ok,perform=pcall(model,pane,result.code,team)
    if not ok or not perform then
        pane:ClearAllChildren()
        U.textAt(pane,team==1 and "SUN" or "MOON",10,39,116,42,23,light,Enum.Font.GothamBlack)
        perform=function() end
    end
    local line=box(plate,"Rule",134,32,189,1,edge)
    line.BackgroundTransparency=.36
    local star=box(plate,"Point",320,29,7,7,light)
    star.Rotation=45
    local function text(s,y,h,size,tint,font)
        local title=U.textAt(plate,s,134,y,190,h,size,tint,font,"left")
        title.Active=false
        return title
    end
    local heading=text(isMine and "YOU WON THE DUEL" or "DUEL VICTORY",8,20,15,edge,Enum.Font.GothamBlack)
    local name=result.name or heroName
    local main=text(name,34,29,23,white,Enum.Font.GothamBold)
    local subtitle=text(name~=heroName and heroName or (team==1 and "Sun champion" or "Moon champion"),61,19,15,light,Enum.Font.GothamMedium)
    local coin=box(plate,"Gold",135,89,11,11,rgb(239,156,49))
    coin.Rotation=45
    box(coin,"Face",2,2,7,7,rgb(255,234,139))
    local gold=U.textAt(plate,"+"..tostring(result.prize).." GOLD",154,82,162,24,18,rgb(255,216,110),Enum.Font.GothamBlack,"left")
    local function caption(h,m)
        heading.Text=h>0 and (h==1 and "HERO KILL" or "MULTI KILL") or "LANE KILL"
        main.Text=heroName
        main.TextSize=19
        main.TextTruncate=Enum.TextTruncate.AtEnd
        local heroes=h==1 and "1 hero" or h.." heroes"
        local mobs=m==1 and "1 mob" or m.." mobs"
        subtitle.Text=if h==0 then mobs elseif m==0 then heroes else heroes.." + "..mobs
        local points=40*h+m
        gold.Text="+"..points..(points==1 and " POINT" or " POINTS")
    end
    if still then
        perform(1.22)
        return function() end,caption
    end
    return function(t)
        perform(t)
        glint(t)
        local peak=math.max(0,1-math.abs(t-.68)*3.6)
        star.Rotation=45+90*peak
        gold.TextColor3=rgb(255,216,110):Lerp(white,peak)
    end,caption
end
return Crown
