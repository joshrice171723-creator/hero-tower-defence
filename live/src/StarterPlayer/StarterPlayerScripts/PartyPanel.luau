local Panel={}
function Panel.invite(service,player)
    local ok,opened=pcall(function()
        if not service:CanSendGameInviteAsync(player) then return false end
        service:PromptGameInvite(player)
        return true
    end)
    return ok and opened
end
function Panel.mount(layer,W,H,send,U,scale)
    local touch=game:GetService("UserInputService").TouchEnabled
    local zoom=touch and math.min(1.05/(scale or 1),(W-24)/306,(H-24)/258) or 1
    local open,index,data,epoch=false,1
    local function act(op,arg) send("party",op,arg,epoch) end
    local function button(parent,text,x,y,w,fn)
        return U.button(parent,text,x,y,w,42,fn,U.ink,U.sun,15)
    end
    local tab=button(layer,"Party",12,12,130,function()
        open=not open
        act("browse",open)
    end)
    local root=U.rect(layer,"PartyPanel",12,12,306,258,U.dark)
    for _,control in {tab,root} do
        local factor=Instance.new("UIScale")
        factor.Scale=zoom
        factor.Parent=control
    end
    root.Visible=false
    root.Active=true
    root.ZIndex=12
    U.round(root,10)
    local function key(text,x,y,w,fn) return button(root,text,x,y,w,fn) end
    local title=U.textAt(root,"Party",8,3,238,48,15,U.text,U.bold)
    title.TextWrapped=true
    key("×",254,5,44,function() open=false act("browse",false) end)
    local previous=key("‹",8,54,44,function() index=math.max(1,index-1) end)
    local nextOne=key("›",254,54,44,function() index+=1 end)
    local pick=key("",55,54,196,function()
        local row=data.choices[index]
        if row then act("invite",row.id) end
    end)
    pick.Caption.TextWrapped=true
    local yes=key("Accept",8,102,142,function() act("accept",data.invite) end)
    local no=key("Decline",156,102,142,function() act("decline",data.invite) end)
    local start=key("Start party",8,150,142,function()
        if data and data.all then act("start") end
    end)
    local status=U.textAt(root,"",8,102,290,42,15,U.mint,U.bold)
    local empty=U.textAt(root,"",8,54,290,42,15,U.text,U.bold)
    local quit=key("Leave",156,150,142,function() act("leave") end)
    local disband=key("Disband",156,198,142,function() act("disband") end)
    local busy=false
    local native
    native=key("Invite Friends",8,198,142,function()
        if busy then return end
        busy=true
        local ok=Panel.invite(game:GetService("SocialService"),game:GetService("Players").LocalPlayer)
        native.Caption.Text=ok and "Invite Friends" or "Unavailable"
        busy=false
    end)
    return function(row,current,visible,queued)
        epoch,data=current,row
        tab.Visible=visible and not open
        root.Visible=visible and open
        local n=#row.roster
        tab.Caption.Text=row.invite and "Party invite!" or row.all and row.leader and not queued and "Party · Start" or "Party "..math.max(1,n).."/5"
        title.Text=row.invite and row.from.." invited you" or n>0 and table.concat(row.roster," · ") or "Invite a lobby player"
        local total=#row.choices
        index=math.clamp(index,1,math.max(1,total))
        previous.Visible,nextOne.Visible=index>1,index<total
        pick.Visible=total>0
        if total>0 then pick.Caption.Text="Invite "..row.choices[index].name end
        yes.Visible,no.Visible=row.invite~=nil,row.invite~=nil
        start.Visible=row.leader==true and not queued
        start.Caption.Text=row.all and "Start party" or "Waiting…"
        start.AutoButtonColor=row.all==true
        start.Caption.TextColor3=row.all and U.sun or U.muted
        status.Visible=not row.invite and n>0
        if root.Visible and status.Visible then
            -- The party snapshot prefixes ready display names with a check.
            -- Keep row.all authoritative for the Start button.
            local ready=0
            for _,name in row.roster do
                if string.sub(name,1,#"✓ ")=="✓ " then ready+=1 end
            end
            local nextStep=row.all and (row.leader and "Start party" or "Waiting for leader")
                or row.ready and "Waiting" or "Close and press Ready"
            status.Text=queued and "In queue" or string.format("%d/%d ready  ·  %s",ready,n,nextStep)
        end
        empty.Visible=total==0 and not row.invite
        empty.Text=queued and "In queue" or n>=5 and "Party full" or n>0 and not row.leader and "Leader sets team and invites players" or "No players available to invite"
        if queued then empty.Visible=false end
        quit.Visible=n>0
        disband.Visible=row.leader==true
    end
end
return Panel
