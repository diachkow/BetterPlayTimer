# Downloads the WoW API type definitions into .types/ at pinned commits.
# None of them ship through a package manager (LuaRocks, LuaLS addons), so we clone them.
# Re-running is cheap: a source already at its pinned commit is skipped.
# To update a source, change its Commit below and run `mise run types`.

$ErrorActionPreference = 'Stop'

$sources = @(
	# Lua built-ins as WoW exposes them, widget and ScriptObject APIs, shared types.
	# Its C_* API definitions follow Retail, not Forever.
	@{ Name = 'vscode-wow-api'; Url = 'https://github.com/Ketho/vscode-wow-api'; Commit = 'd0b5b51fac4c52c493371b9b18e66ce604ea4326' },
	# Blizzard FrameXML for the Forever client, branch `forever-mix-into-source`: the Blizzard
	# Lua source with annotations added, so FrameXML globals (SlashCmdList, DEFAULT_CHAT_FRAME,
	# mixins, templates) are typed. Ketho's extension uses the same kind of branch for Retail.
	@{ Name = 'FramexmlAnnotations'; Url = 'https://github.com/NumyAddon/FramexmlAnnotations'; Commit = '1c3eb4d9328c995279a53a8279430f60e2491c78' },
	# Blizzard UI source of the Forever client, branch `forever`. Reference only: grep it to
	# confirm that an API or template exists in Forever. Not loaded by LuaLS.
	@{ Name = 'wow-ui-source'; Url = 'https://github.com/Gethe/wow-ui-source'; Commit = 'd9c22e32cb240afb82bb2ecefbb78ef935333f59' }
)

$root = Join-Path $PSScriptRoot '..' '.types'

foreach ($source in $sources) {
	$dir = Join-Path $root $source.Name
	if (Test-Path (Join-Path $dir '.git')) {
		$head = git -C $dir rev-parse HEAD 2>$null
		if ($head -eq $source.Commit) {
			continue
		}
	} else {
		git init --quiet $dir
		git -C $dir remote add origin $source.Url
	}

	Write-Host "Fetching $($source.Name) @ $($source.Commit.Substring(0, 8))"
	# One retry: a 50 MB shallow fetch occasionally fails on a network hiccup.
	git -C $dir fetch --quiet --depth 1 origin $source.Commit
	if ($LASTEXITCODE -ne 0) { git -C $dir fetch --quiet --depth 1 origin $source.Commit }
	if ($LASTEXITCODE -ne 0) { throw "git fetch failed for $($source.Name)" }
	git -C $dir -c advice.detachedHead=false checkout --quiet --force FETCH_HEAD
	if ($LASTEXITCODE -ne 0) { throw "git checkout failed for $($source.Name)" }
}
