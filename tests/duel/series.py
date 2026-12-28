from pathlib import Path
import subprocess
root=Path('live/src/ServerScriptService')
src=(root/'DuelServer.luau').read_text()
fixture=Path('tests/duel/arena.lua').read_text()
inject='local added,commits,applied=nil,0,0\n'
for lib in ['DuelHonors','DuelRating','DuelLedger']:
 inject+=f'modules.{lib}=(function()\n'+(root/(lib+'.luau')).read_text()+'\nend)()\n'
inject+="""
task.spawn=function(fn,...)fn(...)end
local resolve=modules.DuelLedger.resolve
modules.DuelLedger.resolve=function(self,key,action,...)
 if action=="commit" then commits+=1 end
 return resolve(self,key,action,...)
end
local apply=modules.DuelRating.apply
modules.DuelRating.apply=function(...) applied+=1 return apply(...) end
"""
fixture=fixture.replace('local refs=',inject+'local refs=').replace('PlayerAdded={Connect=noop}', 'GetPlayerByUserId=noop,GenerateGUID=function()return "test-key" end,PlayerAdded={Connect=function(_,f)added=f end}').replace('local users=', 'added(p) added(other)\nlocal users=')
fixture=fixture.replace('-- BODY',src)
