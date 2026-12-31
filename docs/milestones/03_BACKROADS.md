# 0.3 • Backroads

> Ground is now the only world, so it needs no switch. The keys that jumped to
> places (**9**, **K**, **U**, **O**, **0**, **T** and **Y**) are gone. **M** opens a map.
> These notes describe the build as it was.

[Roadmap](../ROADMAP.md) · Playable

*I’d driven past that gap in the trees a dozen times. One evening I slowed
down enough to see the gravel turn left.*

## A place to drive around

Keep the Corolla at the center of the frame. Give the driver a reason to
wonder where a road goes, the freedom to leave it and the pleasure of
finding familiar pavement again. A loop should work in either direction.
Leave the choice of when to turn around entirely to the driver.

Start with the existing mile for [Look Around](#look-around). Build a small
piece of [Ground](#ground) beside a bend, then [The Fork](#the-fork).
Prove we can drive from the highway into the trees and back before extending
the landscape for [Off the Pavement](#off-the-pavement) and
[The Climb](#the-climb).

### A first sketch of the land

The Olympic Peninsula suggests how water, forest and mountains fit together.
Shape the land and choose the sightlines by hand. Use procedural detail for
the texture between them. Leave long stretches with no buildings.

These figures are a sketch. Let the time behind the wheel set the scale.

| Feature | Starting point |
| --- | --- |
| Land | Roughly 4 × 4 km, with a compressed rise from the shore to about 600 m |
| Highway | 5–7 km of smooth two-lane pavement that loops back on itself |
| Smaller roads | 2–3 km paved, 4–6 km graded gravel and 3–5 km of dirt and logging tracks |
| Open ground | Two or three grassy meadows, clearings in dense forest, a creek and a lake above the coast |

### The Corolla throughout 0.3

Let each new camera angle and surface tell us what the car needs next.
Use the wheel and suspension state we already have. Save the deeper tire
and drivetrain work for [Contact Patch](04_CONTACT_PATCH.md).

- [x] Check the sedan’s proportions from a low orbit. Refine the period wheels,
  glass, rubber seals, trim, panel gaps, lamps, badges and small imperfections.
- [x] Watch each wheel steer and travel independently in its arch. Show the
  loaded tire flattening against the ground, body roll in a turn, dive
  under braking and squat under power. Check the steering angles in a tight turn.
- [x] Watch cold exhaust drift away at idle and tall grass brush the underside.

## Look Around

**0.3.1** · Playable on the original mile

*I could see the front tire rising and falling inside the fender. The rest
of the car seemed almost perfectly still.*

- [x] Let the mouse move the view while the car keeps driving. Start outside
  with a smooth orbit, adjustable distance and optional recentering.
- [x] Preserve all seven mounts and the cabin glances. Keep the paused
  [free camera](02_BLUE_HOUR.md#free-camera) independent. Return to the
  driving view without a jump or a stray steering input.
- [x] Let the listener move with the view. Bring out the engine at the nose,
  exhaust at the tail and tire noise close to the ground. Let passing cars
  and the surrounding woods stay in place as the camera turns.
- [x] Keep the quiet cabin mix. Save the full sound pass for
  [Warm Idle](05_WARM_IDLE.md) and the modeled interior for
  [Driver’s Seat](06_DRIVERS_SEAT.md).

**Drive** — Approach the first turnout in chase view. Roll onto the gravel
in first, swing low beside the front wheel and watch it work. Ease around
to the tailpipe and listen. Return to the cabin and pull back into the lane.

### Try the moving camera

Press **T** for the first turnout and **2** for chase. Right-drag to circle
the Corolla. Scroll to change distance. Release the mouse to keep that
angle as you drive. **Esc** or a middle click eases back to the mount.
Selecting a camera directly gives you its original view immediately.

For the view below, press **4** and drag a little to the right. Watch
the space above the tread change as you roll. The tire now has rain
grooves, a rounded shoulder and a recessed wheel cover. The soft shadow
follows the road. In 0.3.4 the contact patch flattens with tire load.

![The left front tire crossing the gravel at walking pace](../front-wheel.png)

Try **G** during the orbit. The car stops and the photo camera can roam
independently. Press **G** again to resume from the same angle. In **1**,
right-drag left or right to glance through a side window. Release to look
forward. The cabin still uses the two drawn side views.

### Check the pass

```sh
bin/run --headless --fixed-fps 60 --script tests/look_around.gd
bin/run --fixed-fps 60 --script tests/look_around.gd -- --check-stereo
```

The second command needs a display and stereo audio. It saves five frames
under `/private/tmp/camber-look-*.png` on macOS and compares left and right
energy on a temporary motor bus. Omit `-- --check-stereo` for pictures only.
Listen for the exhaust around the back, tire noise beside the wheel and
the return of the quiet blower inside. Judge the balance on headphones
and speakers. The camera can still pass through roadside props.

## Long Roof

**0.3.1.1** · Playable body study

*I remember the last bit of sun caught in the back window of the white wagon.*

![An ivory Corolla wagon at the first turnout](../long-roof.png)

*This wagon and the red sedan have since given way to the player’s own
Corolla. **8** now changes cars, and `tests/garage.gd` replaced the check
below. The rest describes the original study.*

Press **8** to compare the wagon and sedan in the same light. The long
roof carries a slim rack. The rear glass has heater wires and a parked
wiper. The ivory paint picks up a little road spray below the door strips.
The hatch, wiper and glass details are cosmetic. The two bodies share
one car, including its six-speed, weight, suspension and wheel travel.

The selection lasts through a restart of the mile. A fresh launch starts
with the sedan unless you use `bin/run -- --wagon`. Run
`bin/run --fixed-fps 60 --script tests/long_roof.gd -- --wagon` for the
body checks and five stills under `/private/tmp/camber-wagon-*.png` on macOS.

**Drive** — Park with **T** and press **2**. Orbit around the left rear
corner until you can see the water through the gap above the roof rack.
Tap **8** to compare silhouettes. Pull away in first and watch the rear
wheel rise into its arch as you cross the gravel.

## Ground

**0.3.2** · Playable

*The right wheels dropped into the grass. I felt the seat tilt a little
before the left ones followed.*

- [x] Keep the original mile playable for comparison. In the new landscape,
  sculpt continuous terrain and grade a short stretch of road into it.
- [x] Sample height, normal and surface at each wheel in world coordinates.
  Draw the ground from the same data. Check the transition with two wheels
  on the pavement and two in the grass.
- [x] Let the driver leave the shoulder, turn around and keep driving
  beyond a road’s end. Use the terrain to define natural boundaries.
  Keep a deliberate recovery control for a stuck or overturned car.

**Drive** — Cross the shoulder diagonally at walking pace. Stop halfway,
reverse up the lip, then drive a circle on the hillside and rejoin the
road facing the other way. Check all four contact points from outside.

### Take the turn

Start with `bin/run` or press **9** on the original
mile. The highway bends left. Look for the grass opening up to the right.
Ease across the white line and listen for the gravel to fall quiet.
The grass moves in the wind and gives way under the car. The visible
fir trunks have simple collision shapes. Leave a little room for the mirrors.

![The wagon in the meadow under the last peach light](../ground-meadow.png)

**T** parks across the verge. Tap **I** to watch all four contact points.
Travel is the current extension in millimetres. Load is the estimated
normal force in newtons. The labels show the strongest surface under each
wheel as it crosses the blended shoulder. The last line describes the
ground under the middle of the car.

**Y** parks deeper in the meadow. Press **2**, then right-drag left to
look back over the roof toward the road. Give it about six seconds.

![Traffic continues on the highway](../ground-road.png)

Both ends of the pavement fade into gravel and grass. The terrain covers
1,008 × 800 metres, with increasing resistance on the outer slopes and
shore. A steep bank can strand the Corolla. **Backspace** returns it to
the nearer road facing the same way. **Enter** restarts this
drive. **9** switches between the two landscapes. The original mile
retains its shoulder reset, turnouts and one-mile stop.

### Holding on a slope

Let the car settle in first gear on a gentle grassy slope. The grass
should resist the last little bit of creep. Shift into neutral to let
the car roll, then stop with **S** and set **P**. Try the same turn at
speed to judge the slide. Grass grip while driving is still 0.54.

In `scripts/drive.gd`, `GRASS_BREAKAWAY` sets the force needed to start
rolling in gear, in newtons per tire. `GRASS_RESISTANCE` applies while
rolling and `GRASS_GRIP` limits tire forces. These are code settings.
Steeper slopes can still overcome the available resistance.

### Repeat the checks

```sh
bin/run --headless --fixed-fps 24 --script tests/ground.gd
bin/run --headless --fixed-fps 120 --script tests/hillside.gd
bin/run --fixed-fps 24 --script tests/ground.gd -- --drive
```

The headless drive compares tire samples with rendered triangles, brakes
across the shoulder, backs up, loops through the field in each body and
continues beyond the pavement. It also checks recovery, traffic, forest
density and switching drives. The hillside check measures creep and release on grass. The last command renders the drive and
saves seven stills in `/private/tmp/camber-ground-*.png` on macOS.
Omit `--drive` from the rendered command for the shorter camera review.

## The Fork

**0.3.3** · Playable

*The headlights swept across the trunks. For a second I could still see
the yellow lines in the mirror.*

- [x] Give a familiar stretch of highway a left turn onto gravel that
  disappears into the trees. Let the opening be visible in low beams.
- [x] Lay out editable curves with grades, shoulders and joined surfaces.
  Keep the curve and grading tools separate from this route’s layout.
- [x] Bring the gravel road back to the highway somewhere recognizable.
  Keep both directions inviting without markers or a destination.

**Drive** — Pass the turn once. Come back for it, follow the gravel until
the pavement reappears and see if you know where you are.

### The long way back

Start with `bin/run`. Keep the low beams on.
About 70 metres in, the white line breaks across the road to your left.
Ease off and look for the two faint tire tracks climbing away from you.
Watch for an oncoming car before you cross the yellow lines.

![The unsigned left turn just before the meadow](../fork-turn.png)

Try the first few bends at 15–20 mph. Use **4** to watch the front tire
settle in the rut. A little grass grows between the tracks here and there.
The gravel has the longer ripples we took out of Blue Hour, with small
washouts under one wheel. The suspension and the highway ride are unchanged.

![Low beams on the ferns along the gravel climb](../fork-woods.png)

The road gains about 35 metres. Look for a gap on the right as it
turns left over the crest. Ease onto the extra gravel, set **P**, tap
**2** and right-drag to look downhill over the roof. The highway you
left is just below you. Try **L** to let the shore lights come through.

![The wagon parked on the high bend above the inlet](../fork-overlook.png)

Follow the descent back to the yellow lines. Turn right for the meadow.
For the reverse drive, stay on the highway past the first opening, turn
around beyond the second and take it on the right. The pullout will be
on the left. Both ends are open and the trip meter keeps running.
**7** sets up a roadside camera along the nearer road. **Backspace**
recovers there if you get stuck.

### Check The Fork

```sh
bin/run --headless --fixed-fps 24 --script tests/fork.gd
bin/run --fixed-fps 24 --script tests/fork.gd -- --drive
```

The survey checks pavement heights, gravel coverage under both tire
paths, grades, trunk clearance and the high pullout. The scripted driver
takes both turns and follows the highway back in each direction. The
gravel curve measures 1,381 m between highway centre lines. The two
test runs each cover about 1.68 km including approach and runout.

The rendered check also parks in the pullout and saves eight frames
from the three skies to `/private/tmp/camber-fork-*.png` on macOS.
Omit `--drive` for just the survey, stills, recovery and camera check.
The stones and ferns are decorative. Traffic stays on the highway
and still has no collision response. Check by ear how loud the gravel
is on the descent, and by feel whether the ripples suit the wagon.

## Off the Pavement

**0.3.4** · Playable

*I remember how quiet it got. The grass brushed the underside of the car.
Under the trees, the tires barely made a sound on the needles.*

- [x] Start with a short, connected drive from a paved shoulder onto gravel,
  packed dirt, a grassy meadow and a bed of pine needles. Let the driver
  leave the lane and find the way back without an automatic reset.
- [x] Sample the ground under each tire. Separate the shape of the ground
  from its grip, rolling resistance, softness and sound. A smooth dirt track
  and a rutted dirt track should feel different in the same car.
- [x] Tune first gear for creeping at walking pace. Let grass bend beneath
  the tires and brush the floorpan. Let twigs and needles soften the sound.
- [x] Give trunks, rocks, guardrails, fences and buildings solid edges.
  Small plants should yield. Try soft mud once the dry surfaces work.
- [x] Preserve the quiet. Use occasional ticks of gravel and the rustle of
  grass between long stretches of engine and blower.

**Drive** — Leave the highway at dusk. Cross a meadow in first gear, ease
between two big firs and stop. Reverse along the tire tracks, then feel
the car settle as all four wheels return to pavement.

### A track through the hollow

Start on [The Fork](#the-fork). About 320 m along the gravel, look
right where the road curls north. **K** sets the car down just before
the turn. Follow the dirt for about 150 m. Press **I** to watch the
front wheels find the mud before the rears. The grass opens up beside
a fence. Park between the two big firs beyond it.

![The wagon brushing through tall grass](../hollow.png)

Hold **Shift** with the accelerator in first or reverse to feather the
throttle. Ease off or brake on a descent. Try backing out over your own
tracks. Soft ground compresses with each loaded wheel. Marks last until
you change landscapes or close the game. Grass bends beneath the car
and stays lower in the tracks.

Watch the tread flatten at a stop, then turn the steering from lock to
lock. In Ground the inner front wheel turns a little farther. Use **8**
to check the sedan’s rear glass, seals and sill. Look for the exhaust
in the headlight spill of a passing car. Trunks, large boulders, the
fence, the pump house and the short rail below the high bend are solid.
Small stones, ferns and grass yield. These are simple collision shapes.

```sh
bin/run --headless --fixed-fps 24 --script tests/hollow.gd
bin/run --fixed-fps 24 --script tests/hollow.gd
```

The test turns off the gravel under power, follows both ruts, checks
tire contact and compaction, reverses on needles and inspects tire
flex and steering. It also compares suspension travel on launch, in a
turn and during braking. The rendered version saves the drive and low
sedan views under `/private/tmp/camber-fork-*.png`.

### Ride reference

The original Blue Hour undulations and repair heights are preserved in
`Road.Ride.BACK_ROAD`. They give us a reference for a rough approach road.
The hollow adds softer tire noise on needles and a quiet grass rustle.
`Road.Ride.HIGHWAY` keeps the long grades, banking and gravel texture with
much smaller pavement ripples. Both profiles use the same suspension.

Run `bin/run --headless --fixed-fps 120 --script tests/ride.gd` to compare
vertical acceleration at the driver's eye and body pitch rate over the
same stretch at target speeds of 30, 45 and 55 mph. The check omits launch
and the automatic stop.

## The Climb

**0.3.5** · Playable

*There was a little snow under the trees on the uphill side. A few bends
later we were following two dark tracks through white.*

- [x] Wind a road up through switchbacks to a small alpine lake. Leave
  a few places to pull over and a long descent back to the damp highway.
- [x] Let the first patches of snow linger in shade, then reach the shoulders
  and finally the lane. Give the driver time to notice the change
  before the tires reach it.
- [x] Layer snow over pavement, gravel and grass. Sample depth, slush and
  compaction at each wheel. Keep the smooth highway profile under the snow.
- [x] Let tire tracks compress the surface. Listen for wet spray giving way
  to a soft crunch and then the quiet of fresh snow.
- [x] Check reflected headlight glare, road edges and the amber instruments
  in all three lighting studies.

**Drive** — Climb through the snow line in low gear. Pull into fresh snow,
stop and hear the blower again. Turn around and follow your tracks back
down to wet pavement. Carry the transition into [Hurricane Ridge](07_COUNTY_LINE.md#hurricane-ridge)
if we build the real route.

### The first snow

Run `bin/run`. Take the first left. Pass the dirt
turn on the right and keep going for another 150 m. At about 468 m
along The Fork, take the narrow left. The loose gravel packs down to
dark pavement. This is a fictional climb, with the change in climate
compressed into a 94 m rise over 1,408 m of road.

On the way up, watch the shady side. In the centre-line survey, snow
appeared on the bank about 356 m from the turn. The first slush reached
the lane near 483 m. Above the second switchback, gravel lies under
the white. The deepest centre-line samples reach about 14 cm.

![A snowy bend at first light from the driver’s seat](../climb-dawn.png)

Try stopping where the road widens. Press **I** for the depth at each
tire, in centimetres. Listen for wet spray, then the quieter compression
of snow. On the way back the tires roll more easily in the two packed
tracks, with less grip. Leave room for braking.

![The rear wheels following the fresh prints](../climb-tracks.png)

At the lake, swing wide on the flat snow to turn around. The lake edge
pushes the car back toward land. Set **P**, turn off the lights with
**L** and look across the water. Try **Tab** twice for first light.
On the descent, turn right at the bottom for the shorter way home.

![The wagon’s rear glass catching the last light by the lake](../climb-lake.png)

### Return to a particular bend

These shortcuts park the car without clearing the tracks. Close **B**
first. **K** takes a photo when the free camera is active.

| Key | Where the car settles |
| --- | --- |
| **K** | On The Fork before the right turn into the hollow |
| **U** | On The Fork before the left turn uphill |
| **O** (letter) | On the ascent just below the snow line |
| **0** (zero) | Beside the lake with room to turn |

### Check the ascent and descent

```sh
bin/run --headless --fixed-fps 24 --script tests/climb.gd
bin/run --fixed-fps 24 --script tests/climb.gd -- --drive
bin/run --script tests/performance.gd
```

The first two checks survey snow over pavement, gravel and grass, test
compaction, visit the four shortcuts and check for creep at the lake.
The driver turns off The Fork, climbs to the water, makes a U-turn
under power and returns to the highway, about 3.32 km in all.
Omit `--drive` on the rendered check for nine stills in
`/private/tmp/camber-fork-*.png` without the round trip.

On the M2 Max, the short highway sample in Ground at 4576 × 2574
reported 52–60 fps after a 43 fps warmup. Before simplifying distant
terrain and limiting 3D height in the CRT views it measured 41–46 fps
after warmup. These are four 48-frame samples per pass. Sustained
performance on the entire climb and the sound balance still need
player review.
