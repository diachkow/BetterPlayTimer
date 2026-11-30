---
name: coding-standards
description: Correct-by-construction Lua standards for this WoW addon - layering, errors as values, parsing at the edge, annotations, module and file conventions. Use whenever you write, refactor or review Lua code in this repository, or when another skill needs the coding standards.
---

These standards describe how to design and write Lua code in this addon. They adapt Dillon Mulroy's TypeScript `coding-standards` skill to Lua 5.1, LuaLS annotations and the WoW addon runtime. The rules are the same; only the mechanics changed. Inspect existing code before adding patterns or abstractions, and apply these standards to all new and refactored behavior.

## Decision priority

When rules pull in different directions, use this order:

1. Preserve correctness, safety, and debuggability.
2. Apply these standards to all new code and to the full behavior being refactored.
3. Follow compatible project architecture and conventions.
4. Contain incompatible existing patterns at the nearest boundary rather than copying them into new code.
5. Avoid changing unrelated old code unless a broader migration is explicitly requested.
6. Document meaningful trade-offs in a comment.

## Core principles

- Prefer **errors as values** (`return nil, code`) over `error()` for expected failures.
- **Parse, don't validate.** Turn untrusted input (SavedVariables, slash command text, settings fields) into domain values once, at the edge.
- Make **illegal states unrepresentable** where practical.
- Prefer **correct-by-construction** APIs: domain tables are built only by their module's constructor.
- Prefer **composition** over metatable inheritance.
- Prefer **imperative shell / functional core**.
- Design **deep, cohesive modules** with **low caller burden** (see the `codebase-design` skill).
- Test behavior through real seams (see the `test-quality` skill).
- Keep code discoverable for humans and agents.

## Errors and failures

### Expected failures are values

Every known failure mode appears in the function's annotated return type. Return `nil` plus an error code from a fixed set:

```lua
---@alias DurationParseError "not_a_number" | "too_short" | "too_long"

--- Parses a phase length typed by the player, in minutes.
---@param text string
---@return integer? seconds
---@return DurationParseError? err
function Duration.ParseMinutes(text) end
```

- Error codes are stable `snake_case` strings declared with `---@alias`. Callers branch on the code, never on message text.
- When the caller needs context, return a table instead: `---@class SettingsError` with a `code` field and the fields that explain it.
- A caller handles the error or returns it upward. The outermost boundary (an adapter or `Main.lua`) turns it into a valid outcome: a chat message, a default value, an ignored command.
- `pcall` belongs inside adapters, around WoW calls that can raise. The adapter translates the failure into an error code before it crosses its boundary.

### Defects may raise

Use `error()` or `assert()` only when a defect makes correct execution impossible:

- a violated internal invariant
- an impossible branch, e.g. the `else` of an exhaustive check over a `---@alias` union
- a temporary not-yet-implemented path

```lua
if phase == "play" then
	-- ...
elseif phase == "break" then
	-- ...
else
	error(("unhandled phase %q"):format(tostring(phase)))
end
```

## Parse, don't validate

Boundary code turns less-structured input into domain values before it reaches inner code:

```txt
BetterPlayTimerDB (any shape, maybe from an older version) -> Settings.Parse -> Settings
"/pomo  Start" -> Slash adapter -> "start" (a SlashCommand alias value) -> Pomodoro
```

- `Parse(input)` for untrusted input: returns the refined value, or `nil, code`.
- `New(...)` / `Make(...)` for smart constructors from already-typed pieces.
- `Is...(value)` for predicates that return a boolean.
- Avoid `Validate...` when the function returns a refined value. It parsed something.
- Avoid optional parameters and fields where a value is required. Push optionality outward: branch or parse before calling.

## Correct construction

Lua has no branded types, so construction discipline carries the weight:

- Every domain table has a `---@class` and is created only by its module's constructor. Other code never writes the table literal.
- Callers treat domain tables as read-only. Domain functions return a new table instead of changing their input.
- Put units in names when the type can't carry them: `remainingSeconds`, `playMinutes`. Time is whole seconds (`integer`) inside the domain.

## State machines and boolean blindness

When an entity has lifecycle states, model them as tagged tables with a `---@alias` union instead of boolean flags:

