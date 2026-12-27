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
