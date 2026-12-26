# Inlane · Future work

Inlane runs on a Windows pinball cabinet. A player should be able to walk up with a title in mind, light that machine in seconds, tell which version Start will play and find the way back without a keyboard. Start by timing [launch during picture preparation](#give-start-priority-over-artwork-preparation) and [the first plunger pull](#keep-the-first-plunger-pull-responsive). For a navigation project, compare [keyboard search](#jump-to-a-title-with-an-attached-keyboard) with [finding a game using the flippers](#find-a-title-with-a-few-flipper-taps).

This list covers open work. The [earlier review record](https://github.com/L-K-M/Inlane/blob/6524f9a189415dd1e280c1d2a622a401db231bad/ANALYSIS.md) retains the original estimates, submitted changes and file references. Check current main before taking an item. Several improvements to the same surfaces were proposed independently.

## What to preserve

- Keep one machine across versions, one PLAY action and two Starts from the wall. Program names belong on the sheet. Keep PinballX files read-only and the playfield usable by itself.
- Keep the cropped playfields, enamel apron, red location plate, amber focus and year reels. Borrow the quick navigation, legible hierarchy, predictable focus and recovery of a good desktop library. A standing player has flippers and a plunger.
- Preserve typed GDScript, named thresholds such as `HOLD_LAUNCH`, `ROLL` and `STRAIGHT`, file headers and explanations of subtle algorithms. Document changed behaviour alongside its tests.
- Follow [the cabinet design](docs/cabinet-index/README.md) and [test instructions](docs/how-it-works.md#development). At 0.6.1, `42d9c9a`, the main suite had 2,046 checks. Keep the dedicated plunger, idle, settings, sound, notes and native Windows tests. Use a disposable profile, generated art and a fake runner for launch and power tests.
- Exercise keyboard, Windows UI Automation, reduced motion, night mode and 100% and 200% layouts. Compare both screens at desktop scale and rotated 1080p. Keep `Pace`, `calm.gdshader`, both flash tests and the rest test. Record measured changes separately from hardware hypotheses.

## Launch and browsing latency

### Give Start priority over artwork preparation

In `src/main.gd`, `_play` calls `Prepare.stop` on the UI thread before sending the runner a launch. The workers in `src/prepare.gd` can be inside synchronous ffmpeg extraction, and stop also serializes the entire index. Record input-to-runner time and frame gaps with cold MP4s, a warm cache and an artificially slow decoder. Prototype pausing new assignments immediately and draining outstanding jobs off the input path. Preserve a single writer, resume exactly once after a short game, and handle menu exit midway. Accept when launch no longer waits for the slowest decode and a restart recovers all completed pictures.

### Keep the first plunger pull responsive

`App.pools` and `_line_up` call `_can_be_suggested` across the catalogue. `Main._refusal` constructs launch commands and can probe disk for every VPX file. Seven headless calls to `App.pools` on an M4 Max with Godot 4.7.2 gave these medians for synthetic unplayed machines, each with one version. The timing excludes rendering, input handling and actual Windows storage.

| Catalogue | 416 machines | 5,000 machines |
|---|---:|---:|
| FX3 with a configured executable | 1.66 ms | 20.10 ms |
| Visual Pinball with missing files | 2.95 ms | 36.88 ms |

Measure pull-to-highlight latency on a mixed cabinet and a slow volume. If it misses a frame, build availability incrementally from immutable inputs, refresh after failed starts and catalogue changes, and recheck on Play. Compare against a full scan for unavailable versions, favourites, repeat avoidance, an empty pool and recently restored files. Never put an invalid pick on the plate merely to meet a deadline.

### Refresh art already on display

`Main._process` forgets missing files after preparation, but an existing texture in `Art._ready_ones` can outlive replacement or removal of its source. Return affected file IDs and kinds from planning and preparation. Invalidate derived crops, logo shadows and exposure with their parents. Discard obsolete in-flight results and redraw only dependent surfaces. Test replacing a warm tile, deleting a backglass with no jobs left, and finishing an old read after a new one. The stationary selection should update without a restart and go quiet again.

### Measure backglass layout work during warm-up

Medium impact, medium effort. In `src/glass.gd`, profile `_draw_panel` and `_draw_strip` during bulb warm-up and reel movement. Even with a string-width cache, fitting, clipping and wrapping the title, maker, history, scores and programs can repeat each frame. Cache the final sizes, lines and positions for the displayed game. Invalidate on changed history, a late picture that changes the available area, or a changed fact. Compare wide, portrait and absent art during a rapid reversal. The old picture must never acquire the new year.

### Reuse apron measurements where players actually revisit them

Low impact. Count calls and hits in `src/console.gd` with any width cache enabled before adding storage. Measure a sustained run, a reversal and a return from a sheet separately.

- **Section plate, small effort.** `_index()` rebuilds a dictionary with roughly six widths, clipping and two fits. Test reusing results for section, place, count and a section-list revision or names hash. As place changes on most steps, prefer caching stable neighbour geometry if full-result hits are rare. Try four-digit counts, one section and a renamed maker.
- **Titles, trivial effort.** `show_table()` can reuse `Look.title` by ID, title, favourite state and available width. Keep the scanning face distinct. Compare before and after toggling the star on the longest title.

### Reduce polling only where profiling warrants it

Low impact. In `src/art.gd`, at most eight worker tasks need completion checks each frame. Compare a completion signal or less frequent polling with that baseline. Keep texture creation on the main thread, preserve the upload limit and avoid delaying the first visible tile. This is a small experiment.

In `src/main.gd`, `_read_clock()` reads the system clock per frame before checking the minute. A one-second timer is a trivial alternative. Refresh immediately at startup and on resume. Check the night transition, idle clock and a system clock change, including across midnight. Require the same quiet rest samples and unchanged sound schedules.

## Catalogue and launcher correctness

### Identify title collisions before changing persistent IDs

`Titles.key` drops all characters outside ASCII letters and digits after limited transliteration. `Library._add` also uses a missing maker as a wildcard. Try unrelated Japanese titles with the same year, an all-punctuation name and two real makers preceded by an unnamed record. Inspect membership, scores, notes, favourites and picture IDs with the input order reversed. Define a conservative identity fallback and a migration for existing favourite keys before changing grouping. Preserve intentional Bally/Midway/Williams matches and avoid silently copying a favourite to two machines.

### Verify process ownership before cleaning up a late launch

In `native/runner.cpp`, by-name detection and `stop_late` can include a pre-existing process or one manually opened within the next two minutes. Build an isolated Windows test with two instances of `tests/fake_game.cpp` sharing a basename. Decide how to recognize Steam handing off to an existing instance. Track launch-time ownership and fail safely on ambiguity. Verify Q, failed launch, retry and a delayed child, with the unrelated instance left running. Keep real games and other people's processes out of the test.

### Reject impossible play times from PinballX

Low impact, trivial effort. In `src/library.gd` check `parse_date()` before constructing a timestamp. Reject 25:00, minute 60, malformed numbers and impossible dates. Retain the supported day-first 24-hour and month-first AM/PM inputs. Add tests for noon, midnight, leap day and invalid dates. An invalid record should leave the machine eligible for Never played and preserve its favourite flag.

## Find, read and maintain the collection

### Jump to a title with an attached keyboard

High impact, medium effort for owners of large libraries. Add an explicit search key on the A to Z wall in `src/main.gd` and prefix selection in `src/app.gd`. A first letter seeks a populated section. Additional letters within a short interval narrow the title. Use the library's normalized sort keys. Reserve an explicit mode so Q and 1 can be typed without leaving or starting a machine. Keep immediate Shift flippers, Tilt, arrows, Tab and Backspace working in their usual contexts. Test repeated initials, a missing letter, no match, timeout, cancel, focus loss and both Shift settings.

### Find a title with a few flipper taps

Prototype a prefix chooser in A to Z for collections with hundreds of machines under one letter. Use only populated next letters, offer a way to accept the current prefix, and preserve the ordinary short Tilt jump. Compare a held-button entry against a visible action using real players, since holds already repeat. Keep a one-press cancel back to the exact original position. Test a numeric title, accented spelling, a repeated title across years, and a single remaining result. Measure presses and mistakes against the existing spinner and Tilt route before choosing a binding.

### Back up favourites and history

Medium impact, medium effort. Add a Cabinet action in `src/leave.gd` and a handler in `src/main.gd` backed by `store.gd` and `history.gd`. Write timestamped copies of the current profile into a known backups folder under `%APPDATA%\Inlane`. Consider a removable drive as an explicit destination for transfer. Never overwrite an earlier backup. Show the location on success or a recovery step on failure. Verify a round trip into a fresh profile, missing files, a full disk and interrupted writes.

### Set schedules with the cabinet buttons

Medium impact, large effort. Extend Display in `src/leave.gd`, `settings.gd` and `large.gd` with night and quiet hours, idle delay, interval and sleep. Show the active interval, cycle the focused value with left and right, confirm with Start and cancel with Exit. Make the meaning of equal endpoints, midnight crossing, zero timers and the minimum show interval visible. Test persistence, save failure, 200% text and returning to the original setting.

## Visual experiments

### Separate same-name machines at a glance

Low impact, small effort. In `src/wall.gd` try a corner year on A to Z tiles only when two distinct machines share a displayed title and the year helps distinguish them. Compare a remake beside its original against the current apron, Details and reel cues. Leave the favourite star clear, omit unknown years and remove the extra ink if players cannot choose faster.

### Compare a short sort transition

Medium impact, small effort. Prototype a 150–200 ms fade of the wall in `App.show_view` when Launch changes order. Keep the apron, focus and input immediate. Skip it entirely for reduced motion or repeated input, and restore modulation if Cabinet opens halfway. Check the existing brightness cap and both rapid movement tests. Reject the effect if it hides the destination, adds visible delay or causes idle redraws.

### Let a single-screen player inspect the backglass

Low impact, medium effort. In `src/details.gd` and `src/sheet.gd`, compare a separate artwork page with a space above the text for a backglass or playfield. Prefer a separate page if a picture would displace the note or the selected program. Show only real art, never reflow a page on a late arrival, and keep text and screen-reader order stable. Test missing images, portrait and wide pictures, 200% and Exit to the prior choice.

### Replace the repeated large-print title with useful information

With an unillustrated machine, `Large.wall` paints the same long name inside the amber frame and directly below. Try the year on the existing four reels or a measured rating with its source in the frame. Keep the full title below, avoid a made-up value for unrated and undated machines, and respect fast-scroll preview freezing. Compare Farside at 540 × 960 and rotated 1080p with a late image arrival. Re-run the rapid movement screen before adopting it.

### Check the physical cabinet from the player's position

Compare the bottom guide and score card in day and night modes on the rotated television, including overscan, reflections and 200% text. Try the real spinner, switch bounce and a plunger disconnect. With Narrator, check that a settled machine, a version change and a Details page each announce once. `Access.sync` currently appends the PLAY description to a prefix that already contains the program. Record actual speech before tuning that path. Keep cabinet photos and personal records private.

## Cabinet personality

### Table of the day

Medium impact, small effort. Pick one playable machine using the local date and a stable signature of sorted machine IDs in `src/app.gd`. Try a small “Today” mark or a distinct frame on the wall, or introduce it on the idle backglass. Preserve the unique amber focus and avoid starting a game automatically. Test repeat launches, midnight, catalogue changes, an empty pool and an offline cabinet.

### High score chase

Medium impact, large effort. In `src/idle.gd`, `App._line_up`, `show_off` and `src/glass.gd`, occasionally feature a machine with real recorded scores. Reveal the top entries with its art and title, preserving the ordinary unplayed rotation, the clock and wake behaviour. Omit empty slots. Test long initials and scores, no data, reduced motion and Start during a changeover.

### A wildcard plunger zone

Medium impact, small initial experiment. The current axis is clamped at full travel. Reserve a narrow final band inside that range in `src/plunger.gd` for an opt-in wildcard that can include playable arcade games. Show its label and eligible count before release in both layouts. Update `App.pools`, `shoot`, `Console._draw_pull` and the accessible description together. Check zone boundaries, eased cancellation, simulated Launch, bounce, duplicate exclusions and sparse pools. Preserve easy access to Never played.

### Pinball passport

Medium impact, medium effort. Count distinct machines played per maker or decade from the merged history. A spectator might see “47 of 132 Williams tables played” on the idle backglass, or the owner could open a progress view. Work in `src/history.gd`, `src/views.gd` and `src/glass.gd`. Count each machine once across versions and shortcuts, skip short visits and test a collection with no prior play.

### Sound packages by era

Low impact, medium effort. Generate variations on the existing relay, chime and knocker in `tools/sounds.py`. Compare 1960s electromechanical, 1990s dot-matrix and modern machines. Make a set selectable in `src/settings.gd` and `src/sound.gd` with the current sounds as fallback. Match perceived level and keep the sound tests, quiet schedule, mute and in-game silence intact.

### A hidden cabinet salute

Low impact, small effort. Try the classic up, up, down, down, left, right, left, right sequence through the existing trackball or arrow events in `Main._input`. Consider a brief reel flourish, alternate sound or a hidden table if one is explicitly configured. Limit detection to the wall, expire incomplete sequences, and never swallow movement or trigger a launch. Honour reduced motion and quiet hours. Test accidental activation during ordinary browsing before keeping it.

### Let a group play a three-machine league night

Explore a temporary three-stop route through the current section, with no duplicates, no changes to favourites and no automatic starts. Try a familiar machine, an unplayed one and a wildcard when the pool allows it. Use the backglass reels or the apron to show which stop is next. Always keep the normal two Starts and an obvious way to abandon the route. Verify tiny libraries, a failed launch, idle interruption and one-display operation. Ask players whether they prefer this to three independent plunger shots before adding permanent controls.
