if name=='HubScene':
 import json
 packed=json.dumps([json.loads(Path(f'stall{i}.json').read_text()) for i in [1,2]]).replace('[','{').replace(']','}')
 before('local function battleGates(root,hits)','local packed='+packed+'\n')
 after('        model.Parent=root\n            local team' if False else '        model.Parent=root\n',lua('mesh'))
if name=='Field':change('if target and target.kind=="play" then','if target and target.kind=="signup" then TagDuel.talk(target.index,state,transmit) elseif target and target.kind=="play" then')
if name=='DuelClient':before('lobby=function(show,s,transmit)','talk=talk,')
s=s.replace('Step onto a portal to choose a battle','Click a battle stall to sign up').replace('Step onto a portal','Visit a battle stall')
if name=='HubScene':
 change('    return result and hits[result.Instance]', '    local site=result and hits[result.Instance]\n    if site and site.greet then site.greet() end\n    return site')
if name=='Pilot':
 change('local ceiling,slotLimit=56000,42','local ceiling,slotLimit=84000,63')
