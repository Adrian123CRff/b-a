"""VFX de las clases base nuevas del GDD: Dawnkeeper, Shadowblade, Veilbinder.

Uso (desde la raiz del repo):
	python3 tools/art/gen_vfx_gdd.py

Salida en art/vfx/gdd/. Reutiliza las piezas de gen_vfx_races.py y anade
proyectiles de energia, runa solar, cupula de escudo e hilos de luz. Los
circulos de area (64x64) tienen radio util de 30 px (GroundAoe los escala).
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402
from gen_vfx_races import a, burst, slash, blade_whirl, feet_mark, body_aura, WHITE  # noqa: E402

DAWN = (255, 200, 90, 255)
DAWN_CORE = (255, 248, 214, 255)
CRIMSON = (255, 70, 90, 255)
CRIMSON_DARK = (130, 20, 40, 255)
VEIL = (92, 242, 230, 255)
VEIL_CORE = (214, 255, 251, 255)
VEIL_DARK = (60, 36, 100, 255)


def energy_bolt(color, core, length=24):
	"""Proyectil de energia con estela, mirando a +X."""
	def build():
		frames = []
		for i in range(4):
			fx = Layer(length + 8, 14)
			cy = 7
			head = length + 2
			for k in range(length - 4):
				x = head - 4 - k
				alpha = 200 * (1 - k / (length - 4))
				wob = math.sin((k + i * 2) * 0.7) * (k / length) * 2
				fx.blend_px(x, cy + wob, a(color, alpha))
				if k % 3 == i % 3:
					fx.blend_px(x, cy + wob + (1 if k % 2 else -1), a(color, alpha * 0.6))
			fx.glow(head, cy, 6 + (i % 2), a(color, 200))
			fx.ellipse(head, cy, 2.5, 2.0, core)
			fx.px(head + 2, cy, WHITE)
			frames.append(fx.img)
		return frames, 14, True
	return build


def sun_rune(color, core):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c = 32
			pulse = 0.75 + 0.25 * math.sin(i / 6 * math.tau)
			fx.ellipse(c, c, 29, 29, a(color, 45 * pulse))
			fx.ring(c, c, 30, 30, 2, a(color, 220 * pulse))
			fx.ring(c, c, 20, 20, 1, a(core, 160 * pulse))
			for k in range(12):
				ang = math.radians(k * 30 + i * 5)
				fx.line(c + math.cos(ang) * 21, c + math.sin(ang) * 21,
						c + math.cos(ang) * (26 if k % 2 else 28), c + math.sin(ang) * (26 if k % 2 else 28), a(color, 220 * pulse))
			fx.glow(c, c, 8, a(core, 120 * pulse))
			frames.append(fx.img)
		return frames, 10, True
	return build


def sun_blast(color, core):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c, t = 32, i / 5
			r = 6 + 24 * t
			fade = 1 - t * 0.85
			fx.glow(c, c, 30 * (1 - t * 0.5), a(core, 200 * fade))
			fx.ring(c, c, r, r, 2, a(color, 255 * fade))
			for k in range(16):
				ang = math.radians(k * 22.5)
				fx.line(c + math.cos(ang) * r * 0.6, c + math.sin(ang) * r * 0.6,
						c + math.cos(ang) * (r + 3), c + math.sin(ang) * (r + 3), a(WHITE if i < 2 else color, 230 * fade))
			frames.append(fx.img)
		return frames, 16, False
	return build


def dome(color, core, kind="shield"):
	"""Cupula sobre el cuerpo (48x48, centrada en el pecho)."""
	def build():
		frames = []
		for i in range(6):
			fx = Layer(48, 48)
			c = 24
			pulse = 0.75 + 0.25 * math.sin(i / 6 * math.tau)
			if kind == "shield":
				fx.ellipse(c, c, 17, 21, a(color, 40 * pulse))
				fx.ring(c, c, 17, 21, 1, a(color, 200 * pulse))
				for k in range(6):
					ang = math.radians(k * 60 + i * 10)
					fx.px(c + math.cos(ang) * 15, c + math.sin(ang) * 19, a(core, 240))
				fx.ring(c, c, 17, 21, 1, a(core, 230), -130 + i * 12, -90 + i * 12)
			elif kind == "rays":
				for k in range(5):
					x = c - 12 + k * 6 + (i % 2)
					tt = (i + k * 2) % 6
					fx.line(x, c - 22 + tt * 2, x, c - 16 + tt * 2, a(color, 200))
					fx.px(x, c - 22 + tt * 2, a(core, 230))
				fx.ring(c, c + 18, 14, 4, 1, a(color, 150 * pulse))
			elif kind == "threads":
				for k in range(3):
					for t in range(24):
						ang = math.radians(t * 15 + i * 20 + k * 120)
						x = c + math.cos(ang) * 15
						y = c + math.sin(ang) * 20 + math.sin(ang * 3 + k) * 2
						if t % 2 == 0:
							fx.blend_px(x, y, a(color if t % 4 else core, 180))
			elif kind == "edge":
				for k in range(4):
					ang = math.radians(i * 30 + k * 90)
					x, y = c + math.cos(ang) * 14, c + math.sin(ang) * 18
					fx.line(x, y, x - math.sin(ang) * 5, y + math.cos(ang) * 5, a(color, 230))
					fx.px(x, y, a(core, 255))
				fx.ring(c, c, 16, 20, 1, a(color, 60 * pulse))
			frames.append(fx.img)
		return frames, 10, True
	return build


def thread_snare(color, core):
	"""Telegrafo/estallido de Ligadura: hilos que se cierran hacia el centro."""
	def build_rune():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c = 32
			pulse = 0.75 + 0.25 * math.sin(i / 6 * math.tau)
			fx.ring(c, c, 30, 30, 2, a(color, 210 * pulse))
			fx.ellipse(c, c, 28, 28, a(VEIL_DARK, 60))
			for k in range(6):
				ang = math.radians(k * 60 + i * 8)
				fx.line(c + math.cos(ang) * 28, c + math.sin(ang) * 28, c + math.cos(ang + 1.2) * 10,
						c + math.sin(ang + 1.2) * 10, a(color, 150 * pulse))
			fx.glow(c, c, 5, a(core, 160 * pulse))
			frames.append(fx.img)
		return frames, 10, True

	def build_blast():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c, t = 32, i / 5
			r = 30 - 24 * t
			fade = 1 - max(0.0, (t - 0.5) * 2)
			for k in range(10):
				ang = math.radians(k * 36 + t * 60)
				fx.line(c + math.cos(ang) * 30, c + math.sin(ang) * 30, c + math.cos(ang) * r, c + math.sin(ang) * r,
						a(color, 220 * fade))
			fx.glow(c, c, 6 + 6 * t, a(core, 220 * fade))
			frames.append(fx.img)
		return frames, 16, False
	return build_rune, build_blast


SNARE_RUNE, SNARE_BLAST = thread_snare(VEIL, VEIL_CORE)

EFFECTS = {
	# --- Dawnkeeper ---
	"dawn_lance_projectile": energy_bolt(DAWN, DAWN_CORE),
	"dawn_impact": burst(DAWN, 32, 10),
	"sun_rune": sun_rune(DAWN, DAWN_CORE),
	"sun_blast": sun_blast(DAWN, DAWN_CORE),
	"aegis_aura": dome(DAWN, DAWN_CORE, "shield"),
	"renewal_aura": dome(DAWN, DAWN_CORE, "rays"),
	"dazzled_mark": feet_mark(DAWN, "wisps"),
	# --- Shadowblade ---
	"crimson_slash": slash(CRIMSON),
	"crimson_whirl_blast": lambda: blade_whirl(CRIMSON, (220, 224, 236, 255)),
	"exposed_mark": feet_mark(CRIMSON, "drops"),
	"nightedge_aura": dome(CRIMSON, (255, 220, 220, 255), "edge"),
	# --- Veilbinder ---
	"veil_bolt_projectile": energy_bolt(VEIL, VEIL_CORE, 20),
	"veil_impact": burst(VEIL, 32, 8),
	"rupture_projectile": energy_bolt((180, 120, 255, 255), VEIL_CORE, 28),
	"rupture_impact": burst((180, 120, 255, 255), 40, 12),
	"snare_rune": SNARE_RUNE,
	"snare_blast": SNARE_BLAST,
	"sapped_mark": feet_mark((150, 110, 220, 255), "wisps"),
	"bound_mark": feet_mark(VEIL, "net"),
	"woven_aura": dome(VEIL, VEIL_CORE, "threads"),
	"torn_veil_aura": body_aura((180, 120, 255, 255), "cracks"),
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	out_dir = os.path.join(root, "art", "vfx", "gdd")
	os.makedirs(out_dir, exist_ok=True)
	for name, build in EFFECTS.items():
		frames, fps, loop = build()
		w, h = frames[0].size
		img, layout = sheet([("default", frames)], w, h)
		img.save(os.path.join(out_dir, f"{name}.png"))
		write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"), f"res://art/vfx/gdd/{name}.png",
			w, h, layout, [("default", fps, loop)])
	print("ok", len(EFFECTS), "efectos")


if __name__ == "__main__":
	main()
