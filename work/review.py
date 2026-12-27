from pathlib import Path
s=Path("outputs/Hero Tower Defence v03.31.rbxlx").read_bytes()
i=s.index(b'<![CDATA[',s.index(b'<string name="Name">Field</string>'))+9
j=s.index(b']]>',i)
assert b'World.build()' in s[i:j]
Path("work/BiomeReview.rbxlx").write_bytes(s[:i]+b'''
local w=require(script.Parent.World)
w.build()
w.setBiome(true)
local cam=workspace.CurrentCamera
cam.CameraType=Enum.CameraType.Scriptable
cam.FieldOfView=47
cam.CFrame=CFrame.lookAt(Vector3.new(0,65,305),Vector3.new(0,0,264))
cam.Focus=CFrame.new(0,0,264)
pcall(function() game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.All,false) end)
print("Biomes ready")
'''+s[j:])
