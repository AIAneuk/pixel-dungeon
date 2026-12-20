"""Forest environment art: mossy cobblestone, forest floor, dense canopy,
trees with hanging moss, ferns, flowers, ruins and gravestones.

Most of it is grown from small rules (with fixed seeds) instead of drawn by
hand, so there is lots of detail without lots of hand work.
"""
import math
import os
import random

from PIL import Image

OUTLINE = (12, 10, 16, 255)


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def mix(c1, c2, t):
    return tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)) + (255,)


def smooth_noise(x, y, seed, scale=4.0):
    """A cheap wavy noise in roughly -1..1 that tiles every 16 pixels."""
    r = random.Random(seed)
    v = 0.0
    for _ in range(4):
        fx = r.choice([1, 2, 3]) * 2 * math.pi / 16
        fy = r.choice([1, 2, 3]) * 2 * math.pi / 16
        ph = r.random() * 6.28
        v += math.sin(x * fx + y * fy + ph)
    return v / 4.0


def add_outline(img, color=OUTLINE):
    px = img.load()
    w, h = img.size
    filled = {(x, y) for x in range(w) for y in range(h) if px[x, y][3] > 0}
    for x in range(w):
        for y in range(h):
            if (x, y) in filled:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in filled:
                    px[x, y] = color
                    break


def mossify(img, seed, amount=0.5, colors=("2d4f22", "3f6a2e", "5a8a3a", "7fae4e")):
    """Grows moss on the upward-facing parts of a picture."""
    rnd = random.Random(seed)
    px = img.load()
    w, h = img.size
    cols = [hexc(c) for c in colors]
    for x in range(w):
        # Find the top surface in this column.
        for y in range(h):
            if px[x, y][3] > 0:
                n = smooth_noise(x, y, seed, 3.0)
                if n + amount > 0.35:
                    depth = 1 + int((n + amount) * 3) + rnd.randint(0, 1)
                    for d in range(depth):
                        if y + d < h and px[x, y + d][3] > 0:
                            px[x, y + d] = cols[min(3, max(0, 3 - d - (0 if rnd.random() < 0.6 else 1)))]
                    # Moss that drips down a little further.
                    if rnd.random() < 0.15:
                        for d in range(depth, depth + rnd.randint(2, 4)):
                            if y + d < h and px[x, y + d][3] > 0:
                                px[x, y + d] = cols[1]
                break
    # A few loose moss specks on the sides.
    for _ in range(int(w * h * 0.02 * (amount + 0.5))):
        x, y = rnd.randrange(w), rnd.randrange(h)
        if px[x, y][3] > 0 and px[x, y] != OUTLINE:
            px[x, y] = cols[rnd.randint(1, 2)]


# ------------------------------------------------------------------ tiles

def cobble_tile(seed, moss=0.0):
    """Cobblestones with dark mortar, light from the top-left, and moss."""
    rnd = random.Random(seed)
    size = 16
    pts = []
    for gy in range(3):
        for gx in range(3):
            pts.append((gx * 16 / 3 + rnd.uniform(1, 4.3), gy * 16 / 3 + rnd.uniform(1, 4.3)))
    stone_cols = [hexc(c) for c in ("4b4a54", "56545f", "605d66", "4f4c57", "5a5862")]
    stone_of = [rnd.choice(stone_cols) for _ in pts]
    moss_of = [rnd.random() < moss for _ in pts]
    img = Image.new("RGBA", (size, size))
    px = img.load()

    def wrapped(ax, ay, bx, by):
        dx = abs(ax - bx)
        dy = abs(ay - by)
        dx = min(dx, size - dx)
        dy = min(dy, size - dy)
        return math.hypot(dx, dy), dx, dy

    for y in range(size):
        for x in range(size):
            ds = sorted(((wrapped(x + 0.5, y + 0.5, p[0], p[1])[0], i) for i, p in enumerate(pts)))
            d1, i1 = ds[0]
            d2, _ = ds[1]
            edge = d2 - d1
            if edge < 1.1:
                c = hexc("1b1a20")
                if moss_of[i1] and rnd.random() < 0.7:
                    c = hexc("2c4a24")
                elif rnd.random() < 0.12:
                    c = hexc("26382a")  # grass in the cracks
            else:
                base = stone_of[i1]
                p = pts[i1]
                vy = (y + 0.5) - p[1]
                vx = (x + 0.5) - p[0]
                if vy > size / 2:
                    vy -= size
                if vy < -size / 2:
                    vy += size
                if vx > size / 2:
                    vx -= size
                if vx < -size / 2:
                    vx += size
                c = base
                if edge < 2.2 and (vy < -0.5 or vx < -0.8):
                    c = mix(base, hexc("8a8794"), 0.45)  # lit edge
                elif edge < 2.2 and (vy > 0.5 or vx > 0.8):
                    c = mix(base, hexc("1b1a20"), 0.45)  # shadow edge
                if rnd.random() < 0.06:
                    c = mix(c, hexc("8a8794"), 0.3)
                if moss_of[i1]:
                    n = smooth_noise(x, y, seed + i1, 3.0)
                    if n > 0.05:
                        c = hexc("3f6a2e") if n < 0.35 else hexc("5a8a3a")
                        if rnd.random() < 0.15:
                            c = hexc("7fae4e")
            px[x, y] = c
    return img


