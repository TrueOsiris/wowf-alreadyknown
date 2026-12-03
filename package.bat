@echo off
setlocal DisableDelayedExpansion
set "ALREADYKNOWN_PACKAGE_ROOT=%~dp0"

set "PS_COMMAND=$ErrorActionPreference = 'Stop'; $root = $env:ALREADYKNOWN_PACKAGE_ROOT;"
set "PS_COMMAND=%PS_COMMAND% $files = @('AlreadyKnown.toc', 'AlreadyKnown.lua', 'EdgeGradient.tga');"
set "PS_COMMAND=%PS_COMMAND% foreach ($name in $files) { if (-not (Test-Path -LiteralPath (Join-Path $root $name) -PathType Leaf)) { throw ('Missing required file: ' + $name) } };"
set "PS_COMMAND=%PS_COMMAND% $lines = @(Select-String -LiteralPath (Join-Path $root 'AlreadyKnown.toc') -Pattern '^## Version:\s*(\S+)\s*$');"
set "PS_COMMAND=%PS_COMMAND% if ($lines.Count -ne 1 -or $lines[0].Matches[0].Groups[1].Value -notmatch '^[a-zA-Z0-9][a-zA-Z0-9._-]*$') { throw 'Expected one valid version in AlreadyKnown.toc' };"
set "PS_COMMAND=%PS_COMMAND% $version = $lines[0].Matches[0].Groups[1].Value; $output = Join-Path $root ('AlreadyKnown-' + $version + '.zip');"
set "PS_COMMAND=%PS_COMMAND% $temporary = Join-Path $root ('.package-' + [guid]::NewGuid().ToString('N') + '.tmp'); Add-Type -AssemblyName System.IO.Compression; Add-Type -AssemblyName System.IO.Compression.FileSystem;"
set "PS_COMMAND=%PS_COMMAND% try { $archive = [IO.Compression.ZipFile]::Open($temporary, [IO.Compression.ZipArchiveMode]::Create); try { foreach ($name in $files) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $root $name), ('AlreadyKnown' + [char]47 + $name)) } } finally { $archive.Dispose() }; Move-Item -LiteralPath $temporary -Destination $output -Force; Write-Host ('Created ' + $output) } finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force } }"

"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -NonInteractive -Command "%PS_COMMAND%"
exit /b %errorlevel%
