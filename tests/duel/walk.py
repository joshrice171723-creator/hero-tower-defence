from pathlib import Path
exec(Path('tests/duel/pair.py').read_text().split('run("""')[0])
source=next(Path("live").rglob("SocialHub.luau")).read_text()
main=next(Path("live").rglob("Main.server.luau")).read_text()
route=main.split('bus.OnServerEvent:Connect(function(p,...)')[1].split('end)')[0]
def section(a,b): return source[source.index(a):source.index(b,source.index(a))]
fixture=fixture.replace('local packet\n','''
local members,queue,speed,serial={},{users=users},16,0
local Plaza={spawn=function()return 0,0 end,halfWidth=100,center=0,halfDepth=100,northLimit=100,stations={}}
'''+section('local function number','-- An isolated')+section('local function stepActor','local function cancel')+section('    function hub.canSearch','    function hub.gate')+section('    function hub.join','    local function visit')+section('    function hub.request','    function hub.ready')+'''
users[p].join=1
hub.join(p)
local packet
''')
run('local duel=server local function route(p,...) '+route+'''
end
local actor=members[p]
input("join",1,"set")
route(p,"walk",1,0) stepActor(actor)
assert(actor.seat.x>0 and members[p]==actor)
route(p,"jump",actor.epoch)
assert(actor.jump)
input("cancelSearch")
route(p,"walk",0,1) stepActor(actor)
assert(members[p]==actor and actor.seat.y>0 and serial==1)
print("PASS Main bus -> SocialHub.request walk/jump -> stepActor while queued, same actor after Cancel")
''')
