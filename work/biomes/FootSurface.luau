<string name="Name">FootSurface</string>
          <string name="Source"><![CDATA[-- Only the two repeating snow templates need a height map. Each stud stores
-- a conservative upper bound from the triangles touching it, before recentering.
local Surface={}
local field,trail={},{}
local lanes,blocks={},{}
local margin=.86 -- half diagonal of the larger print, rounded up
function Surface.capture(key)
    if key~="Snow silk" and key~="Settled snow" then return end
    local grid=if key=="Snow silk" then field else trail
    local points={}
    local function vertex(id,p) points[id]=p end
    local function face(i,j,k)
        local a,b,c=points[i],points[j],points[k]
        local y=math.max(a.Y,b.Y,c.Y)
        for x=math.floor(math.min(a.X,b.X,c.X)),math.floor(math.max(a.X,b.X,c.X)) do
            for z=math.floor(math.min(a.Z,b.Z,c.Z)),math.floor(math.max(a.Z,b.Z,c.Z)) do
                local index=128*z+x
                grid[index]=math.max(grid[index] or 0,y)
            end
        end
    end
    return vertex,face
end

-- Bucket static exclusions once. A print probes only its own 32-stud cell.
function Surface.block(x,z,w,d,snowTop)
    local a,b=w*.5+margin,d*.5+margin
    local rect={x,z,a,b,snowTop}
    for i=math.floor((x-a)/32),math.floor((x+a)/32) do
        for j=math.floor((z-b)/32),math.floor((z+b)/32) do
            local k=i+64*j
            blocks[k]=blocks[k] or {}
            table.insert(blocks[k],rect)
        end
    end
end

local powder=false
function Surface.field(enabled) powder=enabled end
function Surface.road(x,z,ux,uz,length,width,wide,packed)
    table.insert(lanes,{x=x,z=z,ux=ux,uz=uz,length=length,width=width,wide=wide,
        period=if packed then length/math.max(1,math.round(length/36)) else nil})
end

local function top(grid,x,z,period)
    local y=0
    local scale=if period then 36/period else 1
    for i=math.floor((x-margin)*scale),math.floor((x+margin)*scale) do
        local u=if period then i%36-18 else i%64-32
        for j=math.floor(z-margin),math.floor(z+margin) do
            local v=if period then j else j%64-32
            y=math.max(y,grid[128*v+u] or 0)
        end
    end
    return y
end

function Surface.height(x,z)
    if math.max(math.abs(x),math.abs(z))+margin>=384 then return end
    local y=0
    local cell=blocks[math.floor(x/32)+64*math.floor(z/32)]
    if cell then
        for _,b in cell do
            if math.abs(x-b[1])<=b[3] and math.abs(z-b[2])<=b[4] then
                if not b[5] then return end
                y=math.max(y,b[5])
            end
        end
    end
    if powder then y=math.max(y,top(field,x,z)) end
    for _,r in lanes do
        local dx,dz=x-r.x,z-r.z
        local along=dx*r.ux+dz*r.uz
        if along< -margin or along>r.length+margin then continue end
        local cross=dz*r.ux-dx*r.uz
        if r.wide then
            -- Include both dressed curbs and shoulders, even at a trail junction.
            if math.abs(cross)<=r.width*.5+.68+1.94*.5+margin then return end
        elseif r.period and math.abs(cross)<=4.06+margin then -- widest Scenery04 trail bank
            y=math.max(y,top(trail,along,cross,r.period))
        elseif not r.period and math.abs(cross)<=r.width*.375+margin then
            y=math.max(y,.051)
        end
    end
    return y
end
return Surface
]]></string>
        </Properties>
      