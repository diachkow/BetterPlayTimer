# Changelog

All notable changes to BetterPlayTimer are listed here, newest first. The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and versions follow [Semantic Versioning](https://semver.org/). Each release uploads this file as its changelog on CurseForge.

## [Unreleased]

## [1.0.0] - 2026-12-05

### Changed

- **The timer now runs by itself.** Logging in starts the countdown at once: from the time that was left if you are back within 30 minutes, or at a full Play phase after a longer break (even if you had stopped it before logging out). When a phase ends, the next one starts counting down right after its alert, without a press of Play. Stop still pauses it, and `/reload` keeps it running or stopped as it was.
- Restart and Skip keep a running countdown running: Restart counts the full phase down again, and Skip starts the other phase at once. A stopped countdown stays stopped.
- When a phase ends, its sound now plays three times, two seconds apart, so it is harder to miss. Options > AddOns > BetterPlayTimer sets how many times for each phase, from once to 5 times.

### Added

- Click the countdown to set the time left in the current phase. A small dialog in the middle of the screen opens with the time shown; type minutes and seconds (from 00:01 to 180:00) and press Enter or Set. A running countdown keeps running from the new time, and a stopped one waits for Play. Escape or Cancel closes it without a change. The countdown turns gold under the mouse, and you can still drag the widget by it.
- `/bpt set 25` or `/bpt set 25:30` sets the time left from chat or a macro; `/bpt set` alone opens the dialog.

## [0.2.1] - 2026-12-02

### Changed

- After you log out, the timer keeps its phase and time left only if you are back within 30 minutes. After a longer break it starts over at a full Play phase, stopped. The first login after this update starts over too.

## [0.2.0] - 2026-12-01

### Removed

- The timer no longer pauses while WoW marks you AFK: a running countdown keeps counting, and the "(AFK)" label is gone. A timer that was paused for AFK when you update comes back stopped, with its time left.

## [0.1.0-beta.1] - 2026-12-01

### Added

- A small widget just left of the minimap shows the current phase ("Play Phase" or "Break Phase") and its countdown, with Play, Stop, Restart, Skip and Options buttons. Drag it to move it; its position is saved for the whole account.
- Phases default to 50 minutes of play and 5 minutes of break. When a phase ends you hear a sound and see a message in chat and in the middle of the screen, and the other phase waits for you to press Play. The sound plays on the sound effects channel; with sound effects muted, the chat line and the on-screen message still appear.
- Options > AddOns > BetterPlayTimer sets the length of each phase (1 to 180 minutes) and the sound played when it ends; you hear a sound as you pick it. The gear on the widget opens that page.
- Options > AddOns > BetterPlayTimer also sets the widget's scale, from 50% to 200%. The widget resizes as you move the slider and stays where you put it.
- A running timer keeps running through `/reload`. After you log out, it comes back stopped with the time that was left.
- Skip moves on to the other phase (Play to Break, Break to Play) at its full length, stopped and without an alert.
- `/bpt start`, `/bpt stop`, `/bpt restart` and `/bpt skip` (or the long form `/betterplaytimer`), for macros and key bindings.
- Time spent AFK doesn't count: a running countdown pauses while WoW marks you AFK, shows "(AFK)" beside the phase, and resumes by itself when you're back. The idle minutes before WoW sets the AFK flag (about five) still count.
