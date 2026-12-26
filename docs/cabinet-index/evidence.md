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
