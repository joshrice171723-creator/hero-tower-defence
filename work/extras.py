if name=='HubScene':
 import json
 packed=json.dumps([json.loads(Path(file).read_text()) for file in ('stall1.json','stall2.json','shield.json')]).replace('[','{').replace(']','}')
 before('local function battleGates(root,hits)','local packed='+packed+'\n'+lua('crest'))
 after('        model.Parent=root\n',lua('mesh'))
 after('    battleGates(root,hits)\n','    mountCrest(root)\n')
if name=='PlazaArt':
 change('    time.Brightness=1.32','    time.Enabled=false')
 change('26.5,15.6,.12,ink,M.Slate,play)','26.5,15.6,.12,ink,M.Slate)')
 start=s.index('    local brand=b("Studio crest"')
 end=s.index('    for i,c in wings do',start)
 s=s[:start]+'''    local brand=b("Hero Wars fallback",base*F(0,58,-22)*R(math.rad(11),0,0),31.5,10,.12,ink,M.Slate)
    brand.Transparency=1
    local sign=face(brand,756,240,206)
    local label=title(sign,.18,.64,"HERO WARS",ivory,Enum.Font.GothamBlack)
    label.TextStrokeColor3=ink
    label.TextStrokeTransparency=0
    local leaf=Instance.new("UIGradient",label)
    leaf.Rotation=90
    leaf.Color=ColorSequence.new(ivory,warm)
'''+s[end:]
if name=='Field':change('if target and target.kind=="play" then','if target and target.kind=="signup" then TagDuel.talk(target.index,state,transmit) elseif target and target.kind=="play" then')
if name=='DuelClient':before('lobby=function(show,s,transmit)','talk=talk,')
s=s.replace('Step onto a portal to choose a battle','Click a battle stall to sign up').replace('Step onto a portal','Visit a battle stall')
if name=='Pilot':
 change('local ceiling,slotLimit=56000,42','local ceiling,slotLimit=84000,63')
if name=='DuelClient':change('if phase=="draft" or phase=="fight" then loadRoster(s) end','if (phase=="draft" and not s.editor) or phase=="fight" then loadRoster(s) end')
if name in ('DuelDraft','DuelClient'): exec(Path('preset.py').read_text())
exec(Path('studiotest.py').read_text())
if name=='Hud': exec(Path('bottom.py').read_text())
if name=='DuelServer': exec(Path('replace.py').read_text())
if name=='DuelDraft':
 plate=lua('plate')
 for filename in ('left','right','sun','moon'):
  plate=plate.replace('__'+filename.upper()+'__',__import__('base64').b64encode(Path(filename+'.zst').read_bytes()).decode())
 before('    local factionButton=',plate+lua('royal'))
 after('if w < 1 or h < 1 then return end','''
        local showing=royal(team,heroes,destination,replacing,w,h)
        if showing then
            for _,obj in root:GetChildren() do
                if obj:IsA("GuiObject") and obj~=canvas then obj.Visible=false end
            end
            lastKey=nil
            return
        elseif canvas then
            canvas:Destroy()
            canvas=nil
            for _,obj in root:GetChildren() do
                if obj:IsA("GuiObject") then obj.Visible=true end
            end
        end''')
 after('if not root.Visible then\n','            if canvas then canvas:Destroy() canvas=nil end\n')
if name in ('DuelClient','DuelServer'): exec(Path('guard.py').read_text())
if name=='DuelClient': exec(Path('duelimpact.py').read_text())
if name in ('DuelMap','DuelClient','DuelServer'): exec(Path('feel.py').read_text())
