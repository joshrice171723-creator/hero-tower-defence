# The stalls handle normal sign-up. Keep the party and queue controls independent.
if name=='Hud':
 after('        utilities(W-23-2*utilitySize,12,utilitySize,false)\n', '''        if S.hub then
            ui.lobbyTools=action(ui.menu,"Lobby tools",16,28,318,40,"cyan",function()
                ui.menu.Visible=false
                ui.board.Visible=false
                ui.guideOpen=false
                ui.moreOpen=true
                refresh()
            end)
        end
''')
 change('            ui.moreOpen=not ui.moreOpen','            ui.moreOpen=not S.hub and not ui.moreOpen')
 change('    ui.stepTitle.Visible=main','''    ui.partyAvailable=main
    ui.lobbyTools.Visible=not queued and not hub.transfer
    ui.stepTitle.Visible=main and (hub.dummy or queued or hub.transfer~=nil or not hub.left)''')
 change('    for side,b in ui.factions do','''    local toolsY=math.max(12,math.floor((H-4*gap)/2))
    for side,b in ui.factions do''')
 start=s.index('        local x=wideTouch and (side==1')
 end=s.index('    ui.studioAnchor.Position',start)
 s=s[:start]+'''        dock(b,extra,side==1 and -210 or 4,toolsY,206,title,on)
    end
    dock(ui.play,main and (queued or grouped or hub.transfer~=nil),-98,y,196,queued and "Queued · Cancel" or "Ready",not queued)
    ui.options.Visible=false
    ui.changeTeam.Visible=false
    ui.match.Visible=false
    dock(ui.galleryButton,extra,-210,toolsY+gap,132,hub.gallery and "Return" or "Gallery")
    dock(ui.guide,extra,-72,toolsY+gap,128,"Guide")
    dock(ui.profile,extra,62,toolsY+gap,148,"Scores")
    dock(ui.choose,extra and claimed,-210,toolsY+2*gap,206,"Change hero")
    dock(ui.spar,extra and claimed,4,toolsY+2*gap,206,"Warm-up")
    dock(ui.browse,extra and not claimed,-210,toolsY+2*gap,420,"Hero shop")
    dock(ui.more,extra or (open and ui.board.Visible),-80,ui.board.Visible and y or toolsY+3*gap,160,"Close")
''' + s[end:]
 change('ui.partyPanel(hub.party,q.epoch,ui.play.Visible and not hub.transfer,queued)',
        'ui.partyPanel(hub.party,q.epoch,ui.partyAvailable and not hub.transfer,queued)')
