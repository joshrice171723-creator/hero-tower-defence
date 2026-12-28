-- Standalone DuelKit presenter. A sink gets (field, value), including layout.
-- Input frames have HP, MP (0-100), then twelve cooldowns in seconds.
local Hud = {}
local names = {"HP", "MP", "Q", "E", "R", "T", "Y", "U", "1", "2", "3", "4", "5", "6", "Team"}
Hud.names = table.freeze(names)

local function formatField(index, value)
    if index <= 2 then return math.clamp(math.ceil(value), 0, 100) end
    return if value <= 0 then "" else string.format("%.1f", math.max(.1, math.ceil(value*10 - 1e-6)/10))
end

local function layout(width, height, responsive)
    assert(width >= 360 and height >= 320, "outside pilot viewport range")
    local compact = responsive and width < 440
    local w = if compact then 326 else 440
    local left, top = math.max(0, math.floor((width-w)/2)), height-100
    local boxes = {}
    local function box(i,x,y,bw,bh)
        boxes[i] = {x = left+x, y = top+y, w = bw, h = bh}
    end
    if compact then
        -- Touch pad edges at 0.82 scale are 101 and width-145.
        local x = math.floor((width-44-112)/2)-left
        box(1,x,-74,112,34)
        box(2,x,-38,112,34)
    else
        box(1,2,6,112,34)
        box(2,2,54,112,34)
    end
    for i=0,5 do
        local x = (if compact then 2 else 115)+46*i
        box(3+i,x,2,44,44)
        box(9+i,x,50,44,44)
    end
    box(15,if compact then 278 else 392,2,46,92)
    return {left=left, top=top, width=w, boxes=boxes, viewport=width, compact=compact}
end

-- Pass Fusion for reactive bindings or nil for the plain comparison.
function Hud.mount(Fusion, first, sink, action, options)
    options = options or {}
    local scope = Fusion and Fusion.scoped(Fusion)
    local values, last = {}, {}
    local dead, geometry = false, nil
    local view = {}

    function view.resize(width,height)
        if dead then return end
        geometry = layout(width,height,options.responsive ~= false)
        sink("layout",geometry)
    end

    function view.update(frame)
        if dead then return end
        for i=1,14 do
            if scope then
                values[i]:set(frame[i])
            else
                local label = formatField(i,frame[i])
                if not options.diff or last[i] ~= label then
                    sink(i,label)
                    last[i] = label
                end
            end
        end
    end

    function view.press(x,y)
        if dead or not geometry or x < 0 or x >= geometry.viewport then return false end
        for i=3,15 do
            local b = geometry.boxes[i]
            if x >= b.x and y >= b.y and x < b.x+b.w and y < b.y+b.h then
                action(names[i])
                return true
            end
        end
        return false
    end

    function view.destroy()
        if dead then return end
        dead = true
        if scope then Fusion.doCleanup(scope) end
        table.clear(values)
        geometry = nil
    end

    if scope then
        for i=1,14 do
            local value = scope:Value(first[i])
            values[i] = value
            local formatted = scope:Computed(function(use) return formatField(i,use(value)) end)
            scope:Observer(formatted):onBind(function()
                sink(i,Fusion.peek(formatted))
            end)
        end
    else
        view.update(first)
    end
    return view
end

return Hud
