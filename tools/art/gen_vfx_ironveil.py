"""Genera los efectos visuales de Ironveil (y el Velo del Shadow Mage).

Uso (desde la raiz del repo):
	python3 tools/art/gen_vfx_ironveil.py

| Efecto              | Frame | Uso                                              |
| ------------------- | ----- | ------------------------------------------------ |
| melee_impact        | 32x32 | Golpe cuerpo a cuerpo (Golpe de Escudo, Carga)   |
| earthshatter_rune   | 64x64 | Telegrafo del Quiebratierra (bucle)              |
| earthshatter_blast  | 64x64 | Detonacion del Quiebratierra                     |
| bastion_aura        | 48x48 | Escudo dorado sobre el personaje (bucle)         |
| veil_aura           | 48x48 | Velo de Sombras sobre el Shadow Mage (bucle)     |

Las auras se dibujan centradas en el cuerpo y por encima del sprite.
"""
from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

GOLD = (220, 176, 76, 255)
GOLD_LIGHT = (255, 236, 170, 255)
GOLD_DARK = (150, 106, 40, 255)
EARTH = (120, 92, 64, 255)
EARTH_DARK = (70, 50, 36, 255)
WHITE = (255, 250, 236, 255)
SHADE = (40, 16, 70, 255)
VIOLET = (130, 70, 210, 255)


def a(c, alpha):
	return (c[0], c[1], c[2], int(max(0, min(255, alpha))))


def melee_impact():
	frames = []
	for i in range(5):
		fx = Layer(32, 32)
		c = 16
		t = i / 4
		if i < 2:
			fx.glow(c, c, 7 + i * 2, a(GOLD_LIGHT, 220))
			fx.ellipse(c, c, 3 - i, 3 - i, WHITE)
		for k in range(8):
			ang = math.radians(k * 45 + 22)
			d0 = 3 + t * 8
			d1 = d0 + (6 if k % 2 == 0 else 3) * (1 - t * 0.6)
			fx.line(c + math.cos(ang) * d0, c + math.sin(ang) * d0,
				c + math.cos(ang) * d1, c + math.sin(ang) * d1, a(GOLD_LIGHT if k % 2 else WHITE, 255 * (1 - t)))
		fx.ring(c, c, 4 + t * 10, 4 + t * 10, 1, a(GOLD, 220 * (1 - t)))
		frames.append(fx.img)
	return frames, 18, False


def earthshatter_rune():
	frames = []
	rng = random.Random(3)
	cracks = [(rng.uniform(0, 360), rng.uniform(0.5, 0.95)) for _ in range(9)]
	for i in range(6):
		fx = Layer(64, 64)
		c = 32
		pulse = 0.7 + 0.3 * math.sin(i / 6 * math.tau)
		fx.ring(c, c, 30, 30, 2, a(GOLD, 220 * pulse))
		fx.ring(c, c, 26, 26, 1, a(GOLD_DARK, 180 * pulse))
		# Grietas que se van abriendo desde el centro.
		for ang, length in cracks:
			r = math.radians(ang)
			steps = 6
			x, y = c, c
			for s in range(steps):
				nx = c + math.cos(r + math.sin(s * 1.7) * 0.25) * 30 * length * (s + 1) / steps
				ny = c + math.sin(r + math.sin(s * 1.7) * 0.25) * 30 * length * (s + 1) / steps
				fx.line(x, y, nx, ny, a(EARTH_DARK, 200 * pulse))
				x, y = nx, ny
		# Marcas como remaches alrededor.
		for k in range(12):
			r = math.radians(k * 30 + i * 4)
			fx.px(c + math.cos(r) * 28, c + math.sin(r) * 28, a(GOLD_LIGHT, 230 * pulse))
		frames.append(fx.img)
	return frames, 10, True


