# 1983 AMC Eagle Wagon

The second car in the game, modeled on the player’s own: cream over copper
brown, with a five-speed where theirs was the automatic. Press **8** to
drive it, or start with `bin/run -- --eagle`. **Y** changes between 2WD and
4WD while stopped.

Factory figures come from AMC’s own 1983 Eagle
brochure and full-line catalog. Everything else is marked.

## Factory figures (six-cylinder where it matters)

| | |
| --- | --- |
| Wheelbase | 109.3 in / 2.776 m |
| Length, width, height | 180.9 × 72.3 × 54.6 in / 4.595 × 1.836 × 1.387 m |
| Overhang, front and rear | 33.5, 38.2 in / .851, .970 m |
| Track, front and rear | 59.6, 57.6 in / 1.514, 1.463 m |
| Minimum ground clearance | 6.9 in / .175 m |
| Turning circle, curb to curb | 37.2 ft / 11.3 m |
| Curb weight | 3,285 lb / 1,490 kg, listed without saying which engine |
| Tires | P195/75R15, whitewall standard. Unloaded radius .337 m |
| Six | 4.2 L (258), 3.75 × 3.90 in, 9.2:1, two-barrel carburetor, 7 bearings |
| Transmissions | 4-speed standard, 5-speed overdrive or 3-speed floor automatic optional |
| Axle ratio, six | 2.73 manual, 2.35 automatic, 3.08 automatic with trailer package |
| Front | Independent, coil springs, large sway bar |
| Rear | Live axle on leaf springs. Rear sway bar only with Extra Duty suspension |
| Brakes | Power, front discs, rear drums. Foot parking brake on the rears |
| Steering | Power, recirculating ball |

## Secondary figures

- 110–115 hp, near 3,200 rpm; 210 lb-ft / 285 Nm at 1,800 rpm. Sources differ on power.
- Six with automatic: about 3,430 lb / 1,556 kg (UltimateSpecs, 1984–85 car).
- T-5 manual: 4.03, 2.37, 1.50, 1.00, .86, reverse 3.76 (Wikipedia, from AMC manuals).
- Automatic, a Chrysler A998 with wide ratios: 2.74, 1.55, 1.00 (Wikipedia).
- 0–60 around 13–14 s. Mostly catalog estimates, no original 1983 test found.
- Car and Driver, 1980 stock wagon: .70 g, 70–0 mph in 195 ft, “plowed like a
  John Deere and tipped like the Titanic”.
- Wikipedia’s 186.2 in length disagrees with the 1983 factory table. Use 180.9.

## Select Drive

- 2WD drives the rear wheels only. 4WD is full time and fine on dry pavement.
- The 4WD center is an open differential with a viscous coupling around it
  (New Process 129). There is no low range. The Eagle’s option list has no
  limited-slip axle, so left and right stay open.
- The 1983 switch sits on the dash: 2WD left, 4WD right, marked STOP VEHICLE,
  PULL, ENGAGE. It takes two hands. Changing on the move came later.
- The viscous coupling is a mechanical part, not traction control. It drags the
  two driveshafts toward one speed. A wheel can still spin and dig.

## Paint and trim

- Olympic White (9B) is a warm cream. Dark Brown Metallic is 0M, Copper Brown
  Metallic 1E. The scanned chart is only a rough guide to the exact shades.
- Woodgrain side panels were standard on the Limited and optional otherwise.
- Kraton flares, sills and lower doors were black, body color or a contrast color.
- Limited interior: nutmeg leather. Plaid cloth was standard-wagon trim.

## In Camber

- The body follows a side photo of a matching car: chrome roof rack,
  ten-spoke wheels, blackwall tires and mudflaps, no woodgrain.
- `scripts/cars/eagle.gd` has the numbers, `eagle_body.gd` the body,
  `eagle_dash.gd` the dash and Select Drive switch, `eagle_voice.gd` the six.
- It weighs 1,556 kg, the secondary figure, not the catalog’s 1,490.
- It is quicker than the real one. 0–60 takes about 11 s in 2WD and 10 s in
  4WD, next to 10.3 s for our Corolla.
- Six seconds of full gas up an 18% snow grade reaches about 30 mph in 4WD
  and single digits in 2WD. On a 45% mud bank all four wheels spin.
- Its real automatic could use `scripts/automatic.gd`, as the Beretta’s does.
  `tests/eagle.gd` checks the rest.

## Sources

- https://oldcarbrochures.org/United%20States/Eagle---AMC-and-Chrysler/1983-Eagle-%28AMC%29/index.html
- https://oldcarbrochures.org/United%20States/AMC/1983_AMC/index.html (catalog and paint chart)
- https://javelinamx.com/javhome/articles/altereag.htm (Car and Driver, June 1980)
- https://en.wikipedia.org/wiki/AMC_Eagle
- https://en.wikipedia.org/wiki/Jeep_four-wheel-drive_systems
- https://en.wikipedia.org/wiki/List_of_AMC_Transmission_Applications
- https://en.wikipedia.org/wiki/TorqueFlite
- https://www.ultimatespecs.com/car-specs/AMC/125294/AMC-Eagle-Wagon-1981-42-Auto.html
- Photos: Wikimedia Commons, “1983 AMC Eagle wagon … Cecil'10”
