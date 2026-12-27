-- Hand-drawn vector artwork. One local coordinate system serves both phone and desktop sizes.
-- Icons have no event connections, ticking code, uploaded assets, or live cameras.
local Icons={}
local cache={}
local function color(n)
	local c=cache[n]
	if not c then
		c=Color3.fromRGB(math.floor(n/65536),math.floor(n/256)%256,n%256)
		cache[n]=c
	end
	return c
end
local function corner(p,r)
	local c=Instance.new("UICorner")
	c.CornerRadius=UDim.new(r,0)
	c.Parent=p
end
local function shape(p,x,y,w,h,a,b,r,angle,alpha)
	local o=Instance.new("Frame")
	o.Name="Facet"
	o.BorderSizePixel=0
	o.ZIndex=p.root.ZIndex
	o.Position=UDim2.fromOffset((x-w*.5)*p.sx,(y-h*.5)*p.sy)
	o.Size=UDim2.fromOffset(math.max(1,w*p.sx),math.max(1,h*p.sy))
	o.Rotation=angle or 0
	o.BackgroundTransparency=alpha or 0
	o.BackgroundColor3=color(b and 0xffffff or a)
	if b then
		local g=Instance.new("UIGradient")
		g.Color=ColorSequence.new(color(a),color(b))
		g.Rotation=70
		g.Parent=o
	end
	if r and r>0 then corner(o,r) end
	o.Parent=p.root
end
local function orb(p,x,y,d,a,b,alpha)
	shape(p,x,y,d,d,a,b,.5,0,alpha)
end
local function gem(p,x,y,d,a,b)
	shape(p,x,y,d,d,a,b,.08,45)
end
local function line(p,x,y,x2,y2,w,a,b,alpha)
	local dx,dy=x2-x,y2-y
	shape(p,(x+x2)*.5,(y+y2)*.5,math.sqrt(dx*dx+dy*dy)+w*.4,w,a,b,.34,math.deg(math.atan2(dy,dx)),alpha)
end
local navy,white,brass,cream,gold,amber,coal=0x071532,0xffffff,0x743009,0xfff9a1,0xffce31,0xea8204,0x20172a
local cyan,ice,blue=0x19d8ff,0xb8fcff,0x0062c8
local palette={
	fire={0x531219,0xf44703,0xffaa00,0xfff39a},
	sun={0x602402,0xe38a00,0xffd02c,0xfffcd4},
	ice={0x032c6d,0x007ce5,0x30e7ff,0xdfffff},
	sky={0x0c206c,0x385de2,0x87c9ff,0xfff9df},
	leaf={0x053b39,0x039759,0x58e760,0xe0ffad},
	void={0x270948,0x671ccd,0xd54eff,0xffdcff},
	rose={0x580e40,0xd51e55,0xff6695,0xfff3bd},
}
local function spark(p,x,y,d,c)
	gem(p,x,y,d*.45,c)
	shape(p,x,y,d*.16,d,c,nil,.5)
	shape(p,x,y,d*.76,d*.14,c,nil,.5)
end
local function tile(p,t,skill)
	shape(p,50,50,100,100,navy,nil,.125)
	shape(p,50,49,96,95,skill and cream or white,skill and amber or cyan,.12)
	shape(p,50,50,90,90,skill and brass or blue,navy,.11)
	shape(p,50,49,86,86,t[1],t[2],.115)
	if skill then
		orb(p,50,49,81,t[2],t[3],.52)
		orb(p,50,49,55,t[3],t[4],.34)
		for i=0,13 do
			local a=i*math.pi/7+.13
			local dx,dy=math.cos(a),math.sin(a)
			local radius=39+(i%3)*2
			line(p,50+dx*18,49+dy*18,50+dx*radius,49+dy*radius,1+i%3,t[4],nil,.21+(i%4)*.1)
		end
		spark(p,20,24,10,t[4])
		spark(p,79,65,8,t[4])
	else
		orb(p,51,49,71,t[3],t[2],.68)
	end
