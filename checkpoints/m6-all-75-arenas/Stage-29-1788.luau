-- Local Studio model loader. All geometry is original position, normal and color data.
-- No HTTP or account assets are used. Only the visible animation channels deform.
local Assets = game:GetService("AssetService")
local Encoding = game:GetService("EncodingService")
local Http = game:GetService("HttpService")
local Run = game:GetService("RunService")
local player=game:GetService("Players").LocalPlayer
local scripts=player and player:FindFirstChild("PlayerScripts")
local sharedArt=scripts and scripts:FindFirstChild("StaticArt")
local Static=sharedArt and require(sharedArt)
local Stage = {}
Stage.__index=Stage
local V,CF,vzero,vone = Vector3.new,CFrame.new,Vector3.zero,Vector3.one
local f32,u16,u8,i8=buffer.readf32,buffer.readu16,buffer.readu8,buffer.readi8
local function unpackBank(folder)
    local frames=folder:GetChildren()
    table.sort(frames,function(a,b) return a.Name<b.Name end)
    local data=buffer.create(folder.Bytes.Value)
    local off=0
    for _,s in ipairs(frames) do
        if s.Name=='Bytes' then continue end
        local raw=Encoding:Base64Decode(buffer.fromstring(s.Value))
        local decoded=Encoding:DecompressBuffer(raw,Enum.CompressionAlgorithm.Zstd)
        buffer.copy(data,off,decoded)
        off+=buffer.len(decoded)
    end
    assert(off==buffer.len(data),"Incomplete scene bank")
    return data
end
local function triple(b,o)
    return V(f32(b,o),f32(b,o+4),f32(b,o+8))
end
local function vf(a)return V(a[1],a[2],a[3])end
local function qf(a)return CF(0,0,0,a[1],a[2],a[3],a[4])end
local function sample(b,a,t,cursors)
    local base,step,n = a[1],(a[2]+1)*4,a[3]
    local j=cursors[a] or 0
    local here=base+step*j
    if t<f32(b,here)-.001 or (j<n-2 and t>=f32(b,here+step*2)) then
        local l,h=0,n-1
        while l<h do
            local k=math.floor((l+h+1)/2)
            if f32(b,base+k*step)<=t+.0001 then l=k else h=k-1 end
        end
        j=l
    elseif j<n-1 and t>=f32(b,here+step)-.0001 then j+=1 end
    cursors[a]=j
    local x=base+j*step
    if a[4] or j>=n-1 then return x+4,x+4,0 end
    local s=f32(b,x)
    local frac=math.clamp((t-s)/math.max(.00001,f32(b,x+step)-s),0,1)
    return x+4,x+step+4,frac
end
local function xyz(b,a,t,cursors)
    local x,y,k=sample(b,a,t,cursors)
    local v=triple(b,x)
    if k<.0001 then return v end
    return v:Lerp(triple(b,y),k)
end
local function rot(b,a,t,cursors)
    local x,y,k=sample(b,a,t,cursors)
    local r=CF(0,0,0,f32(b,x),f32(b,x+4),f32(b,x+8),f32(b,x+12))
    if k<.0001 then return r end
    return r:Lerp(CF(0,0,0,f32(b,y),f32(b,y+4),f32(b,y+8),f32(b,y+12)),k)
end
-- Keep the original axes, material boundaries, scales, animation samplers and
-- visibility gates. Only construction order changes. Charge synchronous CPU
-- sections to the shared heartbeat budget, excluding asynchronous asset waits.
local function checkpoint(work,start)
    if work.budget>0 then
        work.left-=os.clock()-start
        while work.left<=0 and not work.stop do Run.Heartbeat:Wait() end
    end
    return os.clock()
end

-- Split the halo into bright filaments and a much thinner mantle.
-- Store optical density once, independent of the camera's local fade.
local function flameTransparency(part)
    local kind=part.Name:match("^aura%.(%a+)")
    if not kind or kind=="ring" or kind=="debris" then return end
    local lit=part.Material==Enum.Material.Neon
    if kind=="InnerFlame" then return if lit then .47 else .87 end
    if kind=="Meridian" or kind=="Spindrift" then return if lit then .37 else .83 end
    if kind=="Kindle" or kind=="Current" then return if lit then .74 else .95 end
    if kind=="Molten" or kind=="Aureate" then return if lit then .79 else .94 end
    return if lit then .58 else .92
end

local function install(self,it,s)
    if it.aura then
        local alpha=flameTransparency(s.part)
        if alpha then
            s.part.Transparency=alpha
            s.part.CastShadow=false
        end
    end
    if self.destroyed then error("Stage closed during asset conversion",0) end
    -- Fade may have been applied after the first promotion. Later aura pieces
    -- must inherit exactly the current local visibility of their owner.
    if not it.fx then
        local ref=self.fadeSource
        if ref then s.part.LocalTransparencyModifier=ref.LocalTransparencyModifier
        else self.fadeSource=s.part end
    end
    table.insert(it.surfaces,s)
    self.prepared+=1
    it.pending-=1
    if it.draw and self.drawPending then
        self.drawPending-=1
        if self.drawPending==0 then self.drawReady=true end
    end
end

-- Separate asset conversion latency from editable memory pressure. A worker
-- can wait on a MeshPart after releasing its temporary editor. Admission is
-- FIFO except for bounded backfill while the first body is being assembled.
local function releaseEditor(work,claim)
    if claim.editor then
        Static.endSurface(claim.editor)
        claim.editor=nil
    end
    if not claim.weight then return end
    work.active-=1
    work.weight-=claim.weight
    if claim.dense then work.dense-=1 end
    claim.weight=nil
end

local function packetWeight(packet)
    local n=packet[4]
    -- Position count alone misses the extra face attributes on hard seams.
    -- Units are a conservative complexity proxy, never a memory byte count.
    local weight=math.ceil(math.max(packet[9] or n,n*.40,packet[5]*.56))
    if #packet[7]>0 then weight=math.ceil(weight*1.5) end
    return weight
end

local function reserveEditor(self,work,claim,packet)
    local weight=packetWeight(packet)
    local dense=weight>=600
    claim.cost,claim.isDense,claim.bypasses=weight,dense,0
    local q=work.queue
    if claim.retry then table.insert(q,1,claim) else table.insert(q,claim) end
    while true do
        if self.destroyed or work.stop then error("Stage closed",0) end
        local room=work.active==0 or (work.active<work.limit
            and work.weight+weight<=work.capacity and (not dense or work.dense<work.denseLimit))
        if room and work.clock>=work.resume then
            local head=q[1]
            if head==claim then
                table.remove(q,1)
                break
            end
            -- A heavy editor must sometimes run alone. Use spare capacity
            -- only while it cannot fit. Never pass a retry. At most one
            -- full pool can pass any given request before the pool drains.
            if self.wave==1 and not head.retry and head.bypasses<work.bodyPasses and work.active>0
                and (work.weight+head.cost>work.capacity or (head.isDense and work.dense>=work.denseLimit)) then
                head.bypasses+=1
                table.remove(q,table.find(q,claim))
                break
            end
        end
        Run.Heartbeat:Wait()
    end
    claim.weight,claim.dense=weight,dense
    work.weight+=weight
    work.active+=1
    if dense then work.dense+=1 end
    local s=self.loadStats
    s.peakEditors=math.max(s.peakEditors,work.active)
    s.peakDense=math.max(s.peakDense,work.dense)
    s.peakWeight=math.max(s.peakWeight,work.weight)
end

local function constrained(why)
    local s=string.lower(tostring(why))
    return s:find("memory",1,true) or s:find("budget",1,true)
        or s:find("allocation",1,true) or s:find("throttl",1,true)
end

local function telemetry(self)
    local host=self.host
    if not host or not host.SetAttribute or self.destroyed then return end
    local st=self.loadStats
    host:SetAttribute("EditorPeak",st.peakEditors)
    host:SetAttribute("DensePeak",st.peakDense)
    host:SetAttribute("EditorRetries",st.retries)
    host:SetAttribute("PressureEvents",st.pressureEvents)
    host:SetAttribute("PressureCap",st.pressureCap)
    host:SetAttribute("LastBlocked",st.lastBlocked)
    host:SetAttribute("PlaybackBytes",self.bank.playbackBytes)
    host:SetAttribute("EditorWaitMs",math.round(st.waitSeconds*1000))
    host:SetAttribute("StreamWave",self.wave or 0)
    host:SetAttribute("StreamSeconds",math.round((os.clock()-st.start)*1000)*.001)
end

