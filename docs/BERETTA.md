# 1996 Chevrolet Beretta

The fourth car in the game, modeled from photos of the player’s own: a
raspberry base coupe with the four-cylinder and the automatic. They called it
hot plum. Press **8** to drive it, or start with `bin/run -- --beretta`.

It is the first car here with a real automatic.

## Figures

No factory brochure for 1996 turned up, so all of these are secondary.

| | |
| --- | --- |
| Wheelbase | 103.4 in / 2.626 m |
| Length, width, height | 187.3 × 67.9–68.3 × 53.0 in / 4.757 × 1.725–1.735 × 1.346 m |
| Track, front and rear | 55.6, 56.6 in / 1.412, 1.438 m |
| Curb weight | 2,784 lb / 1,263 kg. Other lists say 2,755 and 2,990 |
| Engine | 2.2 L pushrod four, 8 valves, 9.0:1, fuel injected |
| Output | 120 hp at 5,200 rpm, 129 lb-ft / 176 Nm at 4,000 rpm |
| Tires | 195/70R14 |
| Suspension | Struts in front, a beam axle on coil springs behind, a bar at each end |
| Brakes | Vented front discs, rear drums |
| Transmission | 3T40 three-speed automatic, reverse 2.07, final drive 3.18 |
| Drag | .36 |

- Forward ratios 2.84, 1.60 and 1.00 come from an owners’ forum.
- The lockup clutch joins above about 35 mph (Wikipedia).
- One database gives 10.6 s to 60 mph. No original test of the 2.2 turned up.
- The converter’s stall speed and torque multiplication weren’t found. The
  game’s 2,060 rpm and 2.05 are ordinary numbers for a small car.
- Paint: Raspberry Metallic, code 98, from one paint seller’s listing.

## What the photos show

- Hubcaps off, black steel wheels with a ring of round holes. The player asked
  to keep it that way.
- Upright door handles in the black pillar behind the glass, black mirrors and
  smoked rain guards over the doors.
- Smoked tail lamps across the full width with one red line through them, and
  BERETTA in the middle of it.
- A mast antenna on the right fender, a round fuel door on the right, and the
  muffler lying across the back with its pipe on the left.
- The plate in the game is made up.

## The sparkles

The player remembers very subtle rainbow sparkles in the sun band at the top
of the windshield, in the small side windows behind the doors and in the back
glass. Nothing written about them turned up, so they are from memory.

- Outside they are in `shaders/sparkle.gdshader`. Each fleck is a tiny mirror
  with its own tilt and color, so they come and go as you move. They reflect
  the light around them and go dark at night.
- Inside, `sun_band()` in `beretta_dash.gd` draws the tint and its flecks. They
  twinkle as the road turns. The mirror catches a few from the back glass.
- To change how strong they are, use `hue * 1.2` in the shader and `sky` in
  `twinkle()`.

## The automatic

`scripts/automatic.gd` runs any car whose spec fills in `converter`.

- The engine turns a fan that throws fluid at a second fan on the gearbox. It
  can idle in gear with the car stopped, and it multiplies torque pulling away.
- Let off the brake in D and the car creeps, up to about 6 mph. The other cars
  settle to a stop below 10 mph. This one only does with the engine off.
- It shifts with the power on. Floored, that’s at about 39 and 69 mph.
- Hold the gas down and it kicks down a gear. A quick jab doesn’t count, so
  fluttering **W** for grip still works.
- **E** and **Q** hold a gear and **T** goes back to D. It refuses a gear that
  would overrev the engine.
- It waits in park and leaves when you give it gas. **P** at a stop is park.
- `tests/beretta.gd` checks all of this.

## Guesses

- The dash layout is a guess. Parts listings show a cluster without a
  tachometer for 1991–96, and a period review mentions rotary dials for the
  lights and wipers. A photo would help.
- Nobody has listened to the engine yet.
- The seats were light gray. Seats aren’t in the game.

## Sources

- https://ultimatespecs.com/car-specs/Chevrolet/142930/Chevrolet-Beretta-22i-Automatic.html
- https://www.auto-data.net/en/chevrolet-beretta-2.2-i-122hp-automatic-24939 (search summary)
- https://consumerguide.com/used/1990-96-chevrolet-beretta/
- https://en.wikipedia.org/wiki/Chevrolet_Beretta
- https://en.wikipedia.org/wiki/Turbo-Hydramatic_125
- https://forum.beretta.net/viewtopic.php?p=88314
- https://co.ebay.com/b/Other-Exterior-Parts-Accessories-for-1996-Chevrolet-Beretta/14769/bn_7120408768 (paint listing)
- Photos: the player’s own, and two 1996 cars on Wikimedia Commons
