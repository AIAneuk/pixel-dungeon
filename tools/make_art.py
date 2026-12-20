"""Makes Lanternfall's placeholder pixel art as PNG files in art/.

Run:  python3 tools/make_art.py
Each sprite is a text grid; every letter is one pixel. A dark outline is
added automatically around every shape. When a bought art pack arrives,
its PNGs simply replace the ones made here.
"""
import os
import random
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from hero_grid import HERO  # noqa: E402

OUT = os.path.join(os.path.dirname(__file__), "..", "art")
OUTLINE = (12, 10, 16, 255)


def hexc(h, a=255):
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


PAL = {
    # hero
    "G": hexc("1c3f26"), "g": hexc("2c6034"), "L": hexc("4b8b42"),
    "h": hexc("0b140e"), "s": hexc("d6a57c"), "S": hexc("9c6a4c"),
    "e": hexc("f4f0c8"), "m": hexc("8d95a3"), "M": hexc("e2e6ee"),
    "D": hexc("5d6474"), "b": hexc("4a3226"), "B": hexc("7a5638"),
    "y": hexc("ffd166"), "Y": hexc("fff3c4"), "W": hexc("6b4a2f"),
    "p": hexc("2a2630"), "P": hexc("3b2a22"),
    # creatures
    "t": hexc("3d2b1f"), "T": hexc("5e4330"), "u": hexc("7d5c40"),
    "o": hexc("c94c3a"), "O": hexc("ff8a5c"), "v": hexc("6d7a3a"),
    "V": hexc("9aa84e"), "c": hexc("2e3b2a"), "C": hexc("47593d"),
    "x": hexc("1a1512"), "z": hexc("b8e0ff"), "Z": hexc("e8fbff"),
    "q": hexc("8a2b3a"), "Q": hexc("d94a5c"), "n": hexc("dcd2b8"),
    "f": hexc("f7c85a"), "F": hexc("fff0b0"), "r": hexc("a33b2a"),
    "k": OUTLINE,
}


def grid_to_image(rows, outline=True):
    h = len(rows)
    w = max(len(r) for r in rows)
    pad = 1 if outline else 0
    img = Image.new("RGBA", (w + pad * 2, h + pad * 2), (0, 0, 0, 0))
    px = img.load()
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch in PAL:
                px[x + pad, y + pad] = PAL[ch]
    if outline:
        add_outline(img)
    return img


def add_outline(img):
    px = img.load()
    w, h = img.size
    filled = {(x, y) for x in range(w) for y in range(h) if px[x, y][3] > 0}
    for x in range(w):
        for y in range(h):
            if (x, y) in filled:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if (x + dx, y + dy) in filled:
                    px[x, y] = OUTLINE
                    break