end

local function sword(p,wings)
	if wings then
		for _,s in {-1,1} do
			for i=0,3 do
				local x,y=50+s*(38-i*3),14+i*12
				line(p,50+s*10,45+i*5,x,y,9,amber,cream)
				line(p,50+s*11,44+i*5,x,y-2,6,white,cream)
			end
		end
	end
	local function xy(x,y)
		if wings then return x,y end
		return 50+(x-y)*.7071,50+(y+x-100)*.7071
	end
	local function part(x,y,w,h,a,b,r,angle)
		local X,Y=xy(x,y)
		shape(p,X,Y,w,h,a,b,r,(angle or 0)+(wings and 0 or 45))
	end
	local rim=wings and cream or 0x442112
	part(50,77,15,31,rim,nil,.4)
	part(50,77,9,30,gold,brass,.36)
	part(50,40,24,51,rim,nil,.11)
	part(50,17,17,17,rim,nil,.08,45)
	part(50,40,18,49,white,gold,.08)
	part(50,18,13,13,white,cream,0,45)
	part(46,39,9,46,white,0xcde4ff,0)
	part(55,39,7,46,wings and 0xb7d4ff or gold,wings and 0x6488cc or amber,0)
	part(50,36,2,49,white,nil,.3)
	part(50,65,49,14,rim,nil,.33)
	part(50,64,44,10,cream,amber,.32)
	part(50,61,37,2,white,nil,.4)
	part(50,65,11,11,cream,amber,.23,45)
	part(50,65,6,6,ice,blue,.2,45)
	part(50,89,15,14,rim,nil,.5)
	part(50,88,11,10,cream,amber,.5)
end
local function hammer(p)
	line(p,24,81,60,32,15,brass)
	line(p,24,81,60,32,9,amber,0x6f2805)
	line(p,21,78,56,31,2,cream)
	for i=0,2 do
		shape(p,25+i*5,79-i*7,13,4,cream,gold,.35,36)
	end
	shape(p,57,36,64,34,cream,nil,.16,36)
	shape(p,57,36,60,30,brass,nil,.15,36)
	shape(p,56,35,55,25,gold,0x743012,.14,36)
	shape(p,59,30,49,8,white,amber,.25,36)
	for _,s in {-1,1} do
		shape(p,57+s*19,36+s*14,10,30,cream,amber,.19,36)
		shape(p,55+s*19,35+s*14,4,24,white,gold,.23,36)
	end
	orb(p,55,39,10,brass)
	orb(p,55,38,7,cream,gold)
end
local function shield(p,t)
	for _,q in {{1,t[4],white},{.88,t[1],t[2]},{.78,t[4],t[3]}} do
		local s,a,b=q[1],q[2],q[3]
		shape(p,50,47,48*s,48*s,a,b,.19,45)
		shape(p,50,39,61*s,33*s,a,b,.2)
	end
	shape(p,59,42,17,32,t[3],t[2],.16)
	line(p,60,52,53,65,11,t[2],t[1])
	line(p,50,19,50,75,3,white)
	line(p,25,30,47,19,3,white)
	line(p,52,19,75,30,3,t[4])
	spark(p,38,39,18,white)
end
local function flame(p,t)
	for _,d in {73,51} do
		shape(p,50,64,d,d*.32,t[4],t[3],.5)
		shape(p,50,64,d-5,d*.32-5,t[2],t[1],.5)
	end
	for i=-2,2 do
		local a=math.abs(i)
		local top=15+(i*13)%21
		line(p,50+i*4,64,50+i*11,top,15-a*2,t[3],t[4])
		line(p,50+i*3,62,50+i*10,top+9,7-a,t[4],white)
	end
	orb(p,50,62,14,white,t[4])
end
local function flash(p,t)
	for _,q in {{15,t[1]},{11,t[4]},{5,white}} do
		local w,c=q[1],q[2]
		line(p,63,18,38,48,w,c)
		line(p,38,48,62,45,w,c)
		line(p,62,45,35,80,w,c)
	end
	spark(p,66,18,15,white)
