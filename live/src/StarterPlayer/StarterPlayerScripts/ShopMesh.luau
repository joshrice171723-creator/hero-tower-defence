-- The former trim was a non-colliding MeshPart with Box collision fidelity.
-- Only its box participated in vendor picking. Preserve that exact local box.
local profiles={
    Hall={Vector3.new(-8.30473518371582,0.38999998569488525,-0.8623430132865906),Vector3.new(8.381340026855469,10.210068702697754,6.004999160766602)},
    Citadel={Vector3.new(-15.107505798339844,1.7050000429153442,-4.047790050506592),Vector3.new(15.169598579406738,13.582498550415039,7.645155906677246)},
    Market={Vector3.new(-10.380919456481934,0.5899999737739563,-0.8968231081962585),Vector3.new(10.476675033569336,12.86249828338623,7.6451568603515625)},
    Elixir={Vector3.new(-13.495194435119629,0.5899999737739563,-0.8617254495620728),Vector3.new(13.619677543640137,12.86249828338623,7.6451568603515625)},
}
local profile={nC05="Hall",nC15="Citadel",nC16="Citadel",ngme="Elixir",nC12="Market",n006="Market",n00B="Market",n00C="Market"}
local Mesh={}
function Mesh.attach(model,unit)
    local box=profiles[profile[unit.code]]
    if not box or not model.Parent or model:FindFirstChild("CarvedShopTrim") then return end
    local part=Instance.new("Part")
    part.Name="CarvedShopTrim"
    part.Anchored=true
    part.CanCollide=false
    part.CanQuery=true
    part.CanTouch=false
    part.CastShadow=false
    part.Transparency=1
    part.Size=box[2]-box[1]
    part.CFrame=model:GetPivot()*CFrame.new((box[1]+box[2])*.5)
    part:SetAttribute("Vendor",unit.uid)
    part.Parent=model
end
return Mesh
