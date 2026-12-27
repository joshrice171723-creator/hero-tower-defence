local gates={
    {x=-17,n=-24,yaw=10,title="HERO DUEL",code="Emoo",attendant="Comet Archer",color=Color3.fromRGB(111,217,255)},
    {x=17,n=-24,yaw=-10,title="TOWER DEFENCE",code="Hmkg",attendant="Argent Knight",color=Color3.fromRGB(255,199,94)},
}
Plaza.duelGates=gates
function Plaza.gateAt(x,y)
    for i,g in gates do
        local a=math.rad(g.yaw)
        local dx,dz=x/16-g.x,-(y-Plaza.center)/16+g.n
        local lateral=dx*math.cos(a)-dz*math.sin(a)
        local depth=dx*math.sin(a)+dz*math.cos(a)
        if math.abs(lateral)<=7.2 and depth>=-10.8 and depth<=4.5 then return i end
    end
end


