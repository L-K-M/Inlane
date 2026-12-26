# Inlane — Analysis and Future Work

Review of Inlane 0.6.1 (commit 42d9c9a). A Godot 4.7 virtual pinball cabinet frontend
with a native Windows runner. All of `src/` (~30 GDScript files), `native/runner.cpp`
(801 lines), `project.godot`, documentation, and the test suite were read in full.

This document contains high-quality, shovel-ready ideas for future work. Items marked
**Done** have been submitted as pull requests. Everything else is available for
implementation.

---

## Done (submitted as PRs)

| PR | Change | Files |
|----|--------|-------|
| #1 | Cache `Look.width()` results (bounded dictionary, cap 65536); binary search in `Look.fitted()` | `src/look.gd` |
| #2 | Track `_first_visible` cell incrementally in `wall.gd` `_process()`; `_draw()` starts from it; add `index >= cells.size()` guard to `_wanted()` | `src/wall.gd` |
| #3 | Add `_dimming` flag; only call `_dim()` from `_process()` when a dim animation is active | `src/app.gd` |
| #6 | Add `has_note` flag to `Game`; `Notes.has()` method; paper card icon on wall tiles for tables with owner notes | `src/game.gd`, `src/notes.gd`, `src/main.gd`, `src/wall.gd` |

---

## Remaining Performance Opportunities

### Glass backglass layout caching
**Files:** `src/glass.gd`, `_draw()`, `_draw_panel()`, `_draw_strip()`

The backglass redraws on every animation frame during bulb warm-up (~0.5s per table
change) and reel spins. Each redraw recomputes text layout: `Look.fitted()`,
`Look.clipped()`, `Look.width()` for title, maker, history, scores, and program list.
The layout only depends on the game, not on the animation frame.

