-- Decode one arena at a time. No external asset IDs, HTTP requests, or uploads.
-- The mesh factory is shared with the original static hero art. Clone the finished
-- templates, never the editable vertex arrays.
local AssetService=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Static=require(script.Parent.StaticArt)
local unpackImage=require(game:GetService("ReplicatedStorage"):WaitForChild("ArenaTextureCodec"))
local Atlas=require(script.RingAtlas)
local V=Vector3.new
local F=CFrame.new
local white=Color3.new(1,1,1)
local u16,i16=buffer.readu16,buffer.readi16
local Loader={}
Loader.__index=Loader

-- Each byte selects a common packed RGB difference or an exact signed exception.
-- The encoder validates every opaque color and starts each half with RGB zero.
local function expandPlate(packet,row,owner)
    local count=row.w*row.h
    local exceptions=1020+count
    assert(row.bytes==4*count and buffer.len(packet)==row.deltaBytes and exceptions<=row.deltaBytes,"Invalid plate layout")
    local result=buffer.create(row.bytes)
    local color=0xFF000000
    for start=0,count-1,8192 do
        owner:budget()
        for i=start,math.min(count-1,start+8191) do
            local id=buffer.readu8(packet,1020+i)
            local offset=id*4
            if id==255 then offset=exceptions exceptions+=4 end
            color+=buffer.readi32(packet,offset)
            buffer.writeu32(result,i*4,color)
        end
    end
    assert(exceptions==row.deltaBytes,"Incorrect plate exception count")
    return result
end

local function decode(key,owner)
    local row=assert(Atlas[key],"No arena data for "..key)
    local chunks=table.create(#row.blocks)
    for i,block in row.blocks do
        local source=script.RingAtlas[block]
        if row.transient then
            -- Read only the current plate and discard the short-lived
            -- ModuleScript. Never cache decoded pixels on the atlas table.
            local part=source:Clone()
            part.Parent=script
            local ok,payload=pcall(require,part)
            part:Destroy()
            assert(ok and type(payload)=="string","Invalid plate tile "..block)
            chunks[i]=payload
            owner:budget()
        else
            chunks[i]=require(source)
        end
    end
    local compressed=Encoding:Base64Decode(buffer.fromstring(table.concat(chunks)))
    table.clear(chunks)
    assert(buffer.len(compressed)==row.packed,"Bad arena packet "..key)
    local b=Encoding:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)
    if row.codec then
        -- Decode only the requested image. Let the existing loader budget
        -- yield between rows and abort when this arena has been unloaded.
        assert(row.codec=="W" and buffer.len(b)==row.textureBytes,"Bad painting "..key)
        b=unpackImage(b,row.w,row.h,function() owner:budget() end)
    end
    if row.deltaBytes then b=expandPlate(b,row,owner) end
    assert(buffer.len(b)==row.bytes,"Incomplete arena data "..key)
    return b,row
end

function Loader.new()
    return setmetatable({pending={},images={},templates={},checkpoint=os.clock(),triangles=0,placed=0},Loader)
end

function Loader:budget()
    assert(not self.dead,"Arena unloaded")
    if os.clock()-self.checkpoint>.005 then
        task.wait()
        assert(not self.dead,"Arena unloaded")
        self.checkpoint=os.clock()
    end
end

function Loader:clear()
    if self.dead then return end
    self.dead=true
    for _,pending in self.pending do Static.clear(pending) end
    for _,image in self.images do image:Destroy() end
    table.clear(self.pending)
    table.clear(self.images)
    table.clear(self.templates)
end

function Loader:picture(key)
    if self.images[key] then return self.images[key].content end
    local bytes,record=decode(key,self)
    local extent=Vector2.new(record.w,record.h)
    assert(buffer.len(bytes)==record.w*record.h*4,"Unexpected image length")
    local image=assert(AssetService:CreateEditableImage({Size=extent}),"Arena texture memory")
    local ok,result=pcall(function()
        image:WritePixelsBuffer(Vector2.zero,extent,bytes)
        return Static.image(image)
    end)
    if not ok then
        image:Destroy()
        error(result)
    end
    if self.dead then result:Destroy() error("Arena unloaded") end
    self.images[key]=result
    return result.content
end

