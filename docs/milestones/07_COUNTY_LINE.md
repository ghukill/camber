# 0.7 • County Line

[Roadmap](../ROADMAP.md) · Next · the real Highway 101

*I know where we were. I’d know that cut in the rock even if the sign was gone.*

On December 31, 2026 the player chose to build the whole Highway 101 loop
around the Olympic Peninsula, one stretch at a time, starting at Lake Crescent.
Everything here assumes the full loop from the first mile.

## The loop

The player's own route, 360 miles and a little over seven hours,
counterclockwise from Olympia. 101 doesn't close by itself, so US 12 and State
Route 8 finish the circle. It also drives out to Port Townsend and back.

| Leg | Road | Miles | Status |
| --- | --- | --- | --- |
| Olympia to Discovery Bay | 101, up Hood Canal | 86 | |
| Out to Port Townsend and back | SR 20 | 26 | |
| Discovery Bay to Port Angeles | 101 | 34 | |
| Port Angeles to Forks | 101, along Lake Crescent | 56 | Lake first, 14 mi |
| Forks to Humptulips | 101, by Kalaloch and Lake Quinault | 82 | |
| Humptulips to Aberdeen | 101, through Hoquiam | 26 | |
| Aberdeen to Olympia | US 12, SR 8, 101 | 49 | |

The route meets Lake Crescent from the east, with the water on the right.
Every stretch can be driven both ways.

## Decisions

- **One address for everything.** A place on the loop is a distance along it,
  counted from Olympia. Port Townsend is a branch with its own count. Scenery, signs, saves and the map all use that, so a new stretch slots in
  without moving the old ones.
- **Sections load around the car.** Keep a couple of miles, load ahead in the
  background and drop what’s behind. No loading screen on the road. The world
  shifts back under the car now and then, since positions lose precision far
  from the center.
- **Baked, then dressed.** A tool turns map and height data into small files,
  one per section. Trees and ground cover grow from rules. Signs, guardrails,
  rock cuts and houses are placed by hand in separate files, so baking again
  never loses them.
- **The sandbox stays.** The fictional world is its own place to go, and may
  grow. Its checks and its feel don’t change.
- **Unfinished ends.** Where the built road stops there is a believable reason
  to turn around, such as a flagger or a closed gate.

## Work

- [x] Two miles of Lake Crescent, driven both ways without a stutter. This is
  the test of the whole idea. See [the first two miles](#the-first-two-miles).
- [ ] Bake it again from the 2022 lidar survey. See [sources](#sources).
- [x] Ground that follows a road in any direction, in `scripts/highway`. The
  sandbox still runs along −Z.
- [ ] Shift the world back under the car. Two miles don’t need it. The stretches
  past the lake will.
- [ ] The rest of the lake.
- [x] The drive picker, below.
- [x] [Cruise control and lane keeping](#cruise-and-the-lane).
- [ ] Attribution for OpenStreetMap in the game and the README. Check its
  share-alike terms for the baked road files before publishing them.

## The drive picker

Pick a car from the postcards, then pick a drive.

- **Where.** A paper map of the peninsula. Built stretches are inked and the
  rest of the loop is a pencil line, so the map fills in as it goes. Choose a
  starting point and a direction. The sandbox has its own corner of the sheet.
- **Conditions.** Time of day and weather, each fixed or left to change.

Until [Open Road](08_OPEN_ROAD.md) the conditions are the three skies we have.

The first version is in, with two places, two directions and three skies. The
launcher shows the cards and the map before it builds any world, and only one
world is ever loaded. Going from one to the other and back leaves the same
memory in use. `tools/bake_map.py` prints the map and measures the loop at 364
miles. Run it again after baking a stretch, and add the stretch to `PLACES` in
`scripts/drives.gd`. `tools/snapshots.gd` takes the pictures.

The other car on the road now comes toward you whichever way you drive.

## Cruise and the lane

The player asked for cruise control that can also keep the lane. It’s in
`scripts/cruise.gd`. It works the driver’s own gas, brake and steering wheel,
and adds no grip.

Measured on January 1, 2027 across all four cars, mostly on damp pavement and
some wet, at 25 to 65 mph: at most 0.45 m from the middle of the lane, and under 0.3 m on the
lake up to 55.

Slowing for bends is deliberately late and light. At 35 and 40 mph the lake
needs none. At 50 it drops to about 41 in places. The player isn’t sure they
want it, so `SLOW_FOR_BENDS` switches it off. `LEAN` sets how much grip a bend
may use first.

There is nothing in your lane to follow yet. It will need to see other cars
when there are some.

## The first two miles

`bin/run -- --lake`. 101 along the foot of Mount Storm King, westbound from
just past East Beach to the ranger station at Barnes Point, where the road is
barricaded for now. All of it is posted at 35 mph.

Measured on December 31, 2026 on an M2 Max in a 2560 by 1440 window, gliding
at 120 m/s. That is over three times as fast as anyone should drive it.

| | |
| --- | --- |
| Frames | 6,130 both ways, half of them under 8.6 ms |
| Over 16.7 ms | 9, the worst 29 ms |
| Loading screens or emergency loads | None |
| Memory | 112 MB, and 577 MB of video memory. The sandbox takes about 260 MB and 1.08 GB |
| On disk | 4.8 MB for 2.6 miles |

`tests/trip.gd` measures this again. `tests/lake.gd` drives both ways with the
real physics, runs into the guardrail and tries the barricade.

Still invented: the exact grade and banking, every tree, the guardrails and
where they stand, and there are no pullouts. The lidar survey settles all but
the style of the rails. Tires leave no prints here yet.

## Sources

- Height, now: USGS 1/3 arc-second model. Around the lake it comes from
  mapping done in 1943, so it has the mountains and not the road. The USGS
  one-meter survey has a hole here.
- Height, next: the state’s Olympics WALI 2022 lidar survey shows the road bench
  and every treetop. The [Washington Lidar Portal](https://lidarportal.dnr.wa.gov)
  asks scripts to keep out, so download it in a browser. The bake tool takes it
  with `--ground` and `--tops`. Check its terms before publishing what comes out.
- Road: OpenStreetMap contributors, Open Database License. The line is good to
  a few meters, so fit it to the pavement in the height data.

**Drive** — Recognize a familiar stretch from the driver’s seat.

## Hurricane Ridge

A future drive from Port Angeles up Hurricane Ridge Road. Build on
[the snow line](03_BACKROADS.md#the-climb) once the real alignment
and elevation are available. Use elevation, shade and weather to vary where
the first snow appears. Leave space for a long stretch of wet forest below
it. The first white patch should be something the driver spots on their own.
