        -- Corner stones and heraldic bands stay inside each breakable model.
        local trim=if x<0 then brass elseif x>0 then azure else gold
        local accent=if x<0 then sunlit elseif x>0 then violet else ink
        local sides={-1,1}
        for _,side in sides do
            for _,edge in sides do
                local f=CF(x+side*(w/2-.44),h/2,z+edge*(d/2-.44))
                part("Corner pier",f,1.02,h-.19,1.02,basalt,M.Slate)
                for _,k in {-1,1} do
                    part("Pier band",f*CF(0,k*(h/2-.71),0),1.13,.24,1.13,trim,M.Metal)
                end
            end
            for _,axis in {0,1} do
                local span=if axis==0 then w else d
                local depth=if axis==0 then d else w
                local f=CF(x,0,z)*rot(0,axis*pi/2+(if side==1 then 0 else pi),0)*CF(0,0,depth/2+.07)
                part("Freeze line",f*CF(0,h-.88,0),span-1.15,.22,.12,accent,M.Slate)
                part("Gold ribbon",f*CF(0,h-.68,0),span-1.15,.09,.12,trim,M.Metal)
                if h>=7 and (h<15 or axis==1) then
                    local r=math.min(2.1,span*.2)
                    local face=f*CF(0,h*.51,0)
                    part("House shield",face*rot(0,0,pi/4),r*1.33,r*1.33,.18,trim,M.Metal)
                    part("House enamel",face*CF(0,0,.12)*rot(0,0,pi/4),r*1.15,r*1.15,.17,accent,M.Slate)
                    part("North star",face*CF(0,0,.24)*rot(0,0,pi/4),r*.5,r*.5,.1,trim,M.Metal)
                end
            end
        end