```lua
---@class TimerStopped
---@field tag "stopped"
---@field phase Phase
---@field remainingSeconds integer

---@class TimerRunning
---@field tag "running"
---@field phase Phase
---@field endsAt number

---@alias Timer TimerStopped | TimerRunning
```

Avoid `{ isRunning = true, isPaused = false, endsAt = nil }`.

LuaLS narrows unions by tag only partly. A `---@cast` after a tag check is acceptable, with a comment. If the casts outnumber the benefit, use one flat table whose only writer is the owning module, and say so in a comment.

Avoid boolean parameters that change behavior: `Alerts.Play(phase, true)`. Use a named value from a `---@alias`: `Alerts.Play(phase, "silent")`. Booleans are fine as predicate return values: `Timer.IsRunning(timer)`.

## Modules and roles

**Domain Module**, **Application Service** and **Adapter** name responsibilities. Here they also map to folders:

| Role | Folder | May use |
| --- | --- | --- |
| Domain Module | `src/domain/` | Lua 5.1 only. No WoW API, no clock, no globals, no mutable module state. |
| Application Service | `src/app/` | Domain Modules and the ports it defines. No WoW API. |
| Adapter | `src/wow/` | The WoW API. Inbound: frames, buttons, slash commands, events. Outbound: clock, SavedVariables, sound, chat, raid warnings. |
| Composition root | `src/Main.lua` | Everything. Wiring only. |

The call flow for an operation with policy or effects:

```txt
button / slash / event -> inbound Adapter -> Application Service -> Domain Module
                                                    |
                                                    +-> port -> outbound Adapter -> WoW API
```

An inbound Adapter may call a Domain Module directly only for a pure operation with no policy and no effects (for example formatting a countdown).

Dependencies point inward. Domain Modules know nothing of services or adapters. Application Services know their own port contracts, not WoW. Adapters depend on those contracts and translate at the edge. Unit tests load `src/domain/` and `src/app/` in plain LuaJIT, so a WoW call in those folders fails the tests.

### Choosing a role

Classify code by what would make it change:

- A rule, invariant, calculation or legal transition changes: **Domain Module**.
- What happens when, and in which order (alerts, phase switch, saving): **Application Service**.
- A WoW API, frame template, event or texture changes: **Adapter**.
- Only construction and wiring changes: **composition root**.

Split a module when it owns more than one of these reasons to change. Do not split code only to fill the taxonomy: a pure operation needs only a Domain Module.

### Deep modules

A deep module hides real behavior behind a small interface. Avoid shallow modules that only forward calls or rename WoW APIs. Use the deletion test: if deleting the module makes complexity disappear, it was pass-through; if complexity spreads across callers, it earns its keep.

### Domain Modules

A Domain Module centers one domain type (or a small family) and owns what its values mean and which operations are legal. It co-locates the type, its parser and constructor, transitions, predicates and formatting. It is deterministic: time arrives as a `now` argument, never from `GetTime()`.

### Application Services

An Application Service owns one cohesive operation or capability, for example `Pomodoro` (start, stop, restart, advance the timer and react when a phase ends). It:

- receives its ports (clock, store, alerts) at construction
- owns which effects happen, under which policy, in which order
- delegates rules to Domain Modules instead of repeating them
- never touches frames, events or the WoW API

Avoid vague names such as `Manager`, `Handler` or `Helper`.

### Ports

Define ports beside the Application Service that needs them, in its own language, as `---@class` tables of functions. LuaLS checks the shape, so any adapter with matching fields satisfies the port:

```lua
---@class PomodoroClock
---@field Now fun(): number Seconds since an arbitrary epoch, monotonic.

---@class PomodoroAlerts
---@field PhaseEnded fun(endedPhase: Phase)
```

Depend on the smallest capability the operation uses. Port inputs and outputs are domain types, never frames or raw API values.

### Adapters

An Adapter owns one WoW boundary: the API calls, the frame lifecycle, the translation of raw values into domain values, and the classification of failures. It does not decide business rules or the order of effects.

Before creating an adapter, check the existing ones. Reuse one as-is, extend it if the new need changes for the same reason, and create a new one only when reuse would couple unrelated things.

### Composition root

