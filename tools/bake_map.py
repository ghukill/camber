# /// script
# requires-python = ">=3.14"
# dependencies = ["numpy", "scipy", "rasterio", "pyproj", "pillow"]
# ///
"""Print the paper map of the peninsula that the drive picker uses.

    uv run tools/bake_map.py --cache /tmp/camber-maps

Makes roads/peninsula.webp, the painted sheet, and roads/peninsula.json with
the whole loop and the stretches that are built, in pixels on that sheet. Run
it again after baking a new stretch. The roads and lakes come from
OpenStreetMap, the height of the land from the USGS 1/3 arc-second model.
"""
import argparse, heapq, json, os, pathlib, struct, urllib.parse, urllib.request
from compression import zstd

os.environ.update(GDAL_HTTP_USERAGENT="camber-bake/1.0", GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR")
import numpy as np
import rasterio
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
from pyproj import Transformer
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.transform import from_origin
from rasterio.vrt import WarpedVRT
from scipy.ndimage import gaussian_filter
from scipy.spatial import cKDTree

UTM = "EPSG:26910"
USGS = "/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/13/TIFF/current/"
ROOT = pathlib.Path(__file__).resolve().parent.parent
# South, west, north, east.
BOX = (46.85, -124.85, 48.3, -122.5)
# The sheet: west and north edges in UTM meters, meters to a pixel, and size.
WEST, NORTH, GRAIN, WIDE, HIGH = 364000, 5358000, 100, 1620, 1620
LAKES = "^(Lake Crescent|Lake Sutherland|Lake Quinault|Ozette Lake|Lake Ozette|Lake Cushman|Lake Mills|Lake Aldwell)$"
# The loop, town by town, counterclockwise. Port Townsend is out and back.
LOOP = [
    ("Olympia", -122.9386, 47.0405), ("Shelton", -123.1170, 47.2100), ("Hoodsport", -123.1409, 47.4060),
    ("Quilcene", -122.8757, 47.8235), ("Discovery Bay", -122.8857, 47.9905), ("Port Townsend", -122.7600, 48.1130),
    ("Discovery Bay", -122.8857, 47.9905), ("Sequim", -123.0850, 48.0660), ("Port Angeles", -123.4300, 48.1120),
    ("Lake Crescent", -123.8000, 48.0570), ("Sappho", -124.2760, 48.0720), ("Forks", -124.3855, 47.9500),
    ("Kalaloch", -124.3740, 47.6060), ("Lake Quinault", -123.8900, 47.4600), ("Humptulips", -123.9570, 47.2320),
    ("Hoquiam", -123.8880, 46.9800), ("Aberdeen", -123.8157, 46.9757), ("Elma", -123.4070, 47.0060),
    ("McCleary", -123.2650, 47.0500), ("Olympia", -122.9386, 47.0405),
]
PAPER, LAND, HIGHLAND, SNOW, WATER, LINE = [np.array([int(c[i:i + 2], 16) for i in (0, 2, 4)], float) for c in
                                            ("e9dcb9", "b9c790", "d9cfa8", "f3f1ea", "6fa3bd", "9a6f45")]
to_utm = Transformer.from_crs("EPSG:4326", UTM, always_xy=True)


def fetch(cache):
    path = cache / "peninsula_map.json"
    if not path.exists():
        b = ",".join(map(str, BOX))
        query = f"""[out:json][timeout:120];(
            way["highway"~"^(motorway|trunk|primary|secondary)(_link)?$"]["ref"~"(US 101|US 12|I 5)"]({b});
            way["highway"~"^(trunk|primary|secondary)(_link)?$"]["ref"~"SR (20|8)$"]({b});
            way["highway"~"_link$"](46.95,-123.9,47.1,-122.85);
            way["natural"="water"]["name"~"{LAKES}"]({b});
            relation["natural"="water"]["name"~"{LAKES}"]({b}););out geom;"""
        request = urllib.request.Request("https://overpass-api.de/api/interpreter", urllib.parse.urlencode({"data": query}).encode(), {"User-Agent": "camber-bake/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=130).read())
    return json.loads(path.read_text())["elements"]


def project(geometry):
    return np.column_stack(to_utm.transform([p["lon"] for p in geometry], [p["lat"] for p in geometry]))


def loop(ways):
    """The shortest way round through every town, as one line for each leg."""
    places, index, links = [], {}, {}
    for way in ways:
        last = None
        for p in project(way["geometry"]):
            key = (round(p[0]), round(p[1]))
            if key not in index:
                index[key] = len(places)
                places.append(p)
                links[index[key]] = []
            i = index[key]
            if last is not None and i != last:
                d = float(np.hypot(*(places[i] - places[last])))
                links[i].append((last, d))
                links[last].append((i, d))
            last = i
    places = np.array(places)
    tree = cKDTree(places)
    # Bridge the gaps where a junction carries no road number. They count for
    # more than they measure, so a real road is always the shorter way.
    ends = [i for i in links if len(links[i]) == 1]
    for i in ends:
        for j in tree.query_ball_point(places[i], 2500):
            if i == j: continue
            d = float(np.hypot(*(places[i] - places[j]))) * 6
            links[i].append((j, d))
            links[j].append((i, d))
    # Start and stop only on the big connected piece, not on a stray ramp.
    joined, left = [], set(links)
    while left:
        piece, edge = set(), [left.pop()]
        while edge:
            i = edge.pop()
            piece.add(i)
            fresh = [j for j, _ in links[i] if j in left]
            left.difference_update(fresh)
            edge += fresh
        joined.append(piece)
    main_piece = np.array(sorted(max(joined, key=len)))
    near = cKDTree(places[main_piece])
    stops = [int(main_piece[near.query(to_utm.transform(x, y))[1]]) for _, x, y in LOOP]
    legs = []
    for a, b in zip(stops, stops[1:]):
        best, queue, came = {a: 0.}, [(0., a)], {}
        while queue:
            far, i = heapq.heappop(queue)
            if i == b: break
            if far > best[i]: continue
            for j, d in links[i]:
                if far + d < best.get(j, 1e18):
                    best[j] = far + d
                    came[j] = i
                    heapq.heappush(queue, (far + d, j))
        if b not in came: raise SystemExit(f"No road from {LOOP[len(legs)][0]} to {LOOP[len(legs) + 1][0]}")
        path = [b]
        while path[-1] != a: path.append(came[path[-1]])
        legs.append((places[path[::-1]], best[b]))
    return legs


def rings(parts):
    """Join pieces of shoreline end to end until each one closes."""
    done = []
    while parts:
        line = parts.pop()
        while line[0] != line[-1]:
            follow = next((p for p in parts if line[-1] in (p[0], p[-1])), None)
            if follow is None: break
            parts.remove(follow)
            line += (follow if follow[0] == line[-1] else follow[::-1])[1:]
        if len(line) > 3: done.append(line + [line[0]])
    return done


def simpler(line, most):
    """Drop points that stray less than `most` from the line without them."""
    if len(line) < 3: return line
    a, b = line[0], line[-1]
    d = b - a
    size = np.hypot(*d)
    off = np.abs(d[0] * (line[:, 1] - a[1]) - d[1] * (line[:, 0] - a[0])) / size if size > 1 else np.hypot(*(line - a).T)
    i = int(off.argmax())
    if off[i] < most: return np.array([a, b])
    return np.vstack([simpler(line[:i + 1], most)[:-1], simpler(line[i:], most)])


def on_sheet(line):
    return [[round(float((x - WEST) / GRAIN), 1), round(float((NORTH - y) / GRAIN), 1)] for x, y in line]


def built():
    """The open part of every baked road."""
    roads = {}
    for path in sorted((ROOT / "roads").glob("*.road")):
        raw = path.read_bytes()
        size = struct.unpack("<I", raw[4:8])[0]
        head = json.loads(raw[8:8 + size])

        def whole(entry, kind):
            start, packed, _ = entry
            return np.frombuffer(zstd.decompress(raw[8 + size + start:8 + size + start + packed]), kind)

        row = head["row"]
        table = whole(head["line"], "<f4").reshape(-1, len(row))
        near = whole(head["anchors"], "<i4").reshape(-1, 2)[np.arange(len(table)) // head["anchor"]]
        line = np.column_stack([head["origin"][0] + table[:, row.index("east")] + near[:, 0], head["origin"][1] - table[:, row.index("south")] - near[:, 1]])
        a, b = head["open"]
        roads[path.stem] = {"title": head["title"], "miles": round((b - a) / 1609.34, 1), "open": [a, b], "line": on_sheet(simpler(line[a:b + 1], 25))}
    return roads


def heights():
    frame = from_origin(WEST, NORTH, GRAIN, GRAIN)

    def read(name):
        try:
            with rasterio.open(f"{USGS}{name}/USGS_13_{name}.tif", overview_level=2) as source:
                with WarpedVRT(source, crs=UTM, transform=frame, width=WIDE, height=HIGH, resampling=Resampling.average, src_nodata=source.nodata, nodata=-9999) as view:
                    return view.read(1)
        except rasterio.errors.RasterioIOError as error:
            raise SystemExit(f"Could not read {name}: {error}")

    land = np.full((HIGH, WIDE), -9999., "f4")
    with ThreadPoolExecutor(6) as pool:
        for sheet in pool.map(read, [f"n{a}w{b}" for a in (47, 48, 49) for b in (123, 124, 125)]): land = np.maximum(land, sheet)
    return land


def paint(land, lakes):
    wet = land < .6
    if lakes: wet |= rasterize(lakes, (HIGH, WIDE), transform=from_origin(WEST, NORTH, GRAIN, GRAIN)).astype(bool)
    ground = gaussian_filter(np.where(land < 0, 0, land), .8)
    share = np.clip((ground - 500) / 1100, 0, 1)[..., None]
    tone = (PAPER * .25 + LAND * .75) * (1 - share) + HIGHLAND * share
    cold = np.clip((ground - 1550) / 350, 0, 1)[..., None] * .9
    tone = tone * (1 - cold) + SNOW * cold
    fall = np.roll(ground, -1, 1) + np.roll(ground, -1, 0) - 2 * ground
    tone = tone * (1 - np.clip(fall * .0017, -.12, .24))[..., None]
    for step, ink in ((200, .2), (1000, .4)):
        level = np.floor(ground / step)
        line = (level != np.roll(level, -1, 1)) | (level != np.roll(level, -1, 0))
        tone[line] = tone[line] * (1 - ink) + LINE * ink
    # A darker edge where the land meets the water, the way an old map has it.
    deep = np.clip(gaussian_filter(wet.astype("f4"), 5) * 2 - 1, 0, 1)[..., None]
    sea = WATER * .87 * (1 - deep) + WATER * deep
    return Image.fromarray(np.clip(np.where(wet[..., None], sea, tone), 0, 255).astype("u1"))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--cache", type=pathlib.Path, required=True)
    cache = parser.parse_args().cache
    cache.mkdir(parents=True, exist_ok=True)
    found = fetch(cache)
    legs = loop([e for e in found if "highway" in e.get("tags", {})])
    for (line, far), a, b in zip(legs, LOOP, LOOP[1:]): print(f"{a[0]:>14} to {b[0]:<14} {far / 1609.34:6.1f} mi")
    print(f"{'':>14}    the loop       {sum(far for _, far in legs) / 1609.34:6.1f} mi")
    lakes = []
    for e in found:
        if e.get("tags", {}).get("natural") != "water": continue
        parts = [e] if "geometry" in e else [m for m in e["members"] if m["role"] == "outer" and "geometry" in m]
        lakes += [{"type": "Polygon", "coordinates": [ring]} for ring in rings([project(m["geometry"]).tolist() for m in parts])]
    paint(heights(), lakes).save(ROOT / "roads/peninsula.webp", quality=88, method=6)
    towns = {name: on_sheet([to_utm.transform(x, y)])[0] for name, x, y in LOOP}
    sheet = {"size": [WIDE, HIGH], "grain": GRAIN, "loop": [on_sheet(simpler(line, 60)) for line, _ in legs], "towns": towns, "built": built()}
    path = ROOT / "roads/peninsula.json"
    path.write_text(json.dumps(sheet, separators=(",", ":")) + "\n")
    for p in (path, path.with_suffix(".webp")): print(p.name, f"{p.stat().st_size / 1024:.0f} KB")


main()
