# /// script
# requires-python = ">=3.10"
# dependencies = ["numpy", "scipy", "rasterio", "pyproj"]
# ///
"""Turn map and height data into one stretch of road for scripts/highway.

    uv run tools/bake_road.py lake_crescent --cache /tmp/camber-maps

The road and shoreline come from OpenStreetMap, the height of the land from
the USGS 1/3 arc-second model. Pass --ground with one or more bare-earth
lidar GeoTIFFs, and --tops with the matching treetop ones, to use those
instead. Downloads go in the cache and never in the project.

Everything is stored in meters: x east, z south, y up, from `origin` in
UTM zone 10 north. Distances along the road count from the stretch's first
meter, heading away from Olympia the way the loop runs.
"""
import argparse, json, math, os, pathlib, urllib.parse, urllib.request, zlib

os.environ.update(GDAL_HTTP_USERAGENT="camber-bake/1.0", GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR")
import numpy as np
import rasterio
from pyproj import Transformer
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.transform import from_origin
from rasterio.vrt import WarpedVRT
from scipy.ndimage import distance_transform_edt, gaussian_filter, gaussian_filter1d, map_coordinates, maximum_filter
from scipy.spatial import cKDTree

UTM = "EPSG:26910"
USGS = "/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/13/TIFF/current/"
STRETCHES = {
    "lake_crescent": {
        "title": "Lake Crescent",
        "ref": "US 101",
        # South, west, north, east.
        "box": (48.02, -123.96, 48.11, -123.68),
        "water": "Lake Crescent",
        # The first and last meter to bake, heading west from this end.
        "from": (-123.7564, 48.0779),
        "length": 4224,
        # The part that's open to drive.
        "open": (480, 3744),
        "dem": ["n49w124", "n48w124"],
        # Far hills, in meters around the middle of the stretch.
        "horizon": (12288, 10240),
    },
}
CELL = 128
SECTION = 128
ACROSS = np.arange(-8, 8.01, .5)
PAVED = 3.75


def fetch_map(box, cache, name):
    path = cache / f"{name}.json"
    if not path.exists():
        b = ",".join(map(str, box))
        kinds = ['way["highway"]', 'way["building"]', 'way["natural"="water"]', 'relation["natural"="water"]', 'way["amenity"="parking"]']
        query = "[out:json][timeout:90];(" + "".join(f"{k}({b});" for k in kinds) + ");out geom;"
        request = urllib.request.Request("https://overpass-api.de/api/interpreter", urllib.parse.urlencode({"data": query}).encode(), {"User-Agent": "camber-bake/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=100).read())
    return json.loads(path.read_text())["elements"]


def chain(ways, start):
    """Join the road's ways end to end, beginning near start and heading west."""
    ways = [np.array(w) for w in ways]
    spans = [min(np.hypot(*(w[0] - start)), np.hypot(*(w[-1] - start)), np.hypot(*(w - start).T).min()) for w in ways]
    line = ways.pop(int(np.argmin(spans)))
    if line[0][0] < line[-1][0]: line = line[::-1]
    grown = True
    while grown:
        grown = False
        for i, w in enumerate(ways):
            for way in (w, w[::-1]):
                if np.hypot(*(way[0] - line[-1])) < 2:
                    line = np.vstack([line, way[1:]])
                elif np.hypot(*(way[-1] - line[0])) < 2:
                    line = np.vstack([way[:-1], line])
                else:
                    continue
                ways.pop(i)
                grown = True
                break
            if grown: break
    return line


def resample(line, step=1.):
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
    keep = np.r_[True, np.diff(s) > .01]
    at = np.arange(0, s[-1], step)
    return np.c_[np.interp(at, s[keep], line[keep, 0]), np.interp(at, s[keep], line[keep, 1])]


def warp(files, bounds, res, how=Resampling.bilinear):
    """Mosaic height files onto one UTM grid, sampled on whole coordinates."""
    x0, y0, x1, y1 = bounds
    w, h = round((x1 - x0) / res) + 1, round((y1 - y0) / res) + 1
    out = np.full((h, w), np.nan, np.float32)
    grid = from_origin(x0 - res / 2, y1 + res / 2, res, res)
    for name in files:
        with rasterio.open(name) as source, WarpedVRT(source, crs=UTM, transform=grid, width=w, height=h, resampling=how) as view:
            part = view.read(1, masked=True).filled(np.nan)
            part[part < -400] = np.nan
            # State surveys come in feet.
            if "foot" in (source.crs.linear_units or "").lower(): part = part * .3048006096
            hole = np.isnan(out)
            out[hole] = part[hole]
    return out


class Grid:
    def __init__(self, values, x0, y1, res):
        self.values, self.x0, self.y1, self.res = values, x0, y1, res

    def at(self, x, y):
        return map_coordinates(self.values, [(self.y1 - np.asarray(y)) / self.res, (np.asarray(x) - self.x0) / self.res], order=1, mode="nearest")


def smooth(a, lo, hi):
    u = np.clip((a - lo) / (hi - lo), 0, 1)
    return u * u * (3 - 2 * u)


def along(values, s):
    return np.interp(s, np.arange(len(values)), values)


class Pack:
    def __init__(self):
        self.blob = bytearray()

    def add(self, *arrays):
        raw = b"".join(np.ascontiguousarray(a).tobytes() for a in arrays)
        small = zlib.compress(raw, 9)
        entry = [len(self.blob), len(small), len(raw)]
        self.blob += small
        return entry


def runs(on, shortest, gap):
    """Join on-stretches with short gaps between them, then drop short ones."""
    on = on.copy()
    for value, limit in ((False, gap), (True, shortest)):
        edges = np.flatnonzero(np.diff(np.r_[not value, on, not value].astype(int)))
        marks = np.flatnonzero(np.diff(np.r_[False, on == value, False].astype(int)))
        for a, b in zip(marks[::2], marks[1::2]):
            if b - a < limit: on[a:b] = not value
    return on


def bake(name, cache, ground, tops, out):
    plan = STRETCHES[name]
    to_utm = Transformer.from_crs(4326, UTM, always_xy=True)
    flat = lambda e: [to_utm.transform(p["lon"], p["lat"]) for p in e["geometry"]]
    things = fetch_map(plan["box"], cache, name)
    tag = lambda e, k: e.get("tags", {}).get(k)

    # The road. Map points are far apart in the bends, so round them off.
    start = np.array(to_utm.transform(*plan["from"]))
    line = resample(chain([flat(e) for e in things if tag(e, "ref") == plan["ref"]], start))
    first = int(np.argmin(np.hypot(*(line - start).T)))
    line = line[max(0, first - 60):first + plan["length"] + 400]
    line = resample(gaussian_filter1d(line, 9, axis=0, mode="nearest"))
    first = int(np.argmin(np.hypot(*(line - start).T)))
    line = line[first:first + plan["length"] + 1]
    count = len(line)
    assert count == plan["length"] + 1, "the road is shorter than the stretch"
    tangent = np.gradient(line, axis=0)
    tangent /= np.hypot(*tangent.T)[:, None]
    right = np.c_[tangent[:, 1], -tangent[:, 0]]
    heading = np.unwrap(np.arctan2(tangent[:, 1], tangent[:, 0]))
    # Positive turns right.
    bend = -gaussian_filter1d(np.gradient(heading), 6)

    lo, hi = line.min(0) - 1152, line.max(0) + 1152
    x0, y0 = (np.floor(lo / CELL) * CELL).astype(int)
    x1, y1 = (np.ceil(hi / CELL) * CELL).astype(int)
    origin = (np.round((lo + hi) / 2 / CELL) * CELL).astype(int)
    # One meter of ground per sample, with an extra ring for slopes.
    bounds = (x0 - 16, y0 - 16, x1 + 16, y1 + 16)
    rough = [USGS + f"{t}/USGS_13_{t}.tif" for t in plan["dem"]]
    land = warp(ground, bounds, 1) if ground else warp(rough, bounds, 4, Resampling.cubic)
    if not ground:
        coarse = Grid(gaussian_filter(land, 1.5), bounds[0], bounds[3], 4)
        ys, xs = np.mgrid[bounds[3]:bounds[1] - 1:-1, bounds[0]:bounds[2] + 1]
        land = coarse.at(xs, ys).astype(np.float32)
    elif np.isnan(land).any():
        fill = Grid(warp(rough, bounds, 4), bounds[0], bounds[3], 4)
        ys, xs = np.nonzero(np.isnan(land))
        land[ys, xs] = fill.at(bounds[0] + xs, bounds[3] - ys)
    shape = land.shape
    grid = from_origin(bounds[0] - .5, bounds[3] + .5, 1, 1)
    canopy = None
    if tops:
        canopy = np.clip(np.nan_to_num(warp(tops, bounds, 1) - land), 0, 90)

    # The lake. Its level is the flattest thing in the height data.
    rings = []
    for e in things:
        if tag(e, "name") == plan["water"] and tag(e, "natural") == "water":
            parts = e.get("members") or [e]
            shore = [flat(m) for m in parts if m.get("geometry") and m.get("role", "outer") == "outer"]
            while shore:
                ring = shore.pop(0)
                while ring[0] != ring[-1]:
                    near = next((i for i, w in enumerate(shore) if ring[-1] in (w[0], w[-1])), None)
                    if near is None: break
                    way = shore.pop(near)
                    ring = ring + (way if way[0] == ring[-1] else way[::-1])[1:]
                rings.append({"type": "Polygon", "coordinates": [ring]})
    wet = rasterize(rings, shape, transform=grid).astype(bool)
    level = float(np.median(land[wet]))
    if ground: wet = (np.abs(land - level) < .06) & (distance_transform_edt(~wet) < 40)

    # Every sample near the road knows where along it and how far to the side.
    ys, xs = np.mgrid[0:shape[0], 0:shape[1]]
    close = distance_transform_edt(~rasterize([({"type": "LineString", "coordinates": line.tolist()}, 1)], shape, transform=grid).astype(bool))
    cy, cx = np.nonzero(close < 72)
    spots = np.c_[bounds[0] + cx, bounds[3] - cy]
    _, near = cKDTree(line).query(spots)
    delta = spots - line[near]
    side = (delta * right[near]).sum(1)
    station = np.clip(near + (delta * tangent[near]).sum(1), 0, count - 1)

    field = Grid(land, bounds[0], bounds[3], 1)
    lanes = np.arange(-2.5, 2.51, .5)
    if ground:
        # Follow the real pavement, its height and its lean.
        rows = np.stack([field.at(*(line + right * t).T) for t in lanes], 1)
        top = gaussian_filter1d(rows.mean(1), 5)
        lean = gaussian_filter1d(np.polyfit(lanes, rows.T, 1)[0], 9)
    else:
        # The old survey is too coarse to show the road. Grade one along the
        # hillside, clear of the water, and lean it into the bends.
        top = np.maximum(gaussian_filter1d(field.at(*line.T), 70), level + 3.4)
        top = gaussian_filter1d(top, 45)
        lean = -bend * 5.6
    lean = np.clip(lean, -.075, .075)

    def road(s, t):
        a = np.abs(t)
        tilt = along(lean, s)
        crown = -.017 * np.minimum(a, 5) * (1 - .77 * smooth(np.abs(tilt), .008, .053))
        rut = 1 - smooth(np.abs(np.abs(a - 1.72) - .71), .02, .53)
        return along(top, s) + tilt * np.clip(t, -5, 5) + crown - .004 * rut * (1 - smooth(a, 3.3, 3.7)) - .05 * smooth(a, PAVED, 5) - .03 * np.maximum(0, a - 5)

    a = np.abs(side)
    bed = road(station, side)
    was = land[cy, cx]
    if ground:
        now = bed + (was - bed) * smooth(a, 3.9, 5.6)
    else:
        # Cut into the hill and fill over the water.
        now = np.clip(was, bed - np.maximum(0, a - 4.7) * .72, bed + np.maximum(0, a - 5.3) * 1.35)
        now += (was - now) * smooth(a, 40, 70)
    land[cy, cx] = now
    far_out = distance_transform_edt(wet)
    inland = distance_transform_edt(~wet)
    dry = ~wet
    land[dry] = np.maximum(land[dry], level + .1 + np.minimum(inland[dry] * .22, .9))
    land[wet] = level - np.minimum(.05 + far_out[wet] * .42, 34)
    # The pavement is never in the lake, whatever the map's shoreline says.
    keep = a < 5
    land[cy[keep], cx[keep]] = bed[keep]
    field = Grid(land, bounds[0], bounds[3], 1)

    apart = np.full(shape, 99., np.float32)
    apart[cy, cx] = a

    # Houses, lots and side roads stay clear of trees.
    bare = []
    for e in things:
        if "geometry" not in e: continue
        points = flat(e)
        if tag(e, "building") or tag(e, "amenity") == "parking":
            if len(points) > 3: bare.append(({"type": "Polygon", "coordinates": [points]}, 1))
        elif tag(e, "highway") in ("service", "residential", "unclassified", "tertiary") and len(points) > 1:
            bare.append(({"type": "LineString", "coordinates": points}, 1))
    bare = distance_transform_edt(~rasterize(bare, shape, transform=grid).astype(bool)) < 4 if bare else np.zeros(shape, bool)

    # How far a car can leave the lane on each side before the ground gives out.
    room, rail, drops = [], [], []
    for hand in (-1, 1):
        spread = np.arange(4.5, 13.1, .5)
        fall = np.stack([field.at(*(line + right * hand * t).T) for t in spread], 1) - road(np.arange(count), hand * 4.)[:, None]
        bad = (np.abs(fall) > 1.) | np.stack([field.at(*(line + right * hand * t).T) < level + .3 for t in spread], 1)
        reach = np.where(bad.any(1), spread[bad.argmax(1)], 13.)
        room.append(gaussian_filter1d(-maximum_filter(-reach, 9), 3))
        low = np.stack([field.at(*(line + right * hand * t).T) for t in (7, 9, 12)], 1).min(1) - top
        rail.append(runs((low < -1.5) & (reach < 7.5), 36, 24))
    slope = np.hypot(*np.gradient(land))

    # Trees. Real crowns where the treetop survey shows them, otherwise an
    # even scatter that thins on cliffs and along the water.
    rng = np.random.default_rng(1988)
    limit = np.full(shape, 6.2, np.float32)
    hand = (side > 0).astype(int)
    limit[cy, cx] = np.minimum(np.stack(room)[hand, station.astype(int)], 9) + 1.3
    grows = (apart > limit) & dry & ~bare & (inland > 1.5)
    if canopy is not None:
        calm = gaussian_filter(canopy, 1.1)
        peak = (calm == maximum_filter(calm, 7)) & (canopy > 7) & grows
        ty, tx = np.nonzero(peak)
        tall = canopy[ty, tx]
        cover = gaussian_filter(np.clip(canopy / 14, 0, 1), 3)
    else:
        step = 5.4
        gy, gx = np.mgrid[0:shape[0] - 6:step, 0:shape[1] - 6:step]
        ty = (gy + rng.random(gy.shape) * step).astype(int).ravel()
        tx = (gx + rng.random(gx.shape) * step).astype(int).ravel()
        lakeside = np.zeros(shape, bool)
        lakeside[cy, cx] = (a < 26)
        lakeside &= inland < 22
        # Stands and gaps along the shore, so the lake comes and goes.
        gaps = gaussian_filter(rng.standard_normal(shape).astype(np.float32), 16)
        gaps /= gaps.std()
        chance = np.where(slope[ty, tx] > 1.5, .22, .93)
        chance = np.where(lakeside[ty, tx], np.where(gaps[ty, tx] > .25, .62, .07), chance)
        pick = grows[ty, tx] & (rng.random(len(ty)) < chance)
        ty, tx = ty[pick], tx[pick]
        tall = np.clip(rng.lognormal(3.28, .33, len(ty)), 9, 58)
        tall *= np.where(lakeside[ty, tx], .62, 1)
        dots = np.zeros(shape, np.float32)
        np.add.at(dots, (ty, tx), 1)
        cover = np.clip(gaussian_filter(dots, 5) * step * step * 1.25, 0, 1)
    print(f"{len(ty)} trees, lake at {level:.2f} m, road {top.min() - level:.1f} to {top.max() - level:.1f} m above it")
    shade = gaussian_filter1d(Grid(cover, bounds[0], bounds[3], 1).at(*line.T), 6)
    spread = Grid(gaussian_filter(cover, 5), bounds[0], bounds[3], 1)
    shade = np.clip(np.maximum(shade, np.maximum(spread.at(*(line - right * 9).T), spread.at(*(line + right * 9).T)) * .9), 0, 1)

    pack = Pack()
    east, south = line[:, 0] - origin[0], origin[1] - line[:, 1]
    table = np.stack([east, top, south, lean, room[0], room[1], rail[0], rail[1], shade, bend], 1).astype("<f4")
    head = {
        "title": plan["title"], "origin": origin.tolist(), "level": round(level, 3),
        "length": count - 1, "open": plan["open"], "cell": CELL, "section": SECTION,
        "survey": "lidar" if ground else "usgs-10m",
        "line": pack.add(table), "sections": [], "tiles": [],
    }
    for k in range((count - 1) // SECTION):
        s = np.arange(k * SECTION, (k + 1) * SECTION + .1, .5)
        cx_, cz_ = along(line[:, 0], s), along(line[:, 1], s)
        rx, ry = along(right[:, 0], s), along(right[:, 1], s)
        rows = []
        for t in ACROSS:
            y = road(s, t)
            if abs(t) > 4.5:
                y = y + (field.at(cx_ + rx * t, cz_ + ry * t) - y) * smooth(abs(t), 4.5, 6.)
            verge = smooth(abs(t), 3.8, 4.4) * (1 - smooth(abs(t), 5.5, 7))
            rows.append(y + verge * (.011 * np.sin(s * 3.4) + .013 * np.cos(t * 4.5 + s * 2.4)))
        head["sections"].append(pack.add((np.round(np.stack(rows, 1) * 512) / 512).astype("<f4")))

    # Square tiles, finer near the road. Each has a one-sample ring around it.
    tallies = {1: 0, 4: 0, 16: 0}
    for j in range((y1 - y0) // CELL):
        for i in range((x1 - x0) // CELL):
            # Northwest corner of the tile, in samples.
            col, row = 16 + i * CELL, 16 + j * CELL
            inside = np.s_[row:row + CELL + 1, col:col + CELL + 1]
            mid = np.array([x0 + (i + .5) * CELL, y1 - (j + .5) * CELL])
            gap = np.hypot(*(line - mid).T).min() - CELL * .7071
            if gap > 1000: continue
            res = 1 if apart[inside].min() < 48 else 4 if gap < 256 else 16
            tallies[res] += 1
            take = np.ix_(np.arange(row - res, row + CELL + res + 1, res), np.arange(col - res, col + CELL + res + 1, res))
            inn = (ty >= row) & (ty < row + CELL) & (tx >= col) & (tx < col + CELL)
            trees = np.c_[tx[inn] - col, land[ty[inn], tx[inn]], ty[inn] - row, tall[inn]].astype("<f4")
            # Tallest first, so a distant tile can stop early.
            trees = trees[np.argsort(-trees[:, 3], kind="stable")]
            head["tiles"].append({
                "x": int(x0 + i * CELL - origin[0]), "z": int(origin[1] - (y1 - j * CELL)), "res": res, "trees": len(trees),
                "data": pack.add((np.round(land[take] * 64) / 64).astype("<f4"), np.stack([np.clip(apart[take] * 8, 0, 255), cover[take] * 255], -1).astype(np.uint8), np.round(trees * 32) / 32),
                "low": round(float(land[inside].min()), 1), "high": round(float(land[inside].max()), 1),
            })

    # Hills all the way around, for the view across the water.
    res = 48
    wide, deep = plan["horizon"]
    hx, hy = origin[0] - wide, origin[1] - deep
    hills = warp(rough, (hx, hy, origin[0] + wide, origin[1] + deep), res, Resampling.average)
    hills = np.nan_to_num(hills, nan=level)
    ring = from_origin(hx - res / 2, origin[1] + deep + res / 2, res, res)
    lake = rasterize(rings, hills.shape, transform=ring).astype(bool)
    touch = rasterize(rings, hills.shape, transform=ring, all_touched=True).astype(bool)
    hills[lake] = level - 6
    head["hills"] = {"x": -wide, "z": -deep, "res": res, "w": hills.shape[1], "h": hills.shape[0],
        "data": pack.add((np.round(hills * 8) / 8).astype("<f4"), touch.astype(np.uint8))}

    text = json.dumps(head, separators=(",", ":")).encode()
    out.parent.mkdir(exist_ok=True)
    out.write_bytes(b"CAMB" + len(text).to_bytes(4, "little") + text + pack.blob)
    print(f"{out}: {out.stat().st_size / 1e6:.1f} MB, tiles {tallies}, rails {[int(r.sum()) for r in rail]} m, tightest bend {1 / np.abs(bend).max():.0f} m, steepest {100 * np.abs(np.gradient(top)).max():.1f}%")


if __name__ == "__main__":
    ask = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ask.add_argument("stretch", choices=STRETCHES)
    ask.add_argument("--cache", type=pathlib.Path, required=True)
    ask.add_argument("--ground", nargs="*", default=[])
    ask.add_argument("--tops", nargs="*", default=[])
    given = ask.parse_args()
    given.cache.mkdir(parents=True, exist_ok=True)
    bake(given.stretch, given.cache, given.ground, given.tops, pathlib.Path(__file__).parent.parent / "roads" / f"{given.stretch}.road")
