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
import creature_grids as CG  # noqa: E402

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
    # zombie wizards
    "a": hexc("2a1736"), "A": hexc("46285a"), "i": hexc("6a4384"),
    "I": hexc("c9a24a"), "j": hexc("4c6646"), "J": hexc("7b9868"),
    "l": hexc("a9c48e"), "E": hexc("8cff5a"), "H": hexc("e6ffd2"),
    "K": hexc("1d1828"), "N": hexc("332846"), "R": hexc("4d4852"),
    "U": hexc("736d7a"), "w": hexc("d9d1b4"),
    "1": hexc("3f6a2e"), "2": hexc("6c9c44"),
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






def make_creature(name, rows, step_split=None):
    a = grid_to_image(rows)
    # Second frame: legs shuffle (lower quarter shifts by one pixel).
    n = len(rows)
    lower = max(1, n // 4)
    b_rows = shift_rows(rows, n - lower, n, 1)
    b = grid_to_image(b_rows)
    sheet([a, b]).save(os.path.join(OUT, name + ".png"))


# ---------------------------------------------------------------- forest tiles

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
    import env_art
    os.makedirs(OUT, exist_ok=True)
    make_hero()
    make_creature("acolyte", CG.ACOLYTE)
    make_creature("mage", CG.MAGE)
    make_creature("hulk", CG.HULK)
    make_creature("archmage", CG.ARCHMAGE)
    env_art.make_all(OUT)
    make_props()
    print("art written to", os.path.abspath(OUT))


if __name__ == "__main__":
    main()
