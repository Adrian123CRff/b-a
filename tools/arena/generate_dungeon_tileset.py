"""Genera el tileset de mazmorra (primera zona de pelea) de Nexus Arena.

Uso:  python tools/arena/generate_dungeon_tileset.py
Salida:
  art/arena/dungeon_tileset.png  (atlas 8x4 de tiles 64x64)
  art/arena/dungeon_tileset.tres (TileSet con colisiones)

Estilo (GDD 1.2): pixel art moderno con luz calida de antorchas y fria
de almas, VFX sobre el escenario. Se dibuja a 32x32 px de arte por tile y
se amplia x2 sin suavizado, igual que los personajes (1 px de arte = 2 px
de juego), para que personaje y escenario tengan la misma densidad de
pixel. Un personaje (~60 px de arte) mide unas 2 casillas de alto.

El atlas conserva las coordenadas de art/arena/nexus_tileset.png (ver las
constantes de scripts/arena/ArenaMap.gd) y anade:
  (2,1) pilar, (3,1) farol de almas y (4,1) brasero miden 1x2 casillas
        (se dibujan hacia arriba desde su casilla);
  (1,2) parte alta de la fachada de muro;
  (5,2) huesos, (6,2) mancha de sangre, (7,2) musgo: variantes de suelo;
  (0,3)..(3,3) mas variantes de suelo (losas grandes).
Arte 100% procedural y original.
"""
import math
import random
from pathlib import Path

from PIL import Image, ImageDraw

A = 32          # px de arte por casilla
SCALE = 2       # ampliacion (tile final 64x64)
COLS, ROWS = 8, 4
ROOT = Path(__file__).resolve().parents[2]
OUT_PNG = ROOT / "art" / "arena" / "dungeon_tileset.png"
OUT_TRES = ROOT / "art" / "arena" / "dungeon_tileset.tres"

# Paleta: piedra fria azulada, mortero casi negro, acentos de fuego,
# almas verde-cian y runas carmesi.
STONE = [(30, 27, 32), (44, 40, 46), (56, 51, 57), (68, 62, 68), (86, 79, 84)]
MORTAR = (24, 21, 27)
WALL_EDGE = (110, 104, 128)
WALL = [(14, 14, 22), (26, 26, 40), (40, 40, 60), (58, 58, 82), (84, 84, 112)]
MOSS = [(32, 52, 38), (48, 74, 50), (70, 100, 64)]
BONE = [(120, 110, 92), (176, 166, 140), (222, 214, 190)]
BLOOD = [(52, 12, 18), (80, 18, 26), (110, 28, 34)]
IRON = [(22, 22, 28), (42, 42, 52), (70, 70, 84), (110, 110, 124)]
FIRE = [(150, 50, 20), (230, 110, 30), (255, 180, 60), (255, 240, 170)]
SOUL = [(20, 70, 60), (40, 160, 130), (110, 240, 200), (220, 255, 240)]
RUNE = [(70, 16, 30), (150, 30, 50), (230, 60, 80), (255, 170, 170)]
PIT = (6, 5, 10)


def canvas(w=1, h=1):
	return Image.new("RGBA", (A * w, A * h), (0, 0, 0, 0))


def put(px, x, y, c, w=A, h=A):
	if 0 <= x < w and 0 <= y < h:
		px[x, y] = c if len(c) == 4 else c + (255,)


def shade(c, k):
	return tuple(max(0, min(255, int(v * k))) for v in c[:3])


# --------------------------------------------------------------------------
# Suelo
# --------------------------------------------------------------------------

def flagstones(seed, big=False):
	"""Losas irregulares con bisel (luz arriba-izquierda) y mortero."""
	rng = random.Random(seed)
	img = canvas()
	px = img.load()
	for y in range(A):
		for x in range(A):
			px[x, y] = MORTAR + (255,)
	# Particion en losas: filas de alto variable con juntas escalonadas.
	rows = [0, 16, 32] if big else [0, 15 + rng.randint(-2, 2), 32]
	for r in range(len(rows) - 1):
		y0, y1 = rows[r], rows[r + 1]
		x = -rng.randint(0, 10)
		while x < A:
			w = rng.randint(15, 22) if big else rng.randint(12, 19)
			_stone(px, x + 1, y0 + 1, x + w - 1, y1 - 1, rng)
			x += w
	for _ in range(26):
		x, y = rng.randrange(A), rng.randrange(A)
		if px[x, y][:3] != MORTAR:
			px[x, y] = shade(px[x, y], rng.choice([0.82, 1.12])) + (255,)
	return img


