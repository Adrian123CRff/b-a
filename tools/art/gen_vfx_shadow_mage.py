"""Genera los efectos visuales de las habilidades del Shadow Mage.

Uso (desde la raiz del repo):
	python3 tools/art/gen_vfx_shadow_mage.py

Cada efecto es un PNG en tira horizontal + un SpriteFrames con una unica
animacion "default" en art/vfx/shadow_mage/.

| Efecto                 | Frame  | Uso                                        |
| ---------------------- | ------ | ------------------------------------------ |
| shadow_dart_projectile | 24x16  | Proyectil del Dardo (mira a +X, en bucle)  |
| shadow_dart_impact     | 32x32  | Estallido al impactar el Dardo             |
| umbral_nova_rune       | 64x64  | Circulo runico durante el telegrafo (bucle)|
| umbral_nova_blast      | 64x64  | Detonacion de la Nova                      |
| decay_mark             | 40x20  | Sello en el suelo bajo el marcado (bucle)  |

Los circulos de 64x64 tienen radio util de 30 px: el juego los escala a
area_radius / 30 para que coincidan con el radio de la habilidad.
"""
from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, compose, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

DARK = (24, 8, 40, 255)
CORE = (10, 2, 18, 255)
VIOLET = (150, 74, 240, 255)
VIOLET_DIM = (100, 50, 180, 255)
LIGHT = (226, 190, 255, 255)
WHITE = (250, 240, 255, 255)
DECAY = (196, 70, 220, 255)
DECAY_DARK = (110, 30, 140, 255)


def a(c, alpha):
	return (c[0], c[1], c[2], int(max(0, min(255, alpha))))


def dart_projectile():
	frames = []
	for i in range(4):
		fx = Layer(24, 16)
		cx, cy = 16, 8
		# Estela: jirones que se alejan hacia atras.
		for k in range(6):
			x = cx - 3 - k * 2
			y = cy + round(math.sin((i + k) * 1.6) * 1.5)
			fx.blend_px(x, y, a(VIOLET_DIM, 210 - k * 32))
			if k % 2 == 0:
				fx.blend_px(x, y - 1, a(VIOLET, 120 - k * 18))
		fx.glow(cx, cy, 6 + (i % 2), a(VIOLET, 150))
		fx.ellipse(cx, cy, 3, 2.2, DARK)
		fx.ellipse(cx + 0.5, cy, 2, 1.4, VIOLET)
		fx.px(cx + 1, cy, WHITE if i % 2 == 0 else LIGHT)
		# Punta.
		fx.px(cx + 4, cy, LIGHT)
		frames.append(fx.img)
	return frames, 16, True


def dart_impact():
	frames = []
	rng = random.Random(7)
	shards = [(rng.uniform(0, 360), rng.uniform(0.7, 1.2)) for _ in range(8)]
	for i in range(6):
		fx = Layer(32, 32)
		c = 16
		t = i / 5
		r = 2 + t * 11
		if i < 2:
			fx.glow(c, c, 6 + i * 3, a(VIOLET, 230))
			fx.ellipse(c, c, 3 - i, 3 - i, WHITE)
		fx.ring(c, c, r, r, 2 if i < 3 else 1, a(VIOLET, 255 * (1 - t * 0.8)))
		if i < 4:
			fx.ring(c, c, r * 0.6, r * 0.6, 1, a(LIGHT, 200 * (1 - t)))
		for ang, sp in shards:
			d = (3 + t * 13) * sp
			rad = math.radians(ang)
			x, y = c + math.cos(rad) * d, c + math.sin(rad) * d
			fx.blend_px(x, y, a(LIGHT, 255 * (1 - t)))
			fx.blend_px(x - math.cos(rad), y - math.sin(rad), a(VIOLET, 200 * (1 - t)))
		frames.append(fx.img)
	return frames, 18, False


def _rune_marks(layer, c, radius, rot, alpha):
	"""Glifos simples repartidos sobre un anillo."""
	for k in range(8):
		ang = math.radians(rot + k * 45)
		x, y = c + math.cos(ang) * radius, c + math.sin(ang) * radius
		tx, ty = -math.sin(ang), math.cos(ang)
		if k % 2 == 0:
			layer.line(x - tx * 2, y - ty * 2, x + tx * 2, y + ty * 2, a(LIGHT, alpha))
			layer.px(x + math.cos(ang) * 1.5, y + math.sin(ang) * 1.5, a(LIGHT, alpha))
		else:
			layer.px(x, y, a(LIGHT, alpha))
			layer.px(x + tx * 1.5, y + ty * 1.5, a(VIOLET, alpha))
			layer.px(x - tx * 1.5, y - ty * 1.5, a(VIOLET, alpha))


