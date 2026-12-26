# Inlane

Inlane is a menu for virtual pinball cabinets. It shows all your tables as a wall of real playfields, and you choose and start them with the flipper buttons.

<p align="center">
  <img src="docs/wall.jpg" height="340" alt="The wall: rows of playfields from the 1990s with Fish Tales lit, above a painted apron that names the real buttons">
  <img src="docs/table.jpg" height="340" alt="Fish Tales opened, with one large PLAY and the name of the program it will start">
  <img src="docs/backglass.jpg" height="340" alt="The Fish Tales backglass, with the year 1992 on score reels, the maker, the play history and the IPDB rating below it">
</p>

- **One entry per machine.** If a table exists in Visual Pinball, Pinball Arcade and Pinball FX3, it is still one table with one PLAY. Tilt changes the program.
- **Find a table** by favourite, recent play, title, decade, maker or rating. Or shoot for one with the plunger: a short pull picks a favourite, a longer one a table you have played before, a full one a table nobody has tried yet.
- **Works with your PinballX setup.** Inlane reads PinballX's settings, lists, artwork and play history, and never changes them.
- **Starts and closes the games.** The Exit button always brings you back to the wall, even if a game hangs.

Press Launch until **Ratings** has the red plate to start with the highest-rated table. Tilt jumps between score ranges. Each rated table shows its score on the wall. The scores come from IPDB, which rates the original machine. Tables without a matching IPDB rating follow in their own section with their PinballX stars, and unrated tables come last.

## What you need

- A Windows cabinet with [PinballX](https://www.pinballx.com) set up in `C:\PinballX`. For another folder, start Inlane with `Inlane.exe -- --pinballx FOLDER`.
- A playfield screen, upright or turned. A second screen shows the backglass.

## Install

There is no download yet, so you build Inlane yourself on a Mac (Linux should work too, but nobody has tried it). You need [Godot 4.7](https://godotengine.org) with its export templates, and mingw-w64.

```sh
git clone https://github.com/L-K-M/Inlane.git
cd Inlane
tools/build.sh
```

Copy the folder `build/windows` to the cabinet and start `Inlane.exe`. The first start prepares the pictures, which takes a while with many tables.

To open Inlane with Windows, put a shortcut to `Inlane.exe -- --startup` in the Startup folder and take PinballX's shortcut out. Keep PinballX installed so you can switch to it from Inlane.

## Controls

| Control | Key | What it does |
|---|---|---|
| Flippers | Left and right Shift | Previous and next table. Hold to run along the wall |
| Tilt left and right | Left Ctrl and Left Alt | Previous and next section. Hold to go on. On an opened table: another program or version |
| Start | 1, or button 9 of a VirtuaPin controller | Open the table. Press twice to play. Also starts a game inside most tables |
| Launch | Space | Next way to sort. Hold it to pull like the plunger, and let go to shoot |
| Plunger | Axis 3 of a VirtuaPin controller | Pull and let go to shoot for a table. Ease it back to change your mind |
| Spinner | Mouse, sideways only | Previous and next table, row after row |
| Trackball | Mouse | Move in all directions |
| Exit | Q. Escape works too, but not during a game | End the game, go back, or open the exit menu |

To shut down the cabinet PC, press **Exit** on the wall. Use the flippers to select **Shut down PC** and press **Start**. The confirmation starts on **Cancel**. Press the right flipper and **Start** to shut down, or **Exit** to return to the wall.

Inlane clicks and chimes like an old machine, except from 22:00 to 8:00. **Turn sound off** is in the same menu. It does not change the sound of the tables.

## More

[How Inlane works](docs/how-it-works.md) explains how tables are put together, how games are started and closed, the settings, how to leave notes for players, and how to run the tests.

The [cabinet index plan](docs/cabinet-index/README.md) proposes changes to browsing and returning to a table after following a maker or decade. It includes [implementation steps and tests](docs/cabinet-index/implementation.md).

Inlane is in the public domain, see [LICENSE](LICENSE). The typefaces are Barlow Condensed and Big Shoulders, both under the SIL Open Font License ([Barlow](fonts/OFL.txt), [Big Shoulders](fonts/BigShoulders-OFL.txt)). The Windows build includes ffmpeg under the LGPL. The table artwork in the pictures belongs to its owners and is not part of Inlane.
