"""Genera el tileset original de las arenas de Nexus Arena.

Uso:  python tools/arena/generate_tileset.py
Salida: art/arena/nexus_tileset.png (atlas 8x3; se dibuja a 32x32 px de
arte y se amplia x2 a tiles de 64x64, la misma densidad de pixel que los
personajes).

El arte es 100% procedural y original: losas de piedra pizarra con
juntas, conductos de energia cian (el "Nexo") y acentos violeta.
Las coordenadas del atlas deben coincidir con las constantes de
scripts/arena/ArenaMap.gd y con art/arena/nexus_tileset.tres.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

T = 32
COLS, ROWS = 8, 3
OUT = Path(__file__).resolve().parents[2] / "art" / "arena" / "nexus_tileset.png"

# Paleta
SLATE = (38, 40, 58)
SLATE_HI = (52, 55, 78)
SLATE_LO = (27, 28, 42)
MORTAR = (18, 18, 28)
WALL_TOP = (64, 68, 98)
WALL_TOP_HI = (88, 93, 130)
WALL_FACE = (30, 31, 48)
WALL_FACE_LO = (20, 20, 33)
CYAN = (79, 240, 255)
CYAN_DIM = (34, 120, 150)
VIOLET = (150, 90, 230)
VIOLET_DIM = (80, 50, 130)
RED = (255, 90, 100)
RED_DIM = (130, 40, 55)
PIT = (8, 7, 14)
FIRE = (255, 170, 60)
FIRE_HI = (255, 235, 150)
METAL = (78, 82, 96)
METAL_LO = (44, 46, 58)


def tile():
    return Image.new("RGBA", (T, T), (0, 0, 0, 0))


def noise(img, rng, amount, strength, area=None):
    px = img.load()
    x0, y0, x1, y1 = area or (0, 0, T, T)
    for _ in range(amount):
        x, y = rng.randrange(x0, x1), rng.randrange(y0, y1)
        r, g, b, a = px[x, y]
        if a == 0:
            continue
        d = rng.randint(-strength, strength)
        px[x, y] = (max(0, min(255, r + d)), max(0, min(255, g + d)), max(0, min(255, b + d)), a)


def slab(draw, x0, y0, x1, y1, base, hi, lo):
    draw.rectangle([x0, y0, x1, y1], fill=base)
    draw.line([x0, y0, x1, y0], fill=hi)
    draw.line([x0, y0, x0, y1], fill=hi)
    draw.line([x0 + 1, y1, x1, y1], fill=lo)
    draw.line([x1, y0 + 1, x1, y1], fill=lo)


def floor_tile(seed, layout):
    rng = random.Random(seed)
    img = tile()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, T - 1, T - 1], fill=MORTAR)
    for (x0, y0, x1, y1) in layout:
        shade = rng.randint(-4, 4)
        base = tuple(c + shade for c in SLATE)
        slab(d, x0, y0, x1 - 1, y1 - 1, base, SLATE_HI, SLATE_LO)
    noise(img, rng, 120, 5)
    return img


FLOOR_LAYOUTS = [
    [(0, 0, 16, 16), (16, 0, 32, 16), (0, 16, 16, 32), (16, 16, 32, 32)],
    [(0, 0, 32, 12), (0, 12, 20, 32), (20, 12, 32, 32)],
    [(0, 0, 10, 32), (10, 0, 32, 18), (10, 18, 32, 32)],
    [(0, 0, 20, 20), (20, 0, 32, 20), (0, 20, 32, 32)],
]


def cracked_floor():
    img = floor_tile(99, FLOOR_LAYOUTS[0])
    d = ImageDraw.Draw(img)
    pts = [(5, 3), (10, 9), (9, 15), (15, 19), (22, 21), (27, 28)]
    d.line(pts, fill=MORTAR, width=1)
    d.line([(10, 9), (15, 7)], fill=MORTAR)
    d.line([(15, 19), (13, 26)], fill=MORTAR)
    return img


def grate():
    img = floor_tile(7, FLOOR_LAYOUTS[0])
    d = ImageDraw.Draw(img)
    d.rectangle([4, 4, 27, 27], fill=METAL_LO, outline=METAL)
    for i in range(7, 27, 4):
        d.line([i, 5, i, 26], fill=PIT)
    d.line([4, 4, 27, 4], fill=(110, 115, 132))
    # brillo de energia bajo la rejilla
    for i in range(7, 27, 4):
        d.point((i, 16), fill=CYAN_DIM)
    return img


def spawn_pad(color, dim):
    img = tile()
    d = ImageDraw.Draw(img)
    c = (T - 1) / 2
    hexa = [(c + 14 * math.cos(math.radians(a)), c + 14 * math.sin(math.radians(a))) for a in range(30, 390, 60)]
    inner = [(c + 9 * math.cos(math.radians(a)), c + 9 * math.sin(math.radians(a))) for a in range(30, 390, 60)]
    d.polygon(hexa, fill=dim + (110,), outline=color + (255,))
    d.polygon(inner, outline=color + (200,))
    d.ellipse([c - 2, c - 2, c + 2, c + 2], fill=color + (255,))
    return img


def wall_top():
    rng = random.Random(11)
    img = tile()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, T - 1, T - 1], fill=WALL_FACE_LO)
    slab(d, 0, 0, 15, 15, WALL_TOP, WALL_TOP_HI, WALL_FACE)
    slab(d, 16, 0, 31, 15, WALL_TOP, WALL_TOP_HI, WALL_FACE)
    slab(d, 0, 16, 31, 31, WALL_TOP, WALL_TOP_HI, WALL_FACE)
    d.rectangle([13, 20, 18, 27], fill=VIOLET_DIM)
    d.point((15, 23), fill=VIOLET)
    noise(img, rng, 90, 6)
    return img


def wall_face():
    rng = random.Random(12)
    img = tile()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, T - 1, T - 1], fill=WALL_FACE)
    # borde superior iluminado: el remate del muro
    d.rectangle([0, 0, T - 1, 5], fill=WALL_TOP)
    d.line([0, 0, T - 1, 0], fill=WALL_TOP_HI)
    # hiladas de ladrillo
    for row, y in enumerate(range(6, 24, 6)):
        d.line([0, y + 5, T - 1, y + 5], fill=WALL_FACE_LO)
        off = 0 if row % 2 == 0 else 8
        for x in range(off, T, 16):
            d.line([x, y, x, y + 5], fill=WALL_FACE_LO)
    # conducto de energia del Nexo
    d.rectangle([0, 25, T - 1, 27], fill=CYAN_DIM)
    d.line([0, 26, T - 1, 26], fill=CYAN)
    d.rectangle([0, 28, T - 1, T - 1], fill=WALL_FACE_LO)
    noise(img, rng, 60, 5, (0, 6, T, 24))
    return img


def shadow(d, cx, cy, rx, ry):
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(0, 0, 0, 90))


def pillar():
    img = tile()
    d = ImageDraw.Draw(img)
    shadow(d, 18, 20, 13, 10)
    d.ellipse([3, 3, 28, 28], fill=WALL_FACE, outline=MORTAR)
    d.ellipse([5, 4, 26, 25], fill=WALL_TOP)
    d.ellipse([8, 6, 21, 18], fill=WALL_TOP_HI)
    d.ellipse([12, 11, 19, 18], fill=VIOLET_DIM, outline=VIOLET)
    return img


def crystal():
    img = tile()
    d = ImageDraw.Draw(img)
    shadow(d, 17, 24, 12, 6)
    d.polygon([(16, 2), (22, 14), (17, 27), (11, 15)], fill=CYAN_DIM, outline=CYAN)
    d.polygon([(16, 2), (17, 27), (11, 15)], fill=(52, 175, 205))
    d.polygon([(8, 12), (12, 18), (9, 26), (5, 19)], fill=VIOLET_DIM, outline=VIOLET)
    d.polygon([(24, 14), (28, 20), (24, 27), (21, 21)], fill=VIOLET_DIM, outline=VIOLET)
    d.line([(15, 5), (13, 14)], fill=(220, 255, 255))
    return img


def brazier():
    img = tile()
    d = ImageDraw.Draw(img)
    shadow(d, 17, 23, 12, 7)
    d.polygon([(6, 14), (26, 14), (22, 25), (10, 25)], fill=METAL_LO, outline=METAL)
    d.line([6, 14, 26, 14], fill=(120, 124, 140))
    d.ellipse([8, 9, 24, 18], fill=(150, 60, 20))
    d.polygon([(10, 14), (13, 5), (16, 10), (18, 3), (22, 14)], fill=FIRE)
    d.polygon([(13, 14), (16, 8), (19, 14)], fill=FIRE_HI)
    return img


def pit():
    img = tile()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, T - 1, T - 1], fill=PIT)
    rng = random.Random(5)
    for _ in range(10):
        x, y = rng.randrange(T), rng.randrange(T)
        d.point((x, y), fill=VIOLET_DIM)
    d.point((rng.randrange(T), rng.randrange(T)), fill=CYAN_DIM)
    return img


def pit_edge():
    """Borde superior del abismo: la pared de roca que cae hacia el vacio."""
    img = pit()
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, T - 1, 3], fill=SLATE_HI)
    d.rectangle([0, 4, T - 1, 11], fill=WALL_FACE)
    for x in range(0, T, 8):
        d.line([x, 4, x + 3, 11], fill=WALL_FACE_LO)
    d.rectangle([0, 12, T - 1, 15], fill=(16, 14, 26))
    d.line([0, 4, T - 1, 4], fill=VIOLET_DIM)
    return img


def rune(variant):
    img = tile()
    d = ImageDraw.Draw(img)
    c = (T - 1) / 2
    glow = CYAN + (70,)
    if variant == 0:
        d.ellipse([3, 3, 28, 28], outline=glow, width=3)
        d.ellipse([4, 4, 27, 27], outline=CYAN + (255,))
        d.line([c, 7, c, 24], fill=CYAN + (255,))
        d.line([9, c, 22, c], fill=CYAN + (180,))
        d.polygon([(c, 9), (c + 4, c), (c, 22), (c - 4, c)], outline=CYAN + (255,))
    else:
        # linea de conducto: une runas entre si
        d.rectangle([0, 14, T - 1, 17], fill=glow)
        d.line([0, 15, T - 1, 15], fill=CYAN + (255,))
        d.line([0, 16, T - 1, 16], fill=CYAN + (160,))
        d.rectangle([13, 12, 18, 19], outline=CYAN + (255,))
    return img


def main():
    atlas = Image.new("RGBA", (T * COLS, T * ROWS), (0, 0, 0, 0))
    row0 = [floor_tile(1, FLOOR_LAYOUTS[0]), floor_tile(2, FLOOR_LAYOUTS[1]),
            floor_tile(3, FLOOR_LAYOUTS[2]), floor_tile(4, FLOOR_LAYOUTS[3]),
            cracked_floor(), grate(), spawn_pad(CYAN, CYAN_DIM), spawn_pad(RED, RED_DIM)]
    row1 = [wall_top(), wall_face(), pillar(), crystal(), brazier(), pit(), rune(0), rune(1)]
    row2 = [pit_edge()]
    for y, row in enumerate([row0, row1, row2]):
        for x, img in enumerate(row):
            atlas.paste(img, (x * T, y * T))
    OUT.parent.mkdir(parents=True, exist_ok=True)
    atlas = atlas.resize((atlas.width * 2, atlas.height * 2), Image.NEAREST)
    atlas.save(OUT)
    print("escrito", OUT)


if __name__ == "__main__":
    main()
