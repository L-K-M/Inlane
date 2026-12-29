# Inlane · Future work

Inlane runs on a Windows pinball cabinet. A player should be able to walk up with a title
in mind, light that machine in seconds, tell which version Start will play and find the
way back without a keyboard. Start by timing [launch during picture
preparation](#measure-launch-priority-with-cold-videos), [the first plunger
pull](#keep-the-first-plunger-pull-responsive) and [process ownership](#verify-process-ownership-before-cleaning-up-a-late-launch).
For a navigation project, compare [a flipper prefix chooser](#find-a-title-with-a-few-flipper-taps)
with the existing spinner and Tilt route.

## Integration notes

The December integration brings together #1–2, #4–23, #25–49 and #51–59. The Arcade
list from #50 was already on main. The sections below preserve measurements and ideas from
earlier reviews. Their timings describe the versions tested at the time.

- The workflow combines #33 and #37. Run the same headless suites locally with
  `tests/headless.sh`. The windowed checks still need a display.
- Picture workers pause after their current job (#36, #41). The slow-worker test covers
  the risk identified in #24. A second worker lifecycle would complicate shutdown.
- The wall uses indexed visible rows (#7) with the bounds check from #2. The separate
  dimming flag in #3 would repeat the existing check against the target brightness.
- #9 and #38 share a bounded cache. #5, #16 and #25 handle disconnected media, repeated
  stand-ins and alternate picture names. Explicit aliases win over a title match.
- The Details card combines #15, #17, #35 and #42. Printed and spoken text follow the same
  page breaks. The cabinet shows bookkeeping totals on the playfield and a longer list
  on the backglass.
- The Arcade order and a shortcut in My tables share machines. Search works in the current
  order (#19 and #26). Escape clears a search and Q remains Exit.
- The first Start during an idle transition keeps the displayed table. The next Start
  plays it. Other controls dismiss the show. The sleep setting also covers an empty library.

## Proposals from 29 December 2026

These pull requests were open against `1621a37` when reviewed. Check the current code and
the [open proposals](https://github.com/L-K-M/Inlane/pulls) before starting another implementation. The priorities below still apply.

- **Cabinet input.** Try #70 with the focus and pull tests from #72 and #81. While
  holding Launch, pull the plunger and ease it back. The ball should stay put. Repeat
  with a quick release and expect exactly one shot at the selected plate. Aim and
  release speed should decide the shot. Check #77 with no playable target and consider
  briefly showing the reason on the apron. #92 exercises routing with a fake runner.
  Combine #76's keypad bindings and documentation with #91's Exit test.
- **Recovery.** #78 lets Start retry an empty library. Check that opening Cabinet still
  takes precedence, that the restored list includes owner notes and that #84 repaints
  the empty view at night. #88 stages a save and protects the previous generation.
  Reproduce a failed recovery by blocking the damaged-file destination in a fixture.
  The next write must fail and leave the good backup or pending save intact. Verify
  the result on Windows and check that deliberate deletion stays effective.
- **Pictures and titles.** See #83 for private extraction folders, #87 for repair,
  #79 for alternate file names, #63 for maker aliases and #73 for year-only titles.
  #89 covers a bracket at the start of a line inside a quoted note. Also check that
  the next valid section survives an unmatched quote and quotes inside comments.
  An entire section inside a multiline value is ambiguous. Check that case before
  combining #89 with edition-specific notes.
- **Reading the display.** Use #86's large-print measurements with #85's check for
  space beside both arrows. Compare #69 with the existing two-section view using
  both Tilt buttons. Check #74 with a long wrapped title and progress beside it at
  both text sizes. #62 and #90 address the same reel boundary.
- **Repeated work.** Measure a cold catalogue and a second pass with #64's width
  eviction, #68's history, date and duration caches, #71's ID lookups, #80's title
  layouts and #82's clock and reels. Invalidate both indexes and layouts on a wall
  refill. Try duplicate IDs, library replacement before the first redraw, fractional
  tile widths and a clock jump by an hour that leaves the minute unchanged.

## Highest-priority next work

1. Measure launch priority with cold videos and confirm a single resume.
2. Keep the first plunger pull responsive on a large or slow library.
3. Track descendants for elevated or otherwise untracked game launches.
4. Verify process ownership before cleaning up a late launch.
5. Check maker and title collisions with real catalogues.
6. Refresh artwork that is already on display when its source changes.

## Launch and browsing latency

### Measure launch priority with cold videos

Preparation now uses `Prepare.pause()` and collects the workers from `_process()`.

Record input-to-runner time and frame gaps on the cabinet with cold MP4s, a warm cache and an
artificially slow decoder. Confirm the next plan starts exactly once after a short game and
after exiting Inlane midway through a job, and that a restart recovers all completed
pictures. Accept when Start never waits for the slowest decode and a failed launch right
after stopping preparation still leaves the menu responsive.
Exit to PinballX still waits for `Prepare.stop()`. Bound the time spent waiting for
ffmpeg and make sure temporary frames are removed.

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
the pools. What remains is the measurement on a slow volume and, for 5,000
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

The cache holds up to 256 small and 12 large pictures. During play it drops other machines.
Measure the benefit of a byte limit in place of a picture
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

`Prepare` flattens a full-size image before testing a 48 × 48 sample. Measure peak memory
with concurrent 4K sources. A smaller intermediate image must preserve compositing onto
black before averaging. Shrinking straight colour channels first lets transparent white
pixels brighten an otherwise black picture. #67 tests both this case and partly
transparent light pixels through the real preparation path. Keep sparse arcade dots visible.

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

PR #28 separates arcade games from pinball tables and gives formerly empty keys
a stable value. A missing maker joins an identified family only if there is one candidate.
Ambiguous old favourites stay in the file until they can be assigned safely. Check real
collections for titles that differ only by an article, and for a changed maker on a later
import. Preserve intentional Bally, Midway and Williams matches.

Exercise an unknown maker with a 1995 table named Solo, then add and remove two lists
giving the same title and year different makers. Record the ID after each scan. Check that
a favourite and history follow the same machine without moving to a namesake. For #79 also
test two editions whose media names reduce to the same Windows spelling.

### Keep damaged local data recoverable

PR #18 validates current files, but the profile still has no user-facing recovery view. Add
an owner diagnostics page that lists malformed history, favourites, notes and picture
indexes, explains which file was preserved, and offers safe retry or open-folder actions.
Never delete a damaged file automatically or expose private paths in public captures.

### Preserve year-only metadata

`Titles.read` takes the year from “Blind Date (1985)” even without a maker. Removing
that distinction can combine machines that share a title. #73 covers the current rule
with and without a listed year. If a year is part of the actual title, verify the
specific entry against its catalogue before changing the general parser.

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

### Keep repeated clears on schedule

When `_next` is already null, a clear may still be counting down. Repeated null
notifications must leave the deadline alone. #65 checks this case and ordinary table
changes. Keep the same coverage when combining the empty-library retry and reel tests.

### Isolate temporary film frames

A shared `--pictures` folder may already contain `frame0.png` or `look0-01.jpg`.
A file name alone cannot establish ownership. Use a temporary directory per extraction
as in #83. Run two extractions with the same worker number and compare destinations.
Preserve #66's sentinel files on both online and offline scans. Verify cleanup after
failure and after success without sweeping loose files from the shared folder.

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

For #87, report a failed read without unlinking anything. Recheck the file before
rebuilding because a different worker may have replaced it. Preserve the last good
picture when the source cannot be read. Test a short-lived file lock separately from
persistent damage, and check whether a stale picture can still be shown when a genuine
blank replaces it. Count attempts across restarts.

### Choose video frames by system

`Prepare._frame` tests for a literal `MAME/` in the path. Pass the system classification
from the media scan and compare MAME, Mame, Arcade and AdvanceMAME with a pinball control.
Time the current 14 samples at three-second intervals against seeking. Compare visible
action in the chosen frames and time to Start before changing the preparation recipe.

### Cancel the idle changeover on any real input

Keep regression coverage for flippers, Tilt, Launch, the plunger and Start during a fade
and while the next pair of pictures loads. Test a slow backglass on the cabinet and confirm
that the play record names the machine that actually started.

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

A headless Godot 4.7.2 sample on a shared Mac took up to 73 ms for a missed search over
5,000 tables, up to 16 ms for a hit and up to 5 ms at 416 tables. Repeat on the cabinet.
Try computing `Titles.key()` once per title on catalogue load. Compare misses, partial
matches, accented letters and an order change. If the numbers justify it, profile the
per-character normalisation and the cost of building a per-view prefix index.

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

Consider adding a row per version with the program, note and last visit. Keep the
measured wrapping, 200% layout and reading order. Test many versions and long notes.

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

The Windows export embeds the icon and version resources from #23 and #27.
Check the result in the taskbar and Alt+Tab on the cabinet.

### Check the large-print frame and crowded corners

Compare the current square around a 2:3 picture with a portrait outline that follows
the playfield. Keep the amber focus visible on missing art. Render a favourite with a
note, a long alarm and a two-line title at both sizes. Check the note marker against
the star, the order underline against its text and the top edge when the alarm rises.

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

A strict half-height test leaves a blank drum at exactly half a step. Including both
edges draws two overlapping digits. Choose one digit at the tie. #90 switches to the
incoming digit there, while #62 waits until just after it. Test 0, just below half,
exactly half and just above, including 9 to 0.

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

- **Undo an order change.** Offer a short Exit route back to the previous order
  and table after a Launch tap. Clear it on the next action and check related jumps.
- **House card.** Try an optional cabinet name and one owner-written sentence on
  the idle glass. Test empty settings, long names and screen-reader output.
- **Skill shot.** Try a quiet cue over the three targets and a spring sound on
  release. Retain the same aim and release timing. Respect quiet hours. Compare a
  warning before Tilt with the current feedback under both flash and motion settings.
- **Progress and history.** Try counting prepared tables on the backglass reels
  from the first job. Compare a recent visit described as “yesterday” with its date
  using a fixed clock. Try counts of favourites or unplayed games in section headings.

## Build, release and documentation

### Keep every change checked

The combined workflow runs script checks, fixture preparation, the headless suites
and both Windows compilations on GitHub. The remaining work is to automate the tests
that need a display.

### Check the tagged Windows release

`.github/workflows/release.yml` already checks the tag against `project.godot` and
publishes a verified package. On the next ordinary release check the downloaded archive,
licences, checksums and version on Windows. Compare the pinned action versions in this
workflow with `checks.yml` before updating either.

### Mark the first design document as historical

Trivial. `docs/redesign/design.md` still lists the night print from 22:00 and the old enamel;
the README and how-it-works have the owner's later decisions. Say so above its colour and
motion tables.

### Guard the screenshot script

Trivial. `tests/shots.gd` aborts on an `after:` action before a table is open (`sheet.game` is
null). A guard, or a clear message, would make the script easier to use.

Use a different temporary directory per invocation in `tests/shots.gd`, `flash.gd` and
`windows.gd`. All three currently write test settings under `user://`. Interrupt one
run and make sure a second run sees no leftovers. Refresh the Details capture after
verifying the selected table in a real window.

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

- Run the windowed key suite on a virtual display and compare its event delivery with
  the headless routing tests. Check real devices separately.
- Make the headless harness flag Unicode parsing errors in source even when Godot exits
  successfully. Keep expected malformed-input diagnostics local to their fixtures.
- Point `docs/how-it-works.md` at the suites discovered by `tests/headless.sh`. #93
  separately marks the historical design.
- In Display, explain a disabled idle timer without requiring guests to understand
  the `after` setting. Check the Exit delay following a failed launch separately from
  a normal game ending.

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