def earthshatter_blast():
	frames = []
	rng = random.Random(5)
	rocks = [(rng.uniform(0, 360), rng.uniform(0.35, 1.0), rng.randint(1, 2)) for _ in range(22)]
	for i in range(7):
		fx = Layer(64, 64)
		c = 32
		t = i / 6
		r = 8 + 22 * min(1.0, t * 1.6)
		fade = 1 - max(0.0, (t - 0.3) / 0.7)
		if i <= 1:
			fx.glow(c, c, 14 + i * 6, a(GOLD_LIGHT, 210))
		fx.ring(c, c, r, r, 3 if i < 3 else 2, a(GOLD, 255 * fade))
		fx.ring(c, c, r * 0.75, r * 0.75, 1, a(EARTH, 220 * fade))
		for ang, sp, size in rocks:
			rad = math.radians(ang)
			d = r * (0.3 + sp * 0.75)
			x, y = c + math.cos(rad) * d, c + math.sin(rad) * d
			col = EARTH if size == 2 else GOLD_DARK
			fx.rect(x, y, x + size - 1, y + size - 1, a(col, 255 * fade))
		frames.append(fx.img)
	return frames, 16, False


def bastion_aura():
	"""Cupula dorada de placas hexagonales alrededor del cuerpo."""
	frames = []
	for i in range(6):
		fx = Layer(48, 48)
		c = 24
		pulse = 0.65 + 0.35 * math.sin(i / 6 * math.tau)
		fx.ring(c, c, 20, 22, 1, a(GOLD_LIGHT, 230 * pulse))
		fx.ring(c, c, 19, 21, 1, a(GOLD, 120 * pulse))
		# Rejilla de hexagonos insinuada con puntos.
		for row in range(-3, 4):
			for col in range(-3, 4):
				x = c + col * 6 + (3 if row % 2 else 0)
				y = c + row * 6
				if ((x - c) / 19) ** 2 + ((y - c) / 21) ** 2 > 1:
					continue
				fx.blend_px(x, y, a(GOLD_LIGHT, 110 * pulse))
		# Destello que recorre la cupula.
		ang = math.radians(i * 60 - 90)
		fx.glow(c + math.cos(ang) * 19, c + math.sin(ang) * 21, 3, a(WHITE, 220))
		frames.append(fx.img)
	return frames, 10, True


def veil_aura():
	"""Jirones de sombra girando alrededor del Shadow Mage."""
	frames = []
	lilac = (196, 150, 255, 255)
	for i in range(8):
		fx = Layer(48, 48)
		c = 24
		fx.ellipse(c, c, 17, 20, a(SHADE, 55))
		for k in range(9):
			ang = math.radians(i * 20 + k * 40)
			rad = 16 + 3 * math.sin(k * 1.3 + i * 0.8)
			x = c + math.cos(ang) * rad
			y = c + math.sin(ang) * rad * 1.2
			fx.rect(x, y, x + 1, y + 1, a(VIOLET, 210))
			# Estela del jiron, en sentido contrario al giro.
			for t in range(1, 4):
				back = ang - math.radians(9 * t)
				fx.blend_px(c + math.cos(back) * rad, c + math.sin(back) * rad * 1.2, a(VIOLET, 160 - t * 40))
			if k % 3 == 0:
				fx.px(x, y, a(lilac, 240))
		frames.append(fx.img)
	return frames, 12, True


EFFECTS = {
	"ironveil": {
		"melee_impact": melee_impact,
		"earthshatter_rune": earthshatter_rune,
		"earthshatter_blast": earthshatter_blast,
		"bastion_aura": bastion_aura,
	},
	"shadow_mage": {
		"veil_aura": veil_aura,
	},
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	for folder, effects in EFFECTS.items():
		out_dir = os.path.join(root, "art", "vfx", folder)
		os.makedirs(out_dir, exist_ok=True)
		for name, build in effects.items():
			frames, fps, loop = build()
			w, h = frames[0].size
			img, layout = sheet([("default", frames)], w, h)
			img.save(os.path.join(out_dir, f"{name}.png"))
			write_sprite_frames(
				os.path.join(out_dir, f"{name}_frames.tres"),
				f"res://art/vfx/{folder}/{name}.png",
				w, h, layout, [("default", fps, loop)],
			)
			print("ok", folder, name, img.size)


if __name__ == "__main__":
	main()
