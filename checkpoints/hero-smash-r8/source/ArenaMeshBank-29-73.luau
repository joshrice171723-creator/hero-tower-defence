-- Decode one arena at a time. No external asset IDs, HTTP requests, or uploads.
-- The mesh factory is shared with the original static hero art. Clone the finished
-- templates, never the editable vertex arrays.
local AssetService=game:GetService("AssetService")
local Encoding=game:GetService("EncodingService")
local Static=require(script.Parent.StaticArt)
local unpackImage=require(game:GetService("ReplicatedStorage"):WaitForChild("ArenaTextureDelta"))
local Atlas=require(script.ArenaAtlas)
local V=Vector3.new
local F=CFrame.new
local white=Color3.new(1,1,1)
local u16,i16=buffer.readu16,buffer.readi16
local Loader={}
Loader.__index=Loader

local function decode(key,owner)
    local row=assert(Atlas[key],"No arena data for "..key)
    local chunks=table.create(#row.blocks)
    for i,block in row.blocks do
        chunks[i]=require(script.ArenaAtlas[block])
    end
    local compressed=Encoding:Base64Decode(buffer.fromstring(table.concat(chunks)))
    assert(buffer.len(compressed)==row.packed,"Bad arena packet "..key)
    local b=Encoding:DecompressBuffer(compressed,Enum.CompressionAlgorithm.Zstd)
    if row.codec then
        -- Decode only the requested image. Let the existing loader budget
        -- yield between rows and abort when this arena has been unloaded.
        assert(row.codec=="D" and buffer.len(b)==row.textureBytes,"Bad painting "..key)
        b=unpackImage(b,row.w,row.h,function() owner:budget() end)
    end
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
        if key:sub(1,8)=="Pavement" then
            -- SurfaceAppearance consumes EditableImage content, not opaque content.
            -- Hold all three maps for exactly the life of this arena.
            return {content=Content.fromObject(image),Destroy=function(record)
                record.content=nil
                image:Destroy()
            end}
        end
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

-- The stone texture is an orthographic render of 36 individually beveled
-- Blender pavers. Explicit UV islands retain continuous seams across the field.
local function buildPave(self,parent,origin,tint)
    local content=self:picture("Pavement")
    local ticket,mesh=self:allocate()
    local facing=mesh:AddNormal(V(0,1,0))
    local top={facing,facing,facing}
    local uv={}
    for _,p in {Vector2.new(0,0),Vector2.new(0,1),Vector2.new(1,1),Vector2.new(1,0)} do
        table.insert(uv,mesh:AddUV(p))
    end
    local function triangle(a,b,c,ta,tb,tc)
        local i=mesh:AddTriangle(a,b,c)
        mesh:SetFaceUVs(i,{uv[ta],uv[tb],uv[tc]})
        mesh:SetFaceNormals(i,top)
    end
    local nx,nz=10,7
    local points={}
    for i=0,nx do
        local row={}
        points[i]=row
        for j=0,nz do row[j]=mesh:AddVertex(V(464*(i/nx-.5),.025,304*(j/nz-.5))) end
    end
    for i=1,nx do
        for j=1,nz do
            local a,b,c,d=points[i-1][j-1],points[i-1][j],points[i][j],points[i][j-1]
            if (i+j)%2==0 then
                triangle(a,b,c,1,2,3)
                triangle(a,c,d,1,3,4)
            else
                triangle(a,b,c,3,4,1)
                triangle(a,c,d,3,1,2)
            end
        end
    end
    -- Two bottom triangles give the part a real nonzero bounding height.
    local a=mesh:AddVertex(V(-232,-.025,-152))
    local b=mesh:AddVertex(V(232,-.025,-152))
    local c=mesh:AddVertex(V(232,-.025,152))
    local d=mesh:AddVertex(V(-232,-.025,152))
    mesh:AddTriangle(a,b,c)
    mesh:AddTriangle(a,c,d)
    local slab=finish(ticket,V(464,.05,304),false)
    slab.Name="Tumbled limestone"
    local surface=assert(AssetService:CreateSurfaceAppearanceAsync({
        ColorMap=content,
        NormalMap=self:picture("PavementNormal"),
        RoughnessMap=self:picture("PavementRoughness")
    }),"Paving material creation failed")
    surface.Name="Gilded limestone"
    surface.Color=tint
    surface.Parent=slab
    parent:SetAttribute("ArenaPBR",true)
    slab.CFrame=F(origin+V(0,.021,0))
    slab.Parent=parent
    self.triangles+=142
    self.placed+=142
end
function Loader:pave(parent,origin,tint)
    return Static.build(buildPave,self,parent,origin,tint)
end

-- Instances already hold the same content. Only the flask templates need
-- to remain available for items spawning later in this round.
function Loader:releaseTemplates()
    for name,items in self.templates do
        if name=="Health" or name=="Mana" or name=="Focus" then continue end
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
