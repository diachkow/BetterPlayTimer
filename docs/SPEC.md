# BetterPlayTimer — specification

A Pomodoro-style timer addon for WoW: Forever. It alternates a play phase and a break phase, notifies the player at each switch, and looks like part of the native Warcraft UI.

Status: requirements for v0.1.0, gathered from the owner's answers. Items marked **Open** are not decided yet.

This file is temporary. It guides the first version and is deleted once v1 ships. After that, [README.md](../README.md) describes the addon and [ROADMAP.md](../ROADMAP.md) holds future ideas.

## Scope

- **Forever only.** No Classic Era or Retail support.
- **Account-wide** settings and widget position.
- **Name:** BetterPlayTimer. A CurseForge search found no addon with this name, but the project slug has not been reserved yet.

## Timer behaviour

- Two phases: **play** (default 50 min) and **break** (default 5 min). Both lengths are configurable.
- The timer **never starts by itself.** The player presses Play to start every phase, including the first one after login.
- When a phase reaches `00:00`:
  1. The addon plays a sound and prints a chat message (see Alerts).
  2. The display switches to the other phase at its full length (for example `05:00` after a 50-minute play phase).
  3. The timer stays stopped until the player presses Play again.
- Alerts fire once. There is no repeat or snooze.
- No cycle counter or long break for now (see [ROADMAP.md](../ROADMAP.md)).

### Controls

| Button | Icon | Behaviour |
|---|---|---|
| Play | triangle | Starts or resumes counting the current phase. |
| Stop | two parallel vertical bars | Stops counting. The current phase stays selected. |
| Restart | circular arrow (an arrow inside a circle) | Time starts over in the same phase: the countdown resets to the phase's full length and waits for Play (owner's decision). |
| Skip | two right arrows (fast-forward), unlike Play's single arrow | Moves on to the other phase (play to break, break to play) at its full length, stopped. No alert: the player chose to switch. Works while running or stopped. Pressing it again switches back. The tooltip names the phase it skips to. |
| Options | gear | Opens Options > AddOns > BetterPlayTimer. In combat, where the game can't open Options, it says so in chat instead. |

Icons should be in Warcraft style, reusing Blizzard game textures where suitable ones exist. Original art can come later. The owner leaves the choice of textures to the agent; each one must exist in the Forever client. All five buttons share the Stopwatch's square style: a small dark square in a thin gold rim with a yellow symbol, packed edge to edge, with room around the group (owner's request; a round world map style was tried and rejected). Play and Stop are the Stopwatch's own art; Restart, Skip and Options draw their symbol on Blizzard's blank square of the same style, the gear tinted gold.

### Persistence

- After a `/reload`, a running timer keeps running and doesn't lose the seconds the reload took.
- After a relog (logout, disconnect or client restart), the timer comes back **stopped**, in the same phase, with the time that was left at logout (owner's decision). Time spent logged out never counts.
- That holds for 30 minutes after logout, measured on the computer's clock (owner's request in v0.2.1; the agent picked the length). A later login starts over at a full Play phase, stopped, as if it were the first session; settings stay. A save from before v0.2.1, which has no save time, counts as older.
- Being AFK changes nothing: a running timer keeps counting (owner's decision in v0.2.0, which removed the AFK pause of v0.1.0).

## Widget

- Always visible. There is no collapsed state.
- Shows three things: the current phase (play or break), the countdown, and the control buttons.
- Native Warcraft look: Blizzard frame templates, borders and fonts, not custom-drawn bars. The owner prefers a UI close to vanilla.
- Default position: just left of the minimap (top-right corner of the screen).
- **Moving it:** drag the widget by its title or borders. Edit Mode support is not part of v0.1.0 (owner's decision; see [ROADMAP.md](../ROADMAP.md)).
- The position is saved account-wide.
- Its scale is set in Options (see Settings).
- Further appearance customisation comes later (see [ROADMAP.md](../ROADMAP.md)).

## Alerts

- **Sound:** a built-in game sound, chosen by default. Different sounds for "play phase ended" and "break ended". Custom sound files are a later feature.
- **Chat message:** a system-style message in chat at each switch, for example "Time for a break." when the play phase ends and a matching message when the break ends. Exact wording is configurable later.
- **On-screen message:** a raid-warning-style message at each switch as well, in case chat is hidden. Included in the first version; the owner may re-evaluate it later.

## Settings

A page in the game's own Options, under Options > AddOns > BetterPlayTimer, built from Blizzard's setting controls so it looks like the rest of Options (owner's decision; the custom window it replaces looked cluttered). The gear button opens it. Changes apply at once; the panel's Defaults button resets them. Contents, inferred from the owner's answers:

- Play phase length and break phase length.
- Sound choice for each of the two alerts, from built-in sounds.
- Widget scale (owner's request): 50% to 200% in 5% steps, default 100%, saved account-wide. It applies while the slider moves. The widget stays where it is on screen: a dragged widget keeps its centre, and at its default place it keeps its corner beside the minimap.

Anything beyond this goes on the roadmap.

## Slash command

`/bpt start`, `/bpt stop`, `/bpt restart` and `/bpt skip`, so the timer can be bound to a key or a macro. `/betterplaytimer` is the long alias and takes the same arguments. The owner chose these over `/pomo`.

## Roadmap

Moved to [ROADMAP.md](../ROADMAP.md).

## Technical notes

- The TOC should declare `## Interface: 16001`. The other Forever addons installed on this machine (ForeverLootSparkles, LoreForever and others) use that value on its own. Multi-client addons list it among other numbers.
- State and settings live in `SavedVariables` (account-wide).
- BigWigs packager supports a load condition `[AllowLoadGameType camelot]` for Forever-only files. Not needed here, since the whole addon is Forever-only.

## Development and release workflow

See [CLAUDE.md](../CLAUDE.md) (development loop and rules), the `wow-verify` and `release` skills in `.claude/skills/`, and [CURSEFORGE_SETUP.md](CURSEFORGE_SETUP.md).