def nova_rune():
	frames = []
	for i in range(8):
		fx = Layer(64, 64)
		c = 32
		pulse = 0.75 + 0.25 * math.sin(i / 8 * math.tau)
		fx.ring(c, c, 30, 30, 2, a(VIOLET, 230 * pulse))
		fx.ring(c, c, 22, 22, 1, a(VIOLET_DIM, 200 * pulse))
		_rune_marks(fx, c, 26, i * 5.625, 230 * pulse)
		# Estrella interior de 5 puntas girando al reves.
		pts = []
		for k in range(5):
			ang = math.radians(-i * 9 + k * 144 - 90)
			pts.append((c + math.cos(ang) * 20, c + math.sin(ang) * 20))
		for k in range(5):
			x0, y0 = pts[k]
			x1, y1 = pts[(k + 1) % 5]
			fx.line(x0, y0, x1, y1, a(VIOLET_DIM, 150 * pulse))
		fx.glow(c, c, 8, a(VIOLET, 70 * pulse))
		frames.append(fx.img)
	return frames, 10, True


def nova_blast():
	frames = []
	rng = random.Random(11)
	spikes = [rng.uniform(0.82, 1.08) for _ in range(20)]
	debris = [(rng.uniform(0, 360), rng.uniform(0.3, 1.0)) for _ in range(18)]
	for i in range(8):
		fx = Layer(64, 64)
		c = 32
		t = i / 7
		if i == 0:
			# Implosion: la sombra se contrae antes de estallar.
			fx.glow(c, c, 10, a(VIOLET, 200))
			fx.ellipse(c, c, 4, 4, CORE)
			fx.ring(c, c, 14, 14, 1, a(LIGHT, 200))
		else:
			r = 10 + 20 * min(1.0, t * 1.4)
			fade = 1 - max(0.0, (t - 0.35) / 0.65)
			# Masa de sombra con borde dentado.
			pts = []
			for k, s in enumerate(spikes):
				ang = math.radians(k * 18 + i * 3)
				pts.append((c + math.cos(ang) * r * s, c + math.sin(ang) * r * s))
			if fade > 0.15:
				shadow = Layer(64, 64)
				shadow.poly(pts, a(DARK, 230 * fade))
				shadow.ellipse(c, c, r * 0.55, r * 0.55, a(CORE, 240 * fade))
				fx.paste(shadow)
			fx.ring(c, c, r, r, 2, a(VIOLET, 255 * fade))
			fx.ring(c, c, r * 0.7, r * 0.7, 1, a(LIGHT, 220 * fade * (1 - t)))
			if i <= 2:
				fx.glow(c, c, r * 0.6, a(LIGHT, 160))
			for ang, sp in debris:
				d = r * (0.4 + sp * 0.7)
				rad = math.radians(ang)
				fx.blend_px(c + math.cos(rad) * d, c + math.sin(rad) * d, a(LIGHT if sp > 0.6 else VIOLET, 255 * fade))
		frames.append(fx.img)
	return frames, 16, False


def decay_mark():
	frames = []
	for i in range(6):
		fx = Layer(40, 20)
		cx, cy = 20, 10
		pulse = 0.7 + 0.3 * math.sin(i / 6 * math.tau)
		fx.ring(cx, cy, 17, 7, 1, a(DECAY, 230 * pulse))
		fx.ring(cx, cy, 13, 5, 1, a(DECAY_DARK, 200 * pulse))
		# Tres marcas que giran alrededor del sello.
		for k in range(3):
			ang = math.radians(i * 20 + k * 120)
			x, y = cx + math.cos(ang) * 15, cy + math.sin(ang) * 6
			fx.px(x, y, a(WHITE, 240 * pulse))
			fx.px(x + 1, y, a(DECAY, 200 * pulse))
		# Particulas que suben (dano en el tiempo).
		for k in range(4):
			tt = (i + k * 1.5) % 6
			x = cx - 9 + k * 6
			y = cy + 2 - tt * 1.6
			fx.blend_px(x, y, a(DECAY, 220 * (1 - tt / 6)))
		frames.append(fx.img)
	return frames, 8, True


EFFECTS = {
	"shadow_dart_projectile": dart_projectile,
	"shadow_dart_impact": dart_impact,
	"umbral_nova_rune": nova_rune,
	"umbral_nova_blast": nova_blast,
	"decay_mark": decay_mark,
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	out_dir = os.path.join(root, "art", "vfx", "shadow_mage")
	os.makedirs(out_dir, exist_ok=True)
	for name, build in EFFECTS.items():
		frames, fps, loop = build()
		w, h = frames[0].size
		img, layout = sheet([("default", frames)], w, h)
		img.save(os.path.join(out_dir, f"{name}.png"))
		write_sprite_frames(
			os.path.join(out_dir, f"{name}_frames.tres"),
			f"res://art/vfx/shadow_mage/{name}.png",
			w, h, layout, [("default", fps, loop)],
		)
		print("ok", name, img.size)


if __name__ == "__main__":
	main()
