# Driver’s guide

[Back to the README](../README.md)

`bin/run` opens a centered window that fits within 80% of the screen. Use
`bin/run --maximized` for a larger view. To skip the postcards and start in a
particular car, use `bin/run -- --corolla`, `-- --eagle`,
`-- --camry`, `-- --beretta`, `-- --240`, `-- --940`, `-- --forester`,
`-- --impreza`, `-- --chevy-van` or `-- --tiguan`.

A named car starts in the sandbox. `bin/run -- --lake` goes to Lake Crescent
once you pick a car, or right away with both, as in `-- --lake --eagle`.

## Pick a drive

After the car comes a map of the Olympic Peninsula. The stretches of Highway
101 that are built are inked in red, and the rest of the loop is a pencil line.
The sandbox, the made-up world, has its own corner.

![The map, with Lake Crescent picked](drives.png)

**A** and **D** change the place, **S** turns you around, **Tab** changes the
sky, **Q** and **E** the weather, and **W** goes. Everything can be clicked too. Camber remembers your last
drive. Press **0** to bring the map out anywhere. Going somewhere else takes a
few seconds and restarts the trip.

The places on the red line are all on one road. It’s 66 miles from Port
Townsend to Lake Crescent and you can drive it without a stop, a little under
an hour and a half at the limits. It closes at both ends. Between Sequim and
Port Angeles the highway has two lanes each way, with grass between them for
much of it. The towns are only their streets and signs.

