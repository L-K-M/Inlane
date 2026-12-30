# Inlane

Inlane is a menu for virtual pinball cabinets. It shows all your tables as a wall of real playfields, and you choose and start them with the flipper buttons.

<p align="center">
  <img src="docs/wall.jpg" height="340" alt="Fish Tales lit on the wall. A to Z is underlined. The red plate reads F, 16 of 16, between E and G.">
  <img src="docs/table.jpg" height="340" alt="Fish Tales open with PLAY in Pinball FX3 selected. Flippers choose an action and Launch opens Details.">
  <img src="docs/backglass.jpg" height="340" alt="Fish Tales on the backglass with the year 1992 on reels, Williams, play history and a 4.0 PinballX rating.">
</p>

- **One entry per machine.** If a table exists in Visual Pinball, Pinball Arcade and Pinball FX3, it is still one table with one PLAY. Tilt changes the program.
- **Find a table** by favourite, recent play, title, decade, maker or rating. Or pull the plunger to pick one from the lit group. Release to land on the table.
- **Video games have a wall of their own.** With games from MAME, Launch also goes to **Arcade**. Pull the plunger there to pick a game.
- **Jump to arcade games** with one left Tilt from the first section of **My tables**. This shortcut appears on mixed cabinets. The games also keep their usual places in favourites and play history.
- **Follow a maker or decade.** Open a table and choose **Next by** or **Next from** to visit another machine. Press Exit on the wall to return to the exact place you started.
- **Keep your PinballX setup.** Inlane reads the settings, lists, artwork and play history. It saves your changes separately.

Choose with the flippers. **Press Start once to open a table and again to play.** Q ends the game and brings back the open table. Press Exit to close it.

The red plate shows your place in the current section. Tilt jumps to the section on either side. The underline shows how the wall is sorted. Tap Launch until **Ratings** is underlined to start at the highest score. IPDB ratings come first, followed by tables rated only in PinballX, then unrated tables.

## What you need

- A Windows cabinet with [PinballX](https://www.pinballx.com) set up in `C:\PinballX`. For another folder, start Inlane with `Inlane.exe -- --pinballx FOLDER`. If Inlane finds no tables, it says where it looked, and **Start** reads the lists again.
- A playfield screen, upright or turned. A second screen shows the backglass.

## Install

Every tag `vX.Y.Z` that matches `config/version` in `project.godot` publishes a release with `Inlane-vX.Y.Z-windows-x64.zip` and a `SHA256SUMS.txt` beside it on the [releases page](https://github.com/L-K-M/Inlane/releases). Unpack the zip, copy the folder `Inlane` to the cabinet and start `Inlane.exe`. The first start prepares the pictures, which takes a while with many tables.

The zip holds `Inlane.exe`, `Inlane.pck`, `InlaneRunner.exe`, `ffmpeg` with its licence, the font licences and `LICENSE`. It holds no games, no cabinet artwork and nothing of your PinballX setup, because those stay on the cabinet and Inlane reads them there.

Until the first tag, or to build a branch, you build Inlane yourself on a Mac (Linux should work too, but nobody has tried it). You need [Godot 4.7](https://godotengine.org) with its export templates, and mingw-w64.

```sh
git clone https://github.com/L-K-M/Inlane.git
cd Inlane
tools/build.sh
```

Copy the folder `build/windows` to the cabinet and start `Inlane.exe`.

## Releases

`.github/workflows/release.yml` publishes a release when a tag `v*` is pushed. The tag has to be `v` plus `config/version` in `project.godot`, which is the only place the version is written. A tag that says something else stops the workflow before anything is built.

The workflow runs the checks of `.github/workflows/checks.yml` on the tagged files, builds the Windows package with `tools/build.sh`, checks the zip on a Windows runner and publishes it with its SHA-256 sums only when all of that passed. It uses no secrets and signs nothing, as `export_presets.cfg` does not sign the build either.

To retry, run **Release packages** and select the existing tag. A manual branch run checks the build without publishing. Existing releases are never overwritten.

To open Inlane with Windows, put a shortcut to `Inlane.exe -- --startup` in the Startup folder and take PinballX's shortcut out. Keep PinballX installed so you can switch to it from Inlane.

## Controls

| Control | Key | What it does |
|---|---|---|
| Flippers | Left and right Shift | Previous and next table. Hold to run along the wall |
| Tilt left and right | Left Ctrl and Left Alt | Previous and next section. Hold to go on. Change program or version on an open table |
| Start | 1, keypad 1, Enter or button 9 of a VirtuaPin controller | Open a table, then select the lit action. 1 also starts a game inside most tables |
| Launch | Space | Tap to change the order on the wall, or to read Details on an open table. Hold on the wall to pull like the plunger |
| Plunger | Axis 3 of a VirtuaPin controller | Pull and let go to shoot for a table. Ease it back to change your mind |
| Spinner | Mouse, sideways only | Previous and next table, row after row |
| Trackball | Mouse | Move in all directions |
| Exit | Q. Escape works too, but not during a game | End the game, go back or open Cabinet |
| Keyboard navigation | Arrows, Tab and Backspace | Move by position, step forward or step back. Flippers or up/down turn pages in Details |
| Keyboard search | Letters on the wall | Jump to the first matching title. Q remains Exit |

Press **Exit** on the wall to open **Cabinet**. If the wall offers to take you back to an earlier selection, Exit takes you there first. While Cabinet is open, the backglass shows the **bookkeeping**: how many games were played, for how long, how many of the tables somebody has tried and which five were played longest.

- **Display** is three right flipper taps from **Stay here**. Press Start to open it. Choose 100% or 200% text, reduce motion or turn off the idle show. These controls and Details work with just the playfield.
- **Shut down PC** is now four right taps from **Stay here**. Press Start to open the confirmation on **Cancel**. Start or Exit returns to the wall. To turn off the PC, move right once from Cancel and press Start again.

Inlane clicks and chimes like an old machine, except from 22:00 to 8:00. **Turn sound off** is in the same menu. It does not change the sound of the tables.

## More

[How Inlane works](docs/how-it-works.md) explains how tables are put together, how games are started and closed, the settings, how to leave notes for players, and how to run the tests.

See the [cabinet index design](docs/cabinet-index/README.md) and [before and after pictures and test results](docs/cabinet-index/evidence.md).

Inlane is in the public domain, see [LICENSE](LICENSE). The typefaces are Barlow Condensed and Big Shoulders, both under the SIL Open Font License ([Barlow](fonts/OFL.txt), [Big Shoulders](fonts/BigShoulders-OFL.txt)). The Windows build includes ffmpeg under the LGPL. The screenshots use generated test patterns and invented play records. Inlane uses your own cabinet artwork.
