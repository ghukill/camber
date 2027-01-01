# Baked roads

Real roads, made by [`tools/bake_road.py`](../tools/bake_road.py). Each has an
index, such as `olympic.road`, and a folder with the ground beside it in parts
of about four kilometers. The game reads the pieces near the car and leaves the rest
on disk.

`olympic` is State Route 20 from Port Townsend to Discovery Bay and Highway 101
from there to Lake Crescent, 66 miles in 88 MB.

`peninsula.webp` and `peninsula.json` are the map for the drive picker, made by
[`tools/bake_map.py`](../tools/bake_map.py).

## Where it comes from

- Roads, lanes, bridges, speed limits and shorelines:
  © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright).
- Height of the land: U.S. Geological Survey, one-meter lidar from 2014 and
  2017 and the 1/3 arc-second elevation model. Public domain.
- Height of the trees: [High Resolution Canopy Height Maps](https://registry.opendata.aws/dataforgood-fb-forests/),
  Meta and World Resources Institute, 2024, [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  Source imagery © 2016 Maxar.
- Woods on the far hills: [© ESA WorldCover project](https://worldcover2021.esa.int/download) /
  Contains modified Copernicus Sentinel data (2021) processed by ESA WorldCover
  consortium, CC BY 4.0.

All of it has been resampled, smoothed and fitted to the road for the game.

The road files and the map are derived from OpenStreetMap, so they are available
under the same [Open Database License](https://opendatacommons.org/licenses/odbl/1-0/).
