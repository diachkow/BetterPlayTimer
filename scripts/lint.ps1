# Type-checks and lints with LuaLS: the addon (root .luarc.json, WoW environment), then
# the tests (tests/.luarc.json, plain LuaJIT). Finally runs the annotation check.

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

# LuaLS starts its worker with the command name it was launched with. A bare name fails
# to spawn on Windows and LuaLS then reports success, so launch it by full path and
# treat a run without a summary line as a failure.
$luals = (Get-Command lua-language-server).Source
$failed = $false

foreach ($workspace in '.', 'tests') {
	Write-Host "LuaLS: $workspace"
	$output = & $luals --check $workspace --checklevel=Information --check_format=pretty --logpath=.lls 2>&1 | Out-String
	# Drop LuaLS's progress-bar and blank lines, keep the diagnostics and the summary.
	$output -split "[`r`n]+" | Where-Object { $_.Trim() -and $_ -notmatch '>>>>|Initializing' } | ForEach-Object { Write-Host $_ }
	if ($LASTEXITCODE -ne 0 -or $output -notmatch 'Diagnosis complete') { $failed = $true }
}

& pwsh -NoProfile -File scripts/check-annotations.ps1
if ($LASTEXITCODE -ne 0) { $failed = $true }

if ($failed) { exit 1 }
