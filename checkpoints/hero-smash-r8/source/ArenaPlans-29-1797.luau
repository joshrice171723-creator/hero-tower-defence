-- Dimensions are local feet coordinates. A half-turn maps every encounter to its opposite.
local Plans = {}
Plans.names = table.freeze({"Sunfall", "Kasumi", "Orrery"})
local layouts, drops = {}, {}
local byMask = setmetatable({}, {__mode="k"})

local function layout(id, center, pairs)
    local boxes, sites = {}, {}
    local function add(s, row)
        local x,z,w,d,h = s*row[1], s*row[2], row[3], row[4], row[5]
        table.insert(boxes, {x=x,z=z,w=w,d=d,h=h,l=x-w/2,r=x+w/2,b=z-d/2,t=z+d/2})
        if row[6] then table.insert(sites, Vector3.new(x,h,z)) end
    end
    if center then add(1, center) else table.insert(sites, Vector3.zero) end
    for _,row in pairs do
        add(1,row)
        add(-1,row)
    end
    assert(#sites == 25)
    layouts[id], drops[id] = boxes, sites
end

-- Kasumi. Open central causeway, staggered waterways and stepped shrine bridges.
layout(2, nil, {
    {0,35,32,12,8,true}, {0,23,22,12,4}, {0,47,20,12,4,true},
    {23,35,14,10,4}, {-23,35,14,10,4},
    {51,-54,10,22,15,true}, {65,-60,18,10,4},
    {69,23,12,16,9,true}, {81,23,12,12,4},
    {108,-37,22,8,4,true}, {129,50,12,12,20},
    {72,94,30,14,8,true}, {93,94,12,12,4}, {51,94,12,12,4,true},
    {10,113,12,20,13,true}, {-15,91,14,10,4},
    {160,-83,14,26,8,true}, {147,-83,12,14,4},
    {175,18,16,12,4,true}, {195,78,12,16,12,true},
    {123,-121,24,10,4,true},
    -- Side altars step up to the narrow posts without intruding into the duel lane.
    {58,23,10,10,4}, {125,61,10,10,8}, {115,61,10,8,4},
    {51,-37,8,12,8}, {41,-37,12,8,4}, {181,78,16,10,4},
})

-- Orrery. A diagonal switchback around a central plinth and two broken crescents.
layout(3, {0,0,18,26,12,true}, {
    {16,6,14,14,8,true}, {30,6,14,12,4},
    {0,20,14,14,8}, {0,34,12,14,4,true},
    {45,46,12,30,14,true}, {60,53,18,10,4},
    {49,-24,14,12,8,true}, {62,-24,12,10,4},
    {91,38,8,32,12,true}, {101,47,12,14,4},
    {102,-32,14,16,18}, {120,-59,32,10,4,true},
    {19,103,18,18,12,true}, {35,103,14,14,8}, {48,103,12,12,4,true},
    {19,87,12,14,8}, {19,74,12,12,4},
    {95,111,12,18,20,true}, {148,85,22,10,4,true},
    {163,-24,10,28,9,true}, {186,29,16,16,4},
    {193,-102,20,16,4,true},
    {102,-19,10,10,8}, {90,-20,14,8,4},
    {91,16,8,12,4}, {45,25,10,12,8}, {35,25,10,10,4},
})

function Plans.valid(id)
    return id==1 or id==2 or id==3
end
-- Every remote snapshot gets its own new boolean array. Never mutate a shared current map.
function Plans.bind(mask,id)
    if mask and layouts[id] then byMask[mask]=layouts[id] end
    return mask
end
function Plans.boxes(mask,original)
    return byMask[mask] or original
end
function Plans.newMask(id,original)
    return Plans.bind(table.create(#(layouts[id] or original), false),id)
end
function Plans.sites(id,original)
    return drops[id] or original
end
return table.freeze(Plans)

