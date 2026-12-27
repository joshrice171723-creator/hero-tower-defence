-- Local vector ornament and enamel finishes. Drawn with Roblox UI primitives.
local UI={}
-- Display aliases only. The catalog, placed vendor code and order IDs stay authoritative.
UI.storefronts={
    nC05="Troops & Builders", nC15="Sun Army & Titan", nC16="Moon Army & Titan",
    ngme="Potions & Tomes", n00C="Spells & Summons", n00B="Protection & Control",
    nC12="Armor & Travel Gear", n006="Orbs & Relics",
}
local rgb=Color3.fromRGB
local px=UDim2.fromOffset
local ink,white=rgb(6,23,62),rgb(255,255,255)
UI.ink,UI.dark,UI.card=ink,rgb(13,49,95),rgb(27,80,144)
UI.edge,UI.muted,UI.text=rgb(80,179,255),rgb(192,226,255),white
UI.sun,UI.moon=rgb(255,214,56),rgb(209,165,255)
UI.frost,UI.mint,UI.rose=rgb(124,243,255),rgb(156,255,141),rgb(255,158,147)
UI.team={UI.sun,UI.moon,[0]=UI.muted}
UI.head,UI.bold,UI.body=Enum.Font.FredokaOne,Enum.Font.FredokaOne,Enum.Font.GothamMedium

function UI.rect(p,name,x,y,w,h,col,class)
	local f=Instance.new(class or "Frame")
	f.Name=name
	f.Size,f.Position=px(w,h),px(x,y)
	f.BorderSizePixel=0
	f.BackgroundColor3=col or ink
	f.BackgroundTransparency=col and 0 or 1
	f.Parent=p
	return f