def _stone(px, x0, y0, x1, y1, rng):
	base = rng.choice([1, 1, 2, 2, 2, 1])
	for y in range(y0, y1):
		for x in range(x0, x1):
			if not (0 <= x < A and 0 <= y < A):
				continue
			c = STONE[base]
			if y == y0 or x == x0:
				c = STONE[base + 1]
			if y == y1 - 1 or x == x1 - 1:
				c = STONE[max(0, base - 1)]
			# Desgaste: centro algo mas claro
			if y0 + 2 < y < y1 - 2 and x0 + 2 < x < x1 - 2 and (x + y) % 7 == 0:
				c = STONE[base + 1] if rng.random() < 0.3 else c
			px[x, y] = c + (255,)
	if (x1 - x0) * (y1 - y0) > 80 and rng.random() < 0.35:
		cx, cy = rng.randint(x0 + 2, max(x0 + 2, x1 - 3)), y0 + 1
		for _ in range(rng.randint(4, 8)):
			if 0 <= cx < A and 0 <= cy < A:
				px[cx, cy] = MORTAR + (255,)
			cx += rng.choice([-1, 0, 1])
			cy += 1
			if cy >= y1 - 1:
				break


def cracked():
	img = flagstones(77)
	px = img.load()
	rng = random.Random(9)
	x, y = 6, 4
	for _ in range(30):
		put(px, x, y, MORTAR)
		put(px, x + 1, y, STONE[0])
		x += rng.choice([0, 1, 1])
		y += rng.choice([0, 1])
	return img


def grate():
	img = flagstones(31)
	d = ImageDraw.Draw(img)
	d.rectangle([5, 5, 26, 26], fill=IRON[0])
	d.rectangle([6, 6, 25, 25], fill=(4, 4, 8))
	for k in range(7, 26, 4):
		d.line([k, 6, k, 25], fill=IRON[2])
		d.line([k + 1, 6, k + 1, 25], fill=IRON[1])
	d.line([6, 6, 25, 6], fill=IRON[3])
	d.rectangle([5, 5, 26, 26], outline=IRON[1])
	return img


def bones():
	img = flagstones(55)
	d = ImageDraw.Draw(img)
	# craneo
	d.ellipse([16, 12, 24, 20], fill=BONE[1])
	d.rectangle([18, 19, 23, 22], fill=BONE[1])
	d.point([(18, 16), (21, 16)], fill=MORTAR)
	d.line([17, 13, 20, 12], fill=BONE[2])
	d.line([16, 20, 24, 20], fill=BONE[0])
	# fémures
	d.line([5, 24, 14, 20], fill=BONE[1], width=2)
	d.point([(4, 24), (5, 25), (14, 19), (15, 20)], fill=BONE[2])
	d.line([8, 9, 12, 14], fill=BONE[0], width=1)
	return img


def blood():
	img = flagstones(66)
	px = img.load()
	rng = random.Random(4)
	for _ in range(5):
		cx, cy, r = rng.randint(8, 24), rng.randint(8, 24), rng.randint(3, 6)
		for y in range(cy - r, cy + r + 1):
			for x in range(cx - r, cx + r + 1):
				if (x - cx) ** 2 + (y - cy) ** 2 <= r * r and 0 <= x < A and 0 <= y < A:
					put(px, x, y, BLOOD[1] if (x + y) % 5 else BLOOD[2])
	return img


def moss():
	img = flagstones(88)
	px = img.load()
	rng = random.Random(12)
	for _ in range(140):
		x, y = rng.randrange(A), rng.randrange(A)
		if px[x, y][:3] == MORTAR or rng.random() < 0.4:
			put(px, x, y, rng.choice(MOSS))
	return img


def spawn_pad(col):
	img = flagstones(13)
	d = ImageDraw.Draw(img)
	d.ellipse([3, 3, 28, 28], outline=shade(col, 0.45))
	d.ellipse([5, 5, 26, 26], outline=col)
	d.ellipse([9, 9, 22, 22], outline=shade(col, 0.6))
	for k in range(4):
		a = k * math.pi / 2 + math.pi / 4
		d.point((15.5 + math.cos(a) * 10, 15.5 + math.sin(a) * 10), fill=(255, 255, 255))
	return img


