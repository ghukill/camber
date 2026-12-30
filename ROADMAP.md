# Camber • Development roadmap

**The comfort of being inside a car when the world outside is cold.**

Each milestone ends with a drive we can repeat. Keep the original mile as a
reference even when more roads arrive. Check the [art direction](docs/DIRECTION.md)
before changing the look, pace or sound.

## 0.1 • First Mile — playable, saved as v0.1

- [x] A fictional mile along the Olympic Peninsula with bends, grades, two gravel turnouts and sparse traffic.
- [x] A stylized 1988 Corolla with a custom six-speed, optional shift assist, free revving and a rear handbrake.
- [x] Live mirror, amber gauges, seven cameras, adjustable fan and Soft CRT.

**Drive** — Back up, rev in neutral, drop into first, complete the mile, then
stop at a turnout and watch a car pass. Keep this in the regression tests.

## 0.2 • Blue Hour — in progress

- [x] Give the sky depth with broken cloud, uneven stars, a fading warm horizon and moonlight.
- [x] Separate the far shore into distinct ridges. Carry the moon and shore lights onto the water.
- [x] Create a shaded approach and a clear reveal at the first turnout. Vary roadside vegetation and soften the forest floor.
- [x] Put mist in low pockets. Let headlight beams find wet paint, small reflectors and repairs in the asphalt.
- [x] Allow live tuning of sky, fog, warmth, lamps, forest and wetness without restarting.
- [ ] Review the drive in motion with the player. Tune where eyes adjust, what the headlights reach around bends and how early the water appears.
- [x] Second detail pass on the lived-in highway. Try a weathered mailbox, utility lines and a secluded lit window. Keep the best few.
- [x] Sample the forest with the live mirror at the larger review size. See [review notes](docs/BLUE_HOUR.md).
- [ ] Check passing traffic in mist and transitions between camera angles over a sustained drive.

**Drive** — Begin facing the moon. Follow the yellow lines into the trees.
Notice the water through a gap before the first pull-off. Park there, switch
off the lamps, look right and let a car go by. At each step, check that you
can still read the gauges and find the road without opening a menu.

## 0.3 • Driver’s Seat — planned

- [ ] Block out the cabin around the current eye point. Match the gauge sightlines, hood height and mirror before adding trim.
- [ ] Model the dash, door cards, velour, vents, mechanical odometer, gear lever and steering column. Animate from actual vehicle state.
- [ ] Wire the dimmer, dome light, glove box, window and ventilation. Add subtle head movement, mirror wear and a swinging key.
- [ ] Check the passenger view and glass reflections at every brightness setting.

**Drive** — Shift through the gears, glance at the moving lever, park,
turn on the dome light and find the passenger footwell.

## 0.4 • Contact Patch — planned

- [ ] Record speed, engine speed, wheel slip and suspension travel. Save a baseline for the Corolla before changing the model.
- [ ] Add flywheel inertia, clutch torque, driveline lash, wheel inertia and progressive tire slip. Preserve the rollback maneuver.
- [ ] Tune compression and rebound, front/rear balance, steering return and wet braking. Allow vehicle-specific handbrake layouts.
- [ ] Map analog throttle, brake and steering first. Then test wheel, pedal and H-pattern hardware where available.

**Drive** — Compare a gentle downhill coast, a hard downshift, a mid-corner
lift and a gravel stop. Each should feel distinct through the chassis.

## 0.5 • Warm Idle — planned, sound is a priority

- [ ] Build a quiet reference mix at a standstill. Replace harsh loops with layered original or licensed engine, induction and exhaust sounds under load and on overrun.
- [ ] Mix tire noise by surface, wheel slip and speed. Place passing traffic in space with distance, direction and Doppler.
- [ ] Model cabin muffling, a cracked window, wind in needles, drips and distant trucks. Keep the blower low and steady.
- [ ] Add starter, cold idle, ignition off and a cooling exhaust. Check transitions with headphones and laptop speakers.

**Drive** — Park above the water, crack the window, shut off the engine and
listen for a minute. The change in acoustic space should be obvious with eyes closed.

## 0.6 • County Line — deferred until the mile feels right

- [ ] Choose a short Peninsula reference stretch. Verify source licenses, attribution, elevation and alignment quality before import.
- [ ] Convert road and elevation data to local coordinates. Compare curve radii, grades and shoulder clearances with the source.
- [ ] Fit road cuts, geology, drainage and plant communities by hand where they matter. Preserve a recognizable bend and sightline.

**Drive** — Recognize a familiar stretch from the driver’s seat. Keep the
fictional mile available for tuning. No mapping dependency in Blue Hour.

## 0.7 • Open Road — planned

- [ ] Stream neighboring sections without visible gaps. Support two-way trips, stopping, turning around and resuming.
- [ ] Add traffic that reacts to the player, passing places and believable gaps between cars.
- [ ] Transition between drizzle, clearing night and early morning with changing traction, wipers and light.
- [ ] Give a second car its own steering, mechanical sounds, seating position and suspension.

**Drive** — Take a longer trip with no objective, stop when the view asks for it
and drive home in different weather.

**Reserved title** — Low Beam, possibly for a future extension.
