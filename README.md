# BetterPlayTimer

A Pomodoro-style timer for **World of Warcraft: Forever**. It alternates a play phase and a break phase, tells you when it's time to switch, and looks like part of the native Warcraft UI.

> Status: in development. Nothing has been released yet.

## What it does

- A small widget next to the minimap shows the current phase (play or break), the countdown, and Play, Stop, Restart and Settings buttons.
- Phases default to 50 minutes of play and 5 minutes of break. Both lengths can be changed.
- The timer never starts by itself. When a phase ends you get a sound, a chat message and an on-screen warning, and the next phase waits for you to press Play.
- `/bpt start`, `/bpt stop` and `/bpt restart` (or the long form `/betterplaytimer`) let you bind the timer to keys or macros.
- The timer survives `/reload`, and settings and position are saved account-wide.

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
