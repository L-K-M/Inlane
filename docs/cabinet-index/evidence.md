# Cabinet index checks

## Baseline

On Godot 4.7.2 with a separate user directory, the six suites at `ccfe964` passed 785 checks.
The fake runner key test reported zero failures. Sound left seven resources in use on exit.
The malformed note diagnostic in the notes test is deliberate. Preparing 467 images succeeded,
then the prepare-only process tried to use two missing UI objects and leaked the audio players.

The [wall](captures/before-fish-playfield.jpg) has two red selections. The [sheet](captures/before-table-playfield.jpg)
has no guide to moving the selection. For a single-machine maker, the [unillustrated sheet](captures/before-sheet-playfield.jpg)
offers a maker jump back to itself. Its [wall title](captures/before-long-playfield.jpg) stops mid-word.
On the [glass](captures/before-long-backglass.jpg) the last two lines run into the history and year.
A [two-line switch failure](captures/before-alarm-playfield.jpg) loses its second line under the buttons.
All examples use the invented records and generated test patterns in `tests/fixture.py`.

## Intermediate checks

With the index in place the 5,000-entry wall and 27-section strip passed. The rest check
measured zero frames in each two-second sample. The new sliding-window check found a problem
outside the original flash test. During fast changes 48.4% of the sample field at the year
drums crossed the threshold. The apron reached 24.98% on the same run. This made rapid
reel changes a release blocker for the two-screen work.

## What changed in 0.6.0

All pictures in this comparison use the same 416 invented records. The captures are JPEG
copies of the original renders. Measurements use the lossless originals.

| Case | Before | After |
|---|---|---|
| Place on the wall | [Two red selections](captures/before-fish-playfield.jpg) | [A to Z underlined, F 16 of 16 between E and G](captures/after-fish-playfield.jpg) |
| Table actions | [Three boxes and an Exit legend](captures/before-table-playfield.jpg) | [PLAY selected, two real peers and four navigation hints](captures/after-table-playfield.jpg) |
| Long name | [Word cut off](captures/before-long-playfield.jpg) | [The apron ends in Special Edition](captures/after-long-playfield.jpg) |
| One-machine maker | [A jump to itself](captures/before-sheet-playfield.jpg) | [Typeset title, favourite and decade only](captures/after-sheet-playfield.jpg) |
| No art on the glass | [History over the title](captures/before-long-backglass.jpg) | [Four title rows clear of the history and year](captures/after-long-backglass.jpg) |
| Switch failure | [Remedy under the controls](captures/before-alarm-playfield.jpg) | [Two lines above the five Cabinet choices](captures/after-alarm-playfield.jpg) |

[Next by Williams selects Getaway with Exit back to A to Z](captures/after-related-playfield.jpg).
[Details shows the complete title, maker, rating, history and program](captures/after-details-playfield.jpg).
[The pull names the size of the selected pool](captures/after-pull-playfield.jpg).
Compare [Display at 100%](captures/after-display-playfield.jpg) with
[the same choice at 200%](captures/after-bigdisplay-playfield.jpg) and
[the 200% wall on Fish Tales](captures/after-large-playfield.jpg).

## Verification

