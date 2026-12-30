# Camber • Development handoff

*The comfort of being inside a car when the world outside is cold.*

[Blue Hour](milestones/02_BLUE_HOUR.md#take-the-drive) is playable and
reviewed. The original First Mile is tagged `v0.1`. The next chapter is
[0.3 Backroads](milestones/03_BACKROADS.md). Its five passes are planned.
Start with **[0.3.1 Look Around](milestones/03_BACKROADS.md#look-around)**.

## First drive in a fresh session

Run `bin/run` from the project root. The launcher finds Godot in
Applications or on PATH. The review build used Godot 4.7.2 on an M2 Max.
The centered window fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger review.

Take the first bend in the cabin. Switch to **2** for chase and **4** for
the wheel. Ease right onto the gravel at about 0.23 miles, or press **T**
to park there. In the cabin, hold **X** to look across the water. Let a
car pass. Press **G** to try the existing paused camera and **G** again
to resume. See the [controls](../README.md#take-the-corolla-out).

## What to build next

Let the driver orbit the moving Corolla with the mouse, adjust distance
and optionally recenter. Start with the exterior. Make the sound follow
the listening position. At walking pace, the driver should be able to
watch a front wheel cross onto gravel, swing around to hear the exhaust
and return to the cabin without interrupting the drive.

- In `scripts/mile.gd`, `_process` rebuilds the camera transform every
  frame for seven mounts. Apply the moving view relative to the mount.
  The current call to `sound.update` precedes camera placement. Give the
  mix the final listener pose. `scripts/audio.gd` uses synthesized loops
  and switches levels by cabin or exterior view.
- Leave **G** and its mouse controls to `scripts/free_camera.gd` while
  paused. Test entering and leaving it mid-orbit, changing mounts,
  recentering and restarting. Check that car and traffic keep moving
  during ordinary mouse look.
- `scripts/cabin.gd` draws a 2D dashboard and side views over the world.
  Protect **Z/X**, the gauges and live mirror. Save the passenger seat and
  the half-open bag of Tim’s Cascade Style Jalapeño chips for the
  [cabin experiment](milestones/06_DRIVERS_SEAT.md).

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

## After the orbit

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

Run the [five headless checks](../README.md#development) from the project
root. They cover the mile, controls, paused camera, ride comparison and
crossings under all three skies. Add a moving camera check for Look Around.
Review the sound and framing in motion too. The [Blue Hour notes](milestones/02_BLUE_HOUR.md#reproduce-the-review)
list capture and performance checks.
