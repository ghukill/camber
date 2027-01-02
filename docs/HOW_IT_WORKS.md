# How it works

[Back to the README](../README.md)

Camber is made in Godot 4.7, all in GDScript. The cars, the sandbox and the
sounds are drawn and synthesized in code. The real roads are made ahead of time
from open map data. Everything is put together when the game starts, so begin
reading at `scripts/mile.gd`.

- [What’s where](#whats-where)
- [How the car drives](#how-the-car-drives)
- [Add a car](#add-a-car)
- [The real roads](#the-real-roads)
- [Sound, weather and picture](#sound-weather-and-picture)
- [Run the checks](#run-the-checks)
- [Where the numbers come from](#where-the-numbers-come-from)

## What’s where

| | |
| --- | --- |
| `scripts/mile.gd` | The main scene, the list of cars, and swapping cars and drives |
| `scripts/drive.gd`, `drivetrain.gd`, `tire.gd` | The car’s body, its engine and gears, and grip |
| `scripts/automatic.gd` | The torque converter and its gearbox |
| `scripts/cars/` | A specification, a body, a dash and a voice for each car |
| `scripts/cabin.gd`, `body.gd` | What every dash and every body share |
| `scripts/postcards.gd`, `drives.gd` | The car picker and the drive picker |
| `scripts/road.gd`, `ground.gd`, `meadow.gd`, `coast.gd` | The sandbox’s highway, land and scenery |
| `scripts/branch.gd`, `fork.gd`, `hollow.gd`, `climb.gd` | The sandbox’s side roads |
| `scripts/map.gd` | The sandbox’s map, painted from the land itself. Place names are in `places` |
| `scripts/highway/` | The real roads: loading, land, trees, signs and map |
| `scripts/cruise.gd` | Cruise control and lane keeping |
| `scripts/weather.gd`, `glass.gd` | Rain, fog and wet roads, then drops and wipers |
| `scripts/engine.gd`, `audio.gd`, `hush.gd`, `scrub.gd` | The live engine, the world, the quiet after the key, and the tires |
| `scripts/head.gd`, `look_around.gd`, `free_camera.gd` | The cameras |
| `scripts/analog.gd` | Gamepads and wheels |
| `tools/` | Makes the postcards, pictures, roads and the paper map |

## How the car drives

The car should have more in it than you normally use, and answer at once. The
driver supplies the restraint. There is no traction control.

- A rigid body on four springs moves 120 times a second. Each step splits into
  eight smaller ones that pass torque between the engine, clutch, differentials
  and wheels.
- Each wheel reads height, slope and surface from the same land you see.
  Steering and braking share the grip each tire has.
- A tire builds to a peak, then settles to a sliding grip. Pavement peaks early
  and lets go. Loose ground builds slowly. A spinning tire bites for a moment,
  then polishes its own hole. Lift, roll onto fresh ground and it bites again.
- A locked tire holds hard at a crawl and skims as speed builds. `HOLD` and
  `SLIDE` in `scripts/tire.gd` are the two ends. `PLOW` and `GRAB` give the foot
  brake more bite around town. The handbrake gets none of that, so it still
  whips the tail around.
- `BUMP` adds small stones and clumps that only the suspension feels.
  `scripts/heaves.gd` adds big bumps you can see.
- `scripts/head.gd` moves the camera and never the car. It stands in for the
  push in the back that a screen can’t give.
- The engine doesn’t stall, and nothing breaks.
- Other traffic follows a script and can’t be hit.

Press **I** for live readings. **Slip** is tread speed minus road speed, so a
spinning tire is positive and a locked one is negative. Backslash records them
to a CSV in Godot’s user folder and prints the path.

## Add a car

1. Copy a specification in `scripts/cars/`, such as `corolla.gd`, and change the
   numbers. `driven` picks the front, rear or all four wheels. Fill in
   `converter` for an automatic, as `beretta.gd` does, or `center_lock` for a
   diff lock, as the Camry does. `turbo` adds one, as in `volvo940.gd`, and
   `coupling` ties the axles together all the time, as in `forester.gd`.
2. Give it a body, a dash and a voice, and name them in `body`, `dash` and
   `voice`. `scripts/body.gd` draws a body from outline tables. In the voice,
   `LIVE` holds the engine’s sound. The later cars share more: outlines, glass
   and lamps in `coach.gd`, gauges in `console.gd` and sounds in `voice.gd`.
3. Add it to `garage` in `scripts/mile.gd`.
4. Fill in `postcard` with a place to park, the light and the camera. Then print
   its card. The lettering needs the fonts on a Mac, but the game doesn’t.

```sh
bin/run --audio-driver Dummy --script tools/postcards.gd -- eagle
```

Keep limits as lists. Godot rounds a `Vector2` to 32 bits, which slightly
changes the drive.

The notes on the [Eagle](EAGLE.md), [Camry](CAMRY.md), [Beretta](BERETTA.md) and
[the six after them](SIX_CARS.md) say what each was modeled from.

## The real roads

`tools/bake_road.py` turns map, height and tree data into small files in
`roads/`. The game loads the pieces near the car in the background and drops the
ones behind. Positions lose precision far from the center, so the world shifts
back under the car in whole kilometers as you go.

A place is a distance in meters from the Port Townsend end, and +1 is the way
toward Lake Crescent.

Real: the line of the road, its grade and banking, the lanes, speed limits and
bridges, the shape of the ground, the water, and where the woods and fields are.
Invented: the kinds of trees, the guardrails, where exactly the signs stand, and
the side streets past their first few yards. The height data around Lake
Crescent is old and coarse, so the ground there is smoothed the most.

To make more road, change the route in `tools/bake_road.py`, then run:

```sh
uv run tools/bake_road.py --cache /some/folder --workers 9
uv run tools/bake_map.py --cache /some/folder
```

The first run downloads a few gigabytes into the cache folder. Everything in
`roads/olympic` is replaced. Places you can start from are in `PLACES` in
`scripts/drives.gd`, and `tools/snapshots.gd` takes their pictures. The sources
and their licenses are in [`roads/README.md`](../roads/README.md).

Measured on an M2 Max in a 2560 by 1440 window, gliding down the road at
120 m/s: half the frames took under 5.2 ms, or 6.0 in heavy rain, and 10 of
7,386 took longer than 16.7 ms.

Cruise control works the driver’s own gas, brake and wheel and adds no grip.
In the sandbox every car stayed within 0.2 m of the middle of the lane at up to
50 mph. At 65 the tightest bend carried them 0.3 to 0.8 m wide, and the 240 went
widest. `SLOW_FOR_BENDS` in `scripts/cruise.gd` switches off the slowing, and
`LEAN` sets how much grip a bend may use first.

## Sound, weather and picture

- **Engine.** Speeding up a loop raises every sound in it together. In a real
  engine only the firing speeds up, and the pipe, air box and block keep their
  own pitch. So `scripts/engine.gd` sends one pulse per cylinder through those
  parts. It runs on its own thread and uses about 8% of one core. Script
  variables are slow there, so `render()` works in locals.
- **Cabin.** One filter stands in for the firewall and another for the glass.
  The tire sounds skip them on purpose, so you can hear the grip going.
- **Weather.** Rain, fog and cloud each ease from 0 to 1. One number, `soak`,
  sets both how wet the road looks and how it grips. At 0 the road is exactly as
  it was.
- **Picture.** With the CRT look on, the 3D picture is at most 1800 pixels tall.
  The gauges, Clean view and photos use the full resolution. The dash is drawn
  in 2D over the 3D world.

## Run the checks

Each check is a script. Run them from the project folder, several at once if you
like.

```sh
bin/run --headless --fixed-fps 24 --script tests/drive.gd
```

| `--fixed-fps` | Checks in `tests/` |
| --- | --- |
| 24 | `drive` `eagle` `camry` `beretta` `stable` `ride` `crossing` `ground` `fork` `hollow` `climb` `contact` `pad` `spec` |
| 60 | `look_around` `garage` `patch` `key` `postcards` `weather` `drives` |
| 120 | `controls` `forest` `hillside` |
| Leave it out | `analog` `idle` |

The long road and cruise control take arguments, also at 60:

```sh
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- ground 0
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- edges
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- shift
bin/run --headless --fixed-fps 60 --script tests/highway.gd -- places
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- corolla rules
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- corolla lanes
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- beretta sandbox 50 back
bin/run --headless --fixed-fps 60 --script tests/cruise.gd -- camry highway 55 out 40000-47000 wet
```

`ground` goes from 0 to 7, an eighth of the road each. Three more need a window:
`tests/trip.gd` and `tests/performance.gd` measure frame times, and
`tests/views.gd` saves a picture from every camera.

## Where the numbers come from

The tires follow the TMeasy handling model by Georg Rill. Sliding grip on loose
ground started from the measurements of
[Cenek, Jamieson and McLarin](https://saferroadsconference.com/wp-content/uploads/2016/05/Peter-Cenek-Frictional-Characteristics-Roadside-Grass-Types.pdf),
who also reproduce Noon’s 1994 table.

| Wheels locked at speed | Camber, first second from 60 mph | Measured cars, whole stop from 40 km/h |
| --- | ---: | ---: |
| Gravel and dirt road | 0.42 g | 0.35 g |
| Dry grass | 0.43 g | 0.36–0.38 g |
| Snow | 0.29 g | 0.20–0.25 g |

At walking pace our tires grip far more than the measured ones, up to about
0.9 g, because it feels right on these hills. The grip under power, the digging
and the bumps are tuned by feel too. Snow assumes winter tires.

The Corolla reaches 60 mph in 10.3 s on damp asphalt, against a rough 10–12 s
published for a close relative of its engine. `tests/pad.gd` drives one car on
each surface and holds all of this in place. `docs/telemetry` has two recordings
of the Corolla from before and after its first physics rework.
