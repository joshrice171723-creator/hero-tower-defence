$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location $PSScriptRoot
$python="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
$shield = if (Test-Path -LiteralPath work/shield.json) { 'shield.json' }
tar.exe -czf work/input.tgz -C work build34.py greenfire.py court.py presets.py preset.py newgait.py teamplay.py gates.lua gateui.lua winged.lua royal.lua plate.lua left.zst right.zst sun.zst moon.zst replace.py bottom.py guard.py duelimpact.py feel.py studiotest.py desk.zst gateart.lua actions.lua impact.lua rank.lua stone.lua scale.lua plates.lua mesh.lua crest.lua extras.py $shield
pwsh.exe -NoProfile -File work/cloud.ps1 -Upload work/input.tgz
pwsh.exe -NoProfile -File work/cloud.ps1 -Command 'cd /workspace/duel && tar xzf input.tgz && python3 build34.py'
pwsh.exe -NoProfile -File work/cloud.ps1 -Download update.zip
& $python work/receive37.py
& $python work/sync.py 'outputs/Hero Tower Defence v03.37.rbxlx'
& ./Start-Rojo.ps1
