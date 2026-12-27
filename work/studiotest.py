# Keep Studio grants in the existing per-player, per-session rights table.
if name=='HeroAccess':
 start=s.index('        local mode=script:GetAttribute("HeroTestMode")')
 end=s.index('        return\n    end\n    if not M.enabled',start)
 change(s[start:end],'''        rights.test=true
        for side,group in T.groups do
            rights.passes[side]=true
            for _,hero in group.Legendary do
                rights.individual[hero]=true
            end
        end
''')
if name=='HeroTiers':
 change('if enemyDraft or not rights then return false end',
        'if not rights or (enemyDraft and not (rights.test and game:GetService("RunService"):IsStudio())) then return false end')
if name=='Hud':
 change('ui.title.Text="Rival pick \u00b7 Free heroes"', 'ui.title.Text=game:GetService("RunService"):IsStudio() and "Rival pick" or "Rival pick \u00b7 Free heroes"')
