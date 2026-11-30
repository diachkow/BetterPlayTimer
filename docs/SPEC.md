# BetterPlayTimer — specification

A Pomodoro-style timer addon for WoW: Forever. It alternates a play phase and a break phase, notifies the player at each switch, and looks like part of the native Warcraft UI.

Status: requirements draft, gathered from the owner's answers. Items marked **Open** are not decided yet.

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
| Restart | circular arrow (an arrow inside a circle) | Time starts over in the same phase: the countdown resets to the phase's full length. Not specified whether it then keeps counting or waits for Play; default is to stay stopped, since the timer never starts by itself. |
| Settings | gear | Opens the settings window. |

Icons should be in Warcraft style, reusing Blizzard game textures where suitable ones exist. Original art can come later. **Open:** which Blizzard textures fit; this needs a look at the Forever client files.

### Persistence

- The timer should survive `/reload`.
- Surviving relogs and disconnects is optional. If supporting `/reload` implies it, that is acceptable.
- The timer counts only while the player is actively playing. Time spent AFK does not count.
- **Open:** how to treat time while logged out, since it conflicts with "count only while playing". Design note (a suggestion, not a decision): save the remaining time and a timestamp on logout, resume on `/reload`, and restore as stopped after a longer gap.

## Widget

- Always visible. There is no collapsed state.
- Shows three things: the current phase (play or break), the countdown, and the control buttons.
- Native Warcraft look: Blizzard frame templates, borders and fonts, not custom-drawn bars. The owner prefers a UI close to vanilla.
- Default position: just left of the minimap (top-right corner of the screen).
- **Moving it:** drag the widget by its title or borders, and also through Edit Mode. The owner confirms Forever's client has Edit Mode in game. **Open:** how an addon registers its frame with Forever's Edit Mode has not been checked, so dragging is the guaranteed way and Edit Mode is the second.
- The position is saved account-wide.
- Further appearance customisation comes later (see [ROADMAP.md](../ROADMAP.md)).

## Alerts

- **Sound:** a built-in game sound, chosen by default. Different sounds for "play phase ended" and "break ended". Custom sound files are a later feature.
- **Chat message:** a system-style message in chat at each switch, for example "Time for a break." when the play phase ends and a matching message when the break ends. Exact wording is configurable later.
- **On-screen message:** a raid-warning-style message at each switch as well, in case chat is hidden. Included in the first version; the owner may re-evaluate it later.

## Settings window

Opened with the gear button. Contents, inferred from the owner's answers:

- Play phase length and break phase length.
- Sound choice for each of the two alerts, from built-in sounds.

Anything beyond this goes on the roadmap.

## Slash command

`/pomo start`, `/pomo stop` and `/pomo restart`, so the timer can be bound to a key or a macro. **Open:** whether `/pomo` is the final alias.

## Roadmap

Moved to [ROADMAP.md](../ROADMAP.md).

## Technical notes

- The TOC should declare `## Interface: 16001`. The other Forever addons installed on this machine (ForeverLootSparkles, LoreForever and others) use that value on its own. Multi-client addons list it among other numbers.
- State and settings live in `SavedVariables` (account-wide).
- BigWigs packager supports a load condition `[AllowLoadGameType camelot]` for Forever-only files. Not needed here, since the whole addon is Forever-only.

## Development and release workflow

See [CLAUDE.md](../CLAUDE.md) (development loop and rules), the `wow-verify` and `release` skills in `.claude/skills/`, and [CURSEFORGE_SETUP.md](CURSEFORGE_SETUP.md).
