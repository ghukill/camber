# Camber

*The comfort of being inside a car when the world outside is cold.*

![Behind the wheel at blue hour](docs/cockpit.png)

It’s the end of the eighties on Washington’s Olympic Peninsula. The road is
wet, the heater is on and there’s nowhere you need to be. Follow the inlet, or
take the gravel up through the firs until the rain turns to snow. Pull over,
switch off the engine and listen to it tick as it cools.

There’s no score and no traction control. The tires will spin if you ask too
much of them, and finding the grip again is half the fun.

## Install

1. Get [Godot 4.7](https://godotengine.org/download). On a Mac, put
   `Godot.app` in Applications. On Linux, have `godot` or `godot4` on your PATH.
2. Clone the game and start it:

```sh
git clone https://github.com/ghukill/camber.git
cd camber
bin/run
```

On Windows, or if you’d rather use the editor, open `project.godot` in Godot
and press **F5**. It has mostly been played on a Mac.

## Pick a car

![A postcard for each car](docs/postcards.png)

| | |
| --- | --- |
| **1988 Toyota Corolla** | White wagon, front-wheel drive, five-speed. Light and eager. |
| **1983 AMC Eagle** | Cream over copper brown, with a lazy straight six. **Y** switches between two and four driven wheels. |
| **1989 Toyota Camry LE All-Trac** | Black sedan with a moonroof. All-wheel drive all the time, and **Y** locks the center differential when it’s really slick. |
| **1996 Chevrolet Beretta** | Hot plum coupe on bare steel wheels, with rainbow sparkles in the glass. A real three-speed automatic, so it creeps when you let off the brake. |

![The Camry pulled over on the shoulder](docs/camry.png)

## Pick a drive

![A paper map of the Olympic Peninsula](docs/drives.png)

Sixty-six miles of real road, from Port Townsend to Lake Crescent by way of
Discovery Bay, Sequim and Port Angeles, with two lanes each way where the
highway has them. Or the sandbox, which is made up. Take it clear, in the rain
or in fog. The pencil line is the rest of the loop, still to come.

## Controls

| Keys | |
| --- | --- |
| **W** / **S** | Gas / brake |
| **A** / **D** | Steer |
| **Space** | Handbrake |
| **E** / **Q** | Shift up / down. **T** goes back to automatic shifting, or to D |
| **R** / **N** | Reverse / neutral |
| **K** | Tap to switch the engine off, hold to start it |
| **Y** | 4WD or diff lock, in the cars that have it |
| **C** | Change the camera. Right-drag to look around |
| **M** | Map |
| **O** | Cruise control. Then **U** keeps the lane, and **−** / **=** change the speed |
| **8** / **0** | Change cars / pick another drive |
| **Tab** / **;** | Change the light / the weather |
| **Backspace** | Get back on the road |
| **H** | Show every other key |

Arrow keys and gamepads work too.

## More

The [driver’s guide](docs/GUIDE.md) has places to go, every key and the
picture settings. To work on the game, start with the
[development handoff](docs/HANDOFF.md) and the [roadmap](docs/ROADMAP.md).

Road and shoreline data © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
Trees from Meta and World Resources Institute, far woods © ESA WorldCover
project, and land from the U.S. Geological Survey. [Full credits](roads/README.md).