## Every key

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
| O | Cruise control: hold this speed, or switch it off |
| U | With cruise on, keep the lane, or stop |
| − / = | Cruise one mph slower / faster |
| 8 | Pick a car from the postcards. It’s parked in place and keeps the trip |
| 0 | Pick a drive from the map |
| Y | In the Eagle, switch between 2WD and 4WD while stopped. In the Camry, lock or open the center differential |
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
| ; | Change the weather |
| ’ | Wipers: auto, off or on |
| B | Open or close tuning. Use [ and ] to select, − and = to adjust |
| 9 | Switch between the live engine and the old loops |
| Comma | Open or close the engine sound sliders. Same keys as tuning |
| U / O / 0 in a panel | Save / recall / restore the factory settings |
| V | Cycle Soft CRT (default), Heavy CRT and Clean |
| H | Toggle controls |
| G | Pause and enter the [free camera](#take-a-picture). Press G or Esc to return |

To try a quick reversal, tap R and hold W for a moment to back up.
Keep W down, press N and let the revs climb while rolling backward.
Tap E to drop into first. Manual shifts can interrupt each other.
The assisted clutch models slip without drivetrain damage.

## Find your way

Press **M** to unfold the map. It shows every road, the shape of the land
and where you are. The car keeps rolling while you look. **M** or **Esc**
folds it again.

![The map, with the mountain road and the lake to the west](map.png)

Take the first left, about 70 m from the start. After 320 m of gravel
there’s a dirt turn on the right. Keep going another 150 m and a narrow
road climbs away to the left. Stay on gravel for the loop home, or take
the left and follow the clearing sky up to the snow line.

![The wagon leaving two tracks on the upper road](climb-tracks.png)

The Climb gains 94 m over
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
**I** shows what each tire is touching.

![The meadow at the end of the dirt road](hollow.png)

## Try The Fork

About 70 metres from the start, look for a break in the white line on
the left. Check for traffic, slow down and turn uphill. The Fork
winds through the firs for 1.38 km. Halfway along the gravel, look for a
wide spot on the right where you can park above the inlet.

![The wagon on the gravel climb](fork-woods.png)

At the far end, turn right onto the highway to come back past the meadow.
**Backspace** recovers on the nearer road. **Enter** restarts the trip.

![A car passes the parked wagon above the inlet](ground-road.png)

On the highway, try peeling right into the meadow instead.
Stop with two wheels on the grass. **I** shows each tire’s surface,
suspension travel and load.
Try looking back toward the highway while a car goes by.

## The cars

Press **8** to bring out the postcards anywhere. **A** and **D** look through
them and **W** drives the one on top. Or click a card, then click it again.
The world waits while you look, and the car you pick is parked in the same
spot, facing the same way. **Esc** puts them away.

- **Corolla.** The white wagon with black bumpers, on mesh wheels, with
  mudflaps. Front-wheel drive and a five-speed.
- **Eagle.** A 1983 AMC Eagle wagon, cream over copper brown. A slow-turning
  six, a five-speed and a switch for two or four driven wheels. It is
  heavier, leans more and lets go of the pavement sooner. It starts in 4WD.
  Stop and press **Y** for 2WD, which drives only the back wheels.
  [Eagle notes](EAGLE.md)
- **Camry.** A black 1989 Camry LE All-Trac sedan with a moonroof and a
  five-speed. It drives all four wheels all the time. If one end spins, press
  **Y** for DIFF LOCK. The lamp blinks until the front and rear shafts turn at
  nearly the same speed, so ease off the gas to let it in. With the lock on,
  the handbrake drags the front wheels too. [Camry notes](CAMRY.md)
- **Beretta.** A raspberry 1996 Chevrolet Beretta coupe with a real three-speed
  automatic. It waits in park until you give it gas. In D it creeps by itself,
  so stay on the brake at a stop. Keep the gas down to make it kick down a
  gear. **E** and **Q** hold a gear, **T** goes back to D and **P** at a stop is
  park. Look for the sparkles along the top of the windshield.
  [Beretta notes](BERETTA.md)
- **240.** An ivory 1982 Volvo 240 DL wagon with a three-speed automatic. It
  drives the back wheels, leans a lot and holds on. Its front wheels turn so far
  that you can swing it around in the road.
- **940.** A red 1993 Volvo 940 Turbo. Floor it and wait a second for the turbo,
  which has its own small gauge. On snow it swings its tail out if you floor it
  in a bend.
- **Forester.** A silver 2005 Subaru Forester XS with a five-speed. It drives all
  four wheels all the time and climbs snow without fuss.
- **Impreza.** A 1994 Subaru hatchback, blue with a touch of green. Like the
  Forester but lower and lighter, with a four-speed automatic.
- **Chevy Van.** A 1979 panel van, charcoal and empty, with a 5.7 liter V8. You
  sit high over the front wheels. It’s long and light at the back, so go easy on
  the gas in the wet.
- **Tiguan.** A dark gray 2022 Volkswagen with eight speeds, screens for gauges
  and the most grip of any car here.

The automatics all work like the Beretta’s. There are
[notes on these six](SIX_CARS.md) too.

![The Corolla on the shoulder](corolla.png)

![The Eagle in the same spot](eagle.png)

![The Beretta, hubcaps off](beretta.png)

## Cruise and lane keeping

Get above 10 mph and press **O** to hold that speed. The gas still works, and
the car settles back when you let go. The brake, the handbrake, neutral and the
key all switch it off. It only works the gas, so it can pick up speed downhill,
and in too high a gear it sags on a climb.

Then press **U** and it keeps the lane too. Steer whenever you like. The LANE
lamp dims while you do, and it eases back once you let go. Leave the road and
it gives up the lane. It slows for a bend only when it has to, and it stops
before the pavement ends. Where there are two lanes it keeps the one you leave
it in, so steer across to change. It works on both highways. The Fork and the other
back roads have no lane to keep.

It steers through the same tires as you, so it can still run wide on ice.

On a gamepad, the D-pad has cruise up, lane keeping down, and the speed left
and right.

## Weather

**;** goes through clear, drizzle, rain, fog and changing, which drifts from
one to the next every few minutes. It works everywhere, and it comes on and
clears up gradually.

Rain soaks the road, and a soaked road is as slippery as it looks. Stopping
from 45 mph takes about an eighth longer than on a damp evening. It dries over
a minute or so once the rain stops. The wipers look after themselves. **’**
turns them off, or keeps them on. Outside of rain, **.** still sets the grip
by hand.

## Turn the key

Stop somewhere under the trees and tap **K**. The engine winds down, the
exhaust ticks as it cools and water drips off the branches onto the roof.
Hold **K** to start it again. Let go too soon and it won’t catch. The
Toyotas start right up. The Eagle takes a little longer.

The engine sound is made live, one cylinder at a time. Press **9** to
compare it with the old loops. **,** opens sliders for the engine sound,
with a save slot for each car.

## Tires, gamepads and wheels

On the gravel, press **I** to see the tires take a load, spin or lock. On the same bend,
compare lifting off in gear with shifting to neutral. Use **.** to change
pavement grip. The wet sheen in the lighting panel stays independent.

| Gamepad | Action |
| --- | --- |
| Left stick | Steer |
| Right / left trigger | Gas / brake |
| Right / left shoulder | Shift up / down |
| A / B | Hold the handbrake / neutral |
| X / Y | Reverse or first / automatic shifting on or off |

For a wheel, pedals or a shifter, copy the
[example settings](controls.example.cfg) to `user://controls.cfg`, edit it and
restart. On a Mac that folder is
`~/Library/Application Support/Godot/app_userdata/Camber/`.
`bin/run --script tests/analog.gd` lists the devices Godot can see.

Each axis can name a device. `rest` and `full` are the readings with the pedal
up and all the way down, so swap them for a pedal that reads backward.
`curve=false` makes the steering linear. Leaving a gear’s gate on an H-pattern
shifter selects neutral. Set anything you don’t have to `-1`. This has only been
tried with simulated devices. There is no force feedback.

## Take a picture

Press **G** anywhere. The car and traffic stop where they are, and the wind and
water keep moving. Press **G** or **Esc** to go back to driving.

| Control | Action |
| --- | --- |
| W A S D | Fly forward, left, backward or right |
| Q / E | Down / up |
| Shift / Alt (Option) | Move quickly / make a small adjustment |
| Right drag | Look around |
| Scroll or − / = | Zoom |
| H | Hide or show the guide |
| Tab | Change the light and keep the framing |
| K | Save a picture without the guide |

The message after a save shows where the picture went. On a Mac that’s
`~/Library/Application Support/Godot/app_userdata/Camber/photos`.

## Picture settings

**Tab** cycles through Blue Hour, Last Ferry and First Light. Each holds
its own six adjustments. Open **B** for sky light, mist, warmth, headlight
power, wet sheen and forest density. The simulation keeps running.

**U** saves the current look locally. **O** recalls its last save. **0**
restores factory levels for this session. Press **U** after **0** to keep
the factory levels. New drives start in Blue Hour with any saved adjustments.

Press V while parked to compare [Soft CRT](cockpit.png),
[Heavy CRT](heavy.png) and [Clean](clean.png). The guide shows
the current mode. Clean bypasses the entire display effect.

In Godot, select Display/Tube in mile.tscn and expand Material → Shader
Parameters. The Palette group controls shadow tint, light tint and
saturation separately from softness, halation, grain and scanlines.
