# Implementation order and acceptance

Read the [design](README.md) first. This is planned work against 0.5.1. Priority balances frequency, consequence and effort. S means one local change, M crosses a few painters or input handlers, L needs coordinated state and device testing. Work top to bottom. Each row includes its tests. Accessibility is part of the release.

| Order | Impact / effort | Work and completion check |
|---|---|---|
| 1. Freeze evidence | High / S | Make the fixtures below permanent under tests. Capture both screens and record failing cases before editing. Import the project first. Keep real library files outside Git. |
| 2. Bound text | High / M | Add measured line and rectangle helpers in `src/look.gd`. Apply to `console.gd`, `glass.gd`, `sheet.gd`, `leave.gd` and `app.gd`. Replace the missing-art caption, bound alarms and restore safe action spacing. Pass the long title, no-art and two-line error cases. |
| 3. Fix the index | High / M | Replace `Console._visible_sections` and compact strip sizing with §6. Compute the visible model once from `show_sections` and `show_table`. Use `Wall.place()`, separate `note` and update `_draw_views`. Keep all five arrangements. Replace the old all-letters-fit assertion with destination, non-overlap and current-place tests. Run flash and rest checks. |
| 4. Make “Next” truthful | High / M | Add peer lookup in `views.gd`, one return location in `app.gd`, action visibility in `sheet.gd` and its legend in `console.gd`. Test the return contract below, especially the two appearances of a favourite. |
| 5. Clarify actions | High / M | Use one list of action IDs, labels, rectangles and enabled states for drawing, focus, input and accessibility. Implement the sheet footer, Details, busy and refusal copy and retries in `app.gd`, `sheet.gd` and `main.gd`. Keep `Launch.plan` diagnostics for logs. Roll back failed writes in `store.gd`. A second Start on a refused table remains harmless. |
| 6. Make both screens agree | Medium / M | In `glass.gd` let `_next` request textures only after debounce. Use the committed `_game` for digits, art, panel and strip. Preserve clock priority. Expose eligible pool counts from `App._line_up_shots` to `Console._draw_pull` and cancel on device loss in `main.gd`. Test stale loads and disconnection. |
| 7. Finish access and cabinet controls | High / L | Wire §7–8 through `settings.gd`, `idle.gd`, `leave.gd`, `main.gd` and the painters. Add semantic controls, 200% layout, motion and idle choices. Update shutdown navigation tests before touching the binding. Pass every path with audio muted and backglass absent. |
| 8. Verify and release | High / M | Run the full checks below. Update the root README, `docs/how-it-works.md`, captures and alt text, including the extra step to Power. Build and verify the Windows export. Record departures from this plan with evidence. |

## State contracts

**Related tables.** Use `library.games` after merging. For maker, compare nonempty corrected maker strings, case-insensitive, including machines in Others. For decade require a known year and equal `decade()`. Keep distinct IDs in the corresponding target wall's order. Skip the source ID, wrap once and hide the action if no peer exists. Cache both next IDs per machine when the library changes. Do not inspect files or re-run launch planning for every draw. Leave arcade entries available on the wall and excluded from random shots and idle rotation.

Before the first jump store `{view, section_name, game_id}` in memory. Call `show_view(target_view, peer)` before closing the sheet onto the new lit rectangle. Returning to Ratings restores the saved ID. Only a Launch reorder into Ratings resets to the top. Keep the original through further related jumps, wall movement, inspection, favourite edits, play and ordinary wake. Exit on a sheet still closes it. Exit on that wall restores the original occurrence and consumes the return. A second Exit opens Cabinet. Clear on a deliberate Launch reorder, completed random pick or Start taking the idle table. Cancelling a pull preserves it. Never persist it.

Restore by ID and section name, then ID anywhere in the original order, then first valid cell, then empty state. Resolve against the current library. Never restore a stale index, old screen position or title match. Call `let_go()` across transitions. Clear pending Launch presses and consume the triggering release so it cannot open Details, reorder or launch by accident. Handle in-flight and pull cancellation before checking for a saved return.

