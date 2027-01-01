# /// script
# requires-python = ">=3.14"
# dependencies = ["numpy", "scipy", "rasterio", "pyproj"]
# ///
"""Turn map and height data into one long road for scripts/highway.

    uv run tools/bake_road.py --cache /tmp/camber-maps

The roads and water come from OpenStreetMap. The height of the land comes
from the USGS one-meter lidar survey, and from the older 1/3 arc-second model
where that has a hole. Where the trees stand and how tall they are comes from
Meta and WRI's canopy height map, and the color of the far hills from ESA
WorldCover. Downloads go in the cache and never in the project. The first run
fetches a few gigabytes. After that it takes a couple of minutes.

Everything is stored in meters: x east, z south, y up, from `origin` in UTM
zone 10 north. Distances along the road count from its first meter, heading
away from Olympia the way the loop runs.

Makes roads/<name>.road, an index that is read at once, and roads/<name>/,
the ground itself in parts, read a piece at a time around the car.
"""
import argparse, collections, heapq, json, os, pathlib, shutil, sys, time, urllib.parse, urllib.request
from compression import zstd
from concurrent.futures import ProcessPoolExecutor

os.environ.update(GDAL_HTTP_USERAGENT="camber-bake/1.0", GDAL_DISABLE_READDIR_ON_OPEN="EMPTY_DIR", GDAL_HTTP_TIMEOUT="60",
                  GDAL_HTTP_MAX_RETRY="5", GDAL_HTTP_RETRY_DELAY="1", CPL_VSIL_CURL_CHUNK_SIZE="524288")
import numpy as np
import rasterio
from pyproj import Transformer
from rasterio.enums import Resampling
from rasterio.features import rasterize
from rasterio.transform import from_origin
from rasterio.vrt import WarpedVRT
from scipy.ndimage import distance_transform_edt, gaussian_filter, gaussian_filter1d, label, map_coordinates, maximum_filter, maximum_filter1d
from scipy.spatial import cKDTree

UTM = "EPSG:26910"
COARSE = "/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/13/TIFF/current/"
LIDAR = "/vsicurl/https://prd-tnm.s3.amazonaws.com/StagedProducts/Elevation/1m/Projects/"
CANOPY = "/vsicurl/https://dataforgood-fb-data.s3.amazonaws.com/forests/v1/alsgedi_global_v6_float/chm/"
COVER = "/vsicurl/https://esa-worldcover.s3.eu-central-1.amazonaws.com/v200/2021/map/ESA_WorldCover_10m_2021_v200_"
ROADS = {
    "olympic": {
        "title": "Port Townsend to Lake Crescent",
        "refs": ("US 101", "SR 20"),
        # South, west, north, east.
        "box": (47.965, -123.85, 48.155, -122.73),
        # Where it goes, in order. The shortest numbered road joins them.
        "through": [(-122.7600, 48.1130), (-122.8857, 47.9905), (-123.7564, 48.0779), (-123.806, 48.0585)],
        # The last stretch is measured from here, and how much of it is open.
        "anchor": ((-123.7564, 48.0779), 4224, 3744),
        "start": 160,
        "coarse": ["n49w124", "n48w124", "n49w123", "n48w123"],
        # Newest first. The name of each survey and how it names its tiles.
        "lidar": [("WA_Olympic_Peninsula_Lidar_2017_B17", "USGS_1M_10_%s_"), ("WA_Olympic_Peninsula_C1_2017", "USGS_1m_%s_"),
                  ("WA_Olympic_Peninsula_C3_2017", "USGS_1m_%s_"), ("Elwha_River_LiDAR_2014_MOD2", "USGS_one_meter_%s_")],
        "canopy": ["021221113", "021230002", "021230003", "021221131", "021230020", "021230021"],
        "cover": ["N48W126", "N45W126", "N48W123", "N45W123"],
        # Far hills, in meters past the road on every side.
        "horizon": 13824,
        "sea": 1.0,
        "towns": {"Port Townsend": (-122.800, 48.106), "Discovery Bay": (-122.884, 47.994), "Gardiner": (-122.918, 48.045),
                  "Blyn": (-122.999, 48.022), "Sequim": (-123.085, 48.066), "Carlsborg": (-123.17, 48.080),
                  "Port Angeles": (-123.385, 48.107), "Elwha River": (-123.557, 48.066), "Lake Sutherland": (-123.70, 48.078),
                  "Lake Crescent": (-123.757, 48.078)},
    },
}
CELL = 128
SECTION = 128
PART = 4096
STEP = .5
LANE = 3.5
# The pavement's edge beside a two-lane road, from the center line.
PAVED = 3.75
ROW = ["east", "height", "south", "lean", "room_left", "room_right", "rail_left", "rail_right", "shade", "bend",
       "right_x", "right_z", "median", "extra", "bridge", "field", "limit"]
ANCHOR = 1024
HILL = 48


def fetch_map(box, cache, name):
    path = cache / f"{name}.json"
    if not path.exists():
        b = ",".join(map(str, box))
        query = f'[out:json][timeout:150];(way["highway"]({b});way["natural"="water"]({b});relation["natural"="water"]({b}););out geom;'
        request = urllib.request.Request("https://overpass-api.de/api/interpreter", urllib.parse.urlencode({"data": query}).encode(), {"User-Agent": "camber-bake/1.0"})
        path.write_bytes(urllib.request.urlopen(request, timeout=160).read())
    return json.loads(path.read_text())["elements"]


