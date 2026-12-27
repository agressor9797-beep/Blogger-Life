@echo off
setlocal
pushd "%~dp0"
powershell.exe -NoProfile -Command "$ErrorActionPreference='Stop'; $root=(Get-Location).Path; $manifest=Get-Content -Raw -LiteralPath (Join-Path $root '.ivory96-source-parts/manifest.json') | ConvertFrom-Json; foreach ($item in $manifest) { $target=Join-Path $root $item.target; $dir=Split-Path -Parent $target; if (!(Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }; $tmp=$target+'.rebuild.tmp'; if (Test-Path -LiteralPath $tmp) { Remove-Item -LiteralPath $tmp }; $dst=[IO.File]::Create($tmp); try { foreach ($part in $item.parts) { $p=Join-Path $root ('.ivory96-source-parts/parts/'+$part.name); if ((Get-Item -LiteralPath $p).Length -ne $part.size -or (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash.ToLowerInvariant() -ne $part.sha256) { throw ('Invalid part: '+$part.name) }; $src=[IO.File]::OpenRead($p); try { $src.CopyTo($dst) } finally { $src.Dispose() } } } finally { $dst.Dispose() }; if ((Get-Item -LiteralPath $tmp).Length -ne $item.size -or (Get-FileHash -LiteralPath $tmp -Algorithm SHA256).Hash.ToLowerInvariant() -ne $item.sha256) { throw ('Invalid reconstructed file: '+$item.target) }; if (Test-Path -LiteralPath $target) { if ((Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant() -eq $item.sha256) { Remove-Item -LiteralPath $tmp } else { throw ('Existing different file: '+$item.target) } } else { Move-Item -LiteralPath $tmp -Destination $target }; Write-Host ('Verified: '+$item.target) }"
if errorlevel 1 (
  echo Rebuild failed. Check that the entire GitHub archive is extracted.
  popd
  pause
  exit /b 1
)
echo All files verified successfully.
popd
pause