**Sheet and input.** Keep `Sheet.choices()` as the action source. Preserve by ID across rebuilds, fall back to PLAY or BACK. Handle Details before sheet actions, including up/down page changes. Tap Launch on the wall still reorders on release below 500 ms. Holding reaches full pull at 1500 ms. On the sheet only a short tap toggles Details. Guard busy, idle, modal and airborne states before delivery. Consume mapped events once, including click and assistive activation. Never forward menu input to a game. Leave `native/runner.cpp`, `src/launch.gd` command generation, real controller filtering, the 40 ms contact guard and Q handling intact.

**Settings.** Extend typed defaults with `[display] large_print=false`, `[idle] show=true` and `[input] shift_flippers=true`. Reuse `[motion] reduced`. Default to system preferences when no explicit display or motion value exists. Preserve unknown keys and existing schedules. Test immediate changes, restart and write failure. Suppress SHOW separately from SLEEP in `Idle.tick`. Keep `after=0` as the existing master disable and explain it beside the disabled setting. Insert Display before Power in visual order. Replace index arithmetic in `Leave.step` with per-page action lists. Power remains last with no wrap. Discard repeats through confirmation and after a request. Only the fake runner may receive a confirmed shutdown in automated testing.

## Evidence and fixtures

At the baseline the six headless suites reported **785 checks, zero assertion failures**. The windowed key test reported zero failures with a fully prepared synthetic fixture. With only one illustrated game its second idle assertion failed and seven more failures followed. Reproduce sparse media separately with deterministic candidate order and controlled arrivals. Exercise the five-second artwork timeout without depending on random picks. Distinguish an unmet fixture precondition from a product failure. The harness can exit successfully despite printed failures.

Headless `--prepare` finished the picture jobs but then logged nil access in `Main._read_clock` and `_rest`. In step 1 guard UI processing on the prepare-only path and smoke-test `godot --headless --path . -- --prepare --pinballx "$LIB" --pictures "$COPY"` on a disposable copy with source media. Baseline sound and key runs also reported resources in use at exit. Track these separately from the intentional malformed-config case in `tests/notes.gd`. These observations are local, with no physical player test.

| Fixture | Expected evidence |
|---|---|
| Synthetic wall | Generate 16 names per A–Z letter in an enabled Pinball FX3 list. Replace two F names with Fish Tales and “Farside Speedway and the Lost Machines of the Northern Coast Special Edition”. Give the latter International Amusement Workshop, 1992, a favourite and no pictures. With no other machine by that maker there is no maker command. Check the last word “Edition” on the glass and in Details. |
| Related return | Add Getaway by Williams. Give Fish Tales the same maker and an appearance in Favourites and Recently played. Jump from each occurrence and return to that occurrence. Remove a favourite before restoring. Repeat with 2, 3 and 4 machines per maker, tied titles with different years, a single available decade and a game in Others. |
| Bounds and recovery | Exercise 0, 1, 2 and 27 groups, 5,000 machines, 100 unbroken characters, accents, 30% longer labels, ratings without IPDB, arcade games, 0/1/4 playable versions and a long note. Fail favourite save then save another and reload. Verify no ghost favourite. Refuse launch, lose runner and refuse shutdown. No double requests. |
| Real inputs | Test each direction from every rendered action. Compare actual neighbours with rectangles. Tap, hold, reverse, spin, roll a row, lose focus while held, disconnect mid-pull. Check 0/1/2/3 pools, release and cancellation. Test 44 and 45 seconds of play. Verify one STARTING, one return and a working second launch. |
| Both displays | At 1080 × 1920 + 1920², rotated 1920 × 1080, 4K, desktop 540 × 960 + 720² and playfield alone, compare the same IDs and orders by day and night. Test 100% and 200%, reduced motion, muted sound, rapid A→B→C with B arriving last and an idle clock change. No mixed identity, overlapping controls or hidden focus. |

