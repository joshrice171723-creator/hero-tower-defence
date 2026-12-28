from pathlib import Path
exec(Path('tests/duel/pair.py').read_text().split('run("""')[0])
hub=next(Path('live').rglob('SocialHub.luau')).read_text()
fixture=fixture.replace('local packet\n','''local serial,members,queue,Plaza=0,{},{users=users},{spawn=function()return 1,2 end}
users[p].join=1 users[other].join=2
'''+hub[hub.index('    function hub.join(p)'):hub.index('    local function visit')]+'''
local packet
''').replace('local e={time=0','local e={remove=noop,time=0')
for action in ['leave','again','retryPractice','expire']:
 run("""
input("join","practice","Calm") ready(p,1) step(1)
assert(packet.phase=="fight")
for i=1,3 do E.contestants[1].alive=false step(1) end
assert(packet.phase=="ended" and packet.time==90 and packet.winner==2)
local action="ACTION"
if action=="expire" then
 step(899) assert(packet.phase=="ended") step(2)
else input(action) end
if action=="again" then assert(packet.phase=="fight" and #packet.fighters==2)
elseif action=="retryPractice" then assert(packet.phase=="draft")
else
 assert(packet==false and users[p].inLobby and members[p] and not server:contains(p))
 input("leave") step(3) assert(serial==1 and packet==false)
end
assert(commits==0)
print("PASS practice defeat",action,"hub joins",serial)
""".replace('ACTION',action))
