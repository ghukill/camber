# Camber • Development handoff

*The comfort of being inside a car when the world outside is cold.*

## Resume here

The playable [0.4 Contact Patch](milestones/04_CONTACT_PATCH.md) build is
`9c5a4b6` on `main`. All 15 headless checks passed. Godot detected no
physical controller, so wheel, pedal and shifter feel still need a hardware
check. The automated input checks used simulated devices.

Start with `bin/run`. Give the player time to try
the downshift, gravel stop and wheelspin on loose ground. Compare the
[before and after measurements](milestones/04_CONTACT_PATCH.md#what-to-feel-on-the-next-drive)
with their impressions before changing the handling again.

The player asked for a [physics pass](milestones/04_CONTACT_PATCH.md#physics-pass)
before anything else. It started on the `physics` branch and is now on `main`. The test pad, the
throttle and new tires in `scripts/tire.gd` are in and need a drive. The
player wants it too responsive before too tame. No traction control, ever.
Spinning the tires and fluttering **W** to find grip is part of the drive.
Err toward much less sliding at low speed, and let inertia break the tires
loose at high speed. Exaggerate everything a bit and let the driver’s
restraint make it real. Below 10 mph the car should stop by itself unless
the ground is steep or slippery. The camera and the tire sounds stand in
for the forces a screen can’t give.

On December 30, 2026 the player drove `4b25fa8` and loved it. They named
the extra power, the faster steering and the camera movement. Treat that
feel as the baseline and refine it in small steps. The Corolla’s numbers
have since moved to `scripts/cars/corolla.gd` without changing the drive.

The fictional world is the one that was called Ground. The original mile,
its scenery and its checks are at tag `v0.1`. The keys that
jumped between places are gone. The [drive picker](milestones/07_COUNTY_LINE.md#the-drive-picker)
chooses between that world, now called the sandbox, and real roads. `visit()`
in `scripts/mile.gd` can park the car anywhere on a route.

The first [0.5 Warm Idle](milestones/05_WARM_IDLE.md#quiet-reference) sound
pass is merged. The [key, the quiet and a live engine](milestones/05_WARM_IDLE.md#the-key-and-the-quiet)
follow it. Their levels were measured and nobody has judged them by ear
yet. The player will listen on headphones, then tune with the sliders
under **,**. Copy the numbers they like into `LIVE` in each voice. Keep the
old loops, on **9**, until they say the live engine is better. Keep the fan
low and steady.

The second car is in, a [1983 AMC Eagle wagon](EAGLE.md). The game is
becoming a catalog of cars the player has owned, so model the real car from
their photos. The Corolla is now their white wagon and the red sedan is
gone. Next, get the player’s impressions of how the Eagle drives and sounds.
See [Cars and the map](#cars-and-the-map).

The third car is a [1989 Toyota Camry LE All-Trac](CAMRY.md), black with a
moonroof. The player’s was the automatic and they asked for a five-speed. They
haven’t driven or heard it yet, and there is no photo of theirs to check the
body against. They also corrected the Corolla to a five-speed. It lost the
invented sixth gear and nothing else changed.

The fourth car is a [1996 Chevrolet Beretta](BERETTA.md) from the player’s
photos, hubcaps off. They asked for its real three-speed automatic, the first
in the game. They haven’t driven or heard it yet. Ask whether the rainbow
sparkles in the glass are as faint as they remember, and for a photo of the
dash. The Eagle and Camry were automatics too and could use the same gearbox.

On December 31, 2026 the player asked for long stretches of the real 101 and
for weather and times of day. The plan is [County Line](milestones/07_COUNTY_LINE.md).
They drove the first two miles of Lake Crescent, liked it, and asked for cruise
control, lane keeping and the drive picker. They are less sure about slowing
for bends. Ask about it.
See [Cruise and the lane](milestones/07_COUNTY_LINE.md#cruise-and-the-lane).

On January 1, 2027 they asked for a lot more road, east to Port Townsend, and
for weather. They want roads, distance and weather, two lanes each way where
they occur, and next to nothing in the towns. The
[long road](milestones/07_COUNTY_LINE.md#the-long-road) and
[the weather](milestones/08_OPEN_ROAD.md#weather) are in and the player hasn’t
driven either yet. Ask how the rain sounds. They chose to leave the state’s
lidar survey for later.

## First drive in a fresh session

Run `bin/run` from the project root. The launcher finds Godot in
Applications or on PATH. The review build used Godot 4.7.2 on an M2 Max.
The centered window fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger review.

**M** unfolds the map. Take the unsigned left about 70 m from the start.
The dirt spur turns right after 317 m and the mountain road turns left at
468 m. Stay on the gravel for the original loop and pause on the extra
gravel to the right at the high bend. Look down toward the highway.
Turn right when the gravel ends to head back to the meadow. **I** shows tire readings. **Backspace** recovers
on the nearer road facing the direction of travel. **Enter** restarts.
See [controls](GUIDE.md#every-key).

## Cars and the map

- `scripts/cars/corolla.gd` holds everything particular to the Corolla.
  For another car, copy it, change the numbers and pass it to
  `car.setup(road,spec)`. `driven` picks front, rear or all four wheels.
  Keep limits as lists. Godot rounds a Vector2 to 32 bits, which changes
  the drive slightly. `tests/spec.gd` drives a heavier rear-wheel-drive car.
- `scripts/cars/corolla_voice.gd` holds the engine, exhaust and blower
  sounds and how much the cabin muffles. The spec names it in `voice`.
  `scripts/scrub.gd` makes the tire warnings for every car. It skips the
  cabin muffling on purpose, so you can hear grip going.
- `garage` in `scripts/mile.gd` lists the cars. **8** brings out the
  postcards in `scripts/postcards.gd`. `swap()` changes cars and keeps the
  place, heading and trip. The spec names its `body`, `dash` and
  `voice`. `scripts/cabin.gd` has the windshield, mirror and guides that
  every dash extends. `corolla_dash.gd` follows a photo of the real one.
- `tools/postcards.gd` takes each car’s picture and prints its card into
  `postcards/`. The spec’s `postcard` says where to park, the light and the
  camera. Give each car its own place. Print a card again after changing its
  body. The lettering needs the fonts on a Mac, but the game doesn’t.
- The cards come out at launch in normal play. Naming a car, as in
  `-- --eagle`, skips them, and so does any script.
- `scripts/body.gd` has the shared tools for drawing a body from outline
  tables. `scripts/sedan.gd` is only the passing traffic now.
- The Eagle’s 4WD is an open center differential with a viscous coupling, in
  `scripts/drivetrain.gd`. It is hardware, not traction control. **Y** calls
  `select_drive()`, which only answers when stopped.
- The Camry’s center is open until **Y** presses DIFF LOCK. `lock_center()`
  sets `asked`, and `slide_collar()` in `scripts/drivetrain.gd` sets `joined`
  once the two shafts nearly match. Only a car with `center_lock` has it.
- `scripts/automatic.gd` is the torque converter and its gearbox. A car gets
  one by filling in `converter` in its spec, as `beretta.gd` does. It has its
  own shift program, so `clutch`, `bite` and `shift_points` don’t apply.
- `sun_band()`, `back_glass()` and `reflected()` in `scripts/cabin.gd` are empty
  or ordinary unless a dash overrides them. The Beretta’s does.
- `burden` in `scripts/drive.gd` scales drag and thumps for heavier cars. It
  is 1 for the Corolla, whose drive is unchanged from `4b25fa8` until you
  touch the brake.
- `scripts/map.gd` paints the sheet from terrain heights, ground cover and
  the trees that were planted, so it follows any change to the land. It
  paints on a worker thread. Add place names in `places`.

## Key and live engine

- `scripts/drivetrain.gd` has the key. `stop()` cuts the fuel and `ignite()`
  turns the starter, with cranking speed, torque and patience from the car’s
  specification. A stopped engine still turns with the wheels in gear, so
  a rolling car can start on a touch of the key. The engine never stalls by itself.
- While the engine runs none of this touches the drive. A scripted lap
  matches the last commit to the bit.
- `scripts/engine.gd` renders the sound on a worker thread, about 8% of one
  core. Script variables are slow there, so `render()` works in locals.
  Dropouts counted under Godot’s Dummy audio driver aren’t real. That
  driver asks for more at once than the buffer holds.
- `scripts/hush.gd` plays the cooling exhaust and the drips.
  `scripts/sound_board.gd` is the slider panel.
- The reverse lights are `backups` in each body. They light in reverse with
  the engine running, and throw a little white light on the ground behind.

## Brakes

After driving both cars the player asked for harder, slightly less slidy
stops, with the handbrake and lockups still whipping the tail around.

- `PLOW` and `GRAB` in `scripts/tire.gd` give a wheel under the foot brake
  more bite at town speeds. It fades out toward highway speed. `REAR_BITE`
  in `scripts/drivetrain.gd` gives the back tires less, so they skate.
- The handbrake has its own path and gets none of it.
- From 20 mph the Corolla stops in .79 s on asphalt, .83 on gravel and .97
  on snow. Those were .93, 1.21 and 1.54.
- `slam()` in `tests/pad.gd` checks the stops and the lockup.

## Contact Patch checkpoint

Press **I** to see the four contact readings. Try a coast, a downshift,
lifting in a turn and a gravel stop. Period cycles pavement grip. The
wet sheen in the lighting panel stays independent. Backslash toggles a
120 Hz recording in Godot’s user data folder. The
[measurement notes](milestones/04_CONTACT_PATCH.md#repeat-the-measurement)
link both reference CSVs. The 0.3.5 baseline was captured at `8b7d546`
before changing the dynamics. Keep that file for future comparisons.

- `scripts/drive.gd` gathers contact velocity, load and surface forces,
  then applies tire forces to the chassis once per 120 Hz tick. The
  centre of mass sits 19 cm forward of the body origin. Front and rear
  spring rates differ. Rebound damping exceeds compression damping.
- `scripts/drivetrain.gd` runs eight substeps per tick. Flywheel and
  wheel angular velocities use radians per second. Positive tire slip
  means the tread runs faster than the local ground speed. Torque flows
  through an assisted clutch with lash to an open front differential.
  `parking_mask` selects locked wheels, in FL, FR, RL, RR bit order
  starting at bit zero. Both rear cables are enabled for the Corolla.
- `scripts/analog.gd` maps axes and buttons. There is a
  [sample config](controls.example.cfg) for devices Godot exposes.
  Run `bin/run --script tests/analog.gd` to list connected devices.
  Its axis and gate tests use simulated inputs. Check pedal ranges,
  gate transitions and disconnect behavior in the game with hardware
  attached. Force feedback is unimplemented.
- `scripts/telemetry.gd` writes live data. `tests/contact.gd` measures
  the same eight cases on both versions by estimating slip from wheel
  rotation. `tests/patch.gd` checks dry and wet braking, the clutch,
  a single cable, flywheel coast and recording.

## The Climb checkpoint

- `scripts/climb.gd` grades a 1,408 m spur west of The Fork. The rise
  is compressed to 94 m. The climate and geography are fictional.
  Three wider shoulders and a turning area let you stop or reverse.
  A soft force pushes the car away from the water. There is no water
  simulation. The high terrain, firs, snow stakes and lake are drawn
  by `scripts/alpine.gd` and the surface and alpine shaders.
- Snow depth in metres occupies the fourth custom mesh component.
  The depth adds to terrain height. The struts then sink by a fraction
  of depth under load. Pressure darkens the track, reduces resistance
  and lowers grip. There is no mesh excavation or weather simulation.
  `scripts/audio.gd` mixes spray and crunch by contact and speed.
- `scripts/terrain_mesh.gd` splits the hillside into panels and keeps
  shared edges intact at a distance. The full mesh matches tire heights.
  The highway and east meadow retain full detail. With CRT,
  `scripts/mile.gd` caps 3D height at 1800 pixels. Clean and photo mode
  render at window size. See the [short performance check](milestones/03_BACKROADS.md#check-the-ascent-and-descent).
- Keep large terrain changes separate from suspension tuning. At the far
  ridge, `tests/ground.gd` evaluates the triangle plane at the queried XZ
  so rounding a weighted sum of world positions cannot skew the reference.

## Off the Pavement checkpoint

The dirt turn is on the right at 317 m along The Fork. Try **Shift + W**
in first or reverse on soft ground.

- `scripts/spur.gd` attaches a new curve to its parent. `scripts/hollow.gd`
  shapes the dirt, rut, mud and needles. Custom mesh channel 0 carries
  dirt, needles, mud and snow. Contact samples drive grip, sink, drag,
  the inspector and spatial sound.
- `scripts/tracks.gd` stores 64 m tiles at 8 pixels per metre. Each loaded
  tire writes pressure. `shaders/tracks.gdshaderinc` reads the same tiles.
  Recovery keeps the marks.
- `scripts/backroads.gd` builds grass, litter, the pump house, fencing,
  boulders and the overlook rail. Collision uses simple boxes. Ground’s
  steering differentiates the inside wheel. The tire shader and idle
  vapor are shared by both cars.

## The Fork checkpoint

- `scripts/fork.gd` owns the route between highway stations 124 and 374.
  Each knot is world X, elevation, northing (negative Z) and full width,
  all in metres. The curve runs 1,381 m. The right shoulder widens at
  711 m. Recheck the opening in `scripts/meadow.gd` if the crest moves.
- `scripts/branch.gd` connects two points on the west side of the
  highway with a Curve3D. It finds the nearest segment within 14 m
  of each affected vertex, then grades that vertex once. Its hooks set
  width, shade, height and grass/gravel weights. It currently supports
  a highway loop with spurs. Crossing paths still need design.
- The junctions preserve the lanes through 4 m from the highway centre.
  The west paint fades through vertex alpha. Signed branch offset in
  UV.y, scaled by 0.01, locates the wheel tracks in `shaders/surface.gdshader`.
  Use the surface weights for grip and sound. Keep the larger
  `back_road_ripple()` on gravel and the reference ride.
- `scripts/meadow.gd` adds collision trunks, ferns, loose stones and
  mossy rocks. The scattered small stones are decorative. Camera **7** and recovery
  share the branch proximity check. Camera clearance still covers
  ground only. The narrow shoulders drop away quickly at the crest.

## Ground checkpoint

A follow-up for hillside creep separates the resistance at rest from
the moving grip in `scripts/drive.gd`. Keep the slippery feel while
driving. The [hillside check](milestones/03_BACKROADS.md#holding-on-a-slope)
covers five meadow positions, neutral roll, both brakes, throttle and a
moving slide. The exact spot from the player’s screenshot is unknown.

- `scripts/meadow.gd` builds the land on the sky, water and trees in
  `scripts/coast.gd`.
- `scripts/ground.gd` bakes a 1,008 × 800 m patch in world coordinates. The
  original road profile guides extra columns near the highway. Ground
  grades the shoulders and fades pavement out at both ends. Its indexed
  mesh and `sample()` must agree on the diagonal in each cell.
- In `scripts/drive.gd` each strut samples height, face normal, grass,
  gravel and repairs at 120 Hz. Travel and load drive the **I** overlay.
  Grass reduces tire noise and grip.
- `scripts/meadow.gd` places firs and grass on the same terrain. Tree
  cylinders follow the Forest setting. The outer banks and shoreline
  have progressive resistance. Steep slopes can strand the car. The
  camera clears terrain but can pass through trees. Traffic is scripted
  and has no collision response. Tracks in grass last for the drive.

## Long Roof checkpoint

The first white wagon was an invented one with a roof rack, swapped with a
red sedan. Both are gone. `scripts/cars/corolla_body.gd` replaced them. The
old wagon is in the history as `scripts/wagon.gd`.

## Where Look Around left off

- `scripts/mile.gd` places the selected mount, applies `scripts/look_around.gd`
  and then updates `scripts/audio.gd` with the final listener pose.
  Right-drag orbits from exterior mounts. Scroll adjusts distance and
  **Esc** or middle click recenters. Terrain height keeps
  the lens clear.
- `scripts/body.gd` draws the tires, wheel covers and exhaust tip.
  `shaders/surface.gdshader` shades the road beneath the car and wheels.
  The visual contact patch flattens under load. Highway grades are unchanged.
- The exterior uses spatial sources for the engine, intake, exhaust,
  tires, seams, traffic and a quiet swell from the uphill tree line.
  The cabin retains the steady blower. Check the balance by ear.
- `scripts/free_camera.gd` owns photo controls during pause.
  `scripts/cabin.gd` draws the dashboard and two side views. Right-drag
  in the cabin uses the same glances as **Z/X**. The modeled cabin and
  Tim’s Cascade Style Jalapeño chips belong to [Driver’s Seat](milestones/06_DRIVERS_SEAT.md).

## What to keep

The car comes first. Leave room for a patient crawl through the trees
and a quick downshift on a descent. The Peninsula informs the landscape.
A turn that makes someone wonder where it goes is enough motivation.
Use the [art direction](DIRECTION.md) and [roadmap](ROADMAP.md) as guides.

- Keep the ’88 Corolla’s five-speed, optional shift assist and
  assisted clutch. Back up, rev in neutral and select first while rolling.
  **P** latches both rear wheels and **Space** locks them while held.
- Keep Soft CRT warm, with gentle bloom, faint lines and fine grain.
  Blue Hour defaults to 145% warmth, 40% mist and 40% wet sheen. Preserve
  the reflectors and the quiet, steady blower. **Tab** changes skies.
  Saved settings in `user://blue-hour.cfg` can change the review view.
- The smoother highway came from smaller ripples and seams in
  `scripts/road.gd`. That pass kept the original suspension. At a target 45 mph,
  RMS vertical acceleration at the driver’s eye fell from 2.253 to
  0.444 m/s². Contact Patch measured 0.441 m/s² on the highway. `tests/ride.gd` now holds
  the highway in this world to 0.72 m/s² at 45 mph. It measured 0.63.

## Checks and player review

All twenty-three [headless checks](#development) passed, including the parked
idle, the key in all four cars, a car from its own numbers, the gentle
slope hold, the gravel loop in both directions, the hollow and the full climb.
In 0.3.5 the rendered wagon made the lake turn and returned under power. The
three lighting studies were checked for glare and road visibility.
The hollow drive covered the wet rut, grass, needles, reverse and
tire flex. The headless check also measures suspension movement during
a launch, turn and stop.

Leave time for the player to judge the throttle at a crawl, the
sound of each surface, readability of the upper road in motion and
the downhill grip in the packed tracks. The parking areas and road
grades are hand tuned. Sound levels still need an ear check.
Check the 0.4 downshift, gravel stopping distance and the amount of
wheelspin on loose ground. Keep the rollback and handbrake tests intact.

At each section boundary update this handoff, the matching milestone and
the [roadmap](ROADMAP.md). Record what passed, what needs review and the
next drive, then commit the section locally.

## Development

The main scene assembles its contents at runtime. Start at
`scripts/mile.gd`. The highway is in `scripts/road.gd`, vehicle dynamics
in `scripts/drive.gd`, grip for each surface in `scripts/tire.gd`, and
scenery in `scripts/coast.gd` and `scripts/meadow.gd`. Each car has a
specification, a body and a voice in `scripts/cars/`. To start another car,
copy its specification and add it to `garage` in `scripts/mile.gd`. Then
choose a place and a light for its `postcard` and take the picture:

```sh
bin/run --audio-driver Dummy --script tools/postcards.gd -- eagle
```

Until then it gets a plain card with its name. The menu is in
`scripts/postcards.gd`. The map is in `scripts/map.gd`. The highway junctions are in
`scripts/branch.gd`, the gravel curve in `scripts/fork.gd` and the shared
terrain in `scripts/ground.gd`.
The two side roads are in `scripts/hollow.gd` and `scripts/climb.gd`.
Shared sound is in `scripts/audio.gd` and the live engine in
`scripts/engine.gd`.
The following checks run from the project directory using the launcher.

```sh
bin/run --headless --fixed-fps 24 --script tests/drive.gd
bin/run --headless --fixed-fps 120 --script tests/controls.gd
bin/run --headless --fixed-fps 120 --script tests/forest.gd
bin/run --headless --fixed-fps 60 --script tests/look_around.gd
bin/run --headless --fixed-fps 60 --script tests/garage.gd
bin/run --headless --fixed-fps 24 --script tests/eagle.gd
bin/run --headless --fixed-fps 24 --script tests/camry.gd
bin/run --headless --fixed-fps 24 --script tests/beretta.gd
bin/run --headless --fixed-fps 24 --script tests/ride.gd
bin/run --headless --fixed-fps 24 --script tests/crossing.gd
bin/run --headless --fixed-fps 24 --script tests/ground.gd
bin/run --headless --fixed-fps 120 --script tests/hillside.gd
bin/run --headless --fixed-fps 24 --script tests/fork.gd
bin/run --headless --fixed-fps 24 --script tests/hollow.gd
bin/run --headless --fixed-fps 24 --script tests/climb.gd
bin/run --headless --script tests/analog.gd
bin/run --headless --fixed-fps 60 --script tests/patch.gd
bin/run --headless --fixed-fps 24 --script tests/contact.gd
bin/run --headless --fixed-fps 24 --script tests/pad.gd
bin/run --headless --fixed-fps 24 --script tests/spec.gd
bin/run --headless --fixed-fps 60 --script tests/key.gd
bin/run --headless --fixed-fps 60 --script tests/postcards.gd
bin/run --headless --script tests/idle.gd
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- ground 0
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- edges
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- shift
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- places
bin/run --headless --fixed-fps 60 --script tests/weather.gd
bin/run --headless --fixed-fps 60 --script tests/drives.gd
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- corolla rules
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- eagle lake 40 out
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- beretta sandbox 50 back
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- corolla lanes
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- camry highway 55 out 40000-47000 wet
```

The ground check goes from 0 to 7, an eighth of the long road each. To drive
all of the road, give the cruise check 7 km at a time and run eight side by
side. `bin/run --script tests/trip.gd` measures frame times in a window.

The idle check listens in real time, so leave out `--fixed-fps`.

The drive check uses a scripted driver. The controls check sends key events
through the game. Run `bin/run --script tests/views.gd` on macOS to capture
the camera views in `/private/tmp/camber0.png` through `camber11.png`.

## How it’s built

On large displays, the CRT views are limited to 1800 pixels of 3D
height. The gauges, Clean view and photo mode retain full resolution.

The land continues past both ends of the pavement. Lighting changes on demand.
Droplets stay on the glass. The instrument panel and side-window trim are
drawn in 2D over a 3D world. A second camera supplies the mirror image.
The vehicle body is procedural, with synthesized sounds and approximate
gear ratios. There are no external asset dependencies.

Four spring and damper forces and friction-limited tire forces act on a
rigid body. Road contact uses the same height function as the scenery.
Traffic follows scripted paths without collision response. This is a
finite landscape with solid tree trunks and soft limits along the outer
banks and shore. Use Backspace if you get stuck. The tachometer, speedometer and trip
distance respond to driving. Fuel and temperature are illustrative.

**Low Beam** is reserved as a possible name for a later extension.
