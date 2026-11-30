# Shared by the wow-*.ps1 scripts (dot-source it). Windows only.
#
# WOW_CLIENT_DIR  the client folder, default C:\Games\World of Warcraft\_forever_
# WOW_ACCOUNT      the WTF\Account\<name> folder to read, needed only with several accounts

$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path

function Get-WowPaths {
	$root = if ($env:WOW_CLIENT_DIR) { $env:WOW_CLIENT_DIR } else { 'C:\Games\World of Warcraft\_forever_' }
	if (-not (Test-Path (Join-Path $root 'Wow.exe'))) {
		throw "WoW: Forever not found in '$root'. Set WOW_CLIENT_DIR to the client folder (e.g. _forever_, _retail_)."
	}

	$accounts = @(Get-ChildItem (Join-Path $root 'WTF\Account') -Directory -ErrorAction SilentlyContinue |
		Where-Object { $_.Name -ne 'SavedVariables' })
	if ($env:WOW_ACCOUNT) {
		$accounts = @($accounts | Where-Object { $_.Name -eq $env:WOW_ACCOUNT })
	}
	$savedVariables = if ($accounts.Count -eq 1) { Join-Path $accounts[0].FullName 'SavedVariables' } else { $null }

	[pscustomobject]@{
		Root = $root
		AddOns = Join-Path $root 'Interface\AddOns'
		Screenshots = Join-Path $root 'Screenshots'
		# $null until the client has created exactly one account folder (or WOW_ACCOUNT picks one).
		SavedVariables = $savedVariables
	}
}

# The newest write time of any SavedVariables file. WoW rewrites them at the start of every
# /reload, so a newer value means a reload happened.
function Get-SavedVariablesStamp([string] $Folder) {
	$newest = Get-ChildItem $Folder -Filter '*.lua' -ErrorAction SilentlyContinue |
		Sort-Object LastWriteTimeUtc -Descending | Select-Object -First 1
	if ($newest) { $newest.LastWriteTimeUtc } else { [datetime]::MinValue }
}
