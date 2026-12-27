-- The avatar proxy is not Player.Character. Mirror only successfully delivered
-- default public messages on this client. Never handle raw input or send text.
return function(chat,players,visitors)
    local bar=chat:FindFirstChildOfClass("ChatInputBarConfiguration")
    if bar then bar.KeyboardKeyCode=Enum.KeyCode.Return end
    local bubbles=chat:FindFirstChildOfClass("BubbleChatConfiguration")
    if not bubbles then return end
    bubbles.Enabled=true
    bubbles.BubbleDuration=5
    bubbles.MaxBubbles=2
    chat.MessageReceived:Connect(function(message)
        local source=message.TextSource
        local channels=chat:FindFirstChild("TextChannels")
        if not source or message.Status~=Enum.TextChatMessageStatus.Success or not channels
            or not message.TextChannel or message.TextChannel~=channels:FindFirstChild("RBXGeneral") then return end
        local p=players:GetPlayerByUserId(source.UserId)
        if not p or p.Character or message.Text=="" then return end
        for _,a in visitors do
            if a.userId==p.UserId and a.avatar and a.avatar.Parent then
                local head=a.avatar:FindFirstChild("Head")
                if head then chat:DisplayBubble(head,message.Text) end
                return
            end
        end
    end)
end
