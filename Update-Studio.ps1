$ErrorActionPreference='Stop'
$PSNativeCommandUseErrorActionPreference=$true
Set-Location $PSScriptRoot
$python="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
tar.exe -czf work/input.tgz -C work build34.py greenfire.py court.py presets.py newgait.py teamplay.py gates.lua gateui.lua gateart.lua actions.lua impact.lua rank.lua stone.lua scale.lua plates.lua mesh.lua extras.py
pwsh.exe -NoProfile -File work/cloud.ps1 -Upload work/input.tgz
pwsh.exe -NoProfile -File work/cloud.ps1 -Command 'cd /workspace/duel && tar xzf input.tgz && python3 build34.py'
pwsh.exe -NoProfile -File work/cloud.ps1 -Download update.zip
& $python work/receive37.py
& $python work/sync.py 'outputs/Hero Tower Defence v03.37.rbxlx'
& ./Start-Rojo.ps1