end
function UI.round(f,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(0,r)
	c.Parent=f
	return f
end
function UI.stroke(f,c,w)
	local s=Instance.new("UIStroke")
	s.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
	s.Color,s.Thickness=c,w or 1
	s.Parent=f
	return s
end
function UI.shade(f,a,b,angle)
	f.BackgroundColor3=white
	local g=Instance.new("UIGradient")
	g.Color=ColorSequence.new(a,b)
	g.Rotation=angle or 90
	g.Parent=f
	return f
end
local function box(p,x,y,w,h,r,c)
	return UI.round(UI.rect(p,"Inlay",x,y,w,h,c),r)
end
local function disk(p,x,y,r,c)
	return box(p,x-r,y-r,2*r,2*r,r,c)
end
function UI.panel(p,name,x,y,w,h,col,line)
	local f=UI.round(UI.rect(p,name,x,y,w,h,col or UI.dark),12)
	f.Active=true
	UI.stroke(f,line or UI.edge,2)
	return f
end
function UI.textAt(p,s,x,y,w,h,size,col,font,align,wrap)
	local f=UI.rect(p,"Label",x,y,w,h,nil,"TextLabel")
	f.TextColor3=col or white
	f.Font=font or UI.body
	f.Text=tostring(s or "")
	f.TextXAlignment=align=="left" and Enum.TextXAlignment.Left or align=="right" and Enum.TextXAlignment.Right or Enum.TextXAlignment.Center
	f.TextSize=size
	f.TextWrapped=wrap==true
	if wrap then
		f.TextYAlignment=Enum.TextYAlignment.Top
	else
		f.TextScaled=true
		local cap=Instance.new("UITextSizeConstraint")
		cap.MaxTextSize,cap.MinTextSize=size,8
		cap.Parent=f
	end
	if font==UI.bold and col~=ink then
		local s1=Instance.new("UIStroke")
		s1.Color=ink
		s1.Thickness=math.clamp(size*.086,1,3.7)
		s1.Parent=f
	end
	return f
end

-- Styles define rim highlights, rim shadow, face highlights and face shadow.
local gold={rgb(255,250,154),rgb(255,155,5)}
local ice={rgb(164,255,255),rgb(0,167,245)}
local styles={
	blue={gold,rgb(0,122,252),rgb(4,52,174)},
	cyan={ice,rgb(0,176,252),rgb(1,77,187)},
	slate={gold,rgb(31,87,138),rgb(8,33,74)},
	slot={gold,rgb(11,42,91),rgb(23,92,148)},
	ice={ice,rgb(3,46,105),rgb(20,81,138)},
	cream={gold,rgb(255,248,216),rgb(248,223,169)},
	green={gold,rgb(38,238,42),rgb(0,142,31)},
	amber={gold,rgb(248,170,16),rgb(137,73,2)},
	purple={gold,rgb(154,62,254),rgb(65,14,139)},
}
function UI.plaque(p,name,x,y,w,h,style,cb,r)
	local spec=styles[style]
	local edge=math.clamp(math.floor(math.min(w,h)*.07+.5),3,7)
	local depth=math.max(3,math.floor(edge*1.24))
	local radius=r or math.min(h*.40,24)
	local f=UI.rect(p,name,x,y,w,h,ink,cb and "TextButton" or "Frame")
	UI.round(f,radius)
	UI.stroke(f,ink,1.8)
	if cb then
		f.Text=""
		f.AutoButtonColor=false
		f.Activated:Connect(cb)
	end
	local rim=box(f,0,0,w,h-depth+1,radius,white)
	UI.shade(rim,spec[1][1],spec[1][2])
	local face=box(rim,edge,edge,w-2*edge,h-depth-2*edge+1,math.max(2,radius-edge),white)
	UI.shade(face,spec[2],spec[3])
	UI.stroke(face,style=="cyan" and rgb(4,109,199) or style=="green" and rgb(1,94,32) or style=="cream" and rgb(170,104,36) or ink,1.6)
	local shine=box(rim,math.min(w*.35,radius),1,w-math.min(w*.35,radius)*2,math.max(1.5,edge*.47),2,white)
	shine.BackgroundTransparency=.13
	local glint=box(face,math.min(w*.2,radius*.65),1,w-edge*2-2*math.min(w*.2,radius*.65),math.max(1,edge*.46),2,white)
	glint.BackgroundTransparency=.56
	return f
end
function UI.button(p,s,x,y,w,h,cb,bg,fg,sz)
	local b=UI.rect(p,s~="" and s or "Action",x,y,w,h,bg or UI.card,"TextButton")
	b.Text=""
	b.AutoButtonColor=true
	UI.round(b,math.min(10,h*.25))
	UI.stroke(b,ink,1.5)
	local lab=UI.textAt(b,s,5,1,w-10,h-2,sz or 18,fg,UI.bold)
	lab.Name="Caption"
	b.Activated:Connect(cb)
	return b
end
function UI.scroll(p,x,y,w,h)
	local s=UI.rect(p,"Scroll",x,y,w,h,nil,"ScrollingFrame")
	s.Active=true
	s.ScrollingDirection=Enum.ScrollingDirection.Y
	s.ScrollBarThickness,s.ScrollBarImageColor3=5,UI.edge
	s.CanvasSize=px(0,0)
	s.ElasticBehavior=Enum.ElasticBehavior.Never
	s.ClipsDescendants=true
	return s
end
function UI.kite(p,x,y,d,c)
	local f=UI.round(UI.rect(p,"Jewel",x-d/2,y-d/2,d,d,c),d*.12)
	f.Rotation=45
	return f
end
function UI.gem(p,x,y,d,c)
	UI.stroke(UI.kite(p,x,y,d,c),ink,1.5)
	UI.shade(UI.kite(p,x,y,d*.83,c),white,c,30)
	UI.kite(p,x-d*.17,y-d*.17,d*.2,white)
end
local function rod(p,x,y,w,h,a,c)
	local f=box(p,x-w/2,y-h/2,w,h,math.min(w,h)*.3,c)
	f.Rotation=a
	return f
end
function UI.sigil(p,x,y,d,c)
	for i=0,3 do rod(p,x,y,d*.16,d,i*45,c) end
	local core=disk(p,x,y,d*.29,c)
	UI.stroke(core,rgb(147,70,13),1.8)
	UI.shade(core,rgb(255,255,158),rgb(255,184,1))
end
function UI.crescent(p,x,y,d)
	disk(p,x,y,d*.4,white)
	disk(p,x+d*.15,y-d*.12,d*.345,rgb(107,34,188))
	UI.kite(p,x+d*.22,y-d*.16,d*.13,white)
	UI.kite(p,x+d*.34,y+d*.1,d*.08,white)
end
function UI.glyph(p,kind,x,y,d)
	local function bar(a,b,w,h,angle,c)
		return rod(p,x+d*a,y+d*b,d*w,d*h,angle,c or white)
	end
	if kind=="gear" then
		for i=0,3 do bar(0,0,.22,.96,45*i) end
		disk(p,x,y,.37*d,white)
		disk(p,x,y,.17*d,ink)
	elseif kind=="sound" then
		bar(-.3,0,.27,.39,0)
		for i=1,6 do bar(-.31+i*.045,0,.09,.29+i*.095,0) end
		for i=1,2 do
			local r=i*.17
			for a=-55,55,11 do
				local t=math.rad(a)
				bar(.06+r*math.cos(t),r*math.sin(t),.075,.105,a)
			end
		end
	elseif kind=="swap" then
		for _,k in ipairs({-1,1}) do
			bar(0,-k*.18,.75,.125,0)
			bar(k*.29,-k*.29,.37,.13,43)
			bar(k*.29,-k*.07,.37,.13,-43)
			bar(-k*.39,-k*.105,.2,.12,-50)
		end
	elseif kind=="scroll" then
		bar(0,0,.57,.84,13,rgb(255,224,147))
		for i=-1,1,2 do bar(i*-.08,i*.35,.76,.16,13,rgb(255,174,36)) end
		for i=-1,1 do bar(i*-.03,i*.12,.38,.045,13,rgb(163,73,20)) end
	elseif kind=="bag" then
		local goldColor=rgb(255,205,59)
		UI.stroke(disk(p,x,y-.18*d,d*.23,rgb(130,80,13)),goldColor,3)
		UI.stroke(bar(0,.11,.8,.61,0,goldColor),rgb(131,75,4),1.5)
		bar(0,.19,.69,.37,0,rgb(235,152,35))
	end
end
return UI

