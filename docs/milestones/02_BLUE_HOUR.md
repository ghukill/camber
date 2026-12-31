# 0.2 • Blue Hour

> The original mile left the game in December 2026. It is on `main` and at tag
> `v0.1`. These notes describe it as it was, including keys that have since gone.

[Roadmap](../ROADMAP.md) · Reviewed

*Then the color comes back. The clock said 10:43, but there was still a little peach in the sky behind the mountains.*

## Four passes through the same mile

- [0.2.1 • Forest Floor](#forest-floor)
- [0.2.2 • The Road Itself](#the-road-itself)
- [0.2.3 • Evidence of People](#evidence-of-people)
- [0.2.4 • The Photographic Pass](#the-photographic-pass)

## First playable pass

- [x] Give the sky depth with broken cloud, uneven stars, a fading warm horizon and moonlight.
- [x] Separate the far shore into distinct ridges. Carry the moon and shore lights onto the water.
- [x] Create a shaded approach and a clear reveal at the first turnout. Vary roadside vegetation and soften the forest floor.
- [x] Put mist in low pockets. Let headlight beams find wet paint, small reflectors and repairs in the asphalt.
- [x] Allow live tuning of sky, fog, warmth, lamps, forest and wetness without restarting.
- [x] Review the drive in motion with the player. Soften the highway ride and keep the small reflectors bright in the beams.
- [x] Second detail pass on the lived-in highway. Try a weathered mailbox, utility lines and a secluded lit window. Keep the best few.
- [x] Sample the forest with the live mirror at the larger review size. See the measurements below.
- [x] Check passing traffic in mist and transitions between camera angles over a sustained drive.

**Drive** — Begin facing the moon. Follow the yellow lines into the trees.
Notice the water through a gap before the first pull-off. Park there, switch
off the lamps, look right and let a car go by. At each step, check that you
can still read the gauges and find the road without opening a menu.

## Take the drive

Start in Soft CRT with the low beams on. Look for the last peach light
above the distant shore. Watch the turn markers as the forest closes in.
The low fog sits in pockets. Exposure takes a few seconds to settle.

![The forest approach](../forest.png)

At roughly 0.23 miles, find the widening gravel shoulder on the right.
Park, turn the lights off with **L** and hold **X**. Look for the broken
line of moonlight on the water. **T** also takes you directly there.

![The first turnout](../turnout.png)

Continue to about 0.45 miles. A single porch lamp and a pair of windows
come into view as the road emerges from the trees. The house is scenery.
The gravel turnouts are the places to pull off. **Y** takes you straight to
the second, where the ramp back onto the road leads toward the coffee stand.
The two shortcuts also place the ferry in view. If you drive there yourself,
it follows its own schedule.

![The house by the water](../shore-house.png)

## Tune one thing at a time

Tap **Tab** for Blue Hour, Last Ferry and First Light. Press **B** to
adjust the current look. Use the bracket keys to choose a row and **−**
or **=** to change it in 5% steps. Close with **B**. The original warm
Blue Hour starts at 145% warmth, 40% mist and 40% wet sheen.

| Key in panel | Effect |
| --- | --- |
| U | Save the current six levels under this lighting name |
| O | Recall the local save for this look |
| 0 | Restore the six factory values without changing your save |

Switching looks retains unsaved adjustments until you quit. Save after a reset
to make that reset permanent. Godot stores the three slots in
`user://blue-hour.cfg`. The camera and CRT settings are independent.

![Blue Hour panel](../tuning.png)

- Lower **Sky light** to 75% at the turnout. Can you still separate the ridges?
- Set **Mist** to 0%, then 140% in the trees. The mirror uses a cheaper distance haze and omits local fog volumes.
- Try **Warmth** at 80% and 120%. The dash stays amber.
- Compare **Headlights** and **Wet sheen** with the bumper camera. Look for detail between the bright paint and the shoulder.
- Try **Forest** at 70% and 130% from the same bend. This changes the tree count immediately. The road stays fixed.

## Checks and open questions

The crossing check runs the full mile under each sky, rotating through the
seven camera mounts. It checks an oncoming pass in mist and 14 pavement
joints at each axle. The revised highway ride passed the driving review.
Try 25 mph on the repair near the start, then 45 mph. Listen for the
shorter interval between the front and rear thumps.

On the development M2 Max, a short maximized run at a reported window size
of 6016 × 3164 averaged 58–60 fps across four 48-frame samples after a
52 fps warmup sample. This covers a short moving forest segment, with
cockpit and exterior cameras. It does not establish sustained performance
over the whole route.

On future drives, check how eyes adjust in shade, how far the beams reach
around bends and when the water first appears. Record any bend where the
trees feel repetitive, the fog conceals the road markings or the headlight
reflections look too bright.
Check the sound and sight of traffic through the mirror at both turnouts.

### Reproduce the review

Run from the project root with Godot on PATH. The capture check saves
12 stills to /private/tmp/blue-*.png on macOS. The three lighting studies and close-ups go to /private/tmp/camber-hour-*.png. The performance check runs
separately because saving screenshots stalls rendering.

```sh
godot --script tests/blue_hour.gd
godot --script tests/hours.gd
godot --headless --fixed-fps 24 --script tests/crossing.gd
godot --maximized --script tests/performance.gd
godot --headless --fixed-fps 120 --script tests/drive.gd
godot --headless --fixed-fps 120 --script tests/controls.gd
```

## Forest Floor

**0.2.1** · Playable

*The headlights catch a fern. Behind it there’s a log, dark with rain, and a pale end where it broke.*

### Work

- [x] Give the near trees visible bark, broken lower limbs and high branches. Keep the lanes clear underneath.
- [x] Group sword ferns and salal around mossy rocks, fallen wood and exposed banks. Vary the scale and leave quiet patches.
- [x] Add layers to the rock cuts and let only the soft parts of the plants move in the wind.
- [x] Pause the drive, move the camera, adjust the field of view and save a clean frame.
- [x] Review both shoulders at road speed and from a low camera. Check for floating logs, repeated shapes and sudden changes in detail.

### Review drive

Take the first wooded bend at 35 mph. Stop under the canopy, move down to fern height, then pull back to see the car in the same frame. Can you still pick out the amber lights through the branches?

![Looking down the first wooded bend](../canopy.png)

### Free camera

Press **G** anywhere on the drive. The car and traffic stop where they are.
From the driver’s seat the camera starts just behind the left shoulder of
the car. From an exterior view it starts at that lens. Wind, water and film
grain continue moving. Press **G** or **Esc** to return to your driving view.

| Control | Action |
| --- | --- |
| W A S D | Fly forward, left, backward or right |
| Q / E | Descend / ascend |
| Shift / Alt (Option) | Move quickly / make a small adjustment |
| Right drag | Look around |
| Scroll or − / = | Adjust field of view between 15° and 100° |
| H | Hide or show the guide |
| Tab | Change lighting and keep the exact framing |
| K | Save a PNG with the selected CRT treatment and no guide |

The save confirmation shows the file path. Godot stores photos in
`user://photos`. On macOS, open Finder’s **Go to Folder** with **Shift
Command G** and paste the following path.

```text
~/Library/Application Support/Godot/app_userdata/Camber/photos
```

![A low view of the bank beside the first turnout](../ferns.png)

### Checks

Run `bin/run --headless --fixed-fps 120 --script tests/forest.gd` to check
pause, movement, lens controls and return to driving. Omit `--headless` to
capture four comparison views in `/private/tmp/camber-bank-*.png` on macOS.
Append `-- --test-photo` to exercise the in-game save control as well.

## The Road Itself

**0.2.2** · Playable

*I remember the little hitch in the steering when the old pavement met the new.*

### Work

- [x] Give bends a gentle cross slope. Keep the rendered surface and all four tire contacts on the same profile.
- [x] Break up the asphalt edges with gravel, crumbling patches, drainage ditches and a culvert. Let needles gather against the white line.
- [x] Vary the age of repairs. Compare tar seams with wider strips of darker resurfacing in the bumper camera.
- [x] Make reflectors brighten in the beam and fade behind it. Overlap guardrail sections and add bolts where the camera gets close.
- [x] Expose surface and bump information to the tire and audio systems for Contact Patch and Warm Idle.

### Review drive

Drive a curve in low beams, then run it again in the wheel camera. Check where the tire meets the banked road. A repair you can feel should be visible in the same place.

The route is still fictional. In `scripts/road.gd`, the station tables
place seven resurfaced stretches, the culverts, both driveway gaps and both
pull-offs. Station is distance along the map’s forward axis. The odometer
uses distance along the curved centerline. A half-metre profile carries the
grade, banking and repair edges into the road mesh and suspension.

The paved highway now uses a gentler surface profile. The original rough
ride is saved for [Off the Pavement](03_BACKROADS.md#off-the-pavement).
The Corolla keeps its original springs and damping.

![Overlap and bolts on the guardrail](../barrier.png)

## Evidence of People

**0.2.3** · Playable

*The mailbox leaned a little. Someone had left the porch light on.*

### Work

- [x] Use the existing cedar house as the reference for scale and warmth. Leave long intervals with no buildings.
- [x] Try a group of mismatched mailboxes, a gravel drive between trees and a fence disappearing under blackberry canes.
- [x] Choose one larger detail for the mile. The shuttered espresso stand adds a small pool of light after the second turnout. A fruit stand or a pickup under a carport can wait for another road.
- [x] Try a distant ferry crossing the inlet. Check the scale, speed and broken window reflections from both turnouts.
- [x] Remove any detail that competes with the next bend or makes the highway feel busy.

### Review drive

Pass the house without slowing. At the second turnout, sit through a gap in traffic. Which details stayed with you?

![The espresso stand after closing](../espresso.png)

## The Photographic Pass

**0.2.4** · Playable

*I remember the same bend three ways. The shape of the shore stays put. The light changes.*

### Work

- [x] Keep Blue Hour as the reference. Compare the warmer sky, low mist and damp road against the current saved views.
- [x] Build Last Ferry around midnight, low beams and a few distant windows. Build First Light around pale apricot dawn, silver water and coastal fog.
- [x] Refine headlight falloff, wet reflections and bloom in Clean and Soft CRT. Preserve fine grain and faint scanlines.
- [x] Tie windshield reflections to actual cabin and exterior lights. Try restrained lens wear at the edges.
- [x] Add named presets and local save, recall and restore controls. Keep the current session controls until then.

### Review drive

Photograph one bend and the first turnout at all three hours without moving the camera. Keep the road readable and the cabin welcoming in every frame.


| Light | First wooded bend | First turnout |
| --- | --- | --- |
| Blue Hour · 10:43 pm | ![Blue Hour bend](../forest.png) | ![Blue Hour ferry](../turnout.png) |
| Last Ferry · 11:53 pm | ![Last Ferry bend](../night-bend.png) | ![Last Ferry crossing](../last-ferry.png) |
| First Light · 5:57 am | ![First Light bend](../morning-bend.png) | ![First Light crossing](../first-light.png) |

The clock starts at the selected hour plus elapsed play time. These are
three separate lighting studies. A continuous night into dawn belongs to
Open Road. The windshield uses a drawn tachometer reflection, moving
headlight glare and faint wiper scratches over the 3D view.
