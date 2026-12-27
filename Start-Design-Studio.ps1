$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$env:HTD_PYTHON="$HOME/.cache/codex-runtimes/codex-primary-runtime/dependencies/python/python.exe"
if(!(Test-Path $env:HTD_PYTHON)){$env:HTD_PYTHON='python'}
$base='http://127.0.0.1:49381'
if(!(Get-NetTCPConnection -State Listen -LocalPort 49381 -ErrorAction SilentlyContinue)){
 Start-Process -FilePath (Get-Command node.exe).Source -ArgumentList 'design/serve.cjs' -WorkingDirectory $PSScriptRoot -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot/work/library.log" -RedirectStandardError "$PSScriptRoot/work/library.err"
}
for($i=0;$i -lt 30;$i++){
 try{$v=Invoke-RestMethod "$base/version" -TimeoutSec 3; if($v.version){break}}catch{Start-Sleep -Milliseconds 500}
}
if(!$v.version -or $v.error){throw 'Check work/library.err'}
Start-Process "$base/design/index.html?hero=Emoo" -WindowStyle Normal
