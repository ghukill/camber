# Camber • 0.4 Contact Patch

*The comfort of being inside a car when the world outside is cold.*

[Milestones](docs/ROADMAP.md) · [Three lighting studies](docs/milestones/02_BLUE_HOUR.md#the-photographic-pass) · [Art direction](docs/DIRECTION.md) · [Blue Hour review](docs/milestones/02_BLUE_HOUR.md)

A drive on a fictional stretch of Washington’s Olympic Peninsula. Open
`project.godot` in Godot 4.7 and press F5. From the project directory,
launch in a centered 16:9 window that fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger view.

```sh
bin/run
```

![The Corolla at blue hour](docs/cockpit.png)

## Feel the tires

Try [Contact Patch](docs/milestones/04_CONTACT_PATCH.md) on the gravel.
Press **I** to see the tires take a load, spin or lock. On the same bend,
compare lifting off in gear with shifting to neutral. Use **.** to change
pavement grip. The wet sheen in the lighting panel stays independent.

A gamepad uses the left stick for steering, right trigger for throttle,
left trigger for braking and the shoulder buttons to shift. See
[wheel and pedal setup](docs/milestones/04_CONTACT_PATCH.md#analog-controls)
for alternate axes, clutch and shifter gates.

## Find your way

Press **M** to unfold the map. It shows every road, the shape of the land
and where you are. The car keeps rolling while you look. **M** or **Esc**
folds it again.

![The map, with the mountain road and the lake to the west](docs/map.png)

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

**Tab** changes the light. **I** shows the snow depth at each tire.

## Off the Pavement

Take The Fork and look for a dirt turn on your right after
about 320 m of gravel. In first gear
or reverse, hold **Shift + W** for a light foot on the throttle.
Follow the two ruts through mud, then cross the grass toward the firs.
**I** shows what each tire is touching. [Drive notes](docs/milestones/03_BACKROADS.md#off-the-pavement)

![The meadow at the end of the dirt road](docs/hollow.png)

## Try The Fork

About 70 metres from the start, look for a break in the white line on
the left. Check for traffic, slow down and turn uphill. [The Fork](docs/milestones/03_BACKROADS.md#the-fork)
winds through the firs for 1.38 km. Halfway along the gravel, look for a
wide spot on the right where you can park above the inlet.

![The wagon on the gravel climb](docs/fork-woods.png)

At the far end, turn right onto the highway to come back past the meadow.
**Backspace** recovers on the nearer road. **Enter** restarts the trip.

![A car passes the parked wagon above the inlet](docs/ground-road.png)

On the highway, try peeling right into the meadow instead.
Stop with two wheels on the grass. **I** shows each tire’s surface,
suspension travel and load.
Try looking back toward the highway while a car goes by.

## Two cars

![A postcard for each car](docs/postcards.png)

The game opens on a spread of postcards, one for each car. **A** and **D**
look through them and **W** drives the one on top. Or click a card, then
click it again. Press **8** to bring them out anywhere. The world waits
while you look, and the car you pick is parked in the same spot, facing the
same way. **Esc** puts them away.

- **Corolla.** The white wagon with black bumpers, on mesh wheels, with
  mudflaps. Front-wheel drive and a custom six-speed.
- **Eagle.** A 1983 AMC Eagle wagon, cream over copper brown. A slow-turning
  six, a five-speed and a switch for two or four driven wheels. It is
  heavier, leans more and lets go of the pavement sooner.

The Eagle starts in 4WD. Stop and press **Y** for 2WD, which drives only the
back wheels, or to go back. Try the climb in the snow both ways. To launch
directly in it and skip the postcards, run `bin/run -- --eagle`. The factory figures are in the
[Eagle notes](docs/EAGLE.md).

![The Eagle on the shoulder](docs/eagle.png)

![The Corolla in the same spot](docs/corolla.png)

Try [Look Around](docs/milestones/03_BACKROADS.md#look-around) with **2** for
chase. Right-drag around the car, scroll closer and release to hold the view.
**Esc** returns to the mount and **1** takes you back inside. Tap **J** for
the high beams, and **Tab** for Last Ferry and First Light.

## Turn the key

Stop somewhere under the trees and tap **K**. The engine winds down, the
exhaust ticks as it cools and water drips off the branches onto the roof.
Hold **K** to start it again. Let go too soon and it won’t catch. The
Corolla starts right up. The Eagle takes a little longer.

The engine sound is made live, one cylinder at a time. Press **9** to
compare it with the old loops. **,** opens sliders for the engine sound,
with a save slot for each car. [What to listen for](docs/milestones/05_WARM_IDLE.md#the-key-and-the-quiet)

## Take the Corolla out

The 1988 Toyota Corolla is a stylized interpretation with a custom six-speed.
It starts in first with shift assist on. The initial hold releases on throttle in gear.
A parking brake you apply with P stays on until you release it. Coast into the bends.
Try turning the fan off for a moment.

| Keys | Action |
| --- | --- |
| W / S or up / down | Throttle / service brake |
| A / D or left / right | Steer |
| E / Q | Shift up / down and take over shifting. Clutch stays assisted |
| K | Tap to switch the engine off, hold to start it |
| M | Unfold or fold the map |
| T | Toggle automatic shifting |
| N / R | Neutral / toggle reverse and first, even while moving |
| P / Space | Toggle rear-wheel lock / lock rear wheels while held |
| F / L / J | Cycle blower / toggle lights / switch low and high beams |
| Z / X | Hold to look left / right in the cabin |
| C | Cycle cameras |
| 8 | Pick a car from the postcards. It’s parked in place and keeps the trip |
| Y | In the Eagle, switch between 2WD and 4WD while stopped |
| Right drag | Orbit in exterior views, or glance left or right in the cabin |
| Scroll outside | Move closer or farther away |
| Esc / middle click | Ease back to the selected driving camera |
| 1–7 | Cabin, chase, body side, wheel, bumper, front, roadside |
| K | In photo mode, take a picture |
| Shift + W | Feather the throttle in first or reverse |
| I | Show tire slip, travel, load and clutch torque |
| Period | Cycle pavement grip through damp, wet and dry |
| Backslash | Start or stop a CSV in Godot’s user data directory |
| Backspace / Enter | Recover on the road / restart the trip |
| Tab | Change lighting, including in free camera |
| B | Open or close tuning. Use [ and ] to select, − and = to adjust |
| 9 | Switch between the live engine and the old loops |
| Comma | Open or close the engine sound sliders. Same keys as tuning |
| U / O / 0 in a panel | Save / recall / restore the factory settings |
| V | Cycle Soft CRT (default), Heavy CRT and Clean |
| H | Toggle controls |
| G | Pause and enter the [free camera](docs/milestones/02_BLUE_HOUR.md#free-camera). Press G or Esc to return |

To try a quick reversal, tap R and hold W for a moment to back up.
Keep W down, press N and let the revs climb while rolling backward.
Tap E to drop into first. Manual shifts can interrupt each other.
The assisted clutch models slip without drivetrain damage.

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

## Development

See the [development handoff](docs/HANDOFF.md#resume-here) for the current
build and [Contact Patch](docs/milestones/04_CONTACT_PATCH.md) for the
handling checks. [Warm Idle](docs/milestones/05_WARM_IDLE.md) is in progress.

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
```

The idle check listens in real time, so leave out `--fixed-fps`.

The drive check uses a scripted driver. The controls check sends key events
through the game. Run `bin/run --script tests/views.gd` on macOS to capture
the camera views in `/private/tmp/camber0.png` through `camber11.png`.
