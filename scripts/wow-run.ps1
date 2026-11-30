# Runs an in-game verification scenario and collects what it saw.
#
#   mise run wow:run -- dev/scenarios/smoke.lua
#
# 1. Copies the scenario to dev/BetterPlayTimer_Dev/Scenario.lua and writes Run.lua with a
#    fresh run id (both git-ignored).
# 2. Reloads the UI. The harness runs the scenario once the UI has loaded.
# 3. Waits for the scenario's screenshots: one per `run:Screenshot(...)` call, plus "final".
# 4. Reloads again, so WoW writes the harness's SavedVariables to disk.
# 5. Moves the screenshots to .shots/<run id>/01.jpg, 02.jpg, ... and prints the saved result.
#
# Exit codes: 0 the scenario finished, 1 it failed or timed out, 2/3 see wow-reload.ps1.

param(
	[Parameter(Mandatory = $true)] [string] $Scenario,
	[int] $TimeoutSeconds = 60
)

. (Join-Path $PSScriptRoot 'wow-common.ps1')

$paths = Get-WowPaths
$scenarioPath = (Resolve-Path $Scenario).Path
$devDir = Join-Path $RepoRoot 'dev\BetterPlayTimer_Dev'
$runId = Get-Date -Format 'yyyyMMdd-HHmmss'
$expected = [regex]::Matches((Get-Content -Raw $scenarioPath), ':Screenshot\(').Count + 1

Copy-Item $scenarioPath (Join-Path $devDir 'Scenario.lua') -Force
$runLua = "-- Written by scripts/wow-run.ps1 for one run. Not committed.`nlocal _, dev = ...`ndev.runId = `"$runId`"`n"
[IO.File]::WriteAllText((Join-Path $devDir 'Run.lua'), $runLua)

$start = Get-Date
Write-Host "Run $runId ($(Split-Path -Leaf $scenarioPath)), expecting $expected screenshot(s)."

& pwsh -NoProfile -File (Join-Path $PSScriptRoot 'wow-reload.ps1')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

function Get-RunScreenshots {
	@(Get-ChildItem $paths.Screenshots -File -ErrorAction SilentlyContinue |
		Where-Object { $_.Name -like 'WoWScrnShot_*' -and $_.LastWriteTime -gt $start } |
		Sort-Object LastWriteTime)
}

$deadline = (Get-Date).AddSeconds($TimeoutSeconds)
while ((Get-RunScreenshots).Count -lt $expected -and (Get-Date) -lt $deadline) {
	Start-Sleep -Seconds 1
}
$timedOut = (Get-RunScreenshots).Count -lt $expected
if ($timedOut) {
	Write-Host "Timed out after $TimeoutSeconds s with $((Get-RunScreenshots).Count) of $expected screenshot(s)."
}

# Flush the harness's SavedVariables to disk. The harness skips a run id it already ran.
& pwsh -NoProfile -File (Join-Path $PSScriptRoot 'wow-reload.ps1')
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

$shotsDir = Join-Path $RepoRoot ".shots\$runId"
New-Item -ItemType Directory -Force $shotsDir | Out-Null
$index = 0
foreach ($shot in Get-RunScreenshots) {
	$index++
	$destination = Join-Path $shotsDir ('{0:D2}{1}' -f $index, $shot.Extension)
	Move-Item -LiteralPath $shot.FullName -Destination $destination
	Write-Host "screenshot $destination"
}

$saved = Join-Path $paths.SavedVariables 'BetterPlayTimer_Dev.lua'
if (-not (Test-Path $saved)) {
	Write-Host "No harness SavedVariables at $saved. Is BetterPlayTimer_Dev enabled?"
	exit 1
}
$result = Get-Content -Raw $saved
Write-Host "--- $saved"
Write-Host $result

$finished = $result -match "\[`"runId`"\] = `"$runId`"" -and $result -match '\["status"\] = "finished"'
if ($timedOut -or -not $finished) { exit 1 }
