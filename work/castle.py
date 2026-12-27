from pathlib import Path

CASTLE = b'''-- The eight live o007 actors sit inside the corner bastions. Their
-- weapons, damage state and targeting remain entirely actor-owned.
local function stronghold(x,z,sun)
    local ashlar=if sun then rgb(169,161,145) else rgb(81,80,115)
    local pale=if sun then rgb(222,208,173) else rgb(149,147,186)
    local trim=if sun then brass else rgb(145,185,218)
    local tile=if sun then sapphire else violet
    local glow=if sun then sunlit else azure
    local origin=CF(x,0,z)
    local function curtain(f,length,h,bottom)
        part("Bonded masonry",f*CF(0,(h+bottom)/2,0),length,h-bottom,3.7,ashlar,M.Brick,nil,true)
        part("Foundation course",f*CF(0,bottom+.59,0),length,1.18,4.45,basalt,M.Slate,nil,true)
        part("Cordon",f*CF(0,h-1.49,0),length,.54,4.13,trim,M.Metal)
        part("Wall walk",f*CF(0,h-.44,0),length,.94,4.63,pale,M.Slate,nil,true)
        part("Frost line",f*CF(0,h+.085,0),length,.13,4.49,snow,M.Snow)
        local n=math.floor(length/3.6)
        for j=1,n do
            local a=f*CF(length*((j-.5)/n-.5),h,1.21)
            part("Merlon",a*CF(0,1,0),2,2,1.92,pale,M.Brick,nil,true)
            part("Snow cap",a*CF(0,2.08,0),2.14,.21,2.06,snow,M.Snow)
            part("Corbel",a*CF(0,-1.64,.91),1.03,1.61,.56,pale,M.Slate)
        end
    end
    for _,s in {-1,1} do
        for _,t in {-1,1} do
            local f=origin*CF(s*15,0,t*20)
            cylinder("Bastion footing",f*CF(0,.88,0),14,2,basalt,M.Slate)
            cylinder("Guard bastion",f*CF(0,7.83,0),12.52,12.1,ashlar,M.Brick)
            cylinder("Battered plinth",f*CF(0,2.04,0),13.24,.7,pale,M.Slate)
            cylinder("Gilded stringcourse",f*CF(0,12.64,0),13.07,.48,trim,M.Metal)
            cylinder("Guard platform",f*CF(0,13.79,0),13.9,1.25,pale,M.Slate)
            cylinder("Snow rim",f*CF(0,14.46,0),13.78,.15,snow,M.Snow)
            for j=0,9 do
                local radial=f*rot(0,j*pi/5,0)
                part("Crown",radial*CF(0,15.4,5.91),2.13,1.85,1.78,pale,M.Brick,nil,true)
                if j%2==0 then
                    part("Arrow slit",radial*CF(0,8,6.24),.68,3,.22,ink,M.Slate)
                    part("Torch slit",radial*CF(0,8,6.37),.24,2,.08,glow,M.Neon)
                end
            end
        end
        local flank=origin*CF(0,0,s*20)*rot(0,if s==1 then 0 else pi,0)
        curtain(flank,19,10,0)
        for _,t in {-1,1} do
            part("Buttress",flank*CF(t*5,4.54,1.95),1.64,9.08,1.78,pale,M.Brick,nil,true)
        end
        banner(flank*CF(0,5.69,2.05),3.22,sun)
    end
    local rear=origin*CF(-15,0,0)*rot(0,-pi/2,0)
    curtain(rear,29,12,0)
    for _,s in {-1,1} do
        banner(rear*CF(s*7,7.1,2.11),3.62,sun)
    end
    -- East entry. The lane passes beneath the bridge. The inner h00M
    -- stands eight studs forward of the Heart, behind this facade.
    local gate=origin*CF(15,0,0)*rot(0,pi/2,0)
    curtain(gate,29,14,10)
    for _,s in {-1,1} do
        local pier=gate*CF(s*12.59,0,0)
        part("Gate jamb",pier*CF(0,5,0),4.9,10,5.6,pale,M.Brick,nil,true)
        part("Jamb footing",pier*CF(0,.8,0),5.6,1.6,6.23,basalt,M.Slate)
        part("Impost",pier*CF(0,9.69,0),5.32,1.02,6.06,trim,M.Metal)
        banner(pier*CF(0,5.94,3),3.08,sun)
        part("Arch spring",gate*CF(s*9.9,9.9,0)*rot(0,0,-s*pi/4),3.21,3.21,4.23,pale,M.Slate,nil,true)
    end
    part("Shield",gate*CF(0,12.34,2.49)*rot(0,0,pi/4),4.6,4.6,.61,trim,M.Metal)
    part("Enamel",gate*CF(0,12.34,2.86)*rot(0,0,pi/4),4.02,4.02,.26,tile,M.SmoothPlastic)
    device(gate*CF(0,12.34,3.05),4.36,sun,tile)
end

'''

def patch(data: bytes) -> bytes:
    anchor = b'local function halls()'
    hook = b'        detail(-280,hz,rose,18,col,.143,pi/4)'
    if data.count(anchor) != 1 or data.count(hook) != 1 or b'local function stronghold(' in data:
        raise ValueError('Unexpected World source')
    return data.replace(anchor, CASTLE + anchor).replace(
        hook, hook + b'\n        detail(-280,hz,stronghold,sun)')

if __name__ == '__main__':
    folder = Path(__file__).parent / 'castle'
    src = (Path.home() / 'Downloads/Hero Tower Defence v03.30 PRIVATE.rbxlx').read_bytes()
    result = patch(src)
    world = (folder / 'World.luau').read_bytes().replace(b'\r\n', b'\n').strip()
    assert patch(world) in result
    (folder / 'PatchedWorld.luau').write_bytes(patch(world))