`Main.lua` registers the load events, reads SavedVariables through the store adapter, constructs adapters, injects them into Application Services, and mounts the UI and slash commands. No rules or policy live there.

## Lua and WoW specifics

- Lua 5.1 only: no `goto`, no `//` integer division, no bitwise operators, no `<const>`. LuaLS (runtime `Lua 5.1`) flags these.
- Domain and app code use only the Lua standard library that both WoW and LuaJIT provide (`string`, `table`, `math`). WoW-only helpers (`strsplit`, `tinsert`, `wipe`, `C_*`) belong in adapters.
- Everything is `local`. The only globals are what WoW requires: the SavedVariables table, `SLASH_*`/`SlashCmdList` entries, and frames that Blizzard code looks up by name.
- Prefer modules of plain functions over objects. Use `:` methods for adapter objects and frames that hold state.
- No `---@diagnostic disable` without a `-- why:` comment on the same or previous line that explains why silencing is safe. Never disable a diagnostic for a whole file or in `.luarc.json` without the owner's approval.
- A `---@cast` needs a comment explaining why the cast is true.
- Confirm that every Blizzard API or template you use exists in Forever: grep `.types/wow-ui-source/` (the Forever UI source). The type definitions follow Retail for `C_*` APIs, so passing the type check is not proof.

## Imports, exports and files

WoW has no `require`. The TOC lists files in load order and every file receives `(addonName, ns)`. `ns` is the addon's shared table:

```lua
-- src/domain/Duration.lua
---@class BetterPlayTimerNamespace
---@field Duration DurationModule

---@type string, BetterPlayTimerNamespace
local _, ns = ...

---@class DurationModule
local Duration = {}

--- Formats a countdown as "MM:SS".
---@param seconds integer
---@return string
function Duration.Format(seconds) end

ns.Duration = Duration
```

```lua
-- src/app/Pomodoro.lua
---@type string, BetterPlayTimerNamespace
local _, ns = ...

local Duration = ns.Duration -- the TOC loads Duration.lua first
```

- The TOC order is the import graph: domain, then app, then wow, then `Main.lua`. A module read before its file loads is `nil`.
- Each module file adds its own field to the `BetterPlayTimerNamespace` class, so `ns.X` is type-checked.
- No `init.lua` or other re-export layers.
- Export only what callers use. Private helpers are `local function`. Do not export internals for tests.
- Avoid vague files: `Utils.lua`, `Helpers.lua`, `Common.lua`. Name the file after what it owns.
- Naming follows Blizzard's conventions: PascalCase for module tables, functions, methods and file names; camelCase for locals, parameters and fields; `UPPER_SNAKE` for constants. Folders are lowercase.
- No arbitrary file-size limits. Split a file when it has unrelated reasons to change.

## Annotations and comments

LuaLS annotations replace JSDoc and are mandatory:

- Every named function has a `---@param` for each parameter and a `---@return` for each return value. `mise run lint` enforces this.
- Every exported function also gets a one-line `---` description.
- Every table shape gets a `---@class`, every union a `---@alias`. Document a field when its meaning or unit isn't obvious.
- A local gets `---@type` when its type isn't obvious from the assignment.
- Comments explain invariants, trade-offs, non-obvious rules and safety justifications. Don't narrate obvious code.

## State, configuration and resources

- SavedVariables are parsed once, when the addon loads, into typed domain values. Nothing else reads the global directly.
- No top-level side effects outside `Main.lua`: files only define modules. Frames are created and events registered when `Main.lua` calls the adapters.
- No mutable module-level state in domain or app code. Constants and pure lookup tables are fine.
- The clock is a port. Pure domain functions take `now` explicitly.
- Every operation reachable from a button, a slash command or an event is safe to repeat: pressing Play while running changes nothing.

## Quick agent checklist

Before coding:

- Read the existing modules in the layer you're touching.
- Classify each change as Domain Module, Application Service, Adapter or composition-root wiring.
- Reuse existing modules and adapters before creating new ones.
- Define effects as narrow ports owned by the Application Service.
- Parse input at the edge; use domain values inside.
- Return expected failures as values; raise only for defects.
- Annotate every function, table shape and non-obvious local.
- Confirm Blizzard APIs against the Forever source in `.types/wow-ui-source/`.
- Test through public interfaces and real seams.