end
local function frost(p,t)
	for i=1,6 do
		local angle=i*math.pi/3
		local x,y=math.sin(angle),math.cos(angle)
		line(p,50,48,50+x*32,48+y*32,5,t[4],white)
		for _,s in {-1,1} do
			line(p,50+x*19,48+y*19,50+x*26+y*s*8,48+y*26-x*s*8,3,white)
		end
	end
	gem(p,50,48,13,t[1],t[3])
	gem(p,50,48,8,white)
end
local function arrow(p,t)
	line(p,24,73,75,22,10,t[1])
	line(p,24,73,75,22,6,t[4],gold)
	for i=0,2 do
		line(p,21+i*6,76-i*6,18+i*6,61-i*6,5,t[4],t[3])
		line(p,21+i*6,76-i*6,37+i*6,79-i*6,5,t[4],t[3])
	end
	gem(p,67,30,22,t[1])
	gem(p,68,29,18,white,t[3])
	line(p,58,30,77,19,3,white)
end
local function sigil(p,t,k)
	-- Keep distinct actions on the same hotbar recognizable without hue.
	if k=="dawn" then
		orb(p,50,48,40,t[1],white)
		orb(p,50,48,31,white,t[3])
		for i=-2,2 do
			local a=i*.68
			line(p,50+24*math.sin(a),48-24*math.cos(a),50+34*math.sin(a),48-34*math.cos(a),5,white)
		end
		shape(p,50,60,68,13,t[1],nil,.3)
		line(p,20,57,80,57,5,white)
		line(p,32,70,68,70,4,t[4])
	elseif k=="wave" then
		for _,x in {22,48} do
			for _,s in {-1,1} do
				line(p,x,47+s*25,x+25,47,16,t[1])
				line(p,x,47+s*25,x+25,47,9,white,t[3])
			end
		end
	elseif k=="gale" then
		for i=-1,1 do
			line(p,20,47,74,47+26*i,12,t[1])
			line(p,20,47,74,47+26*i,6,white,t[3])
			gem(p,76,47+26*i,11,white)
		end
	elseif k=="wither" then
		for _,y in {20,44} do
			for _,s in {-1,1} do
				line(p,50+s*25,y,50,y+25,16,t[1])
				line(p,50+s*25,y,50,y+25,8,white,t[3])
			end
		end
	elseif k=="thorns" then
		for _,s in {-1,1} do
			line(p,50,72,50+s*22,52,10,t[1])
			line(p,50+s*22,52,50+s*22,22,10,t[1])
			for i=0,2 do
				line(p,50+s*22,52-12*i,50+s*33,42-12*i,6,white)
			end
		end
		gem(p,50,40,22,white,t[3])
	elseif k=="orbit" then
		orb(p,50,47,63,white,t[3])
		orb(p,50,47,48,t[1],t[2])
		spark(p,50,47,37,white)
		for _,s in {-1,1} do gem(p,50+s*26,47+s*11,13,t[4]) end
	elseif k=="barbs" then
		for _,x in {33,64} do
			line(p,x-10,72,x+7,27,12,t[1])
			line(p,x-10,72,x+7,27,6,white)
			gem(p,x+7,27,18,white,t[3])
		end
	elseif k=="rise" then
		for i=-1,1 do
			local x,y=50+i*21,24+math.abs(i)*14
			line(p,x,y,x,70,12,t[1])
			line(p,x,y,x,70,6,white,t[3])
			gem(p,x,y,13,white)
		end
	elseif k=="twins" then
		for _,s in {-1,1} do
			local x=50+s*17
			orb(p,x,33,25,white,t[3])
			shape(p,x,59,29,23,t[4],t[2],.4)
		end
	elseif k=="stars" then
		for i=-1,1 do
			local x,y=45+i*22,54-math.abs(i)*18
			line(p,x,y,x+12,y-20,6,t[1])
			spark(p,x,y,26,white)
		end
	elseif k=="fault" then
		for _,s in {-1,1} do
			shape(p,50+s*20,45+s*7,26,41,t[4],t[2],.12,s*15)
		end
		line(p,54,16,43,46,8,t[1])
		line(p,43,46,57,46,8,t[1])
		line(p,57,46,46,76,8,t[1])
	elseif k=="shift" then
		orb(p,43,42,54,white,t[3])
		orb(p,55,33,44,t[1],t[2])
		gem(p,61,56,26,white,t[3])
		spark(p,67,27,18,white)
	elseif k=="eye" then
		shape(p,50,48,70,35,t[1],nil,.5)
		shape(p,50,47,62,29,white,t[4],.5)
		orb(p,50,47,31,t[2],t[3])
		shape(p,50,47,8,23,t[1],nil,.5)
		orb(p,44,40,7,white)
	elseif k=="moon" then
		orb(p,49,47,61,t[4],t[3])
		orb(p,60,37,49,t[1],t[2])
		spark(p,64,36,24,t[4])
	elseif k=="paw" then
		shape(p,50,59,39,31,t[4],t[3],.48)
		for i=1,4 do
			local v=i-2.5
			shape(p,50+v*16,29+v*v*5,13,21,white,t[3],.5,v*20)
		end
	elseif k=="leaf" then
		for i=-1,1 do
			shape(p,50+i*16,36+math.abs(i)*9,22,39,t[4],t[2],.4,i*48)
			line(p,50,61,50+i*24,24+math.abs(i)*11,2,t[1])
		end
		line(p,50,61,43,77,5,t[4])
	elseif k=="mask" then
		shape(p,50,45,54,47,t[4],t[3],.35)
		shape(p,50,67,30,17,t[4],t[3],.2)
		for _,s in {-1,1} do
			shape(p,50+s*12,47,16,10,t[1],nil,.4,-s*25)
			line(p,50+s*5,66,50+s*5,74,3,t[1])
		end
		gem(p,50,57,6,t[1])
	elseif k=="plus" then
		shape(p,50,49,24,58,t[1],nil,.14)
		shape(p,50,49,58,24,t[1],nil,.14)
		shape(p,50,49,16,51,white,t[4],.12)
		shape(p,50,49,51,16,white,t[4],.12)
		spark(p,59,36,14,white)
	else
		for i=0,3 do
			shape(p,50,48,7,63,t[4],t[3],.5,i*45)
		end
		orb(p,50,48,40,t[1])
		orb(p,50,48,35,t[4],t[2])
		orb(p,48,46,26,t[3],t[2])
		spark(p,43,40,19,white)
	end
