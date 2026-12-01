# BetterPlayTimer

A Pomodoro-style timer for **World of Warcraft: Forever**. It alternates a play phase and a break phase, tells you when it's time to switch, and looks like part of the native Warcraft UI.

> Status: beta. The first build is v0.1.0-beta.1.

## What it does

- A small widget just left of the minimap shows the current phase ("Play Phase" or "Break Phase"), the countdown, and Play, Stop, Restart, Skip and Options buttons. Drag it anywhere and it stays there.
- Phases default to 50 minutes of play and 5 minutes of break. Both lengths (1 to 180 minutes), the sound played when each phase ends, and the widget's scale (50% to 200%) are in the game's Options, under Options > AddOns > BetterPlayTimer; the gear on the widget opens that page.
- The timer never starts by itself. When a phase ends you get a sound, a chat message and an on-screen warning, and the next phase waits at its full length for you to press Play. The sound uses the sound effects channel, so with sound effects muted you still get the chat message and the warning.
- Restart puts the current phase back to its full length, stopped. Skip moves on to the other phase at its full length, stopped, without an alert.
- `/bpt start`, `/bpt stop`, `/bpt restart` and `/bpt skip` (or the long form `/betterplaytimer`) let you bind the timer to keys or macros.
- Time spent AFK doesn't count: when WoW marks you AFK, a running countdown pauses (the label reads "Play Phase (AFK)") and resumes by itself when you're back. If you stop it while AFK, it stays stopped. WoW sets the AFK flag only after about five idle minutes (or when you type `/afk`), so those minutes still count.
- A running timer keeps running through `/reload`. After you log out, it comes back stopped with the time that was left. Settings, position and scale are saved account-wide.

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
