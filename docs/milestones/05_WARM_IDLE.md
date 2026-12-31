# 0.5 • Warm Idle

[Roadmap](../ROADMAP.md) · In progress, the key and a live engine ready for a listen

*I remember turning the key off. For the first time I could hear the water dripping from the branches onto the roof.*

## Work

- [x] Build a quiet reference mix at a standstill, with seamless loops and cabin muffling.
- [x] Replace harsh loops with layered original or licensed engine, induction and exhaust sounds under load and on overrun.
- [ ] Mix tire noise by surface, wheel slip and speed. Place passing traffic in space with distance, direction and Doppler.
- [ ] Model a cracked window and distant trucks. Keep the blower low and steady.
- [x] Add starter, ignition off and a cooling exhaust, with drips and wind in the quiet.
- [ ] Judge all of it on headphones and laptop speakers, then tune. Add a cold idle if it’s missed.

**Drive** — Park above the water, crack the window, shut off the engine and
listen for a minute. The change in acoustic space should be obvious with eyes closed.

## The key and the quiet

Park under the trees, in the cabin, with headphones on.

- **Tap K.** The engine winds down and stops with a small thud. The blower
  and gauges go with it. Give it a minute. The exhaust ticks fast, then
  slower. Drips land on the roof under branches, and the wind comes up.
- **Hold K.** The starter labors on each compression, then the engine
  catches, flares and settles. Try the Eagle too. **8** changes cars and
  keeps the engine off.
- **9.** Pull away with the live engine, then do it again with the old loops.
  Lift off the gas in gear. It should close up and go hollow.
- **,** opens the sliders. Turn one up too far, then back it off.

Judge these by ear. Does each car sound like itself? Is the idle pleasant for a
full minute? Are the drips too close or too loud? Does the starter sound right?

### How the live engine works

A loop played faster raises every sound in it together. In a real engine
only the firing speeds up. The pipe, air box and block keep their own pitch.
So `scripts/engine.gd` sends one pulse for each cylinder through those parts,
a little uneven, and the exhaust comes from the tail while the rest comes
from the hood. Load opens the note up. That also lets it slow to a stop.

`LIVE` in each voice in `scripts/cars/` holds the numbers. The sliders scale
them. Knocks through the body follow the real jolt from the drivetrain.

| Mean dB | Idle | Full pull | Lifting off |
| --- | ---: | ---: | ---: |
| Corolla cabin, old loops | -26.8 | -22.2 | -28.5 |
| Corolla cabin, live | -28.4 | -20.0 | -32.0 |
| Eagle cabin, old loops | -26.4 | -22.6 | -30.0 |
| Eagle cabin, live | -27.8 | -21.1 | -31.5 |

The live engine has more range between working and resting. On an M2 Max it
used about 8% of one core, with no dropouts and no change in frame rate.

## Quiet reference

Launch `bin/run` and let the car settle.
Listen for a minute with the blower on, then try these.

- **1 and 2.** Go from the cabin to chase and back. The valve train and
  exhaust should open up outside and close again behind the glass.
- **F.** Cycle the blower. It should stay smooth and sit under the engine.
- Repeat both on laptop speakers, then on headphones.

Judge three things by ear. Is the cabin too closed in? Are the taps from
the engine pleasant for a full minute? Is anything still harsh?

### What changed

Each loop used to fade to silence for an instant when it repeated. The
blower dipped about 8 dB every two seconds. Loops now run straight through.
In the cabin, a filter for the firewall softens the engine and another for
the glass softens the road, trees and traffic. The firewall lets more
through as the engine works harder, so a hard pull stays lively. The blower stays clear.
A quiet valve train layer adds some middle to the idle and fades with revs.

| Parked at 850 rpm, mean dB | 0.4 cabin | 0.4 chase | Now, cabin | Now, chase |
| --- | ---: | ---: | ---: | ---: |
| Whole mix | -27.1 | -26.4 | -26.6 | -25.7 |
| 150–800 Hz | -43.2 | -50.8 | -36.4 | -39.5 |
| 800 Hz–3 kHz | -59.8 | -69.3 | -58.2 | -47.3 |

These are four-second recordings of the game’s output at the first
turnout on the original mile, blower on 2, with no traffic passing.

### Another car

`scripts/cars/corolla_voice.gd` holds everything particular to the Corolla.
It names its loops, draws them, places the engine and exhaust, sets the
balance and says how much the cabin muffles. `scripts/audio.gd` keeps the
road, trees and traffic. For a new car, copy the voice, change it and
name it in that car’s specification. `sound.tune()` swaps voices.
`scripts/cars/eagle_voice.gd` is the second one, a slow inline six.

## Next

Listen, then tune both cars together. After that, crack the window by
raising the `World` path’s cutoff.
