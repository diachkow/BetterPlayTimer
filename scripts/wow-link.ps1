# Links the repo into the client's AddOns folder with directory junctions (no admin needed):
#   AddOns\BetterPlayTimer      -> <repo>
#   AddOns\BetterPlayTimer_Dev  -> <repo>\dev\BetterPlayTimer_Dev
# Safe to re-run. Refuses to replace a real folder, e.g. a copy installed by CurseForge.

. (Join-Path $PSScriptRoot 'wow-common.ps1')

$paths = Get-WowPaths
$links = [ordered]@{
	'BetterPlayTimer' = $RepoRoot
	'BetterPlayTimer_Dev' = Join-Path $RepoRoot 'dev\BetterPlayTimer_Dev'
}

foreach ($name in $links.Keys) {
	$link = Join-Path $paths.AddOns $name
	$target = $links[$name]
	$item = Get-Item -LiteralPath $link -ErrorAction SilentlyContinue
	if ($item) {
		if ($item.LinkType -eq 'Junction' -and "$($item.Target)".TrimEnd('\') -eq $target.TrimEnd('\')) {
			Write-Host "ok      $name -> $target"
			continue
		}
		throw "'$link' exists and is not a junction to '$target'. Remove it (for example a CurseForge copy) and re-run."
	}
	New-Item -ItemType Junction -Path $link -Target $target | Out-Null
	Write-Host "linked  $name -> $target"
}
