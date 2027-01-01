# 0.8 • Open Road

[Roadmap](../ROADMAP.md) · Planned

*What comes back last is the drive home. It was getting light. We took the long way.*

## Work

- [ ] Support stopping, turning around and resuming a long trip. Sections load as you go since [County Line](07_COUNTY_LINE.md).
- [ ] Add traffic that reacts to the player, passing places and believable gaps between cars.
- [x] [Falling rain, wipers and fog](#weather). How wet the road looks and how it grips are one thing.
- [ ] A clock that moves, blending the three skies.
- [ ] Snow on the long road.
- [x] Give a second car its own steering, mechanical sounds, seating position and suspension.

## Weather

In since January 1, 2027, in `scripts/weather.gd`. Clear, drizzle, rain, fog,
and changing, which wanders between them. It works in the sandbox and on the
long road.

Rain, fog and cloud each ease from 0 to 1. The road soaks up rain in seconds
and takes over a minute to dry. That one number, `soak`, sets both how the road
looks and the grip the tires get, from the usual damp to fully wet. When it is
back to 0 the road is exactly as it was, so a clear sandbox drives as before.

Drops land on the windshield and the blades clear what they reach
(`scripts/glass.gd`). The rain on the roof, the hiss outside, the spray from
the tires and the wipers are made in code when the game starts. The player
hasn’t heard them yet.

`tests/weather.gd` checks all of it.

**Drive** — Take a longer trip with no objective, stop when the view asks for it
and drive home in different weather.
