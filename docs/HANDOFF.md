# Camber • Development handoff

*The comfort of being inside a car when the world outside is cold.*

[0.3.1.1 Long Roof](milestones/03_BACKROADS.md#long-roof) is playable.
**Next up is [0.3.2 Ground](milestones/03_BACKROADS.md#ground)**.
The original First Mile is tagged `v0.1`. The reviewed
[Blue Hour](milestones/02_BLUE_HOUR.md#take-the-drive) mile remains the
reference drive. No new terrain has shipped yet.

## First drive in a fresh session

Run `bin/run` from the project root. The launcher finds Godot in
Applications or on PATH. The review build used Godot 4.7.2 on an M2 Max.
The centered window fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger review.

Press **T**, then **2**. Right-drag around the car and scroll closer.
Release to hold the view while driving. Press **4**, drag a little right
to frame the front tire and feather **W**. **Esc** or middle click resets
the angle. **G** enters the independent paused photo camera. Return with
**G** and tap **1** for the cabin. See [controls](../README.md#take-the-corolla-out).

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
  The orbit clears the car, with approximate height checks for the road,
  bank and rail. Props and trees can still obstruct the view. Replace the
  road-specific clearance check with a terrain query in Ground.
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

## Start Ground here

`mile.tscn` assembles the scene through `scripts/mile.gd`. The current
road runs along negative Z. `scripts/coast.gd` and `scripts/forest_floor.gd`
build scenery around that strip. `scripts/drive.gd` samples the road at
four wheels at 120 Hz, resets outside the shoulder and stops at one mile.
`scripts/sedan.gd` animates the exterior. Traffic follows scripted paths.

Keep this mile as a regression drive. For [Ground](milestones/03_BACKROADS.md#ground),
start with a small patch of continuous terrain where the driver can cross
the shoulder and return from any angle. Make each tire and the visible
ground agree before adding the gravel fork. Refine the exterior throughout
Backroads. The world dimensions are estimates and real map data can wait.

## Checks

All [seven headless checks](../README.md#development) passed for Long Roof.
The rendered [wagon checks](milestones/03_BACKROADS.md#long-roof) and a
second headless Look Around run with `-- --wagon` also passed.
The [rendered camera and stereo check](milestones/03_BACKROADS.md#check-the-pass)
passed in 0.3.1, including motor panning across the car. The player has yet to
review the driving controls and sound balance. The [Blue Hour notes](milestones/02_BLUE_HOUR.md#reproduce-the-review)
cover lighting captures and performance.

For Ground, add a repeatable drive across the shoulder, back over the lip
and onto the road facing the other way. Check that the original mile
still finishes. At each section boundary update this handoff, the matching
milestone and the [roadmap](ROADMAP.md). Record what passed, what needs
review and the next drive, then commit the section locally.
