# Inlane redesign: the design

The reasoning, in the order it was done. [README.md](README.md) has the summary and the priorities, [work.md](work.md) the steps to build it.

Marks used below: **(inferred)** was concluded from the code or the machine and nobody confirmed it. **(unverified)** could not be checked from here.

## 0. Inferences, one line each

| What | Taken as |
|---|---|
| Stack | Godot 4.7.2, GDScript, OpenGL 3.3 Compatibility renderer, two windows, everything drawn by hand in `_draw`. Read from `project.godot` and `src/`. |
| Audience | The owner, who knows the tables, and guests at a party, who know none of them and get no introduction. **(inferred)** |
| Brand constraints | None. The name, the public-domain licence and the vocabulary of the controls (Start, Launch, Tilt, Exit) stay. **(inferred)** |
| Accessibility bar | WCAG 2.2 AA for contrast, stricter for flashing and for type size, because the main screen lies almost flat and fills most of the view. |
| Ambition | High for a hobby machine: it is a piece of furniture that people walk up to. |
| Effects budget | Large on the GPU (a desktop card runs 3D tables next to this menu), small in taste: an effect has to be something a pinball machine does. **(inferred)** |
| Viewing distance | Eyes 72 cm above the glass and 12 cm in front of it, table slope 4°, 135 cm to the backglass. All type sizes depend on this. **(inferred, not measured)** |
| Position of Start, Launch and Tilt | On the outside of the cabinet, not beside the screen, so the menu can only name them. **(inferred)** |

## 1. Classify

| | |
|---|---|
| Platform | A pinball cabinet. A playfield screen of 1080 × 1920 px (49 × 86 cm, 22.3 px/cm) lies almost flat at waist height, and a 1920 × 1920 backglass screen (48 × 48 cm, 40 px/cm) stands upright behind it. No touch, no pointer, no text entry. |
| Category | A launcher for a large library: about 550 tables. Browse, recognise, start, come back. |
| Most frequent action | Next table, previous table: a press or a hold with the **index fingers on the two flipper buttons**, one hand on each side of the cabinet, eyes on the middle of the playfield screen. |
| Second | Start, twice: open, play. |
| Rare | Change the order (Launch), jump (Tilt), leave (Exit). |

Three consequences:

1. The wall and the lit table decide everything. Text comes second, because people recognise a playfield before they read a title.
2. The two hands are at the sides and never on the screen. Anything drawn like an on-screen button is a lie about the hardware.
3. The backglass is seen by everybody in the room, also by those who are not playing. It is the sign of the place and not a detail page.

## 2. The stack and what it can render

Everything is redrawn only when something changes (`low_processor_mode`). That is worth keeping: the menu stands open for hours next to nothing else. So an effect is cheap here if it **stops**.

| Effect | Cost | Verdict |
|---|---|---|
| Rectangles, polygons, rounded plates (`StyleBoxFlat`), polylines | Negligible | **Use.** All print is made of them. |
| Text with embedded and variable fonts | Negligible. A new size costs one glyph upload | **Use** |
| Textured quads with colour modulation | About 24 tiles, 2 to 3 quads each | **Use** for light falling off across the wall |
| Prepared blur (logo shadow made once on a worker thread) | 0.4 ms and 15 kB per logo, measured on the development Mac | **Use** instead of a gradient over the picture |
| A canvas shader with uniforms set from the script | One pass over 1920 × 1636 px, six `exp` per pixel, only for the half second of a change | **Use** for the bulbs behind the backglass |
| A canvas shader that reads `TIME` | Forces continuous redraws, also when nothing moves | **Never.** Drive uniforms from `_process` |
| Audio (short generated samples) | Negligible, independent of redraws | **Use** |
| `BackBufferCopy`, screen-reading shaders, live blur, glass panels | Copies the screen. Blurs exactly what people want to recognise | Ruled out |
| Glow and HDR 2D | Work in Compatibility with limits. Bloom on a screen this close hides text edges | Ruled out |
| 2D lights with normal maps | Would need a normal map for every picture | Ruled out. The falloff is a number per tile |
| Particles, parallax, screen shake | Possible. They mean nothing in a menu | Ruled out. One steel ball is drawn as a textured quad |
| Video backgrounds | Two streams next to a wall of textures, and the files are not there for every table | Ruled out |

