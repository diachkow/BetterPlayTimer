# Fails when a named function has a parameter without a `---@param` line.
#
# LuaLS checks a function's whole signature (every @param and @return) only once the
# function has at least one annotation. A function with none passes silently. This
# script closes that gap: every named parameter needs `---@param`, and LuaLS then
# requires the @return lines too.
#
# Inline callbacks such as `frame:SetScript("OnClick", function(self) ... end)` are
# skipped, because their types come from the API they are passed to.

param([string[]] $Paths = @('src', 'dev', 'tests'))

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$named = '^\s*(?:local\s+)?function\s+[\w.:]+\s*\(([^)]*)\)'
$assigned = '^\s*(?:local\s+)?[\w.:\[\]"]+\s*=\s*function\s*\(([^)]*)\)'
$problems = 0

$files = Get-ChildItem -Path $Paths -Recurse -Filter '*.lua' -ErrorAction SilentlyContinue |
	Where-Object { $_.FullName -notmatch '[\\/]tests[\\/]support[\\/]luaunit\.lua$' }

foreach ($file in $files) {
	$lines = Get-Content -LiteralPath $file.FullName
	for ($i = 0; $i -lt $lines.Count; $i++) {
		$match = [regex]::Match($lines[$i], $named)
		if (-not $match.Success) { $match = [regex]::Match($lines[$i], $assigned) }
		if (-not $match.Success) { continue }

		# The doc block is the run of `---` lines directly above the definition.
		$doc = @()
		for ($j = $i - 1; $j -ge 0 -and $lines[$j] -match '^\s*---'; $j--) { $doc += $lines[$j] }

		$params = $match.Groups[1].Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'self' }
		foreach ($name in $params) {
			$pattern = '^\s*---@param\s+' + [regex]::Escape($name) + '[\s?]'
			if (-not ($doc | Where-Object { $_ -match $pattern })) {
				$relative = Resolve-Path -Relative $file.FullName
				Write-Host "${relative}:$($i + 1): missing ---@param for '$name'"
				$problems++
			}
		}
	}
}

if ($problems -gt 0) {
	Write-Host "$problems missing annotation(s)."
	exit 1
}