Godot 4.7.2 on macOS, isolated profile, generated source art, separate writable picture copies.
See [the commands](../how-it-works.md#development).

- The six headless suites passed 2,135 checks (1,855 / 124 / 18 / 87 / 34 / 17).
  The deliberately malformed note still reports a parse error. Preparation finished all
  467 jobs with zero read failures and the one intentionally unillustrated table.
- Windowed keys exercised actual input events with muted audio and a fake runner. Two
  launches and a refused shutdown were recorded per run. The single-screen run forced
  Godot accessibility on and checked a live element, selection, focus, bounds and activation.
  Unmapped gamepad buttons cannot use native controls to bypass the cabinet filter.
  The separate one-picture library and headless controlled arrivals cover sparse media,
  including the last candidate failing to load.
- Compared eight paired scenes across 1080 × 1920, rotated 1920 × 1080, 3840 × 2160
  and 540 × 960, with 1920 square or 720 square glass. The largest mean absolute RGB
  difference after correcting rotation and downsampling was 0.641 on a 0–255 scale.
  Included day, night, 100%, 200%, related selection and paged reading. Four frames after
  a move the glass PNG was byte-identical to the prior selection. It had changed 35 frames
  later. Controlled out-of-order deliveries and clock priority are in the headless suite.
- The standard two-second rest samples drew zero frames, including after a run, Details,
  Display, large print, attract and sleep. The original 24 flash cases peaked at 12%.
- The Windows runner suite passed 24 scenarios with stand-ins. The Windows build contained
  x64 Inlane, the PCK with the new screens, the runner, ffmpeg, its DLLs and licences.
  The runner, launch command construction and PinballX files stay unchanged.

### Rendered contrast

Run against the fixture with the following captures in a fresh output folder.

```sh
godot --path . -s tests/shots.gd -- "$LIB" "$ART" "$OUT" \
  "plunger launch id:fishtales-1992 shot:fish night shot:night day start shot:table advice:Press_Start_to_begin shot:note exit go:farside start shot:sheet"
python3 tests/contrast.py "$OUT"
```

The lowest sampled solid text contrast was 4.56:1 for the daytime red guide. The section
boundary reached 3.16:1 at night, PLAY 11.57:1, the owner card 4.74:1 and the unillustrated
title 14.95:1. The flat drum swatch passed while the top of an actual digit measured only
3.55:1. Reducing the shadow and insetting the 178 px digits gave at least 7.57:1 on all
four drums. The caption shade now follows the measured first line over pictures. These
samples cannot cover every owner's artwork, TV adjustment or viewing angle.

### Rapid movement and departures from the brief

The additional screen samples 60 frames per second, reducing each dimension by eight
in linear light. It looks for more than three flashes within sliding seconds and counts
general and saturated red changes separately and together in the project's circular field.
See [W3C flash guidance](https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html).
These are regression screens with a 25% limit. They do not certify safety.

| Mode | Full apron | Glass | Large print | Highest saturated red |
|---|---:|---:|---:|---:|
| Day | 15.66% | 0% | 23.19% | 0.79% |
| Night | 20.52% | 0% | 23.59% | 0% |
| Reduced motion | 15.66% | 0% | 23.19% | 0.79% |

Reels now animate a single forward step and skip longer runs of intermediate digits.
Rapid changes use smaller, lighter titles until settling (60 px on the standard apron,
88 px in large print). The full large title reached 39.84% in the rapid test. Position
remains live and the 200% picture waits. These changes trade some movement and temporary
type size for lower flash exposure.

### Checks requiring a person at the cabinet

Check TV cropping and the lowest guide from standing height, physical button bounce,
plunger disconnect and a regular player's spinner search. Observe a first-time player
finding a named machine, following its maker and returning without coaching. Check speech,
focus and announcements with Windows Narrator and test OS preference changes on Windows.
No automated test turns off the real PC.

### Windows follow-up

On a cabinet with a landscape playfield and square glass, a real launch through two
Start presses and Q returned to Inlane with PLAY focused. Both screen captures after
return matched the open table before play byte for byte. Cabinet captures stay private.

For Windows UI Automation inspection, run the exported executable with
`--accessibility always`. In [Godot's automatic mode](https://docs.godotengine.org/en/stable/classes/class_projectsettings.html#class-projectsettings-property-accessibility-general-accessibility-support)
the inspector alone does not enable accessibility updates. Invoke the one focused
machine, inspect the table, tap Launch and inspect Details, then press Exit. The first
Windows check found that hiding unused buttons left the previous actions exposed to
UI Automation. The fix removes inactive controls and notices from the tree. The key
test now counts attached controls on Details. Repeating the inspection on the installed
fix found one machine, four table actions, one Details reading stop and four actions on
return. Each surface had exactly one focus and all bounds were inside the rotated screen.
The same launch and Q check passed again, including restored focus. This verifies the
Windows control tree. Narrator speech and physical play remain separate checks.

An extra run with accessibility forced on recorded 14 frames during one attract sample.
Four repeats with random selection each drew zero frames. The original run did not log
whether the first candidate had both pictures. To remove that uncertainty the test
now starts with a known illustrated pair and checks both screens before sampling.
The three-second settling period, two-second sample and redraw limits are unchanged.
Controlled missing and late arrivals remain in the headless suite.
The revised rest test passed with zero redraws in every sample in both normal mode and
forced accessibility mode. Attract and sleep also passed with the one-picture fixture.

The cabinet was returned to ordinary startup after testing. Its 13 installed files matched
the Windows build of `d70ad2f` by SHA-256. The final change after that build affects only
this record and the rest test.
