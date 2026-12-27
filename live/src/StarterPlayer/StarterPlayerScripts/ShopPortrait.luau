-- Shop-only miniatures. The models live inside the viewport, with no Workspace
-- instances, external image IDs, frame callbacks or dependencies on hero rigs.
local Catalog = require(game:GetService("ReplicatedStorage").Shared.Catalog)
local Portrait = {}
local rgb, V, F, R = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local pi, sides = math.pi, {-1,1}
local white, silver, steel, iron = rgb(247,251,255),rgb(194,212,235),rgb(108,128,161),rgb(46,57,79)
local coal, black, hide, oak = rgb(22,25,40),rgb(10,8,16),rgb(105,48,25),rgb(177,94,41)
local gold, brass, yellow, skin = rgb(255,179,8),rgb(190,99,10),rgb(255,229,84),rgb(255,204,45)
local blue, navy, cyan, teal = rgb(14,94,243),rgb(13,39,113),rgb(102,242,255),rgb(8,169,180)
local green, mint, purple, lilac = rgb(62,150,36),rgb(122,251,103),rgb(124,51,210),rgb(219,133,255)
local red, pink, fire = rgb(215,22,57),rgb(255,97,143),rgb(255,89,9)
local hoods = {nhea=green,e000=teal,e006=red}
local gunners = {h009=blue,hmtm=red,n00G=iron}
local beasts = {nvlk=teal,n000=steel,n005=purple}
local books = {tdex=green,tdx2=green,tint=blue,tin2=blue,tstr=red,tst2=red,tgxp=gold,I000=purple}
local flasks = {pghe=red,pgma=blue,I00P=green,I00T=purple,I00A=teal}
local rings = {rde4=silver,I003=cyan,rlif=mint,rwiz=blue,I00Z=fire,evtl=green,I008=yellow,ofir=fire,ofro=cyan}
local gems = {rhth=red,I00U=fire,I00X=yellow,I00K=purple,I00E=steel}
local ranks = {owtw=1,o002=2,o003=3,o001=4,hctw=1,h000=2,h002=3,h003=4}
local artillery = {o000=true,o007=true,h005=true,h00D=true,h001=true,o004=true,h004=true}
local marksmen = {o00F=true,o00E=true,o00K=true,o00L=true}
local wands = {whwd=mint,wneg=cyan,I00W=purple,I00R=fire,I00M=pink}
local bonds = {I00V=gold,I00I=silver,I00J=oak}
local masks = {I001=gold,I007=red}
local towerTint = {
	hctw=fire,h000=fire,h002=fire,h003=fire,h004=fire,h005=fire,h00D=red,h001=cyan,
	o000=red,o008=red,o005=coal,o007=iron,o00J=mint,o00L=green,o00K=gold,h00M=yellow,
}

