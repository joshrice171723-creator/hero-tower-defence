-- One place file. Only the two approved destinations can use production adapters.
local config={universe=10795297549,lobby=95705461526866,battle=101710862751422}
config.enabled=not game:GetService("RunService"):IsStudio()
    and game.CreatorType.Name=="User" and game.CreatorId==12278421654
    and game.GameId==config.universe and (game.PlaceId==config.lobby or game.PlaceId==config.battle)
return table.freeze(config)