**Effect inventory.** Everything later comes from this list: `falloff`, `lamp frame`, `logo shadow`, `gloom` (with its `sign`), `bulbs`, `reels`, `apron rise`, `ball`, `dusk`, `fade` (a dark rectangle or a colour with less alpha, negligible) and `sound`.

## 3. The rulebook

No vendor publishes guidelines for a pinball cabinet, so the rules come from three places.

**What other cabinet menus do**, and players therefore expect:

| Convention | Source | Here |
|---|---|---|
| Flippers go to the previous and next table | [PinballY](http://mjrnet.org/pinscape/downloads/PinballY/Help/ButtonOptions.html), [VPinFE](https://github.com/vpinfe/vpinfe/wiki/Controls), [Visual Pinball 10.9](https://raw.githubusercontent.com/vpinball/vpinball/master/docs/Frontend.md) | Kept |
| A second pair of buttons jumps by a page or group | same | Tilt. This cabinet has no MagnaSave buttons |
| Start selects, Exit goes one step back | same | Kept |
| Launch Ball plays at once | PinballY, VPinFE | **Deviation, kept:** Launch changes the order. It has done so since the first version and is printed on the screen |
| Without input the menu shows random tables, after 60 s ([PinballX](https://wiki.gameex.com/PinballX_settings_-_Attract_Mode)) to 180 s (PinballY). The first press only ends that | [VPinFE settings](https://github.com/vpinfe/vpinfe/wiki/Settings-Reference), Visual Pinball | Adopted, 180 s |
| The analogue plunger chooses a table | No documented front end does it | New, see step 9 |

**What real machines did.** Checked against photographs of 1960s tables in the library and, where a link is given, against a source.

- The apron is painted steel over the ball trough and holds [cards with rules, scoring or price](https://en.wikipedia.org/wiki/Glossary_of_pinball_terms). Many of the 1960s aprons looked at are white or cream with red and blue print, an upper edge that dips to the drain, and the words "flipper buttons on side of cabinet" with arrows.
- "Game Over" is a [lamp that stays lit until the next game](http://www.pinrepair.com/em/index3.htm). Score reels [only turn forwards](http://www.pinrepair.com/em/index2.htm).
- Chime units have [three or four metal bars](http://www.pinrepair.com/em/index1.htm). The knocker announces a free game.
- **(unverified)** No source was found for original typefaces, exact reel colours, or how fast these bulbs warm up. Those values are chosen by eye and are marked as such.

**Numbers for eyes:**

- Letters of at least 16 arcminutes, 20 to 22 recommended ([ISO 9241-303](https://www.iso.org/standard/57992.html), quoted from secondary sources, the standard itself was not read). For slanted screens [one study](https://publications.waset.org/9999907.pdf) recommends 20 to 24.
- Contrast 4.5:1 for text and 3:1 for the edges of controls (WCAG 2.2, 1.4.3 and 1.4.11). Xbox asks for [the same](https://docs.xbox.com/build/game-principles/accessibility/xag-deep-dives/xag-102-contrast).
- At most three flashes a second, or less than a quarter of any 10° of the view ([WCAG 2.3.1](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold)). A flash is a pair of opposite changes of at least 10 % of full luminance with the darker side below 0.8.

What 22 arcminutes mean on this playfield screen, with the foreshortening of a flat screen and capitals of 0.7 em:

| Where | Font size needed |
|---|---|
| Top edge of the wall | 39 px |
| 200 px below it | 35 px |
| Middle of the wall | 24 px |
| Apron | 17 px |
| Backglass from the player's place | 49 px |
| Backglass from 2.5 m, 20 arcminutes | 83 px |

## 4. Diagnosis

The current version is clean and works. Most of it could belong to any media centre, though, and one part is harmful.

| Element | What it signals | What it costs the player |
|---|---|---|
| **A held flipper strobes the wall.** 10, 20, then 56 tables a second at full brightness | Nobody looked at it from the player's place | Up to 100 % of a 10° field flashes more than three times a second. The limit is 25 %. Real risk for people with photosensitive epilepsy, unpleasant for everybody |
| Outlined pills with small arrows for Start, Tilt and Launch | Keyboard hints of a web app | They look like buttons on the screen. The real ones are steel and plastic on the cabinet |
| Four different looks for "selected": white frame, white fill, white underline, filled box | Component defaults, one per widget | Each row has to be learned. "Where am I" and "what will Start do" look alike |
| Cool near-black with white as the main accent | Dark dashboard | Swap the logo and it is a video player. Nothing says pinball |
| `Williams 1992 · solid state · IPDB 8.0/10 · played 15 times` in one weight | Metadata row | Four facts of equal rank. The maker and year, which people use to place a table, do not lead |
| Opened table: up to four "Play in …" boxes and four more below | Card grid | The first thing a guest has to decide is which program to use. They cannot know, and it does not matter |
| Grey gradient over the lower half of every picture | Stock "text on image" recipe | Hides the flippers and the inlanes of about 460 playfields, which is the part that tells tables apart |
| Backglass: picture on top, headline, rows of text below | Product page | A fixed 1920 × 1330 zone fits neither the tall nor the wide pictures. On average 22 % of it stays empty |
| "Surprise me" as a sixth order | A feature that needed a place | It answers "pick one for me" with 550 shuffled tables |
| Source and score on every tile in Ratings, 28 px | Labels for completeness | At the top edge 28 px is 16 arcminutes, the bare minimum. The source is the same in a whole section |
| PinballX stars doubled and mixed with IPDB scores | A formula without a sanity check | One person's five stars become 10.0 and outrank the machines that hundreds of people rated |
| Nothing on the wall or below it mentions the flippers. Only the exit menu does | Written by somebody who knows | The most frequent control is the only one a guest has to guess |

## 5. Design system

**Idea: the menu is the machine's own apron and backglass.** There are two materials.

- **Print** is ink on enamelled steel. It says what something is and which real button does what.
- **Lamps** show what is happening now: the lit table, what Start will do, a lit word on the backglass.

Four signs replace the four kinds of "selected":

| Sign | Meaning |
|---|---|
| Letters on a **black plate** (by night a light plate) | A real button on the cabinet. Nothing else looks like this |
| **Red plate**, white letters | You are here |
| **Amber**, black letters, heavy frame | What Start will do |
| **Amber frame** around a picture | The lit table |

Why it suits this product: the apron is the one place where people have always looked for "how do I play this". It is where the machine has its cards, and the lower 368 px of the screen are 48 × 16.5 cm, close to the real thing. The trade-off: light enamel next to dark pictures is bright. That is why there is a night print, and why the brightness has to be judged on the cabinet.

*Not chosen:* a dark interface with better typography. It would be safer and would fix most of the table above, but it would still look like any launcher.

### Type

Barlow Condensed stays for everything printed. Its narrow letters suit a screen that is foreshortened, like the stretched letters painted on a road. **Big Shoulders** (OFL 1.1, a condensed gothic [drawn for the city of Chicago](https://github.com/xotypeco/big_shoulders)) is added for signs: section names, PLAY, lit words and the reels. Gottlieb, Williams and Bally all built in Chicago. That link is a nice reason and not evidence of period type.

| Role | Font | px | Used for | Replaces |
|---|---|---|---|---|
| `sign` | Big Shoulders 850 | up to 560, fitted | Section name during a fast run | nothing |
| `reel` | Big Shoulders 800 | 190 | Digits of the year or the time | year in a 66 px text row |
| `glass title` | Big Shoulders 800 | 170 (min 80) | Title under wide pictures | Barlow Bold 150 |
| `glass score` | Big Shoulders 800 | 150 | Rating on the backglass | Barlow Bold 106 |
| `glass name` | Big Shoulders 800 | 116 (min 50) | Maker on the backglass | part of a 66 px row |
| `action` | Big Shoulders 900 | 104 | PLAY, SHOOT AGAIN, STARTING | 52 px program name |
| `lit word` | Big Shoulders 900 | 92 | GAME OVER, NEVER PLAYED | text row |
| `title` | Barlow Bold | 92 opened, 82 wall (min 40) | Table title | 88, 76 |
| `heading` | Big Shoulders 800 | 68 (min 30) | Section on the wall | Barlow Bold 58 |
| `glass text` | Barlow Medium | 62 / 60 / 52 (min 45) | History, programs, kind, source | 66 and 58 (min 32 to 56) |
| `choice` | Barlow SemiBold | 40, exit menu 48 | Text in a choice | 26 to 52 |
| `label` | Barlow SemiBold | 40 / 36 / 34 | Sections, orders, hands | 38 / 36 / 34 |
| `score` | Barlow Bold | 44 | Rating on a tile | 28 + 35 |
| `fact` | Barlow Medium, first one SemiBold | 42 opened, 38 wall | Maker and year, kind, rating, history | 42, 38 with dots |
| `button` | Barlow SemiBold, capitals | 28 to 44 | Names of real buttons | 32 in a pill |

Smallest sizes with today's library: 24 px on the apron (needed: 17), 40 px at the top edge of the wall (needed: 39; names that stand in for a missing logo have 38), 45 px on the backglass (20 arcminutes from the player's place). What should be read from 2.5 m has at least 92 px. Exception: nine makers with long names shrink there, the longest to 54 px. The code allows smaller limits for libraries with longer names: 30 px for a heading, 40 px for a list of many programs.

### Spacing, radii, elevation

| Token | Value | Use |
|---|---|---|
| `margin` | 28 | Sides of the playfield screen |
| `gap` | 16 | Between tiles and between choices |
| `inner` | 12 / 24 | Inside plates, left and right of text |
| `row` | 60 to 68 | Between baselines of the apron's rows |
| `between` | 64 | Above a heading, more than below it, so that it belongs to what follows |
| `glass margin` | 90 | Sides of the backglass |
| `dip` | 34 wall, 44 opened | How far the apron's edge drops in the middle |
| Radius | 6 plates, 8 button plates, 10 choices, 14 reel frame | Stamped steel, not pills. Replaces 12 px and full pills |
| Elevation | none | Print has no shadows. Two things only stand above others: the lit tile (16 px black halo, 6 px black line, 10 px amber frame) and a logo on its playfield (`logo shadow`) |

### Colour

Static variables in `src/look.gd`, set by `Look.set_night()`. Contrast is computed with the WCAG formula and checked by `_contrast()` in `tests/run.gd`.

**Historical.** These are the colours as they were designed. At the cabinet the owner chose a darker day enamel, darker colours to go with it and another paper for the owner's note, and moved the night to 20:00. `src/look.gd` has the values in force, [README.md](README.md#what-the-owner-decided-at-the-cabinet) the decisions, and the [cabinet index](../cabinet-index/README.md#5-design-system) the contrast of each pair.

| Token | Day | Night | Role | Contrast day / night |
|---|---|---|---|---|
| `enamel` | `#dcd8cb` | `#24211c` | Apron, reel frame | |
| `card` | `#eae7dc` | `#302c26` | A choice that is not lit | |
| `letters` | `#1a1815` | `#ebe5d6` | Main print | 12.4 / 12.8 on enamel |
| `faint` | `#5a564c` | `#b5ae9d` | Second-rank print | 5.1 / 7.3 on enamel |
| `red` | `#b3201b` | `#f2705f` | Arrows, favourite star on the apron | 4.7 / 5.5 on enamel |
| `here` | `#b3201b` | `#c93a30` | "You are here", white letters | 6.7 / 5.1 for the letters, 4.7 / 3.2 for the plate |
| `band` | `#1f4fa3` | `#4f86e0` | Edge of the apron, decoration | 5.4 / 4.4 |
| `key_fill`, `key_letters` | `#1a1815`, `#eae7dc` | `#dcd8cb`, `#1a1815` | Names of real buttons | 14.3 / 12.4 |

| Constant | Value | Role | Contrast |
|---|---|---|---|
| `FILL` | `#ffc94d` | What Start will do | 11.6 under `INK`. On day enamel only 1.1, so it always has a 7 px `INK` frame (12.4) |
| `INK` | `#1a1815` | Letters on lit things, alarms | |
| `LIT` | `#ffd98a` | Lit words and frames in the dark | 14.5 on `BACK` |
| `TEXT` | `#f3efe4` | Headings that are not lit | 17.0 |
| `QUIET` | `#b9b3a4` | Second-rank text in the dark | 9.4 |
| `BACK` | `#0d0c0b` | Behind the pictures. Warm, where `#101113` was cool | |
| `PANEL` | `#1d1b18` | Tile without a picture | |
| `PAPER`, `BLUE` | `#eae7dc`, `#1f4fa3` | The owner's note | 6.3 |
| `DRUM` | `#f2efe6` | Score reels | 15.4 under `INK` |
| `STAR` | `#ffc94d` | Favourite on the wall, with a dark outline | |

Red means a place, so a problem cannot be red as well. It is amber on an ink plate with an exclamation mark, and therefore not told by colour alone.

Why a night print and not a dimmer: dimmed to 80 %, `faint` and `red` fall to 4.3 and 4.0. Dimmed to 55 %, even `letters` fall to 4.3. The night print's enamel gives off about 1/45 of the light of the day's (relative luminance 0.015 against 0.686) and passes everywhere.

### Motion and effects

**Historical.** The row for fast steps changed most: the wall keeps sliding, only the brightest parts of the pictures are toned down, and the section sign appears above eight tables a second. `PAUSE`, `SPIN_GAP`, `QUICK`, `FAST` and `WILD` in `src/app.gd` and `GLOOM`, `BRIGHTEST`, `FRAME` and `SIGN` in `src/wall.gd` have the numbers in force. [README.md](README.md#what-differs-from-the-plan) lists every departure.

| Token | What moves | Duration and curve | Effect | Cost | With reduced motion |
|---|---|---|---|---|---|
| `step` | Light moves to the next tile | On at 70 % at once, full after 33 ms, old tile fades in 110 ms, linear | `falloff`, `lamp frame` | 24 tiles redrawn | At once |
| `scroll` | The wall follows | Exponential, time constant 62 ms | none | same | At once |
| `gloom` | The wall darkens during fast steps | 120 ms in, 240 ms out, linear | `gloom`, `sign` | Modulation, one text | Same, it protects |
| `open` | A tile grows into the table, the apron rises 60 px | 222 ms, cubic out | `apron rise` | One large quad | Fade, 120 ms |
| `bulbs` | The backglass goes out and comes on again, bulb by bulb, first reddish, then white | Out: 140 ms (time constant 60 ms, until 10 %). On: 330 ms (time constant 55 ms each, the last one starts after 100 ms) | `bulbs` | One shader pass per frame while it changes | At once |
| `reels` | The year rolls forward | 20 digits a second, at most 450 ms | `reels` | 8 glyphs, 8 gradients | At once |
| `settle` | The backglass waits before it follows | 140 ms without a step | none | none | Same |
| `shot` | The ball flies to a table | 1000 ms, see step 9 | `ball`, `dusk` | One quad and the wall | No ball, `step` only |
| `lamps on`, `lamps out` | Start of the menu, shutdown | 600 ms, 400 ms, cubic out | `dusk`, `bulbs` | same | At once |
| `swap` | Another table in idle mode | 250 ms out, 350 ms in, linear | `fade`, `bulbs` | Two quads | The same through black, 300 ms each |

Real reels are slower: five steps take about two seconds. 20 digits a second is a deliberate exception so that the year never lags behind a decision. The bulbs' times are chosen by eye **(unverified)**.

## 6. Hierarchy and chunking

| Screen | First | Second | Third, or only on demand |
|---|---|---|---|
| Wall | The lit table | Its neighbours, the section heading | Counts. Title and facts repeat below for reading |
| Apron on the wall | Title, `START opens` | Maker and year, then the other facts | `TILT` sections, `LAUNCH` orders, position in the section |
| Opened table | The playfield, then **PLAY** | Favourite, more by this maker, more from this decade | The program and its version, changed with Tilt |
| Backglass | The artwork | Year on the reels, maker | Rating or a lit word, kind, history. With wide artwork also title, programs, scores |
| Exit | The question | Three choices (four with sound), the safe one is lit | A second question before shutting down |

What moves out of the way, and how to reach it:

- **Program choice.** One PLAY with the version played last. If there are several, the plate says "version 1 of 3" next to the two Tilt plates.
- **"Back to the wall"** is no longer a choice. `EXIT back to the wall` is printed. It returns as a choice only if a table cannot be started, so that pressing Start twice stays harmless.
- **Kind and history** leave the facts row when it is too long, in that order. This affects 12 of about 550 tables. The backglass still shows them.
- **Source of a rating** is in the section heading and on the apron, not on every tile.

## 7. States

| State | Wall and apron | Opened table | Exit menu | Backglass |
|---|---|---|---|---|
| Default | Tiles at 94 to 62 % light, falling off from the lit one | PLAY lit | "Stay here" lit | Lit artwork, reels |
| Focus | Amber frame, tile 12 % larger, full light | Amber plate with a 7 px frame | same | Follows after 140 ms |
| Active (pressed) | The light moves within the same frame. While Launch is held its plate sinks by 3 px | PLAY becomes STARTING at once | "Shutting down PC" | |
| Disabled | An order with a single section shows no Tilt plates (except "Surprise me", until it goes) | No PLAY. The reason on an ink plate, "Back to the wall" lit | | |
| Loading | Name on the panel colour until the picture is there. "Preparing pictures, 40%" takes the place of "3 of 72" | The small picture, enlarged, until the large one is there | "This takes a moment." | Stays dark until the picture is there, then the bulbs come on |
| Empty | No empty sections. No library: the reason in 60 px and "Press the exit button to leave." | "No picture of this table" | | Title in 260 px |
| Error | | Amber on ink, two rows, the apron grows upwards. PLAY stays lit for another try | Reason in the text row, "Stay here" lit | |
| Overflow | Titles shrink to 40 px and are cut off after that (none is today). Long lists of makers scroll as whole names | Notes and reasons wrap | | Titles shrink to 80 px, names to 50 px |
| Fast run | Gloom, then the section name up to 560 px high. The apron keeps up | | | Waits |
| Idle | Another table, life-size, `START opens this table` | | | Its artwork, the time on the reels, GAME OVER |
| Asleep | Dark | | | The time, at a quarter of the light |
| After a game | | "You played 14 minutes." and SHOOT AGAIN | | GAME OVER |

**Focus with buttons only.** There are two directions almost everywhere, because that is what two flippers can do.

| Where | Flippers, spinner | Tilt | Trackball up, down | Start | Launch | Exit |
|---|---|---|---|---|---|---|
| Wall | Previous, next table, on into the next row. A single press goes round at the ends, holding stops there | Previous, next section, also while held | Row above, below | Open | Next order | Exit menu |
| Opened table | Through PLAY and the three choices, stops at the ends | Previous, next version, goes round | Between PLAY and the choices | Do the lit one | nothing | Wall, same table |
| Starting, playing | Belong to the game | same | same | same | same | Ends the game |
| Exit menu | Through the choices, stops at the ends | nothing | nothing | Do it | nothing | Back |
| Idle | Back to the wall at the old place | same | same | Opens the table shown | same | same |

**Fast steps.** One rule for every control: steps less than 0.35 s apart make a run. From the fourth step of a run the wall has 60 % brightness. One longer pause ends the run and brings the light back. If the steps are less than 0.14 s apart, or a second jump follows within half a second, it drops to 33 % and the section name lights up. A held flipper goes 7 tables a second for the first second (was 10), then 20, then 56 as before. Measured with `tests/flash.gd` as the share of the worst 10° field that flashes more than three times a second, limit 25 %:

| | Held, slow | Held, fast | Held, fastest | Tilt | Tapping | Spinner | Spinner, hard | Launch |
|---|---|---|---|---|---|---|---|---|
| Today | 66 % | 100 % | 100 % | 89 % | 5 % | 66 % | 100 % | 0 % |
| New | 4 % | 0 % | 0 % | 1 % | 0 % | 0 % | 0 % | 0 % |

Tapping is five steps a second, the spinner 8.6 and 20, Launch four presses. Today Tilt does not repeat, so for that row the script pressed it five times a second instead of holding it. This is our own check after WCAG 2.3.1. It is not a certified analysis like Harding's. It only covers the A to Z order and assumes the viewing distance from step 0.

**Gestures, haptics, reach.** There is no touch and no haptic motor that the menu controls. The flipper buttons are under the fingers all the time, so everything frequent is on them. Two controls need a hand to leave the flippers: the trackball and the plunger. Neither is needed for anything.

## 8. The cabinet in particular

- **Bezel and lockbar.** The lower edge of the picture is nearest to the player and may be covered by the lockbar **(unverified)**. The lowest row holds nothing that is needed: the red line about the flippers, `EXIT back to the wall` when opened. Check on the cabinet that both can be read.
- **Rotation.** The playfield screen is landscape and lies on its side. `Main.place()` turns the canvas. Nothing here depends on it.
- **Two windows.** The backglass window cannot take the focus. All input goes to the playfield window.
- **Nothing on the screen can be touched**, so there is no hover, no pointer target and no scroll bar.
- **It runs for hours.** Idle mode changes the picture every 45 s and everything goes dark after 45 minutes. That protects the panels, and the menu uses almost no power between changes.
- **It is a shared machine.** No names, no settings screen, no account. The owner's settings are in a file.
- **Exit is also the button that ends games**, so it can be pressed by accident right after a game. The 1.5 s in which it is ignored stays.
- **Worn Start contacts** stay filtered as today (40 ms).

## 9. Personality

A dozen ideas, each checked against three questions: would a pinball machine do this, does it help to choose or start, and does it survive the hundredth time?

| # | Idea | Verdict |
|---|---|---|
| 1 | **Shoot for a table.** Pull the real plunger and let go. A ball flies up the right side, over the arch and lands on a table: a short pull picks a favourite, a longer one a table played before, a full one a table nobody has tried | **Yes, the signature.** It replaces "Surprise me", no documented cabinet menu has it, and it makes the oldest control on the machine do something |
| 2 | **The cabinet dresses up.** After three minutes both screens become one real machine, life-size, another one every 45 s | **Yes.** It is what the room sees most of the time |
| 3 | **The year on score reels**, rolling as you walk through the decades | **Yes.** It gives the year a rank. Guests will look for the year they were born |
| 4 | **Lamps.** The backglass comes on bulb by bulb, and goes out when the PC is shut down | **Yes,** as the one transition of the backglass |
| 5 | **GAME OVER and SHOOT AGAIN** after a game, with the time played | **Yes.** Playing again is the likeliest wish, and it is one press away |
| 6 | **Owner's cards** taped to the glass: "Takes 40 seconds to load. Then press Start." | **Yes.** A handwritten card is familiar from arcades, and it solves a real problem of some tables |
| 7 | **Electromechanical sounds:** chimes for sections, a relay, a knocker for a table nobody has tried | **Yes, quietly.** Off at night and with a switch in the exit menu |
| 8 | A match number at the end, like the free-game lottery | No. Rewards nothing real |
| 9 | TILT on the backglass if somebody shoves the cabinet | No. Fun twice, and it blocks the menu |
| 10 | Light in the colour of the decade | No. Falsifies the artwork |
| 11 | A credit counter that goes up with every game | No. One more number without a use |
| 12 | A party scoreboard with guests' names | No. The scores belong to the games, and typing with two flippers is a chore |

1 to 7 share one thought: *the menu behaves like the machine it is built into.* Together with the print they answer the question "would this look right on somebody else's cabinet menu?" with no.

### The ball

| Time | Path (canvas coordinates, ball radius 22 px) |
|---|---|
| Pulling | The apron shows three plates, the one that would be shot for is lit. The wall has 45 % light |
| 0 to 380 ms | From (1056, 1560) up the right side to (1056, 150), quadratic out |
| 380 to 620 ms | Over the arch: quadratic Bézier with the control point (halfway to the target, −60), ends above the target at y = 150 |
| 620 to 1000 ms | Down to the middle of the target, bounce out |
| 1000 ms | The target lights up as with `step`, the wall gets its light back within 240 ms |

The wall jumps to the target's section at 0 ms while it is dark. That is a single change and no strobe. Any press during the flight only ends it. The table is then lit but not opened, so another shot costs nothing.

If a pool is empty its plate is missing and the others share the width. Arcade games, tables that cannot be started, the current table and the last ten shots are left out. **Without a plunger**, holding Launch pulls: after 0.5 s the plates appear, after 1.5 s it is fully pulled, letting go shoots.

## 10. Screens, before and after

Pictures: [wall](wall.jpg), [opened table](table.jpg), [backglass](backglass.jpg), [backglass variants](backglass-more.jpg), [states](states.jpg), [problems and ratings](problems.jpg), [night](night.jpg). They were rendered before the work began, with invented play data. The light apron has become darker since, see [README.md](README.md#what-the-owner-decided-at-the-cabinet).

### Wall

| | Before | After | Why it is better here |
|---|---|---|---|
| Light | All tiles at 72 % | 94 % next to the lit one, 64 % three tiles away, 62 % from the fourth | The eye finds the place without a brighter frame, and the neighbours, which are the next choice, can be judged |
| Lit tile | 7 px white frame | 10 px amber frame, 6 px black line | White vanishes on white playfields. Amber with black does not |
| Logo | On a grey gradient | On a shadow in its own shape | The lower playfield stays visible |
| Heading | 58 px, count 34 px | 68 px, amber when you are in it, count 40 px | Above the size the top edge needs |
| Rating | "IPDB" 28 px + score 35 px | Score alone, 44 px | Comparable at the top edge |
| Ratings order | Stars mixed in | IPDB from 9 down, then "PinballX stars", then "Unrated" | One person's stars no longer lead |

### Apron

| | Before | After | Why it is better here |
|---|---|---|---|
| Ground | Near-black with a slightly lighter band | Enamel with a dip and a blue band | Separates *what* from *how* without boxes |
| Title | 76 px | 82 px, `START opens` beside it | The name leads the apron. Start says what it does |
| Facts | One weight with dots | Maker and year bold, others lighter, no dots | The fact that places a table leads |
| Sections | White box | Red plate | One meaning for one sign |
| Orders | White underline | Red plate | same |
| Flippers | Not mentioned | "FLIPPER BUTTONS CHOOSE A TABLE" with arrows to both sides, later also "THE PLUNGER PICKS ONE" | A guest can start without help |

### Opened table

| | Before | After | Why it is better here |
|---|---|---|---|
| Choices | Up to 4 + 4 boxes | PLAY and three | Start twice still plays. Nothing to decide for a guest |
| Program | Eight words in boxes | "in Pinball Arcade", `TILT` "version 2 of 3" | Still there for those who care |
| Tilt | Moves between the rows | Changes the version | It did nothing that the flippers could not do |
| Edge of the apron | y = 1424, the picture fades out from 1254 | y = 1440 at the sides, 1484 in the middle, hard edge | 186 px more of the playfield at full strength, and that is where the flippers are |
| Starting | "Starting" 76 px | STARTING 104 px and `EXIT ends the game and brings you back here` | The same promise as today, but readable while the screen changes, and with the name of the button |

### Backglass

| | Before | After | Why it is better here |
|---|---|---|---|
| Picture zone | 1920 × 1330 for all | 1920 × 1636 for tall pictures (ratio below 1.45), 1920 × 1080 for wide ones | The tall pictures of the library cover 1.43 times the area on average (a square one 1.51, one at the limit 1.0). The wide ones stay the same on average (0.99), because most are 1.7 or wider. The few between 1.45 and 1.7 lose up to a third and get the title and scores for it |
| Title | 150 px below the picture | Only below wide pictures. Tall backglasses carry it in the artwork | No repetition |
| Year | In a text row | Four reels, 176 px high | Readable from across the room |
| Rating | 106 px | 150 px, or the lit words NEVER PLAYED | An unrated table has something to say, too |
| Change | Fade | Bulbs | It looks like a machine being switched on, and the short dark hides that the picture has to be loaded |

### Exit menu

Same content, order and safe defaults. It lies on the apron, the lit choice is amber, and a failure appears in the text row. Package 10 adds a fourth choice, "Turn sound off", between "Go to PinballX" and "Shut down PC".

### One element in detail

The weakest element is the row "Play in …" of the opened table. It asks the wrong question first and is the most generic thing on the screen.

**Generic version** (today):

```
┌───────────────┐ ┌───────────────┐ ┌───────────────┐
│    Play in    │ │▒▒▒ Play in ▒▒▒│ │    Play in    │
│Visual Pinball │ │▒Pinball Arcade▒│ │  Pinball FX3  │
└───────────────┘ └───────────────┘ └───────────────┘
 1024 × 140, radius 12, white fill = selected, 32 px over 52 px
```

**This design:**

```
┏━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┓
┃ PLAY   in Pinball Arcade                          ┃
┃        [◀ TILT] [TILT ▶] version 2 of 3           ┃
┗━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━┛
 1024 × 132, radius 10, amber #ffc94d, 7 px ink frame, 104 px and 44 px
```

| Change | Reason |
|---|---|
| Three boxes become one | The question is "do I want this table", not "which program" |
| "Play in" becomes PLAY, 104 px | The verb is the action. It can be read while walking up |
| The program becomes the second line | A detail for the owner. Guests may ignore it |
| The version played last is preset | It is the one that worked |
| Tilt changes the version | The control stands next to what it changes, and the flippers stay free for the other choices |
| White fill becomes amber with a frame | Amber always means "Start does this" |
| 32 px over 52 px becomes 104 px beside 44 px | One thing leads, where two sizes competed |
