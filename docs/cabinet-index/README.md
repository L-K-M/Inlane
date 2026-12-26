# Inlane cabinet index

See the [0.6.0 results and comparisons](evidence.md).

Design and implementation brief for the release after 0.5.1. Baseline [a63c5c1](https://github.com/L-K-M/Inlane/tree/a63c5c1). The [first redesign](../redesign/README.md) shipped. Its proposed patches and earlier brightness values are historical.

## 1. Classification

| Inference | Basis and limits |
|---|---|
| Platform | Windows x86-64 cabinet. The only [export](../../export_presets.cfg) is Windows. Cabinet status confirmed a sideways 1920 × 1080 main display and a 1920 × 1920 backglass. |
| Stack | [Godot 4.7](../../project.godot), GDScript and GL Compatibility, with a separate Windows runner. Source verified. Local measurements used 4.7.2 on macOS. |
| Audience and use | Assume a standing owner looking for a known machine, a guest choosing by artwork and friends watching the backglass. No interviews or timed trials. |
| Scale | Assume hundreds of machines, with several programs for some. The previous review used about 550. Library size and artwork coverage vary. |
| Brand | Treat the painted apron, two bundled type families, lamps, reels, English button names and owner-tested day/night print as constraints. No separate brand guide found. |
| Access | WCAG 2.2 AA applied to software, plus full cabinet and keyboard operation. Assume oblique viewing around 72 cm above the field and 135 cm from the glass. Distances, overscan and physical reach need checking. |
| Ambition | A permanent, unattended appliance. A visitor should be able to get from a lit table to a session with two Start presses and no setup. This is a design target. |
| Effects budget | Assume the current cost ceiling. Reuse the two existing shaders and cached art. No extra full-screen passes, always-on animation or disk work per browse step. No fresh cabinet GPU profile. |

**Category.** A library launcher for session-based virtual pinball and arcade games. The menu stays open between sessions. Its camera is fixed, looking straight down at the wall or one playfield, with a separate upright view for spectators. Each external game owns its camera, HUD, pause and audio.

**Interaction.** Index fingers tap or hold the side flippers to scan. Tilt jumps sections. A finger presses Start to inspect, then Start to play. Tap Launch to reorder, turn the spinner with fingertips or roll the trackball with the palm. Pull and release the plunger by hand to pick a table. Exit returns from play to the table, then to the wall. The hands stay off the glass. These actions and the one-entry-per-machine rule are the product's core.

## 2. Rendering budget

[Main](../../src/main.gd) places [App](../../src/app.gd) and the optional [Glass](../../src/glass.gd) in separate windows. Controls paint text and shapes in `_draw()`. [Art](../../src/art.gd) streams prepared textures. [InlaneRunner](../../native/runner.cpp) owns game processes. Static paint can sit unchanged for hours. A small animation that never ends costs more idle frames than a large one that stops.

| Allowed inventory | Why it fits |
|---|---|
| Print, fixed plates, lines, textured tiles, cached logo shadows, numbered drums | Bounded canvas draws. Cache measured strings and rectangles on data or size change. |
| Selection frame, image falloff, scroll, sheet expansion, alpha, plunger ball | Existing transforms and modulation. Each has a stopping condition. |
| Highlight compression with section sign, six backglass bulbs | Existing canvas shaders. Keep both outside text needed for an action. |
| Relays, chimes, reel, start and knocker | Existing short samples. Physical controls already supply tactile feedback. |

Exclude live blur, native glass, bloom and layered shadows. Screen copies and reduced edge contrast work against identifying a playfield. Exclude shader clocks, looping video and particles because they keep redrawing. Extra spring travel, parallax, shakes and inertial scrolling would carry selection past a detent. No verified haptic output, touch gestures or standard gamepad mapping.

## 3. Conventions

- Use [WCAG 2.2](https://www.w3.org/TR/WCAG22/) with [WCAG2ICT](https://www.w3.org/TR/wcag2ict-22/) for keyboard access, order, visible unobscured focus, text resizing, meaningful names, status, contrast and flash limits. Require 4.5:1 for every informative text size, 3:1 for essential boundaries, and 7:1 for core labels where feasible. Static swatches alone cannot establish conformance.
- Use Microsoft's game guidance on [text](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/101), [navigation](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/112), [focus](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/113) and [motion](https://learn.microsoft.com/en-us/gaming/accessibility/xbox-accessibility-guidelines/117). Check actual letter height from the player's position. Margins below are project values. No universal pinball safe zone was verified.
- [Visual Pinball's frontend](https://github.com/vpinball/vpinball/blob/master/docs/Frontend.md) supports flipper browsing. [VPinFE](https://github.com/vpinfe/vpinfe/wiki/Controls) separates browsing, jumping, selecting and backing out. Follow those conventions with [Inlane's bindings](../../README.md#controls). Launch already means sort or pull here.

## 4. Diagnosis

The wall shows which machine is lit. It is harder to tell where the next jump will land or how to get back.

| Evidence in 0.5.1 | What it suggests and what it costs |
|---|---|
| [Fish Tales wall](captures/before-fish-playfield.jpg), [Console](../../src/console.gd) | Two rows of red selections look like equivalent tabs. The bare “22 of 78” sits with machine facts. Picture preparation takes its place, just when a large library is hardest to scan. |
| [Sheet.choices](../../src/sheet.gd) and [Views._makers](../../src/views.gd) | “More by” is offered whenever a maker exists. Selecting it for a maker with one table landed on the same machine under “Others” next to a different maker. The promise is false and Exit opens the leave menu. |
| No-art render, [Glass._draw_panel](../../src/glass.gd) | A fixed 260 px fallback headline ran through history and into the year reels. The apron cut the same title mid-word. “No picture of this table” spent the largest available space explaining a missing asset. |
| [Open table](captures/before-table-playfield.jpg) | Three secondary actions look like clickable buttons. The only footer instruction explains Exit. A newcomer has to guess how to reach favourites or activate PLAY. |
| [Leave](../../src/leave.gd) and [Main._reason](../../src/main.gd) | “Leave Inlane?” also houses sound. A Windows error number gives a guest no next press. The two-line alarm ends at local y234 while choices begin at 204, a 30 px collision by construction. |
| [Glass._digits](../../src/glass.gd) | Reels read the pending machine before the picture and maker switch. A quick change can give the old machine the new year. This is a code finding, unmeasured on hardware. |

The first three findings use the checked-in captures and fresh Godot renders with 416 synthetic entries, including a 76-character title and a maker with one table. The last three combine source inspection and layout review. [Repeat the cases](implementation.md#evidence-and-fixtures) before editing.

## 5. Design system

**Direction.** Give the apron one fixed place to read where you are. Print the neighbouring sections beside their Tilt buttons. Keep the artwork wall, the single PLAY lamp and the year reels. Let a player follow another machine and return to the exact entry they left. The cost is losing the complete alphabet on the apron and adding one contextual meaning to Exit. The letter stays in one place even when the player spins through several sections.

All coordinates are logical px before rotation. Boxes use (x, y, width, height). Text y values use the cap centre in `Look.line`. Unmarked numeric values below are design decisions. Retained values come from [Look](../../src/look.gd) and the named painters.

### Type and spacing

| Token | Face, weight, size / line box | Replaces or preserves |
|---|---|---|
| `name.wall`, `name.sheet` | Barlow Condensed 700, 82/100 and 92/112 | Keep the machine larger than any neighbouring fact. Long titles use the bounded layout in §6. |
| `fact`, `origin` | Barlow Condensed 500 and 600, 38/48 on wall, 42/52 on sheet | Keep maker and year heavier to distinguish remakes. |
| `section`, `place`, `neighbour` | Barlow Condensed 600, 40/48, 36/44, 32/40 | Replace sliding names and detached numbers with one aligned index. |
| `order`, `key`, `guide` | Barlow Condensed 600, 36/44, 32/40, 34/42 | Keep button names distinct from actions. Raise 28–30 px key legends to 32. |
| `action`, `message` | Barlow Condensed 600, 40/48, minimum 32/40 | Replace 24 px labels with shorter text or a second line. |
| `wall.heading`, `play`, `shot` | Big Shoulders optical size 72, 800 at 68/84, 900 at 104/120 and 66/80 | Keep lamp lettering for destinations, play and pull zones. |
| `glass.title`, `maker`, `digit`, `score` | Big Shoulders 800, 170/204, 116/140, 190 in 176 px drum, 150/170 | Keep large, upright identification for companions. The drum clips rolling digits only. |
| `glass.detail` | Barlow Condensed 500, 62/80, minimum 48/60 | Keep history below the image and reduce the number of lines before reducing type. |

| Geometry token | Value | Purpose |
|---|---|---|
| `gap` | 4 outline offset, 8 between paired keys, 12 key to verb, 16 between choices or tiles, 24 between facts, 28 edge, 32 between groups, 64 before next section | A key sits closer to its action than to the next control. Retain the wall's four 244 × 366 tiles per row. |
| `corner` | 0 art, 4 paper, 6 index and alarm, 8 key, 10 choice, 14 reel housing | Reserve rounded shapes for objects with physical edges. |
| `depth` | 0 wall, 1 selected art, 2 apron, 3 sheet, 4 modal. Local order only. Dim wall to 40% for a modal. | One active layer. Suppress the underlying focus frame and input. No elevation shadows. |
| `focus` | Wall grows 12% with 6 px black and 10 px lamp strokes. Choice border 2 px idle (none on secondary sheet text), 7 px ink when selected with amber fill. | Size and contour carry focus without hue. The ink edge matters because amber alone is 1.50:1 on day enamel. |

### Colour

Use the existing semantic colours. Ratios are sRGB relative luminance at full opacity, rounded to two decimals. Each cell gives foreground / background and contrast. Recheck actual composites after shaders, especially over photographs and the shaded drum.

| Token and job | Day | Night |
|---|---|---|
| `letters/enamel` primary | #1A1815 / #B0AB9B · 7.71:1 | #EBE5D6 / #24211C · 12.76:1 |
| `letters/card` available action | #1A1815 / #BFBAAB · 9.13:1 | #EBE5D6 / #302C26 · 11.04:1 |
| `faint/enamel` secondary | #3F3B32 / #B0AB9B · 4.86:1 | #B5AE9D / #24211C · 7.26:1 |
| `red/enamel` hands and star | #80110D / #B0AB9B · 4.56:1 | #F2705F / #24211C · 5.54:1 |
| `white/here` current section | #FFFFFF / #A01B17 · 7.88:1 | #FFFFFF / #C93A30 · 5.08:1 |
| `here/enamel` boundary | #A01B17 / #B0AB9B · 3.43:1 | #C93A30 / #24211C · 3.16:1 |
| `key_letters/key_fill` hardware | #EAE7DC / #1A1815 · 14.31:1 | #1A1815 / #DCD8CB · 12.42:1 |
| `band/enamel` apron edge | #1C4690 / #B0AB9B · 3.93:1 | #4F86E0 / #24211C · 4.44:1 |
| `INK/FILL` choice, reversed with ! for error | #1A1815 / #FFC94D · 11.57:1 | Same |
| `BLUE/PAPER` owner instruction | #1F4FA3 / #CFCABC · 4.74:1 | Same |
| `LIT/BACK` upright title | #FFD98A / #0D0C0B · 14.47:1 | Same |
| `QUIET/BACK` upright facts | #B9B3A4 / #0D0C0B · 9.35:1 | Same |
| `TEXT/PANEL` fallback title | #F3EFE4 / #1D1B18 · 14.95:1 | Same |
| `INK/DRUM` flat drum | #1A1815 / #F2EFE6 · 15.41:1 | Same |

### Motion and effects

Costs are relative to the current renderer, per changed frame. Times are in ms. Use normalized time t in [0,1] and elapsed seconds s for exponentials. These tokens exhaust the inventory in §2.

| Token | Timing and curve | Cost and constraint |
|---|---|---|
| `print` | 0, step on input, including 3 px Launch depression | Low, text, rectangles and rules. Change position immediately. No number tween. |
| `art` | 0, static exposure and near/far modulation 0.94/0.62 | Low per visible tile, one cached shadow quad for logos. Preserve prepared art. |
| `focus.wall`, `scroll` | Start at ≥70% light, linear 111 for full range. Scroll approaches target by 1−exp(−16Δs) per frame, snap within 0.5 px | Low CPU, visible tiles redraw. Keep long-jump and rapid row snaps. Reduced motion snaps both focus and scroll. |
| `calm` | Linear 120 in, 240 out after 500 quiet. Keep [pace logic](../../src/app.gd), [cap](../../src/calm.gdshader) and [rush sign](../../src/wall.gd) at 0.60 opacity, 0.75 light | Medium, shader on wall art. Retain protection at every motion setting. The sign keeps the section near the player's gaze. The opaque index remains legible through the dimming. |
| `open` | 222 expand, 1−(1−t)³, reverse on close. Apron rises 60 px linearly over final third | Medium, blended tile/full texture. Reduced motion uses a 120 alpha fade at final size. |
| `dusk`, `ball` | Cubic out to 45% in 120, recover in 240 after 350 on cancellation. Ball rises 380 quadratic out, arches 240 quadratic Bézier, lands 380 bounce out | Low geometry, wall redraw during dim. Reduced motion snaps dimming and landing. Preserve the cancellation delay. |
| `glass`, `reel` | Wait 140 for settled selection. Cool exp(−s/0.060), warm 1−exp(−s/0.055), offsets 0/50/20/80/60/100. Advance digits linearly at 50 per digit | Highest pixel cost, existing six-bulb shader and four drums. Stop at current cutoffs. Reduced motion snaps both after debounce. |
| `idle`, `power` | Idle veil linear 250 out / 350 in, reduced 300 each. Power down 400, wake from failed shutdown or boot 600 cubic out | Low, veil quad or modulation. Reduced power changes snap. No perpetual glow. |
| `sound` | Native WAV envelopes. Relay 90, reel 60, chimes 900/1000/1100, knocker 220, start 1500 | Low, existing one-shots only. Ordinary steps stay silent. Keep mute and 22:00–08:00 quiet hours, including the explicit sound-on preview exception. |

## 6. Hierarchy by screen

### Wall and apron

Keep the wall above y1552, the 34 px central dip and the 368 px apron. Coordinates below are local to the apron. The [Fish Tales example](../wall.jpg) keeps the same data and two presses to play.

| Left hand | Fixed centre | Right hand |
|---|---|---|
| ◀ TILT　1980s | **1990s　22 of 78** | 2000s　TILT ▶ |

This is the printed strip on the apron. Draw the arrowheads as in `Look.key` and measure the gaps independently of the text.

| Before | After, in reading order | Reason |
|---|---|---|
| Title shrinks, then clips beside “START opens” | **Primary** at y82. Star when applicable at x52, title from x28 or 88 to x812. Reserve x836–1052 for `START` Open. Fit 82 down to 44, then two lines at 40/48 centred y74 and 122, using the facts space. | The exact action stays put while long names get a second line. |
| Count or preparation competes with facts | **Secondary** at y143. Origin, rating with source, then kind and history as space permits. When work runs, keep origin and show “Pictures 37%” at right using real completed jobs. Suppress this row for two-line titles. | Identity wins over background work. Every field remains available on inspection. |
| Moving alphabet or maker strip | **Location** after a 2 px rule at y173. At y212, left Tilt at x28, previous name x136–316, current red plate (332,182,416,60), next name x764–944, right Tilt ends x1052. Centre neighbours. Inside the plate use 12 px insets, 208 for section, 12 gap, 172 right-aligned for place. | Pair the button with its actual destination. The count always belongs to this section, including repeated favourites. |
| A second red plate | **Order** at y278. Keep `LAUNCH ▶` at x28. From x188 divide 864 px into five equal widths. Centre the existing order names, add a 4 px ink underline at y302 to the current name, text width + 12. | The red section label stays fixed. All five orders remain discoverable. |
| Long combined control sentence | **Guide** at y334. Retain side arrows. Pair “FLIPPERS CHOOSE A TABLE” with “PULL TO PICK ONE” if a plunger exists or “HOLD LAUNCH TO PICK ONE” otherwise. Use “GAME” for arcade entries. During a related jump replace the latter with `EXIT` Back to {order}. | The last line describes real hands and the current escape route. |

Measure the index with the shipped Barlow font. “Recently played” measures 201 px at 36 and “1,000 of 1,000” measures 168 px at 36 locally. Fit centre fields independently to 32. If any label will not fit, remove both neighbours and expand the plate to x140–940, allocating the extra width to the section first. Never abbreviate the count. Ellipsize only a remaining overlong label, expose the full value on the table's reading page. With two sections both directions lead to the same other section. With one, omit both keys and disable the jump. When a two-line name still overflows, ellipsize the last line and expose the full text in Details. Preserve Tilt wrap across nonempty sections.

### Table, play and return

| Before | After | Reason |
|---|---|---|
| Open sheet with one PLAY and three boxed actions | **Primary** stays at (28,1626,1024,132). Verb at x64, selected program after a 32 px gap. **Secondary** title at y1526, facts y1592, apron starts y1440. **Tertiary** actions span (28,1774,1024,76), gap 16. Print unselected actions on enamel with short 2 × 36 separators, outline and fill only the selected one. | One amber target tells the guest what Start will do. The secondary row stops resembling three touch targets. |
| Footer only says Exit | At y1882 distribute “Flippers choose”, `START` Select, `LAUNCH` Details and `EXIT` Wall in that order across x28–1052 with equal gaps. Retain both Tilt keys with version n of m only for multiple playable versions. | Explain the two presses needed for a favourite on the screen where they work. |
| “More by” or “More from” opens the source again | Offer “Next by Williams” and “Next from the 1990s” only with another match. Jump to the next exact peer on the ordinary Makers or Decades wall. A printed return instruction replaces the plunger hint until Exit or a deliberate new order. | Each promise produces a different machine. Returning does not require cycling five orders. |
| Missing picture caption or long title chopped | No art after fallbacks → typeset title at x60–1020 in y300–1100, Big Shoulders 800 at 144 down to 64, up to five measured lines. Long apron title → two 46/56 lines with 68 extra px taken upward. Use the reading page for remaining overflow. | A machine with no photo still has a name. Buttons never move below the safe area. |
| Generic busy text, then possible error code | Replace actions with STARTING, PLAYING or CLOSING at y1690. Use y1786 only for real guidance, e.g. “Pinball Arcade needs about a minute.” Show the existing Exit instruction while the runner handles it. Put errors in the facts slot, lifting the apron and note by 48 per extra line. | A slow external launch is distinguishable from a dead button. No fictitious progress. |
| Return depends on time played | Keep SHOOT AGAIN, duration and GAME OVER for successful visits ≥45 s. Shorter visits return to PLAY. Clear the previous game's word on departure. Preserve the 1,500 ms guard on Q/Escape. | The next person can tell a completed visit from a failed launch. |

### Other surfaces

| Surface and before | After, primary → secondary → tertiary | Reason |
|---|---|---|
| Backglass, old art with new digits during a change | Commit art, maker and year together. Keep 1920 × 1636 art or 1920 × 1080 for ratios ≥1.45. Wide picture gets title at y1216, history and up to three real scores starting y1372, 80 px pitch. Reserve y1660–1920 for reels, maker and sourced rating or state. | Spectators see one machine. No essential action depends on this display. |
| Bare backglass with unlimited title rows | Use a static replacement backglass. Fit title inside (90,120,1740,1080) at 260 down to 90, max five measured lines, vertically centred. Keep y1372 for history. Reduce type until both height and width fit, then ellipsize last line only if necessary. Suppress repeated “Never played” in the strip when already printed above. | Even a six-line source cannot run behind the reels. |
| Pull instruction describes three pools even when some are absent | Keep the three existing zones at y204, height 132, gap 16. Lead with “Release to pick a table” at y92. At y158 show `EXIT` Cancel and the actual eligible count for the lit pool. Show only populated zones, in existing order. | Players see what the pull can actually deliver, including one remaining choice. |
| “Leave Inlane?” also changes sound | “Cabinet” at y92. Context line y156. Stay here, Go to PinballX, Turn sound off/on, Display, Shut down PC at y204, height 132, width 192 each with 16 gaps. Use 32 px labels, 12 px side insets. Keep “Shut down the cabinet PC?” with Cancel first and “Shut down PC” second. Make the consequence explicit with “Windows will close all apps and turn off the PC.” | Display and sound become reachable with the same hardware. Only the power command asks to shut down. |
| Attract, sleep or empty library | Retain full table and clock at rest. Start takes the displayed machine, other input restores the wall. In sleep show only the dim clock and consume the first input. For no library show “PinballX could not be found” or “No tables enabled”, then the specific remedy and `EXIT` instruction. | Waking the cabinet cannot launch or power it off. An owner can tell configuration failure from an empty list. |

### Worked example · the misleading maker action

| Generic version in 0.5.1 | Replacement | Rationale |
|---|---|---|
| “More by Williams” whenever maker is set | “Next by Williams” only with ≥2 distinct machines. When the name overflows use “Same maker” and retain the maker in the facts. | Versions of one table cannot manufacture a recommendation. |
| Start keeps Fish Tales selected in Makers | For the test pair Fish Tales and Getaway, Start lights Getaway. | The verb predicts the next visible change. |
| Exit asks whether to leave Inlane | `EXIT` Back to A to Z → Fish Tales, F, same occurrence | The player can try a neighbour without losing a hunt through hundreds of tables. |

## 7. States and focus

The last visible layer owns input. There is no hover state. The captured mouse supplies relative movement and a left click means Start anywhere. Neither art nor printed legends accept coordinate clicks. Empty cells and hidden commands have no focus target.

| Component | Default and focus | Active or disabled | Loading or empty | Error and overflow |
|---|---|---|---|---|
| Wall, ratings and index | First populated group, one framed machine. Underlined order. | Step updates title, section and count together. Ratings opens at the top. Single section hides Tilt. | Show title while art loads. Fall back to logo, detail or dark name field. Omit unknown facts, keep unrated last. | Never block on a bad picture. Keep IPDB and PinballX groups distinct. Four tile lines max, then ellipsis. Full title in Details. |
| Sheet and version | PLAY, most recently played eligible version. Focused action alone is amber. | Tilt changes version and note and resets focus to PLAY. With ≤1 version hide Tilt. | Preserve tile until full art arrives. Zero playable versions → reason and Back to the wall first. | Failed retry keeps version. Revalidate if runner disappears. Two-line version text or abbreviated display plus version number and full Details. |
| Favourite and related actions | Show the next verb, hide missing peers. | Start toggles and holds focus by action ID. Update star immediately. | Synchronous local write. No waiting state. | On write failure restore both model and pending config value. “Favourite unchanged. Try again.” Shorten decade to “Same decade” when needed. |
| Details and owner note | Tap Launch on the open sheet for Details. Start on the first page. | Flippers or up/down change page. Stop at the ends. Exit or Launch closes to prior action and version. Start cannot play through it. | Omit absent facts. Empty note takes no space. | Bad note stays out. Card uses three lines at 40 down to 32. Show complete text, title, section, history, version and scores in Details. |
| Pull, flight and landing | Unlit until an eligible pull. Amber outlines the current zone. | Release selects only. Easing or Exit cancels. Any press in flight lands without acting again. | Empty pools disappear. With none, a hold shows “No playable pinball tables” until release. | Disconnect cancels the pull and restores the wall. Count only the eligible pool after exclusions. Fit labels to 32. |
| Launch and return | Focus stays with the busy status, then PLAY or SHOOT AGAIN. | Block repeats and background controls. Runner handles Q during play. | Show only real runner states. No score or history invented for a short visit. | For a retryable launch failure use “Game did not open. Press Start to retry.” For a missing file use “Table file missing. Choose another table.” Keep details in local logs. Never truncate the remedy. |
| Backglass | No focus. Selected machine or clock. | During a pending change keep the last coherent picture and facts. No controls while asleep. | Keep prior frame through debounce. If unresolved after 500 ms show the new text layout and its year. Late art may replace it only for that ID. | Bound every text region. Initials ellipsize before scores. Drop a row that cannot present the exact score. |
| Cabinet, Display and confirmation | Stay here, then last adjusted setting, Cancel on confirmation. | Clamp at ends. Submit once. Waiting removes choices and ignores input. | Waiting names the destination. No runner → retain current direct leave behavior. | Refused switch or shutdown → Stay here and inline reason. Save failure → “Changed until Inlane closes.” For two-line alarms grow apron upward 48 px with title and alarm, keep buttons fixed. |
| Idle, sleep and startup | No actionable selection in sleep. Wake restores the wall. | Suppress idle while busy, waiting for PinballX or the shutdown, or with held input. Details and menus close first (changed after 0.6.1, a forgotten menu kept the screen bright all night). | No candidate art → retain wall. No enabled entries → “Enable tables in PinballX, then restart Inlane.” | Missing setup → “Check the PinballX folder, then restart Inlane.” Keep full paths out of public captures. Exit opens Cabinet when available. |

**Movement.** On the wall, flipper taps cross rows and wrap at the ends. Holds and spinner steps stop at the ends. Trackball moves horizontally within a row and vertically to the nearest column. On the sheet the flippers and spinner traverse PLAY → favourite → maker → decade, skipping missing actions, clamped. On the sheet and wall, trackball and keyboard arrows use geometric neighbours, including nearest centre across rows. In large print use left/right in list order, with up/down inactive outside Details. At an edge without a neighbour, hold focus silently. Tilt remains previous/next section or version. The backglass never takes focus.

**Keyboard.** Keep 1/Enter for Start, Space for Launch, Ctrl/Alt for Tilt, Q/Escape for Exit and the two Shift flippers. Only Q leaves a running game. Tab moves forward in reading order on the active surface, Backspace reverses. Wall order is row-major. Sheet order is as above. Cabinet, Display and confirmation follow visual order. Tab cycles inside the sheet and Display. Clamp at the ends of the wall, Cabinet and shutdown confirmation. Details has one tab stop and uses the page keys above. Preserve Escape. Cabinet encoders send Shift as an immediate button press. Suppress Tab while Shift is down in this binding to avoid double steps. Add an attached-keyboard setting `[input] shift_flippers=false` to reserve Shift for normal Shift+Tab. Default true. Never delay a real flipper to detect a chord. Keep arrows usable in either mode. No new gamepad, touchscreen or hover dependency.

## 8. Cabinet details and accessibility

- **Fit.** Keep [Main.place](../../src/main.gd) at −90° on landscape with the top at Windows left. Centre uniform fit in portrait and on 4K. Keep meaningful text 28 px from playfield sides and ≥12 px from the foot. Arrow tips and art may bleed. Keep 90 px horizontal text inset on the square glass. Retest cropping on the TV. A missing second screen must cost no information or action.
- **Display.** Open a row of four 244 × 132 choices in Cabinet geometry. In order show Text 100% / 200%, Motion full / reduced, Idle show on / off, Done. Use 40 px labels, fitting to 32. Start changes the selected value immediately, preserving focus on that action. First entry focuses Text. Done or Exit returns to Display in Cabinet. Keep existing schedules. Turning off the show stops rotation without changing the configured sleep time. Honour an existing disabled idle timer. Follow Windows reduced animation and text enlargement preferences when available, mapping enlargement to the large layout. Verify detection on the exported build before claiming automatic support.
- **Large print.** Replace the dense grid with the selected machine's single image in y0–400 and an opaque apron below. Double the normal text sizes. Use x48–1032, title in y480–900, origin y920–1100, index y1120–1360, current order and commands y1380–1880. Omit neighbour previews. Keep the same underlying index, shortcuts and two Starts. Keep the focus frame around the single image. During fast movement replace rapid image swaps with the settled image once the existing calm interval ends. Keep position live. On sheets, pull and menus give the top 640 px to identity or question, the next 720 to the focused choice and its position, the rest to instructions. Show a single choice at a time with previous/next arrows. Wrap commands, move long facts to Details and use explicit ellipses on truncated titles. Duplicate all glass facts on the playfield in Details.
- **Reading.** Details fills the field with enamel. Use x60–1020, y120–1640, 42/54 body, 64/80 heading, doubled in large print. Include overflow text, the original note and the selected program even with one display. Break at words then grapheme boundaries. Paginate by measured height, no marquee. Reserve y1660–1880 for page n of m and Exit. Put overflow from a focused action in its description. For critical errors use the full question area before shortening a remedy.
- **Assistive technology.** Custom drawing needs semantic controls. Use [Godot Control accessibility properties](https://docs.godotengine.org/en/stable/classes/class_control.html#class-control-property-accessibility-name) for the active machine and present actions. Match their bounds after rotation, names, state, activation and focus to the same model. Suppress hidden layers and duplicate glass narration. Announce final selection after a 180 ms pause in rapid input, immediate errors and confirmation. Verify with Windows Narrator. Support here is unverified.
- **During play.** Preserve runner ownership. Do not cover game subtitles, scores or pause UI. There is no spoken menu dialogue to caption. Every meaningful sound has a visible counterpart. Display stays usable when silent. Night print begins at 20:00 independently of quiet hours.

## 9. Personality

Choose the first three. Each answers a question at the machine without another button, timer or soundtrack. The rest are deliberately out of scope.

| Idea | Decision and trade-off |
|---|---|
| 1. A fixed section window between the Tilt buttons | **Ship.** Replace the moving strip. The player can aim for a decade while the artwork moves. |
| 2. A printed way back after following a maker | **Ship.** Replace the lost starting place with one remembered entry and an Exit legend. |
| 3. A typeset backglass when the painting is missing | **Ship.** Replace the unbounded headline. A rare machine still gets a legible marquee. |
| 4. A score reel for the library position | Cut. It would displace the year and spin on every step. |
| 5. A personal high score on every tile | Cut. It would compete with comparable machine ratings. |
| 6. A separate chime for every decade | Cut. It would obscure the existing up/down section cue. |
| 7. A knocker on first play | Cut. It would reuse the sound for landing on an unplayed table. |
| 8. A second plunger shot to veto a pick | Cut. The existing free re-pull already does this. |
| 9. A rotating maker showcase | Cut. It would displace the idle bias toward unplayed machines. |
| 10. Twin-machine comparisons on the glass | Cut. Sharing the painting area halves recognition space. |
| 11. A coin tally for the evening | Cut. Visit history cannot tell us how many credits were used. |
| 12. A hold-both-flippers shortcut | Cut. It would introduce a timing and dexterity requirement on the two busiest controls. |

## 10. Delivery

Start with the [implementation order, fixtures, acceptance tests and execution prompt](implementation.md). The release should make the current machine, next action and way back legible even when art is missing or the same table occurs in more than one section.