# --------------------------------------------------------------------------
# Muros
# --------------------------------------------------------------------------

def wall_top():
	"""Parte superior del muro vista desde arriba (bloque macizo)."""
	img = canvas()
	px = img.load()
	rng = random.Random(3)
	for y in range(A):
		for x in range(A):
			c = WALL[0] if (x * 7 + y * 13) % 11 else WALL[1]
			px[x, y] = c + (255,)
	for _ in range(30):
		put(px, rng.randrange(A), rng.randrange(A), WALL[1])
	return img


def _bricks(px, y0, y1, seed, base_shift=0):
	rng = random.Random(seed)
	for row, y in enumerate(range(y0, y1, 7)):
		off = 0 if row % 2 == 0 else 6
		x = -off
		while x < A:
			w = rng.randint(10, 13)
			tone = rng.choice([2, 2, 3, 1]) + base_shift
			tone = max(0, min(3, tone))
			for yy in range(y, min(y + 6, y1)):
				for xx in range(x, x + w - 1):
					if 0 <= xx < A:
						c = WALL[tone]
						if yy == y:
							c = WALL[min(4, tone + 1)]
						elif yy == min(y + 5, y1 - 1):
							c = WALL[max(0, tone - 1)]
						px[xx, yy] = c + (255,)
			x += w


def wall_face():
	"""Fachada de muro (lo que se ve de pie): ladrillo con zocalo."""
	img = canvas()
	px = img.load()
	for y in range(A):
		for x in range(A):
			px[x, y] = MORTAR + (255,)
	_bricks(px, 0, A - 5, 21)
	for y in range(A - 5, A):
		for x in range(A):
			px[x, y] = (WALL[1] if y < A - 2 else WALL[0]) + (255,)
	for x in range(A):
		px[x, A - 5] = WALL[3] + (255,)
	# goteo de musgo
	rng = random.Random(8)
	for _ in range(3):
		x = rng.randrange(A)
		for y in range(rng.randint(2, 7)):
			put(px, x, y, MOSS[rng.randint(0, 1)])
	return img


def wall_face_upper():
	"""Parte alta de la fachada: mas ladrillo y la cornisa del muro."""
	img = canvas()
	px = img.load()
	for y in range(A):
		for x in range(A):
			px[x, y] = MORTAR + (255,)
	_bricks(px, 5, A, 34, base_shift=-1)
	for y in range(0, 5):
		for x in range(A):
			px[x, y] = (WALL_EDGE if y == 0 else WALL[3] if y < 3 else WALL[1]) + (255,)
	for x in range(0, A, 2):
		put(px, x, 4, WALL[0])
	return img


# --------------------------------------------------------------------------
# Obstaculos altos (1x2): pilar, farol de almas, brasero
# --------------------------------------------------------------------------

def _shadow(d, cx, cy, rx, ry):
	d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(0, 0, 0, 120))


def pillar():
	img = canvas(1, 2)
	d = ImageDraw.Draw(img)
	H = A * 2
	_shadow(d, 17, H - 7, 13, 5)
	# plinto
	d.rectangle([5, H - 13, 27, H - 6], fill=WALL[1])
	d.rectangle([5, H - 13, 27, H - 12], fill=WALL[3])
	d.rectangle([7, H - 16, 25, H - 13], fill=WALL[2])
	# fuste cilindrico (luz desde la izquierda)
	px = img.load()
	for y in range(10, H - 16):
		for x in range(8, 24):
			t = (x - 8) / 15
			tone = 3 if t < 0.25 else 2 if t < 0.55 else 1 if t < 0.85 else 0
			c = WALL[tone]
			if (y - 10) % 9 == 0:
				c = WALL[max(0, tone - 1)]
			px[x, y] = c + (255,)
	# grietas y musgo
	rng = random.Random(2)
	for _ in range(16):
		put(px, rng.randint(9, 22), rng.randint(12, H - 18), MOSS[rng.randint(0, 2)] if rng.random() < 0.5 else WALL[0], A, H)
	# capitel
	d.rectangle([5, 4, 27, 10], fill=WALL[2])
	d.rectangle([5, 4, 27, 5], fill=WALL[4])
	d.rectangle([5, 9, 27, 10], fill=WALL[0])
	d.rectangle([3, 1, 29, 4], fill=WALL[1])
	d.line([3, 1, 29, 1], fill=WALL[3])
	return img


