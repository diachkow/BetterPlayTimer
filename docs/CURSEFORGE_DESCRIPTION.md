**A Pomodoro timer for World of Warcraft: Forever.** Play for a set time, take a short break, repeat. BetterPlayTimer keeps the clock and tells you when to switch, so one quick dungeon doesn't turn into a four-hour session.

## How it works

- Two phases: play (50 minutes by default) and break (5 minutes by default). Each can be set from 1 to 180 minutes.
- The countdown starts as soon as you log in and runs from phase to phase by itself. There is nothing to remember to press.
- At each switch you hear a sound (three times by default, two seconds apart), get a chat message and an on-screen warning, and the next phase starts counting down at once.
- Stop pauses the countdown whenever you need it to; Play resumes it.

## The widget

A small widget beside the minimap shows the current phase and its countdown, with five buttons:

- **Play** starts or resumes the countdown.
- **Stop** pauses it. The time left stays.
- **Restart** puts the current phase back to its full length.
- **Skip** moves on to the other phase, without an alert.
- **Options** (the gear) opens the addon's settings.

Restart and Skip keep a running countdown running. Click the countdown itself to set the time left: type minutes and seconds and press Enter. The widget uses the game's own buttons and fonts, and you can drag it anywhere.

## Options

Options > AddOns > BetterPlayTimer sets, for each phase, its length, the sound played when it ends and how many times that sound plays (once to 5 times). It also sets the widget's scale, from 50% to 200%.

## Slash commands

- `/bpt start`, `/bpt stop`, `/bpt restart` and `/bpt skip`, for macros and key bindings.
- `/bpt set 25` or `/bpt set 25:30` sets the time left; `/bpt set` alone opens the dialog.
- `/betterplaytimer` works too, in place of `/bpt`.

## Details

- `/reload` keeps the timer as it was, running or stopped.
- Log back in within 30 minutes and the countdown carries on from the time that was left. After a longer break it starts over at a full play phase.
- Settings, position and scale are saved for the whole account.
- Made for WoW: Forever only.

BetterPlayTimer is open source under the MIT license. Bug reports and ideas are welcome on [GitHub](https://github.com/diachkow/BetterPlayTimer).