def warp(files, bounds, res, how=Resampling.bilinear, fill=np.nan, kind=np.float32, **more):
    """Mosaic image files onto one UTM grid, sampled on whole coordinates."""
    x0, y0, x1, y1 = bounds
    w, h = round((x1 - x0) / res) + 1, round((y1 - y0) / res) + 1
    out = np.full((h, w), np.nan, np.float32)
    grid = from_origin(x0 - res / 2, y1 + res / 2, res, res)
    for name in files:
        if not np.isnan(out).any(): break
        try:
            source = rasterio.open(name)
        except rasterio.errors.RasterioIOError as error:
            if "404" in str(error) or "not recognized" in str(error) or "does not exist" in str(error): continue
            raise
        with source:
            # A file that doesn't reach here would be read for nothing.
            reach = rasterio.warp.transform_bounds(source.crs, UTM, *source.bounds)
            if reach[2] < x0 or reach[0] > x1 or reach[3] < y0 or reach[1] > y1: continue
            with WarpedVRT(source, crs=UTM, transform=grid, width=w, height=h, resampling=how, **more) as view:
                part = view.read(1, masked=True).astype(np.float32).filled(np.nan)
        part[part < -400] = np.nan
        hole = np.isnan(out)
        out[hole] = part[hole]
    if not np.isnan(fill): out = np.nan_to_num(out, nan=fill)
    return out.astype(kind)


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


def runs(on, shortest, gap):
    """Join on-stretches with short gaps between them, then drop short ones."""
    on = on.copy()
    for value, limit in ((False, gap), (True, shortest)):
        marks = np.flatnonzero(np.diff(np.r_[False, on == value, False].astype(int)))
        for a, b in zip(marks[::2], marks[1::2]):
            if b - a < limit: on[a:b] = not value
    return on


def rings_of(e, flat):
    """The outlines of a lake or river, joined end to end until each closes."""
    parts = e.get("members") or [e]
    shore = [flat(m["geometry"]).tolist() for m in parts if m.get("geometry") and m.get("role", "outer") == "outer"]
    rings = []
    while shore:
        ring = shore.pop(0)
        while ring[0] != ring[-1]:
            near = next((i for i, w in enumerate(shore) if ring[-1] in (w[0], w[-1])), None)
            if near is None: break
            way = shore.pop(near)
            ring = ring + (way if way[0] == ring[-1] else way[::-1])[1:]
        if len(ring) > 3: rings.append(ring)
    return rings


def project():
    to_utm = Transformer.from_crs(4326, UTM, always_xy=True)
    return to_utm, lambda geometry: np.column_stack(to_utm.transform([p["lon"] for p in geometry], [p["lat"] for p in geometry]))


def trace(plan, things):
    """Follow the road from place to place, in the lanes that go that way."""
    to_utm, flat = project()
    ways = []
    for e in things:
        t = e.get("tags", {})
        if e["type"] != "way" or t.get("highway") not in ("trunk", "primary", "secondary", "trunk_link", "primary_link"): continue
        # Anything without the right number counts for more than it measures.
        ways.append((flat(e["geometry"]), t, 1. if any(r in t.get("ref", "") for r in plan["refs"]) else 6.))
    index, points, links = {}, [], collections.defaultdict(list)
    for w, (line, t, cost) in enumerate(ways):
        last = None
        for p in line:
            key = (round(p[0], 1), round(p[1], 1))
            if key not in index:
                index[key] = len(points)
                points.append(p)
            i = index[key]
            if last is not None and last != i:
                d = float(np.hypot(*(points[i] - points[last]))) * cost
                links[last].append((i, d, w))
                if t.get("oneway") != "yes": links[i].append((last, d, w))
            last = i
    points = np.array(points)
    joined = [i for i in range(len(points)) if links[i]]
    near = cKDTree(points[joined])
    stops = [joined[near.query(to_utm.transform(*p))[1]] for p in plan["through"]]
    path, used = [stops[0]], []
    for a, b in zip(stops, stops[1:]):
        best, queue, came = {a: 0.}, [(0., a)], {}
        while queue:
            far, i = heapq.heappop(queue)
            if i == b: break
            if far > best[i]: continue
            for j, d, w in links[i]:
                if far + d < best.get(j, 1e18):
                    best[j] = far + d
                    came[j] = (i, w)
                    heapq.heappush(queue, (far + d, j))
        back, by = [b], []
        while back[-1] != a:
            i, w = came[back[-1]]
            back.append(i)
            by.append(w)
        path += back[::-1][1:]
        used += by[::-1]
    raw = points[path]
    s = np.r_[0, np.cumsum(np.hypot(*np.diff(raw, axis=0).T))]
    at = np.arange(0, s[-1])
    line = np.c_[np.interp(at, s, raw[:, 0]), np.interp(at, s, raw[:, 1])]
    way = np.array(used)[np.clip(np.searchsorted(s, at, side="right") - 1, 0, len(used) - 1)]
    return ways, line, way, set(used)


def frame_of(line):
    tangent = np.gradient(line, axis=0)
    tangent /= np.hypot(*tangent.T)[:, None]
    return tangent, np.c_[tangent[:, 1], -tangent[:, 0]]


