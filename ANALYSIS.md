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

Several pull requests cover the same ground this round; merge one per topic and close the
rest: picture preparation at launch (#24, #36, #41), the Details page (#15, #17, #35, #42),
the app icon (#23, #27), continuous integration (#33, #37) and videogames on the wall
(#14, #28, #39, #46).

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
| #24 | Stop preparing pictures without blocking a game launch; resume once after retirement | `src/prepare.gd`, `src/main.gd` |
| #25 | Find media named by the cleaned table title | `src/media.gd` |
| #26 | Letter/prefix title jump with a FIND hint on any wall order | `src/app.gd`, `src/main.gd`, `src/console.gd`, `src/large.gd` |
| #27 | Redraw the app icon in the painted-apron palette | `icon.svg` |
| #23 | Windows exe with its own icon, product name and version resource, plus a lit-table icon | `export_presets.cfg`, `icon.svg` |
| #35 | Details as the machine's backglass over the apron and rows of label and value, with the time played | `src/details.gd`, `src/access.gd` |
| #37 | Headless suites, `--prepare`, script checks and the mingw runner build on every push and pull request | `.github/workflows/ci.yml`, `.gitignore` |
| #41 | Non-blocking `Prepare.halt()` and `halted()`; preparation restarts from `_process` once no game runs | `src/prepare.gd`, `src/main.gd` |
| #43 | The empty-library screen names the folder checked, prints `EXIT` on its plate and may go dark | `src/app.gd`, `src/main.gd` |
| #45 | Remember per table and version whether it can start; forget it after a game or a lost runner | `src/app.gd`, `src/main.gd` |
| #46 | An ARCADE plate in the corner of videogame tiles | `src/wall.gd` |
| #49 | Tiltburst's folder read once per list; unused `Game.facts()` removed | `src/library.gd`, `src/game.gd` |

PR #19 (A to Z) and PR #26 (any order, with a FIND hint) both cover keyboard prefix jumping;
pick one when merging. An optional explicit search mode for titles beginning with Q remains
under [keyboard search](#finish-keyboard-search-for-reserved-keys).
PRs #28–#34 and #38–#48 come from other reviews running at the same time and are known here
only by their titles; their authors describe them.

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
finish their current job and retire, and planning waits for them without blocking the UI.
Record input-to-runner time and frame gaps on the cabinet with cold MP4s, a warm cache and an
artificially slow decoder. Confirm the next plan starts exactly once after a short game and
after exiting Inlane midway through a job, and that a restart recovers all completed
pictures. Accept when Start never waits for the slowest decode and a failed launch right
after stopping preparation still leaves the menu responsive.
PR #41 reaches the same goal with `Prepare.halt()` and `halted()`: `_play()` only sets the
flag, `_process()` joins the workers over the following frames, and preparation restarts from
there once no game runs. PR #36 is a third route. Measure whichever is merged.

### Keep the first plunger pull responsive

`App.pools` and `_line_up` call `_can_be_suggested` across the catalogue. `Main._refusal`
constructs launch commands and can probe disk for every VPX file. Seven headless calls to
`App.pools` on an M4 Max with Godot 4.7.2 gave these medians for synthetic unplayed machines,
each with one version. The timing excludes rendering, input handling and Windows storage.

| Catalogue | 416 machines | 5,000 machines |
|---|---:|---:|
| FX3 with a configured executable | 1.66 ms | 20.10 ms |
| Visual Pinball with missing files | 2.95 ms | 36.88 ms |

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
again.

### Bound the small-art texture cache

Large images are limited to twelve, but tile, mark and detail textures stay in
`Art._ready_ones` forever. That is reasonable for a few hundred tables and expensive for a
multi-thousand-table library. Add a byte-bounded LRU for small textures, pin the current
working set, and expose cache statistics for an owner diagnostics page. Accept when a
5,000-table synthetic library remains correct under a stated memory budget and rapid
reversal does not thrash the visible set.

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
  as illustrated ones.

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

### Verify process ownership before cleaning up a late launch

In `native/runner.cpp`, by-name detection and `stop_late` can include a pre-existing process
or one manually opened within the next two minutes. Build an isolated Windows test with two
instances of `tests/fake_game.cpp` sharing a basename. Decide how to recognize Steam handing
off to an existing instance. Track launch-time ownership and fail safely on ambiguity.
Verify Q, failed launch, retry and a delayed child, with the unrelated instance left running.
Keep real games and other people's processes out of the test.

### Identify title collisions before changing persistent IDs

`Titles.key` drops all characters outside ASCII letters and digits after limited
transliteration. It also strips standalone articles mid-title and returns an empty string for
`A`, `The` and `&`, so such titles can merge with one another and are skipped by
`Ratings.read`. `Library._add` also uses a missing maker as a wildcard. Try unrelated
Japanese titles with the same year, an all-punctuation name and two real makers preceded by
an unnamed record. Inspect membership, scores, notes, favourites and picture IDs with the
input order reversed. Define a conservative identity fallback and a migration for existing
favourite keys before changing grouping. Preserve intentional Bally/Midway/Williams matches
and avoid silently copying a favourite to two machines.

### Reject impossible calendar dates from PinballX

PR #18 rejects invalid hours and minutes. Finish the boundary validation in
`src/library.gd`: reject non-numeric components and impossible dates such as 31 February,
while retaining day-first 24-hour and month-first AM/PM inputs. Add tests for noon,
midnight, leap day and invalid dates. An invalid record should leave the machine eligible
for Never played and preserve its favourite flag.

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

### Guard command-line arguments

`Main._ready()` indexes `args[args.find("--pinballx") + 1]` (and the same for `--pictures`
and `--runner`) without checking that a value follows. A trailing flag crashes before the
window opens. Use a helper that returns the default when the flag is missing or last, and
test the missing-value paths.

### Stop waiting after Windows has given up shutting down

Low impact, small effort, needs the cabinet. In `native/runner.cpp`, `shut_down()` keeps
polling for ten seconds after `shutdown.exe` has exited with 0, so Inlane shows "Shutting down
PC" for the rest of that time even when another program blocked the shutdown and the player
cancelled after two seconds. Detect the end of the session or a blocked request sooner, or
shorten the wait, and keep the refusal path (`shutdown failed`) intact.

### Keep a Launch press from moving a pulled plunger

Low impact, trivial. `Main._hold_launch()` writes Launch's own ramp into `app.pull()` while the
real plunger may still be pulled, so the plates jump if both are used at once. Ignore a Launch
hold while the plunger reports a pull, as a plunger pull is ignored behind an open table.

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

## Find, read and maintain the collection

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

### Remember the last view and table across restarts

There is no persistence of the selected order or machine; every start opens My tables on the
first favourite. Store `view` and the selected game ID in a small write-safe profile file
(debounced, never on idle or rest), restore by ID and section then by ID anywhere then the
first cell, and default to current behaviour when absent or invalid. Test removed tables,
renamed titles, a fresh profile and a failed write. Keep `--startup` and tests deterministic.

### Small keyboard and recovery conveniences

Low impact, small effort. Map keypad Enter and `KP_1` to Start; let the empty-library screen
retry loading (Start) instead of requiring a restart; and name the `--pinballx FOLDER`
option and the folder that was checked on the error screen without exposing paths in public
captures. Check that retry rebuilds views, peers and the picture plan exactly once.
PR #43 names the folder that was checked on the empty screen, prints `EXIT` on its plate and
lets the screen go dark after the idle time; keypad Enter, `KP_1` and a Start retry remain.

### Complete the Details page

PR #17 groups the reading page. Add whether the table is a favourite and one row per
version (program, note, last played) so the page answers every question the apron can raise.
Keep measured wrapping, 200% layout and stable screen-reader order; test many versions and
long notes.
PR #35 takes another route: the backglass, its logo or a typeset title in a dark band over the
apron, the title with its star, and rows of a quiet label and a strong value, 13 rows a page
instead of 26, with the time played in all added. PRs #15, #17 and #42 keep the text-only
page. Whichever merges, one row per version is still missing.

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

### Give unknown years a deliberate reel state

Low impact, trivial. For `year == 0` all four drums are empty white rectangles. Show a dim
`----` or dark empty drums so an undated table reads as unknown rather than broken.

### Keep picture progress visible when the title wraps

Low impact, small effort. `Console._draw_table` returns after a two-row title, hiding the
`note` ("Pictures 37%") and the facts row during first-run preparation. Show the preparation
note in the section strip or beside the START plate when the facts row is suppressed.

### Show when Idle show is disabled

Low impact, small effort. With `after=0` the SHOW choice is disabled in the model and the
accessibility tree but drawn like an enabled choice (amber when focused), and Start does
nothing. Draw disabled choices muted and keep the context explanation nearby.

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

### Remove unused Leave.still

Low impact, trivial. `Main._apply_settings` and the tests set `leaving.still`, but
`leave.gd` has no animation and never reads it. Remove the dead state or use it if a
transition is added.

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
layouts. Update `App.pools`, `shoot`, `Console._draw_pull` and the accessible description
together. Check zone boundaries, eased cancellation, simulated Launch, bounce, duplicate
exclusions and sparse pools. Preserve easy access to Never played.

### Pinball passport

Medium impact, medium effort. Count distinct machines played per maker or decade from the
merged history. A spectator might see “47 of 132 Williams tables played” on the idle
backglass, or the owner could open a progress view. Work in `src/history.gd`, `src/views.gd`
and `src/glass.gd`. Count each machine once across versions and shortcuts, skip short visits
and test a collection with no prior play.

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

## Build, release and documentation

### Keep every change checked

Low impact, in a pull request. Nothing ran the suites or compiled the runner on a push. PR #37
runs the six headless suites on Godot 4.7.2 for Linux (pinned and hashed), `--prepare` and
`dump.gd` on the synthetic library, `py_compile`, `shellcheck`, and builds `runner.cpp` and
`fake_game.cpp` with `-Werror`; it is green on `ubuntu-latest`. PR #33 is the alternative. The
windowed tests still need a display.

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

## Deferred or retired ideas

- **Pulsing flipper arrows:** rejected. The red guide is already clear, and animation would
  conflict with the project's photosensitivity discipline.
- **Live video during idle:** deferred. It conflicts with the low-power idle goal and needs
  hardware decode, a fallback and a new flash review.
- **Unconditional arcade wildcard:** rejected. The existing plunge intentionally excludes
  arcade games; only the opt-in, clearly labelled wildcard above is worth exploring.
- **Both-flippers shortcut:** rejected. It adds a timing and dexterity requirement to the
  two busiest controls.
- **Generic view crossfade, year on every tile, or a Details hero image:** keep as experiments,
  not defaults. Each must prove faster choice or better comprehension without clutter.
 PR #35 is the experiment for the hero image; keep it out of the default until a player at
the cabinet prefers it to #15, #17 or #42.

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
- Follow [the cabinet design](docs/cabinet-index/README.md) and [test
  instructions](docs/how-it-works.md#development). Keep the dedicated plunger, idle, settings,
  sound, notes and native Windows tests. Use a disposable profile, generated art and a fake
  runner for launch and power tests.
- Exercise keyboard, Windows UI Automation, reduced motion, night mode and 100% and 200%
  layouts. Compare both screens at desktop scale and rotated 1080p. Keep `Pace`,
  `calm.gdshader`, both flash tests and the rest test. Record measured changes separately from
  hardware hypotheses.
