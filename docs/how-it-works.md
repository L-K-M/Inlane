# How Inlane works

For a short introduction see the [README](../README.md).

## Screens

The playfield screen may be portrait or landscape. On a landscape screen the top of the wall is at the left edge. Windows display settings stay as they are. The first other screen shows the backglass.

Pictures that rush past flash, which is unpleasant for everybody and dangerous for some. What flashes is the step from dark to bright. So when steps follow each other quickly, whichever control they come from, `src/calm.gdshader` tones down the bright parts of the pictures and leaves the dark ones as they are, and every table can still be recognised. Up to five tables a second that is mild. Above eight a second the frame dims as well, and the name of the section appears in large letters that the pictures shine through, until the steps slow down to five a second. A pause of half a second brings the light back.

Whole rows that slide past flash more than rows that are exchanged. When the trackball rolls quickly, and in the wildest spins of the spinner, the wall therefore goes from row to row without sliding. `tests/flash.gd` measures all of it, the quick steps at three places of the wall, because some are much brighter than others.

## How tables are put together

- Only lists and entries that are switched on in PinballX appear.
- The same machine in several programs is one table. Title, year and maker have to match. Bally, Midway and Williams count as one maker, and so do Data East, Sega and Stern. Zen Studios counts as the original maker for machines from before 2003.
- The program that runs a table is a detail on the opened table and below a wide backglass, never a group.
- Tiltburst is one entry in PinballX, but each of its tables is a table here. Inlane reads them from the folder of the installed game at every start and opens them with `--table`. A table's painting, `cabinet.png`, is its picture. Its backglass and its logo come from PinballX's `Media/Tiltburst` folder, under the name of the table. Without a backglass there, a part of the painting stands in for it.
- A start shorter than two minutes in PinballX's history does not count as played.
- `data/corrections.json` replaces titles and makers that are wrong in the lists.
- Favourites from PinballX are favourites here. Changes made in Inlane are saved in Inlane's own file.

## Ratings

The Ratings view starts at the top of the list. IPDB scores run from highest to lowest. Tables that only have PinballX stars follow in a section of their own, because one person's stars must not outrank a machine that hundreds of people rated. Unrated tables come last. Ties are in alphabetical order. Tilt jumps between ranges.

