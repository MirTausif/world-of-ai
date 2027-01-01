"""Simplifies Natural Earth world.geojson into assets/data/map.json.
x = longitude + 180, y = 90 - latitude.
Usage: python3 tools/build_map.py <folder containing claude-data/> """
import json, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
geo = json.loads((Path(sys.argv[1]) / "claude-data" / "world.geojson").read_text(encoding="utf-8"))
ids = {c["iso3"] for c in json.loads((ROOT / "assets/data/countries.json").read_text(encoding="utf-8"))}
TOLERANCE = 0.08  # degrees

def simplify(pts):
    """Douglas-Peucker, without recursion."""
    keep = {0, len(pts) - 1}
    stack = [(0, len(pts) - 1)]
    while stack:
        a, b = stack.pop()
        (ax, ay), (bx, by) = pts[a], pts[b]
        dx, dy = bx - ax, by - ay
        length = (dx * dx + dy * dy) ** 0.5
        best, at = 0, None
        for i in range(a + 1, b):
            px, py = pts[i]
            d = abs(dy * (px - ax) - dx * (py - ay)) / length if length else ((px - ax) ** 2 + (py - ay) ** 2) ** 0.5
            if d > best:
                best, at = d, i
        if best > TOLERANCE:
            keep.add(at)
            stack += [(a, at), (at, b)]
    return [pts[i] for i in sorted(keep)]

shapes = []
for f in geo["features"]:
    p, g = f["properties"], f["geometry"]
    if p["ADM0_A3"] == "ATA":
        continue
    code = next((p[k] for k in ("ADM0_A3", "ISO_A3_EH", "ISO_A3") if p.get(k) in ids), p["ADM0_A3"])
    polys = g["coordinates"] if g["type"] == "MultiPolygon" else [g["coordinates"]]
    rings = [[(x + 180, 90 - y) for x, y in poly[0]] for poly in polys]
    rings.sort(key=len, reverse=True)
    out = []
    for i, ring in enumerate(rings):
        small = simplify(ring)
        if len(small) < 4:
            if i:
                continue  # drop tiny islands, but never a whole country
            small = ring
        out.append([round(v, 2) for pt in small for v in pt])
    shapes.append({"id": code, "name": p["NAME"], "rings": out})

(ROOT / "assets/data/map.json").write_text(json.dumps(shapes, separators=(",", ":")), encoding="utf-8")
got = {s["id"] for s in shapes}
print("shapes", len(shapes), "countries without shape:", sorted(ids - got))
print("shapes without country data:", [s["name"] for s in shapes if s["id"] not in ids])