def soul_lantern():
	img = canvas(1, 2)
	d = ImageDraw.Draw(img)
	H = A * 2
	_shadow(d, 17, H - 7, 11, 4)
	# pedestal de piedra
	d.rectangle([8, H - 22, 24, H - 6], fill=WALL[2])
	d.rectangle([8, H - 22, 24, H - 21], fill=WALL[4])
	d.rectangle([20, H - 21, 24, H - 6], fill=WALL[1])
	d.line([10, H - 14, 22, H - 14], fill=WALL[0])
	# jaula de hierro
	d.rectangle([9, H - 44, 23, H - 23], outline=IRON[2])
	d.line([16, H - 44, 16, H - 23], fill=IRON[1])
	d.polygon([(8, H - 44), (16, H - 52), (24, H - 44)], fill=IRON[1], outline=IRON[3])
	d.line([16, H - 56, 16, H - 52], fill=IRON[2])
	# llama de almas
	d.polygon([(11, H - 25), (13, H - 34), (16, H - 30), (17, H - 41), (21, H - 25)], fill=SOUL[1])
	d.polygon([(13, H - 25), (16, H - 34), (19, H - 25)], fill=SOUL[2])
	d.line([16, H - 31, 16, H - 26], fill=SOUL[3])
	return img


def brazier():
	img = canvas(1, 2)
	d = ImageDraw.Draw(img)
	H = A * 2
	_shadow(d, 17, H - 7, 12, 4)
	# tripode
	d.line([9, H - 6, 13, H - 22], fill=IRON[2], width=2)
	d.line([23, H - 6, 19, H - 22], fill=IRON[1], width=2)
	d.line([16, H - 8, 16, H - 22], fill=IRON[1])
	# cuenco
	d.polygon([(5, H - 30), (27, H - 30), (23, H - 21), (9, H - 21)], fill=IRON[1], outline=IRON[0])
	d.line([5, H - 30, 27, H - 30], fill=IRON[3])
	d.ellipse([7, H - 33, 25, H - 27], fill=FIRE[0])
	# fuego
	d.polygon([(7, H - 30), (11, H - 44), (14, H - 37), (17, H - 52), (20, H - 39), (23, H - 45), (25, H - 30)], fill=FIRE[1])
	d.polygon([(10, H - 30), (14, H - 40), (17, H - 46), (19, H - 38), (22, H - 30)], fill=FIRE[2])
	d.polygon([(13, H - 30), (16, H - 38), (19, H - 30)], fill=FIRE[3])
	return img


# --------------------------------------------------------------------------
# Abismo y runas
# --------------------------------------------------------------------------

def pit():
	img = canvas()
	d = ImageDraw.Draw(img)
	d.rectangle([0, 0, A - 1, A - 1], fill=PIT)
	rng = random.Random(5)
	for _ in range(8):
		d.point((rng.randrange(A), rng.randrange(A)), fill=(40, 24, 56))
	return img


def pit_edge():
	img = pit()
	d = ImageDraw.Draw(img)
	d.rectangle([0, 0, A - 1, 2], fill=STONE[3])
	d.rectangle([0, 3, A - 1, 12], fill=WALL[1])
	for x in range(0, A, 7):
		d.line([x, 3, x + 2, 12], fill=WALL[0])
	d.rectangle([0, 13, A - 1, 16], fill=(12, 10, 18))
	return img


def rune():
	img = flagstones(41)
	d = ImageDraw.Draw(img)
	# Glifo grabado en la losa: el conjunto de runas forma el circulo.
	d.line([16, 8, 16, 24], fill=RUNE[1])
	d.line([10, 12, 16, 8], fill=RUNE[2])
	d.line([22, 12, 16, 8], fill=RUNE[2])
	d.line([11, 20, 21, 20], fill=RUNE[1])
	d.point((16, 8), fill=RUNE[3])
	d.point((16, 16), fill=RUNE[3])
	return img


