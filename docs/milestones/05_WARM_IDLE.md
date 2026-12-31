# 0.5 • Warm Idle

[Roadmap](../ROADMAP.md) · In progress, quiet reference ready for a listen

*I remember turning the key off. For the first time I could hear the water dripping from the branches onto the roof.*

## Work

- [x] Build a quiet reference mix at a standstill, with seamless loops and cabin muffling.
- [ ] Replace harsh loops with layered original or licensed engine, induction and exhaust sounds under load and on overrun.
- [ ] Mix tire noise by surface, wheel slip and speed. Place passing traffic in space with distance, direction and Doppler.
- [ ] Model a cracked window, wind in needles, drips and distant trucks. Keep the blower low and steady.
- [ ] Add starter, cold idle, ignition off and a cooling exhaust. Check transitions with headphones and laptop speakers.

**Drive** — Park above the water, crack the window, shut off the engine and
listen for a minute. The change in acoustic space should be obvious with eyes closed.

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

Turn the key off. Add ignition, starter, wind-down and a cooling exhaust,
then drips and wind for the quiet to reveal. Crack the window by raising
the `World` path’s cutoff.
