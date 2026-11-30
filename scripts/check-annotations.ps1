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

# A definition starts a line: `function A.B(`, `local function f(`, `A.B = function(` or
# `local f = function(`. The pattern runs over the whole file and `[^)]*` also matches line
# breaks, so a parameter list that StyLua wrapped over several lines is still checked.
$definition = [regex] '(?m)^[ \t]*(?:(?:local[ \t]+)?function[ \t]+[\w.:]+|(?:local[ \t]+)?[\w.:\[\]"]+[ \t]*=[ \t]*function)[ \t]*\(([^)]*)\)'
$problems = 0

$files = Get-ChildItem -Path $Paths -Recurse -Filter '*.lua' -ErrorAction SilentlyContinue |
	Where-Object { $_.FullName -notmatch '[\\/]tests[\\/]support[\\/]luaunit\.lua$' }

foreach ($file in $files) {
	$text = [IO.File]::ReadAllText($file.FullName) -replace "`r`n", "`n"
	$lines = $text -split "`n"
	foreach ($match in $definition.Matches($text)) {
		$line = $text.Substring(0, $match.Index).Split("`n").Count - 1 # 0-based

		# The doc block is the run of `---` lines directly above the definition.
		$doc = @()
		for ($j = $line - 1; $j -ge 0 -and $lines[$j] -match '^\s*---'; $j--) { $doc += $lines[$j] }

		$params = $match.Groups[1].Value -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne 'self' }
		foreach ($name in $params) {
			$pattern = '^\s*---@param\s+' + [regex]::Escape($name) + '[\s?]'
			if (-not ($doc | Where-Object { $_ -match $pattern })) {
				$relative = Resolve-Path -Relative $file.FullName
				Write-Host "${relative}:$($line + 1): missing ---@param for '$name'"
				$problems++
			}
		}
	}
}

if ($problems -gt 0) {
	Write-Host "$problems missing annotation(s)."
	exit 1
}