end

local skills={
	{"hammer","sun","AHtb ACbh ANbh"},
	{"shield","ice","AHad AHav AUfu ACam ACds"},
	{"fire","fire","AHtc AOws AOw2 AEim ANrf ANfb AUin"},
	{"sword","sky","AHre AOww ACac Aakb Aroa ACro"},
	{"bolt","void","AEmb ANfd ACuf AUdc"},
	{"bolt","sky","AOcl Adis"},
	{"snow","ice","AUfn AHbz ACsw"},
	{"arrow","sun","AHfa AEar AOae"},
	{"eye","ice","AEst AEev ACev Ault"},
	{"moon","void","AOwk AUsl ACcs ACcy"},
	{"paw","fire","AIir Ablo ACbl"},
	{"paw","leaf","AOsf AIfs"},
	{"leaf","leaf","AEer AUau"},
	{"mask","void","ANdp Arai"},
	{"mask","rose","AUav AUdd"},
	{"plus","leaf","AEtq Ahwd ACrj"},
	{"orb","sky","AHab"},
	{"bolt","sun","ACif"},
	{"edge","sun","AOcr"},
	{"dawn","sun","AOre"},
	{"thorns","leaf","AEah"},
	{"wave","sky","AOsh AOs2"},
	{"plus","sun","AHhb"},
	{"orbit","sky","Alsh"},
	{"shield","sky","AHwe"},
	{"barbs","ice","AHca"},
	{"shift","void","AEme"},
	{"rise","void","AUan"},
	{"wither","void","ACcr"},
	{"gale","sky","AUcs"},
	{"twins","ice","AOmi"},
	{"stars","void","AEsb"},
	{"fault","fire","AOeq"},
}
local lookup={}
for _,q in skills do for id in string.gmatch(q[3],"%S+") do lookup[id]=q end end
local function skill(p,code)
	local entry=lookup[code] or {"orb","sun"}
	local k,t=entry[1],palette[entry[2]]
	tile(p,t,true)
	if k=="hammer" then hammer(p)
	elseif k=="edge" then sword(p,false)
	elseif k=="shield" then shield(p,t)
	elseif k=="fire" then flame(p,t)
	elseif k=="sword" then sword(p,true)
	elseif k=="bolt" then flash(p,t)
	elseif k=="snow" then frost(p,t)
	elseif k=="arrow" then arrow(p,t)
	else sigil(p,t,k) end