def floor_tile(seed):
    """Dark forest floor: moss, leaf litter, little grass blades."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (16, 16), hexc("1a271c"))
    px = img.load()
    for y in range(16):
        for x in range(16):
            n = smooth_noise(x, y, seed, 4.0)
            if n > 0.3:
                px[x, y] = hexc("213424")
            elif n < -0.4:
                px[x, y] = hexc("161f17")
    for _ in range(5):  # leaf litter
        x, y = rnd.randrange(16), rnd.randrange(16)
        c = rnd.choice(["4a3524", "5b3e22", "3e2c20", "6b4a2a"])
        px[x, y] = hexc(c)
        if rnd.random() < 0.5:
            px[(x + 1) % 16, y] = hexc(c)
    for _ in range(4):  # grass blades
        x, y = rnd.randrange(16), rnd.randrange(2, 16)
        c = rnd.choice(["2f4a2c", "3a5a32"])
        px[x, y] = hexc(c)
        px[x, y - 1] = hexc(c)
        if rnd.random() < 0.5:
            px[x, y - 2] = hexc("4a6e3a")
    for _ in range(2):  # pebbles
        x, y = rnd.randrange(16), rnd.randrange(16)
        px[x, y] = hexc("3c3b44")
    return img


def canopy_tile(seed):
    """Dense undergrowth and canopy: you cannot walk here."""
    rnd = random.Random(seed)
    img = Image.new("RGBA", (16, 16), hexc("0a120c"))
    px = img.load()
    cols = [hexc(c) for c in ("0f1d12", "15281a", "1c3522", "26452b")]
    for _ in range(22):
        cx, cy = rnd.uniform(0, 16), rnd.uniform(0, 16)
        rx, ry = rnd.uniform(1.6, 3.0), rnd.uniform(1.0, 2.0)
        shade = rnd.randint(0, 2)
        for y in range(16):
            for x in range(16):
                dx = min(abs(x - cx), 16 - abs(x - cx))
                dy = min(abs(y - cy), 16 - abs(y - cy))
                if (dx / rx) ** 2 + (dy / ry) ** 2 <= 1.0:
                    top = (y - cy) < -ry * 0.3
                    px[x, y] = cols[min(3, shade + (1 if top else 0))]
    return img


def make_tiles(out):
    """Tile sheet layout (16x16 each):
    0-3 forest floor, 4-7 cobblestone (more moss as the number grows),
    8-10 canopy, 11 cobble edge with lots of moss."""
    tiles = [floor_tile(100 + i) for i in range(4)]
    tiles += [cobble_tile(200 + i, moss) for i, moss in enumerate([0.1, 0.25, 0.4, 0.55])]
    tiles += [canopy_tile(300 + i) for i in range(3)]
    tiles.append(cobble_tile(250, 0.85))
    sheet = Image.new("RGBA", (16 * len(tiles), 16))
    for i, t in enumerate(tiles):
        sheet.paste(t, (i * 16, 0))
    sheet.save(os.path.join(out, "forest_tiles.png"))


# ------------------------------------------------------------------ trees

def make_tree(out, name, seed, w=36, h=56, trunk_h=16, pal=None):
    rnd = random.Random(seed)
    pal = [hexc(c) for c in (pal or ["0d1f15", "153020", "1f4529", "2d5f35", "3f7a3f"])]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    tx = w // 2
    # trunk with bark lines
    for y in range(h - trunk_h - 4, h - 1):
        half = 3 + (1 if y > h - 5 else 0) + (1 if y > h - 3 else 0)
        for x in range(tx - half, tx + half):
            c = hexc("2e2219") if x < tx - 1 else hexc("4a3526") if x < tx + 1 else hexc("3a2a1e")
            if rnd.random() < 0.12:
                c = hexc("241a13")
            px[x, y] = c
    for x in range(tx - 7, tx + 7):  # roots
        if rnd.random() < 0.8:
            px[x, h - 1] = hexc("2e2219")
    # canopy blobs
    cy0 = h - trunk_h - 14
    blobs = [(tx, cy0, 14)]
    for _ in range(9):
        blobs.append((tx + rnd.randint(-10, 10), cy0 + rnd.randint(-12, 8), rnd.randint(6, 10)))
    for (bx, by, r) in blobs:
        by = max(by, r + 1)  # keep the crown inside the picture
        bx = min(max(bx, r + 1), w - r - 1)
        for y in range(max(0, by - r), min(h, by + r)):
            for x in range(max(0, bx - r), min(w, bx + r)):
                d = math.hypot(x - bx, y - by)
                if d <= r - rnd.random() * 1.6:
                    rel = (y - by) / r
                    shade = 2
                    if rel < -0.35 and (x - bx) < r * 0.3:
                        shade = 3
                    if rel < -0.6:
                        shade = 4
                    if rel > 0.45:
                        shade = 1
                    if rel > 0.7:
                        shade = 0
                    px[x, y] = pal[shade]
    # leaf clusters for texture
    for _ in range(60):
        x, y = rnd.randrange(w), rnd.randrange(h - trunk_h)
        if px[x, y][3] and px[x, y] not in (pal[0],):
            px[x, y] = pal[min(4, pal.index(px[x, y]) + 1)] if px[x, y] in pal else px[x, y]
    # hanging moss from the bottom of the canopy
    for x in range(w):
        bottom = None
        for y in range(h - trunk_h, 0, -1):
            if px[x, y][3] and px[x, y] in pal:
                bottom = y
                break
        if bottom and rnd.random() < 0.3:
            for d in range(1, rnd.randint(3, 7)):
                if bottom + d < h and px[x, bottom + d][3] == 0:
                    px[x, bottom + d] = hexc("6f7f5a") if d % 2 else hexc("586a48")
    add_outline(img)
    # moss on the trunk's base
    for y in range(h - 6, h - 1):
        for x in range(tx - 5, tx + 5):
            if px[x, y][3] and px[x, y] != OUTLINE and rnd.random() < 0.35:
                px[x, y] = hexc("3f6a2e")
    img.save(os.path.join(out, name + ".png"))


# ------------------------------------------------------------------ props

def shape_image(w, h, fill_fn):
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for y in range(h):
        for x in range(w):
            c = fill_fn(x, y)
            if c:
                px[x, y] = c
    return img


def make_pillar(out, name, seed, h=30, broken=True):
    rnd = random.Random(seed)
    w = 14
    top_cut = [rnd.randint(0, 6) if broken else 0 for _ in range(w)]

    def f(x, y):
        if x < 1 or x > w - 2:
            return None
        if y < top_cut[x] + (3 if x in (1, w - 2) else 0):
            return None
        if y >= h - 3:  # base
            return hexc("4f4c57") if x < w // 2 else hexc("3c3a44")
        shade = ["3c3a44", "4f4c57", "605d66", "6e6b75", "605d66", "56545f",
                 "4f4c57", "4b4a54", "45434d", "3c3a44", "35333c", "302e36"][min(11, x - 1)]
        c = hexc(shade)
        if (y + (x // 4)) % 9 == 0:
            c = mix(c, hexc("1b1a20"), 0.5)  # stone block seam
        return c

    img = shape_image(w, h, f)
    px = img.load()
    for _ in range(3):  # cracks
        x, y = rnd.randrange(3, w - 3), rnd.randrange(6, h - 6)
        for i in range(4):
            if px[x, y][3]:
                px[x, y] = hexc("1b1a20")
            x += rnd.choice([-1, 0, 1])
            y += 1
    mossify(img, seed, 0.55)
    add_outline(img)
    img.save(os.path.join(out, name + ".png"))


def make_ruin_wall(out, name, seed):
    rnd = random.Random(seed)
    w, h = 32, 20
    cob = cobble_tile(seed, 0.3)
    tops = []
    t = rnd.randint(2, 5)
    for x in range(w):
        t = max(0, min(9, t + rnd.choice([-1, 0, 0, 1])))
        tops.append(t)

    def f(x, y):
        if y < tops[x]:
            return None
        c = cob.getpixel((x % 16, y % 16))
        if y >= h - 2:
            c = mix(c, hexc("1b1a20"), 0.4)
        return c

    img = shape_image(w, h, f)
    mossify(img, seed, 0.7)
    # ivy creeping up
    px = img.load()
    for _ in range(3):
        x = rnd.randrange(2, w - 2)
        for y in range(h - 1, rnd.randrange(3, 12), -1):
            if px[x, y][3]:
                px[x, y] = hexc("3f6a2e") if y % 2 else hexc("5a8a3a")
            x = max(0, min(w - 1, x + rnd.choice([-1, 0, 0, 1])))
    add_outline(img)
    img.save(os.path.join(out, name + ".png"))


def make_gravestone(out, name, seed):
    w, h = 12, 16

    def f(x, y):
        cx = (w - 1) / 2
        if y < 4:
            if math.hypot(x - cx, (y - 4) * 1.2) > 5.2:
                return None
        if x < 1 or x > w - 2:
            return None
        c = hexc("5a5862") if x < cx else hexc("4b4a54")
        if x == 1 or y == 0:
            c = hexc("6e6b75")
        if (x == int(cx) or x == int(cx) + 1) and 4 <= y <= 10:
            c = hexc("2a2830")  # carved cross
        if 6 <= y <= 7 and 3 <= x <= w - 4:
            c = hexc("2a2830")
        if y >= h - 2:
            c = hexc("3a3842")
        return c

    img = shape_image(w, h, f)
    mossify(img, seed, 0.6)
    add_outline(img)
    img.save(os.path.join(out, name + ".png"))


def make_rune_stone(out, name, seed, lit):
    w, h = 10, 16

    def f(x, y):
        if y < 2 and (x < 3 or x > 6):
            return None
        if x < 1 or x > w - 2:
            return None
        c = hexc("46434e") if x < 5 else hexc("3a3842")
        if x in (4, 5) and y in (4, 5, 6, 8, 9, 11) or (y == 7 and x in (3, 6)):
            c = hexc("c48cff") if lit else hexc("2a2830")
        return c

    img = shape_image(w, h, f)
    mossify(img, seed, 0.3)
    add_outline(img)
    img.save(os.path.join(out, name + ".png"))


def make_log(out, name, seed):
    rnd = random.Random(seed)
    w, h = 30, 10

    def f(x, y):
        if y < 2 or y > 8:
            return None
        if x == 0 or x == w - 1:
            return None
        if x < 3:  # cut end with rings
            return hexc("8a6a4a") if (x + y) % 3 else hexc("5e4330")
        c = hexc("3a2a1e") if y > 6 else hexc("4a3526") if y > 3 else hexc("5b4330")
        if rnd.random() < 0.1:
            c = hexc("2e2219")
        return c

    img = shape_image(w, h, f)
    mossify(img, seed, 0.8)
    px = img.load()
    for _ in range(3):  # little mushrooms on the log
        x = rnd.randrange(6, w - 3)
        px[x, 1] = hexc("d9c9a4")
        px[x + 1, 1] = hexc("c94c3a")
        px[x, 0] = hexc("c94c3a")
    add_outline(img)
    img.save(os.path.join(out, name + ".png"))


def make_fern(out, name, seed, pal=("2d5f35", "3f7a3f", "5a9a4a")):
    rnd = random.Random(seed)
    w, h = 18, 12
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    cx, by = w // 2, h - 1
    for i, ang in enumerate([-2.6, -2.1, -1.6, -1.05, -0.55]):
        length = rnd.uniform(7, 10)
        for t in range(int(length)):
            a = ang + t * 0.06 * (1 if ang < -1.57 else -1)
            x = int(cx + math.cos(a) * t)
            y = int(by + math.sin(a) * t * 0.9)
            if 0 <= x < w and 0 <= y < h:
                px[x, y] = hexc(pal[1])
                # little leaflets on both sides
                for side in (-1, 1):
                    lx, ly = x + side * (1 if abs(math.cos(a)) < 0.7 else 0), y + side * (1 if abs(math.cos(a)) >= 0.7 else 0)
                    if 0 <= lx < w and 0 <= ly < h and t % 2 == 0 and t < length - 1:
                        px[lx, ly] = hexc(pal[2] if side < 0 else pal[0])
    add_outline(img, hexc("0a120c"))
    img.save(os.path.join(out, name + ".png"))


def make_tallgrass(out, name, seed):
    rnd = random.Random(seed)
    w, h = 12, 10
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for i in range(7):
        x = rnd.randrange(1, w - 1)
        top = rnd.randrange(1, 6)
        lean = rnd.choice([-1, 0, 1])
        for y in range(h - 1, top, -1):
            xx = x + (lean if y < (h + top) // 2 else 0)
            if 0 <= xx < w:
                px[xx, y] = hexc("2f4a2c") if y > h - 4 else hexc("4a6e3a") if y > top + 2 else hexc("6c8f4a")
    img.save(os.path.join(out, name + ".png"))


def make_flowers(out, name, seed, petal, centre):
    rnd = random.Random(seed)
    w, h = 12, 9
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for i in range(4):
        x = rnd.randrange(2, w - 2)
        top = rnd.randrange(1, 4)
        for y in range(top + 1, h):
            px[x, y] = hexc("3a5a32")
        px[x, top] = hexc(centre)
        for dx, dy in ((1, 0), (-1, 0), (0, -1)):
            if 0 <= x + dx < w and 0 <= top + dy < h:
                px[x + dx, top + dy] = hexc(petal)
    img.save(os.path.join(out, name + ".png"))


def make_moss_clump(out, name, seed):
    w, h = 14, 7

    def f(x, y):
        d = ((x - 6.5) / 7.0) ** 2 + ((y - 6) / 6.0) ** 2
        if d > 1.0:
            return None
        n = smooth_noise(x, y, seed, 3)
        return hexc("5a8a3a") if y < 3 + n * 2 else hexc("3f6a2e") if y < 5 else hexc("2d4f22")

    img = shape_image(w, h, f)
    add_outline(img, hexc("0a120c"))
    img.save(os.path.join(out, name + ".png"))


def make_skull_bolt(out):
    """The green spell the Grave Mages throw."""
    w, h = 12, 8
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    for x in range(0, 6):  # trail
        for y in range(3, 5):
            if (x + y) % 2 == 0 or x > 3:
                px[x, y] = hexc("3f8a2e" if x < 3 else "6cd444")
    skull = [
        "..EEE.",
        ".EHHHE",
        ".HxHxH",
        ".HHHHH",
        "..HxH.",
    ]
    cols = {"E": hexc("8cff5a"), "H": hexc("e6ffd2"), "x": hexc("1a3a10")}
    for y, row in enumerate(skull):
        for x, ch in enumerate(row):
            if ch in cols:
                px[5 + x, y + 1] = cols[ch]
    img.save(os.path.join(out, "hexbolt.png"))


def make_all(out):
    make_tiles(out)
    make_tree(out, "tree_a", 1)
    make_tree(out, "tree_b", 2, pal=["0b1c14", "12291c", "1b3e28", "285634", "3a6e3c"])
    make_tree(out, "tree_c", 3, w=30, h=48, trunk_h=13, pal=["0f2016", "172f1f", "22432a", "305c36", "467a44"])
    make_tree(out, "tree_d", 4, w=44, h=64, trunk_h=18, pal=["0a1912", "10241a", "193a25", "245030", "336a3a"])
    make_pillar(out, "pillar_a", 11)
    make_pillar(out, "pillar_b", 12, h=22)
    make_ruin_wall(out, "ruin_wall", 13)
    make_gravestone(out, "grave_a", 14)
    make_gravestone(out, "grave_b", 15)
    make_rune_stone(out, "rune_stone", 16, True)
    make_log(out, "log", 17)
    make_fern(out, "fern_a", 18)
    make_fern(out, "fern_b", 19, pal=("244d2c", "356a36", "4f8a44"))
    make_tallgrass(out, "tallgrass_a", 20)
    make_tallgrass(out, "tallgrass_b", 21)
    make_flowers(out, "flowers_purple", 22, "9b6ad1", "f2d36b")
    make_flowers(out, "flowers_white", 23, "e8e4dc", "f2d36b")
    make_moss_clump(out, "moss_clump", 24)
    make_skull_bolt(out)
