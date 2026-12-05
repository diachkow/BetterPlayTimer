# BetterPlayTimer

A Pomodoro-style timer for **World of Warcraft: Forever**. It alternates a play phase and a break phase, tells you when it's time to switch, and looks like part of the native Warcraft UI.

> Status: early. The latest release is v0.2.1.

## What it does

- A small widget just left of the minimap shows the current phase ("Play Phase" or "Break Phase"), the countdown, and Play, Stop, Restart, Skip and Options buttons. Drag it anywhere and it stays there.
- Phases default to 50 minutes of play and 5 minutes of break. Both lengths (1 to 180 minutes), the sound played when each phase ends and how many times it plays (once to 5 times, 3 by default), and the widget's scale (50% to 200%) are in the game's Options, under Options > AddOns > BetterPlayTimer; the gear on the widget opens that page.
- The countdown starts as soon as you enter the world, and runs from phase to phase by itself. When a phase ends you get a sound, repeated two seconds apart, a chat message and an on-screen warning, and the next phase starts counting down at once. Stop pauses it; Play resumes it. The sound uses the sound effects channel, so with sound effects muted you still get the chat message and the warning.
- Click the countdown to set the time left in the current phase: type minutes and seconds (up to 180:00) and press Enter. A running countdown keeps running from the new time; a stopped one waits for Play. Restart brings back the full length.
- Restart puts the current phase back to its full length. Skip moves on to the other phase at its full length, without an alert. Both keep a running countdown running and a stopped one stopped.
- `/bpt start`, `/bpt stop`, `/bpt restart` and `/bpt skip` (or the long form `/betterplaytimer`) let you bind the timer to keys or macros. `/bpt set 25` or `/bpt set 25:30` sets the time left; `/bpt set` alone opens the dialog.
- `/reload` keeps the timer as it was, running or stopped. When you log in, the countdown starts at once: from the time that was left if you are back within 30 minutes, or at a full Play phase after a longer break. Settings, position and scale are saved account-wide.

Future ideas are in [ROADMAP.md](ROADMAP.md).

## Development

The toolchain is managed by [mise](https://mise.jdx.dev). After cloning:

```powershell
mise trust        # allow this repo's mise.toml (once per clone)
mise install      # LuaLS, StyLua, LuaJIT, gh
mise run check    # format check, type check and lint, unit tests
```

See [CLAUDE.md](CLAUDE.md) for the project rules and the development loop.

## License

[MIT](LICENSE)