def lay_out(plan, things):
    """Where the road goes and how wide it is, meter by meter."""
    to_utm, _ = project()
    ways, line, way, mine = trace(plan, things)
    tag = lambda key: np.array([ways[w][1].get(key, "") for w in range(len(ways))], object)[way]
    one = tag("oneway") == "yes"
    lanes = np.array([int(v) if str(v).isdigit() else 2 for v in tag("lanes")])
    bridge = ~np.isin(tag("bridge"), ["", "no"])
    speed = np.array([float(v.split()[0]) if v else np.nan for v in tag("maxspeed")])
    speed = np.interp(np.arange(len(speed)), np.flatnonzero(~np.isnan(speed)), speed[~np.isnan(speed)])
    # Where each side has its own roadway, the road runs down the middle of
    # the two. Look for the other one across the median.
    points, going = [], []
    for w, (shape, t, _) in enumerate(ways):
        if w in mine or t.get("oneway") != "yes" or t["highway"].endswith("link"): continue
        for a, b in zip(shape, shape[1:]):
            far = np.hypot(*(b - a))
            for k in range(max(1, int(far))):
                points.append(a + (b - a) * k / max(1, int(far)))
                going.append((b - a) / max(far, 1e-6))
    points, going = np.array(points), np.array(going)
    tree = cKDTree(points)
    tangent, right = frame_of(gaussian_filter1d(line, 5, axis=0, mode="nearest"))
    apart = np.zeros(len(line))
    reach = tree.query(line, distance_upper_bound=40)[0]
    for i in np.flatnonzero(one & np.isfinite(reach)):
        k = np.array(tree.query_ball_point(line[i], min(40, reach[i] + 6)))
        delta = points[k] - line[i]
        fits = (np.abs(delta @ tangent[i]) < 2) & (going[k] @ tangent[i] < -.7)
        if fits.any():
            side = delta[fits] @ right[i]
            apart[i] = side[np.abs(side).argmin()]
    # Two lanes each way where the map says so. Short jogs don't count.
    split = runs(one & (apart < -6.5), 250, 60)
    apart = gaussian_filter1d(np.where(split, apart, np.where(one, apart, 0)), 30)
    line = line + right * (apart / 2)[:, None]
    double = runs(np.where(split, lanes >= 2, ~one & (lanes >= 4)), 200, 220)
    middle = np.where(split, np.clip(-apart / 2 - LANE, 0, 8), np.where(~one & (lanes == 5), 1.75, 0))
    wide = gaussian_filter1d(double.astype(float), 28)
    middle = np.clip(gaussian_filter1d(middle, 32), 0, 8)
    middle[middle < .02] = 0

    # Map points are far apart, so round the bends off. Street corners in
    # town get rounded until a car can take them without stopping.
    def walk(line, *rest):
        s = np.r_[0, np.cumsum(np.hypot(*np.diff(line, axis=0).T))]
        at = np.arange(0, s[-1])
        return [np.c_[np.interp(at, s, line[:, 0]), np.interp(at, s, line[:, 1])]] + [np.interp(at, s, r.astype(float)) for r in rest]

    fine = gaussian_filter1d(line, 9, axis=0, mode="nearest")
    turn = lambda l: np.abs(gaussian_filter1d(np.gradient(np.unwrap(np.arctan2(*np.gradient(l, axis=0).T[::-1]))), 5))
    for sigma in (18, 27):
        tight = gaussian_filter1d(maximum_filter1d((turn(fine) > 1 / 38).astype(float), 130), 24)[:, None]
        fine = fine * (1 - tight) + gaussian_filter1d(line, sigma, axis=0, mode="nearest") * tight
    line, wide, middle, bridge, speed = walk(fine, wide, middle, bridge, speed)
    # Keep the far end where it always was.
    spot, tail, closed = plan["anchor"]
    home = int(np.argmin(np.hypot(*(line - np.array(to_utm.transform(*spot))).T)))
    end = home + tail
    first = end % SECTION
    cut = slice(first, end + 1)
    line, wide, middle, bridge, speed = line[cut], wide[cut], middle[cut], bridge[cut] > .5, speed[cut]
    count = len(line)
    assert count == end - first + 1 and (count - 1) % SECTION == 0, "the road is shorter than planned"
    tangent, right = frame_of(line)
    heading = np.unwrap(np.arctan2(tangent[:, 1], tangent[:, 0]))
    return {
        "line": line, "tangent": tangent, "right": right, "bend": -gaussian_filter1d(np.gradient(heading), 6),
        "median": middle, "wide": wide, "extra": middle + LANE * wide, "bridge": bridge, "limit": np.round(speed / 5) * 5,
        "anchor": home - first, "open": (plan["start"], home - first + closed),
    }


def part_window(way, p):
    a, b = p * PART, min((p + 1) * PART, len(way["line"]) - 1)
    line = way["line"][max(0, a - 400):b + 401]
    x0, y0 = (np.floor((line.min(0) - 1152) / CELL) * CELL).astype(int)
    x1, y1 = (np.ceil((line.max(0) + 1152) / CELL) * CELL).astype(int)
    return a, b, (x0, y0, x1, y1), (x0 - 16, y0 - 16, x1 + 16, y1 + 16)


