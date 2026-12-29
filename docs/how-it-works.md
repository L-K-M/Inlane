# How Inlane works

For a short introduction see the [README](../README.md).

## Screens

The playfield screen may be portrait or landscape. On a landscape screen the top of the wall is at the left edge. Windows display settings stay as they are. The first other screen shows the backglass.

Turn the spinner slowly and the pictures stay at full brightness. Each step lights one table immediately, even when you turn back across a row boundary. Skipping the slide between rows keeps the artwork clear during a search.

A sustained spin faster than about six tables a second tones down bright highlights. Above about eight in one direction, the frame dims and the section name appears over the pictures. Reversing rapidly keeps the brightness limit without alternating the large section names. Slowing to about five tables a second restores the light. The two thresholds keep small changes in speed from switching the effect on and off. Stopping for half a second also brings the light back. The night schedule for the apron is separate.

Fast flipper, Tilt and trackball movements also use the brightness limit in `src/calm.gdshader`. Rapid vertical trackball moves and the fastest spins skip the slide between rows. `tests/flash.gd` measures flashing at three places on the wall.

The backglass waits 140 ms before asking for new artwork. It switches the picture, maker, year and facts together. At half a second it can use a typeset name while the picture loads. The clock takes precedence over the year. The playfield works by itself.

## Finding and reading a table

The red plate gives the current section and place within it. Tilt goes to the names on either side. When names are too long the plate expands. The Tilt keys disappear if there is only one section. Tap Launch to change the underlined order. Only entering Ratings this way resets to the highest score.

Press Start to open a table. Use the flippers to select PLAY, a favourite change or a related table and Start to act. Tilt changes the version and puts focus back on PLAY. Tap Launch to read Details, the score card of the table: the full title, recorded scores, the owner's note, how often and how long it was played, rating, programs and its place on the wall. The card comes up from the apron as far as it needs to. If there is more than one page, flippers or up/down turn them. Exit or Launch returns to the selected action. Start does nothing on a reading page.

A short Details page leaves the playfield in view. A backglass, logo or printed title can stand in for a missing picture. A red line marks a launch problem. Details shows recorded playing time when the cabinet has it. This adds the durations known to PinballX and Inlane across versions. Some older visits have a date without a duration.

**Next by** finds the next distinct machine with that maker, including small makers filed under Others. **Next from** does the same within a decade. Each appears only if there is a match. The first jump remembers the original order, section and machine. You can browse, follow another match or play. Close any open table, then press Exit to return. If you removed the favourite, Inlane finds another occurrence or the start of the list. A new sort, landing a random pick or taking an idle table replaces the search.

On an attached keyboard, use arrows for neighbouring choices, Tab to move forward and Backspace to reverse. Tab cycles on the table and in Display. It stops at the ends of the wall, Cabinet and the power question. Left and right step through large print in order. Enter or 1, also on the keypad, selects, Space is Launch and Q or Escape goes back. Only Q leaves a game. With the Shift flippers enabled a Shift press moves immediately and Tab is suppressed while Shift is down. A left mouse click means Start anywhere. On the wall, typing letters jumps to the first table whose title matches the prefix in the current order; the apron shows the search for a moment and any other control ends it. If the prefix has no match, the last letter can start a new one. Escape clears a search first. Q stays Exit.

Holding both Tilt buttons keeps the wall where it is. After a second the machine has had enough: the lamps go out and both screens say TILT until one of the buttons is let go. Any other button also ends it and does what it always does.

## How tables are put together

