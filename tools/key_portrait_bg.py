"""Remove the flat dark background of the mascot portraits (IRIS / LYCORIS).

The Codex outputs are opaque (background ~#0c0e11). The IRIS zone draws the
character popping out of its hexagon frame (IrisPortrait), which needs a
transparent background. This flood-fills the background from the image border
(colour distance < HARD to the border's mean colour), plus enclosed background
pockets (between petals) that are large and away from the eye (the pupil has
the same colour as the background), and writes RGBA PNGs in place with a soft
1-2 px edge.

    python -I tools/key_portrait_bg.py assets/iris/*.png assets/agents/lycoris/*.png
Idempotent: an image that already has transparency is skipped.
"""
import sys
from collections import deque
from PIL import Image

HARD = 10.0          # distance to the background colour counted as background
SOFT = 26.0          # edge pixels fade between HARD and SOFT
POCKET_MIN = 600     # enclosed background pockets smaller than this stay opaque
EYE = (0.5, 0.38)    # eye centre (fraction of w, h): pockets near it are the pupil
EYE_R = 0.09         # ... within this fraction of the width


def key(path):
    im = Image.open(path)
    if im.mode == "RGBA" and im.getchannel("A").getextrema()[0] < 255:
        print("skip (already has alpha):", path)
        return
    im = im.convert("RGB")
    w, h = im.size
    px = im.load()
    border = [px[x, 0] for x in range(w)] + [px[x, h - 1] for x in range(w)] + \
        [px[0, y] for y in range(h)] + [px[w - 1, y] for y in range(h)]
    bg = tuple(sum(c[i] for c in border) / len(border) for i in range(3))

    def dist(c):
        return ((c[0] - bg[0]) ** 2 + (c[1] - bg[1]) ** 2 + (c[2] - bg[2]) ** 2) ** 0.5

    d = [[dist(px[x, y]) for x in range(w)] for y in range(h)]
    region = [[0] * w for _ in range(h)]   # 0 unknown, 1 background, 2 kept pocket
    # 1. flood from the border
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if d[y][x] < HARD and not region[y][x]:
                region[y][x] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if d[y][x] < HARD and not region[y][x]:
                region[y][x] = 1
                q.append((x, y))
    _flood(q, region, d, w, h, 1)
    # 2. enclosed pockets
    ex, ey, er = EYE[0] * w, EYE[1] * h, EYE_R * w
    for y in range(h):
        for x in range(w):
            if region[y][x] or d[y][x] >= HARD:
                continue
            pts = _collect(x, y, region, d, w, h)
            cx = sum(p[0] for p in pts) / len(pts)
            cy = sum(p[1] for p in pts) / len(pts)
            near_eye = ((cx - ex) ** 2 + (cy - ey) ** 2) ** 0.5 < er
            mark = 1 if len(pts) >= POCKET_MIN and not near_eye else 2
            for p in pts:
                region[p[1]][p[0]] = mark
    # 3. alpha: background 0, a soft ring next to it, the rest opaque
    out = Image.new("RGBA", (w, h))
    op = out.load()
    for y in range(h):
        for x in range(w):
            r, g, b = px[x, y]
            if region[y][x] == 1:
                a = 0
            else:
                near = False
                for dy in (-2, -1, 0, 1, 2):
                    for dx in (-2, -1, 0, 1, 2):
                        xx, yy = x + dx, y + dy
                        if 0 <= xx < w and 0 <= yy < h and region[yy][xx] == 1:
                            near = True
                            break
                    if near:
                        break
                a = 255
                if near:
                    t = (d[y][x] - HARD) / (SOFT - HARD)
                    a = int(255 * max(0.0, min(1.0, t)) ** 0.8)
            op[x, y] = (r, g, b, a)
    out.save(path)
    print("keyed:", path, "bg", tuple(round(v) for v in bg))


def _flood(q, region, d, w, h, mark):
    while q:
        x, y = q.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < w and 0 <= ny < h and not region[ny][nx] and d[ny][nx] < HARD:
                region[ny][nx] = mark
                q.append((nx, ny))


def _collect(x, y, region, d, w, h):
    seen = {(x, y)}
    q = deque([(x, y)])
    region[y][x] = 3
    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx + 1, cy), (cx - 1, cy), (cx, cy + 1), (cx, cy - 1)):
            if 0 <= nx < w and 0 <= ny < h and not region[ny][nx] and d[ny][nx] < HARD:
                region[ny][nx] = 3
                seen.add((nx, ny))
                q.append((nx, ny))
    return list(seen)


if __name__ == "__main__":
    for p in sys.argv[1:]:
        key(p)
