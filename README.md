# Camber • 0.2.1 Forest Floor

*The comfort of being inside a car when the world outside is cold.*

[Milestones](docs/ROADMAP.md) · [Forest Floor](docs/milestones/02_BLUE_HOUR.md#forest-floor) · [Art direction](docs/DIRECTION.md) · [Blue Hour review](docs/milestones/02_BLUE_HOUR.md)

An evening drive on a fictional mile of Washington's Olympic Peninsula. Open
`project.godot` in Godot 4.7 and press F5. From the project directory,
launch in a centered 16:9 window that fits within 80% of the usable screen.
Use `bin/run --maximized` for a larger view.

```sh
bin/run
```

![The Corolla at blue hour](docs/cockpit.png)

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
| F / L | Cycle blower off through high / toggle low beams |
| Z / X | Hold to look left / right in the cabin |
| C | Cycle cameras |
| 1–7 | Cabin, chase, body side, wheel, bumper, front, roadside |
| T | Park at the first turnout |
| Backspace / Enter | Recover on the road / restart the mile |
| B | Blue Hour panel. Use [ and ] to select, − and = to adjust, 0 to reset |
| V | Cycle Soft CRT (default), Heavy CRT and Clean |
| H | Toggle controls |
| G | Pause and enter the [free camera](docs/milestones/02_BLUE_HOUR.md#free-camera). Press G or Esc to return |
| K | Save the view while using the free camera |

To try a quick reversal, tap R and hold W for a moment to back up.
Keep W down, press N and let the revs climb while rolling backward.
Tap E to drop into first. Manual shifts can interrupt each other.
The assisted clutch models slip without drivetrain damage.

![Looking across the water at the first turnout](docs/turnout.png)

## Picture settings

Open **B** to adjust the sky, mist, warmth, low beams, wet sheen and forest
density for this session. The panel leaves the simulation running. The
[review notes](docs/milestones/02_BLUE_HOUR.md) include suggestions for comparing settings.


Press V while parked to compare [Soft CRT](docs/cockpit.png),
[Heavy CRT](docs/heavy.png) and [Clean](docs/clean.png). The guide shows
the current mode. Clean bypasses the entire display effect.

In Godot, select Display/Tube in mile.tscn and expand Material → Shader
Parameters. The Palette group controls shadow tint, light tint and
saturation separately from softness, halation, grain and scanlines.

## Prototype scope

The route ends with an automatic stop at one mile. Time of day and the
remaining droplets are fixed. The instrument panel and side-window trim are
drawn in 2D over a 3D world. A second camera supplies the mirror image.
The vehicle body is procedural, with synthesized sounds and approximate
gear ratios. There are no external asset dependencies.

Four spring and damper forces and friction-limited tire forces act on a
rigid body. Road contact uses the same height function as the scenery.
Traffic follows scripted paths without collision response. Going beyond
the shoulder returns you to the lane. The tachometer, speedometer and trip
distance respond to driving. Fuel and temperature are illustrative.

**Low Beam** is reserved as a possible name for a later extension.

## Development

The main scene assembles its contents at runtime. Start at
`scripts/mile.gd`. The route and its arc length are in `scripts/road.gd`,
vehicle dynamics in `scripts/drive.gd`, and scenery in `scripts/coast.gd`.
The following checks run from the project directory with Godot on PATH.

```sh
godot --headless --fixed-fps 120 --script tests/drive.gd
godot --headless --fixed-fps 120 --script tests/controls.gd
```

The drive check uses a scripted driver. The controls check sends key events
through the game. Run `godot --script tests/views.gd` on macOS to capture
the camera views in `/private/tmp/camber0.png` through `camber11.png`.