## Verification

Use an isolated test profile. Point `LIB` at a disposable PinballX fixture, `ART` at prepared artwork, `COPY` at a separate writable copy, and `OUT` at an empty directory outside Git. Use absolute paths. Keys and rest can prune cached art when source media is missing. Supply matching media and refresh COPY between runs. Use representative bright and dark art for flash tests. Identical placeholder images only exercise loading.

```sh
godot --headless --path . --import
for suite in run plunger idle settings sound notes; do
  godot --headless --path . -s "tests/$suite.gd" || exit 1
done
godot --path . -s tests/shots.gd -- "$LIB" "$ART" "$OUT" \
  "plunger launch go:farside shot:long start shot:sheet exit go:fish_t shot:fish exit stuck shot:error"
INLANE_TEST_LOG="$OUT/runner.log" godot --path . -s tests/keys.gd -- \
  --desktop --pinballx "$LIB" --pictures "$COPY" --runner "$PWD/tests/fake_runner.py"
godot --path . --fixed-fps 60 -s tests/flash.gd -- "$LIB" "$ART"
godot --path . -s tests/rest.gd -- --desktop --pinballx "$LIB" --pictures "$COPY"
```

- Extend `tests/shots.gd` for Details, Display, large print and explicit selection by ID. Its current `settle()` hides transition defects and it stubs launch checks. Use timed captures and `tests/keys.gd` with the fake runner as well. Update `tests/run.gd` cases `_section_strip`, `_app`, `_playing`, `_lamps`, `_shutdown`, `_sounding`, `_broken` and their equivalents in `keys.gd`. Retain the ordering, rating, quiet-hours and safe-cancel guarantees. Explicitly test Exit → three right taps → Start opens Display with zero shutdown requests. From a fresh Cabinet, four right taps and Start must reach Cancel. A repeated Start returns to the wall. Only a further right tap from Cancel and a fresh Start may issue one request.
- Fail any script error, FAIL line or nonzero failure count. Inspect exit warnings. Check measured glyph and control bounds and §5 contrast on rendered surfaces. Rest allows ≤2 frames in two seconds on the wall and sheet, ≤4 in attract/sleep. Verify no continuous redraw on the new pages.
- Keep the existing flash suite and its ≤25% worst-field project threshold. It samples only the upper 1552 px and averages over each run. Add separate full-apron, large-print and glass coverage using sliding one-second windows. Review general and saturated red changes against [WCAG 2.3.1](https://www.w3.org/TR/WCAG22/#three-flashes-or-below-threshold). Treat this as screening, never certification. Resolve regressions before release.
- Run `tools/build.sh` and inspect export output and the executable, PCK, runner and ffmpeg payload. Follow the repository's installation instructions. Confirm the cabinet is idle before replacing the menu. Preserve PinballX, Windows orientation and user data. Verify one real launch, Q, return, focus and both windows. Ask a first-time player to find a named machine, follow its maker and return without coaching. Record any wrong turn and test a regular’s spinner search at normal speed. Test Narrator and read the lowest line standing at the cabinet. Report anything unavailable. Never publish private paths, scores, histories or fixtures from the cabinet. Use invented data for public screenshots.

## Execution prompt

> Implement the Inlane cabinet index in [L-K-M/Inlane](https://github.com/L-K-M/Inlane). Update the checkout safely. Read docs/cabinet-index/README.md and docs/cabinet-index/implementation.md in full. The older docs/redesign plan is complete. Work through the eight rows in order, adding the specified tests and recording before/after evidence. Keep the real cabinet bindings, one entry per machine, two Starts, fast-scroll protections, runner protocol and PinballX data intact. Check failure output as well as exit codes. Verify access, flash, idle load and both displays. Follow the repository's build and installation instructions without interrupting play. Commit and push the tested work. Report commit IDs, evidence, deviations, installed or queued targets and unverified hardware checks.
