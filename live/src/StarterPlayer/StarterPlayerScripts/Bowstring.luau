-- Optional visual binding for the moving draw hand. Requires three imported Attachments.
local tints={
    E00A=Color3.fromRGB(255,171,233), E00C=Color3.fromRGB(223,189,255),
    EC34=Color3.fromRGB(219,249,169), HC33=Color3.fromRGB(219,242,255),
    HC08=Color3.fromRGB(231,174,255),
}
return function(archer, top, bottom, nock, id)
    id=id or "Emoo"
    assert(top:IsA("Attachment") and bottom:IsA("Attachment") and nock:IsA("Attachment"))
    local original, beams = {}, {}
    for _,name in {id.."_String.Top",id.."_String.Bottom"} do
        local part=archer:FindFirstChild(name,true)
        if part and part:IsA("BasePart") then
            original[part]=part.Transparency
            part.Transparency=1
        end
    end
    for i,tip in {top,bottom} do
        local beam=Instance.new("Beam")
        beam.Name=(if id=="Emoo" then "CometString" else id.."String")..i
        beam.Attachment0=tip
        beam.Attachment1=nock
        beam.Width0=.047
        beam.Width1=.047
        beam.FaceCamera=true
        beam.Color=ColorSequence.new(tints[id] or Color3.fromRGB(191,227,255))
        beam.Transparency=NumberSequence.new(.05)
        beam.LightEmission=.15
        beam.Segments=1
        beam.Parent=tip
        table.insert(beams,beam)
    end
    return function()
        for _,beam in beams do beam:Destroy() end
        for part,t in original do if part.Parent then part.Transparency=t end end
    end
end