-- Compile sparse morph records once, inside the loader's CPU budget.
-- Persistent contiguous arrays replace the per-frame touched-vertex map.
-- Each row keeps the real editor ID after fixed-size conversion.
local function compileMorph(vertices,orig,keys,b,work)
    local count=#keys
    if count<1 or count>3 then return end
    local ids,base,one,two,three={},{},{},{},{}
    local rows={}
    local started=os.clock()
    for k,key in ipairs(keys) do
        local offset=key[1]
        local column=if k==1 then one elseif k==2 then two else three
        for j=1,key[2] do
            local i=u16(b,offset)+1
            local row=rows[i]
            if not row then
                row=#ids+1
                rows[i]=row
                ids[row],base[row],one[row]=vertices[i],orig[i],vzero
                if count>=2 then two[row]=vzero end
                if count==3 then three[row]=vzero end
            end
            column[row]=triple(b,offset+2)
            offset+=14
            if j%256==0 then started=checkpoint(work,started) end
        end
    end
    checkpoint(work,started)
    return {ids=ids,base=base,one=one,two=two,three=three,count=count}
end

-- Cosmetic data remains private to the Smash Edition donor. The original
-- indexed source buffer and pose tracks are never modified.
local function wardrobeMetal(name)
    return name:sub(1,6)=="Smash "
