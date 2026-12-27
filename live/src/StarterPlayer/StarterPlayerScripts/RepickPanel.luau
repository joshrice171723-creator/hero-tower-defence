local Prices=require(script.Parent.ShopPrices)
-- Reuse the settings bounds and input capture. Cancel never sends a request.
local U=require(script.Parent.FrostUI)
local C=require(game:GetService("ReplicatedStorage").Shared.Catalog)
return function(menu,offer,free,send,old)
    if old then old:Destroy() end
    local title=offer.live and "Repick" or "Studio repick"
    local pane=U.plaque(menu,title,0,0,350,350,"blue",nil,19)
    pane.Active,pane.ZIndex=true,15
    local function caption(text,y,h,size,color)
        return U.textAt(pane,text,10,y,330,h,size,color,U.bold)
    end
    local function button(text,x,y,w,fn,color)
        return U.button(pane,text,x,y,w,44,fn,color or U.card,U.text,16)
    end
    local function close() pane:Destroy() end
    local function submit(code)
        close()
        send("tokenRepick",offer.key,code)
    end
    caption(title.."   •   "..offer.left.." tokens",10,30,19,U.sun)
    caption("Home pool only   •   Out of combat",43,24,15,U.frost)
    if not offer.claimed then
        local price=caption(offer.live and "Checking price…" or "10 tokens   •   100 Robux preview",82,32,17,U.text)
        local buy=button(offer.live and "Buy 10 tokens" or "Grant test pack  •  No charge",14,126,322,function()
            if not offer.live or Prices.read(offer.product,true) then submit("pack") end
        end)
        if offer.live then
            buy.Visible=false
            local function show(value)
                if not pane.Parent then return end
                price.Text=value and "10 tokens · "..value or "Price unavailable · Reopen to retry"
                buy.Visible=value~=nil
            end
            local current=Prices.read(offer.product,true,show)
            if current then show(current) end
        end
    elseif offer.left>0 and #offer.choices>0 then
        caption("Choose in the courtyard  •  1 token",74,40,17,U.text)
        button("Enter courtyard",14,118,322,function() submit("court") end)
    else caption("No repick available",91,45,18,U.frost) end
    caption("Keep level, XP, gold and gear.",177,22,15,U.text)
    caption("Reassign skills. Primary tome points move.",200,24,14,U.frost)
    if free then button("Use free repick instead",14,237,322,function() close() free() end) end
    button("Cancel",14,291,322,close)
    menu:GetPropertyChangedSignal("Visible"):Once(function() if pane.Parent then close() end end)
    return pane
end
