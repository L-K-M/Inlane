# Inlane

Inlane shows all the tables of a virtual pinball cabinet as a wall of real playfields and starts them. It reads the settings, lists, play history and artwork of an installed PinballX and never writes to them.

## At the cabinet

| Control | Key | What it does |
|---|---|---|
| Flippers | Left and right Shift | Previous and next table. Hold to run along the wall |
| Tilt left and right | Left Ctrl and Left Alt | Previous and next section, or the row of choices above and below on an open table |
| Start | 1 | Open the lit table, or take the lit choice. Start twice plays |
| Launch | Space | Next arrangement: My tables, A to Z, Decades, Makers, Surprise me |
| Trackball | Mouse | Move in all four directions |
| Exit | Q or Escape | End the game, close the table, or go to PinballX after a question |

The playfield screen may be portrait or landscape. On a landscape screen the top of the wall is at the left edge. Windows display settings stay as they are. The first other screen shows the backglass.

## How tables are put together

- Only lists and entries that are switched on in PinballX appear.
- The same machine in several programs is one table. Title, year and maker have to match. Bally, Midway and Williams count as one maker, and so do Data East, Sega and Stern. Zen Studios counts as the original maker for machines from before 2003.
- The program that runs a table is a detail on the backglass, never a group.
- Tiltburst is one entry in PinballX, but each of its tables is a table here. Inlane reads them from the folder of the installed game at every start and opens them with `--table`. A table's painting, `cabinet.png`, is its picture, and a part of it stands in for the backglass.
- A start shorter than two minutes in PinballX's history does not count as played.
- `data/corrections.json` replaces titles and makers that are wrong in the lists.
- Favourites from PinballX are favourites here. Changes made in Inlane are saved in Inlane's own file.

## Starting tables

Inlane takes the program, folders, parameters and the commands before and after a game from `PinballX.ini`, so a change there also counts here. A table that exists in several programs has one Play button for each, and the one played last is lit.

A table can ask for another program of the same folder with `<alternateexe>` in PinballX's list. The newest Visual Pinball tables need it: they only fit into the memory of `VPinballX64.exe`.

`InlaneRunner.exe` (`native/runner.cpp`) does the work next to Inlane:

- **One menu at a time.** PinballX closes its programs when Exit is pressed, so it cannot stay open under a menu that starts games. The runner closes PinballX when Inlane opens and opens it again when Inlane is left or crashes. If somebody starts PinballX (F10 on the cabinet), Inlane closes.
- **When Windows starts,** the Startup folder runs `Inlane.exe -- --startup`. Inlane then stays in front for three minutes instead of ten seconds, because other programs open their windows at the same time.
- **Exit button.** While a game runs, the runner watches Q. First the game may react by itself. Then its windows are asked to close. Only after that it is stopped. Visual Pinball gets 15 seconds after the request, because a large table saves for that long. Future Pinball gets 45 seconds, because its starter saves the scores. A program that ignores the request, such as AdvanceMAME, also gets the Escape key.
- **What stays behind** is closed: everything the game started, and the backglass helpers of Visual Pinball. Steam is left alone.
- **Pinball Arcade** cannot be told which table to open. The runner walks through its menu with key presses while Inlane's picture covers it: past the title, down to "Arcade", then the column and row from PinballX's list, and Start on the card of the table. That takes about a minute.
- **A turned screen.** Some games turn the playfield with a command before the start. Inlane's two windows follow, and again when the game has ended.

Visits of 45 seconds or more are kept in `%APPDATA%\Inlane\history.json` and added to PinballX's history.

## Pictures

Prepared pictures are in `%APPDATA%\Inlane\pictures`. Inlane compares them with PinballX's Media folder at every start and prepares what is new. `Inlane.exe --headless -- --prepare` does the same without a window. If a table has only a video, ffmpeg takes a typical frame out of it. If a table has no artwork of its own, a picture of the same machine from another PinballX folder is used.

## Development

```sh
godot --headless --path . -s tests/run.gd                          # tests
godot --path . -- --desktop --pinballx FOLDER --pictures FOLDER    # two windows
INLANE_TEST_LOG=/tmp/log godot --path . -s tests/keys.gd -- --desktop --pinballx FOLDER --pictures FOLDER --runner $PWD/tests/fake_runner.py
godot -s tests/shots.gd -- FOLDER PICTURES OUT "launch right start shot:name"
tools/build.sh                                                     # Windows build
```

`tests/runner.sh` runs `tests/runner.ps1` on the cabinet. It tests the runner on Windows with `tests/fake_game.cpp` in place of games. It needs no screen. Both native programs are built with mingw, see `tools/build.sh` for the options.

The typeface is Barlow Condensed, under the SIL Open Font License in `fonts/OFL.txt`. The Windows build includes ffmpeg under the LGPL, with its licence next to it.
