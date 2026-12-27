$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$exe=Join-Path $PSScriptRoot 'work/rojo/rojo.exe'
if ((Get-FileHash $exe).Hash -ne '581D35BA0B4220C8BC8346E35E07B86DFDC82EDA6E7E6CBE5130D6951178606F'){throw 'Check Rojo binary'}
if (!(Get-NetTCPConnection -State Listen -LocalPort 34872 -ErrorAction SilentlyContinue)){
 Start-Process -FilePath $exe -ArgumentList 'serve live --address 127.0.0.1 --port 34872' -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot/work/server.log" -RedirectStandardError "$PSScriptRoot/work/server.err"
 Start-Sleep -Seconds 2
}
$info=Invoke-RestMethod http://127.0.0.1:34872/api/rojo
if($info -notmatch 'projectName.Hero Tower Defence'){throw 'Unexpected project'}
'Hero Tower Defence'

