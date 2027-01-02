# Six more cars

[Back to the README](../README.md)

These were all the player’s own, except the van, which they grew up with. Four
come from their photos. The Tiguan’s photos show only the outside, and there are
none of the Impreza. Press **8** to drive them, or start with `bin/run -- --240`,
`-- --940`, `-- --forester`, `-- --impreza`, `-- --chevy-van` or `-- --tiguan`.

| | |
| --- | --- |
| ![The 240 in the snow](../postcards/240.webp) | ![The 940 on the shoulder](../postcards/940.webp) |
| ![The Forester above the snow line](../postcards/forester.webp) | ![The Impreza on The Fork](../postcards/impreza.webp) |
| ![The van by the highway](../postcards/chevy-van.webp) | ![The Tiguan on The Fork](../postcards/tiguan.webp) |

Every license plate is made up.

## Figures

Most of these are secondary. The Forester’s come from Subaru Canada’s own sheet.

| | 240 | 940 | Forester | Impreza | Van | Tiguan |
| --- | --- | --- | --- | --- | --- | --- |
| Wheelbase | 2.64 m | 2.77 m | 2.525 m | 2.52 m | 3.175 m | 2.79 m |
| Length | 4.78 m | 4.87 m | 4.45 m | 4.37 m | 5.14 m | 4.72 m |
| Width | 1.71 m | 1.75 m | 1.735 m | 1.70 m | 2.02 m | 1.83 m |
| Height | 1.46 m | 1.41 m | 1.59 m | 1.41 m | 2.01 m | 1.69 m |
| Weight in the game | 1,380 kg | 1,385 kg | 1,410 kg | 1,313 kg | 1,930 kg | 1,749 kg |
| Engine | 2.1 L four | 2.3 L turbo four | 2.5 L flat four | 1.8 L flat four | 5.7 L V8 | 2.0 L turbo four |
| Power | 105 hp | 162 hp | 165 hp | 110 hp | 165 hp | 184 hp |
| Gearbox | 3, automatic | 4, automatic | 5, manual | 4, automatic | 3, automatic | 8, automatic |
| Driven wheels | Rear | Rear | All | All | Rear | All |

- **240.** The dimensions are from a page for the 2.3 liter wagon of the same
  years. A Volvo club’s engine table gives the 1982 engine both 98 and 105 hp.
- **940.** The page lists 264 Nm at 3,450 rpm, and a manual gearbox. The
  automatic’s ratios of 2.45, 1.45, 1.00 and .69 are from Wikipedia.
- **Forester.** Ratios 3.454, 2.062, 1.448, 1.088 and .780, final drive 4.111,
  drag .365, and a viscous coupling in the center differential.
- **Impreza.** Measurements are for the LS wagon, which is what Subaru called the
  hatchback. The ratios are right for its gearbox. The 4.111 final drive is
  likely but not confirmed for this year.
- **Van.** There were sixes and V8s up to 6.6 liters, and no V10. The ratios of
  2.52, 1.52 and 1.00 are from Wikipedia.
- **Tiguan.** The first five ratios are listed for its gearbox, and the top three
  are the usual ones for it. The 3.45 final drive is from a 2018 car’s listing.

## What the photos show

- **240.** Ivory with black trim and bare steel wheels. An “UP” sticker and
  “Maple Leaf 4 Life” on the tailgate. Inside, a tan dash with no tachometer, 55
  in orange, a tray with pens and glasses in it, and 228,277 miles.
- **940.** Red, chalky on the hood, on ten-spoke alloys. The driver’s mirror is
  strapped on, the back bumper sags at the right, and there’s a Great Lakes
  sticker by the plate. 294,025 miles, a small turbo gauge at the bottom of the
  tachometer and a little brown flower in with the gauges.
- **Forester.** Silver all over, with crossbars and a moonroof. A green clock in
  its own small hood, a phone arm, a compass letter in the mirror and 226,935
  miles. The outside temperature read 20°F in the photo, and here it drops to
  that on the snow.
