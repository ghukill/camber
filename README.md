# Camber • 0.4 Contact Patch

*The comfort of being inside a car when the world outside is cold.*

[Milestones](docs/ROADMAP.md) · [Three lighting studies](docs/milestones/02_BLUE_HOUR.md#the-photographic-pass) · [Art direction](docs/DIRECTION.md) · [Blue Hour review](docs/milestones/02_BLUE_HOUR.md)

Two drives on a fictional stretch of Washington’s Olympic Peninsula. Open
`project.godot` in Godot 4.7 and press F5. From the project directory,
launch in a centered 16:9 window that fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger view.

```sh
bin/run
```

![The Corolla at blue hour](docs/cockpit.png)

## Feel the tires

Try [Contact Patch](docs/milestones/04_CONTACT_PATCH.md) on either drive.
Press **I** to see the tires take a load, spin or lock. On the same bend,
compare lifting off in gear with shifting to neutral. Use **.** to change
pavement grip. The wet sheen in the lighting panel stays independent.

A gamepad uses the left stick for steering, right trigger for throttle,
left trigger for braking and the shoulder buttons to shift. See
[wheel and pedal setup](docs/milestones/04_CONTACT_PATCH.md#analog-controls)
for alternate axes, clutch and shifter gates.

## Drive Backroads

Start in the ivory wagon on Ground with this command, or switch drives
with **9** and change bodies with **8**.

```sh
bin/run -- --ground --wagon
```

Take the first left, about 70 m from the start. After 320 m of gravel
there’s a dirt turn on the right. Keep going another 150 m and a narrow
road climbs away to the left. Stay on gravel for the loop home, or take
the left and follow the clearing sky up to the snow line.

![The wagon leaving two tracks on the upper road](docs/climb-tracks.png)

[The Climb](docs/milestones/03_BACKROADS.md#the-climb) gains 94 m over
1.41 km. Look for the first snow among the trees. Take it slowly where
the slush reaches the lane. Stop by the water, turn around and follow
your tracks downhill. At the bottom, turn right to retrace the gravel
to the first junction.

With the tuning panel closed, **U** parks before the climb, **O** (letter)
near the snow line and **0** (zero) beside the lake. **Tab** changes
the light. **I** shows the snow depth at each tire.

## Off the Pavement

In Ground, take The Fork and look for a dirt turn on your right after
about 320 m of gravel. **K** parks just before the turn. In first gear
or reverse, hold **Shift + W** for a light foot on the throttle.
Follow the two ruts through mud, then cross the grass toward the firs.
**I** shows what each tire is touching. [Drive notes](docs/milestones/03_BACKROADS.md#off-the-pavement)

![The meadow at the end of the dirt road](docs/hollow.png)

## Try The Fork

Press **9** to switch from the original mile to [Ground](docs/milestones/03_BACKROADS.md#ground).
About 70 metres from the start, look for a break in the white line on
the left. Check for traffic, slow down and turn uphill. [The Fork](docs/milestones/03_BACKROADS.md#the-fork)
winds through the firs for 1.38 km. Halfway along the gravel, look for a
wide spot on the right where you can park above the inlet.

![The wagon on the gravel climb](docs/fork-woods.png)

At the far end, turn right onto the highway to come back past the meadow.
**Backspace** recovers on the nearer road. **Enter** restarts the trip.
**9** switches landscapes and starts a fresh drive.

![A car passes the parked wagon above the inlet](docs/ground-road.png)

On the highway, try peeling right into the meadow instead.
Press **T** to stop with two wheels on the grass. **I** shows each tire’s
surface, suspension travel and load. **Y** parks farther into the meadow.
Try looking back toward the highway while a car goes by.

## The original mile

Press **8** to swap the red sedan for the [ivory wagon](docs/milestones/03_BACKROADS.md#long-roof)
and back again. Both use the same Corolla physics. To launch directly in the
wagon, run `bin/run -- --wagon`.

Try [Look Around](docs/milestones/03_BACKROADS.md#look-around) on the
original mile. Tap **T** for the gravel turnout and **2** for chase.
Right-drag around the car, scroll closer and release to hold the view.
Try **4** and drag a little to the right to get square to the front wheel.
Ease onto the throttle. **Esc** returns to the mount and **1** takes
you back inside.

![The Corolla seen from the moving camera at the turnout](docs/orbit.png)

Drive the first bend in Blue Hour. Tap **J** to try the high beams. To
skip to the shore, press **T** and hold **X**. Watch the ferry move past
the lights on the far shore. Tap **Tab** for Last Ferry and again for
First Light. Try **Y** for the second turnout, then follow the road past
the shuttered espresso stand.

## Take the Corolla out

The 1988 Toyota Corolla is a stylized interpretation with a custom six-speed.
It starts in first with shift assist on. The initial hold releases on throttle in gear.
A parking brake you apply with P stays on until you release it. Coast into the bends. Look for the first bend in the guardrail
where the shoulder widens around 0.23 miles. Slow down and cross the white
line onto gravel, stop, press P and watch the mirror. A car will come up
behind you. Try turning the fan off for a moment.

| Keys | Action |
| --- | --- |
| W / S or up / down | Throttle / service brake |
| A / D or left / right | Steer |
| E / Q | Shift up / down and take over shifting. Clutch stays assisted |
| M | Toggle automatic shifting |
| N / R | Neutral / toggle reverse and first, even while moving |
| P / Space | Toggle rear-wheel lock / lock rear wheels while held |
| F / L / J | Cycle blower / toggle lights / switch low and high beams |
| Z / X | Hold to look left / right in the cabin |
| C | Cycle cameras |
| 8 | Swap wagon and sedan without interrupting the drive |
| Right drag | Orbit in exterior views, or glance left or right in the cabin |
| Scroll outside | Move closer or farther away |
| Esc / middle click | Ease back to the selected driving camera |
| 1–7 | Cabin, chase, body side, wheel, bumper, front, roadside |
| 9 | Switch drives and start a new trip |
| U / O / 0 | In Ground with tuning closed, visit the climb entrance / snow line / lake |
| K | In Ground, start just before the dirt turn. In photo mode, take a picture |
| Shift + W | Feather the throttle in first or reverse in Ground |
| I | Show tire slip, travel, load and clutch torque on either drive |
| Period | Cycle pavement grip through damp, wet and dry |
| Backslash | Start or stop a CSV in Godot’s user data directory |
| T / Y | Original mile — first / second turnout. Ground — verge / meadow |
| Backspace / Enter | Recover on the road / restart this drive |
| Tab | Change lighting, including in free camera |
| B | Open or close tuning. Use [ and ] to select, − and = to adjust |
| U / O / 0 in the panel | Save this look / recall it / restore the factory settings |
| V | Cycle Soft CRT (default), Heavy CRT and Clean |
| H | Toggle controls |
| G | Pause and enter the [free camera](docs/milestones/02_BLUE_HOUR.md#free-camera). Press G or Esc to return |

To try a quick reversal, tap R and hold W for a moment to back up.
Keep W down, press N and let the revs climb while rolling backward.
Tap E to drop into first. Manual shifts can interrupt each other.
The assisted clutch models slip without drivetrain damage.

![Looking across the water at the first turnout](docs/turnout.png)

## Picture settings

**Tab** cycles through Blue Hour, Last Ferry and First Light. Each holds
its own six adjustments. Open **B** for sky light, mist, warmth, headlight
power, wet sheen and forest density. The simulation keeps running.

**U** saves the current look locally. **O** recalls its last save. **0**
restores factory levels for this session. Press **U** after **0** to keep
the factory levels. New drives start in Blue Hour with any saved adjustments.
The [review notes](docs/milestones/02_BLUE_HOUR.md) show the same bend and
turnout under each sky.

Press V while parked to compare [Soft CRT](docs/cockpit.png),
[Heavy CRT](docs/heavy.png) and [Clean](docs/clean.png). The guide shows
the current mode. Clean bypasses the entire display effect.

In Godot, select Display/Tube in mile.tscn and expand Material → Shader
Parameters. The Palette group controls shadow tint, light tint and
saturation separately from softness, halation, grain and scanlines.

## Prototype scope

On large displays, Ground limits the CRT views to 1800 pixels of 3D
height. The gauges, Clean view and photo mode retain full resolution.
Switching drives rebuilds the terrain and clears tire tracks.

The original route stops automatically at one mile. Ground continues past both ends of the pavement. Lighting changes on demand.
Droplets stay on the glass. The instrument panel and side-window trim are
drawn in 2D over a 3D world. A second camera supplies the mirror image.
The vehicle body is procedural, with synthesized sounds and approximate
gear ratios. There are no external asset dependencies.

Four spring and damper forces and friction-limited tire forces act on a
rigid body. Road contact uses the same height function as the scenery.
Traffic follows scripted paths without collision response. On the original
mile, going beyond the shoulder returns you to the lane. Ground is a
finite landscape with solid tree trunks and soft limits along the outer
banks and shore. Use Backspace if you get stuck. The tachometer, speedometer and trip
distance respond to driving. Fuel and temperature are illustrative.

**Low Beam** is reserved as a possible name for a later extension.

## Development

See the [development handoff](docs/HANDOFF.md#resume-here) for the current
build and [Contact Patch](docs/milestones/04_CONTACT_PATCH.md) for the
handling checks. [Warm Idle](docs/milestones/05_WARM_IDLE.md) is in progress.

The main scene assembles its contents at runtime. Start at
`scripts/mile.gd`. The route and its arc length are in `scripts/road.gd`,
vehicle dynamics in `scripts/drive.gd`, and scenery in `scripts/coast.gd`.
Ground adds the highway junctions in `scripts/branch.gd`, the gravel
curve in `scripts/fork.gd` and the shared terrain in `scripts/ground.gd`.
The two side roads are in `scripts/hollow.gd` and `scripts/climb.gd`.
Shared sound is in `scripts/audio.gd` and the Corolla’s own in
`scripts/corolla_voice.gd`.
The following checks run from the project directory using the launcher.

```sh
bin/run --headless --fixed-fps 120 --script tests/drive.gd
bin/run --headless --fixed-fps 120 --script tests/controls.gd
bin/run --headless --fixed-fps 120 --script tests/forest.gd
bin/run --headless --fixed-fps 60 --script tests/look_around.gd
bin/run --headless --fixed-fps 60 --script tests/long_roof.gd
bin/run --headless --fixed-fps 120 --script tests/ride.gd
bin/run --headless --fixed-fps 24 --script tests/crossing.gd
bin/run --headless --fixed-fps 24 --script tests/ground.gd
bin/run --headless --fixed-fps 120 --script tests/hillside.gd
bin/run --headless --fixed-fps 24 --script tests/fork.gd
bin/run --headless --fixed-fps 24 --script tests/hollow.gd
bin/run --headless --fixed-fps 24 --script tests/climb.gd
bin/run --headless --script tests/analog.gd
bin/run --headless --fixed-fps 60 --script tests/patch.gd
bin/run --headless --fixed-fps 24 --script tests/contact.gd
bin/run --headless --script tests/idle.gd
```

The idle check listens in real time, so leave out `--fixed-fps`.

The drive check uses a scripted driver. The controls check sends key events
through the game. Run `bin/run --script tests/views.gd` on macOS to capture
the camera views in `/private/tmp/camber0.png` through `camber11.png`.