def sheet(frames):
    w = max(f.size[0] for f in frames)
    h = max(f.size[1] for f in frames)
    out = Image.new("RGBA", (w * len(frames), h), (0, 0, 0, 0))
    for i, f in enumerate(frames):
        out.paste(f, (i * w + (w - f.size[0]) // 2, h - f.size[1]))
    return out


def shift_rows(rows, start, end, dx):
    """Moves a block of rows sideways (used for walking legs and cloak sway)."""
    out = list(rows)
    for y in range(start, min(end, len(rows))):
        r = rows[y]
        if dx > 0:
            out[y] = ("." * dx + r)[: len(r)]
        elif dx < 0:
            out[y] = (r[-dx:] + "." * -dx)
    return out


def bob(rows, dy):
    """Moves the whole picture up by dy rows (for breathing)."""
    if dy <= 0:
        return rows
    w = len(rows[0])
    return rows[dy:] + ["." * w] * dy


def legs(rows, leg_rows, left_dx, right_dx, split):
    """Moves the left and right legs separately to make walking frames."""
    out = list(rows)
    for y in leg_rows:
        r = rows[y]
        left = r[:split]
        right = r[split:]
        left = shift_str(left, left_dx)
        right = shift_str(right, right_dx)
        out[y] = left + right
    return out


def shift_str(s, dx):
    if dx > 0:
        return ("." * dx + s)[: len(s)]
    if dx < 0:
        return s[-dx:] + "." * -dx
    return s


def make_hero():
    idle0 = HERO
    idle1 = HERO[:5] + shift_rows(HERO[5:24], 0, 0, 0)  # same; breathing below
    idle1 = bob(HERO[:24], 0) + HERO[24:]
    # breathing: move the top part down one pixel
    idle1 = ["." * len(HERO[0])] + HERO[:23] + HERO[24:]
    leg_rows = range(25, 30)
    walk = []
    for l, r, sway in ((-1, 1, 0), (0, 0, 1), (1, -1, 0), (0, 0, -1)):
        f = legs(HERO, leg_rows, l, r, 11)
        if sway:
            f = shift_rows(f, 19, 25, sway)
        walk.append(f)
    frames = [grid_to_image(g) for g in [idle0, idle1] + walk]
    sheet(frames).save(os.path.join(OUT, "hero.png"))


# ---------------------------------------------------------------- creatures

HOLLOW = [  # twig-wraith (chaser)
    "....t...t.....",
    "....tt.tt.....",
    ".....tTTt.....",
    "....tTTTTt....",
    "....TxOTxT....",
    "....TTTTTT....",
    ".....TxxT.....",
    "...t.tTTt.t...",
    "..t.tTuuTt.t..",
    "...ttTuuTtt...",
    ".....TuuT.....",
    ".....tTTt.....",
    "....tt..tt....",
    "....t....t....",
    "...tt....tt...",
]

SPITTER = [  # thorn goblin that spits barbs (shooter)
    "....VV..VV....",
    ".....VvvV.....",
    "....vvvvvv....",
    "...vvOvvOvv...",
    "..Vvvvvvvvv...",
    "...vvnnnnv....",
    "....vvvvv.....",
    "...cCCCCCc....",
    "..vcCcCCcCv...",
    "..v.cCCCc.v...",
    ".....cCCc.....",
    "....cc..cc....",
    "....vv..vv....",
]

BOAR = [  # bramble boar (charger)
    "......t.t.t.t.t.......",
    ".....tTtTtTtTtTt......",
    "...ttTTTTTTTTTTTt.....",
    "..tTTuTTTTTTTTTTTt....",
    ".tTTuuTTTTTTTTTTTTtt..",
    "tTTTTTTTTTTTTTTTTTOTt.",
    "tTTTTTTTTTTTTTTTTTTTTn",
    ".tTTTTTTTTTTTTTTTTuuun",
    "..tTTTTTTTTTTTTTTTTuu.",
    "...TTTt...TTTt..TTt...",
    "...TT.....TT....TT....",
    "...tt.....tt....tt....",
]

STAG = [  # the Rotwood Stag, boss of the level set (side view, facing right)
    "....................t..t....t.....",
    "...................tt..tt..tt.....",
    "....................tt.tt.tt..t...",
    ".....................ttCttt..tt...",
    "......................tCt.ttt.....",
    "......................tttt.t......",
    ".......................tTTt.......",
    "......................tTTTTt......",
    ".....................tTTTTOTt.....",
    ".....................tTTTTTTTTt...",
    "......................tTTTTTTTTx..",
    "......................tTTTTuuun...",
    ".....................tTTTTt.......",
    "....................tCTTTt........",
    "..........ccccc....tCCTTTt........",
    "....ccccccCCCCCccctCCCTTt.........",
    "...cCCCCCCVCCCCCCCCCCTTTt.........",
    "..tTTCCCCCCCCCVCCCCCTTTTt.........",
    ".tTTTTTCCCCCCCCCCCTTTTTTt.........",
    ".tTTTTTTTTTTTTTTTTTTTTTt..........",
    ".tTTTTTTTTuuuuuuuTTTTTTt..........",
    ".tTTTTTTTuuuuuuuuuTTTTt...........",
    "..tTTTTTTTTTTTTTTTTTTt............",
    "..tTTt.tTTt.....tTTt.tTt..........",
    "..tTTt.tTTt.....tTTt.tTt..........",
    "..tTt..tTt......tTt..tTt..........",
    "..tTt..tTt......tTt..tTt..........",
    "..tTt..tTt......tTt..tTt..........",
    "..xxx..xxx......xxx..xxx..........",
]


def make_creature(name, rows, step_split=None):
    a = grid_to_image(rows)
    # Second frame: legs shuffle (lower quarter shifts by one pixel).
    n = len(rows)
    lower = max(1, n // 4)
    b_rows = shift_rows(rows, n - lower, n, 1)
    b = grid_to_image(b_rows)
    sheet([a, b]).save(os.path.join(OUT, name + ".png"))


# ---------------------------------------------------------------- forest tiles

def noise_tile(base, specks, seed, size=16, bottom_shadow=None):
    rnd = random.Random(seed)
    img = Image.new("RGBA", (size, size), hexc(base))
    px = img.load()
    for color, count in specks:
        for _ in range(count):
            x, y = rnd.randrange(size), rnd.randrange(size)
            px[x, y] = hexc(color)
    if bottom_shadow:
        for x in range(size):
            px[x, size - 1] = hexc(bottom_shadow)
    return img


def grass_tufts(img, seed, color):
    rnd = random.Random(seed)
    px = img.load()
    for _ in range(3):
        x, y = rnd.randrange(1, 15), rnd.randrange(3, 15)
        px[x, y] = hexc(color)
        px[x, y - 1] = hexc(color)
        if x + 1 < 16:
            px[x + 1, y] = hexc(color)
    return img


def make_tiles():
    tiles = []
    for i in range(3):  # dark grass
        t = noise_tile("1b2a1e", [("213425", 30), ("152118", 20), ("2b3f2a", 6)], 10 + i)
        tiles.append(grass_tufts(t, 20 + i, "2f4a2c"))
    for i in range(2):  # dirt path
        tiles.append(noise_tile("2e261e", [("3a3026", 26), ("241d17", 18), ("4a3c2c", 4)], 30 + i))
    # dense forest (impassable): dark leaves
    leaf = noise_tile("0f1a12", [("16251a", 50), ("0a120c", 30), ("1f3322", 12)], 40)
    tiles.append(leaf)
    leaf2 = noise_tile("0f1a12", [("16251a", 50), ("0a120c", 30), ("1f3322", 12)], 41)
    tiles.append(leaf2)
    out = Image.new("RGBA", (16 * len(tiles), 16))
    for i, t in enumerate(tiles):
        out.paste(t, (i * 16, 0))
    out.save(os.path.join(OUT, "forest_tiles.png"))


def make_tree(name, seed, w=32, h=48, trunk_h=14, palette=None):
    rnd = random.Random(seed)
    pal = palette or ["10241a", "18331f", "224a2a", "2f6034"]
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()
    # trunk
    tx = w // 2
    for y in range(h - trunk_h, h - 1):
        for x in range(tx - 3, tx + 3):
            px[x, y] = hexc("3a2a1e" if x < tx else "4d3826")
    for x in range(tx - 5, tx + 5):  # roots
        px[x, h - 2] = hexc("3a2a1e")
    # canopy: overlapping blobs, darker at the bottom
    blobs = [(tx, h - trunk_h - 12, 12)]
    for _ in range(6):
        blobs.append((tx + rnd.randint(-8, 8), h - trunk_h - 12 + rnd.randint(-10, 6), rnd.randint(6, 9)))
    for (bx, by, r) in blobs:
        for y in range(max(0, by - r), min(h, by + r)):
            for x in range(max(0, bx - r), min(w, bx + r)):
                d = ((x - bx) ** 2 + (y - by) ** 2) ** 0.5
                if d <= r - rnd.random() * 1.5:
                    shade = 1 + (1 if (y - by) < -r * 0.3 and (x - bx) < 0 else 0)
                    shade = shade + (1 if d < r * 0.4 and y < by else 0)
                    if y > by + r * 0.5:
                        shade = 0
                    px[x, y] = hexc(pal[min(shade, 3)])
    # a few highlight leaves
    for _ in range(25):
        x, y = rnd.randrange(w), rnd.randrange(h - trunk_h)
        if px[x, y][3] and px[x, y] != hexc(pal[0]):
            px[x, y] = hexc(pal[3])
    add_outline(img)
    img.save(os.path.join(OUT, name + ".png"))


def make_props():
    props = {
        "bush": [
            "...ccC.Cc....",
            "..cCCCCCCCc..",
            ".cCCVCCCCCCc.",
            "cCCCCCCVCCCCc",
            "cCCCCCCCCCCCc",
            ".cccccccccc..",
        ],
        "rock": [
            "...DDmm...",
            "..DmmmMm..",
            ".DDmmmmmm.",
            "DDDDmmmmmD",
            ".DDDDDDDD.",
        ],
        "mushroom": [
            ".zzzz.",
            "zZzzZz",
            "zzzzzz",
            "..nn..",
            "..nn..",
        ],
        "stump": [
            "..TuuuuT..",
            ".TuTTTTuT.",
            ".tTTTTTTt.",
            ".tTTTTTTt.",
            "ttTt..tTtt",
        ],
        "campfire_unlit": [
            "..........",
            "..........",
            "..........",
            "..........",
            "..........",
            "..t....t..",
            "...tTTt...",
            "..tTTTTt..",
            ".mm.tt.mm.",
            "mDmmmmmmDm",
        ],
        "campfire_lit": [
            "....f.....",
            "...fOf..f.",
            "..fOFOf.f.",
            "..OFFFOfO.",
            ".fOFFFFOf.",
            ".rOFFFFOr.",
            "..rOtTOr..",
            "..tTTTTt..",
            ".mm.tt.mm.",
            "mDmmmmmmDm",
        ],
        "barb": [
            "..V...",
            ".VvV..",
            "VvVvVV",
            ".VvV..",
            "..V...",
        ],
        "potion": [
            "..PP..",
            "..BB..",
            "..mm..",
            ".QQQQ.",
            "QQZQQQ",
            "QQQQQQ",
            ".qqqq.",
        ],
        "oil": [
            "..PP..",
            ".mmmm.",
            ".mffm.",
            "mfFffm",
            "mffffm",
            ".mmmm.",
        ],
        "waystone_dark": [
            "..DDD...",
            ".DmmmD..",
            ".DmDmD..",
            ".DmmmmD.",
            ".DmDmmD.",
            ".DmmmmD.",
            ".DmmDmD.",
            ".DmmmmD.",
            ".DmDmmD.",
            "DDmmmmmD",
            "DDDDDDDD",
        ],
        "waystone_lit": [
            "..DDD...",
            ".DmfmD..",
            ".DmFmD..",
            ".DmffmD.",
            ".DmFfmD.",
            ".DmffmD.",
            ".DmfFmD.",
            ".DmffmD.",
            ".DmFfmD.",
            "DDmmmmmD",
            "DDDDDDDD",
        ],
    }
    for name, rows in props.items():
        grid_to_image(rows).save(os.path.join(OUT, name + ".png"))


def main():
    os.makedirs(OUT, exist_ok=True)
    make_hero()
    make_creature("hollow", HOLLOW)
    make_creature("spitter", SPITTER)
    make_creature("boar", BOAR)
    make_creature("stag", STAG)
    make_tiles()
    make_tree("tree_a", 1)
    make_tree("tree_b", 2, palette=["0e2218", "153023", "1f4630", "2c5d3c"])
    make_tree("tree_c", 3, w=28, h=44, trunk_h=12, palette=["14251a", "1d3522", "2a4a2a", "3b6634"])
    make_props()
    print("art written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