**Approach:** Cache the computed layout (font sizes, clipped strings, positions) keyed
by game ID. Only re-measure when the game changes. The width cache (PR #1) makes
individual measurements cheap, but the layout logic itself (calling `fitted()`,
`clipped()`, `wrapped()`) still runs every frame. Separating layout computation from
drawing would eliminate this.

**Effort:** Medium. **Impact:** Medium.

### Console `_index()` result caching
**File:** `src/console.gd`, `_index()` (~line 70)

Called from `show_table()` on every wall movement. Does ~6 `Look.width()` calls plus
`Look.clipped()` and two `Look.fitted()` calls. With the width cache (PR #1) these are
cheap, but the result Dictionary is rebuilt every time. The inputs (`_names`, `_section`,
`_place`) only change when the section or position changes.

**Approach:** Cache the result keyed by `(section, place.x, place.y, names_hash)`.
Only recompute when the key changes.

**Effort:** Small. **Impact:** Low (diminished by PR #1).

### Console title caching
**File:** `src/console.gd`, `show_table()` (~line 52)

`_title = Look.title(...)` is computed on every table change. It only depends on
`game.title` and `game.favourite`. Could be cached per game ID.

**Effort:** Trivial. **Impact:** Low (diminished by PR #1).

### Art loader task polling
**File:** `src/art.gd`, `_process()` (~line 80)

Iterates all in-flight loading tasks (up to `AT_ONCE = 8`) every frame checking
`WorkerThreadPool.is_task_completed()`. Could use a signal-based approach or check
every Nth frame.

**Effort:** Small. **Impact:** Low (only 8 tasks).

---

## Remaining Bugs and Correctness

### `library.gd` `parse_date()` doesn't validate hour range
**File:** `src/library.gd`, `parse_date()` (~line 200)

Parses hour from the clock part but doesn't validate 0-23. An invalid hour like "25:00"
would produce a wrong Unix timestamp. In practice PinballX writes valid times, but
defensive validation would be cheap.

**Effort:** Trivial. **Impact:** Low.

### `main.gd` `_read_clock()` could use a timer
**File:** `src/main.gd`, `_process()` (~line 380)

`_read_clock()` is called every frame but early-returns if the minute hasn't changed.
Could be driven by a 1-second `Timer` node instead, reducing per-frame work.

**Effort:** Trivial. **Impact:** Low.

---

## Missing Features

### Keyboard letter jump in A-to-Z view
**Impact:** High. **Effort:** Medium.

Currently the only way to find a specific table among hundreds is to scroll with
flippers/spinner or jump by section with Tilt. On an attached keyboard, typing a letter
could jump directly to that letter's section in A-to-Z view. Typing multiple letters
quickly could prefix-search.

**Considerations:**
- The cabinet is primarily button-controlled; this is a power-user/owner feature
- Need to handle the existing keyboard input scheme (arrows, Tab, Backspace)
- Should not interfere with Shift flippers or other keyboard shortcuts
- Could be activated by holding a modifier or via a dedicated key

**Files to touch:** `src/main.gd` (`_input()`, `_key()`), possibly `src/app.gd`

### Note indicator on wall tiles — Done (PR #6)

### Backup/export favourites and history
**Impact:** Medium. **Effort:** Medium.

Favourites and play history are stored in `%APPDATA%\Inlane\`. There's no way to
export, backup, or transfer them to another cabinet.

**Approach:** Add a "Backup data" option in the Cabinet menu that writes a timestamped
copy to a known location (e.g., a `backups/` subfolder or a USB drive if present).

**Files to touch:** `src/leave.gd` (menu), `src/main.gd` (handler), `src/store.gd`,
`src/history.gd` (export logic)

### Details page with artwork
**Impact:** Low. **Effort:** Medium.

The Details view (`details.gd`) shows only text. Could show the table's backglass or
playfield image at the top, with text below. Or add a second page that shows artwork.

**Files to touch:** `src/details.gd`, `src/sheet.gd`

### Settings schedules editable in UI
**Impact:** Medium. **Effort:** Large.

Night hours, idle timers, and quiet hours are only configurable by editing
`settings.cfg` by hand. The Display menu only exposes text size, motion, and idle show
on/off.

**Approach:** Add schedule editing to the Display menu using hour-cycling controls
(press left/right to change hour, Start to confirm). Complex on a button-only interface.

**Files to touch:** `src/leave.gd`, `src/settings.gd`, `src/large.gd`

---

## Visual and UX Polish

### View transition crossfade
**Impact:** Medium. **Effort:** Small.

Switching wall views (My tables → A to Z → Decades → Makers → Ratings) via Launch is
instant. A brief 150-200ms crossfade would feel more polished.

**Considerations:**
- Must respect `reduced_motion` setting
- Should not trigger photosensitivity concerns (brief, one-time, low contrast)
- Could fade `wall.modulate.a` down and up during `show_view()`

**Files to touch:** `src/app.gd` (`show_view()`)

### Year on tiles in A-to-Z view
**Impact:** Low. **Effort:** Small.

In A-to-Z view, show the year on each tile (small, corner) to help distinguish remakes
(e.g., "Star Wars" 1980 vs 1992 vs 2015).

**Caveat:** The design philosophy is "one clear thing per tile." Adding more per-tile
info risks clutter. The year is already shown on the apron, backglass reels, and
Details page. Consider carefully whether this adds value or noise.

**Files to touch:** `src/wall.gd` (`_draw_tile()`)

---

## Novel / Delightful Ideas

### Table of the Day
**Impact:** Medium. **Effort:** Small.

Deterministically pick one table per day (seeded by date) and highlight it on the wall
with a special frame or badge. "Today's table: Medieval Madness." Encourages exploration
and gives the cabinet personality.

**Approach:**
- Seed: `hash(date_string + library_signature)` → pick index
- Show a small "TODAY" badge or distinct frame on the selected tile
- Optionally show on backglass during idle

**Files to touch:** `src/app.gd`, `src/wall.gd`, possibly `src/glass.gd`

### Attract mode high score chase
**Impact:** Medium. **Effort:** Large.

During idle, instead of just cycling through tables, show a "high score chase" —
display the top scores from the cabinet's history on the backglass, rotating through
tables that have recorded scores. Gives spectators something to watch and adds a
competitive social element.

**Files to touch:** `src/idle.gd`, `src/app.gd` (`show_off()`, `_line_up()`),
`src/glass.gd`

### Plunger force affects pick pool (wildcard zone)
**Impact:** Medium. **Effort:** Small.

Currently the plunger zones map to favourite/played/never-played pools. A harder pull
(beyond the current max) could pick from a "wildcard" pool — completely random from all
tables, including arcade games. Adds risk/reward to the plunger mechanic.

**Files to touch:** `src/plunger.gd` (`ZONES`), `src/app.gd` (`pools()`, `shoot()`),
`src/console.gd` (`_draw_pull()`)

### Sound theme packages
**Impact:** Low. **Effort:** Medium.

The sounds are generated by `tools/sounds.py`. Allow theme packs — e.g., "1960s EM",
"1990s DMD", "modern LED" — each with different chime/relay/knocker characters.
Selectable in settings.

**Files to touch:** `src/sound.gd`, `src/settings.gd`, `tools/sounds.py`

### Pinball passport — collection completion tracking
**Impact:** Medium. **Effort:** Medium.

Track which tables have been played and show completion statistics: "You've played 47
of 132 Williams tables." Display on the backglass during idle or in a dedicated
statistics view. Appeals to completionist players.

**Files to touch:** `src/history.gd`, `src/views.gd` (new view), `src/glass.gd`

### Konami code easter egg
**Impact:** Low. **Effort:** Small.

Up-Up-Down-Down-Left-Right-Left-Right on the trackball/d-pad unlocks a hidden feature
— maybe a secret table, a visual effect, or a sound package. Pure fun.

**Files to touch:** `src/main.gd` (`_input()`), `src/app.gd`

---

## Code Quality Strengths (preserve these)

1. **Excellent documentation culture** — Every file has a header comment; complex
   algorithms have detailed inline comments; `docs/` contains design rationale.
2. **Strong test coverage** — `tests/run.gd` (1750 lines, 2046 checks) plus dedicated
   tests for flash/photosensitivity, plunger physics, idle, settings, notes, Windows.
3. **Photosensitivity is first-class** — `calm.gdshader`, `Pace` enum, `tests/flash.gd`.
   This level of attention to photosensitive epilepsy prevention is rare.
4. **Accessibility built in** — Windows UI Automation (`access.gd`), large print mode,
   reduced motion, night mode, keyboard navigation.
5. **Named constants** — Magic numbers are mostly extracted (e.g., `HOLD_LAUNCH`,
   `ROLL`, `STRAIGHT`).
6. **Consistent GDScript typing** — Most variables have explicit types.

---

## Summary Table — Remaining Items by Impact/Effort

| # | Item | Type | Effort | Impact |
|---|------|------|--------|--------|
| 1 | Keyboard letter jump in A-to-Z | Feature | Medium | High |
| 2 | Glass backglass layout caching | Performance | Medium | Medium |
| 3 | View transition crossfade | Polish | Small | Medium |
| 4 | Backup/export favourites+history | Feature | Medium | Medium |
| 5 | Table of the Day | Delight | Small | Medium |
| 6 | Plunger wildcard zone | Delight | Small | Medium |
| 7 | Pinball passport | Delight | Medium | Medium |
| 8 | Settings schedules in UI | Feature | Large | Medium |
| 9 | Attract mode high score chase | Delight | Large | Medium |
| 10 | Console `_index()` caching | Performance | Small | Low |
| 11 | Console title caching | Performance | Trivial | Low |
| 12 | `parse_date()` hour validation | Bug | Trivial | Low |
| 13 | `_read_clock()` via timer | Performance | Trivial | Low |
| 14 | Year on tiles in A-to-Z | Visual | Small | Low |
| 15 | Details page with artwork | Feature | Medium | Low |
| 16 | Art loader task polling | Performance | Small | Low |
| 17 | Sound theme packages | Delight | Medium | Low |
| 18 | Konami code easter egg | Delight | Small | Low |
