# Inlane · Future work

Inlane runs on a Windows pinball cabinet. A player should be able to walk up with a title
in mind, light that machine in seconds, tell which version Start will play and find the
way back without a keyboard. Start by timing [launch during picture
preparation](#measure-launch-priority-with-cold-videos), [the first plunger
pull](#keep-the-first-plunger-pull-responsive) and [process ownership](#verify-process-ownership-before-cleaning-up-a-late-launch).
For a navigation project, compare [a flipper prefix chooser](#find-a-title-with-a-few-flipper-taps)
with the existing spinner and Tilt route.

This document consolidates the current backlog. It preserves the earlier review records,
removes duplicate entries, and records submitted changes without claiming they are merged.
Check current `main` and the linked PR before taking an item.

## Submitted changes

These items are implemented in open pull requests at the time of this review. Verify their
current state before treating them as available on `main`.

| PR | Change | Main files |
|---|---|---|
| #1 | Bounded string-width cache and binary-search text fitting | `src/look.gd` |
| #2 | Incremental visible-cell tracking and a defensive wall-index guard | `src/wall.gd` |
| #3 | Skip dim updates when no dim animation is active | `src/app.gd` |
| #5 | Preserve prepared artwork and its index when the media root is unavailable | `src/media.gd`, `src/prepare.gd` |
| #6 | Show a paper-card marker on tables with owner notes | `src/game.gd`, `src/notes.gd`, `src/main.gd`, `src/wall.gd` |
| #8 | Recover when a direct game launch stays alive without opening a window | `native/runner.cpp`, `tests/runner.ps1` |
| #11 | Make Display choices name the state Start will apply | `src/leave.gd` |
| #13 | Rebalance 200% mode into portrait artwork beside a large title, with a separate missing-art state | `src/large.gd` |
| #16 | Filter discarded duplicate-video stand-ins in one pass | `src/media.gd` |
| #17 | Group Details into Identity, Rating, Play history, Availability, Program, Owner's note and Scores | `src/details.gd`, `src/access.gd` |
| #18 | Validate history, favourites, picture indexes and PinballX clock values before applying them | `src/history.gd`, `src/store.gd`, `src/prepare.gd`, `src/library.gd` |
| #19 | Jump to title prefixes with letter keys in A to Z; Q remains Exit | `src/main.gd`, `src/console.gd`, `src/large.gd` |
| #20 | Cancel a pending idle table when a plunger pull or held Launch begins | `src/app.gd`, `src/main.gd` |
| #21 | Show the authored broken-add-on reason instead of a generic refusal | `src/main.gd` |
| #22 | Use night-print colours on the owner's note card | `src/look.gd`, `src/sheet.gd` |
| #23 | Windows exe with its own icon, product name and version resource, plus a lit-table icon | `export_presets.cfg`, `icon.svg` |
| #24 | Stop preparing pictures without blocking a game launch; resume once after retirement | `src/prepare.gd`, `src/main.gd` |
| #25 | Find media named by the cleaned table title | `src/media.gd` |
| #26 | Letter/prefix title jump with a FIND hint on any wall order | `src/app.gd`, `src/main.gd`, `src/console.gd`, `src/large.gd` |
| #27 | Redraw the app icon in the painted-apron palette | `icon.svg` |
| #28 | Keep video games apart from pinball tables of the same name and year; keep titles without Latin letters apart | `src/library.gd`, `src/titles.gd`, `src/media.gd` |
| #29 | Read play dates with dots, dashes and the year first; reject impossible dates and times | `src/library.gd` |
| #30 | Start during the fade into the idle show no longer starts the table that is leaving; unplayable tables are skipped at show time | `src/app.gd`, `src/sheet.gd` |
| #31 | Details, Cabinet and Display close by themselves when nobody is there, so the idle show and the dark screen still come | `src/app.gd` |
| #32 | Pin an ffmpeg build that upstream keeps for two years; fail the build when a script is broken or nothing was exported | `tools/build.sh` |
| #33 | Run the headless suites and compile the runner on every pull request; flash tests fail without tables | `.github/workflows/checks.yml`, `tests/headless.sh` |
| #34 | Group before sorting: Ratings 42 → 4 ms, Decades 20 → 4 ms and related tables 32 → 15 ms with 5,000 entries | `src/views.gd` |
| #35 | Details as the machine's backglass over the apron and rows of label and value, with the time played | `src/details.gd`, `src/access.gd` |
| #36 | Start a table at once while pictures are being prepared (6.2 s → 0 with a slow decoder) | `src/prepare.gd`, `src/main.gd` |
| #37 | Headless suites, `--prepare`, script checks and the mingw runner build on every push and pull request | `.github/workflows/ci.yml`, `.gitignore` |
| #38 | Keep at most 600 small pictures and let them go while a table runs (268 → 57 MB of textures) | `src/art.gd`, `src/app.gd`, `src/main.gd` |
| #39 | A sixth order, Arcade, if there are video games; the plunger picks one there | `src/views.gd`, `src/console.gd`, `src/app.gd` |
| #40 | Align START Open with the right margin | `src/console.gd` |
| #41 | Non-blocking `Prepare.halt()` and `halted()`; preparation restarts from `_process` once no game runs | `src/prepare.gd`, `src/main.gd` |
| #42 | Turn Details into a score card that comes up from the apron: high scores with places, labelled facts, time played | `src/details.gd`, `src/sheet.gd`, `src/game.gd` |
| #43 | The empty-library screen names the folder checked, prints `EXIT` on its plate and may go dark | `src/app.gd`, `src/main.gd` |
| #44 | Show the bookkeeping on the backglass while Cabinet is open: games, time, tables tried, the five played longest | `src/books.gd`, `src/glass.gd` |
| #45 | Remember per table and version whether it can start; forget it after a game or a lost runner | `src/app.gd`, `src/main.gd` |
| #46 | An ARCADE plate in the corner of videogame tiles | `src/wall.gd` |
| #47 | Set tables without artwork in type, one dark colour per maker | `src/wall.gd`, `src/art.gd` |
| #48 | Holding both Tilt buttons for a second tilts the machine | `src/app.gd`, `src/glass.gd`, `src/console.gd` |
| #49 | Tiltburst's folder read once per list; unused `Game.facts()` removed | `src/library.gd`, `src/game.gd` |
| #51 | Count real play before a difficult shutdown: the clock stops when play first ends, and a stuck close no longer erases the visit | `native/runner.cpp`, `src/app.gd` |
| #52 | Keep a corrupt arcade grid from freezing launch planning | `src/launch.gd` |
| #53 | Keep trailing launch flags from crashing startup | `src/main.gd` |
| #54 | Let keypad Enter start like the other Start keys | `src/main.gd` |
| #55 | Say how to cancel an empty plunger pull | `src/console.gd`, `src/large.gd` |
| #56 | Keep UNC program paths absolute in launch plans | `src/launch.gd` |
| #57 | Remember the last view and table across restarts | `src/app.gd`, `src/resume.gd`, `src/main.gd` |
| #58 | Show when a menu choice cannot be used | `src/leave.gd`, `src/large.gd`, `src/look.gd` |
| #59 | Give unknown years a deliberate reel state | `src/glass.gd` |

Several pull requests cover the same ground. Merge one per topic, or combine them by hand, and
close the rest:

- **Picture preparation at launch:** #24, #36, #41.
- **The Details page:** #15, #17, #35, #42. #17 groups the text into sections, #35 puts the
  backglass above rows of label and value, #42 draws a score card that comes up from the apron and
  leaves the playfield in sight above it.
- **The app icon:** #23, #27.
- **Continuous integration:** #33, #37.
- **Video games on the wall:** #14 and #39 are two ways to reach them, #46 marks them. #28 is
  independent: it keeps a video game from disappearing behind a table of its name.
- **Dates from PinballX:** #18 and #29. #29 also covers impossible dates.
- **The same lines, other topics:** #2 and #47 (tiles), #25 and #28 (`src/media.gd`), #36 and #45
  (starting a table).

#28–#34, #36, #38–#40, #42, #44, #47 and #48 were tested together: they merge into each other
without a conflict, and the combined tree passes every suite.

PR #19 (A to Z) and PR #26 (any order, with a FIND hint) both cover keyboard prefix jumping;
pick one when merging. An optional explicit search mode for titles beginning with Q remains
under [keyboard search](#finish-keyboard-search-for-reserved-keys).

## Highest-priority next work

1. Measure launch priority with cold videos and confirm a single resume (PR #24, or #36 or #41).
2. Keep the first plunger pull responsive on a large or slow library.
3. Track descendants for elevated or otherwise untracked game launches.
4. Verify process ownership before cleaning up a late launch.
5. Define safe identity for title collisions before changing persistent IDs.
6. Refresh artwork that is already on display when its source changes.
7. Merge one continuous integration workflow (#33 or #37), so that every later change is checked.

## Launch and browsing latency

### Measure launch priority with cold videos

PR #24 moves picture preparation off the launch path: `Prepare.stop_soon()` lets workers
finish their current job and retire, and planning waits for them without blocking the UI. PR #36
does the same with `Prepare.pause()` and takes the wait into `_process`.
Record input-to-runner time and frame gaps on the cabinet with cold MP4s, a warm cache and an
artificially slow decoder. Confirm the next plan starts exactly once after a short game and
after exiting Inlane midway through a job, and that a restart recovers all completed
pictures. Accept when Start never waits for the slowest decode and a failed launch right
after stopping preparation still leaves the menu responsive.
PR #41 reaches the same goal with `Prepare.halt()` and `halted()`: `_play()` only sets the
flag, `_process()` joins the workers over the following frames, and preparation restarts from
there once no game runs. Measure whichever is merged.

Leaving Inlane is the other half: `Prepare.stop()` in `src/prepare.gd` waits for every worker,
so Exit to PinballX can hang on a slow ffmpeg. Give the film tool a time limit or end its
process, and remove its temporary frames.

### Save the picture index away from the main thread

Low impact, small effort. `Prepare` writes the complete `index.json` every four seconds
(`SAVE_EVERY`) on the main thread while pictures are prepared. With thousands of entries on a
slow disk that is a regular hitch during the very first visit. Serialise a snapshot on a worker,
keep the safe replacement of the old file, and never let two writers overlap. Measure the
longest frame with 5,000 entries before and after.

### Keep the first plunger pull responsive

`App.pools` and `_line_up` call `_can_be_suggested` across the catalogue. `Main._refusal`
constructs launch commands and can probe disk for every VPX file. Seven headless calls to
`App.pools` on an M4 Max with Godot 4.7.2 gave these medians for synthetic unplayed machines,
each with one version. The timing excludes rendering, input handling and Windows storage.

| Catalogue | 416 machines | 5,000 machines |
|---|---:|---:|
| FX3 with a configured executable | 1.66 ms | 20.10 ms |
| Visual Pinball with missing files | 2.95 ms | 36.88 ms |

The idle line-up (`App._line_up`) makes the same scan. A sleeping hard disk or a network share
costs far more than these figures, because every Visual Pinball file is looked up. One way out
is to keep the answers that the planning thread already has for each version.

Measure pull-to-highlight latency on a mixed cabinet and a slow volume. If it misses a
frame, build availability incrementally from immutable inputs, refresh after failed starts
and catalogue changes, and recheck on Play. Compare against a full scan for unavailable
versions, favourites, repeat avoidance, an empty pool and recently restored files. Never
put an invalid pick on the plate merely to meet a deadline.
PR #45 removes the repeated work: the answer is kept per table and version, and forgotten
after every game, when the runner is lost, or when the `ask` callable changes. On an M4 Max,
`App.pools` went from 1.53 ms to 0.53 ms for 416 one-version machines; the rest is building
the pools. If it merges, what remains is the measurement on a slow volume and, for 5,000
machines, building the pools without walking the whole catalogue on each pull.

### Refresh art already on display

`Main._process` forgets missing files after preparation, but an existing texture in
`Art._ready_ones` can outlive replacement or removal of its source. Return affected file IDs
and kinds from planning and preparation. Invalidate derived crops, logo shadows and exposure
with their parents. Discard obsolete in-flight results and redraw only dependent surfaces.
Test replacing a warm tile, deleting a backglass with no jobs left, and finishing an old
read after a new one. The stationary selection should update without a restart and go quiet
again. During preparation each percentage point also forgets every missing file and redraws
the wall, the sheet and the glass; make that refresh per completed output, throttled, or
restricted to the affected surfaces.

### Bound the small-art texture cache

On `main`, tile, mark and detail textures stay in `Art._ready_ones` forever: one trip along 416
tables without logos leaves 206 MB. PR #38 keeps the 600 most recent small pictures and drops
nearly everything while a table runs. What is left after it: a limit in bytes instead of a
count (logos and their shadows weigh more than tiles, and tiles for 4K would weigh four times as
much), and cache statistics for an owner diagnostics page. Accept when a 5,000-table synthetic
library remains correct under a stated memory budget and rapid reversal does not thrash the
visible set. While there, avoid reordering work: `Art._ask` erases and re-appends a queued
name on every repeated request, a linear scan per visible tile that is quadratic in the queue
during a large first run.

### Prepare tiles for the screen they are shown on

Medium impact, medium effort. `Pictures.TILE` is 288 × 432, but a tile is drawn at up to
547 × 820 on a 3840 × 2160 playfield, so the wall is soft on the cabinets with the best
screens. Choose the size from the height of the playfield window, store it in the recipe of
`src/prepare.gd` and prepare again when it changes. Depends on a limit in bytes for small
textures, see above. Compare sharpness, first-run time, disk space and memory at 1080p and 4K.

### Look at pictures without copying them at full size

Low impact, trivial. `Prepare` calls `Pictures.is_blank(_flat(image))`, which flattens and
duplicates the full-size picture only to shrink it to 48 × 48. With several workers and 4K
sources that is a spike of hundreds of megabytes. Shrink first, then flatten. The answers for
transparent logos and for the few dots of arcade screens must not change.

### Measure backglass layout work during warm-up

Medium impact, medium effort. In `src/glass.gd`, profile `_draw_panel` and `_draw_strip`
during bulb warm-up and reel movement. Even with the width cache from PR #1, fitting,
clipping and wrapping the title, maker, history, scores and programs can repeat each frame.
Cache the final sizes, lines and positions for the displayed game. Invalidate on changed
history, a late picture that changes the available area, or a changed fact. Compare wide,
portrait and absent art during a rapid reversal. The old picture must never acquire the new
year.

### Reuse apron measurements where players actually revisit them

Low impact. Count calls and hits in `src/console.gd` with the width cache enabled before
adding storage. Measure a sustained run, a reversal and a return from a sheet separately.

- **Section plate, small effort.** `_index()` rebuilds a dictionary with roughly six
  widths, clipping and two fits. Test reusing stable neighbour geometry for section, count
  and a section-list revision or names hash. As place changes on most steps, prefer stable
  pieces if full-result hits are rare. Try four-digit counts, one section and a renamed maker.
- **Titles, trivial effort.** `show_table()` can reuse `Look.title` by ID, title, favourite
  state and available width. Keep the scanning face distinct. Compare before and after
  toggling the star on the longest title.
- **Plate styles, small effort.** `Look.plate()` builds a new `StyleBoxFlat` on every draw.
  Cache a small bounded set by colour, radius, border width and border colour; compare held
  flipper and fast spinner CPU.
- **Unillustrated tiles, small effort.** `Wall._draw_title()` shapes a new `TextParagraph`
  for each visible tile without a logo on every scroll frame. Cache the paragraph or its
  wrapped rows by title and size so libraries with many missing pictures scroll as cheaply
  as illustrated ones. PR #47 adds the year, the maker and a frame to these tiles, so measure
  with it.

### Reduce polling only where profiling warrants it

Low impact. In `src/art.gd`, at most eight worker tasks need completion checks each frame.
Compare a completion signal or less frequent polling with that baseline. Keep texture
creation on the main thread, preserve the upload limit and avoid delaying the first visible
tile.

In `src/main.gd`, `_read_clock()` reads the system clock per frame before checking the
minute. A one-second timer is a trivial alternative. Refresh immediately at startup and on
resume. Check the night transition, idle clock and a system clock change, including across
midnight. Require the same quiet rest samples and unchanged sound schedules. Compare the hour
as well as the minute so a DST shift or manual jump that keeps the same minute still switches
the night print.

In `src/glass.gd`, `_roll()` calls `_digits()` (a new `PackedInt32Array`) every frame even
when neither year nor clock changed. Cache the last digits and recompute only on a change.

In `src/access.gd`, `_process()` evaluates `_layer()` every frame while `_dirty` is false.
Gate the layer check with the same invalidation signals or a state version.

## Catalogue and launcher correctness

### Track descendants of elevated game launches

High impact. In `native/runner.cpp`, the `ShellExecuteExW` elevation fallback returns a
process handle but no job object. `Started::members()` then reports only that process, and
the same risk exists if `AssignProcessToJobObject` fails. A launcher that starts the real
game and exits can make Inlane conclude that the game ended while the child is still
running. Capture the process tree for untracked launches, or require a `waitforprocess`
name for elevated launchers. Never report a clean end while untracked descendants remain.
Test with a stand-in launcher that exits after spawning a long-lived child; Exit must close
the child and Inlane must not return early.
`JOB_OBJECT_LIMIT_KILL_ON_JOB_CLOSE` is not a free safety net here: a kept program can sit
inside the job (a direct `steam.exe` launch is assigned to it), and closing the job handle at
a normal exit would kill it although `KEPT` says never. Any kill-on-close design first has to
keep system and launcher processes out of the job.

### Verify process ownership before cleaning up a late launch

In `native/runner.cpp`, by-name detection and `stop_late` can include a pre-existing process
or one manually opened within the next two minutes. Build an isolated Windows test with two
instances of `tests/fake_game.cpp` sharing a basename. Decide how to recognize Steam handing
off to an existing instance. Track launch-time ownership and fail safely on ambiguity.
Verify Q, failed launch, retry and a delayed child, with the unrelated instance left running.
Keep real games and other people's processes out of the test.

### Identify title collisions before changing persistent IDs

PR #28 separates video games from tables and gives titles that used to have an empty key
(Japanese names, `A`, `The`, `&`) a key of their own, without changing any other id. Three cases
remain. `Library._add` uses a missing maker as a wildcard, so an unnamed record can join two
real makers, depending on the order of the lists. `Titles.key` also strips standalone articles
in the middle of a title. And the first of two machines with one name and year gets the short
id, so adding a system later can hand an id, with its favourite and pictures, to the other
machine. Try two real makers preceded by an unnamed record, and a video game that is joined by a
table of its name. Inspect membership, scores, notes, favourites and picture IDs with the input
order reversed. Define a migration for existing favourite keys before changing grouping.
Preserve intentional Bally/Midway/Williams matches and avoid silently copying a favourite to two
machines.

### Keep damaged local data recoverable

PR #18 validates current files, but the profile still has no user-facing recovery view. Add
an owner diagnostics page that lists malformed history, favourites, notes and picture
indexes, explains which file was preserved, and offers safe retry or open-folder actions.
Never delete a damaged file automatically or expose private paths in public captures.

### Do not read a year-only parenthetical as maker and year

`Titles.read` matches `"Blade Runner (2049)"` with an empty maker and year 2049, stripping the
parenthetical from the title. Require a maker group with at least one letter before treating
a parenthetical as `(maker year)`, and add tests for year-only parentheses and titles such as
"Blind Date (1985)" with and without a listed year.

### Match maker corrections case-insensitively

`data/corrections.json` maps `"BALLY"` to `"Bally"`, but `Titles.fix_maker` compares exact
case. A list entry written `"Bally"` misses the correction. Lower-case the lookup keys or
try a case-insensitive match, and test upper, lower and mixed case makers.

### Stop waiting after Windows has given up shutting down

Low impact, small effort, needs the cabinet. In `native/runner.cpp`, `shut_down()` keeps
polling for ten seconds after `shutdown.exe` has exited with 0, so Inlane shows "Shutting down
PC" for the rest of that time even when another program blocked the shutdown and the player
cancelled after two seconds. Detect the end of the session or a blocked request sooner, or
shorten the wait, and keep the refusal path (`shutdown failed`) intact.

### Keep a Launch press from moving a pulled plunger

Low impact, trivial. `Main._hold_launch()` writes Launch's own ramp into `app.pull()` while the
real plunger may still be pulled, so the plates jump if both are used at once, and the shot goes
where Launch was and not where the plunger is. Ignore a Launch hold while the plunger reports a pull, as a plunger pull is ignored behind an open table.

### Retry transient picture read failures

`Prepare.plan` skips an entry when its source stamp matches, even if the last read failed
(antivirus or sync lock, temporarily missing drive). Only `write_error` clears the stamp.
Decide whether a `failed` entry should be retried on the next start (or after a delay) while
keeping deliberately damaged sources from slowing every launch; update the test that expects
a damaged picture to stay failed.

### Try sanitised media file names

`Media._find_own` removes only `:` from the description candidate. PinballX/Wikipedia titles
can contain `?`, `*`, `"`, `<`, `>`, `|`, which Windows file names cannot. Try a sanitised
variant (invalid characters replaced consistently) alongside the cleaned title, without
changing the existing match order.

### Guard an empty backglass selection

`Glass.show_table(null)` returns early when `_next` is already null, leaving an old `_game`
on screen if the app ever emits `lit(null)` with no pending table. Guard the early return
with a non-null check; library reload paths should clear the glass explicitly.

### Clean ffmpeg temp frames after a crash

`Prepare._frame` and `_busiest_frame` leave `frame%d.png` and `look%d-*.jpg` behind if the
process ends mid-job. Remove those known temporary names at the start of `plan()` and never
touch other files in the picture folder.

### Close the hole in safe writes

High impact when it happens, small effort, needs care on Windows. `History.write_safely`
writes a `.new` file and renames it over the original with `DirAccess.rename_absolute`. On
Windows that rename is a remove followed by a rename, so a power cut in between loses both
files — and `history.json` and `favourites.cfg` are the owner's irreplaceable data. Godot's
own `OS.set_use_file_access_save_and_swap` uses `ReplaceFileW` with retries instead, but at
the time of review does not flush before replacing (upstream issue #98360), and it is a global
switch, so scope its effect before enabling it. Compare that path with keeping one `.bak`
generation, test pulling the plug mid-write, and never delete the evidence of a damaged file.

### Rebuild cached artwork that cannot be decoded

`Prepare.plan` treats an output with a current source stamp as done without checking that it
decodes. A truncated JPEG or WebP — an interrupted write or a failing disk — stays indexed as
complete while `Art` marks it missing at runtime forever. Invalidate the index entry once
when decoding fails and schedule a rebuild, with a permanent-failure marker so a corrupt
source cannot rebuild in a loop.

### Cancel the idle changeover on any real input

High impact, reproduced. PR #20 covers a plunger pull or held Launch, and PR #30 covers Start
during the fade. The general case remains: input during the roughly 250 ms changeover is read
as input for the table that is leaving, because `sheet.idle` is still false until `_coming`
opens. In a harness, Start during the fade put the sheet into "Starting"; when the fade
finished, the sheet opened the incoming idle table while the runner was already starting the
table that was leaving, and history can be credited to the wrong machine. Cancel `_coming`
before any control input is interpreted, and again defensively when Play is accepted. Test
flipper, Tilt, Launch and Start during the fade on top of whichever of #20 or #30 merges.

### Decide the trackball and spinner orientation on the cabinet

Medium impact for affected cabinets, needs the hardware. The logical playfield is rotated
inside a landscape window, but raw mouse motion is read in window coordinates. Whether the
mapping is wrong depends on how the trackball is physically mounted, and sensitivity is a
question of ball diameter and DPI, not of canvas scale. Test the real cabinet before changing
anything, then document the correct mounting or add a configurable mapping.

### Settle a late failure and a bracket in a note

Low impact, small effort each.

- After a game, a second start that fails clears GAME OVER and SHOOT AGAIN although the earlier
  visit still counts (`Sheet.after`, `App.played`). Decide what the player should see and test it.
- A line of a note that begins with `[` starts a new section in `src/notes.gd`, even inside a
  quoted text of several lines. The rest of that note is lost and reported as another table.

## Find, read and maintain the collection

### Read the owner's button settings

High impact for other cabinets, large effort. Inlane has fixed keys (`Main._key`), and
`native/runner.cpp` only knows Q for ending a game. PinballX stores the keys of a cabinet in
`PinballX.ini`. Read them for the wall, hand the exit key to the runner, and say on the Cabinet
page when a key cannot be used. Keep the present keys as the default and Escape as a way out.
Test two actions on one key, an unknown key code and a game that uses the exit key itself.

### Let the owner name other systems with video games

Medium impact, small effort. Only the systems in `Library.ARCADE` (MAME, Arcade and AdvanceMAME)
count as video games. A list in `settings.cfg` could add others, such as Daphne or a console. They then
stay out of the plunger and the idle show and, with PR #39, get their place in the Arcade order.

### Put a table away that does not work

Medium impact, medium effort. A broken table stays on the wall unless somebody switches it off
in PinballX's setup, which needs a keyboard. Offer "Put away" on the opened table after a failed
start, keep the list in Inlane's own file and add a page in Cabinet that brings tables back.
Never write into PinballX. Test a table with one broken and one good version.

### Finish keyboard search for reserved keys

PR #19 (A to Z) and PR #26 (any order, FIND hint) provide direct prefix jump, with Q
reserved for Exit. If titles beginning with Q or a visible search mode are important,
prototype an explicit keyboard-only search mode rather than weakening the cabinet's Exit
binding. Keep immediate Shift flippers, Tilt,
arrows, Tab and Backspace working in their usual contexts. Test repeated initials, a missing
letter, no match, timeout, cancel, focus loss and both Shift settings.

### Find a title with a few flipper taps

Prototype a prefix chooser in A to Z for collections with hundreds of machines under one
letter. Use only populated next letters, offer a way to accept the current prefix, and
preserve the ordinary short Tilt jump. Compare a held-button entry against a visible action
using real players, since holds already repeat. Keep a one-press cancel back to the exact
original position. Test a numeric title, accented spelling, a repeated title across years,
and a single remaining result. Measure presses and mistakes against the spinner and Tilt
before choosing a binding.

### Small keyboard and recovery conveniences

Low impact, small effort. Map keypad Enter and `KP_1` to Start; let the empty-library screen
retry loading (Start) instead of requiring a restart; and name the `--pinballx FOLDER`
option and the folder that was checked on the error screen without exposing paths in public
captures. Check that retry rebuilds views, peers and the picture plan exactly once.
PR #43 names the folder that was checked on the empty screen, prints `EXIT` on its plate and
lets the screen go dark after the idle time; keypad Enter is PR #54, so `KP_1` and a Start
retry remain.

### Complete the Details page

PR #17 groups the reading page, PR #42 turns it into a score card with the favourite's star and
the time played. Add one row per version (program, note, last played) so the page answers every
question the apron can raise.
Keep measured wrapping, 200% layout and stable screen-reader order; test many versions and
long notes.
PR #35 takes another route: the backglass, its logo or a typeset title in a dark band over the
apron, the title with its star, and rows of a quiet label and a strong value, 13 rows a page
instead of 26, with the time played in all added. Whichever merges, one row per version is still
missing.

### Let new tables wear a lamp

Medium impact, small effort. Remember when each table was first seen in
`%APPDATA%\Inlane\seen.json`; tiles added in the last thirty days carry a NEW plate beside the
favourite star, and Details says "Added on". Guests notice what the owner just added, and a
Tiltburst table appears by itself with a flag. Write the file safely, tolerate a damaged one,
and keep the plate clear of the star.

### Back up favourites and history

Medium impact, medium effort. Add a Cabinet action in `src/leave.gd` and a handler in
`src/main.gd` backed by `store.gd` and `history.gd`. Write timestamped copies of the current
profile into a known backups folder under `%APPDATA%\Inlane`. Consider a removable drive as
an explicit destination for transfer. Never overwrite an earlier backup. Show the location
on success or a recovery step on failure. Verify a round trip into a fresh profile, missing
files, a full disk and interrupted writes.

### Set schedules with the cabinet buttons

Medium impact, large effort. Extend Display in `src/leave.gd`, `settings.gd` and `large.gd`
with night and quiet hours, idle delay, interval and sleep. Show the active interval, cycle
the focused value with left and right, confirm with Start and cancel with Exit. Make the
meaning of equal endpoints, midnight crossing, zero timers and the minimum show interval
visible. Test persistence, save failure, 200% text and returning to the original setting.

### Let the owner set the menu volume

Medium impact, small effort. Sound is on or off plus quiet hours, but cabinets differ widely
in amplifier gain. Add a volume level to `settings.cfg` and the Cabinet or Display page,
scale every menu sound by it, and keep quiet hours and the in-game silence intact. Test the
extremes, the 200% layout and a save failure.

### Power the screens down for sleep

Medium impact, needs the cabinet. Sleep currently means black screens; the monitors stay on
and lit rooms age the backbox. A native Windows monitor-power action would save energy and
wear, but wake must be instant and certain on every input path, including the VirtuaPin
Start button. Prototype with the real screens before committing.

### Keep guests out of the owner controls

Medium impact, product decision. Cabinet is two Exit presses away from any player and holds
shutdown and PinballX. Consider a subtle owner-only hold sequence or a configurable lock on
the power and system choices, without putting a PIN in front of guests. First count real
accidents at the cabinet; a lock nobody needed is worse than the occasional shutdown.

### Choose what desktop mode is

Medium impact, product decision. `--desktop` is a half-scale cabinet: logical 32–40 px text
becomes 16–20 physical px in the default window, and almost every click means Start, so
nothing is independently clickable or hoverable. Either make it an honest cabinet remote
control — a larger default window, keyboard-focused hints and no pretend pointer affordances —
or a real desktop mode with a resizable layout, pointer hit targets, hover and keyboard help.
Do not bolt accidental mouse hit-testing onto the rotated cabinet canvas.

### Report note and artwork health

The wall marker from PR #6 makes notes discoverable. Add an owner-facing list of malformed
note sections and tables without artwork, with safe retry actions. Distinguish “offline
cache,” “no art for this table,” and “preparation still running” in a quiet status line or
diagnostics page. Keep normal browsing uncluttered.

### Make cache management explicit

Automatic pruning is useful, but it should be observable and reversible. Let the owner
retain or clear prepared artwork and show its size. Preserve the offline-root safeguard
from PR #5, and never treat an unavailable drive as proof that art was intentionally removed.

## Visual and accessibility work

### Separate same-name machines at a glance

Low impact, small effort. In `src/wall.gd`, try a corner year on A to Z tiles only when two
distinct machines share a displayed title and the year helps distinguish them. Compare a
remake beside its original against the apron, Details and reel cues. Leave the favourite
star clear, omit unknown years and remove the extra ink if players cannot choose faster.

### Name one neighbour when there are only two sections

Low impact, trivial. With two sections the row on the apron reads “Unrated | PinballX stars |
Unrated” (`Console._index`). Leave one side empty, or let both Tilt keys point at the same name.

### Give the idle show its large print

Low impact, small effort. `Sheet._draw` uses the standard apron for the idle show even with 200%
text, so the only line that says how to go on is small. Draw “START opens this table” and the
flipper line in the large sizes and keep the picture as it is.

### Give the Windows program its own icon and name

Low impact, trivial once decided. With `application/modify_resources=false` the exported
`Inlane.exe` keeps the Godot icon and the file description "Godot Engine", so Explorer, the
taskbar and Alt+Tab on the cabinet show the Godot logo. Turning the flag on embeds `icon.svg`
as a six-size icon and writes ProductName, FileDescription, FileVersion and ProductVersion from
`config/version`; verified with a headless export on macOS, no rcedit needed. PR #23 does this
and draws a lit-table icon; PR #27 draws the icon alone. Merge one drawing and the flag, then
look at the window icon once on the cabinet.

### Mark videogames while scanning

Low impact, small effort. An arcade entry differs from a table only in the apron sentence and
the facts row, both after it is lit. PR #46 puts a small ARCADE plate in lamp letters where
the rating plate sits; PR #14 reaches videogames with one left Tilt, PR #28 keeps them apart
from same-name tables and PR #39 gives them an order of their own. Decide at the cabinet
whether a plate, a section or both read best with real MAME artwork, and keep the corner free
in Ratings.

### Compare a short sort transition

Medium impact, small effort. Prototype a 150–200 ms fade of the wall in `App.show_view` when
Launch changes order. Keep the apron, focus and input immediate. Skip it entirely for reduced
motion or repeated input, and restore modulation if Cabinet opens halfway. Check the
existing brightness cap and both rapid movement tests. Reject the effect if it hides the
destination, adds visible delay or causes idle redraws.

### Let a single-screen player inspect the backglass

Low impact, medium effort. In `src/details.gd` and `src/sheet.gd`, compare a separate artwork
page with a space above the text for a backglass or playfield. Prefer a separate page if a
picture would displace the note or the selected program. Show only real art, never reflow a
page on a late arrival, and keep text and screen-reader order stable. Test missing images,
portrait and wide pictures, 200% and Exit to the prior choice.
PR #35 is the fixed-band version: rows are paginated before the picture arrives, so a late
arrival replaces the typeset title in the band and never reflows the page; a long note moves to
page 2 rather than being displaced. Judge it against a separate page at the cabinet.

### Tune accessibility descriptions from real speech

`Access.sync` currently appends the PLAY description to a prefix that already contains the
program. Record actual Windows Narrator speech for a settled machine, a version change and
each Details page before changing the string. Verify one announcement per settled selection,
no duplicate program text, correct focus restoration and meaningful urgent messages. Keep
the semantic bounds aligned after rotation and in 200% mode. Consider adding the rating and
play history to the spoken wall description if it stays concise.

### Check the physical cabinet from the player's position

Compare the bottom guide and score card in day and night modes on the rotated television,
including overscan, reflections and 200% text. Try the real spinner, switch bounce and a
plunger disconnect. With Narrator, check that a settled machine, a version change and a
Details page each announce once. Keep cabinet photos and personal records private.

### Fill or calm the sides of a portrait backglass

Medium/low impact, small effort. A portrait backglass in a 1920-square screen is drawn about
785 px wide with roughly 567 px black on each side. Try drawing the table's playfield art
dimmed behind as side panels (a flat modulated quad, no blur), or tint the sides with the
panel colour from its logo, while keeping the sharp picture centred. Check contrast, bulb
shader coverage, 200% text and the idle/sleep states.

### Keep picture progress visible when the title wraps

Low impact, small effort. `Console._draw_table` returns after a two-row title, hiding the
`note` ("Pictures 37%") and the facts row during first-run preparation. Show the preparation
note in the section strip or beside the START plate when the facts row is suppressed.

### Keep one digit on a turning drum

Low impact, trivial. In `Glass._draw_reel` both digit candidates fail the strict half-height
test at exactly half a reel step, so a drum can be blank for a frame in the middle of a turn.
Use `<=` so the half-step shows both digits half-way, and cover the boundary in a unit test.

### Decide where Exit goes from the power question

Low impact, trivial. `App._exit()` leaves the whole Cabinet menu from the shutdown
confirmation, while from Display it returns to Cabinet. Both are tested as intended. Either
make the question return to Cabinet with the power choice lit, or keep the one-press escape
and say so in the design document.

### Tune the backglass maker line

Low impact, trivial. A long maker such as International Amusement Workshop clips to
“International Amusement Wor…”. Try two measured lines or a slightly smaller minimum while
keeping the strip height; the title remains on the apron and Details.

### Give the wall screen reader neighbours

Medium/low impact, medium effort. `Access` exposes only the lit table on the wall (one
button); a Narrator user can activate it but has no native next/previous actions, and
browse-mode arrows may not reach the app's keyboard handler. Add non-visual Previous/Next
actions (or document and verify the keyboard path) without changing the single visible
focus frame. Test focus, bounds, activation and announcements after rotation and 200%.

### Check the note card in the 200% layout

Low impact, small effort. The owner's note card is drawn at 40→32 px in the standard sheet
and is skipped in the 200% sheet layout. Check whether a 200% reader needs the note in the
large sheet (or in Details only) and keep the card's night colours.

## Cabinet personality

### Table of the day

Medium impact, small effort. Pick one playable machine using the local date and a stable
signature of sorted machine IDs in `src/app.gd`. Try a small “Today” mark or a distinct frame
on the wall, or introduce it on the idle backglass. Preserve the unique amber focus and avoid
starting a game automatically. Test repeat launches, midnight, catalogue changes, an empty
pool and an offline cabinet.

### High score chase

Medium impact, large effort. In `src/idle.gd`, `App._line_up`, `show_off` and `src/glass.gd`,
occasionally feature a machine with real recorded scores. Reveal the top entries with its
art and title, preserving the ordinary unplayed rotation, the clock and wake behaviour. Omit
empty slots. Test long initials and scores, no data, reduced motion and Start during a
changeover.

### A wildcard plunger zone

Medium impact, small initial experiment. The current axis is clamped at full travel. Reserve
a narrow final band inside that range in `src/plunger.gd` for an opt-in wildcard that can
include playable arcade games. Show its label and eligible count before release in both
layouts. PR #39 already lets the plunger pick a video game in the Arcade order, so ask first whether
anybody still misses this. Update `App.pools`, `shoot`, `Console._draw_pull` and the accessible
description together. Check zone boundaries, eased cancellation, simulated Launch, bounce, duplicate
exclusions and sparse pools. Preserve easy access to Never played.

### Pinball passport

Medium impact, medium effort. Count distinct machines played per maker or decade from the
merged history. A spectator might see “47 of 132 Williams tables played” on the idle
backglass, or the owner could open a progress view. Work in `src/history.gd`, `src/views.gd`
and `src/glass.gd`. Count each machine once across versions and shortcuts, skip short visits
and test a collection with no prior play. PR #44 already counts games, time and tables tried in
`src/books.gd`, and a second page of it could hold this.

### Sound packages by era

Low impact, medium effort. Generate variations on the existing relay, chime and knocker in
`tools/sounds.py`. Compare 1960s electromechanical, 1990s dot-matrix and modern machines.
Make a set selectable in `src/settings.gd` and `src/sound.gd` with the current sounds as
fallback. Match perceived level and keep the sound tests, quiet schedule, mute and in-game
silence intact.

### A hidden cabinet salute

Low impact, small effort. Try the classic up, up, down, down, left, right, left, right
sequence through the existing trackball or arrow events in `Main._input`. Consider a brief
reel flourish, alternate sound or a hidden table if one is explicitly configured. Limit
detection to the wall, expire incomplete sequences, and never swallow movement or trigger a
launch. Honour reduced motion and quiet hours. Test accidental activation during ordinary
browsing before keeping it.

### Let a group play a three-machine league night

Explore a temporary three-stop route through the current section, with no duplicates, no
changes to favourites and no automatic starts. Try a familiar machine, an unplayed one and
a wildcard when the pool allows it. Use the backglass reels or the apron to show which stop
is next. Always keep the normal two Starts and an obvious way to abandon the route. Verify
tiny libraries, a failed launch, idle interruption and one-display operation. Ask players
whether they prefer this to three independent plunger shots before adding permanent controls.

### Maker journey and cabinet postcard

Low effort, exploratory. On wake or after a good game, briefly show the table title, date and
one real play fact on the backglass. A maker journey could show “Next stop: Williams, 1979”
with a tiny maker/decade trail from the session. Keep both ideas quiet, use only real data,
and reject them if they delay play or add perpetual motion.

### Smaller cabinet personality seeds

Low effort, exploratory; keep each quiet and driven by real data:

- **Ball saved:** after a failed or very short launch, flash a brief “BALL SAVED” lamp and
  keep the table selected for one more Start; play a short chime, honour quiet hours.
- **Match:** after a game the last digits of a real machine roll, and one player in ten gets a
  free one. Light a number beside GAME OVER and knock if it equals the last digit of the seconds
  played. Once per visit, silent in quiet hours.
- **Birthday tables:** “Fathom is 45 this year” in the idle show, only for round numbers.
- **A quieter goodbye:** roll the reels to 0000 before the lamps go out when the PC shuts down.
- **Cabinet birthday:** on the anniversary of first install (store the date once), show a
  small “HAPPY BIRTHDAY” backglass word and play the high chime once.
- **Play streak:** when history has consecutive days, show “3 nights in a row” on the apron or
  idle backglass; count only visits ≥45 s.
- **Attract-mode facts:** rotate rating, year or maker on the idle backglass instead of only
  GAME OVER and the clock; keep the clock reels.
- **Owner note index:** a small owner-facing list of tables with notes (complements PR #6's
  wall marker) so notes can be reviewed and edited deliberately.
- **Dim the pictures at night:** the night print covers the apron only; a `[night] pictures=`
  setting through `calm.gdshader` and `lamps.gdshader` would calm the room after 20:00. The
  owner should judge it at the cabinet.
- **Minutes on the reels during a game:** games without a backglass of their own leave Inlane's
  picture on the second screen; the reels could count the game's minutes, one step a minute.
- **Decade tour:** an idle parade in year order instead of the random two-to-one mix, so the
  room sees the history of the machine in an evening.
- **Skill-shot word:** when a plunger shot lands on a table nobody has played, light NEVER
  PLAYED on the backglass once, with the knocker it already plays; today the word is lit
  permanently only for tall backglasses.
- **Best score under SHOOT AGAIN:** "You played 14 minutes." followed by "Best: ACE 1,234,567"
  when the lists have one.
- **Plunger pool filmstrip:** while the plunger is pulled, show a few eligible tables on the
  backglass; the pool becomes tangible and the second screen earns its place. Nothing may
  move once the ball flies.
- **Post-game recap:** a brief backglass card with the duration, the version and whether the
  visit counted, then back to GAME OVER. A card, not a dashboard.
- **Rematch or next:** after a good game, one press offers the same machine again or a related
  maker or decade machine; the ordinary two Starts stay untouched.
- **Destination preview:** when "Next by maker" or "Next by decade" is focused, preview the
  destination's year or artwork on the backglass after a debounce, so a jump is never blind.
- **Breadcrumb lamp:** after jumping through a maker or decade chain, show the trail,
  "A to Z · F · Fish Tales", so the player knows how to get back.
- **First-guest lesson:** once after boot, sequence the Tilt, Launch and Start hints with lamp
  emphasis, then stop forever. Never teach on every attract cycle.

## Build, release and documentation

### Keep every change checked

Low impact, in a pull request. Nothing ran the suites or compiled the runner on a push. PR #37
runs the six headless suites on Godot 4.7.2 for Linux (pinned and hashed), `--prepare` and
`dump.gd` on the synthetic library, `py_compile`, `shellcheck`, and builds `runner.cpp` and
`fake_game.cpp` with `-Werror`; it is green on `ubuntu-latest`. PR #33 is the alternative and
green too: `tests/headless.sh` finds the suites by itself, gives each a time limit, counts script
errors as failures and also runs on a Mac. The best of both is that script inside the workflow of
#37. The windowed tests still need a display.

### Publish the Windows build on a tag

Medium impact, medium effort. The README sends owners to build on a Mac. Once a workflow is on
`main`, add a tag workflow (`v*`) that installs the export templates and mingw, runs
`tools/build.sh`, and attaches `Inlane-vX.Y.Z-windows-x64.zip` with the runner, ffmpeg and its
licence, and the font licence inside. Gate publication on the suites, and keep the version in
`project.godot` as its single source.

### Mark the first design document as historical

Trivial. `docs/redesign/design.md` still lists the night print from 22:00 and the old enamel;
the README and how-it-works have the owner's later decisions. Say so above its colour and
motion tables.

### Guard the screenshot script

Trivial. `tests/shots.gd` aborts on an `after:` action before a table is open (`sheet.game` is
null). A guard, or a clear message, would make the script easier to use.

## Tests and tools

- **Make the runner tests fail the shell.** `tests/runner.ps1` prints FAIL and ends normally, and
  `tests/runner.sh` runs more commands after it, so a script that calls them sees success. Count
  the failures, return them through SSH, and still remove the folder on the cabinet.
- **Keep windowed tests apart.** `tests/keys.gd` captures the mouse. When another test opens a
  window at the same moment, the trackball checks can fail (seen once under load).
  Repeat the capture before those checks, or skip them with a message as without a screen.
- **Cover what no suite reaches.** `Settings.system_defaults()` and the way from a controller event
  to Start and the plunger (`Main._input`, `_controller_start`, `_plunge`) have no test.
  `is_controller` and the plunger's curves have.
- **Review the runner once more.** `native/runner.cpp` ends processes and can shut the PC down. The
  helper model timed out on it, and one reading by the author of this list found nothing
  certain. Its behaviour can only be tested on a Windows PC.

## Deferred or retired ideas

- **Pulsing flipper arrows:** rejected. The red guide is already clear, and animation would
  conflict with the project's photosensitivity discipline.
- **Live video during idle:** deferred. It conflicts with the low-power idle goal and needs
  hardware decode, a fallback and a new flash review.
- **Unconditional arcade wildcard:** rejected. The existing plunge intentionally excludes
  arcade games; only the opt-in, clearly labelled wildcard above is worth exploring.
- **Both-flippers shortcut:** rejected. It adds a timing and dexterity requirement to the
  two busiest controls.
- **A lamp on every table that nobody has played:** rejected. On most cabinets that is most of the
  wall, and a mark on the normal case is noise.
- **Maker and year beside a long title on the wall, and Tilt keys without neighbours for long
  names:** both decided in the cabinet index. The second row takes the place of the facts, and
  Details has everything.
- **PinballX's short last session hides earlier ones:** not a bug. `SecondsPlayed` is the sum of
  all sessions, so a small number means that nobody ever really played.
- **Remove `Leave.still`:** not dead code. `Leave.label` reads it for “Motion reduced”.
- **Generic view crossfade, year on every tile, or a Details hero image:** keep as experiments,
  not defaults. Each must prove faster choice or better comprehension without clutter.
  PR #35 is the experiment for the hero image; keep it out of the default until a player at the
  cabinet prefers it to #15, #17 or #42.

## Verification record for this review

Godot 4.7.2 on macOS with an isolated profile and the generated 416-table fixture:

- Combined tree: **2,088 core checks, 0 failures**; plunger 124, idle 18, settings 87,
  sound 34 and notes 17, all with zero failures. The malformed-note diagnostic is deliberate.
- Windowed key/accessibility harness with the fake runner: **0 failures**.
- Full-screen flash sampler: apron 15.66%, glass 0%, large print 23.19% combined, below the
  project's 25% threshold.
- Windows runner suite on the idle pinball PC: **25 scenarios passed**, including the new
  no-window startup timeout.
- Windows export built successfully with the runner, PCK, ffmpeg, DLLs and licences. The
  combined build installed and reopened Inlane; a concurrent model then installed a different
  review build, which was left untouched.

A second review pass (PRs #20–#27) ran the baseline tree at 42d9c9a and each branch with an
isolated profile and the 416-table fixture:

- `tests/run.gd` baseline 2,046 checks; branches with added checks 2,048–2,054, 0 failures.
- `tests/keys.gd` windowed with the fake runner: 0 failures, including new Launch/pull and
  letter-jump checks.
- `plunger` 124, `idle` 18, `settings` 87, `sound` 34 and `notes` 17: 0 failures.
- Rendered day/night, 100%/200%, pull, details, busy, cabinet, confirm, empty and backglass
  states; verified the night note card and FIND indicator visually.
- Reproductions: a pending idle show opened over an active pull; a 400 ms slow picture job
  blocked `Prepare.stop()` for 546 ms; media named by the cleaned title was missed.
- No review feedback arrived on PRs #20–#27 during this pass (GLM unavailable/timed out);
  they were left open for review.

A third review pass (PRs #23, #35, #37, #41, #43, #45, #46, #49) ran the baseline at 42d9c9a and
each branch with an isolated profile and the 416-table fixture:

- Baseline: `tests/run.gd` 2,046 checks; plunger 124, idle 18, settings 87, sound 34, notes 17,
  0 failures. `tests/keys.gd` with the fake runner: 0 failures. `tests/rest.gd`: 0 frames in
  every two-second sample. `tests/flash.gd`, all 24 parts: worst 20 % (reversing across
  sections), held flipper at its fastest 10 %.
- Branches: `run.gd` 2,046–2,051 checks, 0 failures; `keys.gd` 0 failures; `rest.gd` 0 frames.
  On a copy of the fixture with four MAME entries, `flash.gd` for held, spinner, reversal and
  trackball stayed at or below 12 %.
- CI (PR #37) green on `ubuntu-latest`: the six suites, `--prepare`, `dump.gd`, both Windows
  binaries with `-Werror`.
- The exported `Inlane.exe` was inspected: with the flag on it carries a six-size icon and
  ProductName Inlane, FileVersion 0.6.1.0; without it, `GODOT_ICON` and "Godot Engine".
- Measured: `App.pools` 1.53 ms → 0.53 ms with PR #45; one wall step 30 µs, a Launch press
  1.4 ms, `Prepare.file_id` 0.4 µs, so scrolling costs drawing, not scripts. A probe of PR #41
  halted 28 jobs after 3 and had the workers gone 18 ms later with 21 left.
- No review feedback arrived on these PRs; the repository has no reviewer configured.

Checked closely and found sound, so a future review need not repeat it: the pull, shot and
flight state machine; the backglass debounce and late art; the related-jump return; favourite
rollback and damaged history files; both date formats; `let_go()` before every game; the
backglass redraw on each wall step (one clear, not worth removing); `md5_text()` per tile
lookup.

A fourth review (PRs #28–#34, #36, #38–#40, #42, #44, #47, #48) used Godot 4.7.2 on macOS, isolated profiles and invented libraries of
416, 600 and 5,000 tables, with and without artwork and video games:

- Every branch passes the headless suites, and those that change a screen also the key tests in both
  window modes, the rest test and the flash tests. New suites: arcade 18, books 32, memory 40,
  orders 8, tiles 10 and tilt 15 checks.
- All fifteen branches merged into one tree: 12 headless suites (2,319 core checks), keys, rest,
  flash and two-window tests pass. The first key run failed on the trackball while other windowed
  tests were running. Three repeats passed, as did three on `main`, see
  [Tests and tools](#tests-and-tools).
- A wall without any artwork stays at 15% in the worst flash test (25% is the limit).
- Independent reviews of all diffs by Step 5 and Mistral Large 4 led to fixes in #28, #30,
  #33, #36, #44, #47 and #48. GLM 5.4 gave no answer twice. No other feedback arrived on the pull requests.
- A complete Windows build was made from PR #32. Nothing was installed or run on the cabinet.

A fifth review (PRs #51–#59) used Godot 4.7.2 on macOS, an isolated profile and a synthetic
416-machine library with 467 prepared pictures:

- At the start of the pass `tests/run.gd` had 2,046 checks; plunger 124, idle 18, settings 87,
  sound 34 and notes 17, all with zero failures. Every branch re-ran the core suite green,
  2,046–2,060 checks depending on the branch and its base, and the interface branches were
  verified with fresh captures in both layouts.
- The input race during the idle changeover was reproduced in a harness: Start during the
  fade opened "Starting" for the table that was leaving while the incoming idle table took
  over the sheet.
- Captured and inspected normal, sheet, Details, large-print, night, desktop, rotated and 4K
  layouts, plus focused and unfocused disabled choices, the empty-plunger state and an
  undated table's reels.
- Checked closely, so a future review need not repeat it: `HWND_BOTTOM` does clear the
  topmost state according to Microsoft's `SetWindowPos` documentation, so the Pinball Arcade
  cover is not kept on top for that reason; and the apparent one-hour offset in history
  timestamps is not a bug, because Godot's timezone-less `Time` representation is used for
  both parsing PinballX's local times and displaying them.
- No review feedback arrived on PRs #51–#59; they were left open.

Physical controls, Narrator speech, real game launch/return and the lowest line from a
standing player position still require a person at the cabinet.

## What to preserve

- Keep one machine across versions, one PLAY action and two Starts from the wall. Program
  names belong on the sheet. Keep PinballX files read-only and the playfield usable by itself.
- Keep the cropped playfields, enamel apron, red location plate, amber focus and year reels.
  Borrow the quick navigation, legible hierarchy, predictable focus and recovery of a good
  desktop library. A standing player has flippers and a plunger.
- Preserve typed GDScript, named thresholds such as `HOLD_LAUNCH`, `ROLL` and `STRAIGHT`, file
  headers and explanations of subtle algorithms. Document changed behaviour alongside tests.
- Keep the writing as it is: concise control hints, clear empty states, restrained terminology
  and no settings sprawl in front of guests. The cabinet answers in as few words as a real one.
- Follow [the cabinet design](docs/cabinet-index/README.md) and [test
  instructions](docs/how-it-works.md#development). Keep the dedicated plunger, idle, settings,
  sound, notes and native Windows tests. Use a disposable profile, generated art and a fake
  runner for launch and power tests.
- Exercise keyboard, Windows UI Automation, reduced motion, night mode and 100% and 200%
  layouts. Compare both screens at desktop scale and rotated 1080p. Keep `Pace`,
  `calm.gdshader`, both flash tests and the rest test. Record measured changes separately from
  hardware hypotheses.
