---
name: wow-verify
description: Verify the addon's real runtime behaviour inside the running WoW - Forever client. Link the addon, reload the UI, run a scenario that clicks buttons and runs slash commands, then read its screenshots and saved result. Use after `mise run check` passes, for every change the player can see or hear or that touches the WoW API, and whenever the owner asks to test, check or look at something in game.
---

# Verify in game

**The core idea:** unit tests and LuaLS prove the logic and the types; only the running client proves the addon works. Frames must render, Blizzard templates and textures must exist in Forever, events must fire, SavedVariables must survive `/reload`, and nothing may raise a Lua error. This skill checks the **actual runtime behaviour inside WoW** with the tools this repo has: PowerShell scripts behind `mise` tasks, and a dev-only harness addon that runs a scenario after each reload. A visible change isn't done until you've looked at it in the game.

## Tools

| Task | What it does | Input to the game |
| --- | --- | --- |
| `mise run wow:link` | Junctions `AddOns\BetterPlayTimer` → the repo and `AddOns\BetterPlayTimer_Dev` → `dev\BetterPlayTimer_Dev`. Safe to re-run. | none |
| `mise run wow:shot` | Captures the WoW window as it is now into `.shots\live-<time>.png` (`-- -Full` for full size). Works while WoW is in the background. | none |
| `mise run wow:reload` | Brings WoW to the front, presses Ctrl+Shift+F12 (a session-only override binding to `ReloadUI`, set by the harness), gives focus back, and waits until the reload happened. Falls back once to typing `/reload` in chat. | one key |
| `mise run wow:run -- <scenario>` | Runs a scenario: copy it in, reload, wait for its screenshots, reload again to save the result, move the screenshots to `.shots\<run id>\`, print the result. | two reloads |

Paths default to `C:\Games\World of Warcraft\_forever_`. Override with `WOW_FOREVER_DIR`, and with `WOW_ACCOUNT` if the `WTF\Account` folder holds several accounts.

## Ground rules

- **The owner plays on this machine, and a reload interrupts them.**
  - Ask the owner before the first reload of a session, and wait for their go.
  - Before every later run, send a one-line notice: what you're about to run and roughly how long it takes.
  - Before any reload, run `mise run wow:shot` and read the image. Reload only when a character is in the world and idle: not in combat, not on a loading screen, not in a cutscene, not typing in chat.
  - If you're not sure, ask the owner and wait for a reply.
- Never start the game, log in or choose a character. If WoW isn't running (exit code 2), ask the owner.
- The reload key (with its one-time chat fallback) is the only input you send to the game. Clicks and slash commands run inside the scenario, through the harness.
- **Never change the owner's persistent client state** from the harness or a scenario: key bindings (`SetBinding`, `SaveBindings`, `LoadBindings`), CVars, macros, other addons' SavedVariables. Use session-only APIs such as `SetOverrideBinding`. A scenario that changes BetterPlayTimer's own settings must put them back. (An early harness called `SaveBindings` during `ADDON_LOADED`, which moved the owner's character onto a fresh default binding set.)
- Keys go out through `SendInput`, with every press paired with its release, and focus goes back only after WoW has processed them. Giving focus back too early leaves Ctrl/Shift "held" in the game.
- Don't claim a visual result you haven't looked at: Read the screenshot files.

## First-time setup

1. `mise run wow:link`.
2. Ask the owner for a go, check with `wow:shot` that it's safe, then `mise run wow:run -- dev/scenarios/smoke.lua`.
   - The client picks up the new addon folders on `/reload`. If they don't load, ask the owner to restart the client and enable **BetterPlayTimer** and **BetterPlayTimer (dev harness)** in the AddOns list.
   - On this first run the reload key isn't bound yet, so the script waits 20 s and then types `/reload` into chat. That's expected.
3. The smoke run must report `status = "finished"`, `addonLoaded = true` and no errors.

## The loop

1. `mise run check` passes.
2. Write or update a scenario in `dev/scenarios/<feature>.lua` and commit it with the feature: it is that feature's in-game regression check.
3. Ask the owner for a go if this is the session's first reload; otherwise send a one-line notice. Then `mise run wow:shot` and look: is it safe to reload?
4. `mise run wow:run -- dev/scenarios/<feature>.lua`.
5. Read the printed result:
   - `status` is `"finished"`. Otherwise `failure` says what stopped the scenario.
   - `errors` is empty. It lists every Lua error since the UI loaded, including errors while BetterPlayTimer's files loaded.
   - `records` hold the values you expected from the spec.
6. Read every screenshot in `.shots\<run id>\`. Files are numbered in the order of the `screenshots` labels in the result; the last one is `final`. Compare what you see with the spec.
7. Tell the owner what you saw, with the screenshot paths.

## Writing a scenario

```lua
---@type string, BetterPlayTimerDevNamespace
local _, dev = ...

dev.Scenario(function(run)
	run:Slash("/pomo start")
	run:Wait(2)
	run:Record("countdown", BetterPlayTimerFrame.Countdown:GetText())
	run:Screenshot("two seconds after start")
	run:Click(BetterPlayTimerFrame.StopButton)
	run:Screenshot("after stop")
end)
```

| Step | Behaviour |
| --- | --- |
| `run:Wait(seconds)` | Pauses the scenario. |
| `run:Screenshot(label)` | Shows `label` at the top of the screen and saves an in-game screenshot. `wow:run` counts these calls in the file, so call it at the top level, never in a loop or branch. |
| `run:Click(button)` | Clicks a `Button` the way a player would. |
| `run:Slash(text)` | Runs a slash command such as `"/pomo stop"` the way chat would. |
| `run:Record(key, value)` | Saves a string, number, boolean or table into the result. |

A scenario runs in the harness addon, so it reaches BetterPlayTimer only the way a player or another addon can: named frames, slash commands and SavedVariables. When a check needs a frame that has no global name, give it one in Blizzard style (`BetterPlayTimer<Thing>`). Don't expose the addon's private `ns`.

## Troubleshooting

| Symptom | Meaning |
| --- | --- |
| Exit code 2, "not running" | WoW isn't running. Ask the owner. |
| Exit code 3, "could not bring WoW to the front" | Windows refused the focus change and no key was sent. Retry once, then ask the owner. |
| The owner says keys or movement stopped working | Stop sending input. First ask them to tap Ctrl and Shift (a modifier left "held"). Then run a scenario that only records `GetCurrentBindingSet()` and `GetBindingAction(...)` for a few of their keys. Their bindings are backed up in `WTF\Account\<account>\bindings-cache.wtf`; copy that file before any fix. |
| "No reload after 20 s (key)", then "Reloaded (chat)" | The key isn't bound yet: normal on the very first run. |
| "Timed out ... screenshot(s)" | The scenario failed early, or a `Screenshot` call sits in a loop or branch. Read `failure` in the result. |
| "No harness SavedVariables" | BetterPlayTimer_Dev isn't enabled. Ask the owner to enable it in the AddOns list. |
| Overlay "run ... already ran" | Normal after the second reload of a run. It fades after a few seconds. |
| A newly added `.lua` file doesn't seem to load | The client may only see new files after a restart (not yet seen on Forever). Ask the owner to restart the client. |

## Limits

- Screenshots come from WoW's own `Screenshot()`, which saves into the client's `Screenshots` folder. `wow:run` moves them out to `.shots\` (git-ignored).
- The harness's result reaches disk only on a reload, which is why every run reloads twice.
- Sound isn't captured. When alerts land, add a `PlaySound` hook to the harness that records the sound IDs played.