function Loader:allocate()
    local pending={}
    table.insert(self.pending,pending)
    Static.allocate(pending)
    return pending,pending.mesh
end

local function finish(pending,size,lit)
    pending.mesh:RemoveUnused()
    local p=Static.part(pending,true)
    p.Anchored,p.Locked=true,true
    p.CanCollide,p.CanTouch,p.CanQuery=false,false,false
    p.CastShadow=false
    p.Material=if lit then Enum.Material.Neon else Enum.Material.SmoothPlastic
    p.Color=white
    p.Size=size
    return p
end

local function buildMesh(self,bytes,row)
    local ticket,mesh=self:allocate()
    local cursor=row.at
    local nv,nn,nc,nt=u16(bytes,cursor),u16(bytes,cursor+2),u16(bytes,cursor+4),u16(bytes,cursor+6)
    assert(nv==row.v and nn==row.n and nc==row.k and nt==row.t,"Bad arena mesh header")
    cursor+=8
    local pos=V(table.unpack(row.p))
    local size=V(table.unpack(row.s))
    local vertices=table.create(nv)
    local normals=table.create(nn)
    local colors=table.create(nc)
    local unit=size/65535
    local half=size*.5
    for i=1,nv do
        vertices[i]=mesh:AddVertex(V(u16(bytes,cursor),u16(bytes,cursor+2),u16(bytes,cursor+4))*unit-half)
        cursor+=6
        if i%2048==0 then self:budget() end
    end
    for i=1,nn do
        normals[i]=mesh:AddNormal(V(i16(bytes,cursor),i16(bytes,cursor+2),i16(bytes,cursor+4)).Unit)
        cursor+=6
    end
    for i=1,nc do
        local tint=Color3.fromRGB(buffer.readu8(bytes,cursor),buffer.readu8(bytes,cursor+1),buffer.readu8(bytes,cursor+2))
        colors[i]=mesh:AddColor(tint,1)
        cursor+=3
    end
    local normalCorners,colorCorners=table.create(3),table.create(3)
    for i=1,nt do
        local face=mesh:AddTriangle(vertices[1+u16(bytes,cursor)],vertices[1+u16(bytes,cursor+2)],vertices[1+u16(bytes,cursor+4)])
        local paint=colors[1+u16(bytes,cursor+12)]
        for k=1,3 do
            normalCorners[k]=normals[1+u16(bytes,cursor+4+2*k)]
            colorCorners[k]=paint
        end
        mesh:SetFaceNormals(face,normalCorners)
        mesh:SetFaceColors(face,colorCorners)
        cursor+=14
        if i%640==0 then self:budget() end
    end
    local p=finish(ticket,size,row.lit)
    p.Name=row.name
    p:SetAttribute("DuelTriangles",nt)
    self.triangles+=nt
    return {p=p,position=pos,size=size,row=row}
end
function Loader:mesh(bytes,row)
    return Static.build(buildMesh,self,bytes,row)
end

function Loader:read(key)
    local raw,record=decode(key)
    for _,row in record.meshes do
        self:budget()
        local item=self:mesh(raw,row)
        local list=self.templates[row.name]
        if not list then list={} self.templates[row.name]=list end
        table.insert(list,item)
    end
end

function Loader:place(name,parent,origin,scale,shadows,steps,rotation)
    local list=assert(self.templates[name],"Missing Blender piece "..name)
    for _,item in list do
        local p=item.p:Clone()
        p.Size=item.size*scale
        p.CFrame=F(origin)*(rotation or F())*F(item.position*scale)
        p.CastShadow=shadows and not item.row.lit
        p.Name=if item.row.lit and shadows then "North star" else name
        p.Parent=parent
        self.placed+=item.row.t
        if item.row.motion and steps then
            local r=item.row
            local pivot=F(origin+V(table.unpack(r.pivot)))
            table.insert(steps,{object=p,pivot=pivot,offset=pivot:ToObjectSpace(p.CFrame),motion=r.anim,speed=r.speed,amp=r.amp})
        end
    end
end

-- The scene owns the visible instances.
function Loader:releaseTemplates()
    for name,items in self.templates do
        for _,item in items do
            item.p:Destroy()
            for _,ticket in self.pending do
                if ticket.part==item.p then ticket.part=nil break end
            end
        end
        self.templates[name]=nil
    end
end

return Loader