def conduit():
	img = flagstones(42)
	d = ImageDraw.Draw(img)
	d.rectangle([0, 14, A - 1, 17], fill=MORTAR)
	d.line([0, 15, A - 1, 15], fill=RUNE[1])
	d.line([0, 16, A - 1, 16], fill=RUNE[0])
	d.line([0, 12, A - 1, 12], fill=STONE[0])
	d.line([0, 19, A - 1, 19], fill=STONE[3])
	return img


# --------------------------------------------------------------------------
# Atlas y TileSet
# --------------------------------------------------------------------------

def _octagon(rx, ry, cy=0.0):
	pts = []
	for k in range(8):
		a = math.radians(22.5 + k * 45)
		pts.append((round(math.cos(a) * rx, 1), round(cy + math.sin(a) * ry, 1)))
	return pts


def main():
	T = A * SCALE
	atlas = Image.new("RGBA", (A * COLS, A * ROWS), (0, 0, 0, 0))
	place = {
		(0, 0): flagstones(1), (1, 0): flagstones(2), (2, 0): flagstones(3), (3, 0): flagstones(4),
		(4, 0): cracked(), (5, 0): grate(), (6, 0): spawn_pad((90, 200, 255)), (7, 0): spawn_pad((255, 90, 100)),
		(0, 1): wall_top(), (1, 1): wall_face(), (2, 1): pillar(), (3, 1): soul_lantern(), (4, 1): brazier(),
		(5, 1): pit(), (6, 1): rune(), (7, 1): conduit(),
		(0, 2): pit_edge(), (1, 2): wall_face_upper(), (5, 2): bones(), (6, 2): blood(), (7, 2): moss(),
		(0, 3): flagstones(5, True), (1, 3): flagstones(6, True), (2, 3): flagstones(7), (3, 3): flagstones(8),
	}
	for (x, y), img in place.items():
		atlas.paste(img, (x * A, y * A))
	atlas = atlas.resize((atlas.width * SCALE, atlas.height * SCALE), Image.NEAREST)
	OUT_PNG.parent.mkdir(parents=True, exist_ok=True)
	atlas.save(OUT_PNG)

	half = T / 2
	full = [(-half, -half), (half, -half), (half, half), (-half, half)]
	# Obstaculos altos: tile de 1x2; el origen de textura los sube para que
	# su base quede en su casilla, y el orden en Y usa la base.
	tall = {(2, 1): _octagon(22, 16, 8), (3, 1): _octagon(18, 13, 10), (4, 1): _octagon(18, 12, 10)}
	solid = {(0, 1): full, (1, 1): full, (5, 1): full, (0, 2): full, (1, 2): full}
	lines = []
	for y in range(ROWS):
		for x in range(COLS):
			if (x, y) not in place:
				continue
			key = f"{x}:{y}/0"
			if (x, y) in tall:
				lines.append(f"{x}:{y}/size_in_atlas = Vector2i(1, 2)")
				lines.append(f"{key} = 0")
				lines.append(f"{key}/texture_origin = Vector2i(0, {T // 2})")
				lines.append(f"{key}/y_sort_origin = {T // 2 - 8}")
				pts = ", ".join(f"{px}, {py}" for px, py in tall[(x, y)])
				lines.append(f"{key}/physics_layer_0/polygon_0/points = PackedVector2Array({pts})")
			else:
				lines.append(f"{key} = 0")
				if (x, y) in solid:
					pts = ", ".join(f"{px:g}, {py:g}" for px, py in solid[(x, y)])
					lines.append(f"{key}/physics_layer_0/polygon_0/points = PackedVector2Array({pts})")
	tres = f"""[gd_resource type="TileSet" load_steps=3 format=3]

[ext_resource type="Texture2D" path="res://art/arena/dungeon_tileset.png" id="1_atlas"]

[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_dungeon"]
texture = ExtResource("1_atlas")
texture_region_size = Vector2i({T}, {T})
""" + "\n".join(lines) + f"""

[resource]
tile_size = Vector2i({T}, {T})
physics_layer_0/collision_layer = 1
physics_layer_0/collision_mask = 1
sources/0 = SubResource("TileSetAtlasSource_dungeon")
"""
	OUT_TRES.write_text(tres, encoding="utf-8")
	print("escrito", OUT_PNG, OUT_TRES)


if __name__ == "__main__":
	main()