- Only lists and entries that are switched on in PinballX appear.
- The same machine in several programs is one table. Title, year and maker have to match. Bally, Midway and Williams count as one maker, and so do Data East, Sega and Stern. Zen Studios counts as the original maker for machines from before 2003. A video game from MAME never joins the pinball table of the same name. Inlane carries over old favourites when exactly one machine matches. Ambiguous entries stay in the old section of favourites.cfg until you choose the machines yourself.
- The program that runs a table is a detail on the opened table and below a wide backglass, never a group.
- A videogame, such as a MAME title, wears a small ARCADE plate in the corner of its tile, so that it can be told from a pinball table while scanning. Where a rating is shown instead, in Ratings, the rating takes the corner.
- Tiltburst is one entry in PinballX, but each of its tables is a table here. Inlane reads them from the folder of the installed game at every start and opens them with `--table`. A table's painting, `cabinet.png`, is its picture. Its backglass and its logo come from PinballX's `Media/Tiltburst` folder, under the name of the table. Without a backglass there, a part of the painting stands in for it.
- A start shorter than two minutes in PinballX's history does not count as played.
- `data/corrections.json` replaces titles and makers that are wrong in the lists.
- Favourites from PinballX are favourites here. Changes made in Inlane are saved in Inlane's own file.
- Video games from MAME are in all orders beside the tables. If there are any, **Arcade** is a sixth order with only them, the ones played last first. There the plunger picks a video game. Everywhere else, and in the idle show, only tables are picked.

## Ratings

The Ratings view starts at the top of the list. IPDB scores run from highest to lowest. Tables that only have PinballX stars follow in a section of their own, because one person's stars must not outrank a machine that hundreds of people rated. Unrated tables come last. Ties are in alphabetical order. Tilt jumps between ranges.

