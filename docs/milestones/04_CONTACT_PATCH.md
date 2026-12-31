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

The off-road driving felt wrong in a way more grip would only have hidden.
This pass works from measured cars. Drive each step before starting the next.

- [x] A flat test pad with one Corolla per surface and published targets.
- [x] Part-throttle torque and a gentler keyboard foot.
- [ ] Tires. Port the TMeasy equations with separate values per surface.
- [ ] Body. Anti-roll bars, weight transfer and suspension.
- [ ] One specification file per car.

`bin/run --headless --fixed-fps 24 --script tests/pad.gd` runs the pad.
LATER marks a target that waits on the tires. It does not fail the run.

### Engine and foot

Torque used to follow the pedal in a straight line. An engine at low revs
nearly fills its cylinders through a small opening, so half throttle now
gives most of what full throttle does. Shift assist holds each gear to
5,200 rpm with your foot flat, and still changes up early when you lift.

A key is all or nothing. With traction help, holding **W** eases the
throttle when the driven tires pass about 20% slip and feeds it back as
they bite. **Comma** turns it off. Analog pedals are never touched. **I**
shows how much throttle the car is getting.

| Pad, damp asphalt | Before | Now | Target |
| --- | ---: | ---: | --- |
| 0–20 mph, half throttle | 7.7 s | 3.1 s | |
| 0–60 mph, full throttle | 15.0 s | 12.4 s | About 10–12 s |

The 15.0 s figure already includes the new throttle. Full throttle was
not timed to 60 mph before it.

| Full throttle from rest | Wheelspin, help off | Wheelspin, help on |
| --- | ---: | ---: |
| Gravel | 169% | 19% |
| Grass | 203% | 19% |
| Snow | 264% | 19% |

Wheelspin is the mean from 0.5 to 3 s, measured at the earlier shift
point. A front-wheel-drive car is short of grip on loose ground, so the
help tidies up the launch without making it much quicker.

### What the tires have to match

| Full braking from 40 km/h | Ours | Measured cars, wheels sliding |
| --- | ---: | ---: |
| Gravel and dirt road | 0.50–0.55 g | 0.35 g |
| Dry grass | 0.46 g | 0.36–0.38 g |
| Snow | 0.38 g | 0.20–0.25 g |

Loose ground has too much grip today, not too little. The measured values
are from [Cenek, Jamieson and McLarin](https://saferroadsconference.com/wp-content/uploads/2016/05/Peter-Cenek-Frictional-Characteristics-Roadside-Grass-Types.pdf),
who also reproduce Noon’s 1994 table. A tire near its peak pulls harder
than a sliding one, so keep the two apart in the new model.
