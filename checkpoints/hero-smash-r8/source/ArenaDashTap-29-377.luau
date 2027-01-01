-- Input gesture only. The two clients still authorise and send their usual dash.
-- Count two separate presses of the same direction within 280 ms.
local Tap={}
local V=Vector3.new
local axes={forward=V(0,0,-1),left=V(-1,0,0),back=V(0,0,1),right=V(1,0,0)}
-- Duel has remappable keys, while Slayer has a separate fixed keyboard layout.
-- Both preferences stay local for the session.
local doubleTap=true
local slayerKey
function Tap.enabled()
    return doubleTap
end
function Tap.setEnabled(on)
    doubleTap=on
end
function Tap.key()
    return slayerKey
end
function Tap.toggleSlayer()
    slayerKey=if slayerKey then nil else Enum.KeyCode.Q
end
function Tap.begin(owner,key,direction,now,mode)
    if (if mode=="slayer" then slayerKey~=nil else not doubleTap) then
        owner.directionTap=nil
        return
    end
    if not axes[direction] then return end
    local last=owner.directionTap
    if last and last.key==key and last.direction==direction then
        if last.down then return end
        if now-last.at<=.28 then
            owner.directionTap=nil
            return axes[direction]
        end
    end
    owner.directionTap={at=now,key=key,direction=direction,down=true}
end
function Tap.finish(owner,key,cancelled)
    local pending=owner.directionTap
    if pending and pending.key==key then
        if cancelled then owner.directionTap=nil else pending.down=false end
    end
end
return table.freeze(Tap)