end

local function coin(p)
	orb(p,50,51,96,navy)
	orb(p,50,50,89,cream,brass)
	orb(p,50,47,82,white,amber)
	orb(p,50,47,72,0xd37508,gold)
	orb(p,50,49,64,gold,0xe78704)
	for _,y in {48,45} do
		local c=y==48 and brass or cream
		shape(p,50,y,26,26,c,nil,.12,45)
		gem(p,50,y,13,y==48 and amber or gold)
	end
	spark(p,25,21,18,white)
end
local function logs(p)
	for _,v in {{31,66},{54,77},{40,44}} do
		local x,y=v[1],v[2]
		line(p,x,y,x+30,y-19,36,navy)
		line(p,x,y,x+32,y-20,30,0xe89940,0x633212)
		line(p,x+1,y-10,x+29,y-27,4,0xffcd7e)
		orb(p,x,y,33,brass)
		orb(p,x,y,27,cream,0xca6f23)
		orb(p,x,y,18,0xce7a2d)
		orb(p,x,y,13,0xf0a54e)
	end
end
local function potion(p,t)
	orb(p,44,60,60,navy)
	orb(p,44,60,54,white,0x7791c4)
	orb(p,44,59,47,ice,t[4])
	shape(p,55,34,24,31,white,0xa4c4e8,.23,21)
	shape(p,60,22,22,21,cream,brass,.2,21)
	shape(p,62,17,24,10,0xe8a354,brass,.3,21)
	shape(p,57,30,34,8,white,0x5d7cbe,.44,21)
	orb(p,43,62,42,t[2],t[1])
	shape(p,44,52,37,13,t[3],t[2],.49,10)
	orb(p,30,58,9,white)
	line(p,31,72,40,78,3,t[3])
	spark(p,60,64,9,t[4])
end
local function boot(p)
	shape(p,55,43,39,49,navy,nil,.23,8)
	shape(p,54,43,33,46,0xbd5d23,0x482011,.2,8)
	shape(p,43,72,64,24,navy,nil,.36,-6)
	shape(p,43,69,58,19,0xc07837,0x452619,.39,-6)
	shape(p,41,60,56,29,0xed9b49,0x68260d,.49,-7)
	shape(p,57,26,41,19,0xf5993d,0x7a3312,.31,8)
	shape(p,58,22,35,10,0x552713,0xb56127,.44,8)
	shape(p,49,44,30,8,0x502317,nil,.21,16)
	shape(p,42,42,12,12,cream,amber,.19,16)
	shape(p,42,42,7,6,brass,nil,.14,16)
	line(p,24,57,34,54,3,cream)
end
local function ring(p,t)
	for _,v in {{75,52,navy,navy},{68,46,cream,amber},{49,28,brass,gold},{41,22,0x09204e,0x10509c}} do
		shape(p,48,54,v[1],v[2],v[3],v[4],.5,-37)
	end
	orb(p,34,34,36,cream,brass)
	gem(p,34,34,21,white,t[3])
	gem(p,34,34,15,t[3],t[2])
	spark(p,28,30,13,white)
