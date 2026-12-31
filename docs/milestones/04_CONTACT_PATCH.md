# 0.4 • Contact Patch

[Roadmap](../ROADMAP.md) · Playable

*There was a dip just after the bend. The car took a moment to settle, and I knew exactly when to give it gas again.*

## Work

Use the [Backroads ride comparison](03_BACKROADS.md#ride-reference) to
separate changes to the suspension from changes to the ground. Repeat
each maneuver on the original mile and on the new terrain.

- [x] Record speed, engine speed, wheel slip and suspension travel. Save a baseline for the Corolla before changing the model.
- [x] Add flywheel inertia, clutch torque, driveline lash, wheel inertia and progressive tire slip. Preserve the rollback maneuver.
- [x] Tune compression and rebound, front/rear balance, steering return and wet braking. Allow vehicle-specific handbrake layouts.
- [x] Map analog throttle, brake and steering first. Exercise the clutch and H-pattern bindings with simulated devices.
- [ ] Check a physical controller, wheel, pedal set and H-pattern shifter when available.

**Drive** — Compare a gentle downhill coast, a hard downshift, a mid-corner
lift and a gravel stop. Each should feel distinct through the chassis.

## One stretch, four ways

Start with `bin/run -- --wagon`. Leave shift assist on for a first drive.
Use **I** on either landscape to open the contact panel. On Ground the
panel also shows snow depth, height and slope.

![The live tire and clutch readings above the dash](../contact.png)

- **Coast.** Let the car build speed downhill. Lift, then try the same
  stretch in neutral. Listen for the flywheel to wind down.
- **Downshift.** Around 25–30 mph, use **Q** to take over. Try a shift
  from second to first. Watch the front tires catch as the clutch
  brings the engine up to speed. **M** restores shift assist.
- **Lift.** Hold a gentle bend in second. Release the throttle and watch
  the front struts compress. The inside front travels farther out as
  the outside tire takes the load.
- **Stop.** Compare braking on a wide gravel shoulder and the lane.
  **.** cycles pavement grip through damp, wet and dry. The parking
  brake still locks both rear wheels. Try **Space** briefly with **4**
  on the front wheel, then orbit to the rear.

**Slip** is signed tread speed minus forward speed at the contact in m/s.
Moving forward, positive slip means a spinning tire. A locked tire
reads close to the negative of road speed. **Travel** is strut length
in millimetres. **Load** is normal force in newtons. Positive clutch
torque drives the wheels, negative torque drives the engine.

## What changed

The chassis runs at 120 Hz. Each tick uses eight shorter steps to
exchange torque between the flywheel, assisted clutch, front differential
and four wheels. A small gap in the driveline takes up on torque
reversal. Steering and braking share each tire’s available grip.
The front carries about 58% of static weight on level pavement.
Rebound damping is stronger than compression. These are fictional
Corolla tuning choices. The two bodies still share the same setup.

The clutch opens at idle and during a hard stop. The assisted driver
lifts briefly when engaging a much slower gear shaft. You can still
roll backward, select neutral, rev and choose first before stopping.
Shift assist uses road speed to avoid chasing a spinning driven wheel.
There is no stall, damage, ABS or force feedback model.

## Analog controls

| Gamepad | Action |
| --- | --- |
| Left stick | Steering with a centre dead zone |
| Right / left triggers | Throttle / brake |
| Right / left shoulders | Shift up / down |
| A / B | Hold parking brake / neutral |
| X / Y | Reverse or first / toggle shift assist |

Keyboard input remains available. Godot’s first connected joypad is
the default. For a wheel, copy the [configuration example](../controls.example.cfg)
to `user://controls.cfg`, edit it and restart. On macOS the standard
folder is `~/Library/Application Support/Godot/app_userdata/Camber/`.
Run `bin/run --script tests/analog.gd` to list devices visible to Godot.

Each axis can name a device. Set `rest` and `full` to the neutral and
fully applied readings. Reverse those values for an inverted pedal.
Use `curve=false` for linear steering. A clutch pedal adds disengagement
to the assisted clutch. H-pattern gates use held buttons. Leaving a
gate selects neutral. Set an unused axis or button to `-1`. The example
assumes a separate shifter and an inverted clutch. Check those bindings
before using it. No joypads were detected during development. The axis,
pedal and gate checks used simulated inputs.

## Repeat the measurement

Backslash starts or stops a 120 Hz CSV in `user://`. The console prints
the full path. Each file includes speed, rpm, gear, throttle, brake,
steering angle, clutch torque and pavement wetness, plus angular speed,
longitudinal slip, sideways speed, travel, load and grip for each wheel.
The panel shows REC while the recorder is running.

```sh
bin/run --headless --fixed-fps 24 --script tests/contact.gd
bin/run --fixed-fps 60 --script tests/patch.gd -- --wagon
bin/run --script tests/analog.gd
bin/run --headless --fixed-fps 120 --script tests/ride.gd
```

The first command writes `/private/tmp/camber-contact.csv` on macOS.
Compare the [0.3.5 baseline](../telemetry/corolla-035.csv) with
[0.4](../telemetry/corolla-040.csv). Each file has 240 samples at
10 Hz across four maneuvers on both landscapes. The comparison uses
tread rotation to estimate slip because 0.3.5 had no separate wheel
speeds. The live recorder uses the solver’s contact velocity directly.

The moving tests start near 13 m/s. Gravel stops start near 7 m/s on
the wide shoulder of the mile and on The Fork in Ground. Compare each
drive with its own baseline. A separate level-of-grip check coasts
in neutral from 14 m/s at station 146 on the original mile and applies
full brakes. Dry pavement took 12.70 m and wet pavement took 14.49 m.
These are simulation results for this car and stretch of road.

### What to feel on the next drive

| Maneuver | Mile 0.3.5 | Mile 0.4 | Ground 0.3.5 | Ground 0.4 |
| --- | ---: | ---: | ---: | ---: |
| Neutral coast, speed after 3 s (m/s) | 13.54 | 13.50 | 13.54 | 13.51 |
| Downshift to first, speed after 3 s (m/s) | 11.92 | 9.63 | 11.95 | 9.61 |
| Lift in the bend, speed after 3 s (m/s) | 12.89 | 12.73 | 12.89 | 12.72 |
| Gravel stop, distance (m) | 4.30 | 5.49 | 3.55 | 4.22 |

These are end-of-run readings from the physics ticks. The CSVs
sample the motion at 0.1 s intervals. The gravel run includes a
powered approach, so wheelspin at brake onset affects the result.
For a matched rolling start use the separate neutral braking check.

The biggest change is the pull of first gear as the clutch catches.
The 45 mph highway ride remained close to the original, with vertical
acceleration at the driver’s eye measuring 0.441 m/s² RMS against
0.444 m/s² before. Judge the downshift and the longer gravel stops
in the car before using these values as tuning targets.

## Physics pass

The off-road driving felt wrong, and the player asked for a rework before
anything else. Exaggerate everything a bit. The car should have more in it
than you normally use and answer at once, so that holding back is what
makes it feel real. The driver supplies the restraint, never the game.

- [x] A flat test pad with one Corolla per surface, and a hill.
- [x] Part-throttle torque. The key is the whole pedal and answers quickly.
- [x] Tires with their own curve for every surface.
- [x] Weight. Tires bite at a crawl and skim at speed, and the body settles.
- [x] Body. Lean, dive and squat, and a livelier car all round.
- [ ] One specification file per car.

`bin/run --headless --fixed-fps 24 --script tests/pad.gd` runs the pad.
Tilting gravity makes its hill.

### Tires

`scripts/tire.gd` follows the TMeasy handling model by Georg Rill. A tire
builds to a peak, then settles to a sliding value. Pavement peaks early
and lets go. Loose ground builds slowly.

There is no traction control. Spinning the front tires and fluttering **W**
to find grip is part of the drive. A spinning tire bites for a moment, then
polishes the hole it dug over about a third of a second. Lift, roll onto
fresh ground and it bites again. `wear()` holds the timing. Shift assist
remembers your effort for a second or so and holds first through a flutter.
An old rule that cut the gas after a gear change with the wheels spinning
is gone.

| Six seconds from rest | 0.4, W held | Now, W held | Now, fluttered |
| --- | ---: | ---: | ---: |
| Gravel, 12% grade | 11 mph | 21 mph | 22 mph |
| Snow, 12% grade | 7 mph | 17 mph | 22 mph |
| Gravel, 18% grade | 4 mph | 11 mph | 17 mph |
| Grass, 18% grade | 3 mph | 7 mph | 14 mph |
| Snow, 18% grade | 1 mph | 7 mph | 18 mph |

Fluttered means W down for 0.2 s and up for 0.1 s, repeated without
looking at the wheels.

### Weight

The player described the car as a mathematical box sliding on plastic.
Three things were behind it.

- **One sliding grip at every speed.** A locked tire now bites hard at a
  crawl, where the weight presses it into the ground, and skims as speed
  builds. Half the bite is gone by 6 m/s. HOLD and SLIDE are the two ends.
- **The car froze when it stopped.** The hold used to lock the body in the
  middle of its dive. The tires now stay planted while the body swings over
  them. From 20 mph the nose dips 3.8 degrees, rocks back 0.5 and rests.
- **Perfectly smooth ground.** BUMP adds clumps and stones up to about 2 cm
  that only the suspension feels. The visible mesh is unchanged.

| Every brake on, 10 mph down a 30% grade | Before | Now |
| --- | ---: | ---: |
| Gravel | 12.2 m | 2.2 m |
| Grass | 10.6 m | 2.1 m |
| Snow | Did not stop in 6 s | 3.2 m |

A quarter of the open grass and snow is steeper than 31%. On fourteen real
slopes from 8% to 47%, the car stops from 10 mph within 4 m and holds.

| Wheels locked at speed | Now, first second from 60 mph | Measured cars, whole stop from 40 km/h |
| --- | ---: | ---: |
| Gravel and dirt road | 0.42 g | 0.35 g |
| Dry grass | 0.43 g | 0.36–0.38 g |
| Snow | 0.29 g | 0.20–0.25 g |

The measured values are from [Cenek, Jamieson and McLarin](https://saferroadsconference.com/wp-content/uploads/2016/05/Peter-Cenek-Frictional-Characteristics-Roadside-Grass-Types.pdf),
who also reproduce Noon’s 1994 table. Their cars did grip better at walking
pace, 0.42 g against 0.36 g on long dry grass. Ours goes much further, up to
about 0.9 g, because it feels right on these hills. The grip under power,
the digging and the bumps are tuned for the drive too. Snow assumes winter
tires. The model leaves out the lag as a tire builds side force and the
self-centring torque.

### Lively

| Damp asphalt | Before this step | Now |
| --- | ---: | ---: |
| Time to answer the wheel at 30 mph | 0.34 s | 0.25 s |
| Lean at full lock, 30 mph | 5.8 degrees | 8.6 degrees |
| Nose dive from 30 mph | 2.2 degrees | 3.8 degrees |
| Squat under full throttle | 1.0 degree | 1.7 degrees |
| Cornering at full lock, 30 mph | 0.83 g | 0.91 g |
| 0–60 mph | 12.1 s | 10.3 s |

LEAN and DIVE in `scripts/drive.gd` soften the body’s roll and pitch
without lowering the car. EAGER in `scripts/drivetrain.gd` is the extra
engine torque. VACUUM is the drag of a closed throttle, so a lift bites,
tips the nose and brings spinning wheels back sooner. In a slide the wheel
turns further toward the slide, as far as the tail has come out. You still
have to steer there. A 0.4 s pull on the handbrake at 30 mph swings the
tail out about 20 degrees and can be caught. Hold it longer and the car
goes around.

More power was tried. At 1.25 the wheels ran to the limiter on loose
ground and quick taps could not bring them back.

### Feel

A screen gives you no push in the back, so the view and the sound carry it.

- `scripts/head.gd` moves the camera, never the car. The driver’s head
  swings against the car, bobs over bumps and looks slightly into a turn.
  The chase camera trails the tail. The view widens up to 9 degrees with
  speed.
- `scripts/scrub.gd` makes tires audible. On pavement they scrub from about
  60% of their grip, then sing once they slide. Loose ground tears. Hard
  landings thump.
- The wheel moves half again as fast away from center and returns as it
  did. The car answers at 30 mph in 0.20 s, down from 0.25. Power is
  unchanged.
- SETTLE in `scripts/drive.gd` slows a car in gear with the gas released
  below about 10 mph. It waits out a quick lift, so fluttering costs
  nothing. Neutral still rolls.

| Foot off at 9 mph | Before | Now |
| --- | ---: | ---: |
| Level pavement | 2.6 mph after 8 s | Stops in 2.1 s |
| Pavement, 5% downhill | 4.2 mph, never stops | Stops in 2.8 s |
| Snow, 12% downhill | 7 mph, never stops | Rolls on, slower |
| Pavement, 25% downhill | Rolls on | Rolls on |

`scripts/heaves.gd` adds a few big bumps to the terrain mesh, so they can be
seen and avoided. The gravel loop has 25, from 11 to 20 cm. The mountain
road has 15 and the hollow trail 6. Mounds up to 28 cm stand in the fields.
The highway stays smooth.

### Engine

Torque used to follow the pedal in a straight line. An engine at low revs
nearly fills its cylinders through a small opening, so half throttle now
gives most of what full throttle does. Shift assist holds each gear to
5,200 rpm with your foot flat, and still changes up early when you lift.
On damp asphalt, half throttle to 20 mph went from 7.7 s to 2.6 s.
Full throttle to 60 mph takes 10.3 s, against a rough 10–12 s published
for a close relative of this engine.

An automatic traction help was tried and removed. It held the snow climb
to 14% throttle and pumped the pedal up to 11 times a second.
