# BetterPlayTimer

A Pomodoro-style timer addon for World of Warcraft: Forever (TOC `## Interface: 16001`, game type `camelot`). It alternates play and break phases, alerts the player at each switch, and uses the native Warcraft UI look.

- What to build: [docs/SPEC.md](docs/SPEC.md). Temporary: it is deleted once v1 ships.
- What the addon is, for players: [README.md](README.md). Future ideas: [ROADMAP.md](ROADMAP.md).
- The owner knows Lua (Neovim plugins) but is new to WoW addons: explain WoW-specific mechanics when they matter.

## Commands

All tools are pinned in `mise.toml`. Run tasks with `mise run <task>`.

| Task | What it does |
| --- | --- |
| `check` | Everything CI runs: `format:check`, `lint`, `test`. Must pass before every commit. |
| `format` | Formats all Lua files with StyLua. |
| `lint` | LuaLS at full strictness for the addon (WoW environment, Lua 5.1) and for `tests/` (LuaJIT), then the annotation check. |
| `test` | Unit tests: LuaJIT + luaunit, every `tests/**/*_test.lua`. |
| `types` | Clones the WoW type definitions into `.types/` at the commits pinned in `scripts/fetch-types.ps1`. |
| `wow:link` | Junctions the repo and the dev harness into the client's AddOns folder (Windows). |
| `wow:shot` | Captures the WoW window without touching the game. |
| `wow:reload` | Reloads the client's UI: the one key the agent may send. |
| `wow:run -- <scenario>` | Runs an in-game scenario and collects its screenshots and result. |

## Development loop

- The repo is the addon folder. `mise run wow:link` junctions it into `C:\Games\World of Warcraft\_forever_\Interface\AddOns\BetterPlayTimer` (override with `WOW_FOREVER_DIR`), with the dev harness `dev/BetterPlayTimer_Dev` beside it. Edit, then `/reload` in game.
- Verify in the running game with the `wow-verify` skill: a scenario in `dev/scenarios/` clicks and types, takes screenshots, and records state. The owner plays on this machine: ask before the first reload of a session, announce every later run, check `mise run wow:shot` before any reload, and never start the game or log in.
- A CurseForge-installed copy can't sit next to the junction, because both need the folder name `BetterPlayTimer`. The `release` skill explains how to try a released build.

## Layout

```
BetterPlayTimer.toc     load order of the addon's files
src/domain/             Domain Modules: pure Lua, no WoW API
src/app/                Application Service (Pomodoro) and the ports it defines
src/wow/                Adapters: the only code that calls the WoW API
src/Main.lua            composition root: events and wiring
tests/                  unit tests for domain/ and app/ (tests/support: luaunit)
dev/                    in-game harness addon, scenarios, harness types (never packaged)
scripts/                PowerShell behind the mise tasks
.types/                 fetched type definitions and the Forever UI source (git-ignored)
.claude/skills/         skills this project relies on
```

## Rules

### Code

- Lua code follows the `coding-standards` skill: the four layers above, errors as values, parsing at the edge, Blizzard naming, `ns` as the shared namespace with no `init.lua`.
- Design modules with the `codebase-design` vocabulary, and make the smallest complete change (`ponytail`, full level).
- Any work on tests follows the `test-quality` skill.
- **Every piece of code is annotated.** Each named function has `---@param` for every parameter and `---@return` for every return value. Every table shape has a `---@class`, every union a `---@alias`, every non-obvious local a `---@type`. `mise run lint` fails otherwise.
- LuaLS runs with every diagnostic as an error. Silence one only on its line, with `---@diagnostic disable-next-line: <code>` and a comment saying **why** it is safe. Never relax `.luarc.json` without the owner's approval.
- The type definitions follow Retail for `C_*` APIs. Before using any Blizzard API, template or texture, confirm it exists in Forever by searching `.types/wow-ui-source/`.
- No third-party libraries. Ask the owner before adding any dependency.
- Player-facing text is English and lives in one strings table.

### Definition of done

A change is done when:

1. `mise run check` passes.
2. Anything the player can see or hear, or anything that touches the WoW API, has been verified in the running game.
3. Player-visible changes have an entry under "Unreleased" in `CHANGELOG.md`.
4. `README.md` is updated when behaviour changes. New ideas go to `ROADMAP.md`, not into the code.

### Shared setup

- This repo's tooling comes from the `create-wow-addon` skill (`~\.claude\skills\create-wow-addon\`). Its `template/` holds every generic file, with placeholders in place of project facts.
- When you change something generic, make the same change in `template/`. Generic means the scripts, workflows, `mise.toml`, `.luarc.json`, `stylua.toml`, `.pkgmeta`, the dev harness, the project skills, or the generic rules in this file.
- After such a change, prove the template still works: scaffold it into the scratchpad and run `mise run check` there. A lesson learned the hard way also goes into the skill's "Hard-won lessons".
- Project-specific content stays here only: features, the spec, README text, scenarios.

### Releases

- Releases follow the `release` skill: a pushed `vX.Y.Z` tag publishes to CurseForge and GitHub Releases through `.github/workflows/release.yml` (BigWigs packager). `-beta.N` and `-alpha.N` tags go to those channels.
- `CHANGELOG.md` is written by hand (Keep a Changelog) and uploaded as the release notes.
- The owner's one-time CurseForge steps are in `docs/CURSEFORGE_SETUP.md`.

### Git

- Work on `main` directly; no branches for now. Commit and push without asking.
- Commits are atomic: one logical change, `mise run check` passes, the addon still loads and works, and the commit can be reverted on its own.
- Messages: an imperative subject line, then a body that says why.
- The git identity is set in the repo's local config. Don't change it.
