-- Inputs are CoreUISafeInsets pixels. The dock has its own local design units.
return function(width,height,compact)
    -- Anchor each cluster to its own corner. Keep the space between them
    -- outside all active frames so it still accepts movement and targeting.
    if compact then
        local stacked=width<500 and height>=460
        local scale=math.min(1.15,math.max(1,height/740),width/(stacked and 300 or 500))
        local w=math.floor(width/scale+.00001)
        local left=stacked and w or math.min(238,w-300)
        local rack=stacked and w or math.min(336,w-left)
        local top=stacked and 102 or 0
        local stride=(rack-6)/6
        return {
            scale=scale,width=w,height=top+102,left=left,x=w-rack,top=top,rack=rack,
            tab=(left-4)/4,stride=stride,slot=math.min(48,stride-5),
        }
    end
    local stacked=width<536 and height>=460
    local scale=math.min(1.24,math.max(1,height/610),width/310)
    if not stacked then scale=math.min(scale,width/536) end
    local w=math.floor(width/scale)
    local left=stacked and w or math.min(316,math.floor(w*.42),w-306)
    local rack=stacked and w or w-left
    local x=stacked and 0 or left
    local top=stacked and 112 or 0
    local stride=(rack-6)/6
    return {
        scale=scale,width=w,height=top+112,left=left,x=x,top=top,rack=rack,
        tab=(left-4)/4,stride=stride,slot=math.min(56,stride-5),
    }
end