end
local function tome(p,t)
	shape(p,49,50,54,68,navy,nil,.12,15)
	shape(p,50,50,48,62,cream,amber,.1,15)
	shape(p,51,52,43,53,t[2],t[1],.08,15)
	line(p,39,21,25,73,5,gold)
	gem(p,52,50,19,cream,amber)
	gem(p,52,50,13,t[4],t[3])
	spark(p,51,45,11,white)
end
local function item(p,id)
	local k=({pghe="red",pgma="blue",pman="blue",I00P="green",I00A="blue",
		bspd="boot",I00B="boot",rat9="blade",ratf="blade",I002="blade",I004="blade",I005="blade",
		I00F="shield",I00D="shield",I00I="coin",I00J="coin",I00V="coin",ofir="fire",
		ofro="ice",olig="bolt",rhth="red",I001="mask",I007="mask",I008="eye",I006="moon",
		whwd="leaf",ankh="plus",I00Z="plus",I00Y="plus",clfm="fire"})[id]
	if not k then
		k=if string.sub(id,1,1)=="t" or id=="I000" or string.match(id,"^I00[H-S]$") then "tome" else "ring"
	end
	tile(p,{0x061433,0x0d55a0,0x0479d6},false)
	local t=if k=="red" or id=="tst2" or id=="tstr" then palette.rose elseif k=="green" or id=="rlif" or id=="tdx2" or id=="tdex" then palette.leaf else palette.ice
	if k=="boot" then boot(p)
	elseif k=="red" or k=="blue" or k=="green" then potion(p,t)
	elseif k=="blade" then sword(p,false)
	elseif k=="ring" then ring(p,t)
	elseif k=="shield" then shield(p,t)
	elseif k=="fire" then flame(p,palette.fire)
	elseif k=="ice" then frost(p,t)
	elseif k=="bolt" then flash(p,palette.void)
	elseif k=="tome" then tome(p,t)
	elseif k=="coin" then
		orb(p,50,50,64,cream,amber)
		orb(p,50,50,49,amber,gold)
		gem(p,50,50,20,cream,amber)
	else sigil(p,t,k) end
end

local heroes={
	{"knight","sun","Hmkg HC23 H00P H00S HC10"},
	{"knight","ice","Edem EC11 EC29"},
	{"knight","rose","UC09 UC13 UC31 OC03"},
	{"horn","sun","OC27 HC24 E00B"},
	{"horn","rose","O009 UC00 OC25 OC26 Otch"},
	{"horn","void","U005 U006 Udre"},
	{"goggles","fire","EC01 OC35 O00C"},
	{"hood","leaf","EC14 EC34 H00R"},
	{"hood","ice","HC33 Emoo E00A HC08"},
	{"hood","void","UC07 EC36 OC32 E00C"},
	{"mage","void","HC30 Hamg OC04 O00D UC28"},
	{"mage","ice","H00U HC06 Ulic U008"},
	{"grove","leaf","EC02 O00A E00D"},
	{"grove","rose","HC22"},
}
local faces={}
for _,g in heroes do
	local n=0
	for id in string.gmatch(g[3],"%S+") do
		n+=1
		faces[id]={g[1],palette[g[2]],n}
	end