Inlane reads the [Internet Pinball Database](https://www.ipdb.org/) fun ratings in PinballX's `Databases/IPDB List.txt`. These describe the original machine. The title, year and maker must identify a single match. If there is no match, Inlane averages the one-to-five-star ratings of the enabled versions in PinballX and doubles the result to put it on the same ten-point scale. Empty, zero and negative ratings do not count. The section shows where a score on the wall comes from, and the row below the wall and the backglass name the source.

PinballX's list can have whole numbers only. For decimal scores, download the [Ipdb.Database snapshot](https://github.com/xantari/Ipdb.Database) and run `python3 tools/ipdb.py ipdbdatabase.json ipdb.txt`. Copy the resulting `ipdb.txt` to `%APPDATA%\Inlane` and restart Inlane. This optional file supplements the built-in list and can be replaced with a more recent conversion. Browsing works offline.

## Starting tables

Inlane takes the program, folders, parameters and the commands before and after a game from `PinballX.ini`, so a change there also counts here. A table that exists in several programs has one PLAY for the version played last, and Tilt changes the version. If no version can be started, the reason takes the place of PLAY, and "Back to the wall" is lit, so that pressing Start twice does no harm.

A table can ask for another program of the same folder with `<alternateexe>` in PinballX's list. The newest Visual Pinball tables need it: they only fit into the memory of `VPinballX64.exe`.

`InlaneRunner.exe` (`native/runner.cpp`) does the work next to Inlane:

- **One menu at a time.** PinballX closes its programs when Exit is pressed, so it cannot stay open under a menu that starts games. The runner closes PinballX when Inlane opens and opens it again when Inlane is left or crashes. If somebody starts PinballX (F10 on the cabinet), Inlane closes.
- **Shut down PC.** After confirmation, the runner asks Windows to shut down with `shutdown.exe /s /t 0`. Applications can still ask to save work. Windows closes Inlane and the runner skips opening PinballX. If Windows refuses the request or shutdown is cancelled, Inlane returns to the Cabinet with **Stay here** selected.
- **When Windows starts,** the Startup folder runs `Inlane.exe -- --startup`. Inlane then stays in front for three minutes instead of ten seconds, because other programs open their windows at the same time.
- **Start on the plunger controller.** In some cabinets Start is wired to the VirtuaPin controller of the plunger (USB 1234:0111, button 9) and never becomes a key. Inlane reads it there, but only while its own window is in front. Worn contacts open for a moment while the button is held, so a press within 40 ms of the last change does not count. While a game runs, the runner presses the game's own key for Start instead: 1, or Enter in Pinball FX. Visual Pinball from version 9.2 on and Tiltburst read the controller themselves. The runner knows them by the word `VirtuaPin` in their program file and leaves them alone, because Start would count twice. `%APPDATA%\Inlane\logs\godot.log` names the controllers that were found.
- **Shoot for a table.** The plunger is the third axis of the same controller. Pull it and the apron shows what a shot can hit: a favourite, a table that was played before, or one that nobody has played. The further the pull, the further to the right. Let go and a ball flies to a table picked at random, which is then lit but not opened. Any press ends the flight early. In the Arcade order it picks from the video games instead. Tables that cannot be started and the last ten shots are left out as long as there are others, and the apron shows only populated groups with the eligible count for the selected one. Exit or disconnecting the plunger cancels a pull. A plunger that is eased back does nothing. A spring takes about 30 ms and then bounces, and that is how `src/plunger.gd` tells a shot from a hand. After a game or another program Inlane does not know where the plunger is, so it only counts a pull that starts near rest. Holding Launch does the same without a plunger: it starts to pull after half a second and is all the way back after one and a half. Inlane remembers availability between pulls and checks the chosen game again before landing.
- **Spinner and trackball.** Windows shows both as a mouse. A spinner moves only sideways, without the slightest movement up or down, and that is how Inlane tells them apart. The spinner goes on in the next row, the trackball stays in its row when it rolls sideways.
- **Exit button.** While a game runs, the runner watches Q. First the game may react by itself. Then its windows are asked to close. Only after that it is stopped. Visual Pinball gets 15 seconds after the request, because a large table saves for that long. Future Pinball gets 45 seconds before its windows are asked, because its starter closes the game and saves the scores by itself. A program that ignores the request, such as AdvanceMAME, also gets the Escape key.
- **What stays behind** is closed: everything the game started, and the backglass helpers of Visual Pinball. Steam is left alone.
- **Pinball Arcade** cannot be told which table to open. The runner walks through its menu with key presses while Inlane's picture covers it: past the title, down to "Arcade", then the column and row from PinballX's list, and Start on the card of the table. That takes about a minute.
- **A turned screen.** Some games turn the playfield with a command before the start. Inlane's two windows follow, and again after the game, even if the screen turns back a few seconds later.

After a visit of 45 seconds or more the backglass says GAME OVER, the table says how long the game took, and PLAY becomes SHOOT AGAIN. Loading does not count. Playing again, closing the table or following a related machine clears this. Shorter visits return to PLAY. These visits are kept in `%APPDATA%\Inlane\history.json`, and the wall counts them together with PinballX's history. Inlane never writes into PinballX's own.

Every file Inlane writes keeps the save before beside it, as `history.json.old`, `favourites.cfg.old`, `settings.cfg.old` or `resume.cfg.old`, until the next save. If the cabinet loses power during a save or soon after it, the next start reads whichever of the two is whole. A file that was taken away on purpose does not come back. While a whole save cannot be put back, for instance because another program holds a name, nothing is saved over it until a start can put it back.

## When nobody plays

After three minutes without a touch the cabinet dresses up: both screens become another table, life-size, with the time on the score reels, and every 45 seconds the next one. Two tables that nobody has played yet come for each one that somebody has. Arcade games and tables that cannot be started are left out. Start opens the table that is shown, also while one table fades into the next. Every other control gives the wall back as it was and does nothing else. After 45 minutes everything goes dark except the time. A running game, a held flipper or another program in front counts as somebody being there. With 200 % text the two lines of an idle table are large as well.

An unattended menu closes without choosing anything. Details allows at least ten minutes for reading before the show. The sleep timer still applies, even with an empty library. The first press wakes the cabinet.

## Settings

Inlane remembers the last settled order, section and machine in `resume.cfg`. If an order is no longer available, it opens My tables.

Open **Cabinet** with Exit on the wall. Go back from a related jump first. From **Stay here**, two right taps reach sound, three reach **Display** and four reach **Shut down PC**. Start opens the power question on **Cancel**. A further right tap and a fresh Start are required to shut down.

The backglass shows the bookkeeping while Cabinet is open, from both histories: games played, the time, tables tried and the five played longest. Video games count as games, but not among the tables. It appears about three quarters of a second after the menu, so pressing Exit again and again does not make the backglass flash. If nothing was played yet, the table stays.

Display offers text size, motion, the idle show and Done. Start applies each choice immediately. Done or Exit returns to Cabinet. If saving fails, the change lasts for the current session. The file in `%APPDATA%\Inlane\settings.cfg` also controls the schedules. Here are the defaults before system preferences apply.

```ini
[night]
from=20
to=8

[idle]
after=180
each=45
sleep=2700
show=true

[display]
large_print=false

[input]
shift_flippers=true

[motion]
reduced=false

[sound]
on=true
quiet_from=22
quiet_to=8
```

- **Night** switches to light print on a dark apron between the two hours. Set 0 and 24 for all day, or the same hour twice for never.
- **Idle** sets the delay, interval (at least five seconds) and sleep time in seconds. `show=false` stops the show while keeping the sleep timer. `sleep=0` disables sleep. `after=0` disables both and the show switch in Display.
- **Display** uses one image or one focused action at a time with `large_print=true`. Fast movement keeps the picture still while the position changes. The regular wall returns at 100%.
- **Input** with `shift_flippers=false` reserves Shift for Shift+Tab on an attached keyboard. Leave this on true for a cabinet.
- **Motion** with `reduced=true` skips the slides, reel turns and lamp sequence. Fast scrolling still limits brightness.
- **Sound** covers menu sounds. Set the quiet hours to the same value to disable quiet time. The schedule is independent of night print.

At startup, if the corresponding setting is absent, Inlane checks Windows text enlargement and Godot's reduced animation preference. Explicit values take priority. Use Display to set them directly. Saving keeps other keys and schedules. Comments are lost. Invalid values fall back to the defaults.

## Notes

The owner can tell players something about a table. A short card appears above the apron in the standard layout. The card follows the night print. Details carries the full text in both layouts. Edit `%APPDATA%\Inlane\notes.cfg` by hand.

```ini
[Jurassic Park]
text="Takes 40 seconds to load. Then press Start."
program="Pinball Arcade"
```

The heading is the title of the table. "The", capitals and punctuation do not matter. `program` is optional. With it, the note is only shown for that program, and a table can have several notes, one below the other, for different programs. The card fits up to three measured lines. Inlane reads the file when it starts. If a note does not appear because of a mistake in it, `%APPDATA%\Inlane\logs\godot.log` says for which table.

If two tables share a title, add a year, a maker, or both to the note. Use the maker printed for the table, in any case. Write the year as a positive whole number without quotes.

```ini
[High Tide]
year=1991
maker="North"
text="Hit the ramp twice to light the lock."
```

Inlane looks for a note with both the year and maker first, then the year alone, then the maker alone, then the title alone. At each step a note for the current program takes priority over one for all programs.

## Sounds

Inlane sounds like the parts of an old machine: three chimes for the sections, a score reel while Tilt is held, a relay for Launch, Exit and a table that opens, a starting machine for PLAY, and a chime after a game. When the plunger's ball lands, a chime means a favourite or a table that was played before, and the knocker one that nobody has played. Choosing a table with the flippers, the spinner or the trackball is silent, and so is everything while a game runs or while the cabinet shows other tables.

`src/app.gd` only reports what happened. `src/sound.gd` knows which sound that is and whether it may be heard. The files in `sounds` are computed by `python3 tools/sounds.py sounds`, not recorded. To change a sound or its level, change the script and run it again.

## Pictures

Prepared pictures are in `%APPDATA%\Inlane\pictures`. Inlane compares them with PinballX's Media folder at every start and prepares what is new. `Inlane.exe --headless -- --prepare` does the same without a window. A table that is started meanwhile does not wait for the work: the menu answers at once, each worker finishes the picture it is on, and the rest is prepared after the game. A picture wins over a video. If a table has only a video, ffmpeg takes a typical frame out of it. If a table has no artwork of its own, a picture of the same machine from another PinballX folder is used.

Inlane also checks alternate names in `data/corrections.json`, Visual Pinball's matching `.directb2s` files and the menu icons and backgrounds inside PSP disc images. If only the backglass is available, a crop of it appears on the wall. A table without any artwork is set in type: its year, name and maker on a dark colour that all tables of this maker share. Missing or empty cached pictures are rebuilt. The preparation report lists tables with no artwork and counts ratings by source.

Inlane keeps up to 256 small pictures and 12 large ones in memory and reads others again when they come into view. While a table runs, it gives back all of them except for the ones of this table.

Playfield and backglass pictures are of very different brightness. Inlane draws the dark ones brighter, as far as their brightest parts allow, and leaves the files as they are. Behind a logo without a playfield picture is a panel in the logo's main colour.

## Development

Run the tests in a disposable checkout with a separate user directory. Change `custom_user_dir_name` in its `project.godot` before import. Use absolute paths for a new library, its prepared pictures and an empty capture folder outside Git. `tests/fixture.py` needs Pillow. Add `--sparse` for just one illustrated machine, or `--arcade` for sixty video games. The sliding flash check needs NumPy and a directory for the sampled frames.

```sh
godot --headless --path . --import
python3 tests/fixture.py "$LIB"
godot --headless --path . -- --prepare --pinballx "$LIB" --pictures "$ART"
tests/headless.sh                                                  # all suites that need no screen, as on GitHub
godot --headless --path . -s tests/run.gd                          # tests
godot --headless --path . -s tests/input.gd                        # from a button to an action, without a screen or a device
godot --headless --path . -s tests/plunger.gd                      # pulls and shots, with simulated curves
godot --headless --path . -s tests/idle.gd                         # when other tables are shown
godot --headless --path . -s tests/settings.gd                     # the owner's settings
godot --headless --path . -s tests/sound.gd                        # what sounds when, and how loud
godot --headless --path . -s tests/notes.gd                        # the owner's notes
godot --path . -- --desktop --pinballx "$LIB" --pictures "$COPY"
INLANE_TEST_LOG="$OUT/runner.log" godot --path . -s tests/keys.gd -- --desktop --pinballx "$LIB" --pictures "$COPY" --runner "$PWD/tests/fake_runner.py"
godot --path . --fixed-fps 60 -s tests/flash.gd -- "$LIB" "$ART"
godot --path . --fixed-fps 60 -s tests/windows.gd -- "$LIB" "$ART" "$FRAMES"
python3 tests/flash_windows.py "$FRAMES"/*.rgb
godot --path . -s tests/rest.gd -- --desktop --pinballx "$LIB" --pictures "$COPY"
godot --path . -s tests/shots.gd -- "$LIB" "$ART" "$OUT" "launch id:fishtales-1992 shot:wall start shot:sheet details shot:reading"
tools/build.sh                                                     # Windows build
```

Use the generated library for public screenshots. Refresh `COPY` from `ART` before each full program test. Startup prunes cached pictures without matching source media. Run keys again with `--accessibility always` before `-s` and `--single` after `--desktop` for the playfield alone. Keep the fake runner for both passes, including the shutdown test.

Append `night` or `reduced` to the windows test for those modes. The shots script accepts `rotated`, `4k` or `desktop` after the action list. See the [verification notes](cabinet-index/evidence.md) for results and limits.

`tests/runner.sh` runs `tests/runner.ps1` on a cabinet that has an SSH server. It tests the runner on Windows with `tests/fake_game.cpp` in place of games, and it needs no screen. Only the tests of the Start button do: `runner.ps1 -Screen` runs them on the cabinet's desktop. The top of the script says how to give it the cabinet's address. Both native programs are built with mingw. The options are in `tools/build.sh` for the runner and in `tests/runner.sh` for the other one.

Every push to main and every pull request runs the headless suites, the picture preparation without a window, the Python and shell scripts and the Windows runner build on GitHub (`.github/workflows/checks.yml`). The tests that need a screen still run on a Mac.

A tag `vX.Y.Z` that equals `config/version` in `project.godot` runs the same checks on the tagged files and then publishes the Windows package as a release (`.github/workflows/release.yml`). It builds with `tools/build.sh` on Linux and checks the zip on a Windows runner. See the [README](../README.md) for what the zip holds.