-- Local +Z faces the lens. Keep every prop in a compact bust-sized volume.
function Portrait.draw(parent,code,team)
	local vp=Instance.new("ViewportFrame")
	vp.Name="Portrait_"..code
	vp.Size=UDim2.fromScale(1,1)
	vp.BackgroundTransparency=1
	vp.BorderSizePixel=0
	vp.Active=false
	vp.Ambient=rgb(144,155,185)
	vp.LightColor=rgb(255,243,215)
	vp.LightDirection=V(-.55,-.85,-.65)
	local cam=Instance.new("Camera")
	cam.FieldOfView=14
	cam.CFrame=CFrame.lookAt(V(0,1.75,15.8),V(0,0,0))
	cam.Parent=vp
	vp.CurrentCamera=cam
	local faction=team==2 and purple or blue

	local function box(f,x,y,z,color,shape)
		local p=Instance.new("Part")
		p.Size=V(x,y,z)
		if shape then p.Shape=shape end
		p.CFrame=f
		p.Anchored=true
		p.CastShadow=false
		p.CanCollide=false
		p.CanTouch=false
		p.CanQuery=false
		p.Color=color
		p.Parent=vp
	end
	local function ball(f,x,y,z,c)
		box(f,x,y,z,c,Enum.PartType.Ball)
	end
	local function disk(f,d,h,c)
		box(f*R(0,0,pi/2),h,d,d,c,Enum.PartType.Cylinder)
	end
	local function coin(f,d,h,c)
		disk(f*R(pi/2,0,0),d,h,c)
	end
	local function rod(a,b,w,c)
		box(CFrame.lookAt((a+b)*.5,b),w,w,(b-a).Magnitude+.035,c)
	end
	local function jewel(f,s,c)
		box(f*R(.28,.4,.78),s,s,s,c)
		box(f*F(-s*.13,s*.15,s*.57)*R(0,0,.785),s*.24,s*.24,.06,white)
	end
	local function torso(f,c,armor)
		box(f*F(0,-1.86,0),2.15,1.95,1.22,c)
		for _,k in sides do
			local arm=f*F(k*1.44,-1.62,0)*R(0,0,k*.28)
			box(arm,.88,1.55,1.14,c)
			if armor then
				ball(arm*F(0,.43,0),1.33,1.29,1.55,armor)
				disk(arm*F(0,.16,0),1.45,.2,gold)
			else
				box(arm*F(0,.5,0),1,.28,1.25,oak)
			end
		end
		disk(f*F(0,-.87,0),1.9,.28,c)
		box(f*F(0,-1.55,.67)*R(0,0,-.66),.33,2.28,.12,hide)
		box(f*F(.16,-1.36,.77)*R(0,0,-.66),.44,.36,.09,gold)
	end
	local function face(f,angry)
		disk(f,1.69,1.53,skin)
		ball(f*F(0,-.68,0),1.69,.35,1.69,skin)
		for _,k in sides do
			ball(f*F(k*.323,.02,.793),.145,.31,.092,black)
			if angry then box(f*F(k*.332,.27,.796)*R(0,-k*.36,k*.38),.46,.11,.11,black) end
		end
		for i=-2,2 do
			box(f*F(i*.121,angry and -.4 or -.445+.025*i*i,.861-.01*i*i)*R(0,i*.12,angry and 0 or i*.4),.16,.073,.055,black)
		end
	end
	local function hood(f,c)
		ball(f*F(0,.13,-.39),2.35,2.34,1.88,c)
		for _,k in sides do
			local side=f*F(k*.905,-.19,.14)*R(0,0,k*.21)
			box(side,.4,1.56,1.13,c)
			box(side*F(-k*.145,0,.585),.085,1.54,.075,gold)
			local top=f*F(k*.46,.844,.16)*R(0,0,-k*.58)
			box(top,1.32,.42,1.35,c)
			box(top*F(0,-.16,.69),1.24,.085,.08,gold)
		end
	end
	local function hand(f)
		box(f,.74,.69,.7,skin)
		box(f*F(-.34,.13,0),.25,.32,.49,skin)
	end
	local function tool(f,wrench,c)
		box(f,.25,2.8,.28,wrench and steel or oak)
		if wrench then
			box(f*F(0,1.1,0),.74,.36,.36,silver)
			for _,k in sides do
				box(f*F(k*.34,1.41,0)*R(0,0,-k*.39),.29,.73,.36,silver)
			end
			box(f*F(0,.31,.15),.1,.92,.05,iron)
		else
			box(f*F(0,1.21,0),1.17,.58,.58,c)
			for _,k in sides do box(f*F(k*.59,1.21,0),.19,.69,.69,c:Lerp(white,.27)) end
			box(f*F(0,1.21,.31),.26,.6,.06,brass)
		end
	end
	local function fist(f,c)
		box(f,1.09,1.02,.92,c)
		box(f*F(0,-.57,0),1.2,.23,1.08,brass)
		for i=-1,1 do
			box(f*F(i*.39,.2,.38),.34,.65,.41,c:Lerp(white,.29))
		end
		box(f*F(.44,-.18,.51)*R(0,0,-.33),.4,.59,.38,c)
	end
	local function shield(f,c)
		box(f,1.79,1.99,.38,gold)
		box(f*F(0,.68,0)*R(0,0,.785),1.28,1.28,.38,gold)
		box(f*F(0,-.84,0)*R(0,0,.785),1.28,1.28,.38,gold)
		box(f*F(0,0,.21),1.52,1.83,.11,c)
		for _,k in sides do box(f*F(0,k*.74,.21)*R(0,0,.785),1,1,.11,c) end
		box(f*F(0,.12,.34),.58,.8,.15,gold)
		for i=-1,1 do box(f*F(i*.275,.58,.34),.18,.29,.15,yellow) end
	end
	local function knight(c,titan)
		local brassKnight=code=="n007" or titan
		local f=F(brassKnight and -.38 or 0,brassKnight and -.14 or .16,0)*R(0,brassKnight and .33 or -.18,0)
		torso(f,brassKnight and faction or iron,brassKnight and silver or steel)
		disk(f*F(0,.05,0),2,1.74,c)
		ball(f*F(0,.79,0),2,.8,2,c)
		disk(f*F(0,.33,0),2.1,.18,c:Lerp(white,.28))
		box(f*F(0,-.13,.872),1.62,.76,.41,coal)
		for _,k in sides do
			box(f*F(k*.424,.033,1.107)*R(0,0,k*.19),.405,.138,.088,yellow)
			box(f*F(k*.58,-.622,.92),.58,.63,.42,c)
			if titan then
				box(f*F(k*1.1,.89,0)*R(0,0,-k*.57),.34,1.25,.55,gold)
			end
		end
		box(f*F(0,-.238,1.133),.238,1.39,.19,c)
		box(f*F(0,.343,.998),1.84,.19,.36,c)
		if brassKnight then
			for i=0,3 do
				local plume=f*F(-i*.241,1.427-.048*i*i,-i*.286)*R(.38+i*.25,0,-.12)
				ball(plume,.745,.987,1.15,faction:Lerp(cyan,.3-i*.084))
			end
			disk(f*F(0,1.006,.114),.615,.34,gold)
			shield(F(1.335,-1.36,1.19)*R(.02,-.22,.135),faction)
		else
			for _,k in sides do fist(F(k*1.29,-1.09,1.1)*R(.2,-k*.21,k*.31),steel) end
		end
	end

	local function gunner(c)
		local f=F(-.99,.1,0)*R(0,.35,0)
		torso(f,c)
		ball(f*F(0,-.6,.21),1.88,1,1.37,hide)
		face(f,true)
		for _,k in sides do box(f*F(k*.26,-.36,.87)*R(0,0,-k*.21),.62,.22,.16,hide) end
		ball(f*F(0,.8,-.17),2.01,.98,1.94,c)
		if code=="n00G" then
			for _,k in sides do box(f*F(k*.954,1.011,0)*R(0,0,-k*.564),.29,1.08,.424,silver) end
			box(f*F(-.298,.01,.824),.61,.414,.19,coal)
		end
		disk(f*F(0,.626,0),2,.325,c:Lerp(white,.21))
		local barrel=F(.647,-.706,.54)*R(0,.939,0)*R(-.411,0,0)
		coin(barrel,1.478,3.25,iron)
		for _,z in {-1.29,.63,1.47} do
			coin(barrel*F(0,0,z),1.66,.24,code=="hmtm" and silver or gold)
		end
		coin(barrel*F(0,0,1.632),1.141,.048,black)
		coin(F(.023,-1.75,1.173),1.72,.46,oak)
		coin(F(.023,-1.75,1.416),1.47,.053,hide)
		for i=0,3 do
			box(F(.023,-1.75,1.5)*R(0,0,i*pi/4),1.53,.147,.078,oak)
		end
		coin(F(.023,-1.75,1.545),.53,.25,gold)
	end
	local function archer(c)
		local f=F(-.516,.058,0)*R(0,.27,0)
		torso(f,c)
		face(f,true)
		hood(f,c)
		local bow=F(.572,-1.019,1.16)*R(0,.126,.329)
		box(bow,3.377,.388,.417,oak)
		box(bow*F(0,.228,0),3.728,.115,.164,silver)
		for _,k in sides do
			rod(bow*V(1.103,0,0),bow*V(1.28,.644*k,.49),.176,brass)
			rod(bow*V(1.28,.644*k,.49),bow*V(.794,1.084*k,.913),.18,gold)
			rod(bow*V(.794,1.084*k,.913),bow*V(-1,0,.03),.065,white)
		end
		box(bow*F(1.84,.228,0)*R(0,0,.785),.352,.352,.26,silver)
		hand(bow*F(-.203,-.26,0))
	end
	local function beast(c)
		local f=F(0,-.139,0)*R(.076,.376,0)
		ball(f,2.536,2.306,2.2,c)
		box(f*F(0,-.392,.86),1.63,.77,1.23,silver)
		box(f*F(0,-.2,1.542),.74,.413,.312,coal)
		box(f*F(0,-.82,.886),1.276,.396,.759,coal)
		for _,k in sides do
			box(f*F(k*.89,1.05,-.197)*R(0,0,k*.8),.88,.93,.625,c)
			box(f*F(k*.89,1.05,.14)*R(0,0,k*.8),.542,.546,.15,coal)
			box(f*F(k*.632,.208,.895)*R(0,k*.286,k*.266),.611,.351,.36,iron)
			box(f*F(k*.618,.194,1.082)*R(0,k*.286,k*.266),.351,.162,.104,yellow)
			box(f*F(k*.532,-.925,1.329)*R(0,0,-k*.14),.27,.572,.266,white)
			for i=1,3 do
				box(f*F(k*(1.14+i*.112),.49-i*.44,-.22)*R(0,0,k*.644),.955,.682,.937,code=="n005" and lilac or c)
			end
		end
		if code=="n000" then
			box(f*F(0,.783,.775),1.874,.405,.555,gold)
			jewel(f*F(0,.747,1.152),.463,blue)
		end
	end
	local function builder()
		local f=F(-.493,.033,0)*R(0,.236,0)
		local master=code=="o006"
		local mend=code=="n009"
		local color=master and fire or gold
		torso(f,mend and blue or faction)
		if master then ball(f*F(0,-.89,.136),1.953,1.037,1.143,hide) end
		face(f,false)
		if mend then
			hood(f,blue)
		else
			ball(f*F(0,.676,0),2.103,1.302,2.037,color)
			disk(f*F(0,.573,.204),2.29,.19,color)
			ball(f*F(0,.711,.043),.31,1.4,2.121,color:Lerp(yellow,.404))
			if master then coin(f*F(0,.879,1.037),.517,.173,yellow) end
		end
		local handle=F(1.204,-.676,1)*R(0,-.27,-.367)
		tool(handle,mend,master and gold or silver)
		hand(handle*F(0,-.412,0))
	end
	local item=F()*R(.082,-.39,.096)
	local function book(c)
		local big=code=="tdx2" or code=="tin2" or code=="tst2" or code=="I000"
		if big then
			box(item,1.984,2.421,.535,white)
			for _,k in sides do
				box(item*F(0,0,k*.313),2.149,2.664,.161,c)
				box(item*F(-.922,.897*k,0),.336,.225,.95,gold)
			end
			box(item*F(-.957,0,0),.25,2.678,.798,gold)
			box(item*F(.07,0,.434)*R(0,0,.785),1.045,1.045,.122,gold)
			jewel(item*F(.079,0,.563),.56,c:Lerp(white,.247))
		else
			box(item,1.886,2.124,.176,rgb(255,234,167))
			for _,k in sides do
				box(item*F(0,k*1.071,0),2.315,.481,.481,gold,Enum.PartType.Cylinder)
				box(item*F(0,k*1.071,0),2.032,.535,.535,c,Enum.PartType.Cylinder)
			end
			coin(item*F(0,0,.133),1.29,.174,c)
			jewel(item*F(0,0,.278),.554,yellow)
		end
	end
	local function potion(c)
		local f=F(0,-.409,0)*R(0,0,-.19)
		ball(f,2.24,2.121,2.24,c)
		ball(f*F(-.481,.377,.881),.234,.461,.168,white)
		disk(f*F(0,.932,0),.752,1.25,c:Lerp(white,.57))
		disk(f*F(0,1.568,0),1.059,.287,gold)
		disk(f*F(0,1.89,0),.778,.429,oak)
		disk(f*F(0,.674,0),1.831,.16,gold)
		coin(f*F(0,0,1.083),.928,.214,gold)
		if code=="pghe" then
			for i=0,1 do box(f*F(0,0,1.208)*R(0,0,i*pi/2),.695,.2,.114,white) end
		else
			jewel(f*F(0,0,1.223),.391,c)
		end
	end
	local function staff(f,c)
		box(f,.202,2.64,.194,oak)
		for _,k in sides do
			box(f*F(k*.33,.883,0)*R(0,0,-k*.453),.205,1.004,.284,gold)
			box(f*F(0,k*.453,0),.325,.278,.306,brass)
		end
		jewel(f*F(0,1.229,0),.668,c)
	end
	local function tower()
		local c=towerTint[code] or faction
		local f=F(0,-.476,0)*R(.134,.468,0)
		box(f,1.74,1.801,1.74,steel)
		box(f*F(0,.837,0),2.075,.337,2.075,c)
		box(f*F(0,-.753,0),2.091,.349,2.091,iron)
		for _,k in sides do
			for _,j in sides do box(f*F(k*.751,1.15,j*.751),.531,.438,.538,gold) end
		end
		box(f*F(0,-.157,.891),.62,.812,.11,coal)
		if code=="n008" then
			coin(f*F(0,0,.967),1.337,.286,gold)
			coin(f*F(0,0,1.145),.535,.216,iron)
		elseif artillery[code] then
			local gun=f*F(0,1.294,0)*R(-.264,0,0)
			coin(gun,.902,2.121,iron)
			coin(gun*F(0,0,.956),1.022,.282,c)
			coin(gun*F(0,0,1.099),.717,.089,coal)
		elseif marksmen[code] then
			local bow=f*F(0,1.409,0)
			for _,k in sides do
				rod(bow*V(0,0,0),bow*V(k*1.342,-.34,0),.256,oak)
				rod(bow*V(k*1.342,-.34,0),bow*V(0,-.473,0),.058,white)
			end
			jewel(bow,.66,c)
		else
			jewel(f*F(0,1.508,0),.894,c:Lerp(white,.216))
		end
		local rank=ranks[code]
		if rank then
			for i=1,rank do
				box(f*F((i-(rank+1)/2)*.314,.402,.918),.205,.32,.158,yellow)
			end
		end
	end

	if code=="n007" or code=="ogru" then
		knight(code=="n007" and gold or steel,false)
	elseif code=="e001" or code=="u001" then
		knight(code=="e001" and gold or silver,true)
	elseif code=="n009" or code=="opeo" or code=="o006" then
		builder()
	elseif gunners[code] then
		gunner(gunners[code])
	elseif beasts[code] then
		beast(beasts[code])
	elseif code=="n00D" then
		local f=F(-.531,.09,0)*R(0,.22,0)
		torso(f,purple)
		hood(f,purple)
		ball(f*F(0,0,.01),1.736,1.825,1.42,coal)
		for _,k in sides do ball(f*F(k*.33,0,.7),.2,.394,.138,cyan) end
		staff(F(1.092,-.187,.751)*R(0,0,-.177),lilac)
	elseif code=="nhea" or code=="e000" or code=="e006" then
		archer(hoods[code])
	elseif code=="hpea" or code=="hsor" then
		shield(item,faction)
		for _,k in sides do
			for j=0,1 do
				box(item*F(k*1.354,.359-j*.475,0)*R(0,0,k*.576),.974,.284,.27,gold)
			end
		end
	elseif code=="o00B" then
		tool(item*F(0,-.243,0)*R(0,0,-.612),false,red)
	elseif books[code] then
		book(books[code])
	elseif flasks[code] then
		potion(flasks[code])
	elseif bonds[code] then
		box(item,2.866,1.881,.214,bonds[code])
		box(item*F(0,0,.116),2.614,1.651,.098,rgb(255,238,181))
		for _,k in sides do box(item*F(k*.95,0,.169),.15,1.598,.101,bonds[code]) end
		coin(item*F(0,0,.235),1.256,.215,bonds[code])
		jewel(item*F(0,0,.363),.51,yellow)
	elseif rings[code] then
		local f=item*R(.35,0,0)
		local rim=code=="rde4" and steel or gold
		for i=1,16 do box(f*R(0,0,i*pi/8)*F(0,.885,0),.442,.283,.487,rim) end
		if code=="ofir" or code=="ofro" or code=="I008" then
			ball(f,1.635,1.635,1.635,rings[code])
			ball(f*F(-.317,.346,.694),.296,.44,.15,white)
			if code=="I008" then box(f*F(0,-1.466,0),.426,1.088,.401,oak) end
		else
			jewel(f*F(0,1.005,0),.857,rings[code])
		end
	elseif code=="I00B" or code=="bspd" then
		local c=code=="bspd" and oak or iron
		for _,k in sides do
			local f=F(k*.633,.095,-k*.227)*R(.05,.585,k*.102)
			box(f,1.046,1.835,1.12,c)
			box(f*F(0,-.708,.477),1.09,.74,1.921,c)
			box(f*F(0,-1.128,.477),1.17,.198,1.989,coal)
			box(f*F(0,.803,0),1.231,.432,1.265,gold)
			box(f*F(0,.135,.617),.944,.206,.135,brass)
		end
	elseif code=="I00O" then
		for i=1,9 do
			ball(item*R(0,0,i*pi*2/9)*F(.95,0,0),.932,1.013,1,white)
		end
		ball(item,1.725,1.891,1.184,coal)
		for _,k in sides do
			ball(item*F(k*.358,.13,.578),.25,.415,.19,yellow)
			ball(item*F(k*1.006,.256,.451),1.033,.565,.561,iron)
		end
	elseif code=="I00D" then
		shield(item,cyan)
	elseif code=="I00G" then
		for i=1,8 do
			local f=item*R(0,0,i*pi/4)
			box(f*F(0,.767,0),.066,1.54,.082,silver)
			for j=1,3 do box(f*F(0,j*.415,0),j*.359,.066,.08,white) end
		end
		jewel(item,.491,teal)
	elseif masks[code] then
		local c=masks[code]
		ball(item,2.246,2.641,1.432,c)
		for _,k in sides do
			box(item*F(k*.557,.177,.615)*R(0,k*.276,k*.329),.933,.406,.271,coal)
			box(item*F(k*.889,.812,0)*R(0,0,-k*.397),.325,1.465,.424,silver)
			box(item*F(k*.272,-.676,.654)*R(0,0,k*.094),.125,.63,.216,black)
		end
		box(item*F(0,.119,.813),.26,1.755,.212,brass)
	elseif code=="I006" or code=="I00Q" then
		hood(item,code=="I006" and purple or lilac)
		ball(item,1.791,1.818,1.451,coal)
		jewel(item*F(0,.85,.874),.45,lilac)
		if code=="I00Q" then
			for _,k in sides do ball(item*F(k*.33,0,.7),.16,.376,.111,cyan) end
		end
	elseif code=="ciri" or code=="clfm" then
		local c=code=="ciri" and blue or red
		for _,k in sides do
			local lapel=item*F(k*.607,0,0)*R(0,0,k*.21)
			box(lapel,1.22,2.408,.497,c)
			box(lapel*F(-k*.526,0,.26),.168,2.389,.16,gold)
			ball(lapel*F(k*.473,.926,0),1.24,.744,1.125,c)
		end
		jewel(item*F(0,.676,.425),.437,yellow)
	elseif wands[code] then
		staff(item*F(0,-.129,0)*R(0,0,-.429),wands[code])
	elseif code=="I004" or code=="I002" then
		fist(item*F(0,-.167,0)*R(0,0,-.212),code=="I004" and gold or iron)
		if code=="I002" then
			for i=-1,1 do box(item*F(i*.453,.789,.195)*R(0,0,-i*.134),.19,1.143,.225,silver) end
		end
	elseif code=="I00F" then
		shield(item,green)
	elseif code=="I00C" or code=="lgdh" then
		local feather=code=="I00C"
		for i=0,7 do
			local f=item*R(0,0,-.429)*F(-.241+.027*i*i,i*.371-1.19,0)*R(0,0,-i*.095)
			local s=(8-i)*.117
			box(f,s,.547,s,white)
			if feather then
				box(f*F(.248,0,0)*R(0,0,-.308),.773,.231,.247,cyan)
			elseif i==0 or i==2 then disk(f,s+.296,.238,gold) end
		end
	elseif Catalog.units[code] and Catalog.units[code].building then
		tower()
	else
		local c=gems[code] or faction
		local f=item*R(.1,0,.052)
		jewel(f,1.566,c)
		if code=="rhth" then
			for _,k in sides do ball(f*F(k*.633,.528,0),1.459,1.534,1.653,c) end
		end
		for _,k in sides do jewel(f*F(k*1.358,k*.646,0),.355,c:Lerp(white,.476)) end
	end
	vp.Parent=parent
	return vp
end
return Portrait

