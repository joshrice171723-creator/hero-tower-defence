from pathlib import Path
p=Path('DuelServer.luau')
s=p.read_text().replace('local scale=12','-- Keep all four map corners in neutral Layout.zone for spell and damage checks.\nlocal scale,origin=12,1400').replace('pos.X*scale,pos.Z*scale','pos.X*scale,origin+pos.Z*scale').replace('pos.Y,u.y/scale','pos.Y,(u.y-origin)/scale').replace('0,y/scale','0,(y-origin)/scale').replace('0,(y2 or y)/scale','0,((y2 or y)-origin)/scale').replace('for _,list in {C.heroes[side]} do\n        for _,code in list do','for _,code in C.heroes[side] do').replace('            table.insert(t.options','        table.insert(t.options').replace('locked=not allowed(p,code)})\n        end','locked=not allowed(p,code)})')
p.write_text(s)
