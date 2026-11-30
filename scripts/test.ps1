# Runs every tests/**/*_test.lua file with LuaJIT and luaunit (see tests/run.lua).
# Windows `cmd` does not expand globs, so the file list is built here.

$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..')

$files = @(Get-ChildItem -Path tests -Recurse -Filter '*_test.lua' |
	Sort-Object FullName |
	ForEach-Object { Resolve-Path -Relative $_.FullName })

if ($files.Count -eq 0) {
	Write-Host 'No test files yet.'
	exit 0
}

luajit tests/run.lua @files
exit $LASTEXITCODE
