# Camber • Development handoff

*The comfort of being inside a car when the world outside is cold.*

[0.3.4 Off the Pavement](milestones/03_BACKROADS.md#off-the-pavement) is playable.
**Next up is [0.3.5 The Climb](milestones/03_BACKROADS.md#the-climb)**.
The original First Mile is tagged `v0.1`. The reviewed
[Blue Hour](milestones/02_BLUE_HOUR.md#take-the-drive) mile remains the
reference drive and the default launch.

## First drive in a fresh session

Run `bin/run` from the project root. The launcher finds Godot in
Applications or on PATH. The review build used Godot 4.7.2 on an M2 Max.
The centered window fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger review.

Use `bin/run -- --ground --wagon` to start in the ivory wagon.
**9** switches drives. Take the unsigned left about 70 m from the start.
Climb through the trees and pause on the extra gravel to the right at
the high bend. Look down toward the highway. Turn right when the gravel
ends to head back to the meadow. **I** shows tire readings. **T** parks
across the highway lip and **Y** in the meadow. **Backspace** recovers
on the nearer road facing the direction of travel. **Enter** restarts.
See [controls](../README.md#take-the-corolla-out).

## Off the Pavement checkpoint

**K** brings you to the dirt turn on the right at 317 m along The Fork.
Try **Shift + W** in first or reverse on soft ground. In photo mode **K**
still takes a picture.

- `scripts/spur.gd` attaches a new curve to its parent. `scripts/hollow.gd`
  shapes the dirt, rut, mud and needles. Custom mesh channel 0 carries
  dirt, needles and mud, with the fourth component free for snow. Contact
  samples drive grip, sink, drag, the inspector and spatial sound.
- `scripts/tracks.gd` stores 64 m tiles at 8 pixels per metre. Each loaded
  tire writes pressure. `shaders/tracks.gdshaderinc` reads the same tiles.
  Changing drive rebuilds them. Recovery and shortcuts keep the marks.
- `scripts/backroads.gd` builds grass, litter, the pump house, fencing,
  boulders and the overlook rail. Collision uses simple boxes. Ground’s
  steering differentiates the inside wheel. The tire shader and idle
  vapor are shared by the sedan and wagon.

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

- `scripts/mile.gd` loads either the original coast or `scripts/meadow.gd`.
  The two drives share the Corolla, lamps, cameras and sky controls.
  Turnout shortcuts, scripted traffic and trip readings depend on the drive.
- `scripts/ground.gd` bakes a 534 × 800 m patch in world coordinates. The
  original road profile guides extra columns near the highway. Ground
  grades the shoulders and fades pavement out at both ends. Its indexed
  mesh and `sample()` must agree on the diagonal in each cell.
- In `scripts/drive.gd` each strut samples height, face normal, grass,
  gravel and repairs at 120 Hz. Travel and load drive the **I** overlay.
  Grass reduces tire noise and grip. The original mile still uses its
  analytic height, shoulder reset and one-mile finish.
- `scripts/meadow.gd` places firs and grass on the same terrain. Tree
  cylinders follow the Forest setting. The outer banks and shoreline
  have progressive resistance. Steep slopes can strand the car. The
  camera clears terrain but can pass through trees. Traffic is scripted
  and has no collision response. Grass springs back without lasting tracks.

## Long Roof checkpoint

**8** toggles the ivory wagon and red sedan without changing the driving
state or camera. The choice lasts for the session. `bin/run -- --wagon`
starts in the wagon. Plain `bin/run` retains the sedan for comparison.

`scripts/wagon.gd` extends `scripts/sedan.gd` with its own roof, glass,
rack, hatch and rear lamps. `shaders/ivory.gdshader` adds road spray.
Both bodies are children of the same car. Animate the active `game.body`
when changing the wheel or surface model. The rear wiper is decorative.
Weight distribution and spring changes can wait for Contact Patch.

## Where Look Around left off

- `scripts/mile.gd` places the selected mount, applies `scripts/look_around.gd`
  and then updates `scripts/audio.gd` with the final listener pose.
  Right-drag orbits from exterior mounts. Scroll adjusts distance and
  **Esc** or middle click recenters. Ground uses terrain height to keep
  the lens clear. The original mile uses approximate bank and rail heights.
- `scripts/sedan.gd` draws the new tires, wheel covers and exhaust tip.
  `shaders/surface.gdshader` shades the road beneath the car and wheels.
  The physics and highway profile are unchanged. Tire flex is still pending.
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

- Keep the ’88 Corolla’s custom six-speed, optional shift assist and
  assisted clutch. Back up, rev in neutral and select first while rolling.
  **P** latches both rear wheels and **Space** locks them while held.
- Keep Soft CRT warm, with gentle bloom, faint lines and fine grain.
  Blue Hour defaults to 145% warmth, 40% mist and 40% wet sheen. Preserve
  the reflectors and the quiet, steady blower. **Tab** changes skies.
  Saved settings in `user://blue-hour.cfg` can change the review view.
- The smoother highway came from smaller ripples and seams in
  `scripts/road.gd`. The suspension stayed the same. At a target 45 mph,
  RMS vertical acceleration at the driver’s eye fell from 2.253 to
  0.444 m/s². Keep [both ride profiles](milestones/03_BACKROADS.md#ride-reference)
  available for comparison.

## Start The Climb here

Add a second spur off The Fork. Keep the turn to the hollow open.
Give snow a depth independent of the material underneath it. Use the
track tiles for compaction and check the descent on the same route.
Keep the original mile and gentle hillside hold in the checks.

## Checks

All eleven [headless checks](../README.md#development) passed, including
the original mile, the meadow in both bodies and both directions of
[The Fork](milestones/03_BACKROADS.md#check-the-fork). The rendered
review ran both loops in the wagon, captured the three skies and
verified the pullout under load.
The hollow drive covered the wet rut, grass, needles, reverse and wheel flex.
The player should judge the first turn in low beams, the gravel ride
at 15–20 mph, the view from the high bend and the mix on the descent.

At each section boundary update this handoff, the matching milestone and
the [roadmap](ROADMAP.md). Record what passed, what needs review and the
next drive, then commit the section locally.
