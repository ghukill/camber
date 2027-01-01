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
| Out to Port Townsend and back | SR 20 | 26 | Built |
| Discovery Bay to Port Angeles | 101 | 34 | Built |
| Port Angeles to Forks | 101, along Lake Crescent | 56 | Built to Barnes Point on the lake |
| Forks to Humptulips | 101, by Kalaloch and Lake Quinault | 82 | |
| Humptulips to Aberdeen | 101, through Hoquiam | 26 | |
| Aberdeen to Olympia | US 12, SR 8, 101 | 49 | |

The route meets Lake Crescent from the east, with the water on the right.
Every stretch can be driven both ways.

## Decisions

- **One address for everything.** A place on the loop is a distance along it,
  counted from the east end of what is built, now Port Townsend. Places are
  found by town name in the road’s index.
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

- [x] Two miles of Lake Crescent, driven both ways without a stutter. This was
  the test of the whole idea.
- [x] Ground that follows a road in any direction, in `scripts/highway`. The
  sandbox still runs along −Z.
- [x] The drive picker, below.
- [x] [Cruise control and lane keeping](#cruise-and-the-lane).
- [x] [The long road](#the-long-road) east to Port Townsend, as one piece.
- [x] Two lanes each way, with a grass middle where there is one.
- [x] The world shifts back under the car.
- [x] Credit for the map and survey data in the game and the README. The road
  files are shared under OpenStreetMap’s own license. See
  [the credits](../../roads/README.md).
- [ ] The rest of the lake, then on to Forks.
- [ ] Discovery Bay south, down Hood Canal.
- [ ] Pullouts, rest areas and a few buildings in the towns.
- [ ] Bake the lake again from the 2022 lidar survey. See [sources](#sources).

## The drive picker

Pick a car from the postcards, then pick a drive.

- **Where.** A paper map of the peninsula. Built stretches are inked and the
  rest of the loop is a pencil line, so the map fills in as it goes. Choose a
  starting point and a direction. The sandbox has its own corner of the sheet.
- **Conditions.** Time of day and weather, each fixed or left to change.

There are six places, two directions, three skies and five kinds of weather.
Five of the places are on the same road, so the map opens on the nearest one.
The launcher shows the cards and the map before it builds any world, and only one
world is ever loaded. Going from one to the other and back leaves the same
memory in use. `tools/bake_map.py` prints the map and measures the loop at 363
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

On the long road at 55 mph, every car, wet and dry, both ways: at most 0.45 m off.
Where there are two lanes it keeps the one you leave it in. Where the road
gains or loses a lane it follows the paint across.

Slowing for bends is deliberately late and light. At 35 and 40 mph the lake
needs none. At 50 it drops to about 41 in places. The player isn’t sure they
want it, so `SLOW_FOR_BENDS` switches it off. `LEAN` sets how much grip a bend
may use first.

There is nothing in your lane to follow yet. It will need to see other cars
when there are some.

## The long road

State Route 20 from Port Townsend to Discovery Bay, then 101 through Sequim
and Port Angeles to Barnes Point on Lake Crescent. 66.5 miles open, 13.4 of
them with two lanes each way. Barricades stand at both ends.
`bin/run -- --lake` still goes straight to the lake.

Real: the line of the road, its grade and banking, the lanes, the speed limits,
the bridges, the shape of the ground, the water, and where the woods and the
fields are. Invented: the kind of trees, the guardrails, the signs’ exact
spots and the side streets past the first few yards. At the lake the height
survey is coarse, so the ground there is smoothed the most. Old survey gaps
under bridges and around the Elwha are filled in by rule.

Towns are their streets and signs. That’s on purpose for now.

To bake it again:

```sh
uv run tools/bake_road.py --cache /some/folder --workers 9
uv run tools/bake_map.py --cache /some/folder
```

Everything in `roads/olympic` is replaced. The tool’s header has the details.

Measured on January 1, 2027 on an M2 Max in a 2560 by 1440 window, gliding at
120 m/s past Discovery Bay, along the four-lane, through Port Angeles and along
the lake.

| | |
| --- | --- |
| Frames | Half under 5.2 ms, or 6.0 in heavy rain |
| Over 16.7 ms | 10 of 7,386, the worst 25 ms |
| Loading screens or emergency loads | None |
| Jump to any other place on the road | A second at most |
| Memory | 144 MB, and 669 MB of video memory. The sandbox takes about 260 MB and 1.08 GB |
| On disk | 88 MB |

`tests/trip.gd` measures this again. `tests/highway.gd` checks every lane of
the whole road, the guardrails, the barricades and the shifting world.

Tires leave no prints here yet.

## Sources

- Height: USGS one-meter lidar from 2014 and 2017. Around the lake it has a
  hole, and the 1/3 arc-second model there comes from mapping done in 1943, so
  it has the mountains and not the road.
- Trees: Meta and WRI’s canopy height map. Far woods: ESA WorldCover.
- Height, later: the state’s Olympics WALI 2022 lidar survey shows the road bench
  and every treetop around the lake. The player chose to leave it for later. The [Washington Lidar Portal](https://lidarportal.dnr.wa.gov)
  asks scripts to keep out, so download it in a browser. Check its terms before publishing what comes out.
- Road: OpenStreetMap contributors, Open Database License. The line is good to
  a few meters, so fit it to the pavement in the height data.

**Drive** — Recognize a familiar stretch from the driver’s seat.

## Hurricane Ridge

A future drive from Port Angeles up Hurricane Ridge Road. Build on
[the snow line](03_BACKROADS.md#the-climb) once the real alignment
and elevation are available. Use elevation, shade and weather to vary where
the first snow appears. Leave space for a long stretch of wet forest below
it. The first white patch should be something the driver spots on their own.