end
local function face(p,id)
	local profile=faces[id] or {"knight",palette.sun,1}
	local k,t,n=profile[1],profile[2],profile[3]
	local trim=if n==2 then 0xcae4ff elseif n==4 then 0xf5834a else gold
	local light=if n==2 then white else cream
	local shadow=if n==2 then 0x53679b else brass
	local visor=k=="hood" or k=="mage"
	orb(p,50,50,100,navy)
	orb(p,50,50,97,light,shadow)
	orb(p,50,49,92,trim,light)
	orb(p,50,49,88,navy,blue)
	orb(p,50,46,78,0x0b305e,t[2])
	if visor then orb(p,50,45,65,t[3],t[1]) end
	shape(p,50,81,48,20,shadow,nil,.35)
	shape(p,50,81,44,18,t[3],t[1],.3)
	for _,s in {-1,1} do
		shape(p,50+s*22,77,20,15,light,shadow,.43,s*24)
		line(p,50+s*16,78,50+s*4,85,4,light,trim)
	end
	shape(p,51,52,48,48,0x412012,nil,.22)
	shape(p,51,51,45,46,0xfff57b,0xee8b0e,.21)
	shape(p,54,51,37,42,0xffed56,0xffca25,.23)
	local dx=if n%2==1 then 5 else 0
	for _,s in {-1,1} do
		shape(p,50+dx+s*7,49,3.8,8,0x221322,nil,.5)
		orb(p,49.5+dx+s*7,47,1.3,white)
	end
	for i=-3,2 do
		line(p,50+dx+3*i,64-.7*i*i,50+dx+3*(i+1),64-.7*(i+1)^2,2.3,0x301512)
	end
	if k=="horn" then
		for _,s in {-1,1} do
			line(p,50+s*20,53,50+s*9,74,11,t[3],t[1])
			line(p,50+s*10,71,50,80,11,t[2],t[1])
			line(p,50+s*21,32,50+s*32,24,11,light,amber)
			line(p,50+s*32,24,50+s*30,14,6,white,cream)
		end
	elseif k=="knight" then
		for _,s in {-1,1} do
			for i=0,2 do
				line(p,50+s*26,35+i*4,50+s*(35-i*2),20+i*8,6,light,trim)
			end
		end
	elseif k=="grove" then
		for i=-2,2 do
			shape(p,50+i*11,28+math.abs(i)*3,15,33,t[4],t[2],.44,i*31)
		end
	end
	if k=="mage" then
		gem(p,44,25,29,t[3],t[1])
		line(p,42,12,29,22,11,t[3],t[2])
		orb(p,26,24,8,light,trim)
	elseif k~="grove" then
		shape(p,50,29,51,30,visor and t[3] or light,visor and t[1] or shadow,.49)
		shape(p,52,26,43,24,visor and t[3] or light,visor and t[2] or trim,.49)
		if n==3 then line(p,47,15,33,11,7,t[4],t[2]) end
	end
	local wide=if k=="mage" then 69 else 56
	shape(p,50,37,wide,10,shadow,nil,.37,-4)
	shape(p,50,35,wide-1,8,light,trim,.32,-4)
	if k=="goggles" then
		for _,s in {-1,1} do
			orb(p,50+s*12,31,21,light,shadow)
			orb(p,50+s*12,31,16,cyan,navy)
			orb(p,47+s*12,28,5,white)
		end
	else
		gem(p,51,31,13,light,shadow)
		gem(p,51,30,10,light,trim)
		gem(p,51,30,6,t[4],t[2])
	end
	if n==4 or n==5 then
		line(p,40,43,48,45,2,brass)
		line(p,65,43,57,45,2,brass)
	end
	spark(p,34,24,9,white)
end
function Icons.draw(parent,kind,code,x,y,w,h)
	local f=Instance.new("Frame")
	f.Name="Icon_"..kind
	f.BackgroundTransparency=1
	f.BorderSizePixel=0
	f.ZIndex=parent.ZIndex or 1
	f.Position=UDim2.fromOffset(x,y)
	f.Size=UDim2.fromOffset(w,h)
	f.ClipsDescendants=true
	local p={root=f,sx=w/100,sy=h/100}
	if kind=="hero" then corner(f,.5) face(p,code)
	elseif kind=="skill" then corner(f,.12) skill(p,code)
	elseif kind=="item" then corner(f,.12) item(p,code or "")
	elseif kind=="gold" then coin(p)
	elseif kind=="wood" then logs(p)
	elseif kind=="sword" then sword(p,false) end
	f.Parent=parent
	return f
end
return Icons