def fetch_ground(plan, name, p, way, cache):
    """One part's ground and trees at one meter, straight from the surveys."""
    _, _, _, bounds = part_window(way, p)
    keep = cache / name / f"ground-{p:02}-{'-'.join(map(str, bounds))}.npz"
    if keep.exists():
        with np.load(keep) as saved: return saved["land"], saved["missing"], saved["canopy"], bounds
    keep.parent.mkdir(exist_ok=True)
    tiles = [f"x{x}y{y + 1}" for x in range(bounds[0] // 10000, bounds[2] // 10000 + 1) for y in range(bounds[1] // 10000, bounds[3] // 10000 + 1)]
    fine = warp([f"{LIDAR}{survey}/TIFF/{style % t}{survey}.tif" for survey, style in plan["lidar"] for t in tiles], bounds, 1)
    missing = np.isnan(fine)
    if missing.any():
        rough = Grid(gaussian_filter(warp([f"{COARSE}{t}/USGS_13_{t}.tif" for t in plan["coarse"]], bounds, 4, Resampling.cubic, fill=0), 1.5), bounds[0], bounds[3], 4)
        ys, xs = np.mgrid[bounds[3]:bounds[1] - 1:-1, bounds[0]:bounds[2] + 1]
        rough = rough.at(xs, ys).astype(np.float32)
        # Ease from one survey into the other.
        share = smooth(distance_transform_edt(~missing), 0, 60).astype(np.float32)
        fine = np.where(missing, rough, rough + (np.nan_to_num(fine) - rough) * share).astype(np.float32)
    canopy = warp([f"{CANOPY}{t}.tif" for t in plan["canopy"]], bounds, 1, Resampling.nearest, fill=0, kind=np.uint8, nodata=255)
    np.savez(keep, land=fine, missing=missing, canopy=canopy)
    return fine, missing, canopy, bounds


def survey(job):
    """Height and lean of the pavement along one part."""
    plan, name, p, way, cache = job
    land, missing, _, bounds = fetch_ground(plan, name, p, way, cache)
    a, b, _, _ = part_window(way, p)
    s = np.arange(a, b + 1)
    field = Grid(land, bounds[0], bounds[3], 1)
    spread = np.linspace(.4, 1, 6)
    # Across the lanes only, never the grass between them.
    x = np.concatenate([-spread[::-1], spread])[None] * (3.1 + LANE * way["wide"][s])[:, None]
    t = x + np.sign(x) * way["median"][s][:, None]
    spots = way["line"][s][:, None] + way["right"][s][:, None] * t[..., None]
    rows = field.at(spots[..., 0], spots[..., 1])
    lean = (x * (rows - rows.mean(1)[:, None])).sum(1) / (x * x).sum(1)
    mid = field.at(*way["line"][s].T)
    hole = Grid(missing.astype(np.float32), bounds[0], bounds[3], 1).at(*way["line"][s].T) > 0
    return s, rows.mean(1), lean, mid, hole, np.abs(rows - rows.mean(1)[:, None] - lean[:, None] * x).max(1)


def grade(way, found, level):
    """One smooth pavement the whole way, from what every part measured."""
    count = len(way["line"])
    top, lean, mid, hole, off = (np.zeros(count) for _ in range(5))
    for s, *values in found:
        for whole, part in zip((top, lean, mid, hole, off), values): whole[s] = part
    spot = np.arange(count)
    # The survey took the bridges away. Put a straight deck back.
    deck = maximum_filter1d(way["bridge"].astype(int), 17) > 0
    # Where a bridge is newer than the survey its approaches are missing too.
    hurry = np.abs(np.gradient(gaussian_filter1d(top, 3)))
    bare = deck.copy()
    for spell in np.split(np.flatnonzero(deck), np.flatnonzero(np.diff(np.flatnonzero(deck)) > 1) + 1):
        for end, step in ((spell[0], -1), (spell[-1], 1)):
            for far in range(0, 130, 10):
                ahead = hurry[max(0, end + step * far - 40):end + step * far + 40]
                if not len(ahead) or ahead[:40 if step < 0 else None][-40:].max() < .07: break
                bare[max(0, min(end, end + step * (far + 10))):max(end, end + step * (far + 10)) + 1] = True
    fixed = top.copy()
    fixed[bare] = np.interp(spot[bare], spot[~bare], top[~bare])
    flat_lean = lean.copy()
    flat_lean[bare] = np.interp(spot[bare], spot[~bare], lean[~bare])
    # Neither does the map know every bridge and culvert. A gully across the
    # road is one it missed.
    steep = np.flatnonzero(np.abs(np.gradient(gaussian_filter1d(fixed, 2))) > .085)
    for spell in np.split(steep, np.flatnonzero(np.diff(steep) > 170) + 1):
        if not len(spell): continue
        a, b = max(0, spell[0] - 14), min(count - 1, spell[-1] + 14)
        span = fixed[a] + (fixed[b] - fixed[a]) * (spot[a:b + 1] - a) / (b - a)
        depth = (span - fixed[a:b + 1]).max()
        if b - a < 420 and depth > .8 and not hole[a:b].any():
            print(f"  filled a gully {depth:.1f} m deep and {b - a} m long at {a}")
            if depth > 6: deck[a:b + 1] |= fixed[a:b + 1] < span - 3
            fixed[a:b + 1] = span
            flat_lean[a:b + 1] = np.linspace(flat_lean[a], flat_lean[b], b - a + 1)
    # A bad meter is off by a lot. Leave it out.
    calm = gaussian_filter1d(fixed, 12)
    bad = np.abs(fixed - calm) > .5
    fixed[bad] = calm[bad]
    fixed = gaussian_filter1d(fixed, 6)
    rough = np.abs(np.gradient(np.gradient(fixed))) * 27 ** 2 > 1.6
    rough = gaussian_filter1d(maximum_filter1d(rough.astype(float), 61), 12)
    fixed += (gaussian_filter1d(fixed, 20) - fixed) * rough
    flat_lean = gaussian_filter1d(np.clip(flat_lean, -.09, .09), 10)
    # By the lake there is only the old survey, too coarse to show the road.
    # Grade one along the hillside, clear of the water, and lean it into the
    # bends.
    old = np.maximum(gaussian_filter1d(mid, 70), level + 3.4)
    old = gaussian_filter1d(old, 45)
    share = np.zeros(count)
    if hole.any():
        # The old survey misplaces the steep hillside where the two meet, so
        # come down it at an even grade.
        first = int(np.flatnonzero(hole)[0]) - 30
        share = smooth(spot, first, first + 250)
        ramp = slice(first, first + 1000)
        old[ramp] = np.linspace(fixed[first], old[first + 1000], 1000)
        old[:first] = fixed[:first]
        fixed[first:] = old[first:]
        fixed += (gaussian_filter1d(fixed, 40) - fixed) * smooth(spot, first - 300, first - 80)
        old = fixed
    way["guess"] = share
    way["top"] = fixed + (old - fixed) * share
    way["lean"] = np.clip(flat_lean + (-way["bend"] * 5.6 - flat_lean) * share, -.085, .085)
    way["bridge"] = deck
    shake = np.gradient(np.gradient(way["top"])) * 27 ** 2
    print(f"graded {count / 1609.344:.1f} mi: {way['top'].min():.0f} to {way['top'].max():.0f} m, steepest {100 * np.abs(np.gradient(way['top'])).max():.1f}%, "
          f"tightest bend {1 / np.abs(way['bend']).max():.0f} m, {int(deck.sum())} m of bridge, {(way['wide'] > .5).sum() / 1609.344:.1f} mi with two lanes each way")
    print(f"  bounce at 60 mph {shake.std():.2f} m/s², worst {np.abs(shake).max():.1f}, survey off the lanes by {np.median(off[share == 0]) * 100:.0f} cm in the middle case, {np.percentile(off[(share == 0) & ~deck], 99) * 100:.0f} cm at worst in a hundred")


def waters(plan, things):
    """Every lake, pond and river, biggest last."""
    _, flat = project()
    found = []
    for e in things:
        t = e.get("tags", {})
        if t.get("natural") != "water" or t.get("water") in ("wastewater", "basin"): continue
        for ring in rings_of(e, flat):
            x, y = np.array(ring).T
            area = abs(np.dot(x, np.roll(y, 1)) - np.dot(y, np.roll(x, 1))) / 2
            if area > 1500: found.append((area, t.get("water") in ("river", "canal") or "River" in t.get("name", ""), ring))
    return sorted(found, key=lambda w: w[0])


class Pack:
    def __init__(self, path, number):
        self.file, self.number, self.at = open(path, "wb"), number, 0

    def add(self, *arrays):
        raw = b"".join(np.ascontiguousarray(a).tobytes() for a in arrays)
        small = zstd.compress(raw, 19)
        self.file.write(small)
        self.at += len(small)
        return [self.number, self.at - len(small), len(small), len(raw)]


def build(job):
    plan, name, p, way, things, origin, out, cache = job
    started = time.time()
    a_, b_, (x0, y0, x1, y1), _ = part_window(way, p)
    land, _, canopy, bounds = fetch_ground(plan, name, p, way, cache)
    shape = land.shape
    grid = from_origin(bounds[0] - .5, bounds[3] + .5, 1, 1)
    line, right, tangent, extra, median, wide = (way[k] for k in ("line", "right", "tangent", "extra", "median", "wide"))
    top, lean, bridge, guess = way["top"], way["lean"], way["bridge"], way["guess"]
    count = len(line)
    here = np.arange(max(0, a_ - 1600), min(count, b_ + 1601))
    inside = (line[here, 0] > bounds[0] + 4) & (line[here, 0] < bounds[2] - 4) & (line[here, 1] > bounds[1] + 4) & (line[here, 1] < bounds[3] - 4)
    here = here[inside]

    def road(s, t):
        """Height of the pavement, with the grass between the two sides."""
        m, w = along(median, s), along(wide, s)
        x = np.sign(t) * np.maximum(0, np.abs(t) - m)
        a = np.abs(x)
        e = np.abs(t) - along(extra, s)
        tilt = along(lean, s)
        most = 5 + LANE * w
        crown = -.017 * np.minimum(a, most) * (1 - .77 * smooth(np.abs(tilt), .008, .053))
        u = np.where((w > .5) & (a > LANE), a - LANE, a)
        rut = 1 - smooth(np.abs(np.abs(u - 1.72) - .71), .02, .53)
        swale = .22 * smooth(m, 1.6, 3) * smooth(m - np.abs(t), .4, 2.6)
        return (along(top, s) + tilt * np.clip(x, -most, most) + crown - swale
                - .004 * rut * (1 - smooth(e, 3.3, 3.7)) * (a > 0) - .05 * smooth(e, PAVED, 5) - .03 * np.maximum(0, e - 5))

    # Water. The sea is whatever the survey calls sea level. Lakes are flat.
    # A river keeps the slope it was measured with.
    level = np.full(shape, np.nan, np.float32)
    stream = np.zeros(shape, bool)
    for area, runs_down, ring in waters(plan, things):
        r = np.array(ring)
        if r[:, 0].max() < bounds[0] or r[:, 0].min() > bounds[2] or r[:, 1].max() < bounds[1] or r[:, 1].min() > bounds[3]: continue
        mask = rasterize([{"type": "Polygon", "coordinates": [ring]}], shape, transform=grid).astype(bool)
        if mask.sum() < 400: continue
        if runs_down:
            level[mask] = gaussian_filter(land, 4)[mask]
            stream |= mask
        else:
            level[mask] = np.median(land[mask])
            stream &= ~mask
    sea = (land < plan["sea"] - .15) & np.isnan(level)
    if sea.any():
        pieces, n = label(sea)
        sizes = np.bincount(pieces.ravel())
        sizes[0] = 0
        sea = (sizes > 4000)[pieces]
        level[sea] = plan["sea"]
    wet = ~np.isnan(level)

    # Every sample near the road knows where along it and how far outside the
    # pavement it is, as if there were only two lanes.
    ys, xs = np.mgrid[0:shape[0], 0:shape[1]]
    close = distance_transform_edt(~rasterize([({"type": "LineString", "coordinates": line[here].tolist()}, 1)], shape, transform=grid).astype(bool))
    cy, cx = np.nonzero(close < 96)
    spots = np.c_[bounds[0] + cx, bounds[3] - cy]
    near = here[cKDTree(line[here]).query(spots)[1]]
    delta = spots - line[near]
    side = (delta * right[near]).sum(1)
    station = np.clip(near + (delta * tangent[near]).sum(1), 0, count - 1)
    e = np.abs(side) - along(extra, station)
    # Past either end of the road there is no pavement to fit.
    beyond = ((near == 0) | (near == count - 1)) & (np.abs((delta * tangent[near]).sum(1)) > 2)
    e[beyond] = 99

    bed = road(station, side)
    was = land[cy, cx]
    over = bridge[near] & ~beyond
    old = along(guess, station)
    # Follow the surveyed ground beside the road, but never with a wall at
    # the shoulder. By the lake, cut into the hill and fill over the water.
    down = np.maximum(0, e - 4.7) * (.62 + .1 * old)
    up = np.maximum(0, e - 5.3) * 1.35
    now = np.clip(was, bed - down, bed + up)
    now += (was - now) * smooth(e, 18 + 22 * old, 36 + 34 * old)
    # Under a bridge the ground stays low.
    now = np.where(over, np.where(e < 7, np.minimum(was, bed - 1.15), was), now)
    land[cy, cx] = now
    far_out = distance_transform_edt(wet)
    inland, nearest = distance_transform_edt(~wet, return_indices=True) if wet.any() else (np.full(shape, 9999.), None)
    if wet.any():
        beside = level[nearest[0], nearest[1]]
        still = ~stream[nearest[0], nearest[1]]
        bank = ~wet & still & (inland < 12)
        land[bank] = np.maximum(land[bank], beside[bank] + .1 + np.minimum(inland[bank] * .22, .9))
        land[wet] = level[wet] - np.where(stream[wet], np.minimum(.3 + far_out[wet] * .15, 1.2), np.minimum(.05 + far_out[wet] * .42, 34))
    # The pavement is never in the water, whatever the map's shoreline says.
    keep = (e < 5) & ~over
    land[cy[keep], cx[keep]] = bed[keep]
    field = Grid(land, bounds[0], bounds[3], 1)
    apart = np.full(shape, 99., np.float32)
    apart[cy, cx] = np.where(over, np.maximum(e, 8), np.maximum(e, 0))

    # Side roads show as pavement. Nothing grows on them or on car parks.
    _, flat = project()
    lanes = np.zeros(shape, np.float32)
    bare = np.zeros(shape, bool)
    widths = {"motorway": 7, "trunk": 7, "primary": 7, "secondary": 7, "tertiary": 6.5, "unclassified": 6, "residential": 6, "trunk_link": 5, "primary_link": 5, "service": 3.6}
    for width in sorted(set(widths.values())):
        shapes = []
        for thing in things:
            if thing["type"] != "way" or widths.get(thing.get("tags", {}).get("highway")) != width or thing["tags"].get("tunnel"): continue
            points = flat(thing["geometry"])
            if points[:, 0].max() < bounds[0] or points[:, 0].min() > bounds[2] or points[:, 1].max() < bounds[1] or points[:, 1].min() > bounds[3]: continue
            shapes.append(({"type": "LineString", "coordinates": points.tolist()}, 1))
        if shapes:
            far = distance_transform_edt(~rasterize(shapes, shape, transform=grid).astype(bool))
            lanes = np.maximum(lanes, np.clip(width / 2 + .5 - far, 0, 1))
            bare |= far < width / 2 + 2.5
    lanes[wet] = 0

    # How far a car can leave the lane on each side before the ground gives out.
    mine = np.arange(a_, b_ + 1)
    ground_at = lambda s, t: field.at(line[s, 0] + right[s, 0] * t, line[s, 1] + right[s, 1] * t)
    wet_at = Grid(np.where(wet, level, -999).astype(np.float32), bounds[0], bounds[3], 1)
    room, rail = [], []
    for hand in (-1, 1):
        spread = np.arange(4.5, 13.1, .5)
        edge = road(mine, hand * (4. + extra[mine]))
        heights = np.stack([ground_at(mine, hand * (t + extra[mine])) for t in spread], 1)
        under = np.stack([wet_at.at(*(line[mine] + right[mine] * (hand * (t + extra[mine]))[:, None]).T) for t in spread], 1)
        bad = (np.abs(heights - edge[:, None]) > 1.) | (heights < under + .3)
        reach = np.where(bad.any(1), spread[bad.argmax(1)], 13.)
        reach[bridge[mine]] = 5.
        room.append(gaussian_filter1d(-maximum_filter1d(-reach, 9), 3))
        low = np.stack([ground_at(mine, hand * (t + extra[mine])) for t in (7, 9, 12)], 1).min(1) - top[mine]
        rail.append(runs(((low < -1.5) & (reach < 7.5)) | bridge[mine], 36, 24) | bridge[mine])
    slope = np.hypot(*np.gradient(land))

    # Trees. Real ones where the height map shows them, as tall as it says.
    # By the lake, an even scatter that thins on cliffs and along the water.
    rng = np.random.default_rng(1988 + p)
    limit = np.full(shape, 6.2, np.float32)
    hand = (side > 0).astype(int)
    index = np.clip(station.astype(int) - a_, 0, len(mine) - 1)
    limit[cy, cx] = np.minimum(np.stack(room)[hand, index], 9) + 1.3
    grows = (apart > limit) & ~wet & ~bare & (inland > 1.5)
    step = 5.4
    gy, gx = np.mgrid[0:shape[0] - 6:step, 0:shape[1] - 6:step]
    ty = (gy + rng.random(gy.shape) * step).astype(int).ravel()
    tx = (gx + rng.random(gx.shape) * step).astype(int).ravel()
    rough = here[cKDTree(line[here]).query(np.c_[bounds[0] + tx, bounds[3] - ty])[1]]
    invented = guess[rough] > rng.random(len(rough))
    lakeside = np.zeros(shape, bool)
    lakeside[cy, cx] = e < 26
    lakeside &= inland < 22
    # Stands and gaps along the shore, so the lake comes and goes.
    gaps = gaussian_filter(np.random.default_rng(1988).standard_normal(shape).astype(np.float32), 16)
    gaps /= gaps.std()
    chance = np.where(slope[ty, tx] > 1.5, .22, .93)
    chance = np.where(lakeside[ty, tx], np.where(gaps[ty, tx] > .25, .62, .07), chance)
    guessed = np.clip(rng.lognormal(3.28, .33, len(ty)), 9, 58) * np.where(lakeside[ty, tx], .62, 1)
    # The height map runs low for the tallest trees.
    seen = maximum_filter(canopy, 3)[ty, tx].astype(float)
    real = np.clip(seen * rng.normal(1.28, .14, len(ty)), 5, 58)
    chance = np.where(invented, chance, np.where(seen >= 4, .93, 0))
    tall = np.where(invented, guessed, real)
    pick = grows[ty, tx] & (rng.random(len(ty)) < chance)
    ty, tx, tall = ty[pick], tx[pick], tall[pick]
    dots = np.zeros(shape, np.float32)
    np.add.at(dots, (ty, tx), 1)
    cover = np.clip(gaussian_filter(dots, 5) * step * step * 1.25, 0, 1)
    # Open ground that isn't rock is grass.
    open_land = np.clip(1 - 1.5 * gaussian_filter(np.maximum(cover, (canopy > 3) * (1 - along(guess, [p * PART + PART / 2])[0])), 2.5), 0, 1) * (1 - smooth(slope, .55, 1.1))
    shade_at = Grid(gaussian_filter(cover, 5), bounds[0], bounds[3], 1)
    shade = gaussian_filter1d(Grid(cover, bounds[0], bounds[3], 1).at(*line[mine].T), 6)
    beside = np.maximum(shade_at.at(*(line[mine] - right[mine] * (9 + extra[mine])[:, None]).T), shade_at.at(*(line[mine] + right[mine] * (9 + extra[mine])[:, None]).T))
    shade = np.clip(np.maximum(shade, beside * .9), 0, 1) * np.clip(1 - extra[mine] / 14, .25, 1)
    open_at = Grid(gaussian_filter(open_land.astype(np.float32), 4), bounds[0], bounds[3], 1)
    meadow = np.clip(np.minimum(open_at.at(*(line[mine] - right[mine] * (8 + extra[mine])[:, None]).T), 1) * .5 + open_at.at(*(line[mine] + right[mine] * (8 + extra[mine])[:, None]).T) * .5, 0, 1)

    pack = Pack(out / f"{p:02}.ground", p)
    sections = []
    side_at = Grid(lanes, bounds[0], bounds[3], 1)
    for k in range(a_ // SECTION, b_ // SECTION):
        s = np.arange(k * SECTION, (k + 1) * SECTION + .1, STEP)
        most = extra[k * SECTION:(k + 1) * SECTION + 1].max()
        reach = np.ceil((8 + most) / STEP) * STEP
        cx_, cy_ = along(line[:, 0], s), along(line[:, 1], s)
        rx, ry = along(right[:, 0], s), along(right[:, 1], s)
        wide_here, deck = along(extra, s), along(bridge.astype(float), s) > .5
        rows, paths = [], []
        for t in np.arange(-reach, reach + .1, STEP):
            y = road(s, np.full_like(s, t))
            e_ = np.abs(t) - wide_here
            ground = field.at(cx_ + rx * t, cy_ + ry * t)
            y = np.where(deck, y, y + (ground - y) * smooth(e_, 4.5, 6.))
            verge = smooth(e_, 3.8, 4.4) * (1 - smooth(e_, 5.5, 7)) * ~deck
            rows.append(y + verge * (.011 * np.sin(s * 3.4) + .013 * np.cos(t * 4.5 + s * 2.4)))
            paths.append(np.where(deck, 0, side_at.at(cx_ + rx * t, cy_ + ry * t)) * 255)
        low = np.stack([ground_at(np.clip(np.round(s[::32]).astype(int), 0, count - 1), t) for t in (0,)], 1).min(1)
        sections.append(pack.add((np.round(np.stack(rows, 1) * 512) / 512).astype("<f4"), np.stack(paths, 1).astype(np.uint8), low.astype("<f4")) + [round(reach / STEP) * 2 + 1])

    # Square tiles, finer near the road. Each has a one-sample ring around it.
    # A tile belongs to the part whose road is closest.
    tree = cKDTree(line[::4])
    tiles, tallies = [], collections.Counter()
    for j in range((y1 - y0) // CELL):
        for i in range((x1 - x0) // CELL):
            mid = np.array([x0 + (i + .5) * CELL, y1 - (j + .5) * CELL])
            far, at = tree.query(mid)
            at *= 4
            if not (a_ <= at < b_ or (at >= b_ and b_ == count - 1)): continue
            gap = far - CELL * .7071
            if gap > 1000: continue
            col, row = 16 + i * CELL, 16 + j * CELL
            whole = np.s_[row:row + CELL + 1, col:col + CELL + 1]
            res = 1 if apart[whole].min() < 48 else 4 if gap < 256 else 16
            tallies[res] += 1
            take = np.ix_(np.arange(row - res, row + CELL + res + 1, res), np.arange(col - res, col + CELL + res + 1, res))
            inn = (ty >= row) & (ty < row + CELL) & (tx >= col) & (tx < col + CELL)
            # Tallest first, so a distant tile can stop early.
            order = np.argsort(-tall[inn], kind="stable")
            trees = np.stack([tx[inn] - col, ty[inn] - row, np.clip(tall[inn] * 4, 0, 255)], 1).astype(np.uint8)[order]
            notes = np.stack([np.clip(apart[take] * 8, 0, 255), cover[take] * 255, open_land[take] * 255, lanes[take] * 255], -1).astype(np.uint8)
            around = level[max(0, row - 48):row + CELL + 48, max(0, col - 48):col + CELL + 48]
            shore = np.nanmedian(around) if (~np.isnan(around)).any() else -1000
            heights = land[take]
            tiles.append([int(x0 + i * CELL - origin[0]), int(origin[1] - (y1 - j * CELL)), res, len(trees),
                          int(np.floor(land[whole].min())), int(np.ceil(land[whole].max())), int(round(shore * 100))]
                         + pack.add((np.round(heights * 64) / 64).astype("<f4"), notes, trees))
    pack.file.close()
    rows = {"room_left": room[0], "room_right": room[1], "rail_left": rail[0], "rail_right": rail[1], "shade": shade, "field": meadow}
    return p, mine, rows, sections, tiles, dict(tallies), pack.at, len(ty), time.time() - started


def horizon(plan, way, things, origin, cache, name):
    """Hills all the way around, with what water lies among them."""
    lo, hi = way["line"].min(0) - plan["horizon"], way["line"].max(0) + plan["horizon"]
    west, south = (np.floor((lo - origin) / 3072) * 3072 + origin).astype(int)
    east, north = (np.ceil((hi - origin) / 3072) * 3072 + origin).astype(int)
    bounds = (west, south, east, north)
    keep = cache / name / f"hills-{'-'.join(map(str, bounds))}.npz"
    if keep.exists():
        with np.load(keep) as saved: hills, trees = saved["hills"], saved["trees"]
    else:
        hills = warp([f"{COARSE}{t}/USGS_13_{t}.tif" for t in plan["coarse"]], bounds, HILL, Resampling.average, fill=0)
        kinds = warp([f"{COVER}{t}_Map.tif" for t in plan["cover"]], bounds, HILL / 4, Resampling.nearest, fill=80, kind=np.uint8)
        woods = gaussian_filter((kinds == 10).astype(np.float32), 2)[::4, ::4]
        trees = (np.clip(woods, 0, 1) * 255).astype(np.uint8)[:hills.shape[0], :hills.shape[1]]
        np.savez(keep, hills=hills, trees=trees)
    grid = from_origin(west - HILL / 2, north + HILL / 2, HILL, HILL)
    level = np.full(hills.shape, -1000., np.float32)
    sea = hills < plan["sea"] - .2
    level[sea] = plan["sea"]
    for area, runs_down, ring in waters(plan, things):
        if area < 6000: continue
        shape = {"type": "Polygon", "coordinates": [ring]}
        touch = rasterize([shape], hills.shape, transform=grid, all_touched=True).astype(bool)
        inner = rasterize([shape], hills.shape, transform=grid).astype(bool)
        if runs_down:
            # The lowest ground around is where the river is.
            low = -maximum_filter(-hills, 3)
            level[touch] = low[touch]
        else:
            level[touch] = np.median(hills[inner]) if inner.any() else np.median(hills[touch])
            hills[inner] = level[inner] - 6
    hills[sea] = plan["sea"] - 6
    return {"x": int(west - origin[0]), "z": int(origin[1] - north), "res": HILL, "w": hills.shape[1], "h": hills.shape[0]}, hills, level, trees


def bake(name, cache, only, workers):
    plan = ROADS[name]
    things = fetch_map(plan["box"], cache, name)
    way = lay_out(plan, things)
    count = len(way["line"])
    parts = range((count - 2) // PART + 1)
    lo, hi = way["line"].min(0), way["line"].max(0)
    origin = (np.round((lo + hi) / 2 / CELL) * CELL).astype(int)
    print(f"{count - 1} m of road in {len(parts)} parts")
    root = pathlib.Path(__file__).resolve().parent.parent / "roads"
    out = cache / name / "new"
    shutil.rmtree(out, ignore_errors=True)
    out.mkdir(parents=True)
    with ProcessPoolExecutor(workers) as pool:
        started = time.time()
        found = list(pool.map(survey, [(plan, name, p, way, cache) for p in parts]))
        print(f"surveyed in {time.time() - started:.0f} s")
        sheet, hills, level, trees = horizon(plan, way, things, origin, cache, name)
        # The lake beside the last part, which sets how low its road may go.
        side = way["line"][-2000] + way["right"][-2000] * 400
        spot = lambda q: (round((origin[1] - q[1] - sheet["z"]) / HILL), round((q[0] - origin[0] - sheet["x"]) / HILL))
        lake = float(level[spot(side)])
        grade(way, found, lake)
        if only is not None: parts = only
        started = time.time()
        built = list(pool.map(build, [(plan, name, p, way, things, origin, out, cache) for p in parts]))
    table = {k: np.zeros(count) for k in ROW}
    sections, tiles = [None] * ((count - 1) // SECTION), []
    for p, mine, rows, some, more, tallies, size, grown, took in built:
        print(f"  part {p:2}: {size / 1e6:5.1f} MB  tiles {tallies}  {grown} trees  {took:.0f} s")
        for k, values in rows.items(): table[k][mine] = values
        sections[mine[0] // SECTION:mine[0] // SECTION + len(some)] = some
        tiles += more
    east, south = way["line"][:, 0] - origin[0], origin[1] - way["line"][:, 1]
    # Measured from a spot nearby, so a long road stays exact in small numbers.
    block = np.arange(count) // ANCHOR
    anchors = np.stack([np.floor(east[::ANCHOR]), np.floor(south[::ANCHOR])], 1).astype("<i4")
    table.update(east=east - anchors[block, 0], south=south - anchors[block, 1], height=way["top"], lean=way["lean"], bend=way["bend"],
                 right_x=way["right"][:, 0], right_z=-way["right"][:, 1], median=way["median"], extra=way["extra"], bridge=way["bridge"], limit=way["limit"])
    to_utm, _ = project()
    towns = {town: int(np.argmin(np.hypot(*(way["line"] - np.array(to_utm.transform(*spot))).T))) for town, spot in plan["towns"].items()}
    tiles = np.array(tiles, "<i4")
    assert len({(x, z) for x, z in tiles[:, :2].tolist()}) == len(tiles), "two parts made the same tile"
    # The most of each size that can be near the car at once.
    most = {}
    for res in (1, 4, 16):
        mids = tiles[tiles[:, 2] == res][:, :2] + CELL / 2
        most[res] = int(max(len(h) for h in cKDTree(mids).query_ball_point(np.c_[east, south][::64], 1160 + CELL * .7071)))
    blobs, at = [], 0
    def keep(array):
        nonlocal at
        raw = np.ascontiguousarray(array).tobytes()
        small = zstd.compress(raw, 19)
        blobs.append(small)
        at += len(small)
        return [at - len(small), len(small), len(raw)]
    head = {
        "title": plan["title"], "origin": origin.tolist(), "length": count - 1, "open": list(map(int, way["open"])), "cell": CELL, "section": SECTION, "anchor": ANCHOR,
        "row": ROW, "most": most, "towns": towns, "lake": way["anchor"],
        "line": keep(np.stack([table[k] for k in ROW], 1).astype("<f4")), "anchors": keep(anchors),
        "sections": keep(np.array([s or [0] * 5 for s in sections], "<i4")), "tiles": keep(tiles),
        "hills": {**sheet, "data": keep((np.round(hills * 8) / 8).astype("<f4")), "level": keep(np.round(level, 2).astype("<f4")), "trees": keep(trees)},
    }
    text = json.dumps(head, separators=(",", ":")).encode()
    index = out / f"{name}.road"
    index.write_bytes(b"CAMB" + len(text).to_bytes(4, "little") + text + b"".join(blobs))
    sizes = sum(f.stat().st_size for f in out.glob("*.ground"))
    print(f"built in {time.time() - started:.0f} s: index {index.stat().st_size / 1e6:.1f} MB, ground {sizes / 1e6:.0f} MB, {len(tiles)} tiles, at most {most} at once, lake at {lake:.2f} m")
    print("towns", towns)
    if only is not None: return
    shutil.rmtree(root / name, ignore_errors=True)
    (root / name).mkdir(parents=True)
    for f in sorted(out.glob("*.ground")): shutil.move(f, root / name / f.name)
    shutil.move(index, root / f"{name}.road")


if __name__ == "__main__":
    ask = argparse.ArgumentParser(description=__doc__.split("\n")[0])
    ask.add_argument("road", nargs="?", choices=ROADS, default="olympic")
    ask.add_argument("--cache", type=pathlib.Path, required=True)
    ask.add_argument("--only", type=int, nargs="*", help="try a few parts without touching the project")
    ask.add_argument("--workers", type=int, default=6)
    given = ask.parse_args()
    given.cache.mkdir(parents=True, exist_ok=True)
    bake(given.road, given.cache, given.only, given.workers)
