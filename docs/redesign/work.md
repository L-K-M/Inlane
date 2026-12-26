# Inlane redesign: the work

**Done.** What was built differently is in [README.md](README.md#what-differs-from-the-plan). The folder `reference/`, which is named in several places below, is only in the history of the repository now.

Twelve packages, to be done in this order. The reasons are in [design.md](design.md), summary and priorities in [README.md](README.md).

## Before you start

- Start commit: `e212db9`. If `main` has moved on, read what changed. The patches may then need `git apply --3way`. (The commit that added this plan only touches `docs/redesign/`.)
- Tools: Godot 4.7.2 with its Windows export templates, mingw-w64, Python 3.
- Get data to look at: a copy of a PinballX folder (`Config`, `Databases`, and `Media` or the prepared pictures from `%APPDATA%\Inlane\pictures`). Keep the copy outside of the repository. Without `Media`, copy the prepared pictures too, and give `tests/keys.gd` and `tests/rest.gd` a second copy of them. Both run the whole program, and that deletes pictures it cannot find a source for. If the copy of the PinballX folder has no `Media`, take away the right to write (`chmod a-w COPY_OF_PICTURES`), or the tests run without pictures.
- **This repository is public.** Nothing about the owner goes into it: no address, no user name, no path, no play history, no scores. Run `python3 tools/invent_plays.py COPY_OF_PINBALLX` on the copy before you make pictures for the documentation.
- New scripts get a `.uid` file from `godot --headless --path . --import`. Commit it with the script.

## For every package

1. Make the change. Keep the style of the code: tabs, typed GDScript, a short `##` comment where the reason is not obvious.
2. Run the checks. They do not depend on each other, so run them side by side:

```sh
godot --headless --path . -s tests/run.gd
godot --headless --path . -s tests/plunger.gd                                   # from package 3
godot --headless --path . -s tests/idle.gd                                      # from package 7
godot --headless --path . -s tests/settings.gd                                  # from package 8
godot --path . --fixed-fps 60 -s tests/flash.gd -- PINBALLX PICTURES            # from package 2, needs a screen
godot --path . -s tests/rest.gd -- --desktop --pinballx PINBALLX --pictures COPY_OF_PICTURES   # from package 2, needs a screen
INLANE_TEST_LOG=/tmp/inlane-keys godot --path . -s tests/keys.gd -- --desktop --pinballx PINBALLX --pictures COPY_OF_PICTURES --runner $PWD/tests/fake_runner.py
godot --path . -s tests/shots.gd -- PINBALLX PICTURES OUT "launch launch go:fish_t shot:wall start shot:table"
```

3. Look at the pictures from `shots.gd`, playfield and backglass, and compare them with the ones in this folder.
4. A test counts as passed only if it prints no `SCRIPT ERROR` either. The suite can report no failures although a script did not compile.
5. Correct the sentences in `README.md` and `docs/how-it-works.md` that the package makes wrong. They are listed below as **Text**.
6. One commit on `main` with one subject per package, then push.

A change to `wall.gd`, or to how fast something moves, is done only when `tests/flash.gd` passes.

## Releases

| Release | Packages | Why together |
|---|---|---|
| A | 1, 2 | Stops the strobing. Looks like today otherwise |
| B | 3 to 8 | The new look, by day and by night, and what happens after a game and when nobody plays |
| C | 9 | The plunger |
| D | 10, 11, 12 | Sound, notes, the end |

Packages 1 to 7 are written and tested on the development Mac. For these, the work is to apply, check, look at and install them. Packages 8 to 11 have to be built.

For each release raise `config/version` in `project.godot` (A `0.2.1`, B `0.3.0`, C `0.4.0`, D `0.5.0`), run `tools/build.sh` and install `build/windows` on the cabinet with the skill `install-on-pinball-pc`. Never while somebody plays: check the status first and wait if a game is open. Keep the installed version until the new one has started once. Do not change Windows' screen settings.

Then ask the owner to look at the points in "On the cabinet" at the end. Nobody else can judge them.

---

## 1. Tokens and lettering

**Size:** small. **Files:** `src/look.gd`, `fonts/`, `tools/build.sh`, `README.md`, tests.

```sh
git apply docs/redesign/reference/1-look.patch
curl -fsSL -o fonts/BigShoulders.ttf 'https://raw.githubusercontent.com/google/fonts/67d6686f22516aedeeb9cf7022b9a08e5d15de67/ofl/bigshoulders/BigShoulders%5Bopsz%2Cwght%5D.ttf'
echo "4b4b24aa6f799aa73cdcd5b6fa840cbcbbb38b81fa9fa82c25126a4530c1ba44  fonts/BigShoulders.ttf" | shasum -a 256 -c -
godot --headless --path . --import
```

What the patch does: the new colours, `Look.set_night()`, and the drawing functions for print (`apron`, `key`, `choice`, `alarm`, `hands`, `facts`, `plate`) and lamps (`lamp`). The functions of the old look stay until package 5. `_contrast()` in the tests checks every pair of colours that carries meaning, by day and by night. The build puts both font licences into `font-license.txt`.

Do not address the font's axes by name. `variation_opentype` needs the numbers from `name_to_tag()`, otherwise the letters come out thin.

**Done when:** 400 checks, no failures. The screens look like before in slightly warmer colours.

## 2. The wall, without strobing

**Size:** medium. **Files:** `src/wall.gd`, `src/art.gd`, `src/views.gd`, `src/app.gd`, `src/main.gd`, tests.

```sh
git apply docs/redesign/reference/2-wall.patch
```

- `App._pace()` counts steps from every control and sets `wall.pace`. The light comes back after half a second, or with the first step after a longer pause. A held flipper sets the pace by how long it is held.
- `App._down` lists the controls that are held. The one pressed last counts, and when it is let go the one before goes on.
- `Wall.GLOOM` and `DARKEST` turn the pace into darkness, and the section name appears on top.
- Tilt repeats while it is held: after 0.4 s, five sections a second, dark from the start.
- `Art._shadow()` makes the logo's shadow on the worker thread. A test that frees `Art` has to take it out of the tree first, because it waits there for its workers.
- PinballX stars get their own section after the IPDB scores.

**Text:** README, "Press Launch until **Ratings** …": scores are shown without their source, and tables with PinballX stars come in their own section after the IPDB scores. README, Controls: Tilt can be held. how-it-works, "Ratings": same, and "The source appears next to each score" is wrong now.

**Done when:** 417 checks, no failures. `flash.gd` stays below 25 % in all eight parts (expected: 4, 0, 0, 1, 0, 0, 0, 0). Holding a flipper shows a dark wall with a large letter after 1.3 s.

→ **Release A**

## 3. The apron and the exit menu

**Size:** medium. **Files:** `src/console.gd`, `src/leave.gd`, `src/wall.gd`, `src/app.gd`, `src/plunger.gd`, tests.

```sh
git apply docs/redesign/reference/3-apron.patch
```

The patch also brings `src/plunger.gd` with its tests, because the apron already knows how to draw a pull. Nothing calls it before package 9.

**Text:** README, "until **Ratings** is underlined": it has a red plate now.

**Done when:** 417 checks and 111 in `tests/plunger.gd`, no failures. All sections of A to Z fit between the Tilt plates at 34 px, and all six orders at 36 px. The last row of the wall ends above the apron.

## 4. The opened table

**Size:** medium. **Files:** `src/sheet.gd`, `src/app.gd`, tests.

```sh
git apply docs/redesign/reference/4-table.patch
```

One PLAY for the version played last, Tilt changes the version, three choices below, `EXIT` is printed. The states `idle`, `after` and `advice` can already be drawn and are used from package 6 on.

**Text:** README: the first paragraph under the pictures ("with a Play button for each"), the alt text of the second picture, and Controls (Tilt changes the version on an opened table). how-it-works, "Starting tables": "one Play button for each, and the one played last is lit".

**Done when:** 420 checks, no failures. Start twice plays any table. On a table that cannot be started, Start twice leads back to the wall.

## 5. The backglass

**Size:** medium. **Files:** `src/glass.gd`, `src/lamps.gdshader`, `src/look.gd`, tests.

```sh
git apply docs/redesign/reference/5-backglass.patch
```

- Tall pictures (ratio below 1.45) use 1920 × 1636, wide ones 1920 × 1080 with title, history and scores below.
- The shader gets `warm[6]` from `_process`. It must not read `TIME`: Godot would then redraw all the time.
- The old functions leave `look.gd`: `cap`, `cap_size`, `start_hint`, `title`, `insert`, `button`, `button_rows`, `problem`.

**Done when:** 420 checks, no failures. In `--desktop`, walking slowly through Decades rolls the year forwards only. `tests/rest.gd` counts no drawn frames at rest: the bulbs and reels really stop.

## 6. After a game

**Size:** small. **Files:** `src/app.gd`, `src/main.gd`, `src/sheet.gd`, tests.

```sh
git apply docs/redesign/reference/6-after-a-game.patch
```

- `App.says` tells the backglass which two lit words to show. A visit of at least 45 seconds without a problem gives GAME OVER, "You played 14 minutes." and SHOOT AGAIN. The runner's seconds start when the table is ready, so loading is not included.
- The lit choice after a game is always PLAY.
- Playing again, closing the table and "More by …" end this state.
- If the visit could not be saved, that message takes the place of the minutes.

**Done when:** 423 checks, no failures. After a game Start plays again, and Exit leads to the wall as today.

## 7. The cabinet dresses up

**Size:** medium. **Files:** new `src/idle.gd`, `src/main.gd`, `src/app.gd`, `src/sheet.gd`, `src/glass.gd`, tests.

```sh
git apply docs/redesign/reference/7-idle.patch
```

| Part | What it does |
|---|---|
| `src/idle.gd` | Decides when: the first table after 180 s, the next one every 45 s, everything dark after 45 minutes. A running game, a held flipper or another program in front counts as somebody being there |
| `Main._act()` | **Every action goes through here**, after worn contacts and small movements of the trackball have been filtered out. The first one after a rest only ends it. Start keeps the table that is shown, everything else gives the wall back. New controls must use it, too |
| `App._line_up()` | The order of the tables: two that nobody has played yet, then one that somebody has. No arcade games, nothing that cannot be started |
| `App._dress_up()` | Waits until playfield and backglass are loaded. Skips a table if one of them is missing, or after 5 s |
| `Sheet.swap()` | 250 ms to dark, the other table, 350 ms to light |
| `Glass.asleep` | Only the reels with the time, at a quarter of the light |

If there is no table to show, for example without artwork, the wall simply stays and no press is lost.

**Text:** how-it-works, new paragraph: when it starts, what the buttons do then, when it goes dark.

**Done when:** 434 checks and 14 in `tests/idle.gd`, no failures. `tests/rest.gd` counts at most four drawn frames in two seconds while another table is shown, and in the dark. To watch it, set `after`, `each` and `sleep` in `idle.gd` to 10, 5 and 40 for a moment.

## 8. Settings, night print and lamps

**Size:** medium. **Files:** new `src/settings.gd` (copy from `reference/`) and `tests/settings.gd` (from `reference/settings_test.gd`), `src/main.gd`, `src/app.gd`, `src/wall.gd`, `src/sheet.gd`, `src/glass.gd`.

**Settings** are in `%APPDATA%\Inlane\settings.cfg` and are read once at the start. There is no screen for them. A value that is missing, has the wrong type, is negative or is no hour of the day (0 to 24) counts as the default.

| Section | Keys and defaults |
|---|---|
| `night` | `from=22`, `to=8`. 0 to 24 is always, the same hour twice is never |
| `idle` | `after=180`, `each=45`, `sleep=2700`, in seconds. `after=0` switches it off |
| `motion` | `reduced=false` |
| `sound` | `on=true`, `quiet_from=22`, `quiet_to=8`. Used from package 10 on |

`main.gd` creates `Settings.new()` before the screens open and copies the three `idle` values into `_idle`.

**Night.** `main.gd` compares the local hour with `Settings.between()` once before the screens open and then whenever the minute changes. On a change: `Look.set_night(on)`, then `queue_redraw()` for `app.console`, `app.leaving` and `app.sheet`, and `glass.refresh()`. `main.gd` does not know `Look` yet: add the `preload`.

**Lamps.** Two new functions:

```gdscript
# app.gd: moves wall.dusk to a value within some seconds, cubic out, and redraws the wall
func dim(to: float, seconds: float) -> void
# glass.gd: false lets all bulbs cool and leaves the lit words out, true starts them again (_lit_for = 0)
func light(on: bool) -> void
```

`dim()` needs its own small state (`from`, `to`, `time`, `length`) and runs at the start of `App._process()`, before the early `return`. `Glass._process()` today lets the bulbs warm up whenever `_warm[5] < 1.0`. It needs a condition for "switched off", or the bulbs come on again at once.

| When | What |
|---|---|
| Inlane has opened | `wall.dusk = 0.0`, `dim(1.0, 0.6)`. The backglass starts dark and comes on as it does for every new table. The apron is there at once |
| Shutdown confirmed, before the signal `shutdown` | `dim(0.0, 0.4)`, bulbs off. The apron stays and says "Shutting down PC". `App` tells `main.gd` with a new signal `lamps(on: bool)` |
| Shutdown failed (`App.stay()`) | `dim(1.0, 0.6)`, bulbs on |

`tests/shots.gd` calls `settle()`. That has to finish `dim()`, too, otherwise its pictures are dark.

**Reduced motion** sets `still` on wall, sheet and glass. Then `scroll`, `_glow`, `_warm` and `_reels` jump to their goals in one frame, and the sheet fades in at full size within 120 ms instead of growing. `gloom` stays, because it protects. The idle change becomes two fades of 300 ms through black.

**Tests** in `run.gd`: with `still`, one `_process(0.016)` reaches every goal. `dim()` ends exactly at its value and then requests no more redraws. A failed shutdown brings the light back.

**Text:** how-it-works gets a section "Settings" with the whole file and its defaults.

**Done when:** `tests/settings.gd` passes (77 checks). With `from=0`, `to=24` the apron is dark with light letters on every screen. `tests/flash.gd` and `tests/rest.gd` still pass.

**README pictures.** With this release the three pictures in `README.md` show an old program. Make new ones now (`docs/wall.jpg`, `docs/table.jpg`, `docs/backglass.jpg`, same sizes) from a copy with invented plays, and correct their alt texts.

→ **Release B**

## 9. Shoot for a table

**Size:** large. **Files:** `src/main.gd`, `src/app.gd`, `src/console.gd`, `src/views.gd`, `src/plunger.gd` with `tests/plunger.gd`, new `src/ball.gd`, `tests/run.gd`, `tests/keys.gd`.

**The plunger** is axis 2 of the controller that already carries the Start button (`is_controller()`). Godot reports 0 at rest and 1 at full pull, without a dead zone. Known from earlier measurements on this device: the first 10 % of the way read as 0, changes below 5 % are not reported, a released plunger is home in about 30 ms and then bounces up to 84 % of the way. `src/plunger.gd` turns this into `PULL`, `SHOT` and `EASED` and ignores the bounce. It was tested with simulated curves only, so the last step is a test by hand.

```gdscript
# in _input()
elif event is InputEventJoypadMotion and event.axis == PLUNGER_AXIS and is_controller(Input.get_joy_guid(event.device)):
	_plunge(_plunger.move(event.axis_value, Time.get_ticks_msec()))

func _plunge(what: int) -> void:
	if what == Plunger.NOTHING:
		return
	_idle.touch(Time.get_ticks_msec() / 1000.0)
	if app.is_resting() or glass.asleep:
		_end_rest(false)
		_plunger.ignore()
		return
	match what:
		Plunger.PULL: app.pull(_plunger.pull)
		Plunger.SHOT: app.shoot(_plunger.held)
		Plunger.EASED: app.pull(0.0)
```

After `ignore()` nothing counts until the plunger has been at rest once and has finished bouncing. Call it also when the window gets the focus back and after a game, because players hold the plunger while a table closes.

**Holding Launch** does the same without a plunger. The tap now acts when it is **released** within 0.5 s. Its plate on the apron sinks by 3 px while it is pressed, so that the answer is still immediate. If the press ended a rest, its release does nothing. From 0.5 s on `main.gd` calls `app.pull()` with a value that grows from 0.12 to 1.0 within one second, and `app.shoot()` on release. Losing the focus or pressing Exit cancels with `app.pull(0.0)`.

**In `app.gd`:**

- `pull(at)`: ignored while a table is open, the exit menu is open, or a ball flies. Sets `console.pull` and `dim(0.45 if at > 0 else 1.0, 0.12)`.
- `shoot(at)`: ignored in the same three cases, because `plunger.gd` reports a shot even if the pull was ignored. Otherwise it sets `console.pull = 0.0`, picks a table at random from the pool of the plate that was lit, `wall.select()` and `wall.settle()` at once in the dark, then the ball. Afterwards one function finishes the shot: `dim(1.0, 0.24)`, `_moved()`. It does not open the table.
- `pools()` returns three lists in the order of the plates. No table is in two of them: favourites, then the others that were played before, then the others that were never played. All without arcade games, tables that cannot be started, the current table and the last ten shots. If that leaves nothing, allow the last ten again, then the current table. If there is still nothing, a pull shows no plates and a shot does nothing.
- A list that is empty has no plate in `Console._draw_pull()`. `Plunger.zone(at, count)` knows the limits for one, two and three plates and returns the position among the plates that are there. Give `Console` the list of names from `App`, so that both count the same.

**`ball.gd`** is a `Control` above the wall and below the apron. Draw a prepared 64 × 64 texture at 44 px: a radial gradient from `#ffffff` at (−7, −8) over `#8f959b` to `#2a2c2e` at the edge, and below it a black circle at (6, 10) with 45 % alpha. The path is in design.md, step 9. Any press ends the flight at once and does nothing else. It runs the same function that finishes a shot, otherwise the wall is on the new table and the apron and backglass on the old one. Also, `App.may_rest()` is false while the ball flies or the plunger is pulled. With reduced motion there is no ball.

**Remove "Surprise me":** the entry and the constant in `views.gd` together with the shuffle at the end of `arrange()`, the branches in `app.gd` and `console.gd`, and the tests of shuffling in `_app()`. `Views.arrange()` then needs a last `return` for RATINGS. Five orders remain. The red line becomes `FLIPPER BUTTONS CHOOSE A TABLE, THE PLUNGER PICKS ONE` (723 px at size 34, the arrows keep 118 px each). Without the controller it stays as it is.

**Tests:** each pool, an empty pool, no repetition within ten shots as long as the pool has other tables, a shot while a table is open does nothing, a press during the flight only ends it, Launch short and long. In `keys.gd`: a tap still changes the order, on release, and a pull while another table is shown only wakes.

**Text:** README: the list of orders, "Or let Inlane surprise you", and Controls get a row for the plunger, Launch gets "hold it". how-it-works: a paragraph next to "Start on the plunger controller".

**Done when:** ten real shots of each strength on the cabinet give the plate that was lit when the plunger was let go, and easing it back never shoots. If a shot is missed, log position and time for ten pulls and adjust `SNAP`, `SLACK` and `ZONES` in `plunger.gd` from the log. Leave no logging in the release.

→ **Release C**

## 10. Sounds

**Size:** small to medium. **Files:** new `tools/sounds.py` (copy from `reference/`), `sounds/*.wav`, `src/sound.gd`, `src/main.gd`, `src/leave.gd`, `src/app.gd`, tests, `README.md`.

`python3 tools/sounds.py sounds` writes seven short files (0.5 MB). They are computed, so there is no licence to keep. Commit them. **Nobody has listened to them yet.** Listen on the cabinet before the release and correct the levels in `main()` of the script.

| Event | Sound | Peak |
|---|---|---|
| Next, previous section with Tilt | `chime_low`, `chime_mid`, `chime_high` in turn, backwards for the previous one | −14 dB |
| Tilt held, from the second section on | `reel` | −22 dB |
| Launch, Start opens a table, Exit | `relay` | −16 dB |
| PLAY | `start` | −14 dB |
| After a game | `chime_mid` | −14 dB |
| The ball lands: favourite, played before | `chime_low`, `chime_mid` | −14 dB |
| The ball lands: never played | `knocker` | −9 dB |
| Flipper, spinner, trackball, idle | nothing | |

- One `AudioStreamPlayer` per file. A new event restarts it. No sound waits for another one.
- Silent between `sound/quiet_from` and `sound/quiet_to`, while a game runs, and if `sound/on` is false.
- The exit menu gets a fourth choice after "Go to PinballX": "Turn sound off" or "Turn sound on". It acts at once and stays in the menu. `App` only sends a signal. `main.gd` owns the one `Settings` object, saves with `settings.write("sound", "on", on)`, tells `sound.gd`, and tells the menu which text to show. If saving fails, the menu says so in its text row. Turning it on plays `chime_mid`, also at night. The text of the choices becomes 40 px, all four fit (208 of 220 px).
- `Leave`'s enum becomes `STAY, GO, SOUND, POWER, CANCEL, SHUT_DOWN`. Shutting down is then one press further to the right. That changes every test that walks to it with the right flipper: `_shutdown()` in `run.gd` and in `keys.gd`, and a sequence in `_broken()` in `run.gd`, and the paragraph about shutting down in `README.md`.

**Done when:** at normal cabinet volume nothing is louder than a table's own chimes, and the owner agrees.

## 11. The owner's notes

**Size:** small. **Files:** new `src/notes.gd`, `src/sheet.gd`, `src/main.gd`, tests.

`%APPDATA%\Inlane\notes.cfg`, written by hand:

```ini
[Jurassic Park]
text="Takes 40 seconds to load. Then press Start."
program="Pinball Arcade"
```

- The section is a title. Compare with `library.titles.key()`, so that "The" and punctuation do not matter. `program` is optional and must equal the version's `engine`.
- `Sheet.advice` is set in `open()` and in `turn()`, because it can depend on the program. It also stays while the table starts. That is when it is needed.
- At most three rows of 700 px. Shrink from 40 to 32 px, then cut with "…".
- Not shown in idle mode.

**Tests:** a title with "The", another program, no file, a long text.

**Text:** how-it-works, new paragraph with the example.

## 12. Finish

1. Read `README.md` and `docs/how-it-works.md` from top to bottom against the program. The pictures in `README.md` are from release B. Package 9 has changed the lower part of the wall since, so make at least that one again.
2. Delete `docs/redesign/reference/`. The code is in the program now. Keep the three documents and the pictures.
3. Note in `docs/redesign/README.md` what was built differently and why.

→ **Release D**

---

## On the cabinet

Only somebody who stands in front of it can answer these. Ask after the release named, and write the answers into the values.

| Release | Question | What to change |
|---|---|---|
| A | Hold a flipper for five seconds. Is it calm? | `Wall.DARKEST`, `App.HOLD` |
| B | Is the light apron too bright, by day and in the evening? | `enamel` in `Look.set_night()`, then `_contrast()` |
| B | Can the lowest line be read, or does the lockbar cover it? | `Console.HAND_Y`, `Sheet.EXIT_Y` |
| B | Can the name of the maker be read from the other side of the room? | `Glass`, size 116 |
| B | Does the apron switch to the night print at a good time? | `night` in the settings |
| B | Is three minutes the right time before the cabinet dresses up? | `idle/after` in the settings |
| C | Does each strength of the plunger do what the plates say? | `Plunger.ZONES`, `SNAP` |
| D | Are the sounds pleasant after ten minutes? | `tools/sounds.py`, or `sound/on=false` |

Also measure once per release, when nobody plays: start with `--print-fps`, hold a flipper for five seconds, and note the lowest value. Expected is 60. The costs in design.md are estimates for this graphics card, not measurements.

## If something goes wrong

- A patch does not apply: `git apply --3way`, or copy the new code by hand. The patches build on each other, so do not skip one.
- The cabinet shows a black backglass: the shader did not compile. Look into `%APPDATA%\Inlane\logs\godot.log`.
- The menu needs the processor all the time although nothing moves: something redraws in every frame. Look for `queue_redraw()` without a condition and for `TIME` in a shader.
- Going back: every package is one commit. Install the build of the release before.
