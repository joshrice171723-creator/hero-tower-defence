"""Extend the existing Light and Dark stonework between the lane emblems."""

_LANE_KEYS = b'''-- Both plain panels use the same cuts and colors as the marked panels.
-- Build each mesh once. If the mesh budget is full, reuse marked stone.
local attemptedLane={}
function Art.lanePanel(parent,frame,scale,tint,moon)
    local key=if moon then "Moon flagstones" else "Sun flagstones"
    if not attemptedLane[key] then
        attemptedLane[key]=true
        make(key,function(loft,v,face) Alpine.flags(loft,v,face,moon,true) end,true)
    end
    return Art.put(parent,key,frame,scale,tint)
end

'''


def patch(data: bytes) -> bytes:
    """Patch the three rendering modules in an otherwise intact rbxlx file."""
    def edit(module, change):
        nonlocal data
        name = f'<string name="Name">{module}</string>'.encode()
        assert data.count(name) == 1, module
        start = data.index(b'<![CDATA[', data.index(name)) + 9
        end = data.index(b']]></string>', start)
        body = data[start:end]
        updated = change(body)
        assert updated != body, module
        data = data[:start] + updated + data[end:]

    def once(code, old, new):
        assert code.count(old) == 1, old
        return code.replace(old, new, 1)

    def alpine(code):
        code = once(code, b'function Alpine.flags(_,v,face,moon)',
                    b'function Alpine.flags(_,v,face,moon,plain)')
        a = code.index(b'    -- A ten-sided keystone')
        b = code.index(b'    for i=0,4 do', a)
        emblem = b''.join(b'    ' + line for line in code[a:b].splitlines(True))
        code = code[:a] + b'    if not plain then\n' + emblem + b'    end\n' + code[b:]
        return once(code, b'if i>=1 and i<=3 and (j==2 or j==3) then continue end',
                    b'if not plain and i>=1 and i<=3 and (j==2 or j==3) then continue end')

    def winter_art(code):
        return once(code, b'function Art.ensurePaving()', _LANE_KEYS + b'function Art.ensurePaving()')

    def world(code):
        a = code.index(b'    -- Keep the sculpted end stones')
        b = code.index(b'        for j=1,nz do', a)
        assert b'part("Lane setts"' in code[a:b] and b'if roadInset and i>1 and i<nx' in code[a:b]
        code = code[:a] + b'''    for i=1,nx do
        local unmarked=width==18 and i>1 and i<nx
''' + code[b:]
        return once(code, b'local p=Moon.paving(Art,target,frame,V(sx/20,.66,sz/20),stain,courtTeam)',
                    b'''local scale=V(sx/20,.66,sz/20)
                local p=unmarked and Art.lanePanel(target,frame,scale,stain,courtTeam==2)
                    or Moon.paving(Art,target,frame,scale,stain,courtTeam)''')

    edit('Alpine', alpine)
    edit('WinterArt', winter_art)
    edit('World', world)
    return data
