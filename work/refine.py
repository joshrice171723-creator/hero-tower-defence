from pathlib import Path
p=Path("work/gateart.lua")
s=p.read_text()
a=s.index("        local post=block")
b=s.index("        local label=",a)
s=s[:a]+'''        local frame=F(0,index==4 and 10.45 or 12.35,-3.9)
        block(frame,V(16.8,3.25,.46),gold,M.Metal)
        local post=block(frame*F(0,0,.27),V(16.35,2.88,.24),stone,M.Slate)
        local gui=Instance.new("SurfaceGui",post)
        gui.Face=Enum.NormalId.Back gui.Adornee=post gui.AlwaysOnTop=false
        gui.SizingMode=Enum.SurfaceGuiSizingMode.FixedSize
        gui.CanvasSize=Vector2.new(680,118) gui.LightInfluence=0 gui.MaxDistance=185 gui.Active=false
'''+s[b:]
s=s.replace('label.Size=UDim2.fromScale(1,1)','label.Size=UDim2.fromScale(.96,.88) label.Position=UDim2.fromScale(.02,.06)')
p.write_text(s)
p=Path('work/build34.py')
s=p.read_text()
s=s.replace('  before(\'            local keepStealth=u.player\'', '''  before('        local duelDeadline=E.duelEnd','        local shotStart,shotEnd=E.heroDuel and u.pos,E.heroDuel and v.pos\\n')
  before('            local keepStealth=u.player' ''').replace('E.duelPath(u,v)','E.duelPath(shotStart,shotEnd,v)')
s=s.replace('    m.assists={}', '''    m.assists={}
    E.duelPath=function(start,finish,v)
        if not start or not finish or not v.pos then return true end
        return (finish-v.pos).Magnitude<=3 and Map.clear(start+eye,finish+eye,E.broken)
    end''')
s=s.replace('v03.34','v03.35')
p.write_text(s)