- **Van.** Charcoal that reads blue under a gray sky, rally wheels, no glass
  behind the front doors, and the spare on the back door. The player remembers
  the gray and red cabin, the lever on the column and the bench in the empty
  back. You can see the bench in the mirror.
- **Tiguan.** Dark metallic gray, chrome bars running into the lamps, a moonroof
  and big two-tone wheels.
- The St. Christopher on the mirror hung in both the 240 and the Forester.

## How they drive

`tests/stable.gd` drives all six side by side and checks these. The ranges it
allows are in `WANT` at the top of the file.

| | 240 | 940 | Forester | Impreza | Van | Tiguan |
| --- | --- | --- | --- | --- | --- | --- |
| 0–60 mph | 12.4 s | 9.0 s | 9.3 s | 10.9 s | 11.0 s | 8.1 s |
| 60–0 mph | 42 m | 39 m | 39 m | 40 m | 44 m | 36 m |
| Grip on pavement | .86 g | .94 g | .89 g | .86 g | .78 g | .95 g |
| Lean at full lock | 11.7° | 11.1° | 10.3° | 9.8° | 9.3° | 8.0° |
| Turning circle, at the middle | 8.2 m | 8.5 m | 9.3 m | 9.3 m | 11.4 m | 10.5 m |
| Floored in a snowy bend, tail out | 19° | 30° | 3° | 3° | 31° | 4° |

For comparison, one database has the Impreza at 10.0 s to 60 and a 2021 Tiguan
at 8.4, and another has a manual 940 at 9.3 s to 100 km/h. No times turned up for
the other three.

- **The 940’s turbo** wants revs and an open throttle, then a moment. Floored at
  30 mph it takes 1.3 s to come in. In a slow bend it arrives after you’ve stopped
  waiting for it, at the back wheels.
- **The Tiguan’s** takes .2 s. Its lockup clutch works from third gear, so it
  feels tied to the road.
- **The Subarus and the Tiguan** drive all four wheels all the time. There’s no
  switch and no lock.

## Guesses

- The 240 has the three-speed automatic. Some had a four-speed by then.
- The van’s V8 is the 5.7. Its power, weight, axle ratio and long wheelbase are
  guesses, and so is the whole dash.
- The Impreza is the ordinary one, with plastic wheel covers and a plain gray
  dash. Its miles are made up, like the van’s and the Tiguan’s.
- No photo shows the Forester’s gauges, so their faces are a guess.
- The Tiguan’s dash follows a review’s description of the screens.
- Tracks, tire sizes and brakes that weren’t listed are ordinary ones for the
  size of car. So are the converters and how far each turbo’s push falls off.
- The engines and turbos were set by measuring them. Nobody has listened yet.

## Sources

- 240: https://www.ultimatespecs.com/car-specs/Volvo/4517/Volvo-245-23.html,
  https://volvoclub.org.uk/history/engines/volvo_engines.shtml (search summary)
- 940: https://www.ultimatespecs.com/car-specs/Volvo/4589/Volvo-940-23-Turbo.html,
  https://en.wikipedia.org/wiki/Volvo_AW70_series_transmissions
- Forester: https://www.subaru.ca/Content/7907/media/en-ca/download/2005Forester.pdf,
  https://www.cars.com/research/subaru-forester-2005/specs/267115
- Impreza: https://www.carspecs.us/cars/1994/subaru/impreza/2861,
  https://en.wikipedia.org/wiki/List_of_Subaru_transmissions
- Van: https://en.wikipedia.org/wiki/Chevrolet_van,
  https://en.wikipedia.org/wiki/Turbo-Hydramatic
- Tiguan: https://www.cars.com/research/volkswagen-tiguan-2022/specs/424095,
  https://hooniverse.com/2022-volkswagen-tiguan-sel-r-line-4motion-l-review/,
  https://gearboxlist.com/volkswagen/aq450/
- Photos: the player’s own