end
local crestIndex=Http:JSONDecode([==[[{"name": "Smash \u2022 shoulder insignia 908", "parent": 908, "offset": 0, "vertexCount": 24, "triangleCount": 8, "center": [0.0, 0.15999999999999998, 0.37], "kind": 0}, {"name": "Smash \u2022 shoulder crystal 908", "parent": 908, "offset": 480, "vertexCount": 24, "triangleCount": 8, "center": [0.0, 0.15999999999999998, 0.455], "kind": 1}, {"name": "Smash \u2022 shoulder insignia 909", "parent": 909, "offset": 960, "vertexCount": 24, "triangleCount": 8, "center": [0.0, 0.15999999999999998, 0.37], "kind": 0}, {"name": "Smash \u2022 shoulder crystal 909", "parent": 909, "offset": 1440, "vertexCount": 24, "triangleCount": 8, "center": [0.0, 0.15999999999999998, 0.455], "kind": 1}, {"name": "Smash \u2022 tournament pauldron 908 \u2022 gilt sculpted rim", "parent": 908, "offset": 1920, "vertexCount": 141, "triangleCount": 47, "center": [0.175, 0.025000000000000022, 0.5229999999999999], "kind": 0}, {"name": "Smash \u2022 tournament pauldron 908 \u2022 inset enamel", "parent": 908, "offset": 4740, "vertexCount": 15, "triangleCount": 5, "center": [0.1668, 0.02360000000000001, 0.6023], "kind": 0}, {"name": "Smash \u2022 tournament pauldron 908 \u2022 relief gem", "parent": 908, "offset": 5040, "vertexCount": 24, "triangleCount": 8, "center": [0.1457142857142857, 0.019999999999999997, 0.6113999999999999], "kind": 1}, {"name": "Smash \u2022 tournament pauldron 909 \u2022 gilt sculpted rim", "parent": 909, "offset": 5520, "vertexCount": 141, "triangleCount": 47, "center": [-0.175, 0.025000000000000022, 0.5229999999999999], "kind": 0}, {"name": "Smash \u2022 tournament pauldron 909 \u2022 inset enamel", "parent": 909, "offset": 8340, "vertexCount": 15, "triangleCount": 5, "center": [-0.1668, 0.023600000000000024, 0.6023], "kind": 0}, {"name": "Smash \u2022 tournament pauldron 909 \u2022 relief gem", "parent": 909, "offset": 8640, "vertexCount": 24, "triangleCount": 8, "center": [-0.1457142857142857, 0.020000000000000018, 0.6113999999999999], "kind": 1}, {"name": "Smash \u2022 duelist bracer 911 \u2022 gilt sculpted rim", "parent": 911, "offset": 9120, "vertexCount": 120, "triangleCount": 40, "center": [0.014999999999999986, -0.165, 0.5309999999999999], "kind": 0}, {"name": "Smash \u2022 duelist bracer 911 \u2022 inset enamel", "parent": 911, "offset": 11520, "vertexCount": 12, "triangleCount": 4, "center": [0.01079999999999999, -0.15286666666666668, 0.58285], "kind": 0}, {"name": "Smash \u2022 duelist bracer 911 \u2022 relief gem", "parent": 911, "offset": 11760, "vertexCount": 24, "triangleCount": 8, "center": [-1.3877787807814457e-17, -0.1216666666666667, 0.5888], "kind": 1}, {"name": "Smash \u2022 duelist bracer 929 \u2022 gilt sculpted rim", "parent": 929, "offset": 12240, "vertexCount": 120, "triangleCount": 40, "center": [-0.014999999999999986, -0.165, 0.6060000000000001], "kind": 0}, {"name": "Smash \u2022 duelist bracer 929 \u2022 inset enamel", "parent": 929, "offset": 14640, "vertexCount": 12, "triangleCount": 4, "center": [-0.01079999999999999, -0.15286666666666668, 0.65785], "kind": 0}, {"name": "Smash \u2022 duelist bracer 929 \u2022 relief gem", "parent": 929, "offset": 14880, "vertexCount": 24, "triangleCount": 8, "center": [0.0, -0.1216666666666667, 0.6638000000000001], "kind": 1}, {"name": "Smash \u2022 wing heraldry 946 \u2022 gilt sculpted rim", "parent": 946, "offset": 15360, "vertexCount": 120, "triangleCount": 40, "center": [0.825, -0.10999999999999999, 0.24100000000000002], "kind": 0}, {"name": "Smash \u2022 wing heraldry 946 \u2022 inset enamel", "parent": 946, "offset": 17760, "vertexCount": 12, "triangleCount": 4, "center": [0.8142666666666667, -0.11326666666666665, 0.29285], "kind": 0}, {"name": "Smash \u2022 wing heraldry 946 \u2022 relief gem", "parent": 946, "offset": 18000, "vertexCount": 24, "triangleCount": 8, "center": [0.7866666666666666, -0.12166666666666665, 0.2988], "kind": 1}, {"name": "Smash \u2022 aura prism 946 0", "parent": 946, "offset": 18480, "vertexCount": 24, "triangleCount": 8, "center": [0.97, -0.6, 0.18], "kind": 1}, {"name": "Smash \u2022 aura prism 946 1", "parent": 946, "offset": 18960, "vertexCount": 24, "triangleCount": 8, "center": [1.12, -0.95, 0.12], "kind": 1}, {"name": "Smash \u2022 aura prism 946 2", "parent": 946, "offset": 19440, "vertexCount": 24, "triangleCount": 8, "center": [1.22, -1.3, 0.06], "kind": 1}, {"name": "Smash \u2022 wing heraldry 954 \u2022 gilt sculpted rim", "parent": 954, "offset": 19920, "vertexCount": 120, "triangleCount": 40, "center": [-0.825, -0.10999999999999999, 0.24100000000000002], "kind": 0}, {"name": "Smash \u2022 wing heraldry 954 \u2022 inset enamel", "parent": 954, "offset": 22320, "vertexCount": 12, "triangleCount": 4, "center": [-0.8142666666666667, -0.11326666666666665, 0.29285], "kind": 0}, {"name": "Smash \u2022 wing heraldry 954 \u2022 relief gem", "parent": 954, "offset": 22560, "vertexCount": 24, "triangleCount": 8, "center": [-0.7866666666666666, -0.12166666666666665, 0.2988], "kind": 1}, {"name": "Smash \u2022 aura prism 954 0", "parent": 954, "offset": 23040, "vertexCount": 24, "triangleCount": 8, "center": [-0.97, -0.6, 0.18], "kind": 1}, {"name": "Smash \u2022 aura prism 954 1", "parent": 954, "offset": 23520, "vertexCount": 24, "triangleCount": 8, "center": [-1.12, -0.95, 0.12], "kind": 1}, {"name": "Smash \u2022 aura prism 954 2", "parent": 954, "offset": 24000, "vertexCount": 24, "triangleCount": 8, "center": [-1.22, -1.3, 0.06], "kind": 1}]]==])
local crestBytes=[==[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gCOuR2E9PyiZ/0omAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcASOEavwAAgD5g5VC9DIIA47lWCtejO1K4nj5g5VC9DIIA47lWCtejO1K4nj4AAAAADIIA47lWSOEavwAAgD5g5VC9DIIA47lWCtejO1K4nj4AAAAADIIA47lWSOEavwAAgD4AAAAADIIA47lWSOEavwAAgD4AAAAACLOb47lWCtejO1K4nj4AAAAACLOb47lWZc+Luraphz6WQws9CLOb47lWSOEavwAAgD4AAAAACLOb47lWZc+Luraphz6WQws9CLOb47lWF5IGv8t8Wj6WQws9CLOb47lWF5IGv8t8Wj6WQws9BNOJ47lWZc+Luraphz6WQws9BNOJ47lWvb7puzQ2YT5g5VA9BNOJ47lWF5IGv8t8Wj6WQws9BNOJ47lWvb7puzQ2YT5g5VA9BNOJ47lWzYXkvpX5ND5g5VA9BNOJ47lWCtejO1K4nj5g5VC9w5EA47lWSOEaPwrXo7xg5VC9w5EA47lWSOEaPwrXo7wAAAAAw5EA47lWCtejO1K4nj5g5VC9w5EA47lWSOEaPwrXo7wAAAAAw5EA47lWCtejO1K4nj4AAAAAw5EA47lWCtejO1K4nj4AAAAA2rqd47lWSOEaPwrXo7wAAAAA2rqd47lWrNIDP11ImryWQws92rqd47lWCtejO1K4nj4AAAAA2rqd47lWrNIDP11ImryWQws92rqd47lWZc+Luraphz6WQws92rqd47lWZc+Luraphz6WQws96deK47lWrNIDP11ImryWQws96deK47lWIIjZPq+5kLxg5VA96deK47lWZc+Luraphz6WQws96deK47lWIIjZPq+5kLxg5VA96deK47lWvb7puzQ2YT5g5VA96deK47lWSOEaPwrXo7xg5VC9vmwA47lWPQqXPj0KV75g5VC9vmwA47lWPQqXPj0KV74AAAAAvmwA47lWSOEaPwrXo7xg5VC9vmwA47lWPQqXPj0KV74AAAAAvmwA47lWSOEaPwrXo7wAAAAAvmwA47lWSOEaPwrXo7wAAAAA2j+Y47lWPQqXPj0KV74AAAAA2j+Y47lWGEt+PmCbOr6WQws92j+Y47lWSOEaPwrXo7wAAAAA2j+Y47lWGEt+PmCbOr6WQws92j+Y47lWrNIDP11ImryWQws92j+Y47lWrNIDP11ImryWQws96iSI47lWGEt+PmCbOr6WQws96iSI47lWtYFOPoMsHr5g5VA96iSI47lWrNIDP11ImryWQws96iSI47lWtYFOPoMsHr5g5VA96iSI47lWIIjZPq+5kLxg5VA96iSI47lWPQqXPj0KV75g5VC94HsA47lWXI/CvVK4nr5g5VC94HsA47lWXI/CvVK4nr4AAAAA4HsA47lWPQqXPj0KV75g5VC94HsA47lWXI/CvVK4nr4AAAAA4HsA47lWPQqXPj0KV74AAAAA4HsA47lWPQqXPj0KV74AAAAA61Gh47lWXI/CvVK4nr4AAAAA61Gh47lWAlCyveFVib6WQws961Gh47lWPQqXPj0KV74AAAAA61Gh47lWAlCyveFVib6WQws961Gh47lWGEt+PmCbOr6WQws961Gh47lWGEt+PmCbOr6WQws98zKM47lWAlCyveFVib6WQws98zKM47lWqBCiveHmZ75g5VA98zKM47lWGEt+PmCbOr6WQws98zKM47lWqBCiveHmZ75g5VA98zKM47lWtYFOPoMsHr5g5VA98zKM47lWXI/CvVK4nr5g5VC9RWsA47lWUrjevuxRuL1g5VC9RWsA47lWUrjevuxRuL0AAAAARWsA47lWXI/CvVK4nr5g5VC9RWsA47lWUrjevuxRuL0AAAAARWsA47lWXI/CvVK4nr4AAAAARWsA47lWXI/CvVK4nr4AAAAALUag47lWUrjevuxRuL0AAAAALUag47lWdEnCvjrcob2WQws9LUag47lWXI/CvVK4nr4AAAAALUag47lWdEnCvjrcob2WQws9LUag47lWAlCyveFVib6WQws9LUag47lWAlCyveFVib6WQws9GyqL47lWdEnCvjrcob2WQws9GyqL47lWl9qlvolmi71g5VA9GyqL47lWAlCyveFVib6WQws9GyqL47lWl9qlvolmi71g5VA9GyqL47lWqBCiveHmZ75g5VA9GyqL47lWUrjevuxRuL1g5VC9cjkA47lWSOEavwAAgD5g5VC9cjkA47lWSOEavwAAgD4AAAAAcjkA47lWUrjevuxRuL1g5VC9cjkA47lWSOEavwAAgD4AAAAAcjkA47lWUrjevuxRuL0AAAAAcjkA47lWUrjevuxRuL0AAAAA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AADsUTg9TCij/+eRAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcAAAAAAD0K1z0AAAAATNhd/+eRrkdhvQAAAAAAAAAATNhd/+eRAAAAAAAAAADsUTi9TNhd/+eRAAAAAD0K1z0AAAAAtNhd/+eRAAAAAAAAAADsUTi9tNhd/+eRrkdhPQAAAAAAAAAAtNhd/+eRAAAAAD0K1z0AAAAAtNij/+eRrkdhPQAAAAAAAAAAtNij/+eRAAAAAAAAAADsUTg9tNij/+eRAAAAAD0K1z0AAAAATNij/+eRAAAAAAAAAADsUTg9TNij/+eRrkdhvQAAAAAAAAAATNij/+eRAAAAAD0K170AAAAATChd/+eRAAAAAAAAAADsUTi9TChd/+eRrkdhvQAAAAAAAAAATChd/+eRAAAAAD0K170AAAAAtChd/+eRrkdhPQAAAAAAAAAAtChd/+eRAAAAAAAAAADsUTi9tChd/+eRAAAAAD0K170AAAAAtCij/+eRAAAAAAAAAADsUTg9tCij/+eRrkdhPQAAAAAAAAAAtCij/+eRAAAAAD0K170AAAAATCij/+eRrkdhvQAAAAAAAAAATCij/+eRAAAAAAAAAADsUTg9TCij/+eRAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcAAAAAAD0K1z0AAAAATNhd/+eRrkdhvQAAAAAAAAAATNhd/+eRAAAAAAAAAADsUTi9TNhd/+eRAAAAAD0K1z0AAAAAtNhd/+eRAAAAAAAAAADsUTi9tNhd/+eRrkdhPQAAAAAAAAAAtNhd/+eRAAAAAD0K1z0AAAAAtNij/+eRrkdhPQAAAAAAAAAAtNij/+eRAAAAAAAAAADsUTg9tNij/+eRAAAAAD0K1z0AAAAATNij/+eRAAAAAAAAAADsUTg9TNij/+eRrkdhvQAAAAAAAAAATNij/+eRAAAAAD0K170AAAAATChd/+eRAAAAAAAAAADsUTi9TChd/+eRrkdhvQAAAAAAAAAATChd/+eRAAAAAD0K170AAAAAtChd/+eRrkdhPQAAAAAAAAAAtChd/+eRAAAAAAAAAADsUTi9tChd/+eRAAAAAD0K170AAAAAtCij/+eRAAAAAAAAAADsUTg9tCij/+eRrkdhPQAAAAAAAAAAtCij/+eRAAAAAD0K170AAAAATCij/+eRrkdhvQAAAAAAAAAATCij/+eRAAAAAAAAAADsUTg9TCij/+eRAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcAUrjePuxRuL1g5VC9u2sAyVotXI/CPVK4nr5g5VC9u2sAyVotXI/CPVK4nr4AAAAAu2sAyVotUrjePuxRuL1g5VC9u2sAyVotXI/CPVK4nr4AAAAAu2sAyVotUrjePuxRuL0AAAAAu2sAyVotUrjePuxRuL0AAAAA00agyVotXI/CPVK4nr4AAAAA00agyVotAlCyPeFVib6WQws900agyVotUrjePuxRuL0AAAAA00agyVotAlCyPeFVib6WQws900agyVotdEnCPjrcob2WQws900agyVotdEnCPjrcob2WQws95SqLyVotAlCyPeFVib6WQws95SqLyVotqBCiPeHmZ75g5VA95SqLyVotdEnCPjrcob2WQws95SqLyVotqBCiPeHmZ75g5VA95SqLyVotl9qlPolmi71g5VA95SqLyVotXI/CPVK4nr5g5VC9IHsAyVotPQqXvj0KV75g5VC9IHsAyVotPQqXvj0KV74AAAAAIHsAyVotXI/CPVK4nr5g5VC9IHsAyVotPQqXvj0KV74AAAAAIHsAyVotXI/CPVK4nr4AAAAAIHsAyVotXI/CPVK4nr4AAAAAFVGhyVotPQqXvj0KV74AAAAAFVGhyVotGEt+vmCbOr6WQws9FVGhyVotXI/CPVK4nr4AAAAAFVGhyVotGEt+vmCbOr6WQws9FVGhyVotAlCyPeFVib6WQws9FVGhyVotAlCyPeFVib6WQws9DTKMyVotGEt+vmCbOr6WQws9DTKMyVottYFOvoMsHr5g5VA9DTKMyVotAlCyPeFVib6WQws9DTKMyVottYFOvoMsHr5g5VA9DTKMyVotqBCiPeHmZ75g5VA9DTKMyVotPQqXvj0KV75g5VC9QmwAyVotSOEavwrXo7xg5VC9QmwAyVotSOEavwrXo7wAAAAAQmwAyVotPQqXvj0KV75g5VC9QmwAyVotSOEavwrXo7wAAAAAQmwAyVotPQqXvj0KV74AAAAAQmwAyVotPQqXvj0KV74AAAAAJj+YyVotSOEavwrXo7wAAAAAJj+YyVotrNIDv11ImryWQws9Jj+YyVotPQqXvj0KV74AAAAAJj+YyVotrNIDv11ImryWQws9Jj+YyVotGEt+vmCbOr6WQws9Jj+YyVotGEt+vmCbOr6WQws9FiSIyVotrNIDv11ImryWQws9FiSIyVotIIjZvq+5kLxg5VA9FiSIyVotGEt+vmCbOr6WQws9FiSIyVotIIjZvq+5kLxg5VA9FiSIyVottYFOvoMsHr5g5VA9FiSIyVotSOEavwrXo7xg5VC9PZEAyVotCteju1K4nj5g5VC9PZEAyVotCteju1K4nj4AAAAAPZEAyVotSOEavwrXo7xg5VC9PZEAyVotCteju1K4nj4AAAAAPZEAyVotSOEavwrXo7wAAAAAPZEAyVotSOEavwrXo7wAAAAAJrqdyVotCteju1K4nj4AAAAAJrqdyVotZc+LOraphz6WQws9JrqdyVotSOEavwrXo7wAAAAAJrqdyVotZc+LOraphz6WQws9JrqdyVotrNIDv11ImryWQws9JrqdyVotrNIDv11ImryWQws9F9eKyVotZc+LOraphz6WQws9F9eKyVotvb7pOzQ2YT5g5VA9F9eKyVotrNIDv11ImryWQws9F9eKyVotvb7pOzQ2YT5g5VA9F9eKyVotIIjZvq+5kLxg5VA9F9eKyVotCteju1K4nj5g5VC99IIAyVotSOEaPwAAgD5g5VC99IIAyVotSOEaPwAAgD4AAAAA9IIAyVotCteju1K4nj5g5VC99IIAyVotSOEaPwAAgD4AAAAA9IIAyVotCteju1K4nj4AAAAA9IIAyVotCteju1K4nj4AAAAA+LObyVotSOEaPwAAgD4AAAAA+LObyVotF5IGP8t8Wj6WQws9+LObyVotCteju1K4nj4AAAAA+LObyVotF5IGP8t8Wj6WQws9+LObyVotZc+LOraphz6WQws9+LObyVotZc+LOraphz6WQws9/NOJyVotF5IGP8t8Wj6WQws9/NOJyVotzYXkPpX5ND5g5VA9/NOJyVotZc+LOraphz6WQws9/NOJyVotzYXkPpX5ND5g5VA9/NOJyVotvb7pOzQ2YT5g5VA9/NOJyVotSOEaPwAAgD5g5VC9jjkAyVotUrjePuxRuL1g5VC9jjkAyVotUrjePuxRuL0AAAAAjjkAyVotSOEaPwAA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rkdhPQAAAAAAAAAAtCij/00oAAAAAD0K170AAAAATCij/00orkdhvQAAAAAAAAAATCij/00oAAAAAAAAAADsUTg9TCij/00oAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcAAAAAAD0K1z0AAAAATNhd/00orkdhvQAAAAAAAAAATNhd/00oAAAAAAAAAADsUTi9TNhd/00oAAAAAD0K1z0AAAAAtNhd/00oAAAAAAAAAADsUTi9tNhd/00orkdhPQAAAAAAAAAAtNhd/00oAAAAAD0K1z0AAAAAtNij/00orkdhPQAAAAAAAAAAtNij/00oAAAAAAAAAADsUTg9tNij/00oAAAAAD0K1z0AAAAATNij/00oAAAAAAAAAADsUTg9TNij/00orkdhvQAAAAAAAAAATNij/00oAAAAAD0K170AAAAATChd/00oAAAAAAAAAADsUTi9TChd/00orkdhvQAAAAAAAAAATChd/00oAAAAAD0K170AAAAAtChd/00orkdhPQAAAAAAAAAAtChd/00oAAAAAAAAAADsUTi9tChd/00oAAAAAD0K170AAAAAtCij/00oAAAAAAAAAADsUTg9tCij/00orkdhPQAAAAAAAAAAtCij/00oAAAAAD0K170AAAAATCij/00orkdhvQAAAAAAAAAATCij/00oAAAAAAAAAADsUTg9TCij/00oAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcAAAAAAD0K1z0AAAAATNhd/00orkdhvQAAAAAAAAAATNhd/00oAAAAAAAAAADsUTi9TNhd/00oAAAAAD0K1z0AAAAAtNhd/00oAAAAAAAAAADsUTi9tNhd/00orkdhPQAAAAAAAAAAtNhd/00oAAAAAD0K1z0AAAAAtNij/00orkdhPQAAAAAAAAAAtNij/00oAAAAAAAAAADsUTg9tNij/00oAAAAAD0K1z0AAAAATNij/00oAAAAAAAAAADsUTg9TNij/00orkdhvQAAAAAAAAAATNij/00oAAAAAD0K170AAAAATChd/00oAAAAAAAAAADsUTi9TChd/00orkdhvQAAAAAAAAAATChd/00oAAAAAD0K170AAAAAtChd/00orkdhPQAAAAAAAAAAtChd/00oAAAAAAAAAADsUTi9tChd/00oAAAAAD0K170AAAAAtCij/00oAAAAAAAAAADsUTg9tCij/00orkdhPQAAAAAAAAAAtCij/00oAAAAAD0K170AAAAATCij/00orkdhvQAAAAAAAAAATCij/00oAAAAAAAAAADsUTg9TCij/00oAAABAAIAAwAEAAUABgAHAAgACQAKAAsADAANAA4ADwAQABEAEgATABQAFQAWABcA]==]
local function addWardrobe(scene,bank)
    local raw=Encoding:Base64Decode(buffer.fromstring(crestBytes))
    local original=buffer.len(bank)
    local data=buffer.create(original+buffer.len(raw))
    buffer.copy(data,0,bank);buffer.copy(data,original,raw)
    for _,o in crestIndex do
        table.insert(scene.nodes,{o.name,o.parent,{0,0,0},{0,0,0,1},{1,1,1},0,0,0,0})
        local at=original+o.offset
        table.insert(scene.packets,{#scene.nodes,o.kind,at,o.vertexCount,o.triangleCount,o.center,{},false,o.vertexCount,at})
    end
    return data
end

local function readSurface(self,packet,work,claim)
    local it=self.nodes[packet[1]]
    local b=self.bank.data
    local off,n,nF=packet[3],packet[4],packet[5]
    -- Cache the static geometry once, with distinct instance transforms.
    local duplicate=packet[10] and self.rigid[packet[10]]
    if duplicate then
        claim.copy=true
        local started=os.clock()
        local part=duplicate.part:Clone()
        claim.part=part
        -- A live donor may already be posed at an arbitrary animated scale.
        -- Keep bind extents for the clone. Never multiply that scale twice.
        part.Size=duplicate.size
        part.LocalTransparencyModifier=0
        part.Name=it.name..(if packet[2]==1 then " • radiance" else "")
        part.CastShadow=packet[2]==0 and not it.fx
        install(self,it,{part=part,offset=vf(packet[6]),size=duplicate.size,tri=nF,lastScale=vzero})
        claim.part=nil
        self.copied+=1
        checkpoint(work,started)
        return
    end
    reserveEditor(self,work,claim,packet)
    -- Acquire only after the local priority queue grants admission.
    -- Never block a different scene while waiting for another Vesper packet.
    if Static then claim.editor=Static.beginSurface() end
    if self.destroyed or work.stop then error("Stage closed",0) end
    local edit=if Static then Static.allocate(claim) else Assets:CreateEditableMesh()
    assert(edit,"Mesh allocation failed in the Studio client")
    claim.mesh=edit
    local started=os.clock()
    local vertices,colors,normals=table.create(n),table.create(n),table.create(n)
    local tintMap,normMap={},{}
    local useMorph=#packet[7]>0
    local orig=if useMorph then table.create(n) else nil
    local weld=packet[8]
    local order=if useMorph then {} else nil
    for j=1,n do
        local parent=if weld then u16(b,weld+(j-1)*2)+1 else j
        if parent==j then
            local pos=triple(b,off)
            vertices[j]=edit:AddVertex(pos)
            if orig then orig[j]=pos;order[#order+1]=j end
        else
            vertices[j]=vertices[parent]
        end
        local nx,ny,nz=i8(b,off+12),i8(b,off+13),i8(b,off+14)
        local key=(nx*256+ny)*256+nz
        if not normMap[key] then
            local v=V(nx,ny,nz)
            normMap[key]=edit:AddNormal(if v.Magnitude>.01 then v.Unit else Vector3.yAxis)
        end
        normals[j]=normMap[key]
        local r,g,bl=u8(b,off+15),u8(b,off+16),u8(b,off+17)
        local id=(r*256+g)*256+bl
        if not tintMap[id] then tintMap[id]=edit:AddColor(Color3.fromRGB(r,g,bl),1) end
        colors[j]=tintMap[id]
        off+=18
        if j%256==0 then started=checkpoint(work,started) end
    end
    local cc,nn={},{}
    for j=1,nF do
        local x,y,z=1+u16(b,off),1+u16(b,off+2),1+u16(b,off+4)
        local face=edit:AddTriangle(vertices[x],vertices[y],vertices[z])
        cc[1],cc[2],cc[3]=colors[x],colors[y],colors[z]
        nn[1],nn[2],nn[3]=normals[x],normals[y],normals[z]
        edit:SetFaceColors(face,cc)
        edit:SetFaceNormals(face,nn)
        off+=6
        if j%128==0 then started=checkpoint(work,started) end
    end
    checkpoint(work,started)
    -- Use temporary content for rigid pieces. Only animated vertices need
    -- an editor. Fix their topology and release the mutable source.
    local content
    if useMorph and it.weights then
        local ok,mesh=pcall(function()
            return Assets:CreateEditableMeshAsync(Content.fromObject(edit),{FixedSize=true})
        end)
        if not ok and not constrained(mesh) then error(mesh,0) end
        if ok and mesh then
            edit:Destroy()
            claim.mesh=mesh
            edit=mesh
            local ids=mesh:GetVertices()
            assert(#ids==(packet[9] or n),"Vertex count changed while freezing the surface")
            for j,id in ipairs(ids) do vertices[order[j]]=id end
        elseif claim.failures>=2 then
            -- When there is no room for a second temporary copy, retain the
            -- original editable with its existing IDs and all morph channels.
            self.loadStats.mutableFallbacks+=1
        else
            error("Insufficient memory for a fixed-size animation surface",0)
        end
        content=Content.fromObject(edit)
    else
        local status,opaque=Assets:CreateDataModelContentAsync(Content.fromObject(edit))
        edit:Destroy()
        claim.mesh=nil
        edit=nil
        assert(status==Enum.CreateContentResult.Success,"Static surface conversion failed: "..tostring(status))
        content=opaque
    end
    releaseEditor(work,claim)
    local part=Assets:CreateMeshPartAsync(content,{CollisionFidelity=Enum.CollisionFidelity.Box,RenderFidelity=Enum.RenderFidelity.Precise})
    claim.part=part
    part.Name=it.name..(if packet[2]==1 then " • radiance" else "")
    part.Color=Color3.new(1,1,1)
    part.Material=if packet[2]==1 then Enum.Material.Neon elseif it.wardrobeMetal then Enum.Material.Metal else Enum.Material.SmoothPlastic
    if it.wardrobeMetal and packet[2]==0 then part.Reflectance=.055 end
    part.CastShadow=packet[2]==0 and not it.fx
    part.Anchored=true
    part.CanCollide=false;part.CanQuery=false;part.CanTouch=false
    local s={part=part,mesh=edit,offset=vf(packet[6]),size=part.Size,tri=nF,visible=false,last={},lastScale=Vector3.zero}
    if useMorph and it.weights then
        s.keys=packet[7]
        s.columns=compileMorph(vertices,orig,s.keys,b,work)
        if not s.columns then s.vertices=vertices;s.orig=orig;s.changed={} end
    end
    if packet[10] and not useMorph then self.rigid[packet[10]]=s end
    install(self,it,s)
    claim.part,claim.mesh=nil,nil
end
local function apply(s,node,b,quick)
    if not s.keys then return end
    local weights=node.w
    if not weights then return end
    local changed=false
    local eps=if quick then (if node.wing then .055 else .018) else .001
    -- During locomotion the parent bones do the main flapping. Keep those
    -- transforms at render rate and avoid rebuilding subpixel quill bends.
    if quick and node.wing and math.abs(weights[1])<.155 and math.abs(weights[2])<.34 then
        if not s.last[1] or (s.last[1]==0 and s.last[2]==0) then return end
        weights={0,0}
    end
    for i=1,#weights do
        if math.abs(weights[i]-(s.last[i] or 0))>eps then changed=true;break end
    end
    if not changed then return end
    local cols=s.columns
    if cols then
        local ids,base,one,two,three=cols.ids,cols.base,cols.one,cols.two,cols.three
        local a,c,d=weights[1] or 0,weights[2] or 0,weights[3] or 0
        s.last[1],s.last[2],s.last[3]=a,c,d
        local mesh=s.mesh
        if cols.count==1 then
            for i=1,#ids do mesh:SetPosition(ids[i],base[i]+one[i]*a) end
        elseif cols.count==2 then
            for i=1,#ids do mesh:SetPosition(ids[i],base[i]+one[i]*a+two[i]*c) end
        else
            for i=1,#ids do mesh:SetPosition(ids[i],base[i]+one[i]*a+two[i]*c+three[i]*d) end
        end
        return
    end
    local touched=s.changed
    table.clear(touched)
    for i,indices in ipairs(s.keys) do
        local w=weights[i] or 0
        local last=s.last[i] or 0
        s.last[i]=w
        if math.abs(w)>.0001 or math.abs(last)>.0001 then
            local start=indices[1]
            for j=1,indices[2] do
                local id=u16(b,start)+1
                touched[id]=(touched[id] or s.orig[id])+triple(b,start+2)*w
                start+=14
            end
        end
    end
    for j,p in pairs(touched) do s.mesh:SetPosition(s.vertices[j],p) end
end
-- Rebuild the live traversal only at a cast boundary. A V11 idle frame
-- has 324 fighter nodes. The other 648 belong to the film and spell bank.
-- Unparent the previous cast once, even when a different spell interrupts it.
local function visitList(self,live)
    if not live then
        self.liveKey=nil
        return self.nodes
    end
    local key=live.key or false
    local only=not not live.bodyOnly
    local native=live.nativeTotalityFrame~=nil
    local kit=if live.nativeKitFrame then live.nativeKitKey else nil
    if self.liveKey==key and self.bodyPass==only and self.nativeTotalityPass==native and self.nativeKitPass==kit then return self.poseNodes end
    self.liveKey,self.bodyPass,self.nativeTotalityPass,self.nativeKitPass=key,only,native,kit
    local list=self.poseNodes or table.create(384)
    table.clear(list)
    for _,it in ipairs(self.nodes) do
        local needed=not it.fx or (native and (not it.up or it.nativeTotalityBranch))
            or (kit and (not it.up or (it.branch==kit and not it.draw and not it.kitProjectile)))
            or (key and (not it.up or (it.branch==key and (not only or it.draw))))
        if needed then
            list[#list+1]=it
        elseif it.on then
            it.on=false
            for _,s in ipairs(it.surfaces) do
                if s.visible then s.part.Parent=nil;s.visible=false end
            end
        end
    end
    self.poseNodes=list
    return list
end
-- Read the same three joints and crossfade as the body pass, before
-- emitting any meshes. This keeps both wings and the weapon on the root.
local function edgeShoulder(self,root,t,live)
    local at,scale=root.mat,root.worldScale
    for _,name in {"◆ Hips","◆ Chest","◆ UpperArm.L"} do
        local child=self.named[name]
        if not child then return end
        local b,cursors=self.bank.data,self.cursors
        local v=if child.translate then xyz(b,child.translate,t,cursors) else child.v
        local r=if child.rotate then rot(b,child.rotate,t,cursors) else child.q
        if child.joint and live.blend<1 then
            local a,q=child.vFrom,child.rFrom
            if child.lastPose~=live.tag then a,q=child.prevV,child.prevR end
            if a then v,r=a:Lerp(v,live.blend),q:Lerp(r,live.blend) end
        end
        at*=r+v*scale
        scale*=child.s
    end
    return at.Position
end

function Stage:update(t,opts)
    -- Mirrors share immutable animation samples, but play different clips.
    -- Store the cursor locally so one actor never seeks on behalf of another.
    local cursors=self.cursors
    if not cursors then cursors={} self.cursors=cursors end
    local vis=0;local tris=0
    local b=self.bank.data
    local live=opts.live
    local tm=if live then os.clock() else 0
    local geom=0
    local list=visitList(self,live)
    local sampled,moved=0,0
    for _,it in ipairs(list) do
        -- Empty effect leaves have no descendants to position. This also
        -- keeps pending aura geometry out of the most expensive load frames.
        if live and not it.hasChildren and not it.surfaces[1]
            and ((it.aura and not it.innerFlame) or (it.fx and not it.dynamic)) then continue end
        sampled+=1
        local p=it.up
        local allow=not p or p.on
        -- Ringout owns a simulated projectile. In a mirror Duel the replica
        -- still launches its own held fork, with no duplicate arrow mesh.
        if live and live.externalProjectile and it.name=="◆ Ruinspike"
            and ((live.key=="Hold L" and t>=49 and t<74) or (live.key=="R" and t>=874 and t<892)) then allow=false end
        if it.aura and not opts.aura then allow=false end
        if live and it.name=="aura.ring" and live.noFloor then allow=false end
        if it.name=="Practice • Toggle" and not opts.targets then allow=false end
        if it.name=="Arena • Stage" and not opts.floor then allow=false end
        local k=if it.cyclic then (opts.auraFrame or t+(opts.phase or 0)) else t
        if it.nativeTotalityBranch and live and live.nativeTotalityFrame then k=live.nativeTotalityFrame end
        if live and live.nativeKitFrame and it.branch==live.nativeKitKey and not it.draw then k=live.nativeKitFrame end
        if live and live.solarPose and it.solarLower then
            k=live.solarPose
        elseif live and it.leg and live.stride then k=live.stride end
        local sc=if allow and it.scale then xyz(b,it.scale,k,cursors) else it.s
        if it.name=="Practice • Toggle" and opts.targets then sc=vone end
        if it.wardrobePulse and live then
            sc*=.86+.14*math.sin((live.time or 0)*4+it.wardrobePhase)
        end
        if it.wardrobeFlame then sc*=.91 end
        if it.wardrobeMantle and live then sc*=.97+.03*math.sin((live.time or 0)*5) end
        local on=allow and math.max(sc.X,sc.Y,sc.Z)>.0003
        it.on=on
        if on then
            local v=if it.translate then xyz(b,it.translate,k,cursors) else it.v
            if it.name=="◆ Root" and opts.yOffset then v+=Vector3.yAxis*opts.yOffset end
            local r=if it.rotate then rot(b,it.rotate,k,cursors) else it.q
            if live and (it.wardrobeFlame or it.wardrobeMantle) then
                local phase=if it.name:find("-1",1,true) then .8 else 0
                local amplitude=if it.wardrobeFlame then .23 else .20
                r*=CFrame.Angles(0,amplitude*math.sin((live.time or 0)*3.5+phase),0)
            end
            -- Retarget before the existing joint crossfade. A jump or
            -- attack therefore leaves the last displayed walking pose.
            if live and live.stepDir and it.leg then v,r=live:stepLeg(it,v,r) end
            if live and it.joint then
                if it.lastPose~=live.tag then
                    it.vFrom,it.rFrom=it.prevV,it.prevR
                    it.lastPose=live.tag
                end
                if it.vFrom and live.blend<1 then
                    v=it.vFrom:Lerp(v,live.blend)
                    r=it.rFrom:Lerp(r,live.blend)
                end
                it.prevV,it.prevR=v,r
            end
            if p then
                it.mat=p.mat*(r+v*p.worldScale)
                it.worldScale=sc*p.worldScale
            else
                local unit=if live then live.unit or 1 else 1
                it.mat=r+v*unit;it.worldScale=sc*unit
            end
            if live and it.dynamic then
                it.mat=live:adjust(it,it.mat,if (it.nativeTotalityBranch and live.nativeTotalityFrame) or (live.nativeKitFrame and it.branch==live.nativeKitKey) then k else t)
            end
            -- Apply before children inherit their parent and before bulk move.
            -- Non-Smash animation and effects continue on their original tracks.
            if live and live.smashEdge and (it.name=="◆ Root" or it.name=="◆ UpperArm.L" or it.name=="◆ Forearm.L") then
                local edge=live.smashEdge
                local shoulder=if it.name=="◆ Root" and edge.grip and edge.grip>0
                    then edgeShoulder(self,it,t,live) else nil
                it.mat=edge.apply(edge,it,self.named,shoulder)
            end
            if it.weights then
                local x,y,w=sample(b,it.weights,k,cursors)
                for i=1,it.weights[2] do
                    local f=f32(b,x)
                    it.w[i]=f+(f32(b,y)-f)*w
                    x+=4;y+=4
                end
            end
        end
        for _,s in ipairs(it.surfaces) do
            if on and (it.pending or 0)==0 then
                if s.keys then
                    local t0=if live then os.clock() else 0
                    apply(s,it,b,live or opts.quick)
                    if live then geom+=os.clock()-t0 end
                end
                local scale=it.worldScale
                local tolerance=if live and it.cyclic then .022 else .0001
                if (scale-s.lastScale).Magnitude>tolerance then
                    s.part.Size=(scale*s.size):Max(V(.001,.001,.001))
                    s.lastScale=scale
                end
                vis+=1
                tris+=s.tri
                if scale~=s.localScale then
                    s.localScale=scale
                    s.localOffset=CF(s.offset*scale)
                end
                local world=it.mat*s.localOffset
                if not s.visible then
                    s.part.CFrame=world
                    s.part.Parent=it.folder
                    s.visible=true
                elseif world~=s.previousWorld then
                    moved+=1
                    self.parts[moved]=s.part
                    self.transforms[moved]=world
                end
                s.previousWorld=world
            elseif s.visible then
                s.part.Parent=nil
                s.visible=false
            end
        end
    end
    for i=#self.parts,moved+1,-1 do self.parts[i]=nil;self.transforms[i]=nil end
    local tb=if live then os.clock() else 0
    if moved>0 then workspace:BulkMoveTo(self.parts,self.transforms,Enum.BulkMoveMode.FireCFrameChanged) end
    if live then
        self.geomMs=geom*1000
        self.bulkMs=(os.clock()-tb)*1000
        self.stageMs=(os.clock()-tm)*1000
    end
    self.visible=vis;self.tris=tris
    self.visited,self.moved=sampled,moved
end
function Stage.new(source,parent,smashEdition,softAuraReady)
    local scene=Http:JSONDecode(buffer.tostring(unpackBank(source.Index)))
    local bank=unpackBank(source.Surface)
    if smashEdition then bank=addWardrobe(scene,bank) end
    local self=setmetatable({bank={data=bank},nodes={},named={},prepared=0,parts={},transforms={},packets=scene.packets,clips=scene.clips},Stage)
    self.host=parent
    local hero=Instance.new('Folder');hero.Name="Vesper";hero.Parent=parent
    local fx=Instance.new('Folder');fx.Name="Eclipse arena";fx.Parent=parent
    self.heroFolder,self.effectFolder=hero,fx
    for index,n in ipairs(scene.nodes) do
        local up=self.nodes[n[2]]
        if up then up.hasChildren=true end
        local aura=n[1]:sub(1,5)=="aura."
        local isFx=if up then up.fx else n[1]~="◆ Root"
        local w=n[9]~=0 and n[9]
        local item={name=n[1],up=up,fx=isFx,v=vf(n[3]),q=qf(n[4]),s=vf(n[5]),surfaces={},weights=w,w=if w then {} else nil,
            translate=n[6]~=0 and n[6],rotate=n[7]~=0 and n[7],scale=n[8]~=0 and n[8],aura=aura,
            cyclic=aura and n[1]~="aura.fire" and n[1]~="aura.ring" and n[1]~="aura.debris",folder=if isFx then fx else hero}
        item.fxRoot=up and up.name=="FX | 1 unit = 1 stud"
        item.wing=n[1]:sub(1,5)=="wings"
        item.innerFlame=aura and n[1]:find("aura.InnerFlame",1,true)==1
        item.dynamic=(not up or item.fxRoot or n[1]=="aura.ring" or n[1]=="◆ Ruinspike" or n[1]=="Totality • Accretion")
        item.thigh=if n[1]=="◆ Thigh.L" then 1 elseif n[1]=="◆ Thigh.R" then -1 else nil
        item.shin=n[1]=="◆ Shin.L" or n[1]=="◆ Shin.R"
        item.leg=n[1]:find("◆ Thigh.",1,true) or n[1]:find("◆ Shin.",1,true) or n[1]:find("◆ Foot.",1,true)
        -- The held sun keeps its authored arms, palms and upper body.
        -- Sample locomotion on the pelvis, both leg chains and wing rig.
        item.solarLower=item.leg or item.wing or n[1]=="◆ Root" or n[1]=="◆ Hips"
            or n[1]:find("◆ Tabard.",1,true) or n[1]:find("◆ Wing.",1,true)
        item.joint=n[1]:sub(1,3)=="◆" and n[1]~="◆ Root" and n[1]~="◆ Bow" and n[1]~="◆ Star"
        if item.fxRoot then
            local id=n[1]
            item.group=false
            for key,prefix in pairs({L="Basic • Fault Spark",["R tap"]="Basic • Halo Reaver",R="Basic • Crownfall",
                Q="Verdict • Twin Verdict",E="Sunder • Effect gate",T="Shear • Flight lane",["Hold L"]="draw | ",["Hold R"]="Totality • Flight"}) do
                if id:sub(1,#prefix)==prefix then item.group=key;break end
            end
            if id=="strike.Contact" then item.group="Hold L" end
            if id:find("Basic • Totality firework",1,true)==1 or id:find("Firestorm • ",1,true)==1 then item.group="Hold R" end
        end
        item.branch=if item.fxRoot then item.group else up and up.branch
        item.nativeTotalityBranch=n[1]=="Totality • Flight" or (up and up.nativeTotalityBranch) or false
        -- These actual static geometry assets are cloned independently and
        -- placed on authoritative projectile snapshots, not the body clock.
        local name=n[1]
        item.kitProjectile=(up and up.kitProjectile) or name=="Basic • Fault Spark  /  Flashpoint"
            or name=="Basic • Fault Spark  /  Furnace tongues"
            or name=="Basic • Halo Reaver  /  Hollow solar blade"
            or name=="Basic • Halo Reaver  /  Orbiting flares"
        item.draw=if item.fxRoot then item.name:sub(1,7)=="draw | " else up and up.draw
        item.directorOnly=(up and up.directorOnly) or (item.fxRoot and not item.group) or false
        if smashEdition then
            item.wardrobeMetal=wardrobeMetal(n[1])
            item.wardrobeDebris=n[1]=="aura.debris" or (up and up.wardrobeDebris) or false
            item.wardrobeHide=softAuraReady and item.aura and not item.wardrobeDebris
            item.wardrobePulse=n[1]:find("aura prism",1,true)~=nil
            item.wardrobePhase=(index%6)*1.04
            item.wardrobeFlame=false
            item.wardrobeMantle=false
            if item.wardrobeMantle then item.aura=true end
        end
        self.nodes[index]=item;self.named[n[1]]=item
    end
    return self
end
-- Four deterministic waves. Body, weapons and both articulated wings must be
-- complete before presentation. Secondary layers stream onto the same nodes.
local function wave(it,split)
    if not split then return 1 end
    if not it.fx and not it.aura then return 1 end
    if it.aura then
        local name=it.name
        if name:find("aura.InnerFlame",1,true)==1 or name:find("aura.Meridian",1,true)==1
            or name:find("aura.Spindrift",1,true)==1 then return 2 end
        return 3
    end
    local root=it
    while root.up and not root.fxRoot do root=root.up end
    if root.group=="L" or root.group=="R tap" or root.name:sub(1,7)=="draw | "
        or root.name=="Totality • Flight" then return 2 end
    return 4
end

local function schedule(self,actorOnly,split)
    local groups={{},{},{},{}}
    local active={}
    for _,p in self.packets do
        local it=self.nodes[p[1]]
        if it.wardrobeHide or (actorOnly and it.directorOnly) then continue end
        local group=groups[wave(it,split)]
        table.insert(group,p)
        table.insert(active,p)
        it.pending=(it.pending or 0)+1
        if split and it.draw then self.drawPending=(self.drawPending or 0)+1 end
    end
    self.packets=active
    local reserved={}
    local plan={}
    for i,group in ipairs(groups) do
        local slots={rigid={},morph={},copies={}}
        for _,p in ipairs(group) do
            -- A canonical surface might be in an excluded section or later
            -- wave. The first included packet owns the identical shared data.
            local id=p[10]
            if #p[7]>0 then table.insert(slots.morph,p)
            elseif id and reserved[id] then table.insert(slots.copies,p)
            else
                if id then reserved[id]=true end
                table.insert(slots.rigid,p)
            end
        end
        plan[i]=slots
    end
    return plan
end

-- A transient refusal can be caused by scenery or by another worker holding
-- a conversion source. Drain active editors first. Recover serially, then
-- increase admission with successful completions. Geometry is never omitted.
local function produce(self,p,work)
    local failures=0
    local since=0
    while true do
        local claim={retry=failures>0,failures=failures}
        local ok,why=pcall(readSurface,self,p,work,claim)
        releaseEditor(work,claim)
        if ok then
            if not claim.copy and work.limit<work.ceiling then
                work.clean+=1
                if work.clean>=5 then
                    work.limit=math.min(work.ceiling,work.limit+1)
                    work.capacity=math.min(work.target,work.capacity+640)
                    work.clean=0
                end
            end
            return
        end
        if claim.mesh then claim.mesh:Destroy() end
        if claim.part then claim.part:Destroy() end
        if self.destroyed or work.stop then return end
        if not constrained(why) then error(why,0) end
        if failures==0 then since=work.clock end
        failures+=1
        local st=self.loadStats
        if failures>20 or work.clock-since>=work.recovery then
            error(tostring(why).." after "..(failures-1).." retries",0)
        end
        st.retries+=1
        st.lastBlocked=self.nodes[p[1]].name
        -- Multiple workers can report the same transient refusal. Count the
        -- incident once and avoid racing straight back to the failed limit.
        if work.clock>=work.nextPressure then
            work.nextPressure=work.clock+.50
            st.pressureEvents+=1
            local observed=math.max(work.active,math.floor(work.ceiling*.60))
            work.ceiling=math.max(1,math.min(work.ceiling-1,observed))
            work.denseLimit=math.max(1,work.denseLimit-1)
            work.target=math.min(work.target,math.max(1650,math.floor(work.target*.75)))
            st.pressureCap=work.ceiling
        end
        work.limit=1
        work.capacity=math.min(work.capacity,2400)
        work.clean=0
        work.resume=math.max(work.resume,work.clock+math.min(.85,.08*2^(failures-1)))
        if st.retries==1 then telemetry(self) end
    end
end

local function build(self,items,work)
    if self.destroyed then error("Stage closed",0) end
    if #items==0 then return end
    local workerCount=math.min(work.workers,#items)
    local finished,nextPacket=0,1
    local function worker()
        local batch=0
        while nextPacket<=#items and not work.stop and not self.destroyed do
            local p=items[nextPacket]
            nextPacket+=1
            local ok,why=pcall(produce,self,p,work)
            if not ok then
                work.stop=work.stop or (self.nodes[p[1]].name.." • "..tostring(why))
                break
            end
            batch+=1
            if batch>=work.slice and nextPacket<=#items then
                batch=0
                Run.Heartbeat:Wait()
            end
        end
        finished+=1
    end
    work.left=work.budget
    for _=1,workerCount do task.spawn(worker) end
    while finished<workerCount do
        local seconds=Run.Heartbeat:Wait() or 1/60
        if work.clock<work.resume then
            self.loadStats.waitSeconds+=math.min(seconds,work.resume-work.clock)
        end
        work.clock+=seconds
        work.left=work.budget
        if self.destroyed then work.stop="Stage closed" end
        if not work.stop then
            local ok,why=pcall(work.progress,self.prepared,#self.packets)
            if not ok then work.stop=tostring(why) end
        end
    end
    if self.destroyed then error("Stage closed",0) end
    if work.stop then error(work.stop,0) end
end

-- The body has a few large plates and many small facial details. Avoid
-- parking all workers behind two large requests that cannot coexist.
-- Order only the two short body queues. Admission, backoff and the rigid
-- conversion barrier stay authoritative even on a low-memory client.
local function packBody(items,work)
    if work.workers<6 or #items<2 then return end
    local pending=table.clone(items)
    local weights={}
    for _,p in ipairs(pending) do weights[p]=packetWeight(p) end
    table.sort(pending,function(a,b)
        if weights[a]==weights[b] then return a[3]<b[3] end
        return weights[a]>weights[b]
    end)
    table.clear(items)
    while #pending>0 do
        local room,dense,slots=work.target,work.denseLimit,work.workers
        local i=1
        while i<=#pending and slots>0 do
            local p=pending[i]
            local w=weights[p]
            if slots==work.workers or (w<=room and (w<600 or dense>0)) then
                table.insert(items,table.remove(pending,i))
                room-=w
                if w>=600 then dense-=1 end
                slots-=1
                if room<=0 then break end
            else
                i+=1
            end
        end
    end
end
local function loadAll(self,onProgress,actorOnly,onBodyReady,options)
    local work={
        workers=math.clamp(math.floor(options.workers or 12),1,14),
        denseLimit=math.clamp(math.floor(options.dense or 3),1,4),
        target=math.max(1,options.capacity or 5600),
        recovery=math.clamp(options.recovery or 12,1,30),
        active=0,dense=0,weight=0,clean=0,clock=0,resume=0,queue={},
        slice=math.max(1,math.floor(options.slice or 16)),
        budget=math.max(0,options.budget or .003),
        progress=onProgress or function() end,
    }
    work.capacity,work.limit=work.target,work.workers
    work.ceiling,work.nextPressure=work.workers,0
    self.loadStats.pressureCap=work.ceiling
    local st=self.loadStats
    local split=actorOnly and onBodyReady~=nil
    local plan=schedule(self,actorOnly,split)
    work.bodyPasses=if split and work.workers>=6 then work.workers else 0
    if split then
        -- Release the real nock and solar core before secondary embers.
        -- Preserve original material pairs, dependency barriers and order
        -- within each priority class.
        local urgent,rest={},{}
        for _,p in ipairs(plan[2].rigid) do
            local n=self.nodes[p[1]]
            local first=n.draw or n.name=="Totality • Accretion"
            table.insert(if first then urgent else rest,p)
        end
        for _,p in ipairs(rest) do table.insert(urgent,p) end
        plan[2].rigid=urgent
        packBody(plan[1].rigid,work)
        packBody(plan[1].morph,work)
    end
    for index,group in ipairs(plan) do
        self.wave=index
        local started=os.clock()
        -- The barrier ensures that clones never race an in-flight conversion.
        build(self,group.rigid,work)
        build(self,group.copies,work)
        build(self,group.morph,work)
        -- Mirror actors need neither the cinematic bank nor the last cast
        -- wave. Publish each layer only after all of its donor parts exist.
        if split and index==2 then self.drawReady=true end
        if split and index==3 then self.auraReady=true end
        st.waveSeconds[index]=os.clock()-started
        telemetry(self)
        if index==1 and split then
            st.bodySeconds=os.clock()-st.start
            self.bodyReady=true
            self.bodyCount=self.prepared
            work.progress(self.prepared,#self.packets)
            onBodyReady(self,self.prepared,#self.packets)
            -- Give the actor its first visible frame before background work.
            Run.Heartbeat:Wait()
        end
    end
    assert(not self.destroyed and self.prepared==#self.packets,"Incomplete Vesper mesh stream")
    self.bodyReady=true
    work.progress(self.prepared,#self.packets)
end

-- At the last conversion barrier, retain only animation and morph records.
-- Replicas and the skeleton share descriptor tables and the bank handle.
-- No offsets change until every byte has been copied successfully.
local function compactBank(self)
    local bank=self.bank
    if bank.playbackBytes or not bank.data then return end
    local spans={}
    local total=0
    local function add(track,length)
        total+=length
        spans[#spans+1]={track,length}
    end
    local function channel(track)
        if track then add(track,(track[2]+1)*4*track[3]) end
    end
    for _,n in ipairs(self.nodes) do
        channel(n.translate);channel(n.rotate);channel(n.scale);channel(n.weights)
    end
    for _,packet in ipairs(self.packets) do
        for _,key in ipairs(packet[7]) do add(key,key[2]*14) end
    end
    if total>=buffer.len(bank.data) then return end
    local packed=buffer.create(total)
    local offset=0
    for _,span in ipairs(spans) do
        buffer.copy(packed,offset,bank.data,span[1][1],span[2])
        offset+=span[2]
    end
    offset=0
    for _,span in ipairs(spans) do
        span[1][1]=offset
        offset+=span[2]
    end
    bank.data,bank.playbackBytes=packed,total
end

-- Only transform controls are needed until the real body is ready. The
-- miniature reads the very same clip and pose clock without a second editor.
local drive={
    ["◆ Chest"]=true,["◆ Head"]=true,["◆ Pet.L"]=true,["◆ Pet.R"]=true,
    ["◆ Wing.L"]=true,["◆ Wing.R"]=true,["◆ Hand.L"]=true,["◆ Hand.R"]=true,
    ["◆ Foot.L"]=true,["◆ Foot.R"]=true,["◆ Bow"]=true,["◆ Ruinspike"]=true,
    ["draw | Upper string"]=true,["draw | Lower string"]=true,
    ["Totality • Accretion"]=true,
}
function Stage:poseRig()
    local copy=setmetatable({bank=self.bank,nodes={},named={},parts={},transforms={}},Stage)
    local map={}
    local function include(src)
        if not src or map[src] then return map[src] end
        local parent=include(src.up)
        local n=table.clone(src)
        n.up,n.surfaces=parent,{}
        n.pending,n.weights,n.w,n.folder=0,nil,nil,nil
        n.on,n.prevR,n.prevV,n.lastPose,n.vFrom,n.rFrom=nil,nil,nil,nil,nil,nil
        n.hasChildren=true
        copy.nodes[#copy.nodes+1]=n
        copy.named[n.name],map[src]=n,n
        return n
    end
    for _,n in ipairs(self.nodes) do
        if drive[n.name] or n.name:find("aura.InnerFlame",1,true)==1 then include(n) end
    end
    return copy
end

function Stage:adoptPose(rig)
    for _,n in ipairs(self.nodes) do
        if n.joint then
            local src=rig and rig.named[n.name]
            n.prevV,n.prevR=src and src.prevV,src and src.prevR
            n.vFrom,n.rFrom,n.lastPose=src and src.vFrom,src and src.rFrom,src and src.lastPose
        end
    end
end

-- Original two arguments remain valid. onBodyReady must return without
-- blocking on the same stage. The method returns only after all waves.
function Stage:load(onProgress,actorOnly,onBodyReady,options)
    assert(not self.loading and not self.destroyed and self.prepared==0,"Stage already used")
    self.rigid={}
    self.copied=0
    self.loading,self.complete=true,false
    self.loadStats={start=os.clock(),waveSeconds={},peakEditors=0,peakWeight=0,peakDense=0,
        retries=0,waitSeconds=0,mutableFallbacks=0,pressureEvents=0}
    local ok,why=pcall(loadAll,self,onProgress,actorOnly,onBodyReady,options or {})
    table.clear(self.rigid)
    if not self.destroyed then
        -- Keeping the larger buffer is safe if the compact allocation fails.
        local packed,reason=pcall(compactBank,self)
        if not packed then self.loadStats.packError=tostring(reason) end
    end
    self.loading=false
    self.loadStats.totalSeconds=os.clock()-self.loadStats.start
    telemetry(self)
    if not ok then
        self.loadFailed=tostring(why)
        -- Already displayed fighters retain their completed geometry. A partial
        -- bank is never a replica donor or reported as a successful full load.
        if not self.bodyReady then self:destroy() end
        error(self.loadFailed,0)
    end
    self.complete=true
    self.drawReady,self.auraReady=true,true
end
-- An optional callback promotes the articulated body as soon as its donor
-- is ready. Existing callers without a callback still wait for a full bank.
-- Keep a single frame budget for all mirror clones during a team entrance.
local cloneStart=0
local function copyLayer(donor,copy,layer)
    for i,src in ipairs(donor.nodes) do
        local wanted=if src.fx then src.draw and 2 or 0 elseif src.aura then 3 else 1
        if wanted~=layer then continue end
        local it=copy.nodes[i]
        for _,s in ipairs(src.surfaces) do
            if donor.destroyed or copy.destroyed then error("Vesper stage closed",0) end
            local p=s.part:Clone()
            p.Size=s.size
            p.LocalTransparencyModifier=if not it.fx and copy.fadeSource then copy.fadeSource.LocalTransparencyModifier else 0
            if not it.fx and not copy.fadeSource then copy.fadeSource=p end
            p.CastShadow=false
            table.insert(it.surfaces,{part=p,offset=s.offset,size=s.size,tri=s.tri,lastScale=vzero})
            copy.prepared+=1
        end
        if copy.streaming and #src.surfaces>0 and os.clock()-cloneStart>=.002 then
            local exhausted=cloneStart
            Run.Heartbeat:Wait()
            if cloneStart==exhausted then cloneStart=os.clock() end
        end
    end
end

local function awaitLayer(donor,key)
    while donor.loading and not donor[key] and not donor.destroyed do Run.Heartbeat:Wait() end
    assert(donor[key] and not donor.destroyed,donor.loadFailed or "Vesper donor could not finish")
end
function Stage:replica(parent,onBodyReady)
    awaitLayer(self,if onBodyReady then "bodyReady" else "complete")
    local copy=setmetatable({bank=self.bank,nodes={},named={},prepared=0,parts={},transforms={},
        clips=self.clips,streaming=onBodyReady~=nil},Stage)
    local hero=Instance.new("Folder");hero.Name="Vesper";hero.Parent=parent
    local vs=Instance.new("Folder");vs.Name="Eclipse arena";vs.Parent=parent
    copy.heroFolder,copy.effectFolder=hero,vs
    local map={}
    for i,source in ipairs(self.nodes) do
        local it=table.clone(source)
        map[source]=it
        copy.nodes[i],copy.named[it.name]=it,it
        it.surfaces={}
        it.up=map[source.up]
        it.on,it.prevR,it.prevV,it.lastPose,it.w,it.weights=nil,nil,nil,nil,nil,nil
        it.pending,it.vFrom,it.rFrom=0,nil,nil
        it.folder=if it.fx then vs else hero
    end
    local ok,why=pcall(function()
        copyLayer(self,copy,1)
        copy.bodyReady=true
        if onBodyReady then
            onBodyReady(copy,copy.prepared)
            awaitLayer(self,"drawReady")
            copyLayer(self,copy,2)
            copy.drawReady=true
            awaitLayer(self,"auraReady")
        end
        copyLayer(self,copy,3)
        assert(not copy.destroyed and not self.destroyed,"Vesper stage closed")
    end)
    copy.streaming=false
    if not ok then
        copy.loadFailed=tostring(why)
        if not onBodyReady or not copy.bodyReady then copy:destroy() end
        error(copy.loadFailed,0)
    end
    copy.complete=true
    return copy
end
function Stage:destroy()
    if self.destroyed then return end
    self.destroyed=true
    for _,n in ipairs(self.nodes) do
        for _,s in ipairs(n.surfaces) do
            s.part:Destroy()
            if s.mesh then s.mesh:Destroy() end
        end
    end
    if self.heroFolder then self.heroFolder:Destroy() end
    if self.effectFolder then self.effectFolder:Destroy() end
end
return Stage
