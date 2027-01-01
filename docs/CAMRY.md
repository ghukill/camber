# 1989 Toyota Camry LE All-Trac

The third car in the game, modeled on the player’s own: a black four-door
sedan with a moonroof. Theirs was the automatic. The game gives it the
five-speed. Press **8** to drive it, or start with `bin/run -- --camry`. **Y**
presses DIFF LOCK.

The factory figures come from Toyota’s 1988 Camry brochure. The 1989 car is
the same underneath. No 1989 brochure turned up, so what changed that year is
from secondary sources.

## Factory figures (1988 LE All-Trac sedan, five-speed)

| | |
| --- | --- |
| Wheelbase | 102.4 in / 2.601 m |
| Length, width, height | 182.1 × 67.4 × 54.1 in / 4.625 × 1.712 × 1.374 m |
| Track, front and rear | 58.1, 56.9 in / 1.476, 1.445 m |
| Curb weight | 3,108 lb / 1,410 kg |
| Engine | 2.0 L twin-cam four, fuel injected |
| Output | 115 hp at 5,200 rpm, 124 lb-ft / 168 Nm at 4,400 rpm |
| Tires | 185/70SR14 |
| Suspension | MacPherson struts and sway bars, front and rear |
| Brakes | Power, vented front discs, rear drums |
| Steering | Variable-assist power rack and pinion |
| Moonroof | Optional on the Deluxe and LE |

## Secondary figures

- Gear ratios 3.538, 2.045, 1.333, 1.028, .82, reverse 3.583, from a
  hobbyist’s table of Toyota E-series gearboxes.
- **The final drive is uncertain.** The same table says 4.2, which the game
  uses. Other sources mention 4.285 and 3.733.
- The Truth About Cars gives 103 hp, against the brochure’s 115.

## What changed for 1989

- All-Trac could be had with the automatic. The 1988 brochure lists it as not
  available.
- One-piece bumper covers, new tail lamps, and color-keyed handles and grille.

## All-Trac

- Full-time all-wheel drive through an open center differential, which shares
  the torque evenly. One spinning axle can take all of it.
- Five-speed cars have a DIFF LOCK button that ties the front and rear shafts
  together. The automatic works differently, and its button unlocks the center.
- The front and rear differentials stay open. There is no low range and no
  traction control.

## In Camber

- `scripts/cars/camry.gd` has the numbers, `camry_body.gd` the body,
  `camry_dash.gd` the dash and `camry_voice.gd` the engine.
- The body follows photos of other cars from these years, with no photo of the
  player’s own yet. The wheel covers, bright window trim and badges are the
  likeliest guesses to be wrong.
- The dash is dark, as the player remembers it. The seats were grayish. Seats
  aren’t in the game yet.
- The lock is a collar in `scripts/drivetrain.gd`. It slides home only when
  the two shafts turn at nearly the same speed. Until then the lamp blinks.
- 0–60 takes 10.6 s, next to 10.3 s for our Corolla. Six seconds of full gas up
  an 18% snow grade reaches about 27 mph, where the Corolla manages 8.
- The lock changes little when every wheel has the same grip. With the front
  wheels in a slick ditch, the open center spins them and the locked one lets
  the back wheels push the car out. `tests/camry.gd` checks both.
- Its real automatic could use `scripts/automatic.gd`, as the Beretta’s does.

## Sources

- https://www.oldcarbrochures.org/May%202025/1988%20Toyota%20Camry/index.html
- https://www.thetruthaboutcars.com/cars/down-on-the-junkyard/junkyard-find-1988-toyota-camry-all-trac-44500084
- https://barnfinds.com/tasty-vanilla-1988-toyota-camry-le-trac/
- https://www.mygarageiscoolerthanyours.com/information/e-series-ratios
- https://en.wikipedia.org/wiki/All-Trac
- https://en.wikipedia.org/wiki/Toyota_Camry_(V20)
- https://auto.howstuffworks.com/toyota-camry2.htm
- Photos: Wikimedia Commons, US Camrys of the same generation