Inlane reads the [Internet Pinball Database](https://www.ipdb.org/) fun ratings in PinballX's `Databases/IPDB List.txt`. These describe the original machine. The title, year and maker must identify a single match. If there is no match, Inlane averages the one-to-five-star ratings of the enabled versions in PinballX and doubles the result to put it on the same ten-point scale. Empty, zero and negative ratings do not count. The section shows where a score on the wall comes from, and the row below the wall and the backglass name the source.

PinballX's list can have whole numbers only. For decimal scores, download the [Ipdb.Database snapshot](https://github.com/xantari/Ipdb.Database) and run `python3 tools/ipdb.py ipdbdatabase.json ipdb.txt`. Copy the resulting `ipdb.txt` to `%APPDATA%\Inlane` and restart Inlane. This optional file supplements the built-in list and can be replaced with a more recent conversion. Browsing works offline.

## Starting tables

Inlane takes the program, folders, parameters and the commands before and after a game from `PinballX.ini`, so a change there also counts here. A table that exists in several programs has one PLAY for the version played last, and Tilt changes the version. If no version can be started, the reason takes the place of PLAY, and "Back to the wall" is lit, so that pressing Start twice does no harm.

A table can ask for another program of the same folder with `<alternateexe>` in PinballX's list. The newest Visual Pinball tables need it: they only fit into the memory of `VPinballX64.exe`.

`InlaneRunner.exe` (`native/runner.cpp`) does the work next to Inlane:

- **One menu at a time.** PinballX closes its programs when Exit is pressed, so it cannot stay open under a menu that starts games. The runner closes PinballX when Inlane opens and opens it again when Inlane is left or crashes. If somebody starts PinballX (F10 on the cabinet), Inlane closes.
- **Shut down PC.** After confirmation, the runner asks Windows to shut down with `shutdown.exe /s /t 0`. Applications can still ask to save work. Windows closes Inlane and the runner skips opening PinballX. If Windows refuses the request or shutdown is cancelled, Inlane returns to the exit menu with **Stay here** selected.
- **When Windows starts,** the Startup folder runs `Inlane.exe -- --startup`. Inlane then stays in front for three minutes instead of ten seconds, because other programs open their windows at the same time.
- **Start on the plunger controller.** In some cabinets Start is wired to the VirtuaPin controller of the plunger (USB 1234:0111, button 9) and never becomes a key. Inlane reads it there, but only while its own window is in front. Worn contacts open for a moment while the button is held, so a press within 40 ms of the last change does not count. While a game runs, the runner presses the game's own key for Start instead: 1, or Enter in Pinball FX. Visual Pinball from version 9.2 on and Tiltburst read the controller themselves. The runner knows them by the word `VirtuaPin` in their program file and leaves them alone, because Start would count twice. `%APPDATA%\Inlane\logs\godot.log` names the controllers that were found.
- **Shoot for a table.** The plunger is the third axis of the same controller. Pull it and the apron shows what a shot can hit: a favourite, a table that was played before, or one that nobody has played. The further the pull, the further to the right. Let go and a ball flies to a table picked at random, which is then lit but not opened. Any press ends the flight early. Arcade games, tables that cannot be started and the last ten shots are left out as long as there are others, and a plate without tables is missing. A plunger that is eased back does nothing. A spring takes about 30 ms and then bounces, and that is how `src/plunger.gd` tells a shot from a hand. After a game or another program Inlane does not know where the plunger is, so it only counts a pull that starts near rest. Holding Launch does the same without a plunger: it starts to pull after half a second and is all the way back after one and a half.
- **Spinner and trackball.** Windows shows both as a mouse. A spinner moves only sideways, without the slightest movement up or down, and that is how Inlane tells them apart. The spinner goes on in the next row, the trackball stays in its row when it rolls sideways.
- **Exit button.** While a game runs, the runner watches Q. First the game may react by itself. Then its windows are asked to close. Only after that it is stopped. Visual Pinball gets 15 seconds after the request, because a large table saves for that long. Future Pinball gets 45 seconds before its windows are asked, because its starter closes the game and saves the scores by itself. A program that ignores the request, such as AdvanceMAME, also gets the Escape key.
- **What stays behind** is closed: everything the game started, and the backglass helpers of Visual Pinball. Steam is left alone.
- **Pinball Arcade** cannot be told which table to open. The runner walks through its menu with key presses while Inlane's picture covers it: past the title, down to "Arcade", then the column and row from PinballX's list, and Start on the card of the table. That takes about a minute.
- **A turned screen.** Some games turn the playfield with a command before the start. Inlane's two windows follow, and again after the game, even if the screen turns back a few seconds later.

After a visit of 45 seconds or more the backglass says GAME OVER, the table says how long the game took, and PLAY becomes SHOOT AGAIN. Loading does not count. Playing again, Exit and "More by" or "More from" end this. These visits are kept in `%APPDATA%\Inlane\history.json`, and the wall counts them together with PinballX's history. Inlane never writes into PinballX's own.

## When nobody plays

After three minutes without a touch the cabinet dresses up: both screens become another table, life-size, with the time on the score reels, and every 45 seconds the next one. Two tables that nobody has played yet come for each one that somebody has. Arcade games and tables that cannot be started are left out. Start opens the table that is shown. Every other control gives the wall back as it was and does nothing else. After 45 minutes everything goes dark except the time. A running game, a held flipper or another program in front counts as somebody being there.

## Settings

Only the sound has a switch, in the exit menu. The owner can write everything else into `%APPDATA%\Inlane\settings.cfg` by hand, and Inlane reads it when it starts. This is the whole file with the values that count without it:

```ini
[night]
from=20
to=8

[idle]
after=180
each=45
sleep=2700

[motion]
reduced=false

[sound]
on=true
quiet_from=22
quiet_to=8
```

- **night:** the hours in which the apron is printed light on dark, because light enamel would glare in a dark room. 0 to 24 is always, and the same hour twice is never.
- **idle:** seconds until the cabinet shows another table, between two tables (at least 5), and until everything goes dark. `after=0` switches all of it off, and with `sleep=0` it never goes dark.
- **motion:** `reduced=true` leaves out what moves. The wall, the bulbs and the reels jump to where they are going, and tables fade in. The wall still gets dark when tables rush past, because that protects.
- **sound:** the switch in the exit menu changes `on` and writes the file again. Your values stay, but comments get lost. Between `quiet_from` and `quiet_to` Inlane is silent. The same hour twice means never.

A value that is missing, has the wrong type, is negative or is no hour of the day counts as the one above.

## Notes

The owner can tell players something about a table. It appears as a card on the opened table, above the apron, and stays there while the table starts. Write `%APPDATA%\Inlane\notes.cfg` by hand:

```ini
[Jurassic Park]
text="Takes 40 seconds to load. Then press Start."
program="Pinball Arcade"
```

The heading is the title of the table. "The", capitals and punctuation do not matter. `program` is optional. With it, the note is only shown for that program, and a table can have several notes, one below the other, for different programs. There is room for about 150 letters, and what does not fit is cut. Inlane reads the file when it starts. If a note does not appear because of a mistake in it, `%APPDATA%\Inlane\logs\godot.log` says for which table.

## Sounds

Inlane sounds like the parts of an old machine: three chimes for the sections, a score reel while Tilt is held, a relay for Launch, Exit and a table that opens, a starting machine for PLAY, and a chime after a game. When the plunger's ball lands, a chime means a favourite or a table that was played before, and the knocker one that nobody has played. Choosing a table with the flippers, the spinner or the trackball is silent, and so is everything while a game runs or while the cabinet shows other tables.

`src/app.gd` only reports what happened. `src/sound.gd` knows which sound that is and whether it may be heard. The files in `sounds` are computed by `python3 tools/sounds.py sounds`, not recorded. To change a sound or its level, change the script and run it again.

## Pictures

Prepared pictures are in `%APPDATA%\Inlane\pictures`. Inlane compares them with PinballX's Media folder at every start and prepares what is new. `Inlane.exe --headless -- --prepare` does the same without a window. A picture wins over a video. If a table has only a video, ffmpeg takes a typical frame out of it. If a table has no artwork of its own, a picture of the same machine from another PinballX folder is used.

Inlane also checks alternate names in `data/corrections.json`, Visual Pinball's matching `.directb2s` files and the menu icons and backgrounds inside PSP disc images. If only the backglass is available, a crop of it appears on the wall. Missing or empty cached pictures are rebuilt. The preparation report lists tables with no artwork and counts ratings by source.

Playfield and backglass pictures are of very different brightness. Inlane draws the dark ones brighter, as far as their brightest parts allow, and leaves the files as they are. Behind a logo without a playfield picture is a panel in the logo's main colour.

## Development

```sh
godot --headless --path . -s tests/run.gd                          # tests
godot --headless --path . -s tests/plunger.gd                      # pulls and shots, with simulated curves
godot --headless --path . -s tests/idle.gd                         # when other tables are shown
godot --headless --path . -s tests/settings.gd                     # the owner's settings
godot --headless --path . -s tests/sound.gd                        # what sounds when, and how loud
godot --headless --path . -s tests/notes.gd                        # the owner's notes
godot --path . -- --desktop --pinballx FOLDER --pictures FOLDER    # two windows
INLANE_TEST_LOG=/tmp/log godot --path . -s tests/keys.gd -- --desktop --pinballx FOLDER --pictures FOLDER --runner $PWD/tests/fake_runner.py
godot --path . --fixed-fps 60 -s tests/flash.gd -- FOLDER PICTURES # how much of the wall flashes
godot --path . -s tests/rest.gd -- --desktop --pinballx FOLDER --pictures FOLDER   # nothing is drawn at rest
godot -s tests/shots.gd -- FOLDER PICTURES OUT "launch right start shot:name"
tools/build.sh                                                     # Windows build
```

Before you make pictures for the documentation, run `python3 tools/invent_plays.py COPY_OF_PINBALLX` on a copy of the PinballX folder. It replaces the real play history with an invented one.

Give `tests/keys.gd` and `tests/rest.gd` a copy of the prepared pictures. They run the whole program, which removes the pictures of every table that has no artwork in PinballX's Media folder.

`tests/runner.sh` runs `tests/runner.ps1` on a cabinet that has an SSH server. It tests the runner on Windows with `tests/fake_game.cpp` in place of games, and it needs no screen. Only the tests of the Start button do: `runner.ps1 -Screen` runs them on the cabinet's desktop. The top of the script says how to give it the cabinet's address. Both native programs are built with mingw. The options are in `tools/build.sh` for the runner and in `tests/runner.sh` for the other one.
