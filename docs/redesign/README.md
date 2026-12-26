# Inlane redesign

A plan to make Inlane look and behave like the machine it is built into. It is finished, and all twelve packages are in the program. Where it differs from the plan is [listed below](#what-differs-from-the-plan).

<p align="center">
  <img src="wall.jpg" height="420" alt="The wall before and after: the dark console becomes a light painted apron with red plates and arrows to the flipper buttons">
  <img src="backglass.jpg" height="420" alt="The backglass before and after: the artwork is larger, and the year is on four score reels below it">
</p>

| File | For |
|---|---|
| [design.md](design.md) | Why: analysis, design system, every screen and state, before and after |
| [work.md](work.md) | How: twelve packages with files, steps, tests and what counts as done |

The folder `reference/` with tested code for the packages is gone, because the code is in the program now. It is still in the history of this repository.

## Diagnosis

1. **A held flipper strobes the wall.** Up to 100 % of a 10° field of view flashes more than three times a second. The limit for photosensitive people is 25 %. This comes first, whatever happens to the rest.
2. **It could be any media centre.** Dark ground, white accent, outlined pills, dots between facts, a grid of boxes. Nothing says pinball, on a machine that is nothing else.
3. **It asks guests the wrong question.** An opened table offers up to four programs before it offers to play.
4. **The backglass is laid out like a product page.** It is the most visible screen in the room, and on average 22 % of its picture zone is empty.
5. **The control that everybody uses is the only one that is not explained.** The flippers are only mentioned in the exit menu.

## Direction

The lower part of the screen becomes the **apron** of a 1960s table: painted steel with printed instructions. **Print** says what something is and which real button does what. **Lamps** show what is happening. Black plate: a real button. Red plate: you are here. Amber: what Start will do.

On top of that come seven things that only a pinball machine would do. The most important one: **pull the real plunger, let go, and the ball picks a table.** A short pull picks a favourite, a full one a table nobody has tried.

What this costs: light enamel beside dark pictures is bright in a dark room. There is a separate night print for that, and the owner has to judge both on the cabinet. A dark interface with better typography would have been the safe choice, and it would still look like any launcher.

## Priorities

Impact is what a player notices. Effort is the size of the change, not a duration.

| Order | Change | Impact | Effort | Package |
|---|---|---|---|---|
| 1 | No strobing with flippers, Tilt and spinner | Very high, health | Small, patch ready | 2 |
| 2 | One PLAY instead of up to four boxes | High | Small, patch ready | 4 |
| 3 | Apron with plates, facts in order, flippers explained | High | Medium, patch ready | 1, 3 |
| 4 | Backglass with larger artwork, reels and bulbs | High | Medium, patch ready | 5 |
| 5 | Light that falls off across the wall, no grey over the pictures | Medium | Small, patch ready | 2 |
| 6 | Night print | High in the evening | Small, colours ready | 8 |
| 7 | GAME OVER, SHOOT AGAIN | Medium | Small, patch ready | 6 |
| 8 | The cabinet dresses up when nobody plays | High for the room | Medium, patch ready | 7 |
| 9 | Shoot for a table | High, the signature | Large, detection ready | 9 |
| 10 | Owner's notes | Medium, for a few tables very high | Small | 11 |
| 11 | Sounds | Medium | Small to medium, samples ready | 10 |
| 12 | Stars after IPDB scores, score alone on the tile | Small | Small, patch ready | 2 |

The order in work.md differs in places, because some packages need others first.

## What was tested before the work began

- The seven patches apply one after the other to `e212db9`. After each one the full test suite passes (400, 417, 417, 420, 420, 423 and 434 checks). After the last one the test with real key presses passes too, and the Windows build is complete.
- Nothing is drawn while nothing happens: on the wall, on an opened table, while the cabinet shows another table, and in the dark.
- Plunger detection: 111 checks with simulated curves. Idle timer: 14. Settings: 77.
- Flashing: today up to 100 % of the worst field, with the patches at most 4 %. This is our own check after WCAG 2.3.1 and not a certified analysis.
- Contrast: every pair of colours that carries meaning, by day and by night.
- Text: all titles, facts and makers of a library with about 550 tables.

## What differs from the plan

The numbers of checks are higher than in work.md, because each package brought some of its own.

- **Tests (packages 2 and 7).** `tests/flash.gd` and `tests/rest.gd` can run single parts, so several can run side by side. `tests/rest.gd` waits until all pictures have arrived instead of six seconds.
- **`App.settle()` (package 2)** also ends a fast run and a fade of the light. Without that, test pictures taken right after a button were dark.
- **Fast steps (package 2).** In the plan the whole wall dropped to 60 % and then 33 % of its brightness, under a solid sign. On the cabinet that hid the very pictures one was looking for. A wall that stood still and turned pages (0.4.3) was worse. Now the wall slides as planned, but only the bright parts of the pictures are toned down: to 16 % of full luminance at up to five tables a second, and to 10 % above that. The frame stays lit up to eight tables a second, and after a faster spin it comes back at five. Only above eight does the sign appear, and the pictures shine through it. It is darker than the frame, because its light would add to the pictures behind it and make them flash again. For the same reason 60 % opacity is calmer than 30 %. The wall reacts from the third quick step on and not from the fourth.
- **Rows without sliding (package 2).** The plan did not measure the trackball. Rolled quickly, it made most of the field flash, because every step moves a whole row. From the second quick row on the wall now goes to the next one at once, and so it does above 25 tables a second with the spinner.
- **A stricter flash test (package 2).** It always began at the first table, where many pictures are dark. In the middle of the wall the same light flashed several times as much. Now every run with quick steps is made at three places and the worst one counts, and the held flipper starts in the middle. There are also runs for the trackball, for an uneven hand, and on both sides of each limit. The highest value is 13 %, for the trackball at 6.7 rows a second.
- **Settings (package 8).** `each` in `[idle]` is at least five seconds, so that a wrong number cannot make the cabinet flash. With `sleep=0` it never goes dark.
- **Lamps out (package 8).** The plan only takes the light from the pictures. On the light apron the headings, scores and stars then stayed lit without a lamp behind them, so they go out as well. The backglass keeps the reels and the dark glass.
- **Window colour (package 8).** The colour behind everything and the start picture are the new background and no longer the old blue-black.
- **Light after a pull (package 9).** It waits 0.35 seconds before it comes back. In the plan it came back at once, and moving the plunger to and fro then flashed 39 % of the field, more than the limit. With the pause it is 0 %. `tests/flash.gd` measures the plunger and shots too.
- **A plunger that nobody has seen yet (package 9).** `Plunger.forget()` is new. A controller only reports changes, so after a start or a game the first pull would not have counted.
- **Change of mind (package 9).** Any button ends a pull, and Exit does only that.
- **No shot without a lit plate (package 9).** A pull that began behind an open table shows no plates, so letting go does nothing even if the table was closed meanwhile. A pull that begins while the ball flies counts from the landing on.
- **Sounds (package 10).** The app reports what happened and does not know the files. The text row of the exit menu says that the switch is not for the tables, and when it is quiet anyway. The Start that takes a table from the resting cabinet clicks like the one that opens a table. An Exit that only ends a pull is silent.
- **Notes (package 11).** The program is compared without capitals. A mistake in the file only costs the note it is in, and a table can have a note for each program. The card moves up with the apron when a message needs a second row. Its paper is darker than planned, like the apron.
- **Invented play data (package 12).** `invent_plays.py` moved to `tools/` instead of being deleted, because every new picture needs it.
- **Load (all releases).** On the cabinet the menu needs 0.3 % of one processor core and nothing of the graphics card at rest. With a held flipper it was 33 % and 15 %. With the shader and a turning spinner the graphics card still needs 15 %, and the processor between 14 and 43 % of a core.
- **Frame rate (all releases).** `--print-fps` counts the steps of the program, not the pictures. It says 145 on the cabinet at all times, also when nothing is drawn, because Godot pauses 6.9 ms after each step. It still shows stutter: the lowest value was 143, when a pull begins and every table is checked. For the rest the load of the processor and the graphics card says more.
- **Words and lines (package 9).** The hint on the apron starts with "A little" and not with "Pull a little", because whoever reads it is pulling already, or holds Launch. With fewer than three plates it says something else or nothing. The table has no frame while the ball flies. The five orders are spread wider, because "Surprise me" is gone.

## What the owner decided at the cabinet

| Question | Answer | Value |
|---|---|---|
| Is a held flipper calm? | Yes | unchanged |
| Does the dark wall also suit the spinner? | No, it hides the table one is looking for | see the next row |
| Is a still wall that turns pages better? | No, worse. Back to the sliding wall, with less darkening and a more transparent sign | `GLOOM`, `BRIGHTEST` and `FRAME` in `src/wall.gd` instead of `DARKEST`, see above |
| Is the sign of 0.5.0 right, at 30 % opacity? | No, too faint | `SIGN` is 0.6, and `SIGN_LIGHT` 0.75 |
| Is the light apron too bright? | Yes, all the time | `enamel` by day is `#b0ab9b` and not `#dcd8cb`, which is 59 % of the light. The other colours of the day are darker too, so that every contrast in `_contrast()` still passes. "Right now" |
| Can the lowest line be read? | Yes | unchanged |
| Can the maker's name be read across the room? | Yes | unchanged |
| When does the night print begin? | Earlier | `from=20` and not 22 |
| Is three minutes right before the cabinet dresses up? | Yes | unchanged |
| Does the plunger do what the plates say? | Yes, always | unchanged |
| Is the night print good in the evening? | Yes | unchanged |
| Are the sounds pleasant after ten minutes? | Yes | unchanged |

## What nobody has checked yet

- The stronger sign of 0.5.1 has not been judged on the cabinet yet.
- Notes for tables are tested with invented ones. No table on the cabinet has one so far.
- Type sizes assume eyes 72 cm above the glass.
- The bulbs' times and the original typefaces of the 1960s have no source. They are chosen by eye.

## Assumptions

They are listed with one line each in [design.md, step 0](design.md#0-inferences-one-line-each). The two that would change the most if they are wrong: that guests use the cabinet without an introduction, and that Start, Launch and Tilt are not directly beside the screen.

The table artwork in the pictures belongs to its owners and is not part of Inlane. The play counts and scores in them are invented.
