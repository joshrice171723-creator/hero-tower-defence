"""Speed-blended gait for the battle miniatures, including standby rigs."""

def patch(data: bytes) -> bytes:
    start = data.index(b'local WolfBinder=require', data.index(b'>UnitMotion</string>'))
    end = data.index(b'return Motion\n]]>', start)
    source = data[start:end].decode()

    def edit(old, new):
        nonlocal source
        if source.count(old) != 1:
            raise ValueError(f'Unexpected UnitMotion source near {old}')
        source = source.replace(old, new)

    edit('    a.strike=prior.strike', '''    a.strike=prior.strike
    a.runBlend=prior.runBlend''')
    edit('        -- Blink, repick or discontinuity.', '''        a.runBlend,a.runTarget=0,0
        -- Blink, repick or discontinuity.''')
    edit('            local span = gap * dt / delta', '''            -- Measure server travel, independent of render rate or catch-up.
            if a.wasHero then a.runTarget=ease((delta/dt-7)/8) end
            local span = gap * dt / delta''')
    edit('            a.cycle = (a.cycle + distance/a.stride) % 1', '''            local stride=a.stride
            if a.wasHero then
                local blend=a.runBlend or 0
                blend+=((a.runTarget or 0)-blend)*(1-math.exp(-distance/a.hip*2))
                a.runBlend=blend
                stride*=1+.37*blend
            end
            a.cycle = (a.cycle + distance/stride) % 1''')
    edit('        a.right, a.left = 0, 0', '''        a.right, a.left = 0, 0
        a.runBlend,a.stepLift=0,0''')
    edit('    local rightSine,leftSine', '''    -- Scale the contact arc with stride length so stance speed stays
    -- matched to travel. Rigid boots tuck under the coat on recovery.
    if a.wasHero then
        local blend=a.runBlend or 0
        local reach=1+.23*blend
        local arc=span*(1+.37*blend)/reach
        local amount=a.weight*reach
        a.right=foot(a.cycle,arc,amount)
        a.left=foot((a.cycle+.5)%1,arc,amount)
        local support=math.cos(tau*a.cycle)
        a.stepLift=(.066+.091*blend)*a.weight*a.hip*support*math.abs(support)
        local load=if a.guard or a.style=="hammer" or a.style=="axe" then .81 else 1
        local bounce=(.045+.043*blend)*(1-support*support)*load
        return a.now*F(0,bounce*a.weight*a.hip,0)
    end
    local rightSine,leftSine''')
    i=source.index('    if a.wasHero then\n        local grounded=')
    j=source.index('    local height = rise', i)
    source=source[:i]+source[j:]
    edit('local moving=a.closeMotion and', 'local moving=(a.wasHero or a.closeMotion) and')
    edit('pitch-=(lean*a.weight+.048*run*run)*free', 'pitch-=(lean*(.66+.62*(a.runBlend or 0))*a.weight+.048*run*run)*free')
    edit('''    joint(r[-1],b,float and .28*l or l,0,0)
    joint(r[1],b,float and .28*p or p,0,0)''','''    local lift=a.stepLift or 0
    joint(r[-1],if lift>0 then b*F(0,lift,0) else b,float and .28*l or l,0,0)
    joint(r[1],if lift<0 then b*F(0,-lift,0) else b,float and .28*p or p,0,0)''')
    return data[:start] + source.encode() + data[end:]
