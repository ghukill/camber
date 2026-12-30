# Blue Hour • First playable pass

## Take the drive

Start in Soft CRT with the low beams on. Look for the last peach light
above the distant shore. Watch the turn markers as the forest closes in.
The low fog sits in pockets. Exposure takes a few seconds to settle.

![The forest approach](forest.png)

At roughly 0.23 miles, find the widening gravel shoulder on the right.
Park, turn the lights off with **L** and hold **X**. Look for the broken
line of moonlight on the water. **T** also takes you directly there.

![The first turnout](turnout.png)

Continue to about 0.45 miles. A single porch lamp and a pair of windows
come into view as the road emerges from the trees. The house is scenery.
The gravel turnouts are the places to pull off.

![The house by the water](shore-house.png)

## Tune one thing at a time

Open **B** while parked. Use **[** and **]** to move between rows,
**−** and **=** to change the value in 5% steps, **0** to restore all defaults
and **B** to close. The values survive a restart of the mile and reset when
the game closes. The default is 100% for every row.

![Blue Hour panel](tuning.png)

- Lower **Sky light** to 75% at the turnout. Can you still separate the ridges?
- Set **Mist** to 0%, then 140% in the trees. The mirror uses a cheaper distance haze and omits local fog volumes.
- Try **Warmth** at 80% and 120%. The dash stays amber.
- Compare **Low beams** and **Wet sheen** with the bumper camera. Look for detail between the bright paint and the shoulder.
- Try **Forest** at 70% and 130% from the same bend. This changes the tree count immediately. The road stays fixed.

## Checks and open questions

On the development M2 Max, a short maximized run at a reported window size
of 6016 × 3164 averaged 59–65 fps across four 48-frame samples after a
39 fps warmup sample. This covers a short moving forest segment, with
cockpit and exterior cameras. It does not establish sustained performance
over the whole route.

For the next pass, record any bend where the trees feel repetitive, the
fog conceals the road markings or the headlight reflections look too bright.
Check the sound and sight of traffic through the mirror at both turnouts.

### Reproduce the review

Run from the project root with Godot on PATH. The capture check saves
12 stills to /private/tmp/blue-*.png on macOS. The performance check runs
separately because saving screenshots stalls rendering.

```sh
godot --script tests/blue_hour.gd
godot --maximized --script tests/performance.gd
godot --headless --fixed-fps 120 --script tests/drive.gd
godot --headless --fixed-fps 120 --script tests/controls.gd
```
