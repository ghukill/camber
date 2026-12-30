# Camber • Development handoff

*The comfort of being inside a car when the world outside is cold.*

[0.3.2 Ground](milestones/03_BACKROADS.md#ground) is playable.
**Next up is [0.3.3 The Fork](milestones/03_BACKROADS.md#the-fork)**.
The original First Mile is tagged `v0.1`. The reviewed
[Blue Hour](milestones/02_BLUE_HOUR.md#take-the-drive) mile remains the
reference drive and the default launch.

## First drive in a fresh session

Run `bin/run` from the project root. The launcher finds Godot in
Applications or on PATH. The review build used Godot 4.7.2 on an M2 Max.
The centered window fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger review.

Use `bin/run -- --ground --wagon` to start in the meadow landscape.
**9** rebuilds and restarts the other drive. In Ground, take the first
bend slowly and peel right into the field. **T** parks across the lip,
**I** toggles tire readings and **Y** parks in the grass with a car
approaching on the highway. **Backspace** recovers in the direction of
travel. **Enter** restarts. See [controls](../README.md#take-the-corolla-out).

## Ground checkpoint

A follow-up for hillside creep separates the resistance at rest from
the moving grip in `scripts/drive.gd`. Keep the slippery feel while
driving. The [hillside check](milestones/03_BACKROADS.md#holding-on-a-slope)
covers five meadow positions, neutral roll, both brakes, throttle and a
moving slide. The exact spot from the player’s screenshot is unknown.

- `scripts/mile.gd` loads either the original coast or `scripts/meadow.gd`.
  The two drives share the Corolla, lamps, cameras and sky controls.
  Turnout shortcuts, scripted traffic and trip readings depend on the drive.
- `scripts/ground.gd` bakes a 322 × 800 m patch in world coordinates. The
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

## Start The Fork here

Add a gravel left turn to Ground that disappears into the firs and
eventually returns to recognizable pavement. The first test is a single
drivable junction with no ridge or stripe across the mouth. Try an
editable curve that grades the existing mesh and supplies a surface
weight before the triangles are built. Clear the tree placements and
grass on the new route. Test the junction in both directions with **I**.
Keep the meadow loop and the original mile as regression drives.

## Checks

The original eight [headless checks](../README.md#development) passed for Ground.
The [full rendered drive](milestones/03_BACKROADS.md#repeat-the-checks)
also passed. Both bodies completed the loop and rejoined facing south.
The test brakes across the lip, reverses back onto the road, drives
beyond the pavement, recovers and switches landscapes. The player still
needs to judge the slope, the sound and the shoulder at walking pace.

At each section boundary update this handoff, the matching milestone and
the [roadmap](ROADMAP.md). Record what passed, what needs review and the
next drive, then commit the section locally.
