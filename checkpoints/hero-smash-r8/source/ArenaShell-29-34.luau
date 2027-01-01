-- Menu-first release path. Set Shared.SmashMenuFirst=false before joining to
-- restore the unchanged plaza browser. All fight state remains server-owned.
if game:GetService("ReplicatedStorage").Shared:GetAttribute("SmashMenuFirst") ~= false then
    local S=script.Parent
    local Players=game:GetService("Players")
    local Shared=game:GetService("ReplicatedStorage").Shared
    local C=require(Shared.ArenaConfig)
    local Ring=game:GetService("ReplicatedStorage").RingCommon
    local Kits=require(Ring.RingKits)
    local Guide=require(Shared.CombatGuide)
    local Stage=require(Ring.RingStage)
    local U=require(S.SeriesUI)
    local Art=require(S.ArenaArt)
    local Sound=require(S.ReelSound).SFX
    local Input=game:GetService("UserInputService")
    local Run=game:GetService("RunService")
    local Stats=game:GetService("Stats")
    local Menu={}
    Menu.__index=Menu
    local rgb=Color3.fromRGB
    local navy=rgb(7,14,29)
    local panel=rgb(15,28,49)
    local gold=rgb(228,179,94)
    local paper=rgb(248,231,195)
    local muted=rgb(168,190,216)
    local purple=rgb(126,95,55)
    local red=rgb(255,132,123)
    local green=rgb(137,213,179)
    local tiers={"Easy","Medium","Hard"}
    local mapKeys={
        "map-01-storm-raid","map-02-falling-sanctum","map-03-wyrmglass-forge",
        "map-04-leviathan-choir","map-05-sunspire-grand-prix","map-06-the-thirteenth-hour",
        "map-07-foxfire-hollow","map-08-runaway-switchback","map-09-glassrun-glacier",
        "map-10-cutstring-theatre","map-11-cinderlift-mine","map-12-brushstroke-pass",
        "map-13-oathbreaker","map-14-starlight-midway","map-15-inversion-district",
        "map-16-titan-migration","map-17-scarab-vault",
    }
    local function box(host,name,color,alpha)
        local f=U.box(host,name,color or panel,alpha or 0)
        f.ClipsDescendants=true
        return f
    end
    local function rect(host,name,x,y,w,h,color,alpha)
        return U.rect(box(host,name,color,alpha),x,y,w,h)
    end
    local function text(host,name,value,x,y,w,h,size,color,align,bold)
        local l=U.rect(U.label(host,name,tostring(value),size,color or paper,align or Enum.TextXAlignment.Left),x,y,w,h)
        l.Font=if bold then Enum.Font.GothamBold else Enum.Font.GothamMedium
        l.TextWrapped=true
        l.TextTruncate=Enum.TextTruncate.None
        l.TextScaled=true
        U.make("UITextSizeConstraint",l,"TextLimit",{MinTextSize=10,MaxTextSize=size})
        return l
    end
    local function border(f,color,r)
        U.round(f,r or 8)
        U.make("UIStroke",f,"Rim",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,Color=color or gold,Thickness=1.1,Transparency=.24})
        return f
    end
    local Ornament=(function()
-- Native, resolution-independent antique-gold panel decoration.
-- No baked UI, no mesh, no texture or purchased asset dependency.
local Ornament={}
local rgb=Color3.fromRGB
Ornament.palette=table.freeze({
    ink=rgb(7,14,29),navy=rgb(12,23,44),panel=rgb(20,35,58),
    gold=rgb(207,158,74),light=rgb(255,222,150),shadow=rgb(88,55,26),
    quiet=rgb(117,110,95),paper=rgb(248,231,195),secondary=rgb(168,190,216),
    muted=rgb(132,148,169),ready=rgb(255,204,112),black=rgb(3,8,17),
})
local P=Ornament.palette
local function make(kind,parent,name,attributes)
    local o=Instance.new(kind)
    o.Name=name
    for k,v in attributes do o[k]=v end
    o.Parent=parent
    return o
end
local function line(parent,name,x,y,w,h,color,z)
    return make("Frame",parent,name,{
        Position=UDim2.new(x,0,y,0),Size=UDim2.fromOffset(w,h),
        BackgroundColor3=color,BorderSizePixel=0,Active=false,ZIndex=z,
    })
end
local function stroke(host,name,color,n,opacity)
    return make("UIStroke",host,name,{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
        Color=color,Thickness=n,Transparency=opacity or 0})
end
-- All inboard ornament geometry; callers decide the button's size/placement.
-- A nil accent renders standard antique gold, not a guessed rarity.
function Ornament.frame(host,accent,locked,detail)
    local z=host.ZIndex+1
    local edge=if locked then P.quiet else accent or P.gold
    local shine=if locked then P.quiet else P.light
    host.BackgroundColor3=if locked then P.ink else P.navy
    host.BorderSizePixel=0
    local gradient=make("UIGradient",host,"MetalSurface",{
        Rotation=90,Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,rgb(142,162,193)),
            ColorSequenceKeypoint.new(.11,rgb(255,255,255)),
            ColorSequenceKeypoint.new(.9,rgb(109,126,155)),
            ColorSequenceKeypoint.new(1,rgb(67,77,100)),
        }),
    })
    stroke(host,"OuterGold",edge,if detail then 1.8 else 1.1,if locked then .2 else .02)
    local inset=make("Frame",host,"InnerBevel",{
        Position=UDim2.fromOffset(4,4),Size=UDim2.new(1,-8,1,-8),BackgroundTransparency=1,
        BorderSizePixel=0,Active=false,ZIndex=z,
    })
    stroke(inset,"InnerGold",edge,.85,if locked then .55 else .31)
    if not detail then return end
    local sz=10
    for i,corner in {{0,0},{1,0},{0,1},{1,1}} do
        local x,y=corner[1],corner[2]
        local sx,sy=if x==0 then 1 else -1,if y==0 then 1 else -1
        local c=make("Frame",host,"Corner"..i,{
            Position=UDim2.new(x,sx*2,y,sy*2),AnchorPoint=Vector2.new(x,y),
            Size=UDim2.fromOffset(17,17),BackgroundTransparency=1,BorderSizePixel=0,Active=false,ZIndex=z,
        })
        local a=line(c,"EdgeH",x,y,sz,2,shine,z)
        a.AnchorPoint=Vector2.new(x,y)
        local b=line(c,"EdgeV",x,y,2,sz,shine,z)
        b.AnchorPoint=Vector2.new(x,y)
        local gem=make("Frame",c,"Faceted",{
            AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(x,sx*4,y,sy*4),
            Size=UDim2.fromOffset(5,5),Rotation=45,BackgroundColor3=edge,
            BorderSizePixel=0,Active=false,ZIndex=z+1,
        })
        stroke(gem,"Facet",shine,.7,.12)
    end
    local crest=make("Frame",host,"Crest",{
        AnchorPoint=Vector2.new(.5,.5),Position=UDim2.new(.5,0,0,4),Size=UDim2.fromOffset(7,7),
        Rotation=45,BackgroundColor3=edge,BorderSizePixel=0,Active=false,ZIndex=z+1,
    })
    stroke(crest,"Facet",shine,.8,.1)
end
-- Only the passed source image key is used. This layer is purely decorative,
-- leaves the button's actual click target and live text untouched, and
-- cannot invent or fetch a Roblox asset ID.
function Ornament.icon(host,key,art,size,left)
    local shell=make("Frame",host,"IconMount",{
        Position=UDim2.new(0,left or 10,.5,-size/2),Size=UDim2.fromOffset(size,size),
        BackgroundTransparency=1,BorderSizePixel=0,Active=false,ZIndex=host.ZIndex+2,
    })
    local image=art.image(shell,key,true)
    image.Active=false
    image.ZIndex=shell.ZIndex
    return shell
end
-- Single ordered serpentine path geometry, independent of game save data.
-- The caller passes actual count and row size. No tier pages or new nodes.
function Ornament.path(count,width,nodeWidth,nodeHeight,gap,cols)
    assert(count>0 and cols>0 and nodeWidth>0 and nodeHeight>0)
    local span=cols*nodeWidth+(cols-1)*gap
    assert(span<=width+1,"path too wide")
    local start=(width-span)/2
    local points={}
    for i=1,count do
        local row=math.floor((i-1)/cols)
        local localCol=(i-1)%cols
        local col=if row%2==0 then localCol else cols-1-localCol
        local x=start+col*(nodeWidth+gap)
        local y=row*(nodeHeight+gap*2)
        points[i]={x=x,y=y,cx=x+nodeWidth/2,cy=y+nodeHeight/2,row=row,col=col}
    end
    return points,math.ceil(count/cols)*(nodeHeight+2*gap)-2*gap
end
-- Straight link segments behind actual node buttons. Color expresses only
-- caller-confirmed progress (cleared/readiness), not resource grants.
function Ornament.link(parent,a,b,color)
    local dx,dy=b.cx-a.cx,b.cy-a.cy
    local line=make("Frame",parent,"PathLink",{
        AnchorPoint=Vector2.new(.5,.5),
        Position=UDim2.fromOffset((a.cx+b.cx)/2,(a.cy+b.cy)/2),
        Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy),7),Rotation=math.deg(math.atan2(dy,dx)),
        BackgroundColor3=color or P.shadow,BorderSizePixel=0,Active=false,ZIndex=parent.ZIndex,
    })
    stroke(line,"RouteEdge",color or P.shadow,1,.08)
    return line
end
return table.freeze(Ornament)
    end)()
    local skinDimensions={
        ["frame-campaign-node"]={512,512,192,192},
        ["frame-badge-vip"]={512,149,192,56},
        ["frame-hero-card"]={372,512,139,192},
        ["frame-campaign-node-locked"]={512,512,192,192},
        ["frame-player-card"]={512,138,192,52},
        ["frame-button-secondary"]={512,96,192,36},
        ["frame-badge-owned"]={512,149,192,56},
        ["frame-button-locked"]={512,96,192,36},
        ["frame-nav-bar"]={512,47,192,18},
        ["frame-modal-panel-small"]={512,355,192,133},
        ["frame-modal-panel"]={512,320,192,120},
        ["frame-hero-card-locked"]={372,512,139,192},
        ["frame-button-primary"]={512,96,192,36},
    }
    skinDimensions["r2-button-primary"]={1024,363,128,45}
    skinDimensions["r2-button-disabled"]={1024,401,128,50}
    skinDimensions["r2-header-panel"]={1024,372,128,47}
    skinDimensions["r2-sidebar-tab-active"]={512,216,128,54}
    skinDimensions["r2-keybind-pill"]={512,289,80,45}
    skinDimensions["r2-sidebar-tab"]={512,212,128,53}
    skinDimensions["r2-button-secondary"]={1024,355,128,44}
    skinDimensions["r2-button-back"]={512,224,128,56}
    skinDimensions["r2-modal-panel"]={1024,977,128,122}
    skinDimensions["r2-button-danger"]={1024,410,128,51}
    local r2Frames={
        ["frame-button-primary"]="r2-button-primary",
        ["frame-button-secondary"]="r2-button-secondary",
        ["frame-button-locked"]="r2-button-disabled",
        ["frame-nav-bar"]="r2-header-panel",
        ["frame-modal-panel"]="r2-modal-panel",
        ["frame-modal-panel-small"]="r2-modal-panel",
        ["frame-settings-card"]="r2-modal-panel",
    }
    local function frameArt(host,key,locked,detail,accent)
        host.BackgroundTransparency=1
        host.BorderSizePixel=0
        key=r2Frames[key] or key
        local w,h=host.Size.X.Offset,host.Size.Y.Offset
        local banner=key:sub(1,12)=="home-banner-"
        local dim=skinDimensions[key]
        if banner then
            dim=({
                ["home-banner-campaign"]={1024,214,256,54},
                ["home-banner-pvp"]={1024,220,256,55},
                ["home-banner-training"]={1024,216,256,54},
            })[key]
        end
        local pill=banner or key:find("button") or key:find("sidebar") or key:find("pill")
        local function plate()
            local body=U.make("Frame",host,"Inset",{Position=UDim2.fromOffset(2,2),
                Size=UDim2.new(1,-4,1,-4),BorderSizePixel=0,BackgroundColor3=navy,Active=false,ZIndex=0})
            U.round(body,math.clamp(h*.16,5,12))
            return body
        end
        -- Tall decorative textures collapse their center ornament over text
        -- in a shallow header. Keep a real navy text surface and gold bevel.
        if key=="r2-header-panel" then
            local body=plate()
            Ornament.frame(body,accent,locked,true)
            return host
        end
        -- For extra-wide calls to action, the reference calls for a single
        -- continuous metal surface, not a nine-sliced highlight seam.
        if not banner and pill and h>0 and w>=4.5*h then
            local body=plate()
            Ornament.frame(body,accent,locked,true)
            if key=="r2-button-primary" then
                local gradient=body:FindFirstChild("MetalSurface")
                body.BackgroundColor3=Color3.new(1,1,1)
                gradient.Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,rgb(225,159,56)),
                    ColorSequenceKeypoint.new(.13,rgb(255,200,97)),
                    ColorSequenceKeypoint.new(.32,rgb(148,89,24)),
                    ColorSequenceKeypoint.new(.82,rgb(99,55,12)),
                    ColorSequenceKeypoint.new(1,rgb(223,153,47)),
                })
            end
            return host
        end
        -- Square icon controls cannot fit both ends of a landscape texture.
        if pill and h>0 and w>0 and w<1.7*h then
            local body=plate()
            body.BackgroundColor3=Color3.new(1,1,1)
            U.grad(body,panel,navy,90)
            U.line(body,if locked then muted else accent or gold,1.6,.09)
            return host
        end
        local image=Art.image(host,key,true)
        image.ZIndex=0
        image.Active=false
        if not (image:GetAttribute("NetworkImage") or image:GetAttribute("LocalImage")) then
            Ornament.frame(plate(),accent,locked,detail)
            return host
        end
        if not dim or key:find("campaign%-node") or key:find("badge%-") then return host end
        if key=="r2-modal-panel" or key=="r2-header-panel" then
            local inset=plate()
            inset.Position=UDim2.fromOffset(6,6)
            inset.Size=UDim2.new(1,-12,1,-12)
            image.ZIndex=1
        end
        -- Local fallback swaps full-size PNGs for compact EditableImages.
        -- Slice in the currently bound texture's pixels, including after a swap.
        local function slice()
            local at=if image:GetAttribute("LocalImage")==true then 3 else 1
            local aw,ah=dim[at],dim[at+1]
            local left=math.floor(aw*(if banner then .285 elseif pill then .31 else .20))
            local right=if banner then math.floor(aw*.175) else left
            local edge=math.floor(ah*(if pill then .46 else .21))
            local width=if w>0 then w else aw
            local height=if h>0 then h else ah
            local scale=if pill then height/ah else 26/math.max(left,edge)
            image.SliceCenter=Rect.new(left,edge,aw-right,ah-edge)
            image.SliceScale=math.max(.001,math.min(scale,(width-1)/(left+right),(height-1)/(2*edge)))
            image.ScaleType=Enum.ScaleType.Slice
        end
        slice()
        if image:GetAttribute("NetworkImage") then image:GetAttributeChangedSignal("LocalImage"):Connect(slice) end
        return host
    end
    -- Independently approved glyphs retain their own key/asset ID. Existing
    -- network attributes cannot silently resolve to older ungraded artwork.
    local approvedGlyphs={
        ["icon-bolt"]="bolt",["icon-lock"]="padlock",["icon-shop"]="shop-cart",
        ["icon-controller"]="controller",["icon-close"]="close",
        ["icon-hamburger"]="hamburger",["icon-plus"]="plus",
    }
    local r2Glyphs={
        ["icon-hero-token"]="hero-token",["icon-gold-coin"]="coins",["icon-swords"]="swords",
        ["icon-shield"]="shield",["icon-quest"]="scroll",["icon-clock"]="clock",
        ["icon-trophy"]="trophy",["icon-sword"]="sword",["icon-gift"]="gift",
        ["icon-target"]="target",["icon-up"]="up",["icon-down"]="down",["icon-arrow"]="arrow",
        ["icon-play"]="play",["icon-back"]="back",["icon-check"]="check",["icon-retry"]="retry",
        ["icon-keyboard"]="keyboard",["icon-joystick"]="joystick",
    }
    local function icon(host,key,size,x,y)
        local mount=rect(host,"IconMount",x,y,size,size,navy,1)
        local graded=approvedGlyphs[key]
        if graded then
            key="graded-"..graded..(if size>=48 then "-512" else "-256")
        elseif r2Glyphs[key] then
            local base="r2-"..r2Glyphs[key]
            key=if size>=48 and Art.id(base.."-512") then base.."-512" else base.."-256"
        elseif key=="icon-chest" then key="r2-treasure-chest"
        elseif key=="icon-token-shard" then key="r2-token-shard"
        end
        local im=Art.image(mount,key,true)
        im.Active=false
        return mount
    end
    local function role(code)
        local k=Kits.get(code)
        if not k then return "" end
        return (if k.ranged then "Ranged" else "Melee").." · "..k.weapon:gsub("^%l",string.upper)
    end
    local function rivals(tier,stage)
        if C.smashCampaignRivals then return C.smashCampaignRivals(tier,stage) end
        return C.enemies[2][stage]
    end

    local function button(self,host,name,title,x,y,w,h,action,primary,sub)
        local b=U.rect(U.make("TextButton",host,name,{Text="",AutoButtonColor=false,BorderSizePixel=0,
            BackgroundTransparency=1,Selectable=action~=nil,Interactable=action~=nil}),x,y,w,h)
        local modeIcon=({Campaign="icon-quest",PvP="icon-swords",Training="icon-bolt"})[name]
        local mode=modeIcon~=nil
        local key=if not action then "frame-button-locked" elseif name=="Back" then "r2-button-back"
            elseif name=="Decline" or name=="Cancel" then "r2-button-danger"
            elseif primary and not mode then "frame-button-primary" else "frame-button-secondary"
        local compactBot=name=="BotPractice" and not action and not self.portrait and self.h<465
        frameArt(b,key,not action,mode or primary,if primary and action then Ornament.palette.ready else nil)
        local ink=if action then paper else muted
        if mode then
            local sz=math.min(h-6,44)
            icon(b,if action then modeIcon else "icon-lock",sz,12,(h-sz)/2)
            local tx=sz+20
            text(b,"Title",title,tx,2,w-tx-26,if sub then h*.55 else h-4,if h<43 then 18 else 26,ink,nil,true).Font=Enum.Font.Garamond
            if sub then text(b,"Detail",sub,tx,h*.54,w-tx-28,h*.43,13,muted) end
            text(b,"Arrow","›",w-25,0,21,h,28,action and gold or muted,Enum.TextXAlignment.Center,true)
        else
            text(b,"Title",title,8,if sub then 2 else 0,w-16,if sub then h*.56 else h,if compactBot then 15 elseif primary then 20 else 16,ink,Enum.TextXAlignment.Center,true)
            if sub then text(b,"Detail",sub,7,h*.54,w-14,h*.43,12,muted,Enum.TextXAlignment.Center) end
        end
        if action then
            b.Activated:Connect(function()
                if self.dead or not self.lobby then return end
                U.playUI(U.buttonCue(name,primary))
                action()
            end)
        end
        return b
    end
    local function silhouette(host,code)
        -- Dedicated alpha-only black hero outline. Never request a full-color
        -- portrait for an unowned entry, even as a visual fallback.
        local portraitKey=Art.key(code)
        local key=portraitKey and portraitKey:gsub("^hero%-","silhouette-",1)
        host.BackgroundTransparency=1
        if key and (Art.id(key) or (Art.hasLocal and Art.hasLocal(key))) then
            local image=Art.image(host,key,true)
            image.ImageColor3=rgb(0,0,0)
            image.Active=false
            return image
        end
        -- Missing outline is an anonymous black locked window, not a
        -- substitute portrait; approved assets may populate it later.
        local black=rect(host,"Unknown",0,0,host.Size.X.Offset,host.Size.Y.Offset,navy,1)
        black.Active=false
        return black
    end
    local function portrait(host,code,x,y,w,h,owned)
        local f=frameArt(rect(host,if owned then "Hero_"..code else "UnrevealedHero",x,y,w,h,navy),if owned then "frame-hero-card" else "frame-hero-card-locked",not owned,false)
        local inset=math.min(4,w*.08,h*.08)
        local photo=rect(f,"PortraitWindow",inset,inset,w-2*inset,h-2*inset,navy)
        if owned then
            local label=text(photo,"Fallback",C.names[code] or code,3,2,w-2*inset-6,h-2*inset-4,13,muted,Enum.TextXAlignment.Center,true)
            local image=Art.image(photo,Art.key(code))
            image.ZIndex=label.ZIndex+1
        else
            silhouette(photo,code)
            local sz=math.min(24,w*.42,h*.42)
            icon(photo,"icon-lock",sz,(w-2*inset-sz)/2,(h-2*inset-sz)/2)
        end
        return f
    end

    local function portraitPoster(host,code,x,y,w,h,owned,showRole)
        local pw=math.min(w,h*.724)
        local ph=pw/.724
        local f=rect(host,"PortraitPoster",x+(w-pw)/2,y+(h-ph)/2,pw,ph,navy,1)
        local photo=rect(f,"PosterWindow",pw*.145,ph*.135,pw*.71,ph*.58,navy)
        U.round(photo,math.max(5,pw*.07))
        if owned then Art.image(photo,Art.key(code)) else silhouette(photo,code) end
        local order=table.find(C.order,code) or 1
        local colors={"home-card-red","home-card-blue","home-card-violet"}
        local overlay=Art.image(f,if owned then colors[(order-1)%#colors+1] else "home-card-locked",true)
        overlay.Active=false
        if not owned then
            local size=math.min(28,pw*.27,ph*.25)
            icon(f,"icon-lock",size,(pw-size)/2,ph*.38-size/2)
        end
        text(f,"PosterName",if owned then C.names[code] else "LOCKED",pw*.08,ph*.735,pw*.84,math.max(13,ph*.082),
            math.clamp(pw*.13,11,17),if owned then paper else muted,Enum.TextXAlignment.Center,true).Font=Enum.Font.Garamond
        if showRole then text(f,"PosterRole",if owned then role(code):match("^[^ ]+") else "LVL "..C.levels[code],
            pw*.10,ph*.825,pw*.80,math.max(12,ph*.072),11,muted,Enum.TextXAlignment.Center).Font=Enum.Font.Garamond end
        return f
    end

    local function memory()
        local ok,mb=pcall(Stats.GetTotalMemoryUsageMb,Stats)
        return if ok then math.floor(mb*100+.5)/100 else -1
    end
    local function cleared(s)
        return s.done[1][2]+s.done[2][2]+s.done[3][2]
    end
    local function own(s,code,kind)
        if not s or not code then return false end
        local access=if kind=="campaign" then s.campaignOwned else s.owned
        return access~=nil and access[code]==true
    end
    -- The shared C.order is the authored unlock sequence, not an invented
    -- acquisition timestamp. Group owned first, then all unowned in that order.
    local function progression(s)
        local owned,locked={},{}
        for _,code in C.order do
            if own(s,code) then table.insert(owned,code) else table.insert(locked,code) end
        end
        local count=#owned
        for _,code in locked do table.insert(owned,code) end
        return owned,count
    end
    Menu.progression=progression
    local function valid(s,team,kind)
        if #team~=3 then return false end
        local seen={}
        for _,code in team do
            if seen[code] or not own(s,code,kind) then return false end
            seen[code]=true
        end
        return true
    end
    local function teamFor(s,kind)
        local stored=if kind=="campaign" then s.campaignTeams[2] else s.teams[2]
        if stored and valid(s,stored,kind) then return table.clone(stored) end
        local team={}
        for _,code in C.order do if own(s,code,kind) and #team<3 then table.insert(team,code) end end
        return team
    end
    local function stat(host,name,value,fraction,x,y,w)
        text(host,name,name.."  •  "..value,x,y,w,19,14,paper)
        local track=border(rect(host,name.."Bar",x,y+20,w,8,navy),purple,3)
        rect(track,"Value",0,0,w*math.clamp(fraction,0,1),8,gold)
    end
    local function gameStats(host,code,x,y,w)
        local k=Kits.get(code)
        if not k then return end
        local maxPower,maxRate=0,0
        for _,other in C.order do
            local kit=Kits.get(other)
            if kit then maxPower=math.max(maxPower,kit.basic.pct) maxRate=math.max(maxRate,kit.attackSpeed) end
        end
        stat(host,"Power",string.format("%.1f%% base hit",k.basic.pct),k.basic.pct/maxPower,x,y,w)
        stat(host,"Attack speed",string.format("%.2f/s",k.attackSpeed),k.attackSpeed/maxRate,x,y+33,w)
        text(host,"Weight","Weight · same base launch physics",x,y+64,w,20,12,muted)
        local count=0
        for _,key in {"Q","E","R","T"} do
            local skill=k.skills[key]
            if skill then
                count+=1
                text(host,"Ability"..key,skill.name..(skill.passive and " · passive" or ""),x,y+85+(count-1)*20,w,19,12,paper)
            end
        end
    end
    local function shopRows(s)
        return s.shop and s.shop.rows or {}
    end
    local function heroRow(s,code)
        for _,r in shopRows(s) do if r.key=="hero_"..code then return r end end
    end
    local function availability(s,code)
        local r=heroRow(s,code)
        if s.owned[code] then return "Owned",nil end
        local level=C.levels[code]
        return "Earn free at Level "..level,r
    end
    -- Read-only reference. No values from this book enter the combat engine.
    local function controlMap(device,k)
        if device=="GAMEPAD" then
            return {attack="X",heavy="Y",jump="A",guard="LT",recover="B",side="stick / D-pad side",up="stick / D-pad up",down="stick / D-pad down",move="left stick / D-pad",slots={"LB","RB","RT","LS click","RS click"}}
        elseif device=="TOUCH" then
            return {attack=k.ranged and "SHOT" or "HIT",heavy="SWEEP",jump="JUMP",guard="GUARD",recover="RISE",side="stick side",up="stick up",down="stick down",move="left stick",slots={"skill tile 1","skill tile 2","skill tile 3","skill tile 4","Soul Pact tile"}}
        end
        local app=if typeof(S)=="Instance" then S:FindFirstChild("RingApp") else S.RingApp
        local mod
        if app then local ok,result=pcall(require,app:FindFirstChild("RingInput")) if ok and result.keyLabel then mod=result end end
        if mod then
            local function key(action,aliases)
                local value=mod.keyLabel(action)
                if app:GetAttribute("Key_"..action)==nil and aliases then value..=" / "..aliases end
                return value
            end
            local left,right,up,down=key("left","Left"),key("right","Right"),key("up","Up"),key("down","Down")
            return {attack=key("attack").." / left click",heavy=key("heavy").." / right click",jump=key("jump"),guard=key("guard","E"),recover=key("special"),side=left.."/"..right,up=up,down=down,move=left.." · "..right.." · "..up.." · "..down,slots={key("Q"),key("E"),key("R"),key("T","T"),key("extra1")}}
        end
        return {attack="J / left click",heavy="K / right click",jump="Space",guard="E / Shift",recover="Q",side="A/D or left/right",up="W / up arrow",down="S / down arrow",move="WASD / arrows",slots={"1","2","3","4 / T","Y"}}
    end
    local function f(n) return string.format("%.1f",n or 0) end
    local function weaponRef(k,m,mult)
        local low=(m.baseDamage or k.baseDamage)+(m.dice or k.dice or 0)
        local high=(m.baseDamage or k.baseDamage)+(m.dice or k.dice or 0)*(m.sides or k.sides or 1)
        local scale=k.basic.pct/math.max(.001,k.basic.rawDamage)*(if m.key=="secondary" then 1.38 else 1)*(mult or 1)
        return f(low*scale).."–"..f(high*scale).."% base damage"
    end
    local function launchRef(m,t)
        local b=(m.kb or 0)*(t and t.push or 1)
        local g=(m.growth or 0)*(t and t.growth or 1)
        local a=t and t.angle or m.angle
        if b==0 and g==0 then return "No authored launch" end
        local rating=b+100*g
        local strength=if rating<45 then "Light" elseif rating<90 then "Medium" else "Strong"
        return strength.." launch"..(a and (if a>65 then " · Upward" elseif a<0 then " · Downward" else " · Outward") or "")
    end
    local function moveRows(code,device)
        local k=Kits.get(code)
        if not k then return {} end
        local c=controlMap(device,k)
        local rows={}
        local function add(group,name,input,damage,launch,detail,key)
            table.insert(rows,{group=group,name=name,input=input,damage=damage,launch=launch,detail=detail,key=key})
        end
        local ground=Kits.ground[code]
        for _,d in {{"Jab","Tap "..c.attack},{"Jab2","Repeat neutral "..c.attack},{"Jab3","Repeat neutral "..c.attack},{"Rapid","Continue neutral "..c.attack},{"SideTilt",c.side.." + "..c.attack},{"UpTilt",c.up.." + "..c.attack},{"DownTilt",c.down.." + "..c.attack}} do
            local t=ground[d[1]]
            add("GROUND",t.name,d[2],weaponRef(k,k.basic),launchRef(k.basic,t),
                if d[1]=="Rapid" then "Flurry contact; requires prior releases." elseif d[1]=="Jab3" then "Connected third beat can add 15%." else "Tap / release; direction read at release.",d[1])
        end
        add("GROUND",k.secondary.name,"Neutral tap "..c.heavy,weaponRef(k,k.secondary),launchRef(k.secondary,nil),"Tap only; held release can use a bound skill instead.","HeavyNeutral")
        for _,d in {{"SideFinish",c.side},{"UpFinish",c.up},{"DownFinish",c.down}} do
            local t=ground[d[1]]
            add("GROUND",t.name,d[2].." + tap "..c.heavy,weaponRef(k,k.secondary),launchRef(k.secondary,t),"Direction selected at release.","Ground"..d[1])
        end
        add("CHARGE",if code=="Vesp" then "Ruinspike" else "Charged "..k.basic.name,"Hold "..c.attack.." then release",weaponRef(k,k.basic,4),"Strong charged launch","Full charge shown. Partial charge and defense reduce damage.","ChargedBasic")
        local alt=k.secondaryKey and k.skills[k.secondaryKey]
        if code=="Vesp" then
            add("CHARGE","Totality","Fully hold "..c.heavy.." then release",weaponRef(k,k.secondary,4),"Strong pull and blast","Valid landing and caught rival needed; pull is not a hit.","ChargedHeavy")
        elseif alt and not alt.disabled and not alt.passive and alt.mode~="passive" then
            add("CHARGE",alt.name.." (held alternate)","Hold "..c.heavy.." then release",f(alt.pct).."% base damage",launchRef(alt,nil),"Learned alternate if ready at press; charged weapon otherwise.","ChargedHeavy")
        else
            add("CHARGE","Charged "..k.secondary.name,"Hold "..c.heavy.." then release",weaponRef(k,k.secondary,4),launchRef(k.secondary,nil),"Maximum raw weapon-roll reference.","ChargedHeavy")
        end
        local a=Kits.air[code]
        local tune=Kits.airTuning(code,k.ranged)
        for _,d in {{"Sweep",1,"neutral","Neutral arc or projectile fan/pulse"},{"Reach",4,"forward","Forward reach / shot curve"},{"Backstrike",5,"backward","Reverse strike exists in the kit but current controls did not reproduce it."},{"Launcher",2,c.up,"Upward strike or staff sky cast"},{"Spike",3,c.down,"Downward strike; airborne sweet spot can spike"}} do
            local note=d[4]
            if d[1]=="Launcher" then note..=k.ranged and " · projectile 82° when applicable" or " · melee "..f(tune[2]).."°"
            elseif d[1]=="Backstrike" then note..=" · authored counter "..f(tune[6]).."°"
            elseif d[1]=="Spike" then note..=k.ranged and " · projectile −64° air / 42° ground" or " · melee sweet spot −"..f(tune[4]).."°" end
            local input=if d[1]=="Backstrike" then "Authored; manual input not verified" else "Airborne "..d[3].." + "..c.attack
            add("AIR",d[1].." · "..a.names[d[2]],input,weaponRef(k,k.basic),note,"Damage per contact. Multiple projectiles may miss.",d[1])
        end
        add("AIR",if k.ranged then "Heavy aerial projectile" else "Heavy aerial sweep/up/down","Airborne "..c.heavy.." + optional direction",weaponRef(k,k.secondary),launchRef(k.secondary,nil),if k.ranged then "Ranged heavy does not use the light five-way classifier." else "Melee heavy can Sweep, Launcher or Spike.","AirHeavy")
        for i,display in {"Q","E","R","T","extra1"} do
            local raw=Guide.key(code,display)
            local m=if raw=="extra1" then k.extraSkills[1] else k.skills[raw]
            if m then
                local passive=m.passive or m.mode=="passive"
                local input=if passive then "Passive · no key" elseif m.disabled then "Disabled" else c.slots[i]
                if not passive and not m.disabled and m.mode=="hold" then input="Hold "..input.." then release" end
                local hud=Guide.word(code,raw)
                local name=m.name..(hud~="" and hud~=m.name and (" · HUD "..hud) or "")
                local damage=if m.manualRazor then f(k.low/10).."–"..f(k.high*.4).."% by charge tier" elseif m.pct and m.pct>0 then f(m.pct).."% "..(code=="Vesp" and "split across hits" or "per contact") else "No direct damage listed"
                local detail=if passive then "Automatic effect: "..(m.status or m.kind) elseif m.disabled then tostring(m.disabled) else (m.kind or "active").." · "..((m.cd or 0)/60).."s kit cooldown"..((m.hits or 0)>1 and (" · "..m.hits.." authored contacts") or "")..(m.status and (" · "..m.status) or "")
                add("HERO SKILLS",name,input,damage,launchRef(m,nil),detail,raw)
            end
        end
        add("RECOVERY & DEFENSE","Jump / air jump",c.jump,"—","—",k.jumps.." total jumps (ground + "..(k.jumps-1).." air).","Jump")
        add("RECOVERY & DEFENSE","Short hop","Quick tap "..c.jump.." / "..c.jump.." + attack","—","—","Release within 3 simulation ticks or attack with buffered jump; 70% initial jump velocity.","ShortHop")
        add("RECOVERY & DEFENSE","Recovery rise",c.recover.." + aim inward","—","82 studs/s initial vertical velocity","Use once before landing. Separate from ability 1.","Recovery")
        add("RECOVERY & DEFENSE","Fast fall / drop",c.down.." while falling / twice on safe one-way floor","—","—","Double down only drops when stable floor below.","FastFall")
        add("RECOVERY & DEFENSE","Shield / parry","Hold "..c.guard.." / tap just before impact","—","Brief parry window · then recover","Melee parry can stun attacker; ranged parry blocks. Zero shield breaks.","Parry")
        add("RECOVERY & DEFENSE","Roll / air dodge",c.guard.." + side / airborne "..c.guard,"—","—","One air dodge per landing; horizontal/vertical direction supported.","AirDodge")
        add("RECOVERY & DEFENSE","Grab / throw",c.guard.." + "..c.attack.."; "..c.move.." throw","6% throw / 4% down / 1.5% pummel","Strong outward throw · Down throw is lighter","Ground grab in reach; different presses shorten opponent grip.","Grab")
        add("RECOVERY & DEFENSE","Ledge catch / climb / roll / strike","Near ledge; inward/up, jump, guard or attack","—","—","One catch before landing. Down/out releases; 120-tick timeout.","Ledge")
        add("RECOVERY & DEFENSE","Tech / landing recovery","Tap "..c.guard.." near hard landing","—","—","Tap just before landing; side input rolls. Well timed aerials may recover sooner.","Tech")
        add("RECOVERY & DEFENSE","Directional influence",c.move.." during launch hit-stop","—","Up to ±12°; no extra velocity","Vector rotation, not separate SDI displacement.","DI")
        add("TEAM","Reserve entry","Automatic after KO","—","—","Campaign/PvP only. Single-hero training/showcase has no reserve.","Reserve")
        return rows
    end
    Menu.moveRows=moveRows

    function Menu:openMoves(code,options)
        options=options or {}
        if not own(self.ctx.state,code) then return nil end
        local kit=Kits.get(code)
        if not kit then return nil end
        if self.movesOverlay then self.movesOverlay:close() end
        local modal=U.layer(self.gui,"SmashMoveList",245)
        modal.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
        modal.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
        local book={layer=modal,device=if Input.PreferredInput==Enum.PreferredInput.Gamepad then "GAMEPAD" elseif Input.PreferredInput==Enum.PreferredInput.Touch then "TOUCH" else "KEYBOARD"}
        local owner=self
        local guiService=game:GetService("GuiService")
        local previousFocus=guiService.SelectedObject
        local menuLayerWasEnabled=self.lobby~=nil and self.layer.Enabled
        if menuLayerWasEnabled then self.layer.Enabled=false end
        function book:close()
            if self.closed then return end
            self.closed=true
            if self.resize then self.resize:Disconnect() end
            if self.inputConnection then self.inputConnection:Disconnect() end
            self.layer:Destroy()
            if menuLayerWasEnabled and owner.lobby and owner.layer then owner.layer.Enabled=true end
            if owner.movesOverlay==self then owner.movesOverlay=nil end
            if previousFocus and previousFocus.Parent and Input.PreferredInput==Enum.PreferredInput.Gamepad then
                guiService.SelectedObject=previousFocus
            end
            if options.onClose then options.onClose() end
        end
        function book:scroll(delta)
            local list=self.list
            if list and list.Parent then
                list.CanvasPosition=Vector2.new(0,math.clamp(list.CanvasPosition.Y+delta,0,math.max(0,list.CanvasSize.Y.Offset-list.AbsoluteSize.Y)))
            end
        end
        self.movesOverlay=book

        -- Match RingEngine.castTicks, including active skills whose kit restores a source cooldown.
        local function cooldown(m)
            if not m or m.disabled then return "—" end
            local ticks=m.cd or 0
            if ticks==0 and m.mode=="active" and not (m.legendary or m.alternate or m.manualRazor) and m.sourceRank then
                ticks=math.ceil(math.clamp(m.sourceRank.cd or 0,0,15)*60)
            end
            if ticks==0 and (m.passive or m.mode=="passive") then return "—" end
            return string.format("%.3gs",ticks/60)
        end
        -- Read the same untransformed weapon periods as Smash combat. No live fighter is created.
        if not self.bookPace then
            local engine=require(Ring.RingEngine)(Stage,Kits)
            local pace={}
            for _,hero in C.order do
                local k=Kits.get(hero)
                local profile=engine.weaponProfile({code=hero,cooldownsOnly=true})
                local haste,seen=0,{}
                for _,m in k.passives or {} do
                    if not seen[m.id] and m.status=="haste" then haste+=m.haste or 0 end
                    seen[m.id]=true
                end
                local ticks=if profile then profile.period else k.basic.total
                pace[hero]=ticks/engine.HZ/(1+math.clamp(haste,-.43,.85))
            end
            self.bookPace=pace
        end
        local tapTime=self.bookPace[code]
        local instructions={
            Jab="Tap without aiming to start the combo.",
            Jab2="Tap again without aiming to continue the combo.",
            Jab3=if kit.ranged then "Tap again to finish the combo." else "The third melee hit can deal 15% extra damage.",
            Rapid="Keep tapping after the third hit. Release between taps.",
            SideTilt="Aim to the side as you release.",
            UpTilt="Aim up as you release to catch a rival above you.",
            DownTilt="Aim down as you release to strike low.",
            HeavyNeutral="Tap and release quickly. Holding can trigger a skill.",
            GroundSideFinish="Aim sideways and release the heavy attack.",
            GroundUpFinish="Aim upward and release the heavy attack.",
            GroundDownFinish="Aim down and release the heavy attack.",
            ChargedBasic="Full charge shown. Release early for a weaker hit.",
            ChargedHeavy=if code=="Vesp" then "Catch a rival in the pull. Only the blast deals damage." else "Hold for full power, then release.",
            Sweep=if kit.ranged then "Attack in midair without aiming." else "Swing around you without aiming.",
            Reach="Face your rival and attack forward in midair.",
            Backstrike="Reverse air strike. Your hero may turn around first.",
            Launcher="Aim up in midair to catch a rival overhead.",
            Spike="Aim down in midair to knock a rival toward the pit.",
            AirHeavy=if kit.ranged then "Fire a heavy shot while airborne." else "Aim up, down or straight ahead as you swing.",
            Jump=string.format("%d jumps in total. You have %d more after takeoff.",kit.jumps,kit.jumps-1),
            ShortHop="Release jump right away, or jump and attack together.",
            Recovery="Aim back toward the stage. You get one rise per landing.",
            FastFall="Tap down twice to drop through a platform with a safe floor below.",
            Parry="A well-timed guard can stun a melee attacker or block a shot.",
            AirDodge="Dodge once in the air. Land to use it again.",
            Grab="Grab a nearby rival on the ground. Choose a direction to throw.",
            Ledge="Climb or jump within 2 seconds. Move down or away to let go.",
            Tech="Guard just before landing. Hold a direction to roll.",
            DI="Steer as the hit lands to change your launch angle.",
            Reserve="Your next hero steps in after a knockout in team battles.",
        }
        local effects={
            armor="Armor",blind="Blinds",burn="Burns",crit="Critical hit",dodge="Dodge",
            freeze="Freezes",haste="Speed boost",knockup="Launches upward",lifesteal="Heal from melee hits",
            manaBurn="Spell damage",manaRegen="Movement speed",poison="Poisons",power="Attack boost",
            pull="Pulls in",purge="Removes effects",reflect="Reflects melee damage",regen="Healing over time",
            reveal="Reveals hidden rivals",revive="Revives when available",root="Stops movement",
            shield="Shield",slow="Slows",stealth="Stealth",stun="Stuns",
        }
        local function describe(row)
            local input,detail,cd=row.input,instructions[row.key] or row.detail,"—"
            local launch=if row.launch=="No authored launch" then "No launch" else row.launch
            local damage=row.damage
            local name=row.name
            if row.group=="GROUND" or row.group=="AIR" then
                local heavy=row.key=="HeavyNeutral" or row.key=="AirHeavy" or row.key:find("Finish")
                cd=string.format("%.2fs",tapTime*(if heavy then 1.38 else 1))
            end
            if row.group=="HERO SKILLS" then
                local m=if row.key=="extra1" then kit.extraSkills[1] else kit.skills[row.key]
                local passive=m.passive or m.mode=="passive"
                local effect=effects[m.status]
                local kind=if m.kind=="self" then "Self" elseif m.kind=="field" then "Area effect"
                    elseif m.kind=="buff" then "Boost" else m.kind:sub(1,1):upper()..m.kind:sub(2)
                local parts={}
                name=m.name
                if passive then
                    input="Automatic"
                    if m.id=="AHab" then effect="Move 6% faster in Smash" end
                    if (m.chance or 0)>0 then effect=string.format("%g%% chance · %s",m.chance*100,effect or kind) end
                    if m.status=="crit" then effect..=string.format(" · %g× damage",m.power) end
                    if m.status=="armor" then effect=string.format("+%g armor",m.power) end
                    if m.status=="lifesteal" or m.status=="reflect" then effect..=string.format(" · %g%%",m.power*100) end
                    table.insert(parts,effect or "Passive")
                elseif m.manualRazor then
                    table.insert(parts,"Hold longer to raise the damage tier.")
                else
                    table.insert(parts,if m.mode=="toggle" then "Switch on or off" else kind)
                    if effect then table.insert(parts,effect) end
                    if m.requiresGrave then table.insert(parts,"Needs a fallen unit") end
                    if (m.hits or 0)>1 then
                        table.insert(parts,if (m.pct or 0)>0 then "Up to "..m.hits.." hits" else m.hits.." pulses")
                    end
                    if m.canHeal and m.selfCd then table.insert(parts,string.format("Self heal %.3gs",m.selfCd/60)) end
                end
                if damage=="No direct damage listed" then damage="No direct hit" end
                if m.bonusPct and (m.mode=="toggle" or passive) then damage=string.format("+%g%% on hit",m.bonusPct) end
                if not passive and not m.disabled then
                    local word=Guide.word(code,row.key)
                    if m.id=="AEmb" and Players.LocalPlayer:GetAttribute("ArenaCampaign")==true then word="Spike" end
                    if word~="" and word~=name then input..=" · "..word end
                end
                detail=if m.disabled then "Unavailable in this mode." else table.concat(parts," · ")
                cd=cooldown(m)
            elseif row.key=="ChargedHeavy" and code~="Vesp" then
                local alt=kit.secondaryKey and kit.skills[kit.secondaryKey]
                if alt and not (alt.disabled or alt.passive or alt.mode=="passive") then
                    cd=cooldown(alt)
                    detail="Uses the skill if ready. Otherwise charges the weapon."
                    name=alt.name.." · Hold"
                    if alt.manualRazor then damage=f(kit.low/10).."–"..f(kit.high*.4).."% by charge tier"
                    elseif (alt.pct or 0)==0 then damage="No direct hit" end
                end
            elseif row.key=="Backstrike" then
                input="Input unconfirmed"
                launch=string.format("Counter · %.1f°",Kits.airTuning(code,kit.ranged)[6])
            elseif row.key=="Recovery" then launch="Upward rise"
            elseif row.key=="DI" then
                input=input:gsub("during launch hit%-stop","when hit")
                launch="Turn up to 12°"
            elseif row.key=="ShortHop" then launch="70% jump speed"
            elseif row.key=="Spike" then
                launch=if kit.ranged then "Down in air · Up on ground" else "Downward on a clean hit"
            elseif row.key=="Launcher" then launch="Upward launch"
            elseif row.key=="Sweep" or row.key=="Reach" then launch=launchRef(kit.basic,nil)
            end
            if book.device=="TOUCH" and code=="Vesp" then
                input=input:gsub("SHOT","SPARK"):gsub("HIT","SPARK"):gsub("SWEEP","HALO")
            end
            return input:gsub("; "," · "),detail,cd,launch,damage,name
        end
        -- Art-directed quick view. Each row is an actual authored move selected
        -- from the same registry as the full book; not an alternate combat system.
        local function featuredRows(rows)
            local byKey={}
            for _,row in rows do byKey[row.key]=row end
            local active
            for _,row in rows do
                if row.group=="HERO SKILLS" then
                    local skill=if row.key=="extra1" then kit.extraSkills[1] else kit.skills[row.key]
                    if skill and not skill.disabled and not (skill.passive or skill.mode=="passive") then active=row break end
                end
            end
            -- A hero with no active bound skill still shows its real charged move.
            local families={
                {label="NEUTRAL",row=byKey.Jab,glyph="icon-ability-neutral",bright=rgb(255,234,194),dark=rgb(80,83,100)},
                {label="SIDE",row=byKey.SideTilt,glyph="icon-ability-side",bright=rgb(255,129,96),dark=rgb(110,25,43)},
                {label="UP",row=byKey.UpTilt,glyph="icon-ability-up",bright=rgb(255,221,98),dark=rgb(117,77,10)},
                {label="DOWN",row=byKey.DownTilt,glyph="icon-ability-down",bright=rgb(217,155,255),dark=rgb(70,34,126)},
                {label=if active then "SPECIAL" else "CHARGE",row=active or byKey.ChargedHeavy,glyph="icon-ability-special",bright=rgb(255,161,83),dark=rgb(134,51,15)},
                {label="RECOVERY",row=byKey.Recovery,glyph="r3-recovery-256",bright=rgb(111,222,255),dark=rgb(17,68,123)},
            }
            return families
        end
        local function gilded(host,key)
            -- Keep fixed metallic end caps; do not stretch a painted image frame.
            frameArt(host,key or "frame-modal-panel",false,true)
            return host
        end
        local drawBook
        local function overview()
            local w,h=math.floor(modal.AbsoluteSize.X),math.floor(modal.AbsoluteSize.Y)
            if w<200 or h<220 then return end
            if book.root then book.root:Destroy() end
            book.markers=nil
            local root=U.make("TextButton",modal,"MoveBook",{Size=UDim2.fromScale(1,1),
                BackgroundColor3=navy,BackgroundTransparency=0,BorderSizePixel=0,
                AutoButtonColor=false,Text="",Selectable=false,Active=true,Modal=true,ClipsDescendants=true})
            book.root=root
            local back=Art.image(root,"home-background")
            back.Active=false
            local wash=box(root,"BookDusk",navy,.15)
            U.make("UIGradient",wash,"Ink",{Rotation=90,Transparency=NumberSequence.new(.38,.04)})
            local mid=Enum.TextXAlignment.Center
            local white=rgb(255,249,234)
            local bright=rgb(255,221,136)
            local pad=math.clamp(math.floor(w*.014),7,22)
            local wide=w>=930 and h>=485
            local sidebar=if wide then math.min(math.floor((w-2*pad)*.29),math.floor(h*.59),430) else 0
            local gap=if wide then 14 else 7
            local x=pad+(if wide then sidebar+gap else 0)
            local body=w-pad-x
            local compact=body<600
            local showWatch=options.watch and not options.live and owner.lobby~=nil
            local footerH=if h>=440 then 60 else 52
            local top=if compact then 113 else 68
            local rows=moveRows(code,book.device)
            local families=featuredRows(rows)
            local function switchFull()
                book.full=true
                book.list=nil
                book.markers=nil
                drawBook()
            end
            local function artButton(parent,name,label,xx,yy,bw,bh,callback,primary)
                local b=button(owner,parent,name,"",xx,yy,bw,bh,callback,primary)
                text(b,"Caption",label,7,0,bw-14,bh,if primary then 19 else 15,if primary then navy else paper,mid,true)
                return b
            end
            if wide then
                local hero=gilded(rect(root,"MoveHero",pad,7,sidebar,h-14,navy),"frame-modal-panel")
                local size=math.min(sidebar-26,h-250)
                local px=(sidebar-size)/2
                local portraitPanel=border(rect(hero,"MovePortrait",px,15,size,size,navy),bright,10)
                local face=Art.image(portraitPanel,Art.key(code),true)
                face.Active=false
                U.round(face,8)
                local inner=rect(portraitPanel,"PortraitMetal",3,3,size-6,size-6,navy,1)
                U.line(inner,bright,2,.28)
                text(hero,"HeroLabel","◆   HERO   ◆",14,size+18,sidebar-28,22,15,bright,mid,true)
                local heroName=text(hero,"Name",string.upper(C.names[code]),12,size+40,sidebar-24,47,math.min(36,math.floor(sidebar*.10)),white,mid,true)
                heroName.Font=Enum.Font.Garamond
                heroName.TextStrokeColor3=rgb(76,40,10);heroName.TextStrokeTransparency=.38
                text(hero,"Role",role(code),12,size+86,sidebar-24,27,17,bright,mid,true)
                rect(hero,"HeroRule",18,size+120,sidebar-36,1,gold,.28)
                local chips={{"BASE HIT",string.format("%.1f%%",kit.basic.pct),"icon-sword"},{"JUMPS",tostring(kit.jumps),"icon-up"},{"PACE",string.format("%.2fs",tapTime),"icon-bolt"}}
                local cw=(sidebar-34)/3
                for i,item in chips do
                    local xx=17+(i-1)*cw
                    local stat=border(rect(hero,"HeroStat"..i,xx,size+128,cw-4,61,navy,.10),gold,6)
                    icon(stat,item[3],18,(cw-22)/2,4)
                    text(stat,"Value",item[2],2,23,cw-8,21,17,white,mid,true)
                    text(stat,"Label",item[1],2,43,cw-8,16,11,bright,mid,true)
                end
                text(hero,"GuideCopy","Learn the foundations, then explore every attack, ability, combo and recovery option.",18,size+197,sidebar-36,math.max(22,math.min(54,h-size-233)),14,muted,mid)
            end
            local close=button(owner,root,"CloseMoveList","",x+body-48,8,48,48,function() book:close() end)
            icon(close,"icon-close",32,8,8)
            local tabsW=if compact then body else math.min(330,body*.38)
            local tabW=(tabsW-8)/3
            local tabsX=if compact then x else x+body-57-tabsW
            local titleW=if compact then body-58 else tabsX-x-9
            if not wide then
                local portraitPanel=border(rect(root,"HeaderPortrait",x,4,52,52,navy),bright,7)
                Art.image(portraitPanel,Art.key(code),true)
            end
            local tx=x+(if wide then 0 else 59)
            local tw=titleW-(tx-x)
            text(root,"Title","MOVE LIST",tx,3,tw,31,if wide then 35 else 24,white,nil,true).Font=Enum.Font.Garamond
            text(root,"Subtitle",string.upper(C.names[code]).."  ·  QUICK GUIDE",tx,34,tw,22,if wide then 15 else 12,bright,nil,true)
            for i,device in {"KEYBOARD","GAMEPAD","TOUCH"} do
                local chosen=book.device==device
                local b=artButton(root,"MoveDevice"..i,device,tabsX+(i-1)*(tabW+4),if compact then 62 else 10,tabW,44,
                    function() book.device=device;book.deviceChosen=true;drawBook() end,chosen)
                if not chosen then U.line(b,muted,1,.42) end
            end
            rect(root,"BookRule",x,top-6,body,1,gold,.25)
            local listH=h-top-footerH-3
            local list=U.rect(U.make("ScrollingFrame",root,"FeaturedMoveRows",{BackgroundTransparency=1,BorderSizePixel=0,
                ScrollBarThickness=4,ScrollBarImageColor3=gold,CanvasSize=UDim2.fromOffset(0,0),
                ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,Selectable=true}),x,top,body,listH)
            book.list=list
            local rw=body-7
            local columns=rw>=640
            local rowH=if columns then math.clamp(math.floor((listH-5*5)/6),76,104) else if rw>=350 then 125 else 145
            local y=0
            local c=controlMap(book.device,kit)
            local function cap(parent,label,xx,yy,bw,bh,accent)
                local b=border(rect(parent,"ControlKey",xx,yy,bw,bh,Color3.new(1,1,1)),accent,5)
                U.grad(b,rgb(88,105,135),rgb(12,20,38),90)
                text(b,"Control",label,3,0,bw-6,bh,math.min(17,math.floor(bh*.54)),white,mid,true)
                return b
            end
            local function controlTokens(family,input)
                if family.label=="NEUTRAL" then return {c.attack}
                elseif family.label=="SIDE" then return {c.side,c.attack}
                elseif family.label=="UP" then return {c.up,c.attack}
                elseif family.label=="DOWN" then return {c.down,c.attack}
                elseif family.label=="RECOVERY" then return {c.recover,"aim inward"}
                else return {input} end
            end
            for i,family in families do
                local row=family.row
                if row then
                    local input,detail,timing,launch,damage,name=describe(row)
                    if family.label=="NEUTRAL" then detail="Tap repeatedly to link the neutral combo." end
                    local card=border(rect(list,"Featured_"..family.label,1,y,rw,rowH,Color3.new(1,1,1),.02),family.bright,7)
                    U.grad(card,rgb(34,57,91),rgb(5,15,33),100)
                    local shine=rect(card,"TopHighlight",7,2,rw-14,2,family.bright,.46)
                    local glyphSize=if columns then math.min(rowH-14,65) else 43
                    local tileW=if columns then math.clamp(rw*.208,150,203) else rw-12
                    local tileH=if columns then rowH-10 else 45
                    local tile=rect(card,"MoveIdentity",5,5,tileW,tileH,Color3.new(1,1,1))
                    U.round(tile,6); U.grad(tile,family.bright,family.dark,28); U.line(tile,family.bright,1.4,.18)
                    local tileInset=border(rect(tile,"GlyphCase",4,(tileH-glyphSize)/2,glyphSize,glyphSize,navy,.03),family.bright,6)
                    icon(tileInset,family.glyph,glyphSize-12,6,6)
                    local labelX=glyphSize+12
                    text(tile,"Family",family.label,labelX,if columns then 5 else 2,tileW-labelX-4,if columns then 30 else 41,
                        if columns then 18 else 20,white,nil,true)
                    if columns then
                        text(tile,"Instruction",if family.label=="NEUTRAL" then "COMBO" elseif family.label=="RECOVERY" then "RISE" elseif family.label=="SPECIAL" then "SKILL" else "DIRECTION",
                            labelX,37,tileW-labelX-4,tileH-41,11,white,nil,true)
                    end
                    if columns then
                        local nameX=tileW+17
                        local inputW=math.clamp(rw*.23,155,223)
                        local timingW=math.clamp(rw*.114,74,110)
                        local damageW=math.clamp(rw*.18,103,170)
                        local timingX=rw-timingW-5
                        local damageX=timingX-damageW
                        local inputX=damageX-inputW
                        local nameW=inputX-nameX-9
                        text(card,"Name",name,nameX,8,nameW,30,if nameW>210 then 22 else 18,white,nil,true)
                        text(card,"Note",detail,nameX,39,nameW,rowH-47,14,paper)
                        local keys=controlTokens(family,input)
                        local keyH=math.min(38,rowH-28)
                        local plus=if #keys==2 then 16 else 0
                        local bw=(inputW-14-plus)/#keys
                        for j,key in keys do
                            local xx=inputX+5+(j-1)*(bw+plus)
                            cap(card,key,xx,(rowH-keyH)/2,bw,keyH,family.bright)
                            if j==1 and #keys==2 then text(card,"Plus","+",xx+bw,(rowH-keyH)/2,plus,keyH,17,white,mid,true) end
                        end
                        rect(card,"DamageDivider",damageX+1,12,1,rowH-24,gold,.65)
                        text(card,"DamageLabel",if damage:find("per contact") then "PER CONTACT" elseif damage:find("base damage") then "BASE DMG" else "DAMAGE",damageX+8,6,damageW-12,17,12,family.bright,mid,true)
                        text(card,"Damage",damage:gsub(" base damage",""):gsub(" per contact",""),damageX+7,23,damageW-10,28,20,white,mid,true)
                        text(card,"Launch",launch,damageX+6,50,damageW-10,rowH-54,11,muted,mid)
                        text(card,"TimingLabel",if row.group=="GROUND" or row.group=="AIR" then "PACE" elseif timing~="—" then "CD" else " ",timingX+4,6,timingW-8,17,12,family.bright,mid,true)
                        text(card,"Cooldown",timing,timingX+4,23,timingW-8,32,20,white,mid,true)
                    else
                        -- Mobile: the family strip is a full-width color anchor,
                        -- followed by actual move name, controls and concise stats.
                        text(card,"Name",name,9,54,rw*.60,23,17,white,nil,true)
                        text(card,"Damage",damage:gsub(" base damage",""),rw*.60+8,52,rw*.40-16,33,14,family.bright,Enum.TextXAlignment.Right,true)
                        local keys=controlTokens(family,input)
                        local bw=(rw-18-(#keys-1)*10)/#keys
                        for j,key in keys do cap(card,key,9+(j-1)*(bw+10),86,bw,29,family.bright) end
                        if rowH>132 then text(card,"Note",detail,9,117,rw-18,rowH-120,12,paper) end
                    end
                    y+=rowH+5
                end
            end
            list.CanvasSize=UDim2.fromOffset(0,y+2)
            local footY=h-53
            local bw=if showWatch then math.min(300,(body-10)*.53) else math.min(285,body)
            local detailW=if showWatch then math.min(223,body-bw-8) else bw
            local total=if showWatch then bw+detailW+8 else detailW
            local startX=x+(body-total)/2
            artButton(root,"FullMoveList","ALL MOVES  ·  "..#rows,startX,footY,detailW,48,switchFull,false)
            if showWatch then
                local watch=artButton(root,"WatchMoves","WATCH MOVES",startX+detailW+8,footY,bw,48,function()
                    if book.closed or owner.pending or not owner.lobby or not own(owner.ctx.state,code) then return end
                    book:close();options.watch(code)
                end,true)
                icon(watch,"icon-play",25,7,11)
            elseif options.live then
                text(root,"LiveGuideNotice","Match continues while reading.",x,footY-17,body,15,12,red,mid,true)
            end
            if Input.PreferredInput==Enum.PreferredInput.Gamepad then guiService.SelectedObject=close end
        end
        drawBook=function()
            if book.closed then return end
            if not book.full then overview();return end
            local w,h=math.floor(modal.AbsoluteSize.X),math.floor(modal.AbsoluteSize.Y)
            if w<200 or h<220 then return end
            local oldY=if book.list then math.max(0,book.list.CanvasPosition.Y) else 0
            local anchor,within
            if book.markers then
                for i,at in ipairs(book.markers) do
                    if at>oldY then break end
                    anchor=i
                    within=(oldY-at)/math.max(1,(book.markers[i+1] or book.list.CanvasSize.Y.Offset)-at)
                end
            end
            book.markers={}
            local focus=guiService.SelectedObject
            local focusName=if book.root and focus then focus.Name else nil
            if book.root then book.root:Destroy() end
            local root=U.make("TextButton",modal,"MoveBook",{Size=UDim2.fromScale(1,1),
                BackgroundColor3=navy,BackgroundTransparency=0,BorderSizePixel=0,
                AutoButtonColor=false,Text="",Selectable=false,Active=true,Modal=true,ClipsDescendants=true})
            book.root=root
            local back=Art.image(root,"menu-background-final")
            back.ImageTransparency=.61
            back.Active=false
            local center=Enum.TextXAlignment.Center
            local pad=math.clamp(math.floor(w*.018),7,24)
            local gap=if w>=800 then 13 else 6
            local area=w-2*pad
            local wide=w>=790 and h>=425
            local sidebar=if wide then math.min(math.floor(area*.275),math.floor(h*.61),390) else 0
            local x=pad+(if wide then sidebar+gap else 0)
            local body=w-pad-x
            local single=body>=530
            local showWatch=options.watch and not options.live and owner.lobby~=nil
            local top=if single then 62 else 116
            local foot=if showWatch then 60 elseif options.live then 39 else 7
            local function photo(parent,px,py,sz)
                local frame=border(rect(parent,"MovePortrait",px,py,sz,sz,navy,1),gold,7)
                local image=Art.image(frame,Art.key(code),true)
                if image:GetAttribute("NetworkImage")==true then
                    task.delay(2.5,function()
                        if not book.closed and image.Parent and not image.IsLoaded then Art.ensureLocal(image) end
                    end)
                end
            end
            local hero
            local linksY
            if wide then
                local size=math.min(sidebar-20,h-152)
                linksY=size+134
                local showLinks=h>=linksY+186
                local hh=linksY+(if showLinks then 167 else 6)
                hero=rect(root,"MoveHero",pad,math.floor((h-hh)/2),sidebar,hh,panel,.03)
                Ornament.frame(hero,gold,false,true)
                photo(hero,(sidebar-size)/2,11,size)
                text(hero,"Name",C.names[code],10,size+15,sidebar-20,35,29,gold,center,true).Font=Enum.Font.Garamond
                text(hero,"Role",role(code),10,size+49,sidebar-20,22,16,paper,center,true)
                rect(hero,"HeroRule",15,size+77,sidebar-30,1,gold,.24)
                text(hero,"Power",weaponRef(kit,kit.basic).."  ·  "..kit.jumps.." jumps",9,size+79,sidebar-18,24,15,paper,center,true)
                text(hero,"Explanation","Pace is time between taps. Damage varies with charge and defense.",10,size+103,sidebar-20,27,13,muted,center)
                if not showLinks then linksY=nil end
            end
            local tw=if single then math.min(139,math.floor(body*.157)) else (body-10)/3
            local tabsW=3*tw+10
            local tabsX=if single then x+body-58-tabsW else x
            local titleW=if single then tabsX-x-5 else body-55
            local showFace=not wide and titleW>150
            if showFace then photo(root,x,6,48) end
            local tx=if showFace then 55 else 0
            text(root,"Title","ALL MOVES",x+tx,4,titleW-tx,if wide then 51 else 28,if wide then 30 else 23,gold,nil,true).Font=Enum.Font.Garamond
            if not wide then text(root,"HeroName",C.names[code],x+tx,31,titleW-tx,22,15,paper,nil,true) end
            local close=U.rect(U.button(root,"CloseMoveList","",function()
                book.full=false;book.list=nil;book.markers=nil;drawBook()
            end),x+body-48,6,48,48)
            close.Selectable=true
            icon(close,"icon-back",32,8,8)
            close:SetAttribute("ReturnsToQuickGuide",true)
            for i,device in {"KEYBOARD","GAMEPAD","TOUCH"} do
                local chosen=book.device==device
                local b=U.rect(U.button(root,"MoveDevice"..i,"",function()
                    if book.device~=device then book.device=device;book.deviceChosen=true;drawBook() end
                end,chosen),tabsX+(i-1)*(tw+5),if single then 6 else 61,tw,48)
                b.Selectable=true
                U.grad(b,Color3.new(1,1,1),if chosen then rgb(219,155,89) else rgb(118,146,191),90)
                text(b,"DeviceCaption",device,3,0,tw-6,48,14,if chosen then navy else paper,center,true)
            end
            local quick=not linksY and body>=260 and (h>=470 or (h>=260 and body>=480 and not options.live))
            local beside=quick and showWatch and body>=480
            local watchW=if beside then math.clamp(body*.34,160,228) else math.min(body,264)
            if quick and not beside then foot+=54 end
            local listH=h-top-foot
            local targets={}
            local list=U.rect(U.make("ScrollingFrame",root,"MoveRows",{BackgroundTransparency=1,BorderSizePixel=0,
                ScrollBarThickness=5,ScrollBarImageColor3=gold,CanvasSize=UDim2.fromOffset(0,0),
                ScrollingDirection=Enum.ScrollingDirection.Y,ClipsDescendants=true,Selectable=true}),x,top,body,listH)
            book.list=list
            local y,group,section=1,nil,0
            local rw=body-9
            local columns=rw>=515
            local rh=if columns then (if rw>=730 then 86 else 103) elseif rw>=330 then 142 else 165
            local nameW,controlW,cdW=math.floor(rw*.41),math.floor(rw*.225),math.clamp(math.floor(rw*.098),53,100)
            local damageX=nameW+controlW
            local damageW=rw-damageX-cdW
            local accents={GROUND=gold,CHARGE=rgb(255,145,99),AIR=rgb(127,197,254),["HERO SKILLS"]=rgb(215,171,255),["RECOVERY & DEFENSE"]=green,TEAM=gold}
            for i,row in moveRows(code,book.device) do
                local accent=accents[row.group] or gold
                book.markers[i]=y
                if group~=row.group then
                    group=row.group
                    section+=1
                    targets[section]=y
                    local header=rect(list,"GroupHeader"..i,1,y,rw,31,navy,.13)
                    text(header,"Group"..i,group,7,0,if columns then nameW-12 else rw-14,31,18,accent,nil,true).Font=Enum.Font.Garamond
                    if columns then
                        text(header,"Controls","INPUT",nameW,0,controlW,31,12,gold,center,true)
                        text(header,"Power","DAMAGE / LAUNCH",damageX,0,damageW,31,12,gold,center,true)
                        text(header,"Timing",if group=="GROUND" or group=="AIR" then "PACE" elseif group=="RECOVERY & DEFENSE" or group=="TEAM" then "" else "COOLDOWN",rw-cdW,0,cdW,31,12,gold,center,true)
                    end
                    if linksY then
                        local target=y
                        local bw=(sidebar-26)/2
                        local label=if group=="RECOVERY & DEFENSE" then "DEFENSE" elseif group=="HERO SKILLS" then "SKILLS" else group
                        local jump=U.rect(U.button(hero,"Section"..section,"",function() book:scroll(target-list.CanvasPosition.Y) end),
                            10+((section-1)%2)*(bw+6),linksY+math.floor((section-1)/2)*54,bw,48)
                        jump.Selectable=true
                        text(jump,"Caption",label,3,0,bw-6,48,13,accent,center,true)
                    end
                    y+=33
                end
                local input,detail,cd,launch,damage,name=describe(row)
                local card=rect(list,"Move"..i.."_"..row.key,1,y,rw,rh,if i%2==0 then rgb(20,39,67) else panel,.045)
                U.round(card,5)
                U.line(card,accent,1,.62)
                rect(card,"Accent",0,2,3,rh-4,accent)
                local special=({Recovery="r3-recovery-256",Parry="r3-guard-parry-256",Reserve="r3-reserve-entry-256",Launcher="r3-launch-256"})[row.key]
                if not special and row.group=="AIR" then special="r3-air-attack-256" end
                local glyph=if group=="HERO SKILLS" or group=="CHARGE" then "icon-bolt" elseif group=="RECOVERY & DEFENSE" then "icon-shield" else "icon-swords"
                local sz=if columns and rw>730 then 43 else 32
                local gy=if columns then (rh-sz)/2 else 5
                if special then Art.image(rect(card,"MoveGlyph",8,gy,sz,sz,navy,1),special,true)
                else icon(card,glyph,sz,8,gy) end
                if columns then
                    local left=sz+15
                    text(card,"Name",name,left,3,nameW-left-3,36,17,paper,nil,true)
                    text(card,"Note",detail,left,39,nameW-left-3,rh-42,14,muted)
                    local inset=border(rect(card,"InputInset",nameW+3,10,controlW-6,rh-20,navy,.12),accent,5)
                    text(inset,"Input",input,5,1,controlW-16,rh-22,15,paper,center,true)
                    text(card,"Damage",damage,damageX+3,3,damageW-6,34,16,paper,center,true)
                    text(card,"Launch",launch,damageX+3,37,damageW-6,rh-40,14,muted,center)
                    text(card,"Cooldown",cd,rw-cdW,0,cdW-3,rh,17,gold,center,true)
                else
                    text(card,"Name",name,46,2,rw-112,37,16,paper,nil,true)
                    local timing=if group=="GROUND" or group=="AIR" then "Pace" else "Cooldown"
                    text(card,"Cooldown",if cd=="—" then "" else timing.."\n"..cd,rw-64,2,60,37,13,gold,center,true)
                    local inset=border(rect(card,"InputInset",9,42,rw-18,31,navy,.12),accent,4)
                    text(inset,"Input",input,3,0,rw-24,31,14,paper,center,true)
                    local infoH=math.floor((rh-78)/2)
                    text(card,"Damage",damage,9,75,rw*.43-9,infoH,14,paper,nil,true)
                    text(card,"Launch",launch,rw*.43+3,75,rw*.57-10,infoH,13,accent)
                    text(card,"Note",detail,9,76+infoH,rw-16,infoH,13,muted)
                end
                y+=rh+5
            end
            list.CanvasSize=UDim2.fromOffset(0,y+2)
            if anchor then
                local start=book.markers[anchor]
                oldY=start+within*((book.markers[anchor+1] or y+2)-start)
            end
            book:scroll(oldY)
            if quick then
                local free=body-(if beside then watchW+8 else 0)
                local shortcuts=if free>=428 then {1,2,3,4,5,6} else {1,3,4,5}
                local captions={"Ground","Charge","Air","Skills","Defense","Team"}
                local bw=(free-(#shortcuts-1)*5)/#shortcuts
                for j,index in shortcuts do
                    local jump=U.rect(U.button(root,"Section"..index,"",function()
                        book:scroll(targets[index]-list.CanvasPosition.Y)
                    end),x+(j-1)*(bw+5),h-foot+6,bw,48)
                    jump.Selectable=true
                    text(jump,"Caption",captions[index],3,0,bw-6,48,14,paper,center,true)
                end
            end
            if showWatch then
                local bw=watchW
                local b=U.rect(U.button(root,"WatchMoves","",function()
                    if book.closed or owner.pending or not owner.lobby or not own(owner.ctx.state,code) then return end
                    book:close()
                    options.watch(code)
                end,true),x+(if beside then body-bw else (body-bw)/2),h-54,bw,48)
                b.Selectable=true
                U.grad(b,Color3.new(1,1,1),rgb(227,151,74),90)
                icon(b,"icon-play",31,8,8)
                text(b,"Title","WATCH MOVES",39,2,bw-44,26,19,navy,center,true)
                text(b,"Detail","Unranked training",39,27,bw-44,17,13,navy,center)
            elseif options.live then
                text(root,"LiveNotice","Online fight continues while you read. Close to return.",x,h-38,body,34,14,red,center,true)
            end
            if Input.PreferredInput==Enum.PreferredInput.Gamepad then
                guiService.SelectedObject=(focusName and root:FindFirstChild(focusName,true)) or close
            end
        end
        book.resize=modal:GetPropertyChangedSignal("AbsoluteSize"):Connect(drawBook)
        book.inputConnection=Input:GetPropertyChangedSignal("PreferredInput"):Connect(function()
            if book.closed or book.deviceChosen then return end
            book.device=if Input.PreferredInput==Enum.PreferredInput.Gamepad then "GAMEPAD" elseif Input.PreferredInput==Enum.PreferredInput.Touch then "TOUCH" else "KEYBOARD"
            drawBook()
        end)
        drawBook()
        return book
    end
    function Menu:watchMoves(code)
        if self.dead or not self.lobby or self.pending or not own(self.ctx.state,code) or not Kits.get(code) then return end
        self:send("training",{mode=2,code=code,stage=1,showcase=true})
    end

    -- Shared native loading compositing used by SeriesClient and the isolated
    -- QA renderer. Only menu-approved actual IDs, no placeholder URLs.
    -- This is display-only: status setters and match timing stay in SeriesClient.
    function Menu.loadingCurtain(host)
        local loading=U.box(host,"Curtain",navy)
        loading.ClipsDescendants=true
        local center=Enum.TextXAlignment.Center
        local function artwork(name,key,x,y,w,h,fit,z)
            local mount=U.at(U.box(loading,name,navy,1),x,y,w,h)
            mount.ZIndex=z
            local image=Art.image(mount,key,fit)
            image.Active=false
            image.ZIndex=z
            loading:SetAttribute(name.."Asset",Art.id(key) or "Local fallback")
            local function report()
                if loading.Parent then loading:SetAttribute(name.."Loaded",image.IsLoaded==true) end
            end
            report()
            image:GetPropertyChangedSignal("IsLoaded"):Connect(report)
            return image
        end
        -- A gallery view of the real clock stage. The client has not chosen a match.
        local stage=6
        local arena=artwork("LoadingArena",mapKeys[stage],0,0,1,1,false,1)
        local shade=U.box(loading,"LoadingShade",navy)
        shade.ZIndex=2
        U.make("UIGradient",shade,"Dusk",{Rotation=90,Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.17),NumberSequenceKeypoint.new(.31,.94),
            NumberSequenceKeypoint.new(.46,1),NumberSequenceKeypoint.new(.60,.28),
            NumberSequenceKeypoint.new(.75,.13),NumberSequenceKeypoint.new(1,0)})})
        local logo=artwork("LoadingLogo",if Art.id("home-logo-stacked") then "home-logo-stacked" else "home-logo",.052,.037,.896,.286,true,3)
        local edge=U.box(loading,"SideShade",navy)
        edge.ZIndex=2
        U.make("UIGradient",edge,"EdgeLight",{Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,.42),NumberSequenceKeypoint.new(.27,1),
            NumberSequenceKeypoint.new(.73,1),NumberSequenceKeypoint.new(1,.42)})})
        local function caption(name,copy,y,h,size,color)
            local label=U.at(U.label(loading,name,copy,size,color,center),.06,y,.88,h)
            label.TextScaled=true
            label.TextWrapped=true
            label.TextTruncate=Enum.TextTruncate.None
            label.ZIndex=5
            U.make("UITextSizeConstraint",label,"TextLimit",{MinTextSize=11,MaxTextSize=size})
            return label
        end
        local title=caption("Title","HERO SMASH ARENA",.468,.098,38,paper)
        title.Font=Enum.Font.Garamond
        local detail=caption("Detail","Opening the gates",.57,.078,26,paper)
        detail.TextStrokeColor3=navy
        detail.TextStrokeTransparency=.35
        -- SeriesClient owns the two labels and positions Retry at 67–79% height.
        local rail=U.box(loading,"LoadingRail",navy,.06)
        rail.ZIndex=4
        U.round(rail,4)
        U.line(rail,gold,2,.05)
        local spark=U.at(U.box(rail,"Activity",paper),.39,.14,.22,.72)
        spark.ZIndex=6
        U.round(spark,5)
        U.make("UIGradient",spark,"GoldLight",{Color=ColorSequence.new(gold,Ornament.palette.light),
            Transparency=NumberSequence.new({NumberSequenceKeypoint.new(0,1),
                NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,1)})})
        for _,x in {0,1} do
            local gem=U.make("Frame",rail,"Finial",{Position=UDim2.fromScale(x,.5),
                AnchorPoint=Vector2.new(.5,.5),Size=UDim2.fromOffset(16,16),Rotation=45,
                BackgroundColor3=panel,BorderSizePixel=0,ZIndex=5})
            U.line(gem,gold,2,.05)
            rect(gem,"Facet",5,5,6,6,Ornament.palette.light)
        end
        local tip=U.box(loading,"LoadingTip",navy,.18)
        tip.ZIndex=4
        Ornament.frame(tip,gold,false,true)
        local glyph=U.make("Frame",tip,"HintSeal",{AnchorPoint=Vector2.new(0,.5),
            Position=UDim2.new(0,12,.5,0),BorderSizePixel=0,BackgroundTransparency=1})
        glyph.ZIndex=6
        local hint=Art.image(glyph,"r2-clock-256",true)
        hint.ZIndex=7
        local heading=U.label(tip,"TipHeading","",16,gold,Enum.TextXAlignment.Left)
        local note=U.label(tip,"TipText","",18,paper,Enum.TextXAlignment.Left)
        note.Font=Enum.Font.GothamMedium
        for _,label in {heading,note} do
            label.ZIndex=7
            label.TextScaled=true
            label.TextWrapped=true
            label.TextTruncate=Enum.TextTruncate.None
            U.make("UITextSizeConstraint",label,"TextLimit",{MinTextSize=10,MaxTextSize=label.TextSize})
        end
        local function layout()
            local size=loading.AbsoluteSize
            if size.X<=0 or size.Y<=0 then return end
            local narrow=size.X<size.Y or size.X<520
            local w=math.min(820,math.floor(size.X*(if narrow then .90 else .68)))
            local h=math.clamp(math.floor(size.Y*.15),46,100)
            local railH=math.clamp(math.floor(size.Y*.022),7,16)
            local left=math.floor((size.X-w)/2)
            U.rect(rail,left+12,math.floor(size.Y*.708)-railH/2,w-24,railH)
            U.rect(tip,left,math.floor(size.Y*.966)-h,w,h)
            local iconSize=math.min(50,h-20)
            local offset=if w<260 then 12 else iconSize+22
            glyph.Visible=w>=260
            glyph.Size=UDim2.fromOffset(iconSize,iconSize)
            local headH=math.floor((h-14)*.40)
            U.rect(heading,offset,7,w-offset-12,headH)
            U.rect(note,offset,7+headH,w-offset-12,h-headH-14)
        end
        loading:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
        layout()
        local advice="Jump to a deck before the clock hand fades."
        local connection
        local generation=0
        local function stop()
            generation+=1
            if connection then connection:Disconnect() connection=nil end
        end
        local function showTitle()
            -- Use the live heading as the fallback while the logo is in flight.
            title.Visible=title.Text~="HERO SMASH ARENA" or not logo.IsLoaded
            if not title.Visible then U.at(detail,.06,.565,.88,.091)
            else U.at(detail,.06,.570,.88,.078) end
        end
        local function refresh()
            stop()
            showTitle()
            local failed=title.Text=="Progress unavailable"
            title.TextColor3=if failed then red else gold
            rail.Visible=not failed
            tip.Visible=not failed
            heading.Text=if loading.AbsoluteSize.X<320 then string.upper(Stage.names[stage]) else "ARENA TIP  ·  "..string.upper(Stage.names[stage])
            note.Text=advice
            if not loading.Visible or failed then return end
            -- A slow handshake is not proof of failure. Leave retries to the client.
            local stamp=generation
            task.delay(3,function()
                if stamp~=generation or not loading.Parent or not loading.Visible then return end
                for _,image in {arena,logo} do
                    if image.Parent and not image.IsLoaded and Art.ensureLocal then Art.ensureLocal(image) end
                end
            end)
            task.delay(20,function()
                if stamp==generation and loading.Parent and loading.Visible and detail.Text=="Loading your saved heroes" then
                    heading.Text="PROFILE"
                    note.Text="Still waiting. If this continues, rejoin the arena."
                end
            end)
            local options=S:FindFirstChild("RingApp")
            spark.Position=UDim2.fromScale(.39,.14)
            if game:GetService("GuiService").ReducedMotionEnabled or (options and options:GetAttribute("ReducedFlashes")==true) then return end
            local elapsed=0
            connection=Run.RenderStepped:Connect(function(dt)
                elapsed+=dt
                spark.Position=UDim2.fromScale(.39+.39*math.sin(elapsed*2.3),.14)
            end)
        end
        logo:GetPropertyChangedSignal("IsLoaded"):Connect(showTitle)
        loading:GetPropertyChangedSignal("Visible"):Connect(refresh)
        title:GetPropertyChangedSignal("Text"):Connect(refresh)
        detail:GetPropertyChangedSignal("Text"):Connect(refresh)
        loading.Destroying:Once(stop)
        refresh()
        return loading,title,detail
    end
    function Menu.new(gui,bus)
        local self=setmetatable({gui=gui,bus=bus,ctx={},page="home",params={},generation=0,
            opened=os.clock(),history={},records={},muted=false},Menu)
        self.ctx.gui=gui
        self.ctx.send=function(op,p) self:send(op,p) end
        self.ctx.go=function(page,p) self:go(page,p) end
        self.ctx.back=function() self:back() end
        self.ctx.toast=function(t) self:toast(t) end
        self.ctx.close=function() self:go("home") end
        self.backgroundLayer=U.layer(gui,"SmashMenuBackdrop",71)
        self.backgroundLayer.Enabled=false
        self.backgroundLayer.IgnoreGuiInset=true
        self.backgroundLayer.ScreenInsets=Enum.ScreenInsets.None
        self.backgroundLayer.ClipToDeviceSafeArea=false
        self.backgroundLayer.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
        self.layer=U.layer(gui,"SmashMenu",72)
        self.layer.Enabled=false
        self.layer.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
        self.layer.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
        self.metrics=Instance.new("Folder")
        self.metrics.Name="SmashMenuMetrics"
        self.metrics.Parent=gui
        self.resize=self.layer:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if not self.lobby or self.resizePending then return end
            local size=self.layer.AbsoluteSize
            if math.floor(size.X)==self.w and math.floor(size.Y)==self.h then return end
            self.resizePending=true
            task.defer(function()
                self.resizePending=false
                local size=self.layer.AbsoluteSize
                if self.lobby and (math.floor(size.X)~=self.w or math.floor(size.Y)~=self.h) then self:draw() end
            end)
        end)
        self.keys=Input.InputBegan:Connect(function(key,used)
            if not self.lobby then return end
            if self.movesOverlay then
                if key.KeyCode==Enum.KeyCode.ButtonB or key.KeyCode==Enum.KeyCode.Escape then self.movesOverlay:close()
                elseif key.KeyCode==Enum.KeyCode.PageDown or key.KeyCode==Enum.KeyCode.DPadDown then self.movesOverlay:scroll(140)
                elseif key.KeyCode==Enum.KeyCode.PageUp or key.KeyCode==Enum.KeyCode.DPadUp then self.movesOverlay:scroll(-140) end
                return
            end
            if used or self.page=="home" then return end
            if key.KeyCode==Enum.KeyCode.ButtonB then self:back() end
        end)
        return self
    end
    function Menu:send(op,p)
        if self.pending then return end
        if op=="campaign" or op=="training" or op=="queue" or op=="rematch" or op=="practice" or op=="firstBattle" or op=="regional" or op=="scenarioPreview" or op=="mastery" then
            self.pending=true
            self.gui:SetAttribute("SmashMenuFightRequestedAt",os.clock())
            local stamp=self.generation
            task.delay(8,function()
                if self.lobby and self.pending and stamp==self.generation then
                    self.pending=false
                    self:toast("Still waiting for the server. You can return to the menu.")
                end
            end)
        end
        self.bus:FireServer("v2",op,p or {})
    end
    function Menu:toast(message)
        if self.notice then self.notice:Destroy() end
        if not self.root then return end
        local w=math.min(self.w-16,560)
        local n=border(rect(self.root,"Notice",(self.w-w)/2,8,w,48,navy),red)
        n.ZIndex=9
        local l=text(n,"Message",message,8,2,w-16,44,15,paper,Enum.TextXAlignment.Center,true)
        l.ZIndex=10
        self.notice=n
        task.delay(4,function() if n.Parent then n:Destroy() end if self.notice==n then self.notice=nil end end)
    end
    function Menu:clear()
        self.generation+=1
        if self.homeCarouselLink then self.homeCarouselLink:Disconnect() self.homeCarouselLink=nil end
        if self.settingKeyCapture then self.settingKeyCapture:Disconnect() self.settingKeyCapture=nil end
        if self.settingSliderDrag then
            for _,connection in self.settingSliderDrag do connection:Disconnect() end
            self.settingSliderDrag=nil
        end
        if self.clock then self.clock:Disconnect() self.clock=nil end
        if self.root then self.root:Destroy() self.root=nil end
        if self.backgroundRoot then self.backgroundRoot:Destroy() self.backgroundRoot=nil end
        Art.close()
        self.metrics:SetAttribute("EditableImages",0)
        self.metrics:SetAttribute("EditableBytes",0)
        self.metrics:SetAttribute("MenuGuiMeshParts",0)
    end
    function Menu:attach(lobby)
        if typeof(self.gui)=="Instance" and self.gui:IsA("PlayerGui") and self.previousOrientation==nil then
            self.previousOrientation=self.gui.ScreenOrientation
            self.gui.ScreenOrientation=Enum.ScreenOrientation.Sensor
        end
        self.lobby=lobby
        self.pending=false
        self.backgroundLayer.Enabled=true
        self.layer.Enabled=true
        self.gui:SetAttribute("SmashMenuOpen",true)
        self.player=lobby.player
        self.prefs=lobby.prefs
        if not self.avatarRequested then
            self.avatarRequested=true
            task.spawn(function()
                local ok,uri,ready=pcall(Players.GetUserThumbnailAsync,Players,Players.LocalPlayer.UserId,Enum.ThumbnailType.HeadShot,Enum.ThumbnailSize.Size48x48)
                if ok and ready then
                    self.avatar=uri
                    if self.avatarImage and self.avatarImage.Parent then self.avatarImage.Image=uri end
                end
            end)
        end
        self.page,self.params="home",{}
        self:draw()
        if self.ctx.state and self.ctx.state.intro and not self.introSent then
            self.introSent=true
            self.bus:FireServer("v2","intro",{})
        end
        if self.deferred then
            local d=self.deferred self.deferred=nil
            self:go(d[1],d[2])
        end
    end
    function Menu:detach()
        if self.previousOrientation~=nil and typeof(self.gui)=="Instance" and self.gui:IsA("PlayerGui") then
            self.gui.ScreenOrientation=self.previousOrientation
            self.previousOrientation=nil
        end
        if self.movesOverlay then self.movesOverlay:close() end
        self:clear()
        self.backgroundLayer.Enabled=false
        self.layer.Enabled=false
        self.gui:SetAttribute("SmashMenuOpen",false)
        self.lobby=nil
        self.pending=false
        table.clear(self.history)
    end
    function Menu:go(page,p,back)
        if self.movesOverlay then self.movesOverlay:close() end
        if not self.lobby then self.deferred={page,p} return end
        if self.pending and page~="queue" and page~="found" and page~="result" then return end
        if not back and page~=self.page then table.insert(self.history,{self.page,self.params}) end
        if page=="home" or page=="result" or page=="queue" then table.clear(self.history) end
        self.page,self.params=page,p or {}
        self.scrollMemory=nil
        self:draw()
    end
    function Menu:back()
        if self.movesOverlay then self.movesOverlay:close() return end
        if self.page=="found" then self.bus:FireServer("v2","decline",{id=self.params.id}) return end
        if self.page=="queue" then self.bus:FireServer("v2","cancel",{}) return end
        if self.pending then self:toast("Waiting for the server.") return end
        local previous=table.remove(self.history)
        self:go(previous and previous[1] or "home",previous and previous[2] or {},true)
    end
    function Menu:choose(kind,tier,stage)
        if kind=="campaign" and not C.ready(self.ctx.state,2,tier,stage) then return end
        self.team=teamFor(self.ctx.state,kind)
        self.slot=1
        self.selected=self.team[1]
        self:go("select",{kind=kind,tier=tier,stage=stage,page=1})
    end
    function Menu:training(stage)
        local team=teamFor(self.ctx.state,"training")
        self.team={team[1]}
        self.slot=1
        self.selected=self.team[1]
        self:go("select",{kind="training",stage=stage,page=1})
    end
    function Menu:head(title,subtitle)
        local x,y=self.pad,6
        local bandW=math.min(self.w-2*x,920)
        local backW=if bandW<360 then 76 else 90
        local gap=10
        local bandX=x+backW+gap
        local titleW=bandW-backW-gap
        local band=border(rect(self.root,"HeaderBand",bandX,y,titleW,54,navy,.07),gold,8)
        local prior=self.history[#self.history]
        local caption=if self.page=="queue" or self.page=="found" then "‹ BACK" elseif prior and prior[1]~="home" then "‹ BACK" else "‹ HOME"
        button(self,self.root,"Back",caption,x,y+3,backW,48,function() self:back() end)
        text(self.root,"Title",title,bandX+12,y+4,titleW-24,24,21,paper,nil,true)
        text(self.root,"Subtitle",subtitle or "",bandX+12,y+29,titleW-24,18,12,muted)
        return 65
    end
    function Menu:scroll(name,x,y,w,h,content)
        local f=U.rect(U.make("ScrollingFrame",self.root,name,{BackgroundTransparency=1,BorderSizePixel=0,
            ScrollBarThickness=5,CanvasSize=UDim2.fromOffset(0,content),ScrollingDirection=Enum.ScrollingDirection.Y,
            ClipsDescendants=true}),x,y,w,h)
        if self.scrollMemory and self.scrollMemory.name==name and self.scrollMemory.page==self.page then
            f.CanvasPosition=self.scrollMemory.at
        end
        self.scrolling=f
        return f
    end
    function Menu:home()
        local s=self.ctx.state
        local w,viewportH,p=self.w,self.h,self.pad
        local phone=w<viewportH or w<535
        local compact=not phone and (w<830 or viewportH<515)
        local flank=phone and w<620
        local top=if phone or compact then 8 else math.clamp(viewportH*.024,12,20)
        local gap=if phone or compact then math.clamp(math.floor(viewportH*.008),4,8) else math.clamp(viewportH*.011,5,13)
        local toolGap=if flank then 6 else 7
        local toolH=if flank then math.clamp(math.floor((viewportH-570)/18)+48,48,66)
            elseif compact then 48 else math.clamp(w*.05,52,78)
        local toolsW=4*toolH+3*toolGap
        local profileH=if phone and viewportH<580 then 50 elseif phone or compact then 54 else math.clamp(viewportH*.112,66,98)
        local tokens=s.shop and s.shop.tokens
        local coins=s.endgame and s.endgame.gold
        local balance=type(tokens)=="number" or type(coins)=="number"
        local balanceW=if not balance then 0 elseif flank then math.clamp(math.floor(w*.29),48,132) else 104
        local profileW=if phone then w-2*p-(if flank then 0 else toolsW+6)-balanceW-(if balance then 6 else 0)
            else math.clamp(w*.24,160,378)
        -- Put the four utility targets around the emblem on portrait phones.
        -- The safe inset is already excluded from the root's absolute height.
        local toolY=if flank then top+profileH+gap else top
        local logoY=if phone then top+profileH+gap else top
        local logoW=if flank then w-2*(p+toolH+toolGap)
            elseif phone then math.min(w*.72,490)
            elseif compact then w-2*(p+math.max(toolsW,profileW)+4)
            else w*.39
        local logoH=if flank then 2*toolH+toolGap elseif phone then math.clamp(viewportH*.16,110,240)
            elseif compact then profileH else viewportH*.445
        local modeY=if phone then logoY+logoH+gap else top+math.max(profileH,toolH)+gap
        local headingH=52
        local footerH=if phone or compact then 24 else 29
        local minCardH=if phone then 186 elseif compact then 182 else 244
        local modeW=if phone then math.min(w-2*p,490) elseif compact then math.min(w*.36,330) else math.min(w*.275,590)
        -- Reserve the shelf, navigation and its visible scroll meter before
        -- sizing the CTA rail, including the short iOS safe-area viewport.
        local reserve=math.clamp(viewportH*.295,if phone then 174 else 190,if phone then 266 else 335)
        local railLimit=if compact then (viewportH-modeY-2*gap-60)/3
            else (viewportH-modeY-3*gap-headingH-footerH-reserve)/3
        local bh=math.max(48,math.min(modeW*(if phone then .207 else .235),railLimit))
        if phone then modeW=math.min(modeW,bh*6.05) end
        local railH=bh*3+2*gap
        local modeX=if phone then (w-modeW)/2 else p
        local x=if compact then p+modeW+gap else p
        local cardsW=w-p-x
        local sy=if compact then modeY else modeY+railH+gap
        if not phone and not compact then logoH=math.min(logoH,sy-top-6) end
        local cardH=math.clamp(viewportH-sy-headingH-footerH,minCardH,if phone then 312 else 420)
        local contentH=math.max(sy+headingH+cardH+footerH,modeY+railH+(if compact then 60 else 0))
        local host=self.root
        if contentH>viewportH+.5 then
            host=self:scroll("HomeCompact",0,0,w,viewportH,contentH)
            host.ScrollBarThickness=3
        end
        local function art(parent,key)
            local image=Art.image(parent,key,true)
            image.Active=false
            return image
        end
        local function surface(parent,name,xx,yy,bw,height)
            return rect(parent,name,xx,yy,bw,height,navy,1)
        end
        local function tap(host,name,x,y,bw,bh,callback,allow)
            local b=U.rect(U.make("TextButton",host,name,{Text="",AutoButtonColor=false,BackgroundTransparency=1,
                BorderSizePixel=0,Selectable=callback~=nil,Interactable=callback~=nil}),x,y,bw,bh)
            if callback then b.Activated:Connect(function(input)
                if allow and not allow(input) then return end
                if not self.dead and self.lobby then U.playUI("ui-click.wav") callback() end
            end) end
            return b
        end
        local function toggleMute()
            local prefs=self.prefs
            if not prefs then return end
            prefs.muted=not prefs.muted
            Sound.setMuted(prefs.muted)
            if self.player then self.player:configure(prefs) end
            self.bus:FireServer("music",prefs)
            self:draw()
        end
        local function quickMenu()
            local old=self.root:FindFirstChild("HomeQuickMenu")
            if old then old:Destroy() return end
            local desktop=not phone and not compact
            local panelW=math.min(if desktop then 540 else 280,w-2*p)
            local columns=if desktop then 2 else 1
            local count=if s.firstBattleAvailable then 6 else 5
            local baseRows=math.ceil(count/columns)
            local contentH=baseRows*53+(if s.scenarioPreview then 265 else 0)
            local panelH=math.min(contentH+56,viewportH-12,if desktop then 324 else 316)
            local anchorY=if desktop then modeY+railH+gap else toolY+toolH+5
            local anchorX=if desktop then modeX else w-p-panelW
            local popup=border(rect(self.root,"HomeQuickMenu",anchorX,math.max(4,math.min(anchorY,viewportH-panelH-4)),panelW,panelH,navy,.025),gold,9)
            popup.ZIndex=20
            popup.Active=true
            text(popup,"Heading","MORE",12,3,panelW-72,42,19,gold,nil,true)
            local close=tap(popup,"CloseQuickMenu",panelW-52,0,48,48,function() popup:Destroy() end)
            icon(close,"icon-close",28,10,8)
            local links=U.rect(U.make("ScrollingFrame",popup,"MoreLinks",{BackgroundTransparency=1,BorderSizePixel=0,
                ScrollBarThickness=3,ScrollingDirection=Enum.ScrollingDirection.Y,CanvasSize=UDim2.fromOffset(0,contentH),ClipsDescendants=true}),4,48,panelW-8,panelH-52)
            local cellW=(panelW-16-(columns-1)*6)/columns
            local function link(i,name,label,key,callback,sound)
                local xx=4+((i-1)%columns)*(cellW+6)
                local yy=math.floor((i-1)/columns)*53
                local item=button(self,links,name,"",xx,yy,cellW,48,callback)
                if sound then art(surface(item,"SoundIcon",4,2,44,44),key)
                else icon(item,key,32,8,8) end
                text(item,name.."Caption",label,48,1,cellW-56,46,15,paper,nil,true)
            end
            link(1,"PatchNotes","PATCH NOTES","icon-quest",function() self:go("patchNotes") end)
            link(2,"EndgameInfo","SOLO CHALLENGES","icon-trophy",function() self:go("endgameInfo") end)
            link(3,"HowToPlay","HOW TO PLAY","icon-controller",function() self:go("howToPlay") end)
            link(4,"Mute",if self.prefs and self.prefs.muted then "TURN SOUND ON" else "MUTE SOUND",
                if self.prefs and self.prefs.muted then "home-mute" else "home-sound",toggleMute,true)
            link(5,"LegacyCampaign","LEGACY BATTLES","icon-quest",function() self:go("legacyCampaign") end)
            if s.firstBattleAvailable then
                link(6,"FullCampaign","FULL CAMPAIGN","icon-quest",function() self:go("campaign") end)
            end
            if s.scenarioPreview then
                for i,key in {"RINGOUT","HERO_UNLOCK","LAVA_SURVIVAL","ONE_VS_THREE","TIME_TRIAL"} do
                    local yy=baseRows*53+(i-1)*53
                    local left=math.floor((panelW-20)*.68)
                    button(self,links,"ScenarioPreview_"..key,C.scenario(key).headline,4,yy,left,48,
                        function() self:send("scenarioPreview",{key=key}) end)
                    button(self,links,"ScenarioAuto_"..key,"AUTO",left+8,yy,panelW-left-20,48,
                        function() self:send("scenarioPreview",{key=key,capture=true}) end,true)
                end
            end
        end

        local center=Enum.TextXAlignment.Center
        local profile=border(rect(host,"Profile",p,top,profileW,profileH,navy,.025),gold,11)
        local avatarSize=math.min(profileH-16,72)
        local avatar=border(surface(profile,"PlayerAvatar",8,(profileH-avatarSize)/2,avatarSize,avatarSize),gold,8)
        self.avatarImage=U.make("ImageLabel",avatar,"Image",{BackgroundTransparency=1,Size=UDim2.fromScale(1,1),Image=self.avatar or ""})
        U.round(self.avatarImage,8)
        local tx=avatarSize+17
        local avail=profileW-tx-10
        local pr=s.progress
        local display=text(profile,"Name",Players.LocalPlayer.DisplayName,tx,5,avail,profileH*.31,21,paper,nil,true)
        display.TextWrapped=false
        display.TextTruncate=Enum.TextTruncate.AtEnd
        local progress="LVL "..s.level
        if pr then
            local cap=(pr.combinedXP or 0)>=2000
            local xp,goal=pr.xpIntoStep or 0,math.max(1,pr.xpStepSize or 100)
            progress..=if cap then "  ·  MAX" else "  ·  "..xp.."/"..goal.." XP"
            local barH=if profileH>=66 then 8 else 6
            local track=border(rect(profile,"XPTrack",tx,profileH-barH-9,avail,barH,panel),gold,4)
            local fraction=if cap then 1 else math.clamp(xp/goal,0,1)
            if fraction>0 then U.round(rect(track,"XPValue",0,0,avail*fraction,barH,gold),4) end
        end
        text(profile,"Level",progress,tx,profileH*.39,avail,profileH*.31,15,gold,nil,true)
        local function shop() self:go("shop",{page=1}) end
        local toolX=if flank then w-p-toolH else w-p-toolsW
        local function tool(i,name,key,label,callback)
            local xx=if flank then (if i<=2 then p else toolX) else toolX+(i-1)*(toolH+toolGap)
            local yy=if flank and i%2==0 then toolY+toolH+toolGap else toolY
            local b=tap(host,name,xx,yy,toolH,toolH,callback)
            frameArt(b,"frame-button-secondary",false,false)
            local iconOnly=toolH<56 and (name=="Settings" or name=="Menu")
            local size=toolH*(if iconOnly then .77 else .57)
            icon(b,key,size,(toolH-size)/2,if iconOnly then (toolH-size)/2 else 3)
            if not iconOnly then
                text(b,"ToolLabel",label,2,toolH*.61,toolH-4,toolH*.31,15,paper,center,true)
            end
        end
        tool(1,"Shop","icon-shop","SHOP",shop)
        tool(2,"Daily","icon-gift","DAILY",function() self:go("daily") end)
        tool(3,"Settings","home-settings","Settings",function() self:go("settings") end)
        tool(4,"Menu","icon-hamburger","MENU",quickMenu)
        if balance then
            local cw=if phone then balanceW elseif compact then modeW else toolsW
            local cx=if phone then p+profileW+6 elseif compact then p else toolX
            local cy=if compact then modeY+railH+6 elseif phone then top+(profileH-48)/2 else top+toolH+6
            if cw>=48 then
                local wallet=tap(host,"TokenShop",cx,cy,cw,48,shop)
                border(rect(wallet,"Balance",2,2,cw-4,44,navy,.12),gold,9)
                local rows={}
                if type(tokens)=="number" then table.insert(rows,{"icon-hero-token",tokens}) end
                if type(coins)=="number" then table.insert(rows,{"icon-gold-coin",coins}) end
                for i,row in rows do
                    local wide=cw>=146
                    local rw=if wide then cw/#rows else cw
                    local xx=if wide then (i-1)*rw else 0
                    local yy=if wide then 14 else 4+(i-1)*19
                    icon(wallet,row[1],16,xx+5,yy)
                    text(wallet,"Amount"..i,row[2],xx+23,yy,rw-28,16,14,paper,nil,true)
                end
            end
        end
        local logo=surface(host,"Brand",(w-logoW)/2,logoY,logoW,logoH)
        local stacked=Art.id("home-logo-stacked") or (Art.hasLocal and Art.hasLocal("home-logo-stacked"))
        local emblem=art(logo,if stacked then "home-logo-stacked" else "home-logo")
        emblem.ScaleType=Enum.ScaleType.Fit
        local function mode(name,key,title,subtitle,i,callback)
            local b=tap(host,name,modeX,modeY+(i-1)*(bh+gap),modeW,bh,callback)
            frameArt(b,key,not callback,true)
            local image=b:FindFirstChild(key)
            if not callback and image then image.ImageColor3=rgb(134,151,179) end
            -- Match the actual nine-slice caps, which scale with height.
            local left=math.min(modeW*.315,bh*1.39)
            local span=modeW-left-math.min(modeW*.206,bh*.87)
            text(b,"Title",title,left,bh*.108,span,bh*.46,math.max(20,math.floor(bh*.398)),if callback then paper else muted,nil,true)
            text(b,"Detail",subtitle,left,bh*.55,span,bh*.31,math.max(13,math.floor(bh*.225)),if callback then rgb(203,223,250) else muted)
            if not callback then
                local size=math.max(20,bh*.4)
                local lock=U.round(rect(b,"Gate",modeW-.46*bh-size/2,(bh-size)/2,size,size,navy),size/2)
                icon(lock,"icon-lock",size,0,0)
            end
        end
        local unlocked=C.unlocked(s,2)
        mode("Campaign","home-banner-campaign",if s.firstBattleAvailable then "FIRST BATTLE" else "CAMPAIGN",
            if s.firstBattleAvailable then "Win to unlock a hero" else C.regionalClears(s).."/75 arenas cleared",1,
            function() if s.firstBattleAvailable then self:send("firstBattle",{}) else self:go("campaign") end end)
        mode("PvP","home-banner-pvp","SMASH PvP",if unlocked then "Real-time battles" else "Clear Region 1 or Easy",2,
            unlocked and function() self:choose("pvp") end or nil)
        mode("Training","home-banner-training","TRAINING","Practice your moves",3,function() self:go("maps",{page=1}) end)
        local entries,ownedCount=progression(s)
        local small=phone or compact
        local side=if small then 0 else 52
        local viewportW=cardsW-2*side
        local cardGap=math.clamp(w*.009,5,18)
        -- Leave a partial slot on particularly narrow screens instead of
        -- shrinking the labels or hit regions of all three starters.
        local visible=if not small then 5 elseif viewportW>=640 then 5 elseif viewportW>=490 then 4
            elseif viewportW>=298 then 3 elseif viewportW>=240 then 2.28 else 1.65
        local collectionW=if small then math.min(250,cardsW-106) else 158
        local collectionX=if small then x+(cardsW-collectionW)/2 else x+cardsW-collectionW
        local collection=tap(host,"Collection",collectionX,sy+2,collectionW,48,function() self:go("collection",{page=1}) end)
        local count=ownedCount.." / "..#entries
        local bright=rgb(255,225,153)
        local white=rgb(255,255,255)
        if small then
            local plate=border(rect(collection,"RosterLink",2,5,collectionW-4,38,navy,.08),gold,8)
            text(plate,"CollectionTitle",if collectionW>=169 then "COLLECTION  "..count.."  ›" else "HEROES  ›",
                5,0,collectionW-14,38,16,bright,center,true)
        else
            local middle=math.min(380,cardsW-2*(collectionW+8))
            local left=x+(cardsW-middle)/2
            local title=text(host,"CollectionTitle","CHOOSE YOUR HERO    "..count,left,sy,middle,headingH,21,paper,center,true)
            title.TextStrokeTransparency=.18
            local length=math.min(140,left-x-collectionW-10)
            if length>12 then
                for _,dir in {-1,1} do
                    local edge=if dir<0 then left-5 else left+middle+5
                    local rule=rect(host,"GoldRule",if dir<0 then edge-length else edge,sy+25,length,2,white)
                    U.grad(rule,navy,bright,if dir<0 then 0 else 180)
                    local gem=rect(host,"TitleGem",edge-3,sy+23,7,7,bright)
                    gem.Rotation=45
                end
            end
            frameArt(collection,"frame-button-secondary",false,true)
            text(collection,"CollectionText","COLLECTION  ›",6,0,collectionW-12,48,16,paper,center,true)
        end
        local cardW=(viewportW+cardGap)/visible-cardGap
        local stride=cardW+cardGap
        local tray=surface(host,"HeroTray",x,sy+headingH,cardsW,cardH)
        -- Read the same frozen Smash movement tables used by the combat client.
        if not self.homeProfiles then
            local engine=require(Ring.RingEngine)(Stage,Kits)
            self.homeProfiles=engine.movementProfiles
            self.homeRoles=engine.movementRoles
        end
        local values,maxima={},{0,0,0}
        for _,code in C.order do
            local kit=Kits.get(code)
            local profileData=self.homeProfiles[self.homeRoles[code]]
            if kit and profileData then
                local fields={kit.basic.pct,profileData.speed,profileData.mass}
                values[code]=fields
                for j,value in fields do maxima[j]=math.max(maxima[j],value) end
            end
        end
        local totalW=#entries*stride-cardGap
        local maxOffset=math.max(0,totalW-viewportW)
        local list=U.rect(U.make("ScrollingFrame",tray,"HeroCarousel",{BackgroundTransparency=1,BorderSizePixel=0,
            ScrollBarThickness=0,ScrollingDirection=Enum.ScrollingDirection.X,CanvasSize=UDim2.fromOffset(totalW,cardH),
            ClipsDescendants=true,Active=true,ScrollingEnabled=true,Selectable=false,
            ElasticBehavior=Enum.ElasticBehavior.WhenScrollable}),side,0,viewportW,cardH)
        local mounted={}
        local styles={rgb(255,108,70),rgb(79,182,255),rgb(199,118,255)}
        local meters={{"POWER",rgb(255,120,64)},{"SPEED",rgb(52,191,251)},{"WEIGHT",gold}}
        if not own(s,self.homeSelected) or self.homeCarouselOwnedCount~=ownedCount then
            self.homeSelected=entries[1]
            self.homeCarouselAnchor=nil
            self.homeCarouselBrowsed=false
        end
        local selection=self.homeSelected
        local frames={"home-card-red","home-card-blue","home-card-violet"}
        local function trim(card,key)
            -- The original card texture has its own opaque label panel.
            -- Reveal only its fixed-aspect corner flourishes and lower jewel.
            local aw=math.clamp(cardW*.51,56,98)
            local ah=aw*1.38
            local function ornament(name,left,top,width,height,u,v)
                local mask=surface(card,name,left,top,width,height)
                local image=art(mask,key)
                U.rect(image,-u*aw,-v*ah,aw,ah)
            end
            local span=aw*.26
            ornament("UpperLeft",2,2,span,ah*.25,.02,.045)
            ornament("UpperRight",cardW-2-span,2,span,ah*.25,.72,.045)
            ornament("LowerJewel",(cardW-span)/2,cardH-ah*.095,span,ah*.095,.37,.905)
        end
        local pressX,dragged=nil,false
        local function allowTap(input)
            if input and (input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1) then
                return not dragged
            end
            return true
        end
        local function mount(i)
            local code=entries[i]
            local isOwned=own(s,code)
            local card=tap(list,if isOwned then "HomeHero_"..code else "HomeUnknown_"..i,(i-1)*stride,0,cardW,cardH,
                isOwned and function()
                    self.homeSelected=code
                    self.homeCarouselAnchor=math.clamp(list.CanvasPosition.X,0,maxOffset)/stride
                    self.homeCarouselBrowsed=true
                    self:go("collection",{page=1,code=code})
                end or nil,allowTap)
            if isOwned then
                card.InputBegan:Connect(function(input)
                    if input.UserInputType==Enum.UserInputType.Touch or input.UserInputType==Enum.UserInputType.MouseButton1 then
                        pressX,dragged=list.CanvasPosition.X,false
                    end
                end)
            else
                card.Active=false
            end
            card:SetAttribute("RosterSlot",i)
            card:SetAttribute("HeroOwned",isOwned)
            local slot=(i-1)%#styles+1
            local active=isOwned and code==selection
            local tone=if isOwned then styles[slot] else rgb(149,122,84)
            local rim=if active then rgb(255,210,92) else tone
            card:SetAttribute("Highlighted",active)
            if active then
                local glow=U.round(surface(card,"SelectionGlow",3,3,cardW-6,cardH-6),11)
                U.line(glow,rgb(255,151,32),5,.42)
            end
            local body=U.round(rect(card,"Artwork",5,5,cardW-10,cardH-10,white),9)
            U.grad(body,if active then rgb(66,34,21) else panel,navy,94)
            local edge=U.line(body,white,if active then 2.6 else 1.5,if isOwned then .02 else .30)
            U.grad(edge,if active then rgb(255,249,190) else rim,if active then rgb(255,148,44) else gold,65)
            local innerW=cardW-14
            local narrow=cardW<144
            local metricsH=math.clamp(cardH*.263,if narrow then 61 else 56,96)
            local nameH=math.clamp(cardH*.171,if narrow then 33 else 38,54)
            local photoH=cardH-16-nameH-(if isOwned then metricsH else 26)
            local photo=U.round(rect(card,"PortraitWindow",7,7,innerW,photoH,white),7)
            if isOwned then
                U.grad(photo,tone,panel,115)
                local image=Art.image(photo,Art.key(code),true)
                image.Active=false
                U.round(image,7)
            else
                U.grad(photo,rgb(54,69,91),navy,90)
                silhouette(surface(photo,"Outline",0,4,innerW,photoH-6),code)
                local sz=math.clamp(innerW*.24,21,42)
                icon(photo,"icon-lock",sz,(innerW-sz)/2,photoH-sz-6)
            end
            local plate=U.round(rect(card,"Nameplate",6,photoH+5,cardW-12,nameH,white),6)
            local hue=if active then rgb(139,65,23) elseif isOwned then tone:Lerp(navy,.48) else panel
            U.grad(plate,hue,navy,90)
            U.line(plate,rim,if active then 1.7 else 1,.12)
            local name=if isOwned then string.upper(C.names[code]) else "LOCKED"
            local showRole=isOwned and not narrow
            if narrow and isOwned then name=name:gsub(" ","\n",1) end
            local label=text(plate,"HeroName",name,3,1,cardW-18,if showRole then nameH*.57 else nameH-2,
                if narrow then 15 else 22,if isOwned then paper else muted,center,true)
            label.TextStrokeTransparency=.55
            if showRole then
                text(plate,"Role",if cardW<178 then self.homeRoles[code] else role(code),3,nameH*.56,cardW-18,nameH*.41,15,bright,center)
            end
            if isOwned then
                local fields=values[code]
                if fields then
                    local rowH=metricsH/3
                    local inline=cardW>=165
                    local size=if inline then 15 elseif cardW>=115 then 13 else 12
                    for j,value in fields do
                        local spec=meters[j]
                        local yy=photoH+nameH+7+(j-1)*rowH
                        local amount=if j==1 then string.format("%.1f%%",value) else string.format("%.2fx",value)
                        local inset=if inline then 12 else 9
                        local lineH=if inline then rowH-1 else rowH-5
                        local labelW=if inline then 63 else (cardW-18)*.54
                        local valueW=if inline then 48 else (cardW-18)*.46
                        text(card,spec[1],spec[1],inset,yy,labelW,lineH,size,paper,nil,true)
                        text(card,"Value"..j,amount,cardW-inset-valueW,yy,valueW,lineH,size,paper,Enum.TextXAlignment.Right,true)
                        local bw=if inline then cardW-137 else cardW-18
                        local height=if inline then 8 else 4
                        local bar=U.round(rect(card,"Meter"..j,if inline then 76 else 9,
                            yy+(if inline then (rowH-height)/2 else lineH),bw,height,rgb(32,43,63)),4)
                        local fill=U.round(rect(bar,"Fill",0,0,bw*value/maxima[j],height,white),4)
                        U.grad(fill,spec[2],spec[2]:Lerp(white,.35),0)
                    end
                end
            else
                text(card,"UnlockLevel","LEVEL "..C.levels[code],7,photoH+nameH+7,innerW,21,16,bright,center,true)
            end
            trim(card,if isOwned then frames[slot] else "home-card-locked")
            mounted[i]=card
        end
        -- The meter stays outside the clipped scroll content. It remains
        -- visible on touch even when the native scrollbar would auto-hide.
        local footerY=sy+headingH+cardH
        local footerW=math.min(cardsW,if small then 410 else 550)
        local footerX=x+(cardsW-footerW)/2
        local hintW=math.min(165,footerW*.62)
        local trackW=footerW-hintW-12
        local track=U.round(rect(host,"RosterProgress",footerX+hintW+5,footerY+(footerH-6)/2,trackW,6,navy,.04),3)
        U.line(track,rgb(142,118,83),1,.42)
        local thumbW=math.max(18,trackW*math.min(1,viewportW/totalW))
        local thumb=U.round(rect(track,"Thumb",0,0,thumbW,6,white),3)
        U.grad(thumb,bright,gold,0)
        local indicator=text(host,"RosterPosition","",footerX,footerY,hintW,footerH,if small then 14 else 16,bright,center,true)
        indicator.TextStrokeTransparency=.15
        local leftArrow,rightArrow
        local function refresh(userBrowse)
            local offset=math.clamp(list.CanvasPosition.X,0,maxOffset)
            if pressX and math.abs(list.CanvasPosition.X-pressX)>6 then dragged=true end
            local first=math.max(1,math.floor((offset+cardGap+.5)/stride)+1)
            local last=math.min(#entries,math.ceil((offset+viewportW-.5)/stride))
            local lo,hi=math.max(1,first-1),math.min(#entries,last+1)
            for index,card in mounted do
                if index<lo or index>hi then card:Destroy() mounted[index]=nil end
            end
            for index=lo,hi do if not mounted[index] then mount(index) end end
            self.homeCarouselAnchor=offset/stride
            if userBrowse then self.homeCarouselBrowsed=true end
            local frac=if maxOffset>0 then offset/maxOffset else 0
            thumb.Position=UDim2.fromOffset((trackW-thumbW)*frac,0)
            indicator.Text=(if phone or compact then "SWIPE  " else "SCROLL  ")..first.."–"..last.." / "..#entries
            leftArrow.ImageTransparency=if offset<.5 then .55 else 0
            rightArrow.ImageTransparency=if offset>maxOffset-.5 then .55 else 0
        end
        local function arrow(name,dir)
            local parent=if small then host else tray
            local xx=if small then (if dir<0 then x else x+cardsW-48) else (if dir<0 then 0 else cardsW-48)
            local yy=if small then sy+2 else (cardH-48)/2
            local b=tap(parent,name,xx,yy,48,48,function()
                local current=math.round(list.CanvasPosition.X/stride)
                local step=math.max(1,math.floor(visible)-1)
                local target=math.clamp((current+dir*step)*stride,0,maxOffset)
                list.CanvasPosition=Vector2.new(target,0)
                refresh(true)
            end)
            frameArt(b,"frame-button-secondary",false,true)
            local image=art(surface(b,"Arrow",9,9,30,30),"r2-arrow-256")
            if dir<0 then image.Rotation=180 end
            return image,b
        end
        local prev,nextButton
        leftArrow,prev=arrow("HeroScrollLeft",-1)
        rightArrow,nextButton=arrow("HeroScrollRight",1)
        if small then
            prev.NextSelectionRight=collection
            collection.NextSelectionLeft=prev
            collection.NextSelectionRight=nextButton
            nextButton.NextSelectionLeft=collection
        end
        local selectedIndex=table.find(entries,selection) or ownedCount
        local anchor=math.max(0,selectedIndex-math.floor(visible))
        if self.homeCarouselOwnedCount==ownedCount and self.homeCarouselBrowsed and self.homeCarouselAnchor~=nil then
            anchor=self.homeCarouselAnchor
        end
        local target=anchor*stride
        self.homeCarouselOwnedCount=ownedCount
        list.CanvasPosition=Vector2.new(math.clamp(target,0,maxOffset),0)
        refresh()
        self.homeCarouselLink=list:GetPropertyChangedSignal("CanvasPosition"):Connect(function() refresh(true) end)
    end

    -- Presentation-only world model. Each existing saved battle is its own
    -- region; the server still receives mode=2, tier=1..3, stage=1..5.
    -- A region contains a battle list so later real server-authorized stages
    -- can be displayed without inventing current extra playable content.
    local regions={}
    -- Proposed geographic names and authored pin coordinates from the
    -- original world artwork. These identify regions, not gameplay maps.
    local geography={
        {"Crown Meadow",.26,.77},{"Rivergate March",.16,.68},{"Verdant Highlands",.12,.56},
        {"Blossom Cascades",.21,.42},{"Glacial Lake",.16,.29},{"Frostpeak Range",.20,.17},
        {"Skyreach Pass",.30,.24},{"Sunspire Dunes",.39,.235},{"Sandstone Ruins",.44,.405},
        {"Sapphire Oasis",.50,.64},{"Ignis Volcano",.565,.247},{"Ashen Forge",.68,.46},
        {"Ember Coast",.65,.65},{"Skywatch Isles",.93,.53},{"Violet Citadel",.85,.22},
    }
    local function stageArtKey(stage)
        local name=C.battleName(2,stage)
        for i,value in Stage.names do if value==name then return mapKeys[i] end end
        return nil
    end
    for tier=1,#C.tiers do
        for stage=1,#C.maps[2] do
            local id=#regions+1
            table.insert(regions,table.freeze({
                id=id,artKey=string.format("region-map-%02d",id),
                title=geography[id][1],worldX=geography[id][2],worldY=geography[id][3],
                battles=table.freeze({table.freeze({
                    tier=tier,stage=stage,terrain=C.battleName(2,stage),art=stageArtKey(stage),
                    rival=rivals(tier,stage)[1],boss=stage==5
                })}),
            }))
        end
    end
    table.freeze(regions)
    Menu.campaignRegions=regions
    local function battleDone(s,battle)
        return s.done[battle.tier][2]>=battle.stage
    end
    local function regionCleared(s,region)
        local n=0
        for _,battle in region.battles do if battleDone(s,battle) then n+=1 end end
        return n
    end
    local function regionOpen(s,region)
        if not region then return false end
        for _,battle in region.battles do
            if C.ready(s,2,battle.tier,battle.stage) then return true end
        end
        return false
    end
    local function recommendedRegion(s)
        for _,region in regions do
            if regionCleared(s,region)<#region.battles and regionOpen(s,region) then return region.id end
        end
        -- Complete all current battles: explicitly offer last cleared replay.
        for id=#regions,1,-1 do if regionOpen(s,regions[id]) then return id end end
        return 1
    end
    local function regionBattle(s,region)
        for _,battle in region.battles do
            if not battleDone(s,battle) and C.ready(s,2,battle.tier,battle.stage) then return battle end
        end
        return region.battles[#region.battles]
    end
    -- Derive maximum values from the exact current config; read-only synthetic
    -- completion state, never applied to player progress or persisted.
    local completeState={done={{0,5,0,0},{0,5,0,0},{0,5,0,0}},xp={0,2000,0,0},best=0}
    local maxLevel=C.smashLevel(completeState)
    local function campaignProgress(self,host,x,y,w,h)
        local s=self.ctx.state
        local pr=s.progress
        local level=math.clamp(s.level,0,maxLevel)
        local compact=w<500
        local panel=border(rect(host,"CampaignProgress",x,y,w,h,navy,.04),gold,8)
        local nextHero=pr and pr.nextHero
        local leftW=math.floor(w*.52)
        local badgeSize=math.min(h-20,if w<340 then 36 else 50)
        local textW=leftW-22
        text(panel,"Level","LEVEL "..level.." / "..maxLevel,12,8,textW,20,if compact then 15 else 18,gold,nil,true)
        if pr then
            local cap=pr.combinedXP>=2000
            local xp=pr.xpIntoStep or 0
            local step=math.max(1,pr.xpStepSize or 100)
            text(panel,"XP",if cap then "XP LIMIT REACHED" else xp.." / "..step.." XP",12,31,textW,18,if compact then 12 else 14,paper)
            local track=border(rect(panel,"XPTrack",12,h-18,textW,8,navy),gold,4)
            local fraction=if cap then 1 else math.clamp(xp/step,0,1)
            if fraction>0 then rect(track,"XPFill",0,0,textW*fraction,8,gold) end
        else
            text(panel,"CampaignClears",C.regionalClears(s).." / 75 arenas",12,32,textW,h-42,14,muted)
        end
        local divider=rect(panel,"ProgressSeparator",leftW,10,1,h-20,gold,.52)
        local tx=leftW+9
        if nextHero and not own(s,nextHero.code) then
            portrait(panel,nextHero.code,tx,(h-badgeSize)/2,badgeSize,badgeSize,false)
            tx+=badgeSize+7
            text(panel,"NextHero","NEXT HERO",tx,12,w-tx-9,22,if compact then 13 else 16,gold,nil,true)
            text(panel,"UnlockLevel","Level "..nextHero.level.." · "..nextHero.levelsRemaining.." left",tx,36,w-tx-9,h-44,if compact then 11 else 14,paper)
        else
            text(panel,"NextHero",if pr then "ALL HEROES OWNED" else "Unlock progress unavailable",tx,10,w-tx-9,h-20,if compact then 14 else 19,gold,nil,true)
        end
        return panel
    end
    function Menu:openRegion(id)
        if type(id)~="number" or id%1~=0 or not regionOpen(self.ctx.state,regions[id]) then return end
        self:go("region",{id=id})
    end
    -- Page-local drawing tools. Keep terrain previews tied to the battle's real
    -- 160 x 90 camera and world pins tied to the unmodified 16:9 atlas.
    local function regionalArt(self)
        local view={}
        local center=Enum.TextXAlignment.Center
        local light=rgb(255,226,145)
        local state=self.ctx.state
        local gui=game:GetService("GuiService")
        local options=S:FindFirstChild("RingApp")
        local still=gui.ReducedMotionEnabled or (options and options:GetAttribute("ReducedFlashes"))
        local function beam(host,name,x,y,ex,ey,thick,color,alpha)
            local dx,dy=ex-x,ey-y
            return U.make("Frame",host,name,{AnchorPoint=Vector2.new(.5,.5),
                Position=UDim2.fromOffset((x+ex)/2,(y+ey)/2),
                Size=UDim2.fromOffset(math.sqrt(dx*dx+dy*dy)+1,thick),
                Rotation=math.deg(math.atan2(dy,dx)),BorderSizePixel=0,
                BackgroundColor3=color,BackgroundTransparency=alpha or 0,Active=false})
        end
        -- Art-only positions. Column one centers the portrait crop.
        -- The other five are the elevations of the encounter medallions.
        local compositions={
            {.54, .72,.56,.67,.40,.29}, -- Crown Meadow
            {.63, .63,.72,.48,.59,.31}, -- Rivergate March
            {.49, .69,.45,.66,.51,.26}, -- Verdant Highlands
            {.59, .68,.54,.36,.59,.29}, -- Blossom Cascades
            {.46, .69,.49,.63,.42,.29}, -- Glacial Lake
            {.57, .72,.59,.43,.58,.25}, -- Frostpeak Range
            {.56, .61,.42,.58,.31,.45}, -- Skyreach Pass
            {.59, .71,.48,.62,.36,.25}, -- Sunspire Dunes
            {.57, .72,.54,.39,.57,.32}, -- Sandstone Ruins
            {.47, .63,.42,.66,.55,.32}, -- Sapphire Oasis
            {.59, .67,.51,.68,.42,.30}, -- Ignis Volcano
            {.51, .70,.54,.39,.62,.32}, -- Ashen Forge
            {.47, .60,.69,.42,.56,.31}, -- Ember Coast
            {.55, .69,.47,.62,.45,.27}, -- Skywatch Isles
            {.53, .72,.57,.69,.48,.30}, -- Violet Citadel
        }
        function view.anchor(region,node)
            local row=compositions[region.id]
            return .115+(node-1)*.19,row[node+1],row[1]
        end
        function view.scene(host,region,battle)
            local w,h=host.Size.X.Offset,host.Size.Y.Offset
            local regionKey=string.format("region-map-%02d",region.id)
            local key=if battle then string.format("region-stage-%02d",battle.mapId) else regionKey
            local bound=if Art.id(key) then key elseif Art.id(regionKey) then regionKey else region.atlas
            host:SetAttribute("RequestedArt",key)
            host:SetAttribute("BoundArt",bound)
            host:SetAttribute("UsingFallback",key~=bound)
            local image=Art.image(host,bound)
            local x,y,portraitCenter=view.anchor(region,if battle then battle.node else 3)
            local zoom=1
            if bound==region.atlas then
                zoom=2.45
                x,y=region.worldX,region.worldY
                if battle then x,y=battle.crop[1],battle.crop[2] end
            elseif not battle then
                x,y=portraitCenter,.5
            elseif bound==regionKey then
                zoom=if battle.boss then 1.65 else 1.94
                y=math.clamp(y-.08,.26,.74)
            end
            local iw=math.max(w,h*16/9)*zoom
            local ih=math.max(h,iw*9/16)
            image.Size=UDim2.fromOffset(iw,ih)
            image.Position=UDim2.fromOffset(math.clamp(w/2-iw*x,w-iw,0),math.clamp(h/2-ih*y,h-ih,0))
            -- Keep the illustrated stage preview clean; collision geometry
            -- belongs in practice, not as floating debug strips on the menu.
            if battle and key~=bound then
                local labelW=math.min(w-12,112)
                local badge=border(rect(host,"ArtworkFallback",w-labelW-6,h-22,labelW,17,navy,.08),gold,4)
                text(badge,"Caption","REGION PREVIEW",3,0,labelW-6,17,10,paper,center,true)
            end
        end
        -- Arc length controls subdivision. A warm luminous center and broad
        -- falloff distinguish travelled roads from the dim trail ahead.
        function view.road(host,a,b,cleared,bend,world,frontier)
            local dx,dy=b.x-a.x,b.y-a.y
            local length=math.sqrt(dx*dx+dy*dy)
            local steps=math.clamp(math.ceil(length/24),6,16)
            local offset=math.min(length*.16,if world then 36 else 66)*bend
            local x,y=a.x,a.y
            for i=1,steps do
                local t=i/steps
                local wave=math.sin(t*math.pi)*offset/length
                local nx,ny=a.x+t*dx-dy*wave,a.y+t*dy+dx*wave
                local width=if world then 3 else 5
                local edge=beam(host,"RouteAura",x,y,nx,ny,width+4,if cleared then rgb(255,158,38) else navy,if cleared then .18 else .46)
                if cleared then U.line(edge,gold,5,.72)
                elseif frontier then U.line(edge,light,4,.52+.45*t) end
                beam(host,"PathLink",x,y,nx,ny,width,if cleared then rgb(255,243,167) elseif frontier then light else rgb(206,185,139),if cleared then 0 elseif frontier then .34*t else .28)
                if (cleared or (frontier and t<.55)) and i%4==0 and i<steps then
                    local glint=rect(host,"Spark",nx-3,ny-3,6,6,paper)
                    glint.Rotation=45
                end
                x,y=nx,ny
            end
        end
        function view.face(host,code,x,y,size)
            local disc=U.round(rect(host,"PortraitField",x,y,size,size,if own(state,code) then panel else muted),size)
            U.grad(disc,rgb(255,255,255),rgb(103,116,151))
            local face=rect(disc,"Rival",0,0,size,size,navy,1)
            local portrait=if own(state,code) then Art.image(face,Art.key(code),true) else silhouette(face,code)
            U.round(portrait,size)
            return disc
        end
        function view.pin(map,p,battle,ready,done,here,world,action,inspect)
            local index=if world then battle.regionId else battle.node
            local name=if world then "Region" else "RegionalNode"
            local boss=battle.boss and (not world or here)
            local size=p.size
            local b=U.rect(U.make("TextButton",map,name..index,{Text="",AutoButtonColor=false,BackgroundTransparency=1,
                BorderSizePixel=0,Selectable=ready,Interactable=ready}),p.x-size/2,p.y-size/2,size,size)
            b.ZIndex=if here then 4 else 3
            local color=if here then light elseif done or boss then gold else muted
            local halo=U.round(rect(b,"Ring",1,1,size-2,size-2,navy,.04),size)
            U.line(halo,color,if here then 4 else 2,if here then 0 else .18)
            local badge=if done then "r3-campaign-node-cleared-256" elseif not ready then "r3-campaign-node-locked-256"
                elseif boss then "r3-campaign-node-boss-256" else "r2-campaign-node-ready-recut-256"
            Art.image(b,badge,true)
            do
                local inset=math.floor(size*(if ready then .14 else .16))
                local face=view.face(b,battle.rivals[1],inset,inset,size-2*inset)
                U.line(face,color,1.5,.12)
            end
            if here then
                local pulse=U.make("UIStroke",b,"NodeGlow",{ApplyStrokeMode=Enum.ApplyStrokeMode.Border,
                    Color=rgb(255,181,50),Thickness=7,Transparency=.36})
                U.round(b,size)
                if not still then
                    local elapsed=0
                    self.clock=Run.Heartbeat:Connect(function(dt)
                        elapsed+=dt
                        pulse.Transparency=.39+.16*math.sin(elapsed*2.7)
                    end)
                end
            end
            if boss then
                local crown=size*.54
                Art.image(rect(b,"BossCrown",(size-crown)/2,-crown*.51,crown,crown*.70,navy,1),"r2-boss-crown",true)
            end
            local token=math.clamp(size*.35,22,36)
            local num=U.round(rect(b,"Number",-3,0,token,token,navy),token)
            U.line(num,color,1.5,0)
            text(num,"Ordinal",index,0,0,token,token,math.floor(token*.64),color,center,true)
            if done then
                local stamp=U.round(rect(b,"Seal",size-token+2,size-token,token,token,navy),token)
                U.line(stamp,color,1.5,.08)
                icon(stamp,"icon-check",token-4,2,2)
            end
            if p.label then
                local wide=p.label
                local label=if world then battle.region else battle.name
                local tall=if world then 25 elseif #label*8>wide-10 then 38 else 29
                local cap=border(rect(b,"Caption",(size-wide)/2,p.captionY or size+7,wide,tall,navy,.04),color,6)
                text(cap,"NodeName",label,4,1,wide-8,tall-2,if world then 13 else 16,if here then light else paper,center,true)
                if here and not done and not world then
                    local flag=U.round(rect(b,"Focus",(size-78)/2,size+tall+8,78,20,gold),5)
                    text(flag,"NodeState",if boss then "BOSS" else "READY",0,0,78,20,13,navy,center,true)
                end
            end
            if ready then
                b.MouseEnter:Connect(inspect)
                b.SelectionGained:Connect(inspect)
                b.Activated:Connect(function()
                    if self.dead or not self.lobby then return end
                    U.playUI("ui-confirm.wav")
                    action()
                end)
            end
            return b
        end
        function view.focus(scroll,pins,nodes,index)
            local function centerOn(i)
                local p=pins[i]
                local size,canvas=scroll.Size,scroll.CanvasSize
                scroll.CanvasPosition=Vector2.new(
                    math.clamp(p.x-size.X.Offset*.5,0,math.max(0,canvas.X.Offset-size.X.Offset)),
                    math.clamp(p.y-size.Y.Offset*.44,0,math.max(0,canvas.Y.Offset-size.Y.Offset)))
            end
            centerOn(index)
            if Input.PreferredInput==Enum.PreferredInput.Gamepad then gui.SelectedObject=nodes[index] end
            for i,node in nodes do
                node.SelectionGained:Connect(function() index=i centerOn(i) end)
            end
            local keys=Input.InputBegan:Connect(function(key,used)
                if used or self.pending or Input:GetFocusedTextBox() or gui.MenuIsOpen then return end
                local k=key.KeyCode
                local nextIndex=if k==Enum.KeyCode.Right or k==Enum.KeyCode.Up then index+1
                    elseif k==Enum.KeyCode.Left or k==Enum.KeyCode.Down then index-1 else nil
                if nextIndex and nodes[nextIndex] and nodes[nextIndex].Selectable then
                    gui.SelectedObject=nodes[nextIndex]
                end
            end)
            scroll.Destroying:Once(function() keys:Disconnect() end)
        end
        -- Same live stage inspection for mouse hover, pad focus and default
        -- touch selection. Opening any playable pin remains a single action.
        function view.inspector(x,y,w,h,side,world,initial,go)
            local frame=rect(self.root,"StageInspector",x,y,w,h,navy,.04)
            Ornament.frame(frame,gold,false,true)
            local last,content
            local function show(d)
                if last==d then return end
                last=d
                if content then content:Destroy() end
                content=rect(frame,"Selection",0,0,w,h,navy,1)
                content:SetAttribute("MapId",d.mapId)
                local region=Stage.regions[d.regionId]
                local replay=d.index<=C.regionalClears(state)
                local title=if world then region.name else d.name
                local tag=if d.boss then "BOSS" else "ARENA "..d.node.." / 5"
                local status=if replay then "REPLAY" else "READY"
                local hero=d.rivals[1]
                local cue=Stage.regionalCue(d.mapId,0,{})
                local cta=if world then (if replay then "REPLAY" else "CONTINUE") else "SELECT TEAM"
                local function play() go(d) end
                local id=if world then "ContinueRegion" else "RegionalContinue"
                if side then
                    local pw=w-32
                    local ph=pw*9/16
                    text(content,"State",tag.."  ·  "..status,12,15,w-24,23,15,gold,center,true)
                    text(content,"StageTitle",title,10,39,w-20,42,29,paper,center,true).Font=Enum.Font.Garamond
                    local scene=border(rect(content,"StagePreview",16,88,pw,ph,navy),gold,6)
                    view.scene(scene,region,d)
                    local top=ph+100
                    local size=math.min(124,h-top-134)
                    local face=view.face(content,hero,(w-size)/2,top,size)
                    U.line(face,gold,2,.04)
                    local caption=if world then d.name elseif own(state,hero) then C.names[hero] else "RIVAL"
                    text(content,"RivalTitle",caption,12,top+size+3,w-24,25,17,light,center,true)
                    text(content,"Mechanic",cue,14,top+size+29,w-28,h-top-size-98,15,paper,center)
                    button(self,content,id,cta,13,h-65,w-26,52,play,true)
                else
                    local stack=w<390
                    local bw=if stack then w-20 else math.min(228,w*.33)
                    local ph=if stack then h-70 else h-20
                    local pw=ph*16/9
                    local scene=border(rect(content,"StagePreview",10,10,pw,ph,navy),gold,4)
                    view.scene(scene,region,d)
                    local tx=pw+20
                    local tw=w-tx-(if stack then 10 else bw+18)
                    text(content,"StageTitle",title,tx,8,tw,ph*.54,18,light,nil,true)
                    text(content,"StageDetail",tag.." · "..(if world then d.name elseif tw>290 then cue else status),tx,8+ph*.54,tw,ph*.46,13,paper)
                    button(self,content,id,cta,w-bw-10,if stack then h-57 else (h-48)/2,bw,48,play,true)
                end
            end
            show(initial)
            return show
        end
        function view.layout(w,y,world,initial,go,reserved)
            local h=self.h-y-7
            local side=not self.portrait and w>=(if world then 1130 else 908) and h>=460
            local panelW=if side then math.min(336,math.floor(w*.25),math.floor((h-294)*16/9)+32) else w-(reserved or 0)
            local panelH=if side then math.min(h,math.floor((panelW-32)*9/16)+395) elseif panelW<390 then 128 else 76
            local width=if side then w-panelW-12 else w
            local height=if side then h else math.max(1,h-panelH-7)
            local inspect=view.inspector(self.pad+w-panelW,if side then y+(h-panelH)/2 else self.h-panelH-7,
                panelW,panelH,side,world,initial,go)
            return width,height,inspect
        end
        return view
    end
    local function regionalRegionOpen(s,region)
        return region~=nil and C.regionalReady(s,(region.id-1)*5+1)
    end
    local function regionalRegionCleared(s,region)
        return math.clamp(C.regionalClears(s)-(region.id-1)*5,0,5)
    end
    local function regionalRecommendedRegion(s)
        return math.clamp(math.floor(C.regionalClears(s)/5)+1,1,15)
    end
    local function regionalCurrentBattle(s,region)
        return Stage.regionalNode((region.id-1)*5+math.clamp(regionalRegionCleared(s,region)+1,1,5))
    end
    function Menu:openRegional(id)
        if type(id)~="number" or id%1~=0 or not regionalRegionOpen(self.ctx.state,Stage.regions[id]) then return end
        self:go("region",{id=id})
    end
    function Menu:chooseRegional(index)
        local s=self.ctx.state
        local d=Stage.regionalNode(index)
        if not d or not C.regionalReady(s,index) then return end
        self.team=teamFor(s,"campaign")
        self.slot,self.selected=1,self.team[1]
        self:go("select",{kind="campaign",tier=C.regionalTier(index),stage=d.node,regionalNode=index,page=1})
    end
    function Menu:regionalMap()
        local s=self.ctx.state
        local region=Stage.regions[self.params.id]
        if not regionalRegionOpen(s,region) then self:go("campaign",{},true) return end
        local count=regionalRegionCleared(s,region)
        local current=regionalCurrentBattle(s,region)
        local view=regionalArt(self)
        local w=self.w-2*self.pad
        local y=self:head(region.name:upper(),count.." / 5 arenas cleared · "..region.material)
        local vertical=self.portrait or w<495
        local width,height,inspect=view.layout(w,y,false,current,function(d) self:chooseRegional(d.index) end)
        local mapH=if vertical then math.max(height,980) else math.max(height,260)
        local scroll=self:scroll("RegionalPath",self.pad,y,width,height,mapH)
        local map=rect(scroll,"RegionalAtlasView",0,0,width,mapH,navy,1)
        view.scene(map,region)
        local pins={}
        local normal=if vertical then math.clamp(math.min(width*.23,height*.6),60,100) else math.clamp(math.min(width*.118,mapH*.25),58,128)
        local sway={.35,.67,.47,.31,.63}
        for j=1,5 do
            local d=Stage.regionalNode((region.id-1)*5+j)
            local size=math.floor(normal*(if d.boss then 1.35 elseif j==current.node then 1.14 else 1))
            local label=if vertical then math.min(width*.60,198) else math.min(190,width*.176)
            local ax,ay=view.anchor(region,j)
            local px=width*(if vertical then sway[j] else ax)
            local py=if vertical then mapH-(j-.5)*mapH/5 else mapH*ay
            if vertical and region.id%2==0 then px=width-px end
            local inset=math.max(label/2,size/2)+10
            local top=size*(if d.boss then .79 else .5)+9
            pins[j]={x=math.clamp(px,inset,width-inset),y=math.clamp(py,top,mapH-size/2-71),size=size,label=label}
        end
        for j=1,4 do
            view.road(map,pins[j],pins[j+1],j<=count,if (j+region.id)%2==0 then 1 else -1,false,j==current.node)
        end
        local nodes={}
        for j,p in pins do
            local d=Stage.regionalNode((region.id-1)*5+j)
            nodes[j]=view.pin(map,p,d,C.regionalReady(s,d.index),j<=count,j==current.node,false,
                function() self:chooseRegional(d.index) end,function() inspect(d) end)
            if j>1 and nodes[j].Selectable then
                if vertical then
                    nodes[j].NextSelectionDown=nodes[j-1]
                    nodes[j-1].NextSelectionUp=nodes[j]
                else
                    nodes[j].NextSelectionLeft=nodes[j-1]
                    nodes[j-1].NextSelectionRight=nodes[j]
                end
            end
        end
        view.focus(scroll,pins,nodes,current.node)
    end
    function Menu:legacyList()
        local s=self.ctx.state
        local y=self:head("LEGACY CAMPAIGN","Original 15 battles · Progress and replays preserved")
        local w=self.w-2*self.pad
        local h=88
        local scroll=self:scroll("LegacyBattles",self.pad,y,w,self.h-y-6,15*(h+6))
        for _,region in regions do
            local d=region.battles[1]
            local ready=C.ready(s,2,d.tier,d.stage)
            local row=button(self,scroll,"LegacyBattle"..region.id,"",0,(region.id-1)*(h+6),w,h,ready and function() self:choose("campaign",d.tier,d.stage) end or nil)
            Art.image(rect(row,"BattlePhoto",7,7,math.min(126,w*.3),74,navy),d.art,true)
            local x=math.min(126,w*.3)+15
            text(row,"BattleName",string.format("%02d · %s",region.id,d.terrain),x,7,w-x-7,36,18,paper,nil,true)
            text(row,"BattleStatus",if battleDone(s,d) then "CLEARED · REPLAY" elseif ready then "READY" else "LOCKED",x,45,w-x-7,31,13,if ready then gold else muted)
        end
    end

    function Menu:regionalWorld()
        local s=self.ctx.state
        local current=regionalRecommendedRegion(s)
        local battle=regionalCurrentBattle(s,Stage.regions[current])
        local view=regionalArt(self)
        local w=self.w-2*self.pad
        local cleared=C.regionalClears(s)
        local short=self.h<490
        local zoomed=self.params.zoom==true
        local zoomW=if short or w<470 then 82 else 106
        local counts=math.floor(cleared/5).." / "..#Stage.regions.." regions · "..cleared.." / 75 arenas"
        local summary="LEVEL "..s.level.." / "..maxLevel
        local pr=s.progress
        if pr then summary..="  ·  XP "..(pr.xpIntoStep or 0).."/"..(pr.xpStepSize or 100) end
        if pr and pr.nextHero and not own(s,pr.nextHero.code) then summary..="  ·  NEXT HERO AT LEVEL "..pr.nextHero.level end
        local y=self:head(if short then "WORLD MAP  ·  "..counts else "CAMPAIGN · WORLD MAP",if short then summary else counts.." cleared")
        local zoomX,zoomY=self.pad,self.h-69
        if not short then
            local x=self.pad
            if w>=1350 then x+=930 y=6 end
            local progressW=self.pad+w-x-zoomW-8
            if progressW<265 then
                local info=border(rect(self.root,"CampaignProgress",x,y,progressW,76,navy,.06),gold,5)
                text(info,"Level",summary,6,3,progressW-12,70,14,paper,Enum.TextXAlignment.Center,true)
            else
                campaignProgress(self,self.root,x,y,progressW,76)
            end
            zoomX,zoomY=self.pad+w-zoomW,y+14
            y+=84
        end
        button(self,self.root,"MapZoom",if zoomed then "ZOOM OUT" else "ZOOM IN",zoomX,zoomY,zoomW,48,function()
            self.params.zoom=not zoomed
            self.scrolling=nil
            self.scrollMemory=nil
            self:draw()
        end)
        local width,height,inspect=view.layout(w,y,true,battle,function(d) self:openRegional(d.regionId) end,if short then zoomW+6 else 0)
        local mw=math.max(900,width,height*(if self.portrait then 2 else 16/9))*(if zoomed then 1.52 else 1)
        local mh=mw*9/16
        local scroll=self:scroll("CampaignWorld",self.pad,y,width,height,mh)
        scroll.ScrollingDirection=Enum.ScrollingDirection.XY
        scroll.CanvasSize=UDim2.fromOffset(mw,mh)
        local map=rect(scroll,"OriginalWorldMap",0,0,mw,mh,navy,1)
        Art.image(map,"campaign-world-final",true)
        local pins={}
        local normal=math.clamp(mw*.054,48,88)
        for i,region in Stage.regions do
            local factor=if i~=current then 1 elseif battle.boss then 1.39 else 1.23
            pins[i]={x=region.worldX*mw,y=region.worldY*mh,size=math.floor(normal*factor)}
        end
        -- Give the current region first choice, then place names on the
        -- clear side of each marker. Actual world coordinates never move.
        local labels={}
        for step=0,#pins-1 do
            local i=(current-1+step)%#pins+1
            local p=pins[i]
            local label=math.clamp(#Stage.regions[i].name*7.6+16,97,153)
            for _,side in {1,-1} do
                local cy=p.y+side*(p.size/2+20)
                local fits=p.x>label/2+3 and p.x+label/2+3<mw and cy>15 and cy<mh-15
                for j,q in pins do
                    local reach=if j==current and battle.boss then q.size*.8 else q.size*.5
                    if j~=i and math.abs(q.x-p.x)<(label+q.size)/2+7 and math.abs(q.y-cy)<reach+18 then
                        fits=false
                        break
                    end
                end
                for _,other in labels do
                    if math.abs(other.x-p.x)<(label+other.w)/2+5 and math.abs(other.y-cy)<30 then fits=false break end
                end
                if fits and not (side==-1 and i==current and battle.boss) then
                    p.label=label
                    p.captionY=cy-p.y+p.size/2-12.5
                    table.insert(labels,{x=p.x,y=cy,w=label})
                    break
                end
            end
        end
        for i,region in Stage.regions do
            for _,neighbor in region.neighbors do
                if neighbor>i then
                    view.road(map,pins[i],pins[neighbor],regionalRegionCleared(s,region)==5,if i%2==0 then 1 else -1,true,i==current)
                end
            end
        end
        local nodes={}
        for i,region in Stage.regions do
            local d=regionalCurrentBattle(s,region)
            nodes[i]=view.pin(map,pins[i],d,regionalRegionOpen(s,region),regionalRegionCleared(s,region)==5,i==current,true,
                function() self:openRegional(i) end,function() inspect(d) end)
        end
        view.focus(scroll,pins,nodes,current)
    end

    function Menu:campaign()
        local s=self.ctx.state
        local current=recommendedRegion(s)
        local w=self.w-2*self.pad
        local short=self.h<460
        local overview=short and not self.portrait
        local phone=not overview and self.w<780
        local y=self:head("CAMPAIGN · WORLD MAP",cleared(s).." / "..#regions.." regions cleared · "..(if phone then "Swipe the map" else "Choose a numbered region"))
        if overview then
            local pr=s.progress
            local summary="LEVEL "..s.level.." / "..maxLevel
            if pr then summary..="  ·  XP "..(pr.xpIntoStep or 0).."/"..(pr.xpStepSize or 100) end
            if pr and pr.nextHero and not own(s,pr.nextHero.code) then summary..="  ·  NEXT HERO AT LEVEL "..pr.nextHero.level end
            local compactProgress=border(rect(self.root,"CampaignProgress",self.pad,y,w,26,navy,.08),gold,4)
            text(compactProgress,"Level",summary,4,1,w-8,24,13,paper,Enum.TextXAlignment.Center,true)
            y+=29
        elseif not phone and w>=1230 and not short then
            local progressW=w-936
            campaignProgress(self,self.root,self.pad+936,6,progressW,76)
            y=89
        else
            local progressH=if phone or short then 76 else 84
            campaignProgress(self,self.root,self.pad,y,math.min(w,850),progressH)
            y+=progressH+7
        end
        local viewport=math.max(1,self.h-y-(if overview then 54 else 85))
        local zoomed=overview and self.params.zoom==true
        local mapW=if phone then math.max(900,w*2.2) elseif zoomed then math.max(900,w*1.4) else math.min(w,viewport*16/9)
        local mapH=mapW*9/16
        local sc=self:scroll("CampaignWorld",self.pad,y,w,viewport,mapH)
        sc.CanvasSize=UDim2.fromOffset(math.max(w,mapW),mapH)
        sc.ScrollingDirection=Enum.ScrollingDirection.XY
        local mapX=math.max(0,(w-mapW)/2)
        local map=rect(sc,"OriginalWorldMap",mapX,0,mapW,mapH,navy,1)
        Art.image(map,"campaign-world-final",true)
        local centers={}
        for i,region in regions do centers[i]={cx=region.worldX*mapW,cy=region.worldY*mapH} end
        -- Link actual progression in world-image space without changing the
        -- poster's geographic art. Only cleared/next links are emphasized.
        for i=1,#regions-1 do
            local a,b=centers[i],centers[i+1]
            local done=regionCleared(s,regions[i])==#regions[i].battles
            local nextLink=i+1==current
            local link=Ornament.link(map,a,b,if done then gold elseif nextLink then rgb(224,164,66) else rgb(104,91,68))
            link.Size=UDim2.fromOffset(link.Size.X.Offset,if done or nextLink then 5 else 3)
            link.BackgroundTransparency=if done or nextLink then .12 else .48
        end
        local pulse={}
        for i,region in regions do
            local battle=regionBattle(s,region)
            local done=regionCleared(s,region)==#region.battles
            local open=regionOpen(s,region)
            local here=i==current and not done
            local point=centers[i]
            local sz=if overview and not zoomed then (if here then 34 else 24) elseif here then 44 elseif battle.boss then 42 else 38
            local bw=if here then 94 else 48
            local b=U.rect(U.make("TextButton",map,"Region"..i,{Text="",AutoButtonColor=false,BackgroundTransparency=1,
                BorderSizePixel=0,Selectable=open,Interactable=open}),point.cx-bw/2,point.cy-(if overview and not here then 24 else sz/2),bw,math.max(48,sz+(if here then 21 else 0)))
            local marker=rect(b,"RegionRing",(bw-sz)/2,if overview and not here then (48-sz)/2 else 0,sz,sz,navy,1)
            local art=if done then "r3-campaign-node-cleared-256" elseif not open then "r3-campaign-node-locked-256" elseif battle.boss then "r3-campaign-node-boss-256" else "r2-campaign-node-ready-recut-256"
            Art.image(marker,art,true)
            local glow=U.make("UIStroke",marker,"RegionGlow",{Color=if here or done then gold else muted,Thickness=if here then 3 else 1,
                Transparency=if here then .08 elseif done then .28 else .62})
            U.round(marker,sz)
            if here then table.insert(pulse,glow) end
            local numberSize=math.floor(sz*.64)
            local number=rect(marker,"RegionNumberDisc",(sz-numberSize)/2,(sz-numberSize)/2,numberSize,numberSize,navy,.08)
            U.round(number,numberSize)
            U.make("UIStroke",number,"NumberEdge",{Color=if done or here then gold else muted,Thickness=1,Transparency=if open then .2 else .5})
            text(number,"RegionNumber",string.format("%02d",i),1,0,numberSize-2,numberSize,if overview and not zoomed then 11 else 15,if open then paper else muted,Enum.TextXAlignment.Center,true)
            if here and (not overview or zoomed) then
                local cap=rect(b,"RegionLabel",0,sz+1,bw,20,navy,.06)
                U.round(cap,4)
                text(cap,"RegionTitle",region.title,2,0,bw-4,20,12,gold,Enum.TextXAlignment.Center,true)
            end
            if open then b.Activated:Connect(function() U.playUI("ui-confirm.wav") self:openRegion(i) end) end
        end
        if #pulse>0 then
            local elapsed=0
            self.clock=Run.Heartbeat:Connect(function(dt)
                elapsed+=dt
                local alpha=(math.sin(elapsed*3)+1)/2
                for _,glow in pulse do glow.Transparency=.08+alpha*.35 glow.Thickness=3+alpha*2 end
            end)
        end
        if not self.scrollMemory then
            sc.CanvasPosition=Vector2.new(math.clamp(mapX+centers[current].cx-w*.5,0,math.max(0,mapW-w)),
                math.clamp(centers[current].cy-viewport*.45,0,math.max(0,mapH-viewport)))
        end
        local buttonW=if overview then math.min(w*.50,450) else math.min(w,493)
        local currentBattle=regionBattle(s,regions[current])
        local sideW=math.floor((w-mapW)/2)-9
        if overview and not zoomed and sideW>=104 and viewport>=120 then
            local preview=frameArt(rect(self.root,"WorldCurrentPreview",self.pad,y,sideW,viewport,navy),"frame-modal-panel-small",false,false)
            text(preview,"PreviewHeading","CURRENT BATTLE",12,15,sideW-24,20,13,gold,Enum.TextXAlignment.Center,true)
            local previewH=math.max(35,math.min((sideW-24)*9/16,viewport-76))
            Art.image(rect(preview,"PreviewArt",12,37,sideW-24,previewH,navy),currentBattle.art,true)
            text(preview,"PreviewName",currentBattle.terrain,12,39+previewH,sideW-24,math.min(27,viewport-46-previewH),if sideW>140 then 14 else 12,paper,Enum.TextXAlignment.Center,true)
            local legend=frameArt(rect(self.root,"WorldLegend",self.w-self.pad-sideW,y,sideW,viewport,navy),"frame-modal-panel-small",false,false)
            text(legend,"LegendHeading","WORLD PROGRESS",12,15,sideW-24,20,13,gold,Enum.TextXAlignment.Center,true)
            text(legend,"LegendCount",cleared(s).." / "..#regions.." CLEARED",12,35,sideW-24,21,if sideW>140 then 16 else 13,paper,Enum.TextXAlignment.Center,true)
            local rows={{"r3-campaign-node-cleared-256","CLEARED"},{"r2-campaign-node-ready-recut-256","READY"},{"r3-campaign-node-locked-256","LOCKED"}}
            for j,row in rows do
                local rowH=math.max(17,math.min(26,(viewport-66)/3))
                local ry=57+(j-1)*rowH
                Art.image(rect(legend,"LegendIcon"..j,12,ry,math.min(20,rowH),math.min(20,rowH),navy,1),row[1],true)
                text(legend,"LegendLabel"..j,row[2],36,ry,sideW-48,rowH,12,paper,nil,true)
            end
        end
        local labelX=self.pad
        local labelW=w
        if overview then
            button(self,self.root,"MapZoom",if zoomed then "OVERVIEW" else "ZOOM MAP",self.pad,self.h-53,104,48,function()
                self.params.zoom=not zoomed
                self.scrolling=nil
                self.scrollMemory=nil
                self:draw()
            end)
            labelX+=110
            labelW=w-buttonW-118
        end
        text(self.root,"CurrentBattleLabel",if overview then currentBattle.terrain else "Current legacy battle: "..currentBattle.terrain,labelX,if overview then self.h-53 else self.h-78,labelW,if overview then 48 else 20,13,paper,Enum.TextXAlignment.Center,true)
        button(self,self.root,"ContinueRegion",if cleared(s)==#regions then "REPLAY · "..regions[current].title:upper() else "CONTINUE · "..regions[current].title:upper(),if overview then self.w-self.pad-buttonW else (self.w-buttonW)/2,self.h-53,buttonW,48,
            regionOpen(s,regions[current]) and function() self:openRegion(current) end or nil,true)
    end
    function Menu:region()
        local s=self.ctx.state
        local region=regions[self.params.id]
        if not regionOpen(s,region) then self:go("campaign",{},true) return end
        local selected=regionBattle(s,region)
        local count=#region.battles
        local y=self:head("CAMPAIGN · "..region.title:upper(),regionCleared(s,region).." / "..count.." current legacy battles cleared · World "..cleared(s).." / "..#regions)
        local w=self.w-2*self.pad
        local mobile=self.w<820
        local short=self.h<460 and not self.portrait
        local stacked=mobile and not (short and w>=500)
        if short then
            local pr=s.progress
            local summary="LEVEL "..s.level.." / "..maxLevel
            if pr then summary..="  ·  XP "..(pr.xpIntoStep or 0).."/"..(pr.xpStepSize or 100) end
            if pr and pr.nextHero and not own(s,pr.nextHero.code) then summary..="  ·  NEXT HERO AT LEVEL "..pr.nextHero.level end
            local strip=border(rect(self.root,"CampaignProgress",self.pad,y,w,26,navy,.08),gold,4)
            text(strip,"Level",summary,4,1,w-8,24,13,paper,Enum.TextXAlignment.Center,true)
            y+=28
        else
            local progressH=if mobile then 76 else 85
            campaignProgress(self,self.root,self.pad,y,math.min(w,850),progressH)
            y+=progressH+7
        end
        local viewport=math.max(1,self.h-y-5)
        local gap=10
        local cw=math.min(w-6,if mobile then 530 else 850)
        local stageH=if short then math.max(168,math.min(220,viewport-4)) elseif mobile then 290 else math.min(355,math.max(255,viewport-8))
        local canvas=stageH*count+gap*(count-1)+8
        local sc=self:scroll("RegionBattleRoute",self.pad,y,w,viewport,canvas)
        local start=(w-cw)/2
        for i,battle in region.battles do
            local id=(battle.tier-1)*#C.maps[2]+battle.stage
            local ready=C.ready(s,2,battle.tier,battle.stage)
            local done=battleDone(s,battle)
            local yy=(i-1)*(stageH+gap)
            local card=frameArt(rect(sc,"ExistingBattle"..id,start,yy,cw,stageH,navy),"frame-modal-panel",not ready,true)
            local photoW=if stacked then cw-16 else math.floor(cw*.55)
            local photoH=if stacked then stageH-168 else stageH-16
            local photo=rect(card,"BattleArt",8,8,photoW,photoH,navy)
            Art.image(photo,battle.art)
            local medal=rect(photo,"BattleBadge",6,6,52,52,navy,1)
            Art.image(medal,if done then "r3-campaign-node-cleared-256" elseif not ready then "r3-campaign-node-locked-256" elseif battle.boss then "r3-campaign-node-boss-256" else "r2-campaign-node-ready-recut-256",true)
            if battle.boss then icon(photo,"icon-trophy",35,photoW-41,8) end
            local sx=if stacked then 8 else photoW+20
            local sy=if stacked then photoH+10 elseif short then 4 else 12
            local sw=if stacked then cw-16 else cw-sx-10
            text(card,"StageNumber",string.format("BATTLE %02d%s",id,battle.boss and " · BOSS" or ""),sx,sy,sw,20,15,gold,nil,true)
            text(card,"StageName",battle.terrain,sx,sy+20,sw,33,if stacked then 21 else 27,paper,nil,true).Font=Enum.Font.Garamond
            local rivalY=sy+(if short then 46 else 55)
            local size=if short then math.max(28,math.min(58,stageH-150)) elseif stacked then 42 else math.min(116,stageH-159)
            local mount=rect(card,"RivalLead",sx,rivalY,size,size,navy,1)
            if own(s,battle.rival) then Art.image(mount,Art.key(battle.rival),true) else silhouette(mount,battle.rival) end
            text(card,"RivalTitle",if own(s,battle.rival) then C.names[battle.rival] else "Unrevealed rival",sx+size+6,rivalY,sw-size-6,if stacked then 19 else 29,if stacked then 12 else 17,paper,nil,true)
            text(card,"RivalStatus",if done then "CLEARED · Eligible replays may earn XP." elseif ready then "READY · First-clear progress" else "LOCKED",sx+size+6,rivalY+(if stacked or short then 20 else 31),sw-size-6,if stacked or short then 23 else 46,12,if done then green else gold)
            local fightW=if stacked then cw-16 else sw
            button(self,card,"Battle"..id,if done then "REPLAY BATTLE" elseif ready then "SELECT TEAM" else "LOCKED",if stacked then 8 else sx,stageH-51,fightW,48,
                ready and function() self:choose("campaign",battle.tier,battle.stage) end or nil,true)
        end
    end

    function Menu:maps()
        -- Training ends before the regional campaign IDs.
        local limit=math.min(Stage.trainingCount or #mapKeys,#mapKeys)
        local count=6
        local total=math.ceil(limit/count)
        local page=math.clamp(math.floor(tonumber(self.params.page) or 1),1,total)
        local first=(page-1)*count+1
        local last=math.min(limit,first+count-1)
        local selected=tonumber(self.params.selected) or first
        if selected<first or selected>last or not Stage.names[selected] then selected=first end
        self.params.page,self.params.selected=page,selected
        local gui=game:GetService("GuiService")
        local center=Enum.TextXAlignment.Center
        local bright=rgb(255,214,126)
        local w=self.w-2*self.pad
        local gap=if w>=900 then 12 else 7
        local top=self:head("TRAINING STAGES",limit.." arenas  ·  One hero  ·  No XP")+math.floor(gap/2)
        local actionH=if self.h>=590 and w>=650 then 60 else 48
        local room=self.h-top-actionH-gap-6
        local stacked=self.portrait or (w<480 and room>=230) or self.h>self.w*.91
        local compact=room<285 or w<670
        local over=(not stacked and room<228) or (stacked and room<195)
        local cap=if over then 46 elseif compact then 56 else 84
        local pw=if stacked then math.min(w,math.max(100,math.floor((room-(if over then 0 else cap)-83)*16/9)+10))
            else math.min(math.floor(w*.65),math.floor((room-10-(if over then 0 else cap))*16/9)+10)
        local artH=(pw-10)*9/16
        local extra=if stacked or over then 0 else math.max(0,room-artH-cap-10)
        local coach=extra>=66 and pw>=430
        cap+=math.min(extra,if coach then 116 else 55)
        local ph=artH+10+(if over then 0 else cap)
        local px=self.pad+(if stacked then (w-pw)/2 else 0)
        local gx=if stacked then self.pad else self.pad+pw+gap
        local gy=if stacked then top+ph+gap else top
        local gridW=if stacked then w else w-pw-gap
        local available=if stacked then room-ph-gap else room
        local cols=if stacked then (if w>=540 or (w>=300 and available<225) then 3 else 2)
            elseif gridW>available*1.25 then 3 else 2
        local rows=math.ceil(count/cols)
        local tw=(gridW-6-(cols-1)*gap)/cols
        local th=math.clamp((available-5-(rows-1)*gap)/rows,math.max(58,tw*.35+22),math.max(62,tw*.8+66))
        local gridH=rows*th+(rows-1)*gap+5
        local view=math.min(available,gridH)
        local footer=math.max(top+ph,gy+view)+gap

        -- Brief practice prompts follow the original mechanics in RingStage.cue and RingMotion.
        local drills={
            "Jump from the cargo toward a deck and save your recovery for the gap.",
            "Wait for the bridge to lift, then practice clearing the opening.",
            "Drop below a high ledge and practice getting back onto it.",
            "Cross the middle when a moving deck lines up with the arch.",
            "Aim for where the next platform will be when you land.",
            "Leave the clock hand before it fades. Land on a side deck.",
            "Try riding a mushroom launch, then steering back to a platform.",
            "Strike the glowing brake to keep the middle car up.",
            "Jump over the ice ball, then hit its core on the next pass.",
            "Jump near the hook as you fall. Jump again to let go.",
            "Reach an upper drain wheel and strike it when the lamps warn you.",
            "Make a path with a gold ring and get back to stone before the ink fades.",
            "Move toward the gem to balance the blade, then try shifting its tilt.",
            "Land on a moving cabin after the wheel changes direction.",
            "Jump next to your crystal and plan a landing on the opposite side.",
            "Ride the tail flick and steer toward the titan’s back.",
            "Strike a turquoise pivot and use the flipper to launch yourself.",
        }
        local preview=rect(self.root,"SelectedStage",px,top,pw,ph,panel,.03)
        Ornament.frame(preview,gold,false,true)
        local picture=rect(preview,"StagePreviewImage",5,5,pw-10,artH,navy,1)
        local lineY=ph-cap-5
        local info=rect(preview,"StageInfo",5,lineY,pw-10,cap,navy,if over then .12 else 1)
        rect(info,"GoldRule",0,0,pw-10,2,gold)
        local leadH=if coach then math.floor(cap*.57) else cap
        local badge=if pw<310 then 0 else math.clamp(math.floor(leadH*.62),32,60)
        local tx=if badge>0 then badge+25 else 7
        local number
        if badge>0 then
            local plate=border(rect(info,"StageNumber",12,(leadH-badge)/2,badge,badge,panel),gold,6)
            number=text(plate,"Number","",0,0,badge,badge,math.floor(badge*.54),bright,center,true)
        end
        local nameH=math.floor(leadH*.49)
        local title=text(info,"StageName","",tx,3,pw-tx-19,nameH,math.clamp(nameH-1,18,36),bright,nil,true)
        title.Font=Enum.Font.GothamBlack
        local cue=text(info,"Mechanism","",tx,nameH+3,pw-tx-19,leadH-nameH-5,if compact then 14 else 18,paper)
        local tip
        if coach then
            rect(info,"TipRule",13,leadH,pw-36,1,gold,.58)
            local size=math.min(42,cap-leadH-10)
            icon(info,"icon-target",size,12+(badge-size)/2,leadH+(cap-leadH-size)/2)
            text(info,"PracticeLabel","TRY THIS",tx,leadH+3,pw-tx-19,19,13,gold,nil,true)
            tip=text(info,"Practice","",tx,leadH+22,pw-tx-19,cap-leadH-24,16,paper)
        end
        local image
        local function reportLoaded()
            picture:SetAttribute("StageLoaded",image.IsLoaded==true or image:GetAttribute("LocalImage")==true)
        end
        local function paint(id)
            local key=mapKeys[id]
            local asset=Art.id(key)
            picture:SetAttribute("StageAsset",asset or "Local fallback")
            if image and asset and image:GetAttribute("NetworkImage") and not image:GetAttribute("LocalImage") then
                image.Name=key
                image.Image=asset
            else
                if image then image:Destroy() end
                image=Art.image(picture,key)
                image.ScaleType=Enum.ScaleType.Crop
                image:GetPropertyChangedSignal("IsLoaded"):Connect(reportLoaded)
            end
            reportLoaded()
            if asset and not image.IsLoaded then
                task.delay(3,function()
                    if picture.Parent and image.Name==key and not image.IsLoaded then Art.ensureLocal(image) reportLoaded() end
                end)
            end
            title.Text=Stage.names[id]
            cue.Text=Stage.cue(id,0,{})
            if number then number.Text=string.format("%02d",id) end
            if tip then tip.Text=drills[id] end
        end
        local sc=self:scroll("Stages",gx,gy,gridW,view,gridH)
        sc.ScrollBarThickness=if gridH>view then 4 else 0
        sc.ScrollBarImageColor3=gold
        local tiles={}
        local function highlight(id,on)
            local item=tiles[id]
            if not item then return end
            item.tile.BackgroundColor3=if on then gold else panel
            item.rim.Color=if on then paper else muted
            item.rim.Thickness=if on then 2 else 1
            item.rim.Transparency=if on then .04 else .5
            item.name.TextColor3=if on then navy else paper
            if item.note then item.note.TextColor3=if on then panel else muted end
            item.check.Visible=on
        end
        local function alive()
            return not self.dead and self.lobby and not self.pending and self.page=="maps" and preview.Parent==self.root
        end
        local function choose(id)
            if not alive() or id<1 or id>limit then return end
            if not tiles[id] then
                self.params.page=math.ceil(id/count)
                self.params.selected=id
                self:draw()
                return
            end
            if id~=selected or not image then
                highlight(selected,false)
                selected=id
                self.params.selected=id
                highlight(id,true)
                paint(id)
            end
            local active=tiles[id].tile
            local at=active.Position.Y.Offset
            local offset=math.clamp(sc.CanvasPosition.Y,0,math.max(0,gridH-view))
            if at+th+2>offset+view then offset=at+th+2-view end
            sc.CanvasPosition=Vector2.new(0,math.max(0,math.min(offset,at-2)))
            if Input.PreferredInput==Enum.PreferredInput.Gamepad then gui.SelectedObject=active end
        end
        for id=first,last do
            local index=id-first
            local row=math.floor(index/cols)
            local inRow=math.min(cols,last-first+1-row*cols)
            local bw=(gridW-6-(inRow-1)*gap)/inRow
            local x=2+(index%cols)*(bw+gap)
            local yy=2+row*(th+gap)
            local tile=U.rect(U.make("TextButton",sc,"Stage"..id,{Text="",AutoButtonColor=true,
                BackgroundColor3=panel,BorderSizePixel=0,Selectable=true,Interactable=true}),x,yy,bw,th)
            U.round(tile,6)
            local rim=U.line(tile,muted,1,.5)
            local side=inRow==1
            local noteH=if side then math.floor(th*.52) elseif th>bw*.77+30 and bw>=140 then 36 else 0
            local tag=if side then th elseif th<90 then 23 elseif th<135 then 29 else 36
            local aw=if side then math.floor(bw*.51) else bw-6
            local ah=if side then th-6 else th-tag-3-noteH
            local art=rect(tile,"StageImage",3,3,aw,ah,navy,1)
            Art.image(art,mapKeys[id]).ScaleType=Enum.ScaleType.Crop
            local mark=border(rect(art,"Selected",3,3,22,22,navy,.06),gold,5)
            icon(mark,"icon-check",20,1,1)
            mark.Visible=false
            local nameX=if side then aw+8 else 4
            local nw=bw-nameX-4
            local nameY=if side then 1 else th-tag-noteH
            local caption=if nw<155 then Stage.names[id] else string.format("%02d · %s",id,Stage.names[id])
            local name=text(tile,"MapName",caption,nameX,nameY,nw,tag-(if side then noteH+1 else 1),if nw>=170 then 17 else 14,paper,center,true)
            local note
            if noteH>0 then
                local hint=Stage.cue(id,0,{})
                note=text(tile,"MapCue",hint,nameX+3,th-noteH,nw-6,noteH-3,13,muted,center)
            end
            tiles[id]={tile=tile,rim=rim,name=name,note=note,check=mark}
            tile.Activated:Connect(function()
                if not alive() then return end
                U.playUI("ui-click.wav")
                choose(id)
            end)
        end
        choose(selected)
        local navW=if stacked then math.clamp(w*.46,125,286) else math.min(gridW,330)
        local navX=if stacked then self.pad else gx+(gridW-navW)/2
        local side=math.clamp((navW-44)/2,48,114)
        local navY=footer+(actionH-48)/2
        button(self,self.root,"Previous",if side<76 then "‹" else "‹ PREV",navX,navY,side,48,page>1 and function() choose(first-count) end or nil)
        text(self.root,"Page",page.." / "..total,navX+side,navY,navW-side*2,48,16,paper,center,true)
        button(self,self.root,"Next",if side<76 then "›" else "NEXT ›",navX+navW-side,navY,side,48,page<total and function() choose(first+count) end or nil)
        local selectW=if stacked then w-navW-gap else math.min(pw,math.max(270,pw*.58),410)
        local selectX=if stacked then self.pad+navW+gap else px+(pw-selectW)/2
        local function confirm()
            if alive() then self:training(selected) end
        end
        local action=button(self,self.root,"SelectStage",if selectW<140 then "SELECT" else "SELECT STAGE",selectX,footer,selectW,actionH,confirm,true)
        local label=action:FindFirstChild("Title")
        if label then label.Font=Enum.Font.GothamBlack end
        local keys=Input.InputBegan:Connect(function(key,used)
            if used or not alive() or Input:GetFocusedTextBox() or gui.MenuIsOpen or self.movesOverlay then return end
            local k=key.KeyCode
            if k==Enum.KeyCode.Return then U.playUI("ui-confirm.wav") confirm() return end
            local delta=if k==Enum.KeyCode.Left then -1 elseif k==Enum.KeyCode.Right then 1
                elseif k==Enum.KeyCode.Up then -cols elseif k==Enum.KeyCode.Down then cols else 0
            if delta~=0 and selected+delta>=1 and selected+delta<=limit then
                U.playUI("ui-click.wav")
                choose(selected+delta)
            end
        end)
        preview.Destroying:Once(function() keys:Disconnect() end)
    end
    function Menu:pages(page,total,y)
        local w=self.w
        button(self,self.root,"Previous","‹ PREV",self.pad,y,83,48,page>1 and function() self.params.page=page-1 self:draw() end or nil)
        text(self.root,"Page",page.." / "..total,100,y,w-200,48,14,muted,Enum.TextXAlignment.Center)
        button(self,self.root,"Next","NEXT ›",w-self.pad-83,y,83,48,page<total and function() self.params.page=page+1 self:draw() end or nil)
    end
    function Menu:selectCompact(w,h)
        -- Short landscape keeps both squads and the selector side by side.
        local left=math.floor(w*.42)
        return left,math.max(h,308),if w-left>=324 then 4 else 3,2
    end
    function Menu:selectPortrait(w,count)
        -- The team is a vertical stack above the roster. Actions stay fixed.
        local cols=if w>=440 then 4 elseif w>=252 then 3 else 2
        local teamH=if count==1 then math.clamp(math.floor(w*.78),268,450) else 58+count*math.clamp(math.floor(w*.31),104,168)
        return w,teamH,cols,if cols==4 then 3 else 2
    end
    function Menu:select()
        local s,p=self.ctx.state,self.params
        local kind=p.kind
        local practice=kind=="training"
        local count=if practice then 1 else 3
        if practice then
            if not self.team or not own(s,self.team[1],kind) then self.team={teamFor(s,kind)[1]} end
        elseif not self.team or not valid(s,self.team,kind) then self.team=teamFor(s,kind) end
        self.slot=math.clamp(self.slot or 1,1,count)
        if not self.selected or not table.find(self.team,self.selected) then self.selected=self.team[self.slot] or self.team[1] end
        local selected=self.selected
        local center=Enum.TextXAlignment.Center
        local white=rgb(255,249,223)
        local bright=rgb(255,211,106)
        local colors={rgb(186,44,32),rgb(28,106,208),rgb(135,54,204)}
        local node=p.regionalNode and Stage.regionalNode(p.regionalNode)
        local enemy=kind=="campaign" and (if node then node.rivals else rivals(p.tier,p.stage))
        local subtitle=if node then node.region.." · "..node.name elseif practice then Stage.names[p.stage].." · NO XP"
            elseif enemy then "Legacy · "..C.battleName(2,p.stage) else "SMASH PvP · Three distinct heroes"
        local stack=self.portrait or self.w<550
        local compact=not stack and (self.h<505 or self.w<720)
        local footH=math.clamp(math.floor(self.h*.128),56,110)
        local area=self.w-2*self.pad
        local w=area-6
        local viewport=self.h-footH-6
        local gap=if compact then 6 else math.clamp(math.floor(w*.009),8,16)
        local left,h,cols,rows
        if stack then left,h,cols,rows=self:selectPortrait(w,count)
        elseif compact then left,h,cols,rows=self:selectCompact(w,viewport)
        else
            left,h=math.floor(w*.39),math.max(420,viewport)
            cols,rows=4,3
        end
        local gx=if stack then 0 else left+gap
        local right=w-gx
        local banner=if compact then 32 elseif stack then 40 else math.clamp(math.floor(h*.174),74,166)
        local headerH=if compact then 35 elseif stack then 44 else math.clamp(math.floor(h*.112),53,84)
        local rivalH=if enemy then (if stack then 91 elseif compact then 63 else banner) else (if stack or compact then 0 else banner)
        local gridY=if stack then h+gap else 0
        local gridH=if stack then rivalH+58+rows*math.clamp(right/cols*.91,80,164) else h
        local sc=self:scroll("HeroSelect",self.pad,3,area,viewport,gridY+gridH)
        local function heading(parent,name,str,x,y,bw,bh,pt,color,align)
            local label=text(parent,name,str,x,y,bw,bh,pt,color or white,align or center,true)
            label.Font=Enum.Font.GothamBlack
            label.TextStrokeColor3=navy
            label.TextStrokeTransparency=.35
            return label
        end
        local function redraw(focus)
            self:draw()
            if Input.PreferredInput==Enum.PreferredInput.Gamepad and self.root then
                local target=self.root:FindFirstChild(focus,true)
                if not target or not target.Selectable then target=self.root:FindFirstChild("Slot"..self.slot,true) end
                if target then game:GetService("GuiService").SelectedObject=target end
            end
        end
        -- Metallic trim and small corner inlays stay in screen pixels, even on short cards.
        local function trim(host,bw,bh,locked,active)
            local edge=if locked then rgb(94,115,150) elseif active then bright else gold
            local glint=if locked then rgb(142,160,192) else white
            local bevel=rect(host,"Inlay",3,3,bw-6,bh-6,navy,1)
            bevel.ZIndex=3
            bevel.Active=false
            U.round(bevel,5)
            local stroke=U.line(bevel,edge,if active then 1.8 else 1,if locked then .43 else .16)
            U.grad(stroke,white,rgb(134,112,96),70)
            local size=math.clamp(math.min(bw,bh)*.079,5,13)
            for i,anchor in {{0,0},{1,0},{0,1},{1,1}} do
                local ax,ay=anchor[1],anchor[2]
                local x=if ax==0 then size*.5 else bw-6-size*.5
                local y=if ay==0 then size*.5 else bh-6-size*.5
                local cap=rect(bevel,"Facet"..i,x-size*.725,y-1,size*1.45,if active then 3 else 2,glint)
                cap.Rotation=if ax==ay then -45 else 45
                U.grad(cap,white,edge,0)
            end
        end
        local function tile(parent,name,x,y,bw,bh,accent,active,callback)
            local b=U.rect(U.make("TextButton",parent,name,{Text="",AutoButtonColor=false,BorderSizePixel=0,
                BackgroundColor3=rgb(255,255,255),Selectable=callback~=nil,Interactable=callback~=nil}),x,y,bw,bh)
            U.round(b,7)
            U.grad(b,if active then rgb(65,43,24) elseif callback then rgb(26,49,87) else rgb(31,50,81),navy,72)
            local rim=U.line(b,if active then bright else accent,if active then 3 else 1.7,if active then 0 else .12)
            U.grad(rim,white,if callback then rgb(186,146,94) else rgb(140,156,178),70)
            trim(b,bw,bh,callback==nil,active)
            if callback then b.Activated:Connect(function()
                if self.dead or not self.lobby or self.pending then return end
                U.playUI("ui-click.wav")
                callback()
            end) end
            return b
        end
        local function face(parent,name,code,x,y,bw,bh,unlocked,tint)
            -- Fit the complete 384-square asset. Decorative gutters absorb any
            -- extra width instead of cutting through the top of a helmet.
            local f=rect(parent,name,x,y,bw,bh,rgb(255,255,255))
            U.grad(f,tint or rgb(29,53,92),navy,67)
            local d=math.min(bw,bh)
            local window=rect(f,"PortraitWindow",(bw-d)/2,(bh-d)/2,d,d,navy,1)
            if unlocked then Art.image(window,Art.key(code),true) else silhouette(window,code) end
            if bw-d>8 then
                for _,u in {0,1} do
                    local rail=rect(f,"SideInlay",(bw-d)/2+d*u-1,0,2,bh,if unlocked then gold else muted,.32)
                    U.grad(rail,white,navy,90)
                end
            end
            return f
        end
        local function ribbon(parent,name,str,x,y,bw,bh,tint,pt,quiet)
            local band=rect(parent,name,x,y,bw,bh,rgb(255,255,255),.035)
            U.grad(band,tint,navy,66)
            local edge=if quiet then rgb(108,126,160) else gold
            U.round(band,4)
            U.line(band,edge,1.15,.10)
            local inset=if bw>98 then 9 else 3
            heading(band,"Label",str,inset,1,bw-2*inset,bh-2,pt,if quiet then muted else white)
            if bw>98 then
                for _,xx in {5,bw-9} do
                    local pin=rect(band,"Stud",xx,(bh-4)/2,4,4,edge)
                    pin.Rotation=45
                end
            end
            return band
        end
        -- Read the exact movement profiles used for cooldowns-only Smash.
        if not self.selectionStats then
            local engine=require(Ring.RingEngine)(Stage,Kits)
            local maxima={0,0,0}
            local stats={}
            for _,code in C.order do
                local k=Kits.get(code)
                local motion=engine.movementProfile({code=code,cooldownsOnly=true})
                local values={k.basic.pct,motion.speed,motion.mass}
                for j,v in values do maxima[j]=math.max(maxima[j],v) end
                stats[code]={values=values,role=engine.movementRoles[code]}
            end
            self.selectionStats={stats=stats,maxima=maxima}
        end
        local cache=self.selectionStats
        if not compact and not stack then
            local logo=rect(sc,"Brand",left*.075,0,left*.85,banner-4,navy,1)
            Art.image(logo,if Art.id("home-logo-stacked") then "home-logo-stacked" else "home-logo",true)
        else
            heading(sc,"Stage",subtitle,4,0,left-8,banner-3,15,gold)
        end
        local teamH=h-banner-4
        local info=frameArt(rect(sc,"TeamAndStats",3,banner,left-6,teamH,navy,.10),"frame-modal-panel",false,true)
        local title=if practice then "TRAINING HERO" else "YOUR TEAM"
        local teamTitleH=if headerH>=53 then headerH*.56 else headerH-8
        heading(info,"OwnTeam",title,12,4,left-30,teamTitleH,math.min(37,math.floor(headerH*.56)),bright)
        if headerH>=53 then
            local hint=if practice then "PRACTICE  ·  NO XP" else "SELECTED HEROES"
            text(info,"TeamSubtitle",hint,16,teamTitleH+3,left-38,headerH-teamTitleH-6,17,rgb(134,196,255),center,true)
        end
        local inset=if compact then 7 elseif stack then 10 else 15
        local tw=left-6-inset*2
        local variant=practice and selected=="Vesp"
        local slotH=(teamH-headerH-(count-1)*gap-inset-(if variant then 54 else 0))/count
        for i=1,count do
            local code=self.team[i]
            local tint=colors[i]
            local y=headerH+(i-1)*(slotH+gap)
            local card=tile(info,"Slot"..i,inset,y,tw,slotH,gold,i==self.slot,function()
                self.slot=i self.selected=self.team[i] redraw("Slot"..i)
            end)
            if not code then
                heading(card,"Missing","CHOOSE HERO",0,0,tw,slotH,18)
                continue
            end
            local large=practice and slotH>=294 and tw>=238
            local pw=if large then math.min(tw-12,slotH*.61) else math.min(tw*.394,slotH*1.04)
            local ph=if large then pw else slotH-10
            local px=if large then (tw-pw)/2 else 5
            local photo=face(card,"TeamPortrait",code,px,5,pw,ph,true,tint)
            local bh=math.clamp(math.floor(ph*.175),15,28)
            local rank=if practice then "TRAINING" elseif i==1 then "LEAD" else "RESERVE "..(i-1)
            local ribbonW=math.min(pw-4,if i==1 and not practice then 93 else 132)
            ribbon(photo,"SlotLabel",rank,2,1,ribbonW,bh,tint,math.min(17,bh-1))
            local x=if large then 13 else pw+12
            local ww=tw-x-11
            local y0=if large then ph+9 else 5
            local space=slotH-y0-5
            local stats=cache.stats[code]
            local nameH=space*(if space>=100 then .24 else .26)
            heading(card,"HeroName",string.upper(C.names[code]),x,y0,ww,nameH,math.min(30,math.floor(nameH)),white,Enum.TextXAlignment.Left)
            y0+=nameH
            if space>=100 then
                text(card,"Role",stats.role.." · "..role(code),x,y0,ww,space*.16,16,rgb(146,202,255),nil,true)
                y0+=space*.16
            end
            local row=(slotH-y0-5)/3
            for j,key in {"POWER","SPEED","WEIGHT"} do
                local val=stats.values[j]
                local valText=if j==1 then string.format("%.1f%%",val) else string.format("%.2f×",val)
                local yy=y0+(j-1)*row
                local glyph=if ww>=188 and row>=20 then math.min(23,row-2) else 0
                local gutter=if glyph>0 then glyph+4 else 0
                if glyph>0 then
                    icon(card,({"icon-swords","icon-bolt","icon-shield"})[j],glyph,x,yy+(row-glyph)/2)
                end
                local labelW=math.min(79,ww*.36)
                local valueW=math.min(58,ww*.31)
                local pt=math.clamp(math.floor(row*.61),10,16)
                text(card,key,key,x+gutter,yy,labelW,row,pt,paper,nil,true)
                text(card,key.."Value",valText,x+ww-valueW,yy,valueW,row,pt,white,Enum.TextXAlignment.Right,true)
                local barW=ww-labelW-valueW-gutter-6
                if barW>6 then
                    local barH=math.clamp(row*.38,4,11)
                    local track=rect(card,key.."Track",x+gutter+labelW+3,yy+(row-barH)/2,barW,barH,navy)
                    U.line(track,rgb(102,113,134),.8,.47)
                    local fill=rect(track,"Value",0,0,barW*val/cache.maxima[j],barH,rgb(255,255,255))
                    rect(fill,"Glint",0,0,barW,math.min(2,barH*.25),white,.55)
                    U.grad(fill,({rgb(221,46,28),rgb(20,91,231),rgb(219,122,20)})[j],
                        ({rgb(255,160,51),rgb(83,214,255),bright})[j],0)
                end
            end
        end
        if variant then
            button(self,info,"VesperVariant",if p.vesperVariant=="smash" then "SMASH EDITION" else "ORIGINAL VESPER",
                inset,teamH-inset-48,tw,48,function()
                    p.vesperVariant=if p.vesperVariant=="smash" then "original" else "smash" redraw("VesperVariant")
                end,true)
        end
        local grid=rect(sc,"Roster",gx,gridY,right,gridH,navy,1)
        if enemy then
            local top=math.clamp(math.floor(rivalH*.28),18,30)
            local hasStage=not compact and not stack
            local start=if hasStage then right*.37 else 2
            if hasStage then
                heading(grid,"Mode","CAMPAIGN",0,0,start-6,rivalH*.50,25,bright)
                text(grid,"Stage",subtitle,2,rivalH*.48,start-10,rivalH*.46,18,paper,center,true)
            end
            local rh=rivalH-top-8
            local rw=math.min((right-start-8)/#enemy,rh*1.44+gap)
            start+=(right-start-rw*#enemy)*.5
            local groupW=rw*#enemy
            local band=rect(grid,"RivalBanner",start,0,groupW,top,white,.17)
            U.grad(band,rgb(142,29,31),rgb(37,10,29),0)
            U.round(band,5)
            rect(band,"Rule",0,top-1,groupW,1,gold)
            if groupW>=186 then icon(band,"icon-swords",top,5,0) end
            heading(band,"RivalTeam","RIVAL TEAM",top,0,groupW-2*top,top,21,white)
            for i,code in enemy do
                local rwArt=math.min(rw-gap,rh*1.20)
                local rx=start+(i-.5)*rw-rwArt*.5
                local open=own(s,code)
                local mount=rect(grid,"Rival"..i,rx,top+4,rwArt,rh,rgb(255,255,255))
                U.grad(mount,rgb(93,23,57),navy,60)
                U.round(mount,7)
                U.line(mount,if i==1 then bright else red,1.6,.09)
                face(mount,"RivalPortrait",code,2,2,rwArt-4,rh-4,open,rgb(121,27,47))
                if not open then heading(mount,"Unknown","?",0,rh*.45,rwArt,rh*.51,23,bright)
                elseif rh>=60 then ribbon(mount,"RivalName",C.names[code],2,rh-19,rwArt-4,17,colors[1],13) end
            end
        elseif rivalH>0 then
            heading(grid,"Mode",if practice then "TRAINING" else "SMASH PvP",0,0,right,rivalH*.56,32,bright)
            text(grid,"Stage",subtitle,4,rivalH*.54,right-8,rivalH*.35,20,paper,center,true)
        end
        local order,locked={},{}
        for _,code in C.order do table.insert(if own(s,code,kind) then order else locked,code) end
        local unlockedCount=#order
        for _,code in locked do table.insert(order,code) end
        local perPage=rows*cols
        local total=math.ceil(#order/perPage)
        local page=math.clamp(p.page or 1,1,total)
        local emblem=if right>=512 then 34 else 0
        if emblem>0 then icon(grid,"icon-swords",emblem,3,rivalH+7) end
        local labelW=right-151
        heading(grid,"RosterHeading",if labelW>=164 then "HERO ROSTER" elseif labelW>=50 then "ROSTER" else "",4+emblem,rivalH,(if labelW>344 then labelW-148 else labelW-4)-emblem,48,30,bright,Enum.TextXAlignment.Left)
        if labelW>344 then
            text(grid,"Owned",unlockedCount.." / "..#order.." OWNED",labelW-139,rivalH,132,48,14,green,Enum.TextXAlignment.Right,true)
        end
        button(self,grid,"Prev","‹",right-146,rivalH,48,48,page>1 and function() p.page=page-1 redraw(if page==2 then "Next" else "Prev") end or nil)
        text(grid,"Page",page.."/"..total,right-98,rivalH,48,48,15,paper,center,true)
        button(self,grid,"Next","›",right-50,rivalH,48,48,page<total and function() p.page=page+1 redraw(if page==total-1 then "Prev" else "Next") end or nil)
        local start=rivalH+54
        local cellH=(gridH-start-4-gap*(rows-1))/rows
        local cw=math.min((right-10-gap*(cols-1))/cols,cellH*1.17)
        local ch=math.min(cellH,cw*1.27)
        local gapW=math.min(gap*1.65,(right-10-cols*cw)/(cols-1))
        local origin=(right-cols*cw-(cols-1)*gapW)/2
        start+=(cellH-ch)*rows*.5
        for i=1,perPage do
            local index=(page-1)*perPage+i
            local code=order[index]
            if not code then break end
            local unlocked=index<=unlockedCount
            local position=table.find(self.team,code)
            local x=origin+(i-1)%cols*(cw+gapW)
            local y=start+math.floor((i-1)/cols)*(ch+gap)
            local b=tile(grid,if unlocked then "Pick_"..code else "PickUnknown_"..index,x,y,cw,ch,
                if unlocked then gold else rgb(86,111,148),code==selected,unlocked and function()
                    if not own(self.ctx.state,code,kind) then return end
                    local old=table.find(self.team,code)
                    if old then self.team[old],self.team[self.slot]=self.team[self.slot],code else self.team[self.slot]=code end
                    self.selected=code
                    if count>1 then self.slot=self.slot%count+1 end
                    redraw("Pick_"..code)
                end or nil)
            local strip=math.clamp(ch*.195,17,32)
            local tint=if unlocked then colors[position or ((index-1)%3+1)] else rgb(19,33,58)
            face(b,"Face",code,5,5,cw-10,ch-10,unlocked,if unlocked then tint else nil)
            local pad=if cw>112 then 10 else 6
            ribbon(b,"Nameplate",if unlocked then string.upper(C.names[code]) else "LV. "..C.levels[code],
                pad,ch-strip-5,cw-2*pad,strip,tint,19,not unlocked)
            if position then
                local size=math.clamp(ch*.20,17,31)
                local mark=border(rect(b,"InTeam",cw-size-7,7,size,size,tint),bright,5)
                heading(mark,"Slot",tostring(position),0,0,size,size,18)
            elseif not unlocked then
                local size=math.min(42,ch*.32,cw*.38)
                icon(b,"icon-lock",size,(cw-size)/2,(ch-strip-size)*.71)
            end
        end
        local y=self.h-footH
        local backW=math.clamp(area*.20,48,136)
        local movesW=math.clamp(area*.25,52,196)
        local narrow=area<260
        local gapX=if narrow then 4 else gap
        local fw=math.min(area-backW-movesW-2*gapX,math.min(math.max(240,area*.43),math.floor((footH-4)*4.39)))
        local x=(self.w-backW-movesW-fw-gapX*2)/2
        button(self,self.root,"Back",if narrow then "‹" else "‹ BACK",x,y+(footH-48)/2,backW,48,function() self:back() end)
        button(self,self.root,"MoveList",if area<405 then "MOVES" else "MOVE LIST",x+backW+gapX,y+(footH-48)/2,movesW,48,
            selected and function() self:openMoves(selected) end or nil)
        local function ready(state)
            return if practice then own(state,self.team[1],kind) else valid(state,self.team,kind)
        end
        local fight=button(self,self.root,"Fight","FIGHT",x+backW+movesW+gapX*2,y+2,fw,footH-4,ready(s) and function()
            if not ready(self.ctx.state) then return end
            if practice then
                self.lastTraining={code=self.team[1],stage=p.stage}
                self:send("training",{mode=2,code=self.team[1],stage=p.stage,vesperVariant=if self.team[1]=="Vesp" then p.vesperVariant else nil})
            elseif kind=="campaign" then
                self.lastCampaign={tier=p.tier,stage=p.stage,team=table.clone(self.team)}
                if p.regionalNode then self:send("regional",{node=p.regionalNode,team=self.team}) else self:send("campaign",{mode=2,tier=p.tier,stage=p.stage,team=self.team}) end
            else self:send("queue",{mode=2,team=self.team}) end
        end or nil,true)
        local title=fight:FindFirstChild("Title")
        if title then
            title.Font=Enum.Font.GothamBlack
            title.TextStrokeColor3=navy
            title.TextStrokeTransparency=.14
            local limit=title:FindFirstChild("TextLimit")
            if limit then limit.MaxTextSize=math.floor(footH*.59) end
        end
    end
    function Menu:collection(shop)
        local s,p=self.ctx.state,self.params
        local entries,ownedCount=progression(s)
        local tokens=s.shop and s.shop.tokens or 0
        local tab=if shop then p.category or "packs" else p.filter or "all"
        local featured=shop and tab=="packs"
        local extras=shop and tab=="extras"
        local offers,other,shown={},{},{}
        local packArt={
            starter={"map-01-storm-raid","r2-gift-512",rgb(79,190,255)},
            light={"map-05-sunspire-grand-prix","r2-shield-512",rgb(255,222,148)},
            dark={"map-10-cutstring-theatre","r2-swords-512",rgb(193,128,255)},
            all={"home-background","r2-boss-crown",rgb(255,183,53)},
        }
        local hasCheckout=false
        for _,row in shopRows(s) do
            if row.available and not row.owned then hasCheckout=true end
            if packArt[row.key] then offers[row.key]=row
            elseif not row.key:match("^hero_") then table.insert(other,row) end
        end
        local packs={}
        for _,key in {"starter","light","dark","all"} do
            if offers[key] then table.insert(packs,offers[key]) end
        end
        for i,code in entries do
            local owned=own(s,code)
            if (shop and not owned) or (not shop and (tab=="all" or tab==(if owned then "owned" else "locked"))) then
                table.insert(shown,{code=code,index=i})
            end
        end

        local w=math.min(1640,self.w-2*self.pad)
        local x=(self.w-w)/2
        local wide=w>=760 or (self.h<450 and w>=594)
        local gap=if w>=1050 then 12 elseif w>=520 then 10 else 8
        local cols=if w>=700 or (wide and self.h<450) then 4 elseif w>=298 then 2 else 1
        local inner=w-6
        local top=if wide then 61 else 114
        local bannerH=if inner<425 then 67 else 54
        local heroTab=shop and not featured and not extras
        -- Budget complete rows before paginating. A short landscape screen gets
        -- one full row instead of a second row behind the navigation bar.
        local listSpace=self.h-top-55-6-(if heroTab then bannerH+gap else 0)
        local rows=if listSpace>=2*235+gap then 2 else 1
        local count=cols*rows
        local pages=if featured or extras then 1 else math.max(1,math.ceil(#shown/count))
        local view=self.h-top-(if pages>1 then 55 else 3)
        local hBudget=view-6-(if heroTab then bannerH+gap else 0)
        local rowBudget=math.floor((hBudget-(rows-1)*gap)/rows)
        local cw=(inner-gap*(cols-1))/cols
        if not featured and not extras then
            cw=math.min(cw,math.max(188,math.floor((rowBudget-106)*1.62)))
        end
        local leftEdge=(w-cols*cw-(cols-1)*gap)/2
        local center=Enum.TextXAlignment.Center
        local white=rgb(255,255,255)
        local sun=rgb(255,216,131)
        local steel=rgb(83,112,158)
        local function caption(host,name,value,left,top,width,height,size,color)
            return text(host,name,value,left,top,width,height,size,color or paper,center,true)
        end
        -- Native gradients keep short controls and long tabs on the same bevel.
        local function action(host,name,label,left,top,width,callback,lit)
            local enabled=callback~=nil
            local b=U.rect(U.button(host,name,"",function()
                if callback and self.lobby and not self.dead then callback() end
            end,lit),left,top,width,48)
            b.Interactable=enabled
            b.Selectable=enabled
            b.BackgroundColor3=white
            if lit then
                U.make("UIGradient",b,"BurnishedGold",{Rotation=90,Color=ColorSequence.new({
                    ColorSequenceKeypoint.new(0,rgb(255,245,184)),
                    ColorSequenceKeypoint.new(.12,rgb(254,205,99)),
                    ColorSequenceKeypoint.new(.75,rgb(227,149,44)),
                    ColorSequenceKeypoint.new(1,rgb(255,212,101)),
                })})
            else
                U.grad(b,if enabled then rgb(37,62,103) else rgb(26,40,64),rgb(6,14,31))
            end
            b.Border.ApplyStrokeMode=Enum.ApplyStrokeMode.Border
            b.Border.Color=if lit or enabled then gold else steel
            b.Border.Transparency=if lit then 0 else .18
            b.Border.Thickness=if lit then 1.7 else 1.1
            caption(b,"Title",label,4,1,width-8,46,if width<100 then 13 elseif width<128 then 15 else 17,
                if lit then navy elseif enabled then paper else muted)
            return b
        end
        local function change(key,page,code)
            if shop then p.category=key else p.filter=key end
            p.page,p.code=page or 1,code
            self.scrolling=nil
            self:draw()
        end
        local head=rect(self.root,"RosterSummary",x,3,w,if wide then 55 else 107,navy,1)
        local backW=if w<300 then 52 else 74
        local linkW=if w<300 then 58 elseif shop then 106 else 73
        action(head,"Back","‹ BACK",1,2,backW,function() self:back() end)
        action(head,if shop then "OpenCollection" else "OpenShop",if shop then (if w<300 then "HEROES" else "COLLECTION") else "SHOP",
            w-linkW-1,2,linkW,function() self:go(if shop then "collection" else "shop",{page=1}) end)
        local tw=if wide then math.min(465,w*.46) else w-2
        local tx=if wide then w-linkW-tw-12 else 1
        local titleW=(if wide then tx else w-linkW)-backW-16
        local titleX=backW+8
        local summary=ownedCount.." / "..#C.order..(if shop then "  ·  "..tokens.." tokens" else "  owned")
        local split=titleW>=395
        local meterW=math.min(236,if split then titleW*.45 else titleW)
        local mx=titleX+(titleW-meterW)*(if split then 1 else .5)
        local labelW=if split then titleW-meterW-6 else titleW
        local crest=if split and labelW>=231 then 48 else 0
        if crest>0 then icon(head,if shop then "icon-shop" else "collection-v2-512",46,titleX,3) end
        local title=caption(head,"Title",if shop then "HERO SHOP" elseif split then "COLLECTION" else "HEROES",
            titleX+crest,0,labelW-crest,if split then 52 else 26,if split then 34 else 24,paper)
        title.TextStrokeColor3=navy
        title.TextStrokeTransparency=.28
        caption(head,"CollectionProgress",summary,mx,if split then 6 else 25,meterW,if split then 22 else 17,
            if split then 17 else 13,sun)
        local rail=U.round(rect(head,"ProgressTrack",mx,if split then 33 else 45,meterW,if split then 10 else 5,panel),4)
        U.line(rail,steel,1,.28)
        local fill=U.round(rect(rail,"Owned",0,0,meterW*ownedCount/#C.order,rail.Size.Y.Offset,white),4)
        U.grad(fill,sun,rgb(219,131,25))
        local tabs=if shop then {{"packs","PackTab","PACKS"},{"heroes","HeroTab","HEROES"},{"extras","ExtrasTab","EXTRAS"}}
            else {{"all","AllTab","ALL"},{"owned","OwnedTab","OWNED"},{"locked","LockedTab","LOCKED"}}
        local unit=(tw-12)/3
        for i,item in tabs do
            local tabButton=action(head,item[2],item[3],tx+(i-1)*(unit+6),if wide then 2 else 57,unit,function() change(item[1]) end,tab==item[1])
            if tab==item[1] and Input.PreferredInput==Enum.PreferredInput.Gamepad then
                game:GetService("GuiService").SelectedObject=tabButton
            end
        end

        if p.code and not featured and not extras then
            for i,item in shown do
                if item.code==p.code then p.page=math.ceil(i/count) break end
            end
        end
        local page=math.clamp(p.page or 1,1,pages)
        p.page=page
        if pages>1 then
            local bw=math.min(98,math.floor(w*.33))
            action(self.root,"Previous","‹ PREV",x,self.h-51,bw,page>1 and function() change(tab,page-1) end or nil)
            action(self.root,"Next","NEXT ›",x+w-bw,self.h-51,bw,page<pages and function() change(tab,page+1) end or nil)
            caption(self.root,"Page",page.." / "..pages,x+bw,self.h-51,w-bw*2,48,15,sun)
        end
        local sc=self:scroll("Cards",x,top,w,view,view)
        sc.Selectable=true
        sc.ScrollBarImageColor3=gold
        local y=3
        local function grid(i,h)
            return leftEdge+(i-1)%cols*(cw+gap),y+math.floor((i-1)/cols)*(h+gap)
        end
        local function surface(name,left,yy,width,h,edge)
            local card=border(rect(sc,name,left,yy,width,h,navy),edge,9)
            card.Rim.Thickness=1.7
            card.Rim.Transparency=.1
            -- Native brass corner inlays have a fixed pixel size at any aspect.
            local foil=rect(card,"Inlay",3,3,width-6,h-6,navy,1)
            foil.ClipsDescendants=false
            foil.ZIndex=3
            U.round(foil,6)
            U.line(foil,edge,1,.57)
            local glint=if edge==steel then steel else sun
            for j,corner in {{0,0},{1,0},{0,1},{1,1}} do
                local a,b=corner[1],corner[2]
                local u,v=a*(width-6),b*(h-6)
                rect(foil,"Fillet"..j,u-16*a,v-2*b,16,2,glint)
                rect(foil,"Trim"..j,u-2*a,v-16*b,2,16,glint)
                local gem=rect(foil,"Gem"..j,u+1-8*a,v+1-8*b,6,6,edge)
                gem.Rotation=45
                U.line(gem,glint,1,.1)
            end
            return card
        end
        local function art(parent,key,left,yy,width,h,fit)
            local mount=rect(parent,"Artwork",left,yy,width,h,navy,1)
            local image=Art.image(mount,key,fit)
            image.Active=false
            return image
        end
        local function shade(host,yy,width,h)
            local fade=rect(host,"Shade",0,yy,width,h,navy)
            U.make("UIGradient",fade,"Fade",{Rotation=90,Transparency=NumberSequence.new(1,0)})
        end
        local function price(row)
            return if row.price then "R$ "..row.price else "Price unavailable"
        end
        local function purchase(card,row,yy,kind)
            local canBuy=row.available and not row.owned and row.price~=nil
            local label=if row.owned then "OWNED" elseif canBuy then price(row).."   ›" elseif row.price then price(row).."  ·  Unavailable" else price(row)
            local b=action(card,kind,label,7,yy,cw-14,canBuy and function() self:send("purchase",{key=row.key}) end or nil,canBuy)
            if not canBuy then
                b.Title.TextColor3=if row.owned then green else sun
                if kind=="PurchasePack" then
                    b.Border.Color=if row.owned then green else gold
                    b.Border.Thickness=1.35
                end
            end
        end
        local function banner()
            local h=bannerH
            local b=surface("EarnFree",3,y,inner,h,gold)
            b.BackgroundColor3=white
            U.grad(b,rgb(23,46,83),navy,12)
            local pad=if inner>=485 then 58 else 10
            local browse=if featured then math.min(159,math.floor(inner*.29)) else 0
            if pad>10 then icon(b,"icon-shield",44,10,(h-44)/2) end
            local titleW=inner-pad-browse-16
            caption(b,"EarnTitle","Earn every hero free by playing",pad,3,titleW,h*.45,21,sun)
            local note=if hasCheckout then "Level up for permanent hero unlocks." elseif inner<300 then "Robux checkout unavailable." else "Level up to unlock heroes. Robux checkout is unavailable."
            caption(b,"EarnDetail",note,pad,h*.48,titleW,h*.45,14,muted)
            if featured then
                action(b,"BrowseHeroes",if browse>=125 then "VIEW HEROES  ›" else "HEROES  ›",inner-browse-8,
                    (h-48)/2,browse,function() change("heroes") end)
            end
            y+=h+gap
        end

        if featured or extras then
            local items=if extras then other else packs
            local extraArt={vip="r2-boss-crown",xp5="graded-bolt-512",tokens2="r2-hero-token-512",tokens6="r2-hero-token-512",
                frame_gold="reward-frame-v3-256",trail_amethyst="r3-launch-256",ko_celestial="r3-guard-parry-256"}
            local lines=math.max(1,math.ceil(#items/cols))
            local shelf=featured and cols==4 and #shown>0 and view>=450 and lines==1
            local available=view-6-bannerH-gap*lines
            local minimum=if extras then 222 elseif wide then 177 else 182
            local ph=math.clamp(math.floor(available/lines),minimum,math.max(minimum,math.floor(cw+79)))
            if shelf then
                ph=math.clamp(math.floor((available-gap-31)*.61),218,math.floor(cw+80))
            end
            for i,row in items do
                local left,yy=grid(i,ph)
                local spec=packArt[row.key]
                local edge=if spec then spec[3] else gold
                local card=surface("Pack_"..row.key,left,yy,cw,ph,edge)
                local key="shop-pack-"..row.key
                local custom=spec and Art.id(key)
                local titleH=math.clamp(math.floor(ph*.115),24,42)
                local lineH=if ph>=270 then 19 else 16
                local dh=if extras then 59 elseif row.heroes then lineH*2 else lineH
                local detailY=ph-56-dh
                if custom then
                    -- All four 1024px squares keep the subject between y=.12 and .81.
                    -- Fit the full image and keep the title, details and price off that band.
                    local side=math.min(cw-8,math.floor((detailY-titleH-5)/.70))
                    local ay=math.floor((detailY+titleH+3-side*.93)/2)
                    card.BackgroundColor3=edge
                    U.grad(card,rgb(14,20,47),rgb(43,56,84))
                    art(card,key,(cw-side)/2,ay,side,side,true)
                    for _,sx in {10,cw-12} do
                        local rail=rect(card,"SideFiligree",sx,titleH+12,2,detailY-titleH-24,edge,.57)
                        U.grad(rail,white,purple)
                    end
                else
                    local bg=art(card,if spec then spec[1] else "menu-background-final",3,3,cw-6,ph-6,false)
                    bg.ImageColor3=edge
                    bg.ImageTransparency=if spec then .14 else .42
                    local size=math.min(cw*.85,detailY-titleH-4)
                    art(card,if spec then spec[2] else extraArt[row.key] or "r2-gift-512",
                        (cw-size)/2,titleH+3,size,size,true)
                end
                local crown=rect(card,"TitleShade",0,0,cw,titleH+9,navy)
                U.make("UIGradient",crown,"Fade",{Rotation=90,Transparency=NumberSequence.new(0,1)})
                local title=caption(card,"PackName",row.name,9,3,cw-18,titleH,math.min(33,titleH-1),
                    if row.key=="all" then sun else white)
                title.Font=Enum.Font.Garamond
                title.TextStrokeTransparency=.12
                title.TextStrokeColor3=navy
                local detail=row.description or (if row.heroes then #row.heroes.." permanent hero unlocks" elseif row.quantity then "× "..row.quantity else "")
                shade(card,detailY-7,cw,dh+7)
                local foot=rect(card,"Details",2,detailY,cw-4,dh+55,navy,.14)
                caption(foot,"PackDetail",detail,5,0,cw-14,if row.heroes then lineH else dh,15,paper)
                if row.heroes and #row.heroes>0 then
                    local n=0
                    for _,code in row.heroes do if own(s,code) then n+=1 end end
                    local badge=rect(card,"PackProgress",6,detailY+lineH,cw-12,lineH,navy,1)
                    caption(badge,"Quantity",n.." / "..#row.heroes.." owned",0,0,cw-12,lineH,14,edge)
                end
                purchase(card,row,ph-54,"PurchasePack")
            end
            if #items>0 then y+=lines*(ph+gap)
            else
                caption(sc,"NoOffers","Offers are currently unavailable.",3,y,inner,54,16,muted)
                y+=60
            end
            banner()
            -- A compact preview opens the selected offer. Token redemption and
            -- Robux checkout stay on the full Heroes tab, behind explicit actions.
            if shelf then
                local slots=math.clamp(math.floor((inner+gap)/(127+gap)),4,8)
                local tileW=(inner-(slots-1)*gap)/slots
                local tileH=math.min(view-y-34,math.max(222,math.floor(tileW*1.5)))
                text(sc,"IndividualHeroes","INDIVIDUAL HEROES",4,y,inner-8,28,21,sun,nil,true)
                y+=31
                for i=1,math.min(slots,#shown) do
                    local item=shown[i]
                    local code=item.code
                    local _,row=availability(s,code)
                    local card=surface("Preview_"..item.index,3+(i-1)*(tileW+gap),y,tileW,tileH,steel)
                    local photo=rect(card,"PreviewArt",3,3,tileW-6,tileH-54,navy,1)
                    local scene=Art.image(photo,"home-background")
                    scene.ImageTransparency=.27
                    silhouette(photo,code)
                    local size=math.min(38,(tileH-58)*.46)
                    icon(photo,"icon-lock",size,(tileW-6-size)/2,(tileH-69-size)/2)
                    shade(card,tileH-90,tileW,37)
                    caption(card,"LevelGate","Free at level "..C.levels[code],5,tileH-77,tileW-10,22,14,paper)
                    action(card,"ViewOffer",if row then price(row).."   ›" else "VIEW  ›",7,tileH-54,tileW-14,
                        function() change("heroes",1,code) end)
                end
                y+=tileH+3
            end
            sc.CanvasSize=UDim2.fromOffset(0,math.max(view,if shelf then y else y-gap+3))
            return
        elseif shop then
            banner()
        end

        -- Only cache the read-only Smash profile tables. No match or fighter is created.
        if not shop and not self.collectionRoles and Ring.RingEngine then
            local engine=require(Ring.RingEngine)(Stage,Kits)
            self.collectionRoles,self.collectionProfiles=engine.movementRoles,engine.movementProfiles
        end
        local maxDamage,maxSpeed,maxMass=0,0,0
        if not shop then
            for _,code in C.order do
                local k=Kits.get(code)
                if k then maxDamage=math.max(maxDamage,k.basic.pct) end
                local profile=self.collectionRoles and self.collectionProfiles[self.collectionRoles[code]]
                if profile then
                    maxSpeed=math.max(maxSpeed,profile.speed)
                    maxMass=math.max(maxMass,profile.mass)
                end
            end
        end
        local ch=math.clamp(rowBudget,if shop then 201 else 213,math.floor(cw*1.05)+113)
        local lineH=if ch>=290 then 21 else 17
        local footerH=3*lineH+60
        local function meter(card,tag,label,number,maximum,suffix,yy,color)
            local lw=math.min(59,cw*.29)
            local rw=math.min(65,cw*.30)
            local barW=cw-lw-rw-24
            text(card,tag,label,8,yy,lw,lineH,15,paper,nil,true)
            local track=U.round(rect(card,tag.."Bar",lw+11,yy+(lineH-9)/2,barW,9,rgb(30,42,72)),5)
            local fill=U.round(rect(track,"Value",0,0,barW*math.clamp(number/maximum,0,1),9,color),5)
            U.grad(fill,white,rgb(176,194,229))
            text(card,tag.."Value",string.format("%.2f",number)..suffix,cw-rw-8,yy,rw,lineH,15,white,Enum.TextXAlignment.Right,true)
        end
        local shownN=math.min(count,#shown-(page-1)*count)
        local colors={rgb(255,163,78),rgb(87,187,255),rgb(194,131,255)}
        local focusY
        for i=1,shownN do
            local item=shown[(page-1)*count+i]
            local code=item.code
            local owned=own(s,code)
            local _,row=availability(s,code)
            local left,yy=grid(i,ch)
            local accent=colors[(item.index-1)%#colors+1]
            local focused=p.code==code
            if focused then focusY=yy end
            local card=surface(if owned then "Card_"..code else "CardUnknown_"..item.index,
                left,yy,cw,ch,if focused then sun elseif owned then accent else steel)
            local pictureH=if owned then ch-footerH elseif shop then ch-111 else ch-77
            local photo=rect(card,"PortraitWindow",2,2,cw-4,pictureH-2,navy,1)
            if owned then
                -- Keep the square source undistorted and preserve its upper edge.
                -- A centered Crop would cut the face off short landscape cards.
                local side=math.max(cw-4,pictureH-2)
                local portraitImage=Art.image(photo,Art.key(code),true)
                portraitImage.Size=UDim2.fromOffset(side,side)
                portraitImage.Position=UDim2.fromOffset((cw-4-side)/2,math.floor((pictureH-2-side)*.12))
                portraitImage.Active=false
            else
                local scene=Art.image(photo,"home-background",false)
                scene.ImageColor3=accent
                scene.ImageTransparency=.28
                silhouette(photo,code)
                local size=math.min(54,cw*.22,pictureH*.32)
                icon(photo,"icon-lock",size,(cw-4-size)/2,(pictureH-size)/2-8)
            end
            local badgeW=math.min(88,cw*.39)
            local badge=border(rect(card,"Status",if owned then cw-badgeW-9 else 9,9,badgeW,21,
                if owned then rgb(15,109,63) else navy,.05),if owned then green else steel,5)
            caption(badge,"State",if owned then "OWNED" else "LOCKED",1,0,badgeW-2,21,13,if owned then white else muted)
            local compact=pictureH<159
            local fadeH=if owned and compact then 47 elseif compact then 58 else 74
            shade(card,pictureH-fadeH,cw,fadeH)
            rect(card,"Seam",7,pictureH-1,cw-14,1,if owned then accent else steel,.25)
            if owned then
                local k=Kits.get(code)
                local class=self.collectionRoles and self.collectionRoles[code]
                local profile=class and self.collectionProfiles[class]
                local title=caption(card,"PosterName",C.names[code],6,pictureH-(if compact then 29 else 49),cw-12,27,23,white)
                title.TextStrokeTransparency=.26
                if compact then
                    local badge=border(rect(card,"Class",9,9,badgeW,21,navy,.08),accent,5)
                    caption(badge,"PosterRole",class or role(code),1,0,badgeW-2,21,13,accent)
                else
                    caption(card,"PosterRole",class or role(code),5,pictureH-22,cw-10,21,16,accent)
                end
                if k then meter(card,"Power","Hit",k.basic.pct,maxDamage,"%",pictureH+2,rgb(255,129,58)) end
                if profile then
                    meter(card,"Speed","Speed",profile.speed,maxSpeed,"×",pictureH+2+lineH,rgb(49,206,239))
                    meter(card,"Weight","Weight",profile.mass,maxMass,"×",pictureH+2+2*lineH,rgb(161,117,255))
                end
                local half=(cw-20)/2
                action(card,"Moves_"..code,"MOVES",7,ch-55,half,function()
                    self:openMoves(code,{watch=function(hero) self:watchMoves(hero) end})
                end)
                action(card,"Watch_"..code,"WATCH",13+half,ch-55,half,function() self:watchMoves(code) end,true)
            else
                if pictureH>=125 then caption(card,"LockedPreview","Unknown hero",6,pictureH-49,cw-12,23,17,muted) end
                caption(card,"LevelGate","Free at level "..C.levels[code],4,pictureH-26,cw-8,25,18,sun)
                if shop and row then
                    purchase(card,row,ch-108,"Purchase")
                    if row.tokenCost then
                        local cost=row.tokenCost
                        action(card,"Redeem","Redeem · "..cost..(if cost==1 then " token" else " tokens"),7,ch-55,cw-14,
                            not row.owned and tokens>=cost and function() self:send("redeemHero",{code=code}) end or nil)
                    end
                elseif not shop and row then
                    caption(card,"Availability",if row.available then "Permanent unlock" else "Robux checkout unavailable",4,ch-77,cw-8,21,13,muted)
                    action(card,"ViewOffer","SHOP  ·  "..price(row).."  ›",7,ch-55,cw-14,function()
                        self:go("shop",{category="heroes",code=code})
                    end)
                else
                    caption(card,"Availability","Level up to reveal this hero",7,pictureH,cw-14,ch-pictureH,15,paper)
                end
            end
        end
        if shownN==0 then
            caption(sc,"Empty",if ownedCount==#C.order then "Every hero is unlocked!" else "No heroes in this view.",2,y,inner,52,16,sun)
            y+=56
        else
            y+=math.ceil(shownN/cols)*(ch+gap)-gap+3
        end
        sc.CanvasSize=UDim2.fromOffset(0,math.max(view,y))
        if focusY then
            sc.CanvasPosition=Vector2.new(0,math.clamp(focusY-3,0,math.max(0,y-view)))
            p.code=nil
        end
    end

    function Menu:queue()
        local p=self.params
        local found=self.page=="found"
        local mid=Enum.TextXAlignment.Center
        local blue=rgb(109,194,255)
        local light=rgb(255,216,133)
        -- Resolve the public Smash slot only after the offer assigns an arena.
        local slot=found and p.mode==2 and type(p.map)=="number" and C.maps[2][p.map] and p.map
        local arena=slot and C.battleName(2,slot)
        local key=slot and stageArtKey(slot)
        if key and Art.id(key) then
            Art.image(self.backgroundRoot,key).Active=false
            box(self.backgroundRoot,"OfferShade",navy,.46).Active=false
        end
        local w=math.min(1500,self.w-2*self.pad)
        local left=(self.w-w)/2
        local stack=self.portrait or w<516
        local slim=self.h<465 and not stack
        local view=self.h-126
        local bandW=math.min(w-88,500)
        local band=rect(self.root,"QueueTime",math.max(left+88,(self.w-bandW)/2),5,bandW,50,navy,.08)
        Ornament.frame(band,gold,false,true)
        button(self,self.root,"Back","‹ BACK",left,6,80,48,function() self:back() end)
        local titleW=bandW*.52
        if bandW>310 then icon(band,"icon-clock",34,12,8) end
        local labelX=if bandW>310 then 49 else 6
        text(band,"TimeLabel",if found then "OFFER ENDS IN" else "QUEUE TIME",labelX,4,titleW-labelX,42,17,gold,mid,true)
        local clock=text(band,"Clock","",titleW,4,bandW-titleW-6,42,31,paper,mid,true)
        local cw=if stack then w-12 else math.floor(w*.302)
        local centerW=if stack then cw else w-2*cw-12
        local sideH=if stack then math.clamp(view*.285,147,228) else math.clamp(view-8,174,630)
        local centerH=if stack then math.clamp(view-2*sideH-22,150,330) else sideH
        local content=if stack then 2*sideH+centerH+22 else sideH+8
        local sc=self:scroll("QueueBody",left,61,w,view,math.max(view,content))
        local y=math.max(4,(view-content)/2+4)
        local top=if slim then 24 else 40
        -- Only compare authored kit values when the row can fit both labels.
        local stats=not stack and (sideH-top-19)/3>=132 and cw>=285
        local maxHit,maxRate=0,0
        if stats then
            for _,code in C.order do
                local kit=Kits.get(code)
                if kit then
                    maxHit=math.max(maxHit,kit.basic.pct)
                    maxRate=math.max(maxRate,kit.attackSpeed)
                end
            end
        end
        local function squad(name,title,codes,x,yy,accent)
            local host=rect(sc,name,x,yy,cw,sideH,navy,.1)
            Ornament.frame(host,accent,false,not slim)
            local allies=name=="Allies"
            if cw>=224 then icon(host,if allies then "r2-boss-crown" else "icon-swords",top-6,9,4) end
            rect(host,"HeaderTrim",10,top-3,cw-20,1,accent,.35)
            text(host,"Title",title,6,3,cw-12,top-4,if slim then 15 else 21,light,mid,true).Font=Enum.Font.Garamond
            local tw=if stack then (cw-26)/3 else cw-16
            local th=if stack then sideH-top-9 else (sideH-top-19)/3
            for i=1,3 do
                local code=codes[i]
                local known=code and own(self.ctx.state,code)
                local tint=if not code then rgb(24,52,91) elseif i==1 then rgb(105,31,37)
                    elseif i==2 then rgb(26,67,119) else rgb(66,43,107)
                local card=border(rect(host,"TeamCard"..i,8+(if stack then (i-1)*(tw+5) else 0),
                    top+(if stack then 0 else (i-1)*(th+5)),tw,th,Color3.new(1,1,1)),if i==1 then accent else rgb(150,132,98),6)
                U.grad(card,tint,navy,if stack then 90 else 28)
                local size=if stack then math.min(tw-10,th-47) else math.min(th-10,tw*.455)
                local photo=rect(card,"PortraitWindow",if stack then (tw-size)/2 else 5,
                    if stack then 4 else (th-size)/2,size,size,navy,.15)
                if known then
                    border(photo,light,5)
                    Art.image(photo,Art.key(code))
                    if size>=76 then
                        local bevel=rect(photo,"Gilt",3,3,size-6,size-6,navy,1)
                        U.line(bevel,gold,1,.32)
                        for _,x in {5,size-10} do
                            for _,y in {5,size-10} do rect(photo,"Pin",x,y,5,5,light).Rotation=45 end
                        end
                    end
                elseif code then
                    silhouette(photo,code)
                    photo.BackgroundColor3=muted
                    photo.BackgroundTransparency=.2
                    icon(photo,"icon-lock",size*.4,size*.3,size*.3)
                else
                    photo.BackgroundTransparency=1
                    local seal=U.round(rect(photo,"Seal",size*.08,size*.08,size*.84,size*.84,navy,.21),size)
                    U.line(seal,blue,1.5,.38)
                    local inset=U.round(rect(photo,"Orbit",size*.14,size*.14,size*.72,size*.72,panel,.4),size)
                    U.line(inset,muted,1,.48)
                    local d=math.max(4,size*.057)
                    for _,dy in {.08,.92} do rect(photo,"Compass",size/2-d/2,size*dy-d/2,d,d,gold).Rotation=45 end
                    text(photo,"Unknown","?",0,0,size,size,math.floor(size*.73),light,mid,true).Font=Enum.Font.Garamond
                end
                local tx=if stack then 2 else size+12
                local rw=tw-tx-4
                local align=if stack then mid else Enum.TextXAlignment.Left
                local info=not stack and th>=88 and rw>=90
                local kit=stats and known and Kits.get(code)
                local ty=if stack then size+5 else math.max(1,(th-(if kit then 128 elseif info then 86 else 49))/2)
                local slot=if i==1 then "LEAD" else "RESERVE "..(i-1)
                text(card,"Slot",slot,tx,ty,rw,if info then 20 else 15,if info then 14 else 11,accent,align,true)
                text(card,"Name",if known then C.names[code] elseif code then "Unrevealed" elseif info then "???" else "Unknown",
                    tx,ty+(if info then 21 else 15),rw,if info then 36 else math.min(26,th-ty-16),if info then 20 else 14,paper,align,true)
                if info then
                    text(card,"Role",if known then role(code) elseif code then "Locked hero" else "Waiting for rival",tx,ty+58,rw,25,14,muted)
                end
                if kit then
                    local function meter(key,label,offset,fraction,color)
                        text(card,key,label,tx,ty+offset,rw,16,12,paper)
                        local rail=U.round(rect(card,key.."Rail",tx,ty+offset+17,rw-6,4,navy),2)
                        U.round(rect(rail,"Fill",0,0,(rw-6)*fraction,4,color),2)
                    end
                    meter("Hit",string.format("Base hit  %.1f%%",kit.basic.pct),82,kit.basic.pct/maxHit,light)
                    meter("Rate",string.format("Attack  %.2f/s",kit.attackSpeed),105,kit.attackSpeed/maxRate,blue)
                end
            end
        end
        squad("Allies","YOUR TEAM",p.team or p.allies or self.team or {},if stack then 4 else 3,y,light)
        squad("Rivals","RIVAL TEAM",p.enemies or {},if stack then 4 else w-cw-5,if stack then y+sideH+centerH+14 else y,blue)
        local center=rect(sc,"MatchStatus",if stack then 4 else cw+5,if stack then y+sideH+7 else y,centerW,centerH,navy,1)
        local compact=centerH<235
        local mapH=if arena then (if compact then 22 else 32) else 0
        local captionH=(if compact then 65 else 102)+mapH
        local size=math.floor(math.min(centerW*.8,centerH-captionH-12,388))
        local y0=(centerH-size-captionH)/2
        if not stack and centerW-size>=84 then
            local wing=(centerW-size)/2-6
            for _,x in {0,centerW-wing} do
                text(center,"Versus","VS",x,y0+size*.34,wing,size*.32,48,gold,mid,true).Font=Enum.Font.Garamond
            end
        end
        local disk=rect(center,"SearchSeal",(centerW-size)/2,y0,size,size,navy,.12)
        disk.ClipsDescendants=false
        U.round(disk,size)
        local function ring(scale,color,line)
            local d=size*scale
            local f=rect(disk,"Orbit",(size-d)/2,(size-d)/2,d,d,navy,1)
            U.round(f,d)
            U.line(f,color,line,.1)
            return f
        end
        U.line(disk,blue,math.max(2,size*.035),.79)
        ring(1,gold,1)
        local dial=ring(.92,light,math.max(2,size*.016))
        dial.ClipsDescendants=false
        ring(.88,gold,1)
        ring(.82,blue,1)
        ring(.79,gold,1)
        local gem=math.max(5,size*.047)
        for i=0,11 do
            local a=i*math.pi/6
            local d=if i%3==0 then gem else gem*.42
            local point=rect(dial,"Facet",size*.46*(1+math.cos(a))-d/2,size*.46*(1+math.sin(a))-d/2,d,d,
                if i%3==0 then light else gold)
            point.Rotation=45
            if i%3==0 then
                U.line(point,gold,2,0)
                rect(point,"Sapphire",d*.22,d*.22,d*.56,d*.56,rgb(23,63,110))
            end
        end
        if found then
            Art.image(rect(disk,"VersusEmblem",.15*size,.15*size,.7*size,.7*size,navy,1),"r3-vs-badge",true)
        else
            icon(disk,"icon-swords",size*.62,size*.19,size*.12)
            icon(disk,"icon-clock",size*.27,size*.365,size*.55)
        end
        local cy=y0+size+3
        local statusH=captionH-mapH
        text(center,"Searching",if found then "Rival Found" else "Finding Rival…",3,cy,centerW-6,statusH*.48,42,light,mid,true).Font=Enum.Font.Garamond
        if arena then
            local plate=border(rect(center,"MapBand",8,cy+statusH*.48,centerW-16,mapH-1,navy,.11),gold,5)
            text(plate,"Arena",arena,5,0,centerW-26,mapH-1,18,light,mid,true)
        end
        local detail=text(center,"SearchInfo","",4,cy+statusH*.48+mapH,centerW-8,statusH*.39,16,paper,mid)
        local tw=centerW*.77
        local track=border(rect(center,"QueueProgress",(centerW-tw)/2,cy+captionH-6,tw,6,navy),gold,3)
        local fill=U.round(rect(track,"ProgressFill",0,0,0,6,Color3.new(1,1,1)),3)
        U.grad(fill,light,blue,0)
        local bw=math.min(300,(w-10)/2)
        local bx=self.w/2-bw-5
        local by=self.h-57
        local accept
        if found then
            accept=button(self,self.root,"Accept",p.accepted and "ACCEPTED" or "ACCEPT",bx,by,bw,50,
                not p.accepted and function()
                    if self.page=="found" and self.params.id==p.id and not self.params.accepted
                        and self.params.deadline and workspace:GetServerTimeNow()<self.params.deadline then
                        self.bus:FireServer("v2","accept",{id=p.id})
                    end
                end or nil,true)
            button(self,self.root,"Decline","DECLINE",bx+bw+10,by,bw,50,function() self:back() end)
        else
            self.practiceButton=button(self,self.root,"BotPractice","BOT PRACTICE",bx,by,bw,50,
                p.practice and function() self:send("practice") end or nil,true,if p.practice then "Leave queue · No XP" else "Unranked · No XP")
            button(self,self.root,"Cancel","CANCEL SEARCH",bx+bw+10,by,bw,50,function() self:back() end)
        end
        local function update()
            local current=self.params
            local now=workspace:GetServerTimeNow()
            local fraction,seconds=0,nil
            if found then
                local valid=type(current.deadline)=="number"
                if valid then
                    local remaining=math.max(0,current.deadline-now)
                    seconds=math.ceil(remaining)
                    if current.seconds and current.seconds>0 then fraction=remaining/current.seconds end
                end
                local expired=seconds==0
                local ready=valid and not expired and not current.accepted
                accept.Interactable=ready
                accept.Selectable=ready
                accept.Title.Text=if expired then "EXPIRED" elseif current.accepted then "ACCEPTED" else "ACCEPT"
                detail.Text=if not valid then "Waiting for server" elseif expired then "Offer expired"
                    elseif current.accepted then "Waiting for rival"
                    elseif current.acceptedCount and current.needed then "Rated 1v1   ·   "..current.acceptedCount.."/"..current.needed.." accepted"
                    else "Rated 1v1 · Both players must accept"
                track.Visible=valid and current.seconds~=nil and current.seconds>0
            else
                if type(current.queuedAt)=="number" then
                    seconds=math.max(0,math.floor(now-current.queuedAt))
                    fraction=seconds/30
                end
                -- This measures the practice threshold only. The server enables the button.
                track.Visible=seconds~=nil and seconds<30 and not current.practice
                detail.Text=if current.practice then "Rated 1v1 · Bot practice available"
                    elseif seconds and seconds<30 then "Rated 1v1 · Practice unlocks at 0:30"
                    else "Rated 1v1 · Searching for a player"
            end
            clock.Text=if seconds then string.format("%02d:%02d",math.floor(seconds/60),seconds%60) else "--:--"
            fill.Size=UDim2.fromOffset(tw*math.clamp(fraction,0,1),6)
        end
        update()
        local gui=game:GetService("GuiService")
        local options=S:FindFirstChild("RingApp")
        local animate=not found and not gui.ReducedMotionEnabled and not (options and options:GetAttribute("ReducedFlashes"))
        local acc=0
        self.clock=Run.Heartbeat:Connect(function(dt)
            if animate then dial.Rotation=((dial.Rotation or 0)+dt*20)%360 end
            acc+=dt
            if acc>=.2 then acc=0 update() end
        end)
    end

    local medalNames={"BRONZE","SILVER","GOLD","PLATINUM"}
    function Menu:result()
        local p,s=self.params,self.ctx.state
        local w,h=self.w,self.h
        local function measured(n) return type(n)=="number" and n>=0 and n<math.huge end
        local practice=p.kind=="training" or p.kind=="practice"
        local won=p.win==true and not practice and not p.draw
        local lost=p.win==false and not practice and not p.draw
        local title=if practice then "PRACTICE COMPLETE" elseif p.draw then "DRAW" elseif lost then "DEFEAT"
            elseif won and medalNames[p.masteryMedal] then medalNames[p.masteryMedal].." MEDAL"
            elseif won and p.newRecord then "NEW RECORD" elseif won then "VICTORY" else "MATCH COMPLETE"
        local mastery=p.masteryKey and C.mastery(p.masteryKey)
        local scenario=p.scenarioKey and C.scenario(p.scenarioKey)
        local node=p.regionalNode and Stage.regionalNode(p.regionalNode)
        local solo=C.endgame(p.endgame)
        local legacy=p.kind=="campaign" and not p.regionalNode and measured(p.stage) and measured(p.tier)
            and p.stage%1==0 and p.stage>=1 and p.stage<=5 and C.tiers[p.tier]~=nil
        local stage=if mastery then mastery.name elseif scenario then scenario.headline elseif node then node.region.."  ·  "..node.name
            elseif solo then solo.name elseif legacy then C.battleName(2,p.stage) else Stage.names[p.ringStage] or "Smash Arena"
        local unlockPending=p.firstVictory and p.firstVictorySaved~=true
        local unlocks={}
        local grants=if type(p.newHeroes)=="table" and not practice then p.newHeroes else {}
        if not unlockPending then
            for _,code in grants do
                if C.names[code] and not table.find(unlocks,code) then table.insert(unlocks,code) end
            end
        end
        -- Some reports omit the lineup. Only use a known match selection, never a guessed roster slot.
        local lead=type(p.team)=="table" and p.team[1] or p.masteryHero or p.trainingHero
        local last=self.lastCampaign
        if not lead and p.onboarding then lead=C.starters[1] end
        if not lead and p.kind=="campaign" and last and last.team and last.stage==p.stage and last.tier==p.tier then lead=last.team[1] end
        if not lead and p.kind=="pvp" and self.lastPvpTeam then lead=self.lastPvpTeam[1] end
        if not C.names[lead] or (unlockPending and table.find(grants,lead)) then lead=nil end

        local cards={}
        if measured(p.ringouts) then table.insert(cards,{"RINGOUTS",tostring(p.ringouts),"icon-swords"}) end
        if measured(p.damageDealt) then table.insert(cards,{"DAMAGE",string.format("%.1f%%",p.damageDealt),"icon-bolt"}) end
        if measured(p.matchSeconds) then
            local clock=if measured(p.personalBestMs) then string.format("%.1fs",p.matchSeconds)
                else string.format("%02d:%02d",math.floor(p.matchSeconds/60),math.floor(p.matchSeconds%60))
            table.insert(cards,{"TIME",clock,"icon-clock"})
        end
        if measured(p.personalBestMs) then table.insert(cards,{"BEST TIME",string.format("%.2fs",p.personalBestMs/1000),"icon-target"}) end
        if solo and measured(p.qualifiedWaves) and measured(p.maxWaves) then
            table.insert(cards,{"WAVES",p.qualifiedWaves.."/"..p.maxWaves,"icon-target"})
        end
        local gained=if measured(p.before) and measured(p.level) then math.max(0,p.level-p.before) else 0
        local xp=if p.masteryKey then (if p.masteryBadge then "MASTERY BADGE EARNED" elseif measured(p.globalBestMs) then string.format("WORLD BEST %.2fs",p.globalBestMs/1000) elseif won then "TRIAL COMPLETE" else "TRY AGAIN")
            elseif practice then "No XP in practice" elseif measured(p.xp) then "+"..p.xp.." XP" else "XP not reported"
        local progress=not practice and not p.masteryKey and s.progress
        if progress and not (measured(progress.xpIntoStep) and measured(progress.xpStepSize) and progress.xpStepSize>0 and measured(s.level)) then progress=nil end
        -- The receipt does not expose the participation proof. Never infer inactivity from zero XP.
        local tip=if type(p.reason)=="string" and p.reason~="" and not practice then p.reason
            elseif lost and p.kind=="campaign" and p.xp==0 and p.damageDealt==0 then "No damage recorded. Defeat XP requires a hit and a rival knockout."
            elseif lost and p.lossXP and measured(p.xp) and p.xp>0 then "You earned XP for this fight."
            elseif lost then "Guard the first hit. Save your jump for the return to the platform."
            elseif p.campaignClear then "Campaign complete" elseif p.regionComplete then "Region complete" else nil
        local wash=self.backgroundRoot:FindFirstChild("Contrast")
        if wash then wash.BackgroundTransparency=if won then .83 else .64 end
        local center=Enum.TextXAlignment.Center
        local bright=rgb(255,220,135)
        local short=h<465 or (self.portrait and h<640)
        local wide=w>=590 or (not self.portrait and w>=465)
        local contentW=math.min(w-2*self.pad,if won then 1280 else 1060)
        local left=(w-contentW)/2
        local gap=if short then 5 else 12
        local headH=if short then 52 else math.clamp(math.floor(h*.18),88,148)
        local hasRoute=p.kind=="campaign" or mastery or (scenario and won) or unlockPending
        local stacked=not wide and hasRoute
        local buttonH=if short or not wide then 48 else 60
        local fixedChest=p.chest and not wide and h>=475
        local yy=h-buttonH-(if stacked then 54 else 0)-6
        local viewport=yy-6-(if fixedChest then 54 else 0)
        local tipH=if not tip then 0 elseif contentW<390 then 56 elseif short then 33 else 52
        local rowH=if short then 55 else 99
        local split=#cards>=4 and (w<600 or not wide)
        local metricH=if #cards==0 then 0 elseif split then rowH*2 else rowH
        local progressH=if not progress then 0 elseif short then 31 else 49
        local rewardLine=if short then 33 else 72
        local rewardH=rewardLine+progressH+(if p.chest and not fixedChest then 55 else 0)
        local showHero=lead~=nil or #unlocks>0
        local trio=wide and won and lead and #unlocks>0 and w>=800 and not short
        local inline=lost and w>=850 and #cards>0 and #cards<=3 and not p.chest and not short
        local statsH=if inline then math.max(148,rewardH+16) else rewardH+(if trio then 0 else metricH)
        local extra=tipH+(if trio then metricH+gap else 0)
        local free=viewport-headH-extra-2*gap
        local artH=if not showHero then 0 elseif wide then math.clamp(free,if short then 108 else 178,if won then 480 else 286)
            else math.clamp(free-statsH-gap,if short then 115 else 166,if won then 306 else 205)
        local mainH=if wide then math.max(statsH,artH) elseif showHero then artH+gap+statsH else statsH
        local bodyH=headH+mainH+extra+2*gap
        local sc=self:scroll("ResultBody",left,0,contentW,viewport,math.max(bodyH,viewport))
        sc.Selectable=bodyH>viewport
        local top=math.max(0,math.floor((viewport-bodyH)*.48))
        if lost and wide and viewport-bodyH>gap*2 then yy=top+bodyH+gap end
        local y=top+headH+gap
        local function plate(name,x,py,bw,bh)
            local host=rect(sc,name,x,py,bw,bh,navy,.09)
            Ornament.frame(host,if won then bright else gold,false,true)
            U.round(host,8)
            return host
        end
        -- The safe inset already excludes Roblox controls. Let the arena show through the title.
        local titleH=headH-(if short then 18 else 29)
        local bannerW=math.min(contentW-12,if short then 420 else 760)
        local tx=(contentW-bannerW)/2
        local cap=if won and not short then math.floor(titleH*.29) else 0
        -- A navy ribbon protects the title against both arena paintings.
        local band=rect(sc,"ResultRibbon",tx,top+cap,bannerW,titleH-cap,navy,.08)
        local fade=U.grad(band,paper,paper,0)
        fade.Transparency=NumberSequence.new({
            NumberSequenceKeypoint.new(0,1),NumberSequenceKeypoint.new(.18,.04),
            NumberSequenceKeypoint.new(.82,.04),NumberSequenceKeypoint.new(1,1)})
        for _,edge in {0,1} do
            local yyBand=if edge==0 then top+cap else top+titleH-2
            local trim=rect(sc,"RibbonTrim",tx+bannerW*.09,yyBand,bannerW*.82,2,paper)
            U.grad(trim,gold,bright,0).Transparency=fade.Transparency
            for _,side in {0,1} do
                local point=rect(sc,"RibbonPoint",tx+bannerW*(if side==0 then .09 else .91)-3,yyBand-2,6,6,bright)
                point.Rotation=45
            end
        end
        if cap>0 then
            icon(sc,"r2-boss-crown",cap*1.5,(contentW-cap*1.5)/2,top-cap*.22)
        end
        local white=rgb(255,255,255)
        local heading=text(sc,"Result",title,tx+bannerW*.10,top+cap+1,bannerW*.8,titleH-cap-2,if short then 37 else 92,white,center,true)
        heading.Font=if won or lost then Enum.Font.GothamBlack else Enum.Font.Garamond
        heading.TextStrokeColor3=navy
        heading.TextStrokeTransparency=.08
        U.grad(heading,if won then rgb(255,255,235) else white,if won then rgb(255,164,37) else rgb(251,213,139),90)
        local stageLabel=text(sc,"Stage",stage,8,top+titleH,contentW-16,headH-titleH,if short then 14 else 20,paper,center,true)
        stageLabel.TextStrokeTransparency=.18
        for _,side in {0,1} do
            local length=math.min(bannerW*.23,contentW*.22)
            local x=if side==0 then tx else tx+bannerW-length
            rect(sc,"TitleFiligree",x,top+headH+1,length,1,gold,.14)
            rect(sc,"Facet",if side==0 then x+length-5 else x,top+headH-1,5,5,bright).Rotation=45
        end
        local unlockRail
        local function gallery(codes,x,py,bw,bh,earned)
            local count=#codes
            local labelH=if earned then (if short then 19 else 31) else 0
            local lineH=if short then 22 else 37
            local caption=if count==1 then "HERO UNLOCKED" else count.." HEROES UNLOCKED"
            if earned then
                local heading=text(sc,"HeroUnlocked",caption,x,py,bw,labelH,if short then 14 else 21,bright,center,true)
                heading.TextStrokeTransparency=.12
            end
            local cols=math.min(count,math.clamp(math.floor(bw/120),1,3))
            local cell=math.floor(bw/cols)
            local size=math.min(cell-8,bh-labelH-lineH-6,440)
            local portraitY=(bh-labelH-lineH-size-4)/2
            -- Gold rays sit behind the focus portrait and never replace the actual hero art.
            if won and count==1 and (not trio or not earned) then
                local reach=math.min(size*.82,bw*.49)
                local cx,cy=x+bw/2,py+labelH+portraitY+size/2
                for i=1,16 do
                    local angle=math.rad(i*22.5)
                    local r=math.min(reach,size*.47/math.max(.01,math.abs(math.sin(angle))))
                    local length=r*(if i%2==0 then .46 else .32)
                    local radius=r-length/2
                    local thick=math.clamp(r*.046,2,10)
                    local ray=rect(sc,"Sunray",cx+math.cos(angle)*radius-length/2,cy+math.sin(angle)*radius-thick/2,length,thick,white,.28)
                    ray.Rotation=i*22.5
                    U.grad(ray,bright,rgb(242,137,22),0).Transparency=NumberSequence.new(0,1)
                end
            end
            local rail=U.rect(U.make("ScrollingFrame",sc,if earned then "UnlockedHeroStrip" else "HeroResult",{
                BackgroundTransparency=1,BorderSizePixel=0,ScrollingDirection=Enum.ScrollingDirection.X,
                CanvasSize=UDim2.fromOffset(count*cell,0),ScrollBarThickness=if count>cols then 4 else 0,
                ScrollingEnabled=count>cols,Selectable=count>cols,ClipsDescendants=true}),x,py+labelH,bw,bh-labelH)
            if count>cols then unlockRail=rail end
            for i,code in codes do
                local start=(i-1)*cell
                local mount=rect(rail,"ResultPortrait",start+(cell-size)/2,portraitY,size,size,navy,1)
                local inset=if earned then .09 else 0
                local photo=rect(mount,"Hero_"..code,inset*size,inset*size,size*(1-inset*2),size*(1-inset*2),navy,1)
                local image=Art.image(photo,Art.key(code),true)
                if earned then Art.image(mount,"reward-frame-v3-512",true)
                else border(image,if lost then purple else bright,math.floor(size*.12)) end
                local nameW=math.min(cell-4,math.max(124,size+20))
                local tag=border(rect(rail,"HeroNameplate",start+(cell-nameW)/2,portraitY+size-2,nameW,lineH,navy,.04),if earned then bright else gold,6)
                local name=text(tag,"HeroBanner",C.names[code],5,1,nameW-10,lineH-2,if short then 17 else 25,paper,center,true)
                name.TextStrokeTransparency=.1
                -- One reveal per saved grant, including redraw after an asynchronous save.
                if earned and i==1 and self.resultRevealed~=p then
                    self.resultRevealed=p
                    local app=if typeof(S)=="Instance" then S:FindFirstChild("RingApp") else S.RingApp
                    local guiService=game:GetService("GuiService")
                    local tween=game:GetService("TweenService")
                    if tween and TweenInfo and not (guiService and guiService.ReducedMotionEnabled) and not (app and app:GetAttribute("ReducedFlashes")) then
                        mount.AnchorPoint=Vector2.new(.5,.5)
                        mount.Position=UDim2.fromOffset(start+cell/2,portraitY+size/2)
                        local scale=U.make("UIScale",mount,"HeroReveal",{Scale=.76})
                        tween:Create(scale,TweenInfo.new(.32,Enum.EasingStyle.Quart,Enum.EasingDirection.Out),{Scale=1}):Play()
                    end
                end
            end
        end
        local statsW=math.min(contentW-12,if inline then 880 elseif wide then 710 else 500)
        local statsX=(contentW-statsW)/2
        local statsY=y+(mainH-statsH)/2
        if trio then
            statsW=math.floor(contentW*.28)
            statsX=6
            local mid=contentW-2*(statsW+gap+6)
            gallery({lead},statsW+gap+6,y,mid,artH,false)
            gallery(unlocks,contentW-statsW-6,y,statsW,artH,true)
        elseif showHero then
            local artW=if wide then math.min(artH+(if won then 65 else 12),math.floor(contentW*(if won then .43 else .30))) else contentW-12
            local artX=6
            if wide then
                statsW=math.min(if inline then 780 else 690,contentW-artW-gap-12)
                artX=(contentW-statsW-artW-gap)/2
                statsX=artX+artW+gap
            else statsY=y+artH+gap end
            gallery(if #unlocks>0 then unlocks else {lead},artX,y+(if wide then (mainH-artH)/2 else 0),artW,artH,#unlocks>0)
        end
        local stats=plate("BattleStats",statsX,statsY,statsW,statsH)
        local rewardW=if inline then math.floor(statsW*.38) else statsW
        local rewardY=if inline then (statsH-rewardH)/2 else 0
        local rewardText=xp..(if gained>0 then "  ·  LEVEL +"..gained else "")
        local caption=if p.boostUsed then "BOOSTED XP" elseif p.lossXP then "DEFEAT XP" else "MATCH XP"
        local showCaption=not short and not practice and not p.masteryKey and measured(p.xp)
        local labelH=if showCaption then 25 else 0
        if showCaption then text(stats,"RewardType",caption,8,rewardY+6,rewardW-16,20,15,gold,center,true) end
        text(stats,"Reward",rewardText,8,rewardY+labelH+4,rewardW-16,rewardLine-labelH-6,if short then 23 else 41,bright,center,true)
        if progress then
            local amount,total=progress.xpIntoStep,progress.xpStepSize
            local trackW=rewardW-36
            local barH=if short then 6 else 11
            local track=border(rect(stats,"XPTrack",18,rewardY+rewardLine,trackW,barH,navy),purple,4)
            if amount>0 then
                local fill=U.round(rect(track,"Fill",0,0,trackW*math.clamp(amount/total,0,1),barH,white),4)
                U.grad(fill,rgb(50,149,245),rgb(140,235,255),0)
            end
            text(stats,"LevelProgress","LEVEL "..s.level.."    ·    "..amount.."/"..total.." XP",8,rewardY+rewardLine+barH,rewardW-16,progressH-barH-2,if short then 14 else 18,paper,center,true)
        end
        if #cards>0 then
            local bw=if trio then math.min(800,contentW-16) elseif inline then statsW-rewardW else statsW
            local report=if trio then plate("BattleReport",(contentW-bw)/2,y+mainH+gap,bw,metricH) else stats
            local baseY=if trio then 0 elseif inline then (statsH-metricH)/2 else rewardLine+progressH
            if inline then rect(stats,"RewardDivider",rewardW,14,1,statsH-28,gold,.30) end
            local columns=if split then 2 else #cards
            for i,row in cards do
                local line=math.floor((i-1)/columns)
                local cell=(bw-16)/math.min(columns,#cards-line*columns)
                local col=(i-1)%columns
                local x=8+col*cell+(if inline then rewardW else 0)
                local my=baseY+line*rowH
                if col>0 then rect(report,"Divider",x,my+9,1,rowH-18,gold,.54) end
                local stat=rect(report,"BattleMetric"..i,x+2,my,cell-4,rowH,navy,1)
                local size=if short then 0 else 30
                if size>0 then icon(stat,row[3],size,(cell-4-size)/2,5) end
                text(stat,"Value",row[2],1,size+4,cell-6,if short then 26 else 34,if short then 22 else 31,paper,center,true)
                text(stat,"MetricName",row[1],0,if short then 29 else 68,cell-4,21,if short then 13 else 15,muted,center,true)
            end
        end
        local chestButton
        if p.chest then
            local ready=p.chestSaved==true and measured(p.nextChestId) and p.nextChestId>0 and p.nextChestId%1==0
                and (p.chestsAvailable==nil or (measured(p.chestsAvailable) and p.chestsAvailable>0))
            local host=if fixedChest then self.root else stats
            local width=if fixedChest then math.min(contentW,340) else statsW-20
            local x=if fixedChest then (w-width)/2 else 10
            local py=if fixedChest then yy-54 else statsH-55
            local size=if width>245 then 43 else 0
            if size>0 then icon(host,"icon-chest",size,x,py+3) end
            chestButton=button(self,host,"ClaimEarnedChest",if ready then "OPEN EARNED CHEST" elseif p.chestSaved then "CHEST UNAVAILABLE" else "SAVING REWARD…",x+size,py,width-size,48,
                ready and function() self:send("claimChest",{id=p.nextChestId}) end or nil,true)
        end
        if tip then
            local bw=math.min(contentW-12,760)
            local note=rect(sc,"ResultNote",(contentW-bw)/2,y+mainH+extra-tipH+gap,bw,tipH-2,navy,.14)
            border(note,purple,8)
            local tag=if p.reason or p.xp==0 then "REPORT" else "TIP"
            local inset=if not short and bw>=530 then 105 else 7
            if inset>7 then
                text(note,"NoteType",tag,6,1,inset-16,tipH-4,15,bright,center,true)
                rect(note,"Rule",inset-5,9,1,tipH-20,gold,.32)
            end
            text(note,"Reason",tip,inset,1,bw-inset-8,tipH-4,if short then 14 else 18,paper,center)
        end
        local function retry()
            if p.rematch then self:send("rematch",{id=p.rematch})
            elseif node then self:chooseRegional(p.regionalNode)
            elseif legacy then self:go("legacyCampaign",{},true) self:choose("campaign",p.tier,p.stage)
            elseif p.kind=="training" then self:go("maps")
            else self:go("home") end
        end
        local nextRegional=if won and node and p.regionalNode<75 and C.regionalReady(s,p.regionalNode+1) then p.regionalNode+1
            elseif won and (p.onboarding or scenario) then math.min(75,C.regionalClears(s)+1) else nil
        local nextBattle=nil
        if legacy and won and not p.onboarding then
            if p.stage<5 and C.ready(s,2,p.tier,p.stage+1) then nextBattle={p.tier,p.stage+1}
            elseif p.stage==5 and p.tier<3 and C.ready(s,2,p.tier+1,1) then nextBattle={p.tier+1,1} end
        end
        local newLead=if p.firstVictory and p.firstVictorySaved and own(s,unlocks[1],"campaign") then unlocks[1] else nil
        local function advance()
            if unlockPending then self.bus:FireServer("v2","sync",{}) self:toast("Saving your unlock. Please wait.") return end
            if nextBattle or nextRegional then
                local team=teamFor(s,"campaign")
                if newLead and s.campaignOwned[newLead] then
                    local nextTeam={newLead}
                    for _,code in team do if code~=newLead and #nextTeam<3 then table.insert(nextTeam,code) end end
                    team=nextTeam
                end
                if nextRegional then
                    self.lastCampaign={tier=C.regionalTier(nextRegional),stage=Stage.regionalNode(nextRegional).node,team=table.clone(team)}
                    self:send("regional",{node=nextRegional,team=team})
                else
                    self.lastCampaign={tier=nextBattle[1],stage=nextBattle[2],team=table.clone(team)}
                    self:send("campaign",{mode=2,tier=nextBattle[1],stage=nextBattle[2],team=team})
                end
            elseif p.kind=="campaign" then self:go("campaign") elseif p.masteryKey then self:go("mastery",{hero=p.masteryHero}) else self:go("home") end
        end
        local nextLabel=if unlockPending then "SAVING HERO UNLOCK…" elseif newLead and (nextBattle or nextRegional) then "PLAY "..string.upper(C.names[newLead])
            elseif nextBattle or nextRegional then "NEXT BATTLE" elseif p.masteryKey then "MASTERY TRIALS" else "CAMPAIGN MAP"
        local canRetry=not unlockPending and not (p.scenarioKey=="HERO_UNLOCK" and won)
            and (p.rematch or legacy or node or p.kind=="training")
        local actions={}
        if hasRoute then table.insert(actions,{"NextBattle",nextLabel,advance}) end
        if canRetry then table.insert(actions,if lost then 1 else #actions+1,{"Retry",if p.kind=="pvp" then "FIND RIVAL" else "RETRY",retry}) end
        table.insert(actions,{"Menu","MENU",function() self:go("home") end})
        local count=#actions
        local bw=math.min(260,(contentW-(count-1)*gap)/count)
        local firstX=(w-count*bw-(count-1)*gap)/2
        local controls={}
        for i,item in actions do
            local x,py,size=firstX+(i-1)*(bw+gap),yy,bw
            if stacked then
                if i==1 then
                    size=math.min(contentW,310)
                    x=(w-size)/2
                else
                    size=math.min(230,(contentW-(count-2)*gap)/(count-1))
                    x=(w-(count-1)*size-(count-2)*gap)/2+(i-2)*(size+gap)
                    py+=54
                end
            end
            local control=button(self,self.root,item[1],item[2],x,py,size,buttonH,item[3],i==1)
            controls[i]=control
            local titleLabel=control:FindFirstChild("Title")
            if titleLabel then
                titleLabel.TextStrokeTransparency=.18
                titleLabel.TextStrokeColor3=navy
                if size>=177 and #item[2]<=12 then
                    local glyph=if item[1]=="Retry" then "icon-retry" elseif item[1]=="Menu" then "r2-home-256" else "icon-swords"
                    local d=math.floor(buttonH*.51)
                    icon(control,glyph,d,math.floor(size*.12),(buttonH-d)/2)
                    U.rect(titleLabel,math.floor(size*.12)+d+2,0,size*.76-d-4,buttonH)
                end
            end
        end
        local above=if chestButton and chestButton.Interactable then chestButton elseif unlockRail then unlockRail elseif sc.Selectable then sc else nil
        for i,control in controls do
            control.NextSelectionUp=if stacked and i>1 then controls[1] else above
            control.NextSelectionDown=if stacked and i==1 then controls[2] else nil
            if not stacked or i>1 then
                control.NextSelectionLeft=if stacked and i==2 then nil else controls[i-1]
                control.NextSelectionRight=controls[i+1]
            end
        end
        if above then above.NextSelectionDown=controls[1] end
        if above==chestButton and above and unlockRail then
            above.NextSelectionUp=unlockRail
            unlockRail.NextSelectionDown=above
        end
        local gui=game:GetService("GuiService")
        if Input.PreferredInput==Enum.PreferredInput.Gamepad then gui.SelectedObject=controls[1] end
        -- The result page owns these connections. Leaving or redrawing releases them.
        local keys=Input.InputBegan:Connect(function(input,used)
            if used or self.pending or self.dead or not self.lobby or self.page~="result" or Input:GetFocusedTextBox() then return end
            local key=input.KeyCode
            if key==Enum.KeyCode.PageUp or key==Enum.KeyCode.PageDown then
                local delta=if key==Enum.KeyCode.PageUp then -viewport*.8 else viewport*.8
                sc.CanvasPosition=Vector2.new(0,math.clamp(sc.CanvasPosition.Y+delta,0,math.max(0,bodyH-viewport)))
            elseif key==Enum.KeyCode.R and canRetry and p.kind~="pvp" then retry()
            elseif key==Enum.KeyCode.M then self:go("home") end
        end)
        self.root.Destroying:Once(function() keys:Disconnect() end)
    end

    function Menu:settings()
        local y=self:head(if self.w<380 then "SETTINGS" else "SETTINGS & ACCESSIBILITY",if self.w<500 then "Music and mute use your profile." else "Music and mute use your profile. Other controls apply to this session.")
        local prefs=self.prefs
        local app=if typeof(S)=="Instance" then S:FindFirstChild("RingApp") else S.RingApp
        local bindings,layout
        if app then
            local ok,mod=pcall(require,app:FindFirstChild("RingInput"))
            if ok and mod and mod.setBinding and mod.keyLabel then bindings=mod end
            local pad=app:FindFirstChild("RingPad")
            if pad then
                local loaded,module=pcall(require,pad)
                if loaded and module and module.layout and module.decorTransparency then layout=module end
            end
        end
        local function attr(key,default)
            local value=app:GetAttribute(key)
            return if value==nil then default else value
        end
        local function saveAudio()
            if self.player then self.player:configure(prefs) end
            Sound.setMuted(prefs.muted)
            self.bus:FireServer("music",prefs)
        end

        local center=Enum.TextXAlignment.Center
        local gui=game:GetService("GuiService")
        local keyIcon="icon-keyboard"
        local tabs={
            {"general","GENERAL","All","home-settings"},
            {"audio","AUDIO","Audio","home-sound"},
            {"access","ACCESSIBILITY","Access","icon-shield"},
            {"controls","TOUCH & PAD","Touch","icon-controller"},
            {"keyboard","KEYBOARD","Keys",keyIcon},
        }
        local selected="general"
        for _,tab in tabs do if self.params.category==tab[1] then selected=tab[1] end end
        local w=self.w-2*self.pad
        local rail=w>=652 and self.h-y>=272
        local gap=10
        local railW=if rail then math.clamp(math.floor(w*.18),162,226) else w
        local tabH=if rail then math.clamp(math.floor((self.h-y-36)/7),48,70) else 48
        local wrapTabs=not rail and w<260
        local navH=if rail then 5*tabH+24 elseif wrapTabs then 100 else tabH
        local nav=rect(self.root,"SettingsSidebar",self.pad,y,railW,navH,navy,1)
        local navButtons,activeTab={},nil
        local function control(parent,name,caption,x,top,width,height,fn,active)
            local b=U.rect(U.button(parent,name,caption,fn,active),x,top,width,height)
            b.Selectable=true
            b.TextScaled=true
            b.TextWrapped=false
            U.make("UITextSizeConstraint",b,"TextLimit",{MinTextSize=10,MaxTextSize=if width<=62 then 14 else 17})
            U.grad(b,if active then paper else rgb(238,244,255),if active then gold else rgb(118,146,184),90)
            return b
        end
        for i,item in tabs do
            local key=item[1]
            local active=selected==key
            local colCount=if rail then 1 elseif wrapTabs then (if i<=3 then 3 else 2) else 5
            local tabW=railW/colCount-4
            local column=if wrapTabs and i>3 then i-4 else i-1
            local x=if rail then 2 else 2+column*(tabW+4)
            local top=if rail then (i-1)*(tabH+5)+2 elseif wrapTabs and i>3 then 52 else 0
            local tab=control(nav,"SettingsTab_"..key,if rail then "" else item[3],x,top,tabW,tabH,function()
                if active then return end
                local focused=gui.SelectedObject
                self.params.category=key
                self.params.settingsFocus=nil
                self.scrolling=nil
                self:draw()
                if focused then gui.SelectedObject=self.root:FindFirstChild("SettingsTab_"..key,true) end
            end,active)
            navButtons[i]=tab
            if active then activeTab=tab end
            if rail then
                icon(tab,item[4],30,9,(tabH-30)/2)
                text(tab,"Title",item[2],44,2,tabW-49,tabH-4,17,if active then navy else paper,nil,true)
            end
        end
        if rail and self.h-y-navH>164 then
            local hero=teamFor(self.ctx.state,"smash")[1]
            if hero and own(self.ctx.state,hero) then
                local h=math.min(railW+24,self.h-y-navH-18)
                local mount=rect(self.root,"LeadPortrait",self.pad+3,y+navH+7,railW-6,h,navy,.04)
                Ornament.frame(mount,gold,false,true)
                local face=rect(mount,"Face",7,7,railW-20,h-14,navy,1)
                Art.image(face,Art.key(hero))
                local strip=rect(mount,"Caption",7,h-43,railW-20,36,navy,.09)
                text(strip,"LeadName",C.names[hero],5,0,railW-30,36,17,paper,center,true)
            end
        end

        local x=self.pad+(if rail then railW+gap else 0)
        local top=y+(if rail then 0 else navH+8)
        local width=self.w-self.pad-x
        local all=selected=="general"
        local split=all and width>=806
        local content=math.min(width-12,if split then 1450 elseif selected=="keyboard" then 1160 else 880)
        local offset=math.floor((width-6-content)/2)
        local cw=if split then math.floor((content-gap)/2) else content
        local actions={{"left","Move left"},{"right","Move right"},{"up","Aim up"},{"down","Aim down"},{"jump","Jump"},{"attack","Attack"},{"heavy","Heavy attack"},{"special","Recovery"},{"guard","Guard"},{"Q","Ability 1"},{"E","Ability 2"},{"R","Ability 3"},{"T","Ability 4"},{"extra1","Extra ability"}}
        local keyboard=bindings and Input.KeyboardEnabled~=false
        local preview=layout and (all or selected=="controls")
        local pair=split and keyboard
        local keyWidth=if pair then cw else content
        local cols=if pair then 2 else math.clamp(math.floor(keyWidth/213),1,4)
        local keyH=if keyboard then 66+math.ceil(#actions/cols)*52 else 116
        local padWidth=if pair then cw else content
        local sampleH=if preview then (if pair then 129 else 172) else 0
        local padH=292+sampleH
        local cardH=if split then 260 else 278
        local lower=if all then (if split then 1 else 2)*(cardH+gap) else 0
        local keyY=lower+(if all and not pair then padH+gap else 0)
        local bodyH=if all then math.max(lower+padH,keyY+keyH)
            elseif selected=="keyboard" then keyH elseif selected=="controls" then padH else cardH
        local body=self:scroll("SettingsControls",x,top,width,self.h-top-6,bodyH+10)
        body.ScrollBarImageColor3=gold
        body.Selectable=false
        local targets={}
        local cancel,capturing,prompt
        local function connectFocus()
            local first
            for _,a in targets do
                local b=a.button
                if not b.Visible then continue end
                if not first or a.y<first.y or (a.y==first.y and a.x<first.x) then first=a end
                local up,down,left,right
                local u,d,l,r=math.huge,math.huge,math.huge,math.huge
                for _,other in targets do
                    if b==other.button or not other.button.Visible then continue end
                    local dx,dy=other.x-a.x,other.y-a.y
                    local horizontal=math.abs(dx)+math.abs(dy)*5
                    -- Crossing a centered toggle to the edge of a wide slider must stay in this panel.
                    local vertical=math.abs(dy)*4+math.abs(dx)+(if b.Parent==other.button.Parent then 0 else 5000)
                    if math.abs(dy)<46 then
                        if dx<0 and horizontal<l then left,l=other.button,horizontal end
                        if dx>0 and horizontal<r then right,r=other.button,horizontal end
                    elseif dy<0 and vertical<u then up,u=other.button,vertical
                    elseif dy>0 and vertical<d then down,d=other.button,vertical end
                end
                b.NextSelectionUp=up or activeTab
                b.NextSelectionDown=down or b
                b.NextSelectionLeft=left or activeTab
                b.NextSelectionRight=right or b
            end
            local back=self.root:FindFirstChild("Back")
            back.NextSelectionDown=activeTab
            local entry=if first then first.button else back
            for i,tab in navButtons do
                tab.NextSelectionUp=if rail then navButtons[i-1] or back else back
                tab.NextSelectionDown=if rail then navButtons[i+1] or entry else entry
                tab.NextSelectionLeft=if rail then back else navButtons[i-1] or tab
                tab.NextSelectionRight=if rail then entry else navButtons[i+1] or tab
            end
        end
        local function focusRow(host,yy,...)
            local line={...}
            local rowTop=host.Position.Y.Offset+yy
            for _,target in line do
                table.insert(targets,{button=target,y=rowTop,x=host.Position.X.Offset+target.Position.X.Offset+target.Size.X.Offset/2})
                target.SelectionGained:Connect(function()
                    self.params.settingsFocus=target.Name
                    local current=body.CanvasPosition.Y
                    local height=body.AbsoluteSize.Y
                    local desired=math.clamp(current,rowTop+54-math.max(58,height),rowTop-4)
                    body.CanvasPosition=Vector2.new(0,math.clamp(desired,0,math.max(0,bodyH+10-height)))
                end)
            end
        end
        local function card(name,title,key,index)
            local size=if index==4 then keyWidth elseif index==3 then padWidth else cw
            local right=(split and index==2) or (pair and index==3)
            local left=offset+(if right then cw+gap else 0)
            local row=if index==4 then keyY elseif index==3 then lower elseif index==2 and all and not split then cardH+gap else 0
            local h=if index==4 then keyH elseif index==3 then padH else cardH
            local host=rect(body,name,left,4+row,size,h,navy,.035)
            Ornament.frame(host,gold,false,true)
            icon(host,key,30,14,8)
            text(host,"Heading",title,52,5,size-67,36,21,paper,nil,true)
            rect(host,"Divider",14,44,size-28,1,gold,.4)
            return host,size
        end
        local function toggle(host,name,title,on,yy,change)
            local b=U.rect(U.make("TextButton",host,name,{Text="",AutoButtonColor=false,Selectable=true,BackgroundTransparency=1,BorderSizePixel=0}),12,yy,cw-24,48)
            focusRow(host,yy,b)
            text(b,name.."Name",title,5,0,cw-147,48,18,paper,nil,true)
            local state=text(b,name.."State","",cw-137,0,43,48,16,gold,center,true)
            local lens=rect(b,"Switch",cw-92,0,66,48,navy,1)
            local yes=Art.image(lens,"r2-toggle-on-256",true)
            local no=Art.image(lens,"r2-toggle-off-256",true)
            local function paint()
                state.Text=if on then "ON" else "OFF"
                state.TextColor3=if on then gold else muted
                yes.Visible=on
                no.Visible=not on
            end
            paint()
            b.Activated:Connect(function()
                if cancel then cancel() end
                on=not on
                change(on)
                paint()
                U.playUI("ui-click.wav")
            end)
        end
        -- Work in whole percentage points so the displayed value is also the committed value.
        local function slider(host,size,name,title,value,lo,hi,step,yy,commit)
            text(host,name.."Name",title,16,yy,size-106,26,18,paper,nil,true)
            local readout=border(rect(host,name.."Readout",size-84,yy,68,26,navy,.07),purple,5)
            local label=text(readout,name.."Value","",2,0,64,26,18,gold,center,true)
            local span=math.max(1,size-150)
            local track=U.round(rect(host,name.."Track",75,yy+46,span,8,rgb(51,71,101)),4)
            local fill=U.round(rect(track,"LiveFill",0,0,0,8,gold),4)
            U.grad(fill,paper,rgb(239,164,62),0)
            local knob=rect(host,name.."Thumb",0,yy+34,32,32,navy,1)
            Art.image(knob,"r2-slider-knob-ornate",true)
            local function paint(v)
                local at=span*(v-lo)/(hi-lo)
                label.Text=v.."%"
                fill.Size=UDim2.fromOffset(at,8)
                knob.Position=UDim2.fromOffset(59+at,yy+34)
            end
            local function apply(v)
                v=math.clamp(v,lo,hi)
                if value~=v then commit(v) value=v end
                paint(value)
            end
            paint(value)
            local function nudge(suffix,sign,at,delta)
                local b=control(host,name..suffix,sign,at,yy+26,48,48,function()
                    if cancel then cancel() end
                    if not self.settingSliderDrag then apply(value+delta) end
                end)
                b.TextColor3=gold
                b.TextLimit.MaxTextSize=27
                return b
            end
            focusRow(host,yy+26,nudge("Less","−",10,-step),nudge("More","+",size-58,step))
            local hit=U.rect(U.make("TextButton",host,name.."Drag",{Text="",AutoButtonColor=false,BackgroundTransparency=1,
                BorderSizePixel=0,Selectable=false,Active=true,ZIndex=host.ZIndex+4}),59,yy+26,size-118,48)
            hit.InputBegan:Connect(function(input)
                local touch=input.UserInputType==Enum.UserInputType.Touch
                if self.settingSliderDrag or (not touch and input.UserInputType~=Enum.UserInputType.MouseButton1) then return end
                if cancel then cancel() end
                local function previewValue(px)
                    local t=math.clamp((px-track.AbsolutePosition.X)/math.max(1,track.AbsoluteSize.X),0,1)
                    local v=lo+math.round(t*(hi-lo)/step)*step
                    paint(v)
                    return v
                end
                local current=previewValue(input.Position.X)
                body.ScrollingEnabled=false
                local links={}
                self.settingSliderDrag=links
                local function finish(cancelled)
                    if self.settingSliderDrag~=links then return end
                    for _,link in links do link:Disconnect() end
                    self.settingSliderDrag=nil
                    body.ScrollingEnabled=true
                    apply(if cancelled then value else current)
                end
                links[1]=Input.InputChanged:Connect(function(e)
                    if (touch and e==input) or (not touch and e.UserInputType==Enum.UserInputType.MouseMovement) then
                        current=previewValue(e.Position.X)
                    end
                end)
                links[2]=Input.InputEnded:Connect(function(e)
                    if (touch and e==input) or (not touch and e.UserInputType==Enum.UserInputType.MouseButton1) then
                        finish(e.UserInputState==Enum.UserInputState.Cancel)
                    end
                end)
                if Input.WindowFocusReleased then links[3]=Input.WindowFocusReleased:Connect(function() finish(true) end) end
            end)
        end
        if all or selected=="audio" then
            local audio=card("AudioCard","AUDIO","home-sound",1)
            if prefs then
                toggle(audio,"Mute","Master sound",not prefs.muted,47,function(on) prefs.muted=not on saveAudio() end)
                slider(audio,cw,"Music","Music",prefs.volume,0,100,10,96,function(v) prefs.volume=v saveAudio() end)
            else
                text(audio,"Unavailable","Music preferences are unavailable.",16,64,cw-32,74,16,muted)
            end
            slider(audio,cw,"Effects","Sound effects",math.round(Sound.getVolume()*100),0,100,10,174,function(v) Sound.setVolume(v/100) end)
        end
        if all or selected=="access" then
            local access=card("ComfortCard","ACCESSIBILITY","icon-shield",2)
            if app then
                toggle(access,"Shake","Screen shake",attr("ScreenShake",true),48,function(v) app:SetAttribute("ScreenShake",v) end)
                toggle(access,"Flashes","Reduce impact flashes",attr("ReducedFlashes",false),101,function(v) app:SetAttribute("ReducedFlashes",v) end)
                toggle(access,"Colorblind","Alternate damage colors",attr("ColorblindDamage",false),154,function(v) app:SetAttribute("ColorblindDamage",v) end)
                text(access,"Platform",if gui.ReducedMotionEnabled then "Roblox reduced motion blocks shake and limits flashes." else "Roblox reduced motion also limits these effects.",16,204,cw-32,cardH-214,16,muted)
            else
                text(access,"Platform","These controls are unavailable on this client.",16,60,cw-32,64,15,muted)
            end
        end
        if all or selected=="controls" then
            local pad,size=card("ControlsCard","TOUCH & GAMEPAD","icon-controller",3)
            local refresh
            if preview then
                -- Show the real stick and core attack layout, scaled together to fit the sample.
                local sample=rect(pad,"TouchPreview",12,289,size-24,sampleH-10,navy,.28)
                rect(sample,"Hairline",2,0,size-28,1,gold,.45)
                text(sample,"Heading","TOUCH PREVIEW",8,4,size-40,22,14,gold,center,true)
                local labels={stick="Move",attack="Attack",heavy="Heavy",guard="Guard",special="Rise",jump="Jump"}
                local colors={stick=U.blue,attack=U.brick,heavy=U.iris,guard=U.teal,special=gold,jump=muted}
                local circles={}
                for key,caption in labels do
                    local dot=border(rect(sample,"Sample_"..key,0,0,1,1,colors[key]),gold,128)
                    local label=text(dot,"Label",caption,0,0,1,1,13,navy,center,true)
                    label.Size=UDim2.fromScale(1,1)
                    circles[key]=dot
                end
                refresh=function()
                    local vw,vh=math.max(320,self.w),math.max(240,self.h)
                    local r=layout.layout(vw,vh,nil,nil,attr("TouchSize",1))
                    local usable=sampleH-44
                    local scale=math.min((size-40)/vw,usable/(vh-r.buttons.jump.y))
                    local fade=layout.decorTransparency(.18,attr("TouchOpacity",.83))
                    for key,dot in circles do
                        local box=if key=="stick" then r.stick else r.buttons[key]
                        dot.Size=UDim2.fromOffset(box.w*scale,box.h*scale)
                        dot.Position=UDim2.fromOffset((size-24-vw*scale)/2+box.x*scale,sampleH-17-(vh-box.y)*scale)
                        dot.BackgroundTransparency=fade
                        dot.Label.TextColor3=if fade>.39 then paper else navy
                        dot.Label.Visible=box.w*scale>=34
                    end
                end
                refresh()
            end
            if app then
                local function option(name,title,key,default,lo,hi,step,yy)
                    slider(pad,size,name,title,math.clamp(math.round(attr(key,default)*100),lo,hi),lo,hi,step,yy,function(v)
                        app:SetAttribute(key,v/100)
                        if refresh then refresh() end
                    end)
                end
                option("TouchSize","Touch button size","TouchSize",1,85,120,5,50)
                option("TouchOpacity","Touch opacity","TouchOpacity",.83,55,100,1,129)
                option("Deadzone","Gamepad deadzone","GamepadDeadzone",.14,10,30,2,208)
            else
                text(pad,"Platform","Touch and gamepad options are unavailable.",16,60,size-32,64,15,muted)
            end
        end
        if all or selected=="keyboard" then
            local holder=card("BindingCard","KEYBOARD REMAPPING",keyIcon,4)
            if not keyboard then
                text(holder,"Platform",if bindings then "Connect a keyboard and reopen Settings to remap keys." else "Keyboard remapping is unavailable on this client.",16,50,keyWidth-32,54,17,muted)
            else
                local bw=math.floor((keyWidth-24-(cols-1)*8)/cols)
                for i,item in actions do
                    local action,caption=item[1],item[2]
                    local left=12+(i-1)%cols*(bw+8)
                    local yy=52+math.floor((i-1)/cols)*52
                    local bind,reset,label,keycap,value
                    local function sync()
                        local custom=app:GetAttribute("Key_"..action)~=nil
                        local width=bw-(if custom then 54 else 0)
                        local keyW=math.clamp(math.floor(width*.36),55,84)
                        bind.Size=UDim2.fromOffset(width,48)
                        label.Size=UDim2.fromOffset(width-keyW-16,44)
                        U.rect(keycap,width-keyW-5,6,keyW,36)
                        value.Text=bindings.keyLabel(action)
                        value.TextColor3=if custom then green else paper
                        reset.Visible=custom
                        reset.Selectable=custom
                    end
                    local function change(key)
                        local ok,reason=bindings.setBinding(action,key)
                        if not ok then self:toast(reason or "Key not available") return end
                        local refocus=gui.SelectedObject==reset
                        sync()
                        connectFocus()
                        if refocus then gui.SelectedObject=bind end
                    end
                    bind=control(holder,"Bind_"..action,"",left,yy,bw,48,function()
                        local again=capturing==action
                        if cancel then cancel() end
                        if again then return end
                        value.Text="Cancel"
                        value.TextColor3=gold
                        capturing=action
                        cancel=function()
                            if self.settingKeyCapture then self.settingKeyCapture:Disconnect() self.settingKeyCapture=nil end
                            if prompt and self.notice==prompt then prompt:Destroy() self.notice=nil end
                            cancel,capturing,prompt=nil,nil,nil
                            sync()
                        end
                        self:toast("Press a key for "..caption..". Esc cancels.")
                        prompt=self.notice
                        self.settingKeyCapture=Input.InputBegan:Connect(function(e)
                            if e.UserInputType~=Enum.UserInputType.Keyboard or Input:GetFocusedTextBox() then return end
                            cancel()
                            if e.KeyCode~=Enum.KeyCode.Escape then change(e.KeyCode.Name) end
                        end)
                    end)
                    label=text(bind,"BindName"..i,caption,7,2,bw-70,44,16,paper,nil,true)
                    keycap=border(rect(bind,"Cap",0,0,1,1,navy,.05),gold,5)
                    value=text(keycap,"Key","",0,0,1,1,17,paper,center,true)
                    value.Size=UDim2.new(1,-4,1,0)
                    value.Position=UDim2.fromOffset(2,0)
                    reset=control(holder,"Reset_"..action,"Reset",left+bw-50,yy,50,48,function()
                        if cancel then cancel() end
                        change(nil)
                    end)
                    sync()
                    focusRow(holder,yy,bind,reset)
                end
            end
        end
        connectFocus()
        if Input.PreferredInput==Enum.PreferredInput.Gamepad then
            local name=self.params.settingsFocus
            local previous=name and body:FindFirstChild(name,true)
            gui.SelectedObject=if previous and previous.Visible then previous else activeTab
        end
    end
    function Menu:daily()
        local s=self.ctx.state
        local d=s.daily
        local y=self:head("DAILY REWARDS & QUESTS","Daily reset at midnight UTC")
        local w=math.min(1520,self.w-2*self.pad)-10
        if not d or d.unavailable then
            text(self.root,"Unavailable","Daily rewards are unavailable. Playing still earns normal progress.",(self.w-w)/2,y,w,60,16,muted)
            return
        end
        local mid=Enum.TextXAlignment.Center
        local light=rgb(255,218,132)
        local blue=rgb(95,186,255)
        local e=s.endgame
        local hasChest=e and not e.unavailable and e.chests and e.nextChestId
        local full=hasChest and e.chestCap and e.chests>=e.chestCap
        local wide=w>=884
        local split=wide or (w>=655 and self.h<510)
        local leftW=if split then math.floor(w*.565) else w
        local rightW=if split then w-leftW-14 else w
        local cols=if leftW>=496 then 7 else 4
        local available=self.h-y-6
        local chestH=if hasChest then (if w<465 then 126 else 108) else 0
        local gap=if hasChest then 12 else 0
        -- Bound the calendar by the artwork width. Spare height stays around the composition.
        local cw=(leftW-24-(cols-1)*6)/(if cols==7 then 7.26 else 4)
        local panelH=if cols==7 then math.clamp(available-chestH-gap-10,356,math.clamp(cw*2.22+217,375,454)) else 424
        local streakH=if split then panelH elseif cols==7 then 360 else 416
        local questH=if split then panelH else 356
        local content=(if split then panelH else streakH+questH+12)+chestH+gap+10
        local body=self:scroll("DailyList",(self.w-w)/2-5,y,w+10,available,math.max(content,available))
        local top=math.max(4,4+(available-content)/2)
        local function panelAt(name,x,yy,bw,bh)
            local host=rect(body,name,x,yy,bw,bh,navy,.06)
            Ornament.frame(host,gold,false,true)
            return host
        end
        local streak=panelAt("StreakCard",4,top,leftW,streakH)
        local nextDay=if d.streakClaimed then (if d.streak==0 then 7 else d.streak) else (d.streak or 0)+1
        local function heading(host,title,bw,key)
            icon(host,key,34,12,8)
            text(host,"Heading",title,51,8,bw-64,33,25,light,nil,true).Font=Enum.Font.Garamond
            rect(host,"Rule",12,44,bw-24,1,gold,.34)
        end
        local balance=e and not e.unavailable and type(e.gold)=="number"
        local wallet=if balance then math.clamp(leftW*.25,78,142) else 0
        heading(streak,"7-DAY STREAK",leftW-wallet,"daily-v2-256")
        if balance then
            local purse=border(rect(streak,"GoldBalance",leftW-wallet-10,11,wallet,28,navy),gold,14)
            icon(purse,"icon-gold-coin",26,3,1)
            text(purse,"Gold",e.gold,31,1,wallet-35,26,16,light,mid,true)
        end
        local days={
            {"100","GOLD","icon-gold-coin"},{"1 USE","XP BOOST","icon-bolt"},{"150","GOLD","icon-gold-coin"},
            {"STREAK","FRAME","icon-gift"},{"200","GOLD","icon-gold-coin"},{"2 USES","XP BOOST","icon-bolt"},
            {"1 TOKEN","+ CHEST","icon-hero-token"},
        }
        local claimedDays=nextDay-(if d.streakClaimed then 0 else 1)
        text(streak,"Current",claimedDays.." / 7 collected   ·   Missed days pause your streak",11,48,leftW-22,24,14,paper,mid)
        local function facet(host,x,y,size,tint)
            rect(host,"Facet",x-size/2,y-size/2,size,size,tint).Rotation=45
        end
        local tall=cols==7
        local ch=if tall then streakH-202 else (streakH-178)/2
        local rowTop=if tall then 89 else 77
        for i,reward in days do
            local complete=i<=claimedDays
            local today=i==nextDay and not complete
            local final=i==7
            local dw=if not final then cw elseif tall then cw*1.26 else 2*cw+6
            local raised=tall and (today or final)
            local dh=if raised then ch+12 else ch
            local x=12+(i-1)%cols*(cw+6)
            local yy=rowTop+math.floor((i-1)/cols)*(ch+6)-(if raised then 6 else 0)
            local edge=if complete then green elseif today then light elseif final then gold else rgb(182,151,99)
            local tint=if complete then rgb(23,93,82) elseif today then rgb(153,91,27) elseif final then rgb(91,49,121) else rgb(30,57,96)
            local day=U.round(rect(streak,"Day"..i,x,yy,dw,dh,Color3.new(1,1,1)),6)
            U.grad(day,tint,navy,90)
            local rim=U.make("UIStroke",day,"Rim",{Color=Color3.new(1,1,1),Thickness=if today or final then 2 else 1})
            U.grad(rim,edge,if today or final then gold else rgb(69,89,113),90)
            local inset=U.round(rect(day,"Inset",4,4,dw-8,dh-8,navy,1),4)
            U.line(inset,edge,1,if today or final then .34 else .68)
            local cap=if tall then 27 else 19
            local foot=if tall then 24 else 18
            local labelH=if tall then 42 else 30
            text(day,"DayLabel","DAY "..i,3,1,dw-6,cap,if tall then 16 else 13,if complete then green else paper,mid,true)
            rect(day,"Fillet",5,cap,dw-10,1,edge,.23)
            facet(day,dw/2,cap,5,edge)
            local artH=dh-cap-foot-labelH-8
            local sz=math.min(cw*.83,artH-4,94)
            local iconY=cap+4+(artH-sz)/2
            local cx=if final and not tall then dw*.33 else dw*.5
            local disk=U.round(rect(day,"Medallion",cx-sz/2,iconY,sz,sz,navy,.53),sz)
            U.line(disk,edge,1,.53)
            icon(day,reward[3],sz,cx-sz/2,iconY)
            if final and not tall then icon(day,"icon-chest",sz,dw*.67-sz/2,iconY) end
            local ty=cap+4+artH
            text(day,"Reward",reward[1],3,ty,dw-6,labelH*.55,if tall then 19 else 13,light,mid,true)
            text(day,"Kind",reward[2],3,ty+labelH*.55,dw-6,labelH*.45,if tall then 13 else 11,paper,mid,true)
            local ribbon=U.round(rect(day,"Ribbon",4,dh-foot-4,dw-8,foot,if complete then rgb(17,92,74) elseif today then light elseif final then rgb(83,47,117) else navy),4)
            local badge=if complete and dw>=62 then foot-2 else 0
            if badge>0 then icon(ribbon,"r3-calendar-cell-claimed",badge,0,1) end
            local status=if complete then "DONE" elseif today then "TODAY" elseif final then "BONUS" else "LATER"
            text(ribbon,"Status",status,badge,0,dw-8-badge,foot,12,if today then navy elseif complete then green elseif final then light else muted,mid,true)
        end
        local note=if full then "Chest storage full. Open a chest before claiming."
            elseif nextDay==4 then "Duplicate frame converts to 100 gold and 5 cosmetic shards."
            elseif d.streakClaimed then "Checked in for today. Return after midnight UTC."
            else "Day 7 includes a hero token and a chest."
        local footerH=if tall then 93 else 85
        local footer=rect(streak,"CheckInBand",11,streakH-footerH-8,leftW-22,footerH,navy,1)
        local bw=if leftW>=460 then math.min(leftW*.41,250) else math.min(leftW-24,224)
        local bx=if leftW>=460 then leftW-bw-17 else (leftW-bw)/2
        local by=if leftW>=460 then streakH-footerH/2-33 else streakH-61
        if leftW>=460 then
            local sz=math.min(footerH-16,66)
            local frameDay=nextDay==4 and not full
            local label=if full then "CHEST STORAGE" elseif frameDay then "STREAK FRAME" else "DAY 7 BONUS"
            icon(footer,if frameDay then "icon-gift" else "icon-chest",sz,3,(footerH-sz)/2)
            text(footer,"Milestone",label,sz+11,7,bx-sz-34,23,17,light,nil,true)
            local detail=if full or nextDay==4 then note else "1 hero token + 1 chest"
            text(footer,"StreakBonus",detail,sz+11,30,bx-sz-34,footerH-34,15,paper)
        else
            text(footer,"StreakBonus",note,2,0,leftW-26,29,13,gold,mid)
        end
        button(self,streak,"Claim_streak",if d.streakClaimed then "CHECKED IN" else "CHECK IN • DAY "..nextDay,
            bx,by,bw,50,not d.streakClaimed and function() self:send("claimDaily",{kind="streak"}) end or nil,true)
        local qy=if split then top else top+streakH+12
        local quest=panelAt("QuestCard",if split then leftW+18 else 4,qy,rightW,questH)
        heading(quest,"DAILY QUESTS",rightW,"icon-quest")
        local rows={
            {"wins","Win 3 battles",3,"1 token + 1 XP boost","icon-swords"},
            {"ringouts","Land 10 ringouts",10,"1 hero token","icon-bolt"},
            {"pvp","Play 1 PvP match",1,"1 hero token","icon-shield"},
        }
        local count=0
        local rh=(questH-94)/3
        for i,row in rows do
            local kind,name,need,reward,key=table.unpack(row)
            local claimed=d.claimed[kind]
            local value=d[kind]
            local ready=value>=need and not claimed
            if claimed then count+=1 end
            local rw=rightW-22
            local edge=if ready then light elseif claimed then green else rgb(87,125,173)
            local block=border(rect(quest,"Quest_"..kind,11,51+(i-1)*(rh+4),rw,rh,Color3.new(1,1,1)),edge,6)
            U.grad(block,if ready then rgb(71,55,38) elseif claimed then rgb(19,63,65) else rgb(22,46,78),navy,12)
            local sz=math.clamp(rw*.14,30,math.min(rh-14,68))
            local tx=if rw>=258 then sz+17 else 9
            if rw>=258 then
                local plate=U.round(rect(block,"QuestSeal",8,(rh-sz)/2,sz,sz,navy,.16),sz)
                U.line(plate,edge,1,.17)
                icon(plate,key,sz-6,3,3)
            end
            local btn=math.clamp(rw*.235,74,118)
            local width=rw-tx-btn-17
            local ty=(rh-72)/2
            text(block,"QuestName",name,tx,ty,width,24,18,paper,nil,true)
            if width>=158 then
                icon(block,"icon-hero-token",21,tx,ty+25)
                text(block,"Reward",reward,tx+25,ty+24,width-25,23,14,gold)
            else
                text(block,"Reward",reward,tx,ty+24,width,23,14,gold)
            end
            local mw=math.max(12,width-46)
            local meter=U.round(rect(block,"Progress",tx,ty+55,mw,10,navy),4)
            U.line(meter,edge,1,.3)
            local frac=math.clamp(value/need,0,1)
            if frac>0 then
                local fill=U.round(rect(meter,"Fill",0,0,mw*frac,10,Color3.new(1,1,1)),4)
                U.grad(fill,if claimed then green elseif ready then light else blue,if ready then gold else rgb(35,117,176),90)
            end
            if mw/need>8 then
                for k=1,need-1 do rect(meter,"Mark",mw*k/need-1,0,2,10,navy,.2) end
            end
            text(block,"Count",value.."/"..need,tx+mw+2,ty+48,44,24,14,paper,mid,true)
            button(self,block,"Claim_"..kind,if claimed then "CLAIMED" elseif ready then "CLAIM" else "IN PROGRESS",rw-btn-8,(rh-48)/2,btn,48,
                ready and function() self:send("claimDaily",{kind=kind}) end or nil,ready)
        end
        local boosts=s.shop and s.shop.xpBoost or 0
        text(quest,"BoostOwed","XP boosts   ·   "..boosts.." active   ·   "..(d.boostOwed or 0).." banked",8,questH-32,rightW-16,23,13,muted,mid)
        if hasChest then
            local chest=panelAt("ChestCard",4,qy+questH+gap,w,chestH)
            local large=w>=570
            local sz=if large then 86 else math.clamp(w*.15,36,64)
            local btn=math.clamp(w*.2,74,180)
            local tx=if large then 23 else sz+16
            local inventory=if large then math.max(140,w*.24) else 0
            local tw=w-tx-inventory-btn-30
            local x=if large then tx+tw+8 else 9
            icon(chest,"icon-chest",sz,x,(chestH-sz)/2)
            local title=if large then "DAILY BONUS CHEST" else "CHESTS   ·   "..e.chests
            text(chest,"ChestTitle",title,tx,10,tw,26,21,light,nil,true).Font=Enum.Font.Garamond
            local line=if full then "Storage full. Open a chest first." elseif count==3 then "All daily quests claimed" else "Claim all 3 quests for a bonus chest"
            text(chest,"ChestDetail",line,tx,36,tw,chestH-74,15,paper)
            local mw=math.max(22,tw-49)
            local cy=chestH-26
            rect(chest,"Track",tx,cy-3,mw,6,rgb(45,69,100))
            for i=1,3 do
                local edge=if i<=count then light else rgb(89,119,161)
                rect(chest,"ClaimStep"..i,tx+(i-1)*mw/3,cy-3,mw/3,6,edge)
                facet(chest,tx+i*mw/3-5,cy,11,edge)
            end
            text(chest,"QuestCount",count.."/3",tx+mw+4,cy-12,43,24,15,light,mid,true)
            if large then
                local iw=inventory-sz-8
                text(chest,"InventoryTitle","CHESTS",x+sz+2,chestH/2-24,iw,20,14,muted,mid,true)
                local stock=if e.chestCap then e.chests.." / "..e.chestCap else tostring(e.chests)
                text(chest,"ChestStock",stock,x+sz+2,chestH/2-4,iw,29,22,light,mid,true)
            end
            button(self,chest,"OpenChest","OPEN",w-btn-13,(chestH-50)/2,btn,50,
                e.chests>0 and function() self:send("claimChest",{id=e.nextChestId}) end or nil,true)
        end
    end

    function Menu:patchNotes()
        local y=self:head("PATCH NOTES","Current private build")
        local state=self.ctx.state
        local gui=game:GetService("GuiService")
        local w=self.w-2*self.pad
        local width=math.min(w-14,1470)
        local left=math.floor((w-6-width)/2)
        local gap=12
        local wide=width>=906 and self.h>=488
        local phone=width<555
        local colW=if wide then math.floor((width-2*gap)/3) else width
        local heroH=if phone then 230 else math.clamp(math.floor(self.h*.30),200,279)
        local cardH=if wide then math.clamp(self.h-y-heroH-36,353,453) elseif phone then 354 else 226
        local total=heroH+gap+(if wide then cardH else 3*cardH+2*gap)+12
        local viewport=self.h-y-6
        local sc=self:scroll("PatchNotesList",self.pad,y,w,viewport,total)
        sc.ScrollBarImageColor3=gold
        sc.Selectable=false
        local center=Enum.TextXAlignment.Center
        local function plate(name,x,top,size,h)
            local f=rect(sc,name,x,top,size,h,navy,.035)
            Ornament.frame(f,gold,false,true)
            return f
        end
        local function fade(host,angle,first,last)
            local shade=box(host,"Contrast",navy)
            U.make("UIGradient",shade,"Fade",{Rotation=angle,Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,first),NumberSequenceKeypoint.new(.43,first+.04),
                NumberSequenceKeypoint.new(1,last),
            })})
        end
        local function link(parent,name,label,x,top,size,page,featured,params)
            local b=button(self,parent,name,label,x,top,size,50,function()
                self.params.patchFocus=name
                self:go(page,params)
            end,featured)
            b.Title.TextLimit.MaxTextSize=18
            b.SelectionGained:Connect(function()
                self.params.patchFocus=name
                local bottom=parent.Position.Y.Offset+parent.Size.Y.Offset
                local target=if parent.Position.Y.Offset<viewport and bottom<=viewport then 0 else bottom+5-viewport
                sc.CanvasPosition=Vector2.new(0,math.clamp(target,0,math.max(0,total-viewport)))
            end)
            return b
        end
        local banner=plate("CampaignFeature",left,4,width,heroH)
        local artX=if phone then 7 else math.floor(width*.43)
        local image=rect(banner,"WorldMap",artX,7,width-artX-7,heroH-14,navy,1)
        local painting=Art.image(image,"campaign-world-final")
        painting.ZIndex=1
        -- Keep the right-hand landscape bright. Text contrast is local to its
        -- own content area rather than one opaque full-banner veil.
        local shade=box(image,"CampaignLandscapeFade",navy,1)
        shade.ZIndex=2
        shade.BackgroundTransparency=0
        U.make("UIGradient",shade,"Fade",{
            Rotation=0,Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,if phone then .3 else .08),
                NumberSequenceKeypoint.new(.42,if phone then .42 else .60),
                NumberSequenceKeypoint.new(1,if phone then .58 else 1),
            })
        })
        local inset=if phone then 16 else 24
        local copy=if phone then width-2*inset else math.floor(width*.67)-inset
        local headline=if phone then 53 else 56
        local count=#Stage.regions*5
        local clears=C.regionalClears(state)
        local current=Stage.regionalNode(clears+1)
        text(banner,"Section","CAMPAIGN",inset,14,copy,20,16,gold,nil,true)
        local title=text(banner,"Headline",#Stage.regions.." REGIONS  ·  "..count.." BATTLES",inset,37,copy,headline,if phone then 31 else 51,paper,nil,true)
        title.Font=Enum.Font.Garamond
        title.TextLimit.MinTextSize=20
        local summary=text(banner,"Summary","Each region has five battles. Replay any cleared stage.",inset,39+headline,copy,heroH-112-headline,if phone then 17 else 20,paper)
        summary.TextLimit.MinTextSize=if phone then 15 else 17
        local worldW=if phone then math.min(170,math.floor(copy*.59)) else 190
        local world=link(banner,"PatchWorld","WORLD MAP",inset,heroH-65,worldW,"campaign",true)
        if phone then
            text(banner,"CampaignProgress",clears.." / "..count.."\nCLEARED",inset+worldW+5,heroH-65,copy-worldW-5,50,15,gold,center,true)
        else
            local progressW=math.min(width-inset*2-worldW-16,410)
            local progress=rect(banner,"Progress",inset+worldW+16,heroH-65,progressW,50,navy,.26)
            U.round(progress,6)
            text(progress,"CampaignProgress",clears.." / "..count.." CLEARED",10,2,progressW-20,21,15,gold,nil,true)
            text(progress,"NextStage",if current then "Next  ·  "..current.region.."  /  "..current.name else "All regional battles cleared",10,23,progressW-20,24,17,paper,nil,true)
        end

        local hero
        for _,code in C.masteryOrder do
            if own(state,code) then hero=code break end
        end
        local available=hero and state.endgame and state.endgame.masteryAvailable==true
        local device=if Input.PreferredInput==Enum.PreferredInput.Gamepad then "GAMEPAD" elseif Input.PreferredInput==Enum.PreferredInput.Touch then "TOUCH" else "KEYBOARD"
        local keys=controlMap(device,hero and Kits.get(hero) or {})
        local rows={
            {1,"HERO MASTERY",#C.masteryDefinitions.." trials across "..#C.masteryOrder.." heroes. Practice combos and ringouts.",
                if available then "MASTERY TRIALS" else "SOLO CHALLENGES",if available then "mastery" else "endgameInfo"},
            {3,device.." CONTROLS","Remap keys and adjust touch controls or the gamepad deadzone.","SETTINGS","settings"},
            {2,"TRAINING",Stage.trainingCount.." arenas for practice. View moves with labels for your device.","TRAINING","maps"},
        }
        local links={}
        for i,row in rows do
            local index=row[1]
            local x=left+(if wide then (i-1)*(colW+gap) else 0)
            local top=4+heroH+gap+(if wide then 0 else (i-1)*(cardH+gap))
            local card=plate("Patch"..index,x,top,colW,cardH)
            local stack=wide or phone
            local artW=if stack then colW-24 else math.min(320,math.floor(colW*.38))
            local artH=if stack then cardH-201 else cardH-24
            local mount=rect(card,"Illustration",12,12,artW,artH,navy,.09)
            if index==1 then
                if hero then
                    local side=math.min(artH,math.floor(artW*.61))
                    local portrait=rect(mount,"Featured",artW-side,(artH-side)/2,side,side,navy,1)
                    Art.image(portrait,Art.key(hero),true)
                    fade(mount,0,.02,1)
                    local heroW=math.floor(artW*.49)
                    text(mount,"FeaturedHero",C.names[hero],9,artH*.16,heroW,artH*.42,23,paper,nil,true)
                    text(mount,"TrialCount",#C.masteryByHero[hero].." TRIALS",9,artH*.61,heroW,25,16,gold,nil,true)
                else
                    Art.image(mount,"r2-swords-512",true)
                end
            elseif index==2 then
                Art.image(mount,mapKeys[1])
                local bar=rect(mount,"Caption",0,artH-39,artW,39,navy,.13)
                text(bar,"Stage",Stage.names[1],10,1,artW-20,37,20,paper,nil,true)
            else
                local line=math.floor(artH/3)
                local bindingRows={{"Jump",keys.jump,"r3-air-attack-256"},{"Guard",keys.guard,"r3-guard-parry-256"},{"Recovery",keys.recover,"r3-recovery-256"}}
                for j,info in bindingRows do
                    local yy=(j-1)*line
                    local h=math.min(48,line-5)
                    local pill=math.floor(artW*.36)
                    icon(mount,info[3],h,3,yy+(line-h)/2)
                    text(mount,"Action"..j,info[1],h+7,yy,artW-h-pill-14,line,17,paper,nil,true)
                    local cap=border(rect(mount,"Keycap"..j,artW-pill-3,yy+(line-34)/2,pill,34,panel,.05),gold,5)
                    text(cap,"CurrentBinding",info[2],4,0,pill-8,34,17,gold,center,true)
                end
            end
            local tx=if stack then 16 else artW+26
            local titleY=if stack then artH+18 else 14
            local copyW=colW-tx-16
            text(card,"PatchTitle",row[2],tx,titleY,copyW,31,22,gold,nil,true)
            local desc=text(card,"PatchDetail",row[3],tx,titleY+35,copyW,cardH-titleY-105,19,paper)
            desc.TextLimit.MinTextSize=if colW<282 then 15 else 17
            desc.TextYAlignment=Enum.TextYAlignment.Top
            links[i]=link(card,"PatchLink"..index,row[4],tx,cardH-64,copyW,row[5],false,if index==1 and available then {hero=hero} else nil)
        end
        local back=self.root:FindFirstChild("Back")
        back.NextSelectionDown=world
        world.NextSelectionUp=back
        world.NextSelectionDown=links[1]
        for i,b in links do
            b.NextSelectionLeft=links[i-1] or world
            b.NextSelectionRight=links[i+1] or b
            b.NextSelectionUp=if wide then world else links[i-1] or world
            b.NextSelectionDown=if wide then b else links[i+1] or b
        end
        if Input.PreferredInput==Enum.PreferredInput.Gamepad then
            local name=self.params.patchFocus
            gui.SelectedObject=(name and sc:FindFirstChild(name,true)) or world
        end
    end
    function Menu:endgameInfo()
        local s=self.ctx.state
        local e=s.endgame or {}
        local center=Enum.TextXAlignment.Center
        local count,total=0,#C.masteryDefinitions
        for _,d in C.masteryDefinitions do
            if s.masteryMedals and medalNames[s.masteryMedals[d.key]] then count+=1 end
        end
        local lead
        for _,code in C.masteryOrder do
            if own(s,code) then lead=code break end
        end
        local canChoose=e.masteryAvailable==true and lead~=nil
        local ready=e.unlocked==true and C.endgameUnlocked(s)
        local campaign=cleared(s)
        local regionsDone=C.regionalClears(s)
        local y=self:head("SOLO CHALLENGES","Mastery Trials  ·  "..count.." / "..total.." complete")
        local w=self.w-self.pad*2
        local view=self.h-y-6
        local cols=if not self.portrait and (w>=870 or (view<400 and w>=600)) then 4 elseif w>=320 then 2 else 1
        local rows=4/cols
        local gap=if w<680 then 8 else 14
        local cw=math.min(430,math.floor((w-12-gap*(cols-1))/cols))
        local left=math.floor((w-6-cols*cw-gap*(cols-1))/2)
        local compact=cw<206 or view<320
        local foot=if compact then 114 else 134
        local low=math.max(if compact then 218 else 276,foot+math.floor(cw*.69))
        local high=math.min(if cols==4 then 590 else 406,foot+math.floor(cw*1.18))
        local stripH=if cols==4 and view>=510 then math.clamp(math.floor(view*.155),80,110) else 0
        local extra=if stripH>0 then stripH+gap else 0
        local cardH=math.clamp(math.floor((view-10-extra-(rows-1)*gap)/rows),low,high)
        local content=rows*cardH+(rows-1)*gap+extra
        local body=self:scroll("ChallengeModes",self.pad,y,w,view,content+10)
        local top=math.max(5,math.floor((view-content)/2))
        local definitions={
            boss={"Boss Rush","r2-boss-crown",rgb(241,120,85)},
            survival={"Survival","r2-shield-512",rgb(108,208,229)},
            challenge={"Challenge","graded-padlock-512",rgb(151,184,247)},
            mastery={"Mastery Trials","r2-trophy-256",Ornament.palette.light},
        }
        -- Put the one supported route in the first viewport on stacked layouts.
        local order=if cols==4 then {"boss","survival","challenge","mastery"} else {"mastery","boss","survival","challenge"}
        for i,key in order do
            local style=definitions[key]
            local accent=style[3]
            local pilot=key=="mastery"
            local preview=key=="boss" or key=="survival"
            local def=preview and e.modes and e.modes[key]
            local x=left+((i-1)%cols)*(cw+gap)
            local yy=top+math.floor((i-1)/cols)*(cardH+gap)
            local card=rect(body,"Challenge_"..key,x,yy,cw,cardH,navy)
            Ornament.frame(card,if pilot and canChoose then Ornament.palette.light else gold,false,true)
            local pw,ph=cw-14,cardH-foot-7
            local art=rect(card,"Arena",7,7,pw,ph,navy,1)
            local scene="m6-mode-"..key
            local stage=def and Stage.names[def.stage] and mapKeys[def.stage]
            -- Dedicated paintings sit over the approved fallback only during a slow fetch.
            local fallback=stage or (pilot and lead and Art.key(lead)) or mapKeys[13]
            local painting=Art.id(scene) and Art.image(art,scene)
            if not painting or not painting.IsLoaded then
                local backing=Art.image(art,fallback)
                if painting then
                    local function sync()
                        backing.Visible=not painting.IsLoaded
                    end
                    painting:GetPropertyChangedSignal("IsLoaded"):Connect(sync)
                    sync()
                end
            end
            local fade=U.box(art,"Vignette",navy)
            U.make("UIGradient",fade,"Falloff",{Rotation=90,Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,.82),NumberSequenceKeypoint.new(.28,1),
                NumberSequenceKeypoint.new(.58,1),NumberSequenceKeypoint.new(.87,.18),
                NumberSequenceKeypoint.new(1,0)})})
            if key=="challenge" and not painting then
                local sealSize=math.max(48,math.floor(math.min(pw*.55,ph*.55)))
                local seal=rect(art,"UnavailableSeal",math.floor((pw-sealSize)/2),math.floor((ph-sealSize)/2)-8,sealSize,sealSize,navy,.13)
                U.round(seal,sealSize/2)
                U.line(seal,accent,2,.15)
                Art.image(rect(seal,"Emblem",7,7,sealSize-14,sealSize-14,navy,1),style[2],true)
            end
            local size=math.clamp(math.floor(math.min(ph*.28,pw*.20)),22,42)
            local badge=rect(art,"ModeSeal",6,6,size,size,navy,.06)
            U.round(badge,size/2)
            U.line(badge,gold,1.6,.08)
            Art.image(rect(badge,"Emblem",3,3,size-6,size-6,navy,1),style[2],true)
            if preview then
                local tagW=math.min(pw-size-21,94)
                local tag=rect(art,"PreviewSeal",pw-tagW-5,7,tagW,22,navy,.08)
                U.round(tag,4)
                U.line(tag,accent,1,.24)
                text(tag,"Availability","PREVIEW",3,0,tagW-6,22,13,accent,center,true)
            end
            local name=if def then def.name else style[1]
            local titleH=math.clamp(math.floor(ph*.24),26,50)
            local title=text(art,"ModeName",string.upper(name),3,ph-titleH-3,pw-6,titleH,
                if compact then 23 else 32,Ornament.palette.light,center,true)
            title.Font=Enum.Font.Garamond
            title.TextStrokeColor3=navy
            title.TextStrokeTransparency=.32
            local ty=cardH-foot
            local rule=rect(card,"Fillet",7,ty,pw,2,accent)
            U.make("UIGradient",rule,"Etching",{Transparency=NumberSequence.new({
                NumberSequenceKeypoint.new(0,.95),NumberSequenceKeypoint.new(.5,0),NumberSequenceKeypoint.new(1,.95)})})
            local gem=rect(card,"Facet",cw/2-3,ty-2,6,6,gold)
            gem.Rotation=45
            local info,gate,status
            if pilot then
                info=total.." trials  ·  "..#C.masteryOrder.." heroes"
                gate=if not lead then "Unlock a featured hero" elseif e.masteryAvailable~=true then "Trials unavailable" else "Medals and cosmetic badges"
                status=if canChoose then "VIEW TRIALS" elseif e.masteryAvailable~=true then "UNAVAILABLE" else "LOCKED"
            elseif preview then
                info=if def then def.waves.." waves  ·  "..math.floor(def.timeLimit/60).." min" else "Mode details unavailable"
                gate=if not ready then campaign.."/15 campaign or "..regionsDone.."/75 regional"
                    elseif e.unavailable then "Progress unavailable" else "Campaign gate cleared"
                status=if not ready then "LOCKED" elseif not e.modesAvailable or e.unavailable then "NOT RELEASED" else "PREVIEW ONLY"
            else
                info="No active challenge"
                gate=if canChoose then "Try Mastery Trials" else "No entry available"
                status="UNAVAILABLE"
            end
            local lineY=ty+6
            local rowH=if compact then 19 else 28
            text(card,"ChallengeInfo",info,8,lineY,cw-16,rowH,if compact then 13 else 18,paper,center,true)
            text(card,"Gate",gate,9,lineY+rowH,cw-18,cardH-60-lineY-rowH,if compact then 12 else 15,muted,center)
            local active=pilot and canChoose
            local bw=math.min(cw-20,230)
            button(self,card,"ChallengeStatus",status,(cw-bw)/2,cardH-58,bw,48,active and function()
                self:go("mastery")
            end or nil,active)
        end
        if stripH>0 then
            local span=cols*cw+(cols-1)*gap
            local summary=rect(body,"MasteryProgress",left,top+cardH+gap,span,stripH,navy)
            Ornament.frame(summary,gold,false,true)
            local titleW=math.floor(span*.24)
            text(summary,"SummaryTitle","MASTERY",12,stripH*.14,titleW-24,stripH*.38,24,gold,center,true).Font=Enum.Font.Garamond
            text(summary,"SummaryCount",count.." / "..total.." trials complete",12,stripH*.53,titleW-24,stripH*.30,15,paper,center)
            local slot=(span-titleW-10)/#C.masteryOrder
            for i,code in C.masteryOrder do
                local x=titleW+(i-1)*slot
                local size=stripH-24
                local owned=own(s,code)
                rect(summary,"Divider",x,12,1,size,gold,.48)
                local photo=rect(summary,"Hero",x+12,12,size,size,panel)
                U.line(photo,gold,1,.35)
                if owned then Art.image(photo,Art.key(code)) else
                    silhouette(photo,code)
                    photo.BackgroundTransparency=0
                    photo.BackgroundColor3=rgb(86,102,133)
                    icon(photo,"icon-lock",size*.4,size*.56,size*.56)
                end
                local tx=x+size+22
                local tw=slot-size-30
                text(summary,"Name",if owned then C.names[code] else "LOCKED",tx,stripH*.17,tw,stripH*.35,20,paper,nil,true).Font=Enum.Font.Garamond
                if owned then
                    local trials=C.masteryByHero[code]
                    local step=math.min(24,tw/#trials)
                    for j,d in trials do
                        local complete=s.masteryMedals and medalNames[s.masteryMedals[d.key]]
                        local mark=rect(summary,"TrialMark",tx+(j-1)*step,stripH*.62,step-4,6,if complete then gold else rgb(58,80,107))
                        U.round(mark,3)
                    end
                else
                    text(summary,"UnlockLevel","Level "..C.levels[code],tx,stripH*.52,tw,stripH*.30,14,muted)
                end
            end
        end
    end
    function Menu:mastery()
        local s=self.ctx.state
        local available=s.endgame and s.endgame.masteryAvailable==true
        local hero=self.params.hero
        if not own(s,hero) or not C.masteryByHero[hero] then
            hero=nil
            for _,code in C.masteryOrder do
                if own(s,code) then hero=code break end
            end
        end
        self.params.hero=hero
        local medals,records=s.masteryMedals or {},s.masteryTimes or {}
        local trials=hero and C.masteryByHero[hero]
        local y=self:head("MASTERY TRIALS","Clear all seven trials with a hero to earn a cosmetic badge")
        local w=self.w-2*self.pad
        local span=math.min(1120,w-12)
        local left=math.floor((w-span-6)/2)
        local gap=if span<560 then 6 else 12
        local stack=span<276
        local cardW=if stack then span else (span-gap*(#C.masteryOrder-1))/#C.masteryOrder
        local small=not stack and cardW<172
        local short=self.h<465
        local cardH=if small then 126 elseif short or stack then 76 else 118
        local rowH=if span<400 then 162 elseif span<600 then 132 elseif short then 104 else 114
        local start=(cardH+gap)*(if stack then #C.masteryOrder else 1)+6
        local n=if available and trials then #trials else 0
        local body=self:scroll("MasteryList",self.pad,y,w,self.h-y-6,start+math.max(68,n*(rowH+gap)))
        for i,code in C.masteryOrder do
            local owned=own(s,code)
            local selected=code==hero
            local cx=if stack then left else left+(i-1)*(cardW+gap)
            local cy=if stack then 5+(i-1)*(cardH+gap) else 5
            local card=rect(body,"MasteryHero_"..code,cx,cy,cardW,cardH,navy)
            Ornament.frame(card,if selected then Ornament.palette.light else muted,not owned,selected)
            local size=if small then math.min(58,cardW-14) else math.min(cardH-14,cardW*.36)
            local x=if small then (cardW-size)/2 else 7
            local photo=rect(card,"PortraitWindow",x,if small then 8 else (cardH-size)/2,size,size,panel)
            if owned then
                Art.image(photo,Art.key(code))
            else
                silhouette(photo,code)
                icon(photo,"icon-lock",size*.5,size*.25,size*.25)
            end
            U.line(photo,if selected then gold else muted,1,.32)
            local completed=0
            for _,trial in C.masteryByHero[code] do
                if medalNames[medals[trial.key]] then completed+=1 end
            end
            local bx=if small then 6 else size+11
            local label=if owned then C.names[code] else "LOCKED"
            local progress=if owned then completed.." / "..#C.masteryByHero[code] else "Lv. "..C.levels[code]
            button(self,card,"ChooseMasteryHero",label,bx,if small then cardH-55 else (cardH-54)/2,
                cardW-bx-6,if small then 48 else 54,owned and available and function()
                    if self.pending or hero==code then return end
                    self.params.hero=code
                    body.CanvasPosition=Vector2.zero
                    self:draw()
                end or nil,selected,progress)
        end
        if not available or not trials then
            local reason=if not available then "Mastery Trials are unavailable." else "Unlock a featured hero to begin mastery."
            text(body,"Unavailable",reason,left,start,span,60,16,paper,Enum.TextXAlignment.Center)
            return
        end
        local medalColors={rgb(235,161,107),rgb(210,227,249),gold,rgb(134,237,255)}
        for i,d in trials do
            local rank=medals[d.key] or 0
            local tint=medalColors[rank] or muted
            local card=rect(body,"MasteryTrial_"..d.key,left,start+(i-1)*(rowH+gap),span,rowH,navy)
            Ornament.frame(card,if rank>0 then tint else purple,false,false)
            local narrow=span<400
            local btnW=math.clamp(span*.2,74,148)
            local bx=span-btnW-11
            local by=if narrow then rowH-58 else (rowH-48)/2
            local tx=if span>=600 then 86 else 12
            if span>=600 then
                local seal=rect(card,"TrialSeal",14,(rowH-58)/2,58,58,panel)
                U.round(seal,29)
                U.line(seal,tint,1.5,.15)
                local glyph=if rank>0 then "icon-trophy" elseif d.kind=="targets" then "icon-target"
                    elseif d.kind=="survive" then "icon-shield" elseif d.kind=="signature" then "icon-bolt"
                    elseif d.kind=="traverse" or d.kind=="triplejump" then "icon-up" else "icon-swords"
                icon(seal,glyph,40,9,9)
            end
            local tw=(if narrow then span-12 else bx-8)-tx
            local title=string.format("%02d   %s",i,d.name)
            text(card,"TrialName",title,tx,8,tw,27,22,gold,nil,true).Font=Enum.Font.Garamond
            local goalH=if narrow then 60 else rowH-72
            text(card,"TrialGoal",d.tip,tx,36,tw,goalH,16,paper)
            local best=records[d.key]
            local record=medalNames[rank] or "NOT COMPLETED"
            if best then record..=string.format("  ·  %.2fs",best/1000) end
            local detailW=bx-8-tx
            local recordY=if narrow then by else rowH-35
            local details=if narrow then record else record.."   ·   "..d.limit.."s limit"
            text(card,"TrialBest",details,tx,recordY,detailW,if narrow then 25 else 26,14,tint,nil,true)
            if narrow then text(card,"Limit",d.limit.."s limit",tx,by+26,detailW,22,13,muted) end
            button(self,card,"PlayMasteryTrial","PLAY",bx,by,btnW,48,function()
                local current=self.ctx.state
                if current and current.endgame and current.endgame.masteryAvailable==true and own(current,d.hero) and self.params.hero==d.hero then
                    self:send("mastery",{key=d.key})
                end
            end,true)
        end
    end
    function Menu:howToPlay()
        local w=self.w-2*self.pad
        local center=Enum.TextXAlignment.Center
        local team=teamFor(self.ctx.state,"training")
        local code=team[1]
        local kit=Kits.get(code)
        local gamepad=Input.PreferredInput==Enum.PreferredInput.Gamepad
        local device=self.params.device or (if gamepad then "GAMEPAD" elseif Input.PreferredInput==Enum.PreferredInput.Touch then "TOUCH" else "KEYBOARD")
        local c=controlMap(device,kit)
        if device=="TOUCH" and code=="Vesp" then c.attack,c.heavy="SPARK","HALO" end
        local steps={
            {"MOVE","Find your footing","Move left or right. Stay near the center for room to recover.",
                1,"Move",if device=="KEYBOARD" then c.side else c.move},
            {"JUMP","Reach a platform","Jump again in midair to go higher. Save a jump to return.",
                2,"Jump",c.jump,"Total jumps",tostring(kit.jumps)},
            {"ATTACK","Build damage","Tap to attack. Rivals fly farther as their damage rises.",
                3,"Attack",c.attack,"Heavy",c.heavy},
            {"LAUNCH","Send rivals flying","On the ground, aim toward the edge as you tap heavy.",
                5,"Aim sideways",c.side,"Tap heavy",c.heavy},
            {"RECOVER","Return to the stage","Steer toward the ledge. Rise once before landing. Guard to block.",
                7,"Rise",c.recover,"Guard",c.guard},
        }
        local step=math.clamp(self.params.step or 1,1,#steps)
        self.params.step=step
        local lesson=steps[step]
        local compact=not self.portrait and w>=512 and self.h<537
        local y=if compact then 2 else self:head("HOW TO PLAY","Step "..step.." of "..#steps.."  ·  Controls for "..(C.names[code] or code))
        local viewport=self.h-y-60
        local width=math.min(w-12,1420)
        local wide=width>=715 and viewport>=412 and not self.portrait
        local side=not wide and not self.portrait and width>=500
        local rail=if wide then math.clamp(width*.25,212,312) else 0
        local inputH=if side then 54 elseif viewport<500 then 55 elseif wide then 82 else 86
        local tabH=48
        local navH=if wide then 0 else 56
        local tipH=if wide then math.clamp(viewport*.24,131,171) elseif side then math.clamp(viewport-184,72,110) elseif viewport<500 then 92 else 126
        local infoH=inputH+tabH+16
        local navGap=if wide then 14 else 0
        local sceneW,sceneH,mainW,contentH
        if wide then
            -- Reserve actual space for the five targets and the full tip.
            mainW=math.min(width-rail-navGap,(viewport-infoH-18)*16/9+12)
            sceneW=mainW-12
            sceneH=sceneW*9/16
            contentH=math.max(sceneH+infoH+8,tipH+5*54)
            width=mainW+rail+navGap
        elseif side then
            sceneH=math.min(width*.52*9/16,math.max(130,viewport-navH-10))
            sceneW=sceneH*16/9
            mainW=width-sceneW-14
            contentH=navH+math.max(sceneH,tipH+infoH)
        else
            mainW=width
            sceneW=width-12
            sceneH=sceneW*9/16
            contentH=navH+sceneH+tipH+infoH+8
        end
        local sc=self:scroll("HelpGuide",self.pad,y,w,viewport,math.max(viewport,contentH+10))
        sc.ScrollBarImageColor3=gold
        local x=(w-width)/2-2
        local top=math.max(4,(viewport-contentH)/2)
        local bodyY=top+navH
        local bodyH=contentH-navH
        local bodyX=if side then x+sceneW+14 else x+rail+navGap
        local function choose(i)
            self.params.step=i
            sc.CanvasPosition=Vector2.zero
            self:draw()
        end
        -- Keep live labels inside a continuous plate, away from decorative end caps.
        local function tab(host,name,tx,ty,tw,th,selected,callback)
            local b=U.rect(U.make("TextButton",host,name,{Text="",BackgroundColor3=Color3.new(1,1,1),
                BorderSizePixel=0,Selectable=true,AutoButtonColor=true}),tx,ty,tw,th)
            U.round(b,7)
            U.grad(b,if selected then rgb(255,222,143) else rgb(27,50,79),
                if selected then rgb(223,146,50) else navy,90)
            U.line(b,if selected then paper else gold,if selected then 2 else 1,if selected then .05 else .35)
            b.Activated:Connect(function()
                if self.dead or not self.lobby then return end
                U.playUI(U.buttonCue(name,false))
                callback()
            end)
            return b
        end
        local stride=if wide then (contentH-tipH-6)/5 else 0
        for i,data in steps do
            local tw=if wide then rail else (width-20)/5
            local th=if wide then stride-5 else 48
            local b=tab(sc,"HelpStep"..i,if wide then x else x+(i-1)*(tw+5),top+(i-1)*stride,tw,th,i==step,function() choose(i) end)
            local ink=if i==step then navy else paper
            if wide then
                local size=math.min(42,th-14)
                local badge=rect(b,"StepBadge",10,(th-size)/2,size,size,navy,.04)
                U.round(badge,size/2)
                U.line(badge,gold,1.5,.12)
                text(badge,"Index",i,1,0,size-2,size,21,gold,center,true)
                local sub=th>=64
                local left=size+22
                text(b,"Title",data[1],left,if sub then 6 else 0,tw-left-8,if sub then th*.48 else th,21,ink,nil,true)
                if sub then text(b,"Lesson",data[2],left,th*.51,tw-left-8,th*.36,15,if i==step then navy else muted) end
            else
                text(b,"Title",if tw<83 then tostring(i) else data[1],3,0,tw-6,th,if tw<83 then 21 else 16,ink,center,true)
            end
        end
        local body=rect(sc,"HelpDetail",bodyX,bodyY,mainW,bodyH,navy,.02)
        Ornament.frame(body,gold,false,true)
        local tip=if wide then border(rect(sc,"HelpTip",x,top+contentH-tipH,rail,tipH,navy,.03),gold,7) else body
        local copyY=if wide or side then 0 else sceneH+6
        local copyW=if wide then rail else mainW
        local titleH=if side then 25 elseif tipH<100 then 30 else 43
        text(tip,"StepTitle",if compact then lesson[1].."  ·  "..(C.names[code] or code) else lesson[1],12,copyY+5,copyW-24,titleH,if side then 21 else 34,Ornament.palette.light,nil,true).Font=Enum.Font.Garamond
        text(tip,"Tip",lesson[3],12,copyY+titleH+4,copyW-24,tipH-titleH-9,if side then 16 else 18,paper)
        local scene=rect(if side then sc else body,"ArenaGuide",if side then x else 6,
            if side then bodyY+(bodyH-sceneH)/2 else 6,sceneW,sceneH,navy,1)
        U.line(scene,gold,1,.3)
        local key="m6-guide-"..string.lower(lesson[1])
        local illustration=if Art.id(key) then Art.image(scene,key,false) else nil
        -- If the new artwork is unbound or still loading, draw the action using
        -- the actual owned portraits. No input or simulated match is involved.
        if not illustration or not illustration.IsLoaded then
            local guide=rect(scene,"MotionStudy",0,0,sceneW,sceneH,navy,1)
            Art.image(guide,mapKeys[lesson[4]],false)
            rect(guide,"Contrast",0,0,sceneW,sceneH,navy,.43)
            local function platform(a,b,height)
                local floor=rect(guide,"Platform",a*sceneW,height*sceneH,(b-a)*sceneW,sceneH*.046,navy,.08)
                rect(floor,"Lip",0,0,(b-a)*sceneW,math.max(2,sceneH*.012),gold)
            end
            local function fighter(hero,px,py,scale,ghost)
                if not own(self.ctx.state,hero,"training") then return end
                local size=sceneH*scale
                local node=rect(guide,"HeroMarker",px*sceneW-size/2,py*sceneH-size/2,size,size,navy,1)
                local photo=Art.image(node,Art.key(hero),true)
                U.round(photo,size/2)
                U.line(photo,if hero==code then gold else paper,math.max(2,size*.025),ghost or 0)
                photo.ImageTransparency=ghost or 0
            end
            local function trail(ax,ay,bx,by,arc)
                for i=1,11 do
                    local t=i/12
                    local dot=math.max(3,sceneH*(.011+t*.016))
                    local p=rect(guide,"Trail",sceneW*(ax+(bx-ax)*t)-dot/2,
                        sceneH*(ay+(by-ay)*t-4*arc*t*(1-t))-dot/2,dot,dot,Ornament.palette.light,(1-t)*.48)
                    p.Rotation=45
                end
            end
            if step==1 then
                platform(.08,.92,.79)
                trail(.15,.60,.78,.60,0)
                fighter(code,.17,.67,.24,.62)
                fighter(code,.44,.64,.30,.35)
                fighter(code,.76,.60,.38)
            elseif step==2 then
                platform(.07,.39,.86)
                platform(.61,.95,.47)
                trail(.20,.73,.79,.31,.26)
                fighter(code,.20,.73,.26,.54)
                fighter(code,.77,.31,.32)
            elseif step==3 then
                platform(.1,.9,.79)
                fighter(code,.30,.59,.40)
                fighter(team[2],.70,.62,.34)
                icon(guide,"icon-swords",sceneH*.30,sceneW*.5-sceneH*.15,sceneH*.28)
            elseif step==4 then
                platform(.04,.55,.79)
                trail(.4,.61,.82,.21,.06)
                fighter(code,.31,.60,.38)
                fighter(team[2],.80,.22,.29)
            else
                platform(.48,.98,.42)
                trail(.19,.84,.61,.25,.24)
                fighter(code,.19,.84,.24,.52)
                fighter(code,.62,.25,.34)
            end
            if illustration then
                illustration.ZIndex=2
                illustration:GetPropertyChangedSignal("IsLoaded"):Connect(function()
                    if illustration.IsLoaded and guide.Parent then guide:Destroy() end
                end)
            end
        end
        local columns=if lesson[7] then 2 else 1
        local cellW=(mainW-16)/columns
        for i=1,columns do
            local cell=rect(body,"Binding"..i,8+(i-1)*cellW,bodyH-infoH,cellW,inputH,navy,1)
            if i>1 then rect(cell,"Divider",0,9,1,inputH-18,gold,.32) end
            text(cell,"ActionName",string.upper(lesson[3+i*2]),4,3,cellW-8,20,15,gold,center,true)
            text(cell,if i==1 then "Controls" else "SecondaryControls",lesson[4+i*2],4,23,cellW-8,inputH-26,if side then 18 else 25,paper,center,true)
        end
        local tabW=(mainW-30)/3
        for i,name in {"KEYBOARD","GAMEPAD","TOUCH"} do
            local b=tab(body,"HelpDevice"..i,9+(i-1)*(tabW+6),bodyH-57,tabW,tabH,device==name,function()
                self.params.device=name
                self:draw()
            end)
            text(b,"Title",if tabW<78 and name=="KEYBOARD" then "KEYS" else name,3,0,tabW-6,tabH,17,if device==name then navy else paper,center,true)
        end
        local span=math.min(w,760)
        local bw=(span-12)/3
        local start=(self.w-span)/2
        local footer=self.h-52
        button(self,self.root,"PreviousHelp","BACK",start,footer,bw,48,function()
            if step==1 then self:back() else choose(step-1) end
        end)
        button(self,self.root,"SkipHelp",if bw<112 then "SKIP" else "SKIP GUIDE",start+bw+6,footer,bw,48,function() self:go("home") end)
        local nextButton=button(self,self.root,"NextHelp",if step<#steps then "NEXT" else "PRACTICE",start+2*(bw+6),footer,bw,48,function()
            if step<#steps then choose(step+1) else self:go("maps",{page=1}) end
        end,true)
        if gamepad then game:GetService("GuiService").SelectedObject=nextButton end
    end
    function Menu:rewardReceipt()
        -- Only SeriesHost's committed endgameReward carries a chest serial.
        -- A receipt never submits a claim, including on redraw or back.
        local reward=self.params.reward
        if type(reward)~="table" or type(reward.id)~="number" or reward.id%1~=0 or reward.id<1 then
            self:back()
            return
        end
        local center=Enum.TextXAlignment.Center
        local exchanged=type(reward.token)=="number" and reward.token>0
            and type(reward.tokenShard)=="number" and reward.tokenShard>0
        local items={}
        for _,v in {{reward.gold,"GOLD","icon-gold-coin"},{reward.cosmeticShards,"COSMETIC SHARDS","icon-gift"},
            {reward.boost,"XP BOOST USE","icon-bolt"},{reward.token,"HERO TOKEN","icon-hero-token"},
            {reward.tokenShard,"TOKEN SHARD","icon-token-shard"}} do
            if type(v[1])=="number" and v[1]>0 then table.insert(items,{amount=v[1],label=v[2],icon=v[3],spent=exchanged and v[3]=="icon-token-shard"}) end
        end
        local function cosmeticName(key)
            local kind,style=key:match("^free_(%a+)_(%a+)$")
            if kind then return string.upper(style.." "..kind) end
            return string.upper((key:gsub("_"," ")))
        end
        if type(reward.cosmetic)=="string" and reward.cosmetic~="" then
            table.insert(items,{label=cosmeticName(reward.cosmetic),icon="icon-gift"})
        end
        local notes={}
        if type(reward.duplicate)=="string" and reward.duplicate~="" then
            table.insert(notes,"Duplicate "..cosmeticName(reward.duplicate).." converted to gold and cosmetic shards.")
        end
        if exchanged then
            table.insert(notes,"You exchanged 10 shards for the hero token shown.")
        end
        local y=self:head("REWARD CHEST","Chest #"..reward.id.."  ·  Claimed and saved")
        local w=self.w-2*self.pad
        local viewport=self.h-y-60
        local short=not self.portrait and viewport<345 and w>=490
        local width=math.min(w-12,1180)
        local left=(w-width)/2-2
        local artW=if short then math.floor(width*.36) else width
        local right=if short then artW+10 else 0
        local spread=width-right
        local count=math.max(#items,1)
        local columns=math.max(1,math.min(count,math.floor((spread+10)/145)))
        local rows=math.ceil(count/columns)
        local tileW=math.min((spread-10*(columns-1))/columns,if short then 220 elseif columns==1 then 334 else 235)
        local tileH=if short then 130 elseif rows>1 then 149 else math.clamp(math.floor(viewport*.30),144,222)
        local gridH=rows*(tileH+10)-10
        local notesH=if #notes==0 then 0 else #notes*(if spread<420 then 52 else 36)+6
        local titleH=if short then 34 else 55
        local statusH=if short then 30 else 39
        local detailH=titleH+gridH+notesH+statusH+12
        local artH=if short then math.min(artW,math.max(138,viewport-10)) else math.clamp(viewport-detailH-10,135,math.min(418,width*.94))
        local cardH=if short then math.max(artH,detailH) else artH+detailH
        local sc=self:scroll("RewardReceipt",self.pad,y,w,viewport,math.max(viewport,cardH+10))
        sc.ScrollBarImageColor3=gold
        local card=rect(sc,"EarnedReward",left,math.max(4,(viewport-cardH)/2),width,cardH,navy,1)
        local chestSize=math.min(artW,artH)
        local cx,cy=artW/2,artH/2
        -- A stationary gold halo frames the transparent, aspect-fitted chest.
        for i=1,3 do
            local size=chestSize*(1-(i-1)*.12)-4
            local ring=rect(card,"GoldHalo"..i,cx-size/2,cy-size/2,size,size,rgb(219,135,34),.94)
            U.round(ring,size/2)
            U.line(ring,gold,if i==2 then 2 else 1,.42)
        end
        for side=-1,1,2 do
            for i=1,5 do
                local off=chestSize*(.46+.037*(i%3))
                local size=if i==3 then 8 else 4
                if off+size<artW/2 then
                    local spark=rect(card,"Glint",cx+side*off-size/2,cy+(i-3)*chestSize*.123-size/2,size,size,Ornament.palette.light,.08)
                    spark.Rotation=45
                end
            end
        end
        local mount=rect(card,"EarnedChestArt",cx,cy,chestSize,chestSize,navy,1)
        mount.AnchorPoint=Vector2.new(.5,.5)
        Art.image(mount,if Art.id("reward-chest-open") then "reward-chest-open" else "r2-treasure-chest",true)
        local top=if short then 0 else artH
        local heading=text(card,"RewardTitle","CHEST OPENED",right,top,spread,titleH,if short then 30 else 46,Ornament.palette.light,center,true)
        heading.Font=Enum.Font.Garamond
        heading.TextStrokeColor3=navy
        heading.TextStrokeTransparency=.2
        local rowY=top+titleH+5
        if #items==0 then
            text(card,"ReceiptNotice","Reward details unavailable",right,rowY,spread,tileH,20,paper,center,true)
        end
        for i,item in items do
            local r=math.floor((i-1)/columns)
            local n=math.min(columns,count-r*columns)
            local tx=right+(spread-n*tileW-(n-1)*10)/2+(i-1)%columns*(tileW+10)
            local tile=rect(card,"ReceiptItem"..i,tx,rowY+r*(tileH+10),tileW,tileH,navy,.04)
            Ornament.frame(tile,gold,false,true)
            local sz=math.min(tileW*.68,if tileH<165 then tileH*.43 else tileH*.50)
            local amountH=math.floor(tileH*.21)
            local titleY=sz+8
            icon(tile,item.icon,sz,(tileW-sz)/2,8)
            text(tile,"RewardAmount",if item.spent then item.amount.." USED" elseif item.amount then "+"..item.amount else "UNLOCKED",10,titleY,tileW-20,amountH,
                if item.spent then 19 elseif item.amount then 36 else 16,Ornament.palette.light,center,true)
            text(tile,"RewardLabel",item.label,8,titleY+amountH,tileW-16,tileH-titleY-amountH-7,19,paper,center,true)
        end
        local tail=rowY+gridH+5
        if #notes>0 then
            text(card,"Conversion",table.concat(notes,"\n"),right+4,tail,spread-8,notesH,15,paper,center)
        end
        if type(reward.chestsRemaining)=="number" then
            text(card,"Balance","Chests remaining  ·  "..reward.chestsRemaining,right,tail+notesH,spread,statusH,18,gold,center,true)
        end
        local doneW=math.min(w,320)
        local done=button(self,self.root,"DoneReward","DONE",(self.w-doneW)/2,self.h-52,doneW,48,function() self:back() end,true)
        if Input.PreferredInput==Enum.PreferredInput.Gamepad then game:GetService("GuiService").SelectedObject=done end
        if self.lastAnimatedChest~=reward.id then
            self.lastAnimatedChest=reward.id
            local guiService=game:GetService("GuiService")
            local app=if typeof(S)=="Instance" then S:FindFirstChild("RingApp") else S.RingApp
            local reduced=(guiService and guiService.ReducedMotionEnabled) or (app and app:GetAttribute("ReducedFlashes"))
            local tween=game:GetService("TweenService")
            if not reduced and tween and TweenInfo then
                local scale=U.make("UIScale",mount,"ReceiptReveal",{Scale=.82})
                tween:Create(scale,TweenInfo.new(.32,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),{Scale=1}):Play()
            end
        end
    end
    function Menu:draw()
        if not self.lobby or not self.ctx.state then return end
        local size=self.layer.AbsoluteSize
        if size.X<200 or size.Y<230 then return end
        if self.scrolling and self.scrolling.Parent and self.drawnPage==self.page then
            self.scrollMemory={name=self.scrolling.Name,at=self.scrolling.CanvasPosition,page=self.page}
        else self.scrollMemory=nil end
        self.scrolling=nil
        self:clear()
        self.drawnPage=self.page
        self.w,self.h=math.floor(size.X),math.floor(size.Y)
        self.portrait=self.w<self.h
        self.pad=math.clamp(math.floor(self.w*.025),8,28)
        local stamp=self.generation
        local start=os.clock()
        local before=memory()
        self.root=box(self.layer,"Screen_"..self.page,navy,1)
        self.backgroundRoot=box(self.backgroundLayer,"Background_"..self.page,navy)
        self.backgroundRoot.Active=false
        local result=self.page=="result" and self.params
        local defeat=result and result.win==false and not result.draw and result.kind~="training" and result.kind~="practice"
        local resultArt=if defeat and Art.id("results-defeat-background") then "results-defeat-background" elseif defeat then "menu-background-final" else "results-background"
        local backdrop=if self.page=="home" then "home-background" elseif self.page=="campaign" or self.page=="region" then "campaign-world-final" elseif self.page=="result" then resultArt else "menu-background-final"
        if self.page=="region" then
            local region=regions[self.params.id]
            if region and Art.id(region.artKey) then
                Art.image(self.backgroundRoot,region.artKey)
            elseif region then
                local size=self.backgroundRoot.AbsoluteSize
                local bw,bh=math.max(size.X,self.w),math.max(size.Y,self.h)
                local mw=math.max(bw,bh*16/9)*1.9
                local mh=mw*9/16
                local atlas=Art.image(self.backgroundRoot,"campaign-world-final",true)
                atlas.Size=UDim2.fromOffset(mw,mh)
                atlas.Position=UDim2.fromOffset(-math.clamp(region.worldX*mw-bw/2,0,math.max(0,mw-bw)),
                    -math.clamp(region.worldY*mh-bh/2,0,math.max(0,mh-bh)))
            end
        elseif self.page=="campaign" then
            Art.image(self.backgroundRoot,"menu-background-final")
        else
            Art.image(self.backgroundRoot,backdrop)
        end
        local wash=box(self.backgroundRoot,"Contrast",navy,if self.page=="home" then .98 elseif self.page=="campaign" then .18 elseif self.page=="region" then .70 else .22)
        wash.Active=false
        local page=self.page
        if page=="home" then self:home()
        elseif page=="campaign" then self:regionalWorld()
        elseif page=="region" then self:regionalMap()
        elseif page=="legacyCampaign" then self:legacyList()
        elseif page=="maps" then self:maps()
        elseif page=="select" then self:select()
        elseif page=="collection" or page=="shop" then self:collection(page=="shop")
        elseif page=="queue" or page=="found" then self:queue()
        elseif page=="result" then self:result()
        elseif page=="settings" then self:settings()
        elseif page=="daily" then self:daily()
        elseif page=="patchNotes" then self:patchNotes()
        elseif page=="endgameInfo" then self:endgameInfo()
        elseif page=="mastery" then self:mastery()
        elseif page=="howToPlay" then self:howToPlay()
        elseif page=="rewardReceipt" then self:rewardReceipt()
        else self.page="home" self:home() end
        self.gui:SetAttribute("ArenaPage",self.page)
        local metrics=self.metrics
        local locals,bytes=Art.metrics()
        local network={}
        for _,holder in {self.root,self.backgroundRoot} do
            for _,node in holder:GetDescendants() do
                if node:IsA("ImageLabel") and node:GetAttribute("NetworkImage") then table.insert(network,node) end
            end
        end
        metrics:SetAttribute("Screen",self.page)
        metrics:SetAttribute("OpenMs",math.floor((os.clock()-start)*1000+.5))
        if self.page=="home" then metrics:SetAttribute("HomeRenderCount",(metrics:GetAttribute("HomeRenderCount") or 0)+1) end
        metrics:SetAttribute("MemoryBeforeMB",before)
        metrics:SetAttribute("MemoryAfterMB",memory())
        metrics:SetAttribute("EditableImages",locals)
        metrics:SetAttribute("EditableBytes",bytes)
        metrics:SetAttribute("NetworkImages",#network)
        local guiMeshes,workspaceMeshes,workspaceRigs=0,0,0
        for _,instance in self.root:GetDescendants() do if instance:IsA("MeshPart") then guiMeshes+=1 end end
        for _,instance in workspace:GetDescendants() do
            if instance:IsA("MeshPart") then workspaceMeshes+=1
            elseif instance:IsA("Humanoid") or instance:IsA("AnimationController") then workspaceRigs+=1 end
        end
        metrics:SetAttribute("MenuGuiMeshParts",guiMeshes)
        metrics:SetAttribute("WorkspaceMeshParts",workspaceMeshes)
        metrics:SetAttribute("WorkspaceRigControllers",workspaceRigs)
        metrics:SetAttribute("SessionSinceCreateMs",math.floor((os.clock()-self.opened)*1000+.5))
        metrics:SetAttribute("ReadyMs",-1)
        metrics:SetAttribute("ReadyStatus","waiting")
        task.spawn(function()
            while self.lobby and stamp==self.generation do
                local ready=0
                for _,img in network do if img.Parent and img.IsLoaded then ready+=1 end end
                local timeout=os.clock()-start>=3
                if ready==#network or timeout then
                    metrics:SetAttribute("NetworkReady",ready)
                    metrics:SetAttribute("ReadyMs",math.floor((os.clock()-start)*1000+.5))
                    local recovered=0
                    if timeout then
                        for _,img in network do
                            if img.Parent and not img.IsLoaded and Art.ensureLocal(img) then recovered+=1 end
                        end
                    end
                    local lc,lb=Art.metrics()
                    metrics:SetAttribute("EditableImages",lc)
                    metrics:SetAttribute("EditableBytes",lb)
                    metrics:SetAttribute("FallbackAfterTimeout",recovered)
                    metrics:SetAttribute("ReadyStatus",if ready==#network then "assigned/loaded" elseif ready+recovered==#network then "local fallback assigned" else "image unavailable")
                    metrics:SetAttribute("MemoryReadyMB",memory())
                    print("SmashMenu",page,metrics:GetAttribute("ReadyStatus"),metrics:GetAttribute("ReadyMs"),locals,bytes,ready,#network)
                    break
                end
                task.wait(.1)
            end
        end)
    end
    local function homeChanged(a,b)
        if a.firstBattleAvailable~=b.firstBattleAvailable or C.regionalClears(a)~=C.regionalClears(b) or a.level~=b.level or cleared(a)~=cleared(b) or C.unlocked(a,2)~=C.unlocked(b,2) then return true end
        for _,code in C.order do if a.owned[code]~=b.owned[code] then return true end end
        if (a.shop and a.shop.tokens)~=(b.shop and b.shop.tokens) or (a.endgame and a.endgame.gold)~=(b.endgame and b.endgame.gold) then return true end
        local x,y=a.progress,b.progress
        if (x==nil)~=(y==nil) then return true end
        if x and y then
            if x.combinedXP~=y.combinedXP or x.xpIntoStep~=y.xpIntoStep or x.xpStepSize~=y.xpStepSize then return true end
            if (x.nextHero and x.nextHero.level)~=(y.nextHero and y.nextHero.level) then return true end
        end
        return false
    end
    function Menu:update(op,payload)
        local p=payload or {}
        if op=="state" then
            local old=self.ctx.state
            self.ctx.state=p
            if self.lobby and old then
                -- Do not rebuild the selected hero/queue while server confirms a send.
                if not self.pending and self.page~="queue" and self.page~="found" then
                    if self.page~="home" or homeChanged(old,p) then self:draw() end
                end
            end
            local cue
            if old then
                for _,code in C.order do if p.owned[code] and not old.owned[code] then cue="hero-unlock.wav" break end end
                if not cue and p.level>old.level then cue="level-up.wav" end
            end
            if cue then self.pendingCue=cue end
            if self.lobby and self.pendingCue then U.playUI(self.pendingCue,.9,2,"result") self.pendingCue=nil end
        elseif op=="queue" or op=="found" then
            local team=p.team or p.allies
            if type(team)=="table" and #team==3 then self.lastPvpTeam=table.clone(team) end
            self.pending=false
            if self.page==op and self.params.queuedAt==p.queuedAt and self.params.practice==p.practice and self.params.id==p.id and self.params.accepted==p.accepted then
                self.params=p
            else self:go(op,p) end
        elseif op=="cancelled" then self.pending=false self:go("home")
        elseif op=="result" then
            self.pending=false
            self:go("result",p)
            if self.pendingCue then U.playUI(self.pendingCue,.9,2,"result") self.pendingCue=nil end
        elseif op=="masteryGlobal" then
            if self.page=="result" and self.params.masteryKey==p.key and type(p.bestMs)=="number" then
                self.params.globalBestMs=p.bestMs;self:draw()
            end
        elseif op=="firstVictoryStatus" then
            if self.page=="result" and self.params.firstVictoryReceipt==p.receipt and p.saved==true then
                self.params.firstVictorySaved=true
                self:draw()
            end
        elseif op=="chestStatus" then
            if self.page=="result" and self.params.chestReceipt and self.params.chestReceipt==p.receipt then
                self.params.chestSaved=p.saved==true
                self.params.chestsAvailable=p.chestsAvailable
                self.params.nextChestId=p.nextChestId
                self:draw()
            end
        elseif op=="endgameReward" then
            self.pending=false
            if self.page=="result" and p.id and p.id==self.params.nextChestId then self.params.chest=false self:draw() end
            if type(p.id)=="number" and p.id%1==0 and p.id>0 and self.lobby and self.lastChestReceipt~=p.id then
                self.lastChestReceipt=p.id
                self:go("rewardReceipt",{reward=p})
                return
            end
            local rewards={}
            for _,entry in {{p.gold,"gold"},{p.cosmeticShards,"cosmetic shards"},{p.boost,"XP boost"},{p.token,"hero token"},{p.tokenShard,"token shard"}} do
                if type(entry[1])=="number" and entry[1]>0 then table.insert(rewards,"+"..entry[1].." "..entry[2]) end
            end
            if type(p.cosmetic)=="string" then table.insert(rewards,"Cosmetic: "..p.cosmetic:gsub("_"," ")) end
            if #rewards>0 then self:toast(table.concat(rewards," · ")) elseif p.kind then self:toast("Reward received") end
        elseif op=="error" then self.pending=false self:toast(p.message or "Please try again.") end
    end
    function Menu:destroy()
        self.dead=true
        self:detach()
        self.resize:Disconnect()
        self.keys:Disconnect()
        self.layer:Destroy()
        self.backgroundLayer:Destroy()
        self.metrics:Destroy()
    end
    return Menu
end
-- Client-only view routing. This module never calculates a result or grants an unlock.
local S=script.Parent
local C=require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
local U=require(S.SeriesUI)
local Art=require(S.ArenaArt)
local Guide=require(S.DragonGuide)
local Input=game:GetService("UserInputService")
local Shell={}
Shell.__index=Shell
local tips={
    intro="I'm Raptor! Tap Play Smash and choose Campaign to earn levels, or Practice to try every hero without XP.",
    home="Play Smash offers Campaign and Practice. Use the Smash PvP stall for ranked matches.",
    smashPlayChoice="Campaign earns levels and unlocks heroes. Practice lets you use any of the 51 heroes on all 17 Smash maps without XP.",
    play="Smash is active. Start Campaign to earn levels and unlock ranked Smash. Other modes are coming soon.",
    map="Smash Campaign first clears count for three combat levels. Beat the Easy boss to unlock ranked Smash.",
    stage="Tap Choose heroes to open Loadout. Pick your lineup, then tap Start fight.",
    level="Smash Campaign first clears count for 3 levels, each 100 ranked XP counts for 5. Full mastery adds 5. Earlier progress stays saved.",
    pvp="Beat the Smash Easy Campaign boss to unlock ranked Smash. Hero Duel and Team Slayer are coming soon.",
    mode="Edit loadout to pick your team. Join the fight starts matchmaking. Your arena is random.",
    queue="You’re searching for players. Accept when a match appears, or cancel to leave the queue.",
    found="Check your opponent and arena. Accept before the clock ends to start your match.",
    cup="Tournament is coming soon. Previous placements and awards remain available.",
    loadout="Tap a slot, then a hero. Tap a teammate to swap positions.",
    training="Try all 51 heroes in Smash Training, with no XP. Hero Duel and Team Slayer are coming soon.",
    smashTrainingMaps="Choose any of the 17 Smash maps, then pick your hero.",
    trainingFighter="Pick any hero for a private training match without changing your lineup.",
    shop="Wear earned Base heroes in the lobby. Other heroes need a purchase for lobby wear.",
    hero="Level up to play a hero in matches. Buy a higher-tier hero to play early and wear them in the lobby.",
    result="Unranked Smash gives no XP. First Campaign clears and ranked Smash earn combat levels.",
}
local temporary={queue=true,found=true,result=true}
local function stopMove(l)
    l.dest=nil
    if l.turn then Input.MouseBehavior=Enum.MouseBehavior.Default end
    l.turn=false
    l.stick=Vector2.zero
end
function Shell.new(gui,bus)
    Art.warm()
    local self=setmetatable({history={},page="home",seen=false},Shell)
    local ctx={
        gui=gui,art=Art.art,portrait=Art.portrait,
        send=function(op,p) bus:FireServer("v2",op,p or {}) end,
        go=function(page,params) self:go(page,params) end,
        back=function() self:back() end,
        close=function() self:go("home") end,
        help=function(topic) self:help(topic) end,
        dismiss=function() self:dismiss() end,
        toast=function(message) self:toast(message) end,
    }
    self.ctx=ctx
    self.ui=require(S.ArenaInterface).new(ctx)
    self.outfit=require(S.ArenaLoadout).new(ctx)
    self.shop=require(S.ArenaShop).new(ctx)
    self.notice=U.layer(gui,"ArenaNotice",790)
    self.notice.ScreenInsets=Enum.ScreenInsets.CoreUISafeInsets
    self.notice.SafeAreaCompatibility=Enum.SafeAreaCompatibility.None
    local box=U.panel(self.notice,"Message")
    box.Position=UDim2.new(.5,0,0,4)
    box.AnchorPoint=Vector2.new(.5,0)
    box.Size=UDim2.new(.8,0,0,52)
    U.make("UISizeConstraint",box,"Width",{MaxSize=Vector2.new(570,52)})
    self.message=U.at(U.label(box,"Body","",16,U.gold,Enum.TextXAlignment.Center),.02,.04,.96,.92)
    self.message.TextWrapped=true
    self.message.TextScaled=true
    U.make("UITextSizeConstraint",self.message,"Fit",{MaxTextSize=17})
    self.notice.Enabled=false
    self.key=Input.InputBegan:Connect(function(i,used)
        if used or i.KeyCode~=Enum.KeyCode.ButtonB or Input:GetFocusedTextBox() then return end
        if self.guide then self:dismiss() return end
        if not self.lobby or self.page=="home" then return end
        if self.active and self.active.back and self.active:back() then return end
        self:back()
    end)
    return self
end
function Shell:toast(message)
    self.msgId=(self.msgId or 0)+1
    local id=self.msgId
    self.message.Text=message
    self.notice.Enabled=true
    task.delay(3.6,function()
        if not self.dead and self.msgId==id then self.notice.Enabled=false end
    end)
end
function Shell:dismiss()
    local old=self.guide
    self.guide=nil
    if old then
        old:destroy()
    end
end
local anchors={
    play={"Path1"},map={"Mode1"},difficulty={"Tier1"},battles={"Battle1"},
    stage={"Submit","Play","Battle1"},pvp={"Mode1"},mode={"Secondary","Play"},
    found={"Play","Secondary"},queue={"Searching","Secondary","Play"},
    training={"TrainingSmash","TrainingDuel","TrainingSlayer"},
    smashPlayChoice={"SmashCampaign","SmashPractice"},smashTrainingMaps={"Map1"},
    result={"Continue","Alternate"},cup={"CircuitAction","Rules"},level={"Level","Track1"},
    shop={"Hero_Vesp","Roster"},hero={"Rotate","HeroViewer","Action"},
}
local function anchor(self,topic)
    local host=self.active
    if not host then return self.lobby and self.lobby.start end
    local root=host.current
    if not root or not root.Parent then return nil end
    local function button(name)
        local item=root:FindFirstChild(name,true)
        return if item and item:IsA("GuiObject") and item.Visible then item else nil
    end
    if host==self.outfit then
        if self.outfit.tab=="Gear" then return button("Kit1") or button("TabGear") end
        if self.outfit.tab=="Stats" and self.outfit.only then return button("TabHeroes") end
        if self.page=="trainingFighter" or self.outfit.only then
            for _,node in root:GetDescendants() do
                if node:IsA("GuiButton") and node.Name:sub(1,5)=="Pick_" then
                    local a=node.AbsolutePosition
                    local cr=node:FindFirstAncestorWhichIsA("ScrollingFrame")
                    if not cr or (a.Y>=cr.AbsolutePosition.Y-1 and a.Y<cr.AbsolutePosition.Y+cr.AbsoluteSize.Y-5) then return node end
                end
            end
        end
        return button("Slot"..(self.outfit.slot or 1)) or button("Submit")
    end
    for _,name in anchors[topic] or anchors[self.page] or {} do
        local target=button(name)
        if target then return target end
    end
    return button("Utility") or button("Back") or button("Close")
end

function Shell:help(topic)
    if self.guide then self:dismiss() return end
    local editor=self.active==self.outfit
    local function resolve() return anchor(self,topic) end
    local g=Guide.new(self.ctx.gui,{context=true,resolve=resolve,
        exit=function() self:dismiss() end})
    self.guide=g
    local target=resolve()

    local line=tips[topic] or tips[self.page] or tips.home
    local p=self.params or {}
    if editor then
        line=self.outfit:tip()
    elseif topic=="difficulty" then
        line="Start on Easy. Finish a route to unlock its next difficulty."
    elseif topic=="battles" then
        line="Choose an open battle. The boss waits in the fifth battle."
    elseif topic=="stage" and p.mode and p.tier and p.stage then
        local c=require(game:GetService("ReplicatedStorage").Shared.ArenaConfig)
        if not c.ready(self.ctx.state,p.mode,p.tier,p.stage) then
            line="This stage is locked. Clear the previous battle and finish the easier difficulty first."
        elseif p.stage==5 and p.tier==1 and not c.unlocked(self.ctx.state,p.mode) then
            line="Beat this boss to unlock "..c.modes[p.mode].." PvP. Tap Choose heroes to set your lineup."
        end
    elseif topic=="queue" and p.practice then
        line="You need eight players for Slayer. After 15 seconds, bot practice is available without XP."
    end
    g:show(target,line,1,1,"arena_"..topic)
end
function Shell:attach(lobby)
    self.lobby=lobby
    self:flushProgressSound()
    local pending=self.pendingPage
    self.pendingPage=nil
    if pending then
        self:go(pending[1],pending[2])
    elseif self.ctx.state.intro and not self.seen then
        task.defer(function()
            if self.lobby~=lobby or self.page~="home" or self.seen then return end
            self:help("intro")
            self.seen=true
            self.ctx.send("intro")
        end)
    end
end
function Shell:detach()
    self:dismiss()
    if self.active then self.active:hide() end
    self.page,self.params,self.active,self.lobby="home",nil,nil,nil
    self.notice.Enabled=false
    self.ctx.gui:SetAttribute("ArenaPage",nil)
    table.clear(self.history)
end
function Shell:back()
    local item=table.remove(self.history)
    local p=self.params or {}
    -- Direct links from a result still have a route back through the campaign.
    if not item then
        if self.page=="loadout" and p.kind=="campaign" then
            item={page="battles",params={mode=p.mode,tier=p.tier}}
        elseif self.page=="battles" then
            item={page="difficulty",params={mode=p.mode}}
        elseif self.page=="difficulty" and p.mode~=2 then
            item={page="map"}
        end
    end
    self:go(item and item.page or "home",item and item.params,true)
end
function Shell:go(page,params,back)
    if self.dead then return end
    local l=self.lobby
    if not l then
        if temporary[page] then self.pendingPage={page,params} end
        return
    end
    -- Walk-up gates and saved navigation must obey the same entry rules as Play.
    local state=self.ctx.state
    local mode=params and params.mode
    local kind=page=="loadout" and params and params.kind
    if page=="trainingFighter" and mode~=2 then
        page,params="training",nil
    elseif (page=="difficulty" or page=="battles" or page=="stage" or kind=="campaign") and mode~=2 then
        page,params="map",nil
    elseif kind=="cup" then
        -- Historical Tournament information remains visible, but no new lineup registration.
        page,params="cup",nil
    elseif (page=="mode" or kind=="pvp") and mode~=2 then
        page,params="pvp",nil
    elseif kind=="pvp" and state and not C.unlocked(state,2) then
        page,params="mode",{mode=2}
    elseif mode==4 and not C.active(mode) then
        page,params="map",nil
    end
    local follow=page=="smashPlayChoice" and self.page=="home" and self.guide and self.guide.target==l.start
    self:dismiss()
    self.notice.Enabled=false
    if page=="home" or temporary[page] then
        table.clear(self.history)
    elseif not back and self.page~="home" and not temporary[self.page] and self.page~=page then
        local top=self.history[#self.history]
        if top and top.page==page then
            table.remove(self.history)
        else
            table.insert(self.history,{page=self.page,params=self.params})
            if #self.history>10 then table.remove(self.history,1) end
        end
    end
    local nextController
    if page=="shop" or page=="hero" then nextController=self.shop
    elseif page=="loadout" or page=="trainingFighter" then nextController=self.outfit
    elseif page~="home" then nextController=self.ui end
    if self.active and self.active~=nextController then self.active:hide() end
    self.page,self.params,self.active=page,params or {},nextController
    stopMove(l)
    l.editing=page~="home"
    l.root.Visible=not l.editing
    self.ctx.gui:SetAttribute("ArenaPage",page)
    if nextController then
        -- Keep the editor's original training context and all-hero eligibility.
        local editorPage=if page=="trainingFighter" then "training" else page
        local ok,why=pcall(nextController.show,nextController,editorPage,self.params)
        if not ok then
            warn("Arena page",page,why)
            self.ctx.gui:SetAttribute("ArenaError",tostring(why))
            self:go("home")
            self:toast("This screen could not load. Please try again.")
        elseif follow and self.page=="smashPlayChoice" and not self.guide then
            self:help("smashPlayChoice")
        end
    end
end
-- Only authoritative account snapshots can trigger progression audio.
-- Seed quietly on first sync, and retain a monotonic session baseline so a
-- repeated receipt or temporary visibility change cannot replay a reward.
function Shell:observeProgress(payload)
    if type(payload)~="table" or type(payload.level)~="number" or payload.level<0 or payload.level%1~=0
        or type(payload.owned)~="table" then return end
    local previous=self.progressAudio
    if not previous then
        previous={level=payload.level,owned={}}
        for _,code in C.order do if payload.owned[code]==true then previous.owned[code]=true end end
        self.progressAudio=previous
        return
    end
    local level=payload.level>previous.level
    previous.level=math.max(previous.level,payload.level)
    local unlocked=false
    for _,code in C.order do
        if payload.owned[code]==true and not previous.owned[code] then
            previous.owned[code]=true
            unlocked=true
        end
    end
    -- A simultaneous level-and-hero unlock is one prominent unlock cue,
    -- not competing stacked fanfares. Detached match results wait for lobby.
    if unlocked then self.pendingProgressSound="hero-unlock.wav"
    elseif level and not self.pendingProgressSound then self.pendingProgressSound="level-up.wav" end
    if self.lobby then self:flushProgressSound() end
end
function Shell:flushProgressSound()
    local cue=self.pendingProgressSound
    self.pendingProgressSound=nil
    if cue then U.playUI(cue,.9,2,"result") end
end
function Shell:update(op,payload)
    if op=="state" then
        self.ctx.state=payload
        self:observeProgress(payload)
        if self.lobby then
            local l=self.lobby
            l.s.queue.owned=payload.owned
            l.s.queue.collection=payload.collection
            l:people(l.s.hub.people)
        end
    elseif op=="error" then
        self:toast(payload.message or "Please try again.")
    end
    self.ui:update(op,payload)
    self.shop:update(op,payload)
    self.outfit:update(op,payload)
end
function Shell:destroy()
    Art.close()
    self.dead=true
    self:detach()
    self.ui:destroy()
    self.shop:destroy()
    self.outfit:destroy()
    self.notice:Destroy()
    self.key:Disconnect()
end
return Shell
