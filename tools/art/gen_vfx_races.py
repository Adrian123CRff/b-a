"""Genera los VFX del Picaro y el Cazador (Humano y No-muerto).

Uso (desde la raiz del repo):
	python3 tools/art/gen_vfx_races.py

Salida en art/vfx/races/: un PNG en tira + SpriteFrames "default" por
efecto. Los circulos de area (64x64) tienen radio util de 30 px, como los
del resto del juego, para que GroundAoe los escale a area_radius.
"""
from __future__ import annotations

import math
import os
import random
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

WHITE = (244, 246, 255, 255)
STEEL = (196, 204, 218, 255)
WOOD = (120, 80, 46, 255)
BONE = (224, 216, 190, 255)
TOXIC = (130, 230, 60, 255)
TOXIC_DARK = (60, 120, 30, 255)
SPECTRAL = (110, 255, 230, 255)
SPECTRAL_DARK = (30, 120, 120, 255)
AMBER = (255, 190, 90, 255)
ROPE = (190, 160, 110, 255)


def a(c, alpha):
	return (c[0], c[1], c[2], int(max(0, min(255, alpha))))


def arrow(shaft, tip, glow=None):
	def build():
		frames = []
		for i in range(2):
			fx = Layer(22, 10)
			if glow:
				fx.glow(16, 5, 4 + i, a(glow, 150))
				for k in range(4):
					fx.blend_px(4 - k, 5 + (k + i) % 2 - 0.5, a(glow, 160 - k * 35))
			fx.line(4, 5, 17, 5, shaft)
			fx.line(17, 5, 19, 5, tip)
			fx.px(18, 4, tip)
			fx.px(18, 6, tip)
			fx.line(4, 4, 6, 3, WHITE if not glow else glow)
			fx.line(4, 6, 6, 7, WHITE if not glow else glow)
			frames.append(fx.img)
		return frames, 10, True
	return build


def burst(color, size=32, shards=8, rings=True, frames_n=5):
	def build():
		frames = []
		rng = random.Random(size + shards)
		dirs = [rng.uniform(0, 360) for _ in range(shards)]
		for i in range(frames_n):
			fx = Layer(size, size)
			c, t = size / 2, i / (frames_n - 1)
			if i < 2:
				fx.glow(c, c, size * 0.2 + i * 3, a(color, 220))
			if rings:
				fx.ring(c, c, 2 + t * size * 0.35, 2 + t * size * 0.35, 1, a(color, 255 * (1 - t)))
			for ang in dirs:
				r = math.radians(ang)
				d0, d1 = 2 + t * size * 0.3, 4 + t * size * 0.38
				fx.line(c + math.cos(r) * d0, c + math.sin(r) * d0, c + math.cos(r) * d1, c + math.sin(r) * d1,
					a(WHITE if i < 2 else color, 255 * (1 - t)))
			frames.append(fx.img)
		return frames, 18, False
	return build


def slash(color):
	def build():
		frames = []
		for i in range(4):
			fx = Layer(32, 32)
			t = i / 3
			start = -80 + t * 50
			fx.ring(16, 16, 11, 11, 2 if i < 2 else 1, a(color, 255 * (1 - t * 0.8)), start, start + 120)
			fx.ring(16, 16, 8, 8, 1, a(WHITE, 200 * (1 - t)), start + 10, start + 100)
			frames.append(fx.img)
		return frames, 18, False
	return build


def blade_whirl(color=None, edge=None):
	color = color or WHITE
	edge = edge or STEEL
	frames = []
	for i in range(6):
		fx = Layer(64, 64)
		c, t = 32, i / 5
		r = 12 + 18 * min(1.0, t * 1.5)
		fade = 1 - max(0.0, (t - 0.4) / 0.6)
		fx.ring(c, c, r, r, 2, a(color, 230 * fade))
		for k in range(6):
			ang = math.radians(i * 40 + k * 60)
			x, y = c + math.cos(ang) * r, c + math.sin(ang) * r
			tx, ty = -math.sin(ang), math.cos(ang)
			fx.line(x, y, x + tx * 5, y + ty * 5, a(edge, 255 * fade))
			fx.px(x + tx * 5, y + ty * 5, a(WHITE, 255 * fade))
		frames.append(fx.img)
	return frames, 18, False


def toxic_rune(color, dark):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c = 32
			pulse = 0.7 + 0.3 * math.sin(i / 6 * math.tau)
			fx.ring(c, c, 30, 30, 2, a(color, 210 * pulse))
			fx.ellipse(c, c, 28, 28, a(dark, 60 * pulse))
			for k in range(8):
				tt = (i + k * 0.75) % 6
				ang = math.radians(k * 45 + 20)
				d = 8 + (k % 3) * 7
				x, y = c + math.cos(ang) * d, c + math.sin(ang) * d - tt * 1.5
				fx.ellipse(x, y, 1.5, 1.5, a(color, 220 * (1 - tt / 6)))
			frames.append(fx.img)
		return frames, 10, True
	return build


def toxic_cloud(color, dark):
	def build():
		frames = []
		rng = random.Random(9)
		puffs = [(rng.uniform(0, 360), rng.uniform(0.2, 0.9), rng.uniform(3, 6)) for _ in range(14)]
		for i in range(7):
			fx = Layer(64, 64)
			c, t = 32, i / 6
			grow = min(1.0, t * 1.8)
			fade = 1 - max(0.0, (t - 0.45) / 0.55)
			for ang, dist, size in puffs:
				r = math.radians(ang + i * 4)
				x = c + math.cos(r) * 28 * dist * grow
				y = c + math.sin(r) * 28 * dist * grow
				fx.ellipse(x, y, size * (0.6 + grow * 0.5), size * (0.6 + grow * 0.5), a(dark, 170 * fade))
				fx.ellipse(x - 1, y - 1, size * 0.5, size * 0.5, a(color, 200 * fade))
			fx.ring(c, c, 8 + 22 * grow, 8 + 22 * grow, 1, a(color, 230 * fade))
			frames.append(fx.img)
		return frames, 14, False
	return build


def reticle(color):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(64, 64)
			c = 32
			pulse = 0.7 + 0.3 * math.sin(i / 6 * math.tau)
			fx.ring(c, c, 30, 30, 1, a(color, 230 * pulse))
			fx.ring(c, c, 20, 20, 1, a(color, 140 * pulse), i * 15, i * 15 + 300)
			for k in range(4):
				ang = math.radians(k * 90 + 45)
				fx.line(c + math.cos(ang) * 24, c + math.sin(ang) * 24, c + math.cos(ang) * 31,
					c + math.sin(ang) * 31, a(color, 255 * pulse))
			fx.px(c, c, a(color, 255))
			frames.append(fx.img)
		return frames, 10, True
	return build


def arrow_rain(shaft, glow):
	def build():
		frames = []
		rng = random.Random(4)
		spots = [(rng.uniform(-24, 24), rng.uniform(-24, 24), rng.randint(0, 3)) for _ in range(16)]
		for i in range(7):
			fx = Layer(64, 64)
			c = 32
			for x, y, delay in spots:
				if x * x + y * y > 26 * 26:
					continue
				t = i - delay
				if t < 0:
					continue
				if t < 2:
					# Flecha cayendo.
					top = y - 12 + t * 8
					fx.line(c + x, c + top, c + x, c + top + 6, shaft)
					if glow:
						fx.blend_px(c + x, c + top + 6, a(glow, 230))
				elif t < 4:
					# Clavada + polvo.
					fx.line(c + x, c + y - 3, c + x, c + y, shaft)
					fx.ring(c + x, c + y + 1, 3 + t, 1 + t * 0.3, 1, a(glow or (200, 170, 120, 255), 180 - t * 40))
				else:
					fx.line(c + x, c + y - 3, c + x, c + y, a(shaft, 200 - (t - 4) * 60))
			frames.append(fx.img)
		return frames, 14, False
	return build


def net_trap():
	frames = []
	for i in range(5):
		fx = Layer(64, 64)
		c = 32
		t = i / 4
		r = 10 + 18 * min(1.0, t * 2)
		fade = 1 - max(0.0, (t - 0.5) / 0.5)
		for k in range(-3, 4):
			off = k * r / 3.5
			span = math.sqrt(max(r * r - off * off, 0))
			fx.line(c + off, c - span, c + off, c + span, a(ROPE, 230 * fade))
			fx.line(c - span, c + off, c + span, c + off, a(ROPE, 230 * fade))
		fx.ring(c, c, r, r, 1, a((150, 120, 80, 255), 255 * fade))
		frames.append(fx.img)
	return frames, 14, False


def wail(color=None):
	color = color or SPECTRAL
	frames = []
	for i in range(6):
		fx = Layer(64, 64)
		c, t = 32, i / 5
		for k in range(3):
			r = 6 + (t + k * 0.22) * 26
			if r > 31:
				continue
			fx.ring(c, c, r, r, 1, a(color, 240 * (1 - t) * (1 - k * 0.25)))
		for k in range(6):
			ang = math.radians(k * 60 + i * 12)
			d = 8 + t * 20
			x, y = c + math.cos(ang) * d, c + math.sin(ang) * d
			fx.px(x, y, a(WHITE, 220 * (1 - t)))
			fx.px(x + 1, y - 1, a(color, 180 * (1 - t)))
		frames.append(fx.img)
	return frames, 16, False


def feet_mark(color, kind):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(40, 20)
			cx, cy = 20, 10
			pulse = 0.7 + 0.3 * math.sin(i / 6 * math.tau)
			fx.ring(cx, cy, 16, 6, 1, a(color, 210 * pulse))
			if kind == "bubbles":
				for k in range(5):
					tt = (i + k * 1.2) % 6
					x = cx - 10 + k * 5
					y = cy + 2 - tt * 1.4
					fx.ellipse(x, y, 1, 1, a(color, 230 * (1 - tt / 6)))
			elif kind == "net":
				for k in range(-2, 3):
					fx.line(cx + k * 6 - 3, cy - 4, cx + k * 6 + 3, cy + 4, a(ROPE, 220))
					fx.line(cx + k * 6 + 3, cy - 4, cx + k * 6 - 3, cy + 4, a(ROPE, 220))
			elif kind == "roots":
				for k in range(5):
					x = cx - 12 + k * 6
					h = 3 + (k + i) % 3
					fx.line(x, cy + 2, x + (1 if k % 2 else -1), cy + 2 - h, a(color, 230))
					fx.px(x + (2 if k % 2 else -2), cy + 1 - h, a((120, 200, 90, 255), 220))
			elif kind == "drops":
				for k in range(4):
					tt = (i + k * 1.5) % 6
					x = cx - 9 + k * 6
					fx.rect(x, cy - 4 + tt, x, cy - 3 + tt, a(color, 240 * (1 - tt / 7)))
			else:  # wisps
				for k in range(3):
					ang = math.radians(i * 25 + k * 120)
					fx.px(cx + math.cos(ang) * 14, cy + math.sin(ang) * 5, a(WHITE, 230 * pulse))
					fx.px(cx + math.cos(ang) * 14 + 1, cy + math.sin(ang) * 5, a(color, 200 * pulse))
			frames.append(fx.img)
		return frames, 8, True
	return build


def body_aura(color, kind):
	def build():
		frames = []
		for i in range(6):
			fx = Layer(48, 48)
			c = 24
			if kind == "afterimage":
				for k in range(3):
					x = c - 6 - k * 4 - (i % 2)
					fx.line(x, c - 14 + k * 9, x - 6, c - 14 + k * 9, a(color, 200 - k * 50))
					fx.line(x + 2, c - 10 + k * 9, x - 3, c - 10 + k * 9, a(WHITE, 160 - k * 40))
				fx.ring(c, c, 15, 20, 1, a(color, 70))
			elif kind == "flames":
				for k in range(10):
					ang = math.radians(k * 36 + i * 10)
					x = c + math.cos(ang) * 14
					base = c + math.sin(ang) * 18
					h = 3 + (k + i) % 3
					fx.line(x, base, x, base - h, a(color, 200))
					fx.px(x, base - h, a(WHITE, 160))
			elif kind == "shards":
				for k in range(6):
					ang = math.radians(k * 60 + i * 15)
					x, y = c + math.cos(ang) * 13, c + math.sin(ang) * 17
					fx.line(x, y, x + 2, y - 2, a(BONE, 230))
					fx.px(x + 1, y, a(color, 200))
			elif kind == "leaves":
				for k in range(8):
					ang = math.radians(i * 20 + k * 45)
					x, y = c + math.cos(ang) * 15, c + math.sin(ang) * 19
					fx.rect(x, y, x + 1, y, a(color, 220))
					fx.px(x + 1, y - 1, a((200, 240, 160, 255), 200))
				fx.ring(c, c, 16, 20, 1, a(color, 50))
			elif kind == "stars":
				for k in range(3):
					ang = math.radians(i * 40 + k * 120)
					x, y = c + math.cos(ang) * 8, c - 18 + math.sin(ang) * 2.5
					fx.px(x, y, a(color, 255))
					fx.px(x - 1, y, a(color, 160))
					fx.px(x + 1, y, a(color, 160))
					fx.px(x, y - 1, a(color, 160))
					fx.px(x, y + 1, a(color, 160))
			elif kind == "cracks":
				for k in range(4):
					ang = math.radians(k * 90 + 45 + i * 5)
					x, y = c + math.cos(ang) * 12, c + math.sin(ang) * 15
					fx.line(x, y, x + math.cos(ang) * 3, y + math.sin(ang) * 3, a(color, 220))
					fx.px(x + math.cos(ang + 1) * 2, y + math.sin(ang + 1) * 2, a(color, 180))
			else:  # spectral
				for k in range(8):
					ang = math.radians(k * 45 - i * 15)
					x, y = c + math.cos(ang) * 14, c - 14 + math.sin(ang) * 4
					fx.blend_px(x, y, a(color, 210))
					fx.blend_px(x, y + 1, a(color, 120))
			frames.append(fx.img)
		return frames, 10, True
	return build


def spinning_axe():
	frames = []
	for i in range(4):
		fx = Layer(20, 20)
		c = 10
		ang = math.radians(i * 90)
		ux, uy = math.cos(ang), math.sin(ang)
		fx.line(c - ux * 7, c - uy * 7, c + ux * 6, c + uy * 6, WOOD)
		hx, hy = c + ux * 5, c + uy * 5
		px_, py_ = -uy, ux
		fx.poly([(hx, hy), (hx + px_ * 5 + ux * 2, hy + py_ * 5 + uy * 2), (hx + px_ * 5 - ux * 3, hy + py_ * 5 - uy * 3)],
			STEEL)
		fx.blend_px(c - ux * 9, c - uy * 9, a((255, 120, 60, 255), 120))
		frames.append(fx.img)
	return frames, 16, True


def thorns(color):
	def build():
		frames = []
		rng = random.Random(12)
		spikes = [(rng.uniform(-24, 24), rng.uniform(-24, 24)) for _ in range(16)]
		for i in range(6):
			fx = Layer(64, 64)
			c, t = 32, i / 5
			grow = min(1.0, t * 2.5)
			fade = 1 - max(0.0, (t - 0.5) / 0.5)
			for x, y in spikes:
				if x * x + y * y > 26 * 26:
					continue
				h = 5 * grow
				fx.line(c + x, c + y, c + x - 1, c + y - h, a(color, 255 * fade))
				fx.px(c + x - 1, c + y - h, a((200, 240, 160, 255), 255 * fade))
			fx.ring(c, c, 28, 28, 1, a(color, 200 * fade))
			frames.append(fx.img)
		return frames, 14, False
	return build


def bear_trap():
	frames = []
	for i in range(5):
		fx = Layer(64, 64)
		c, t = 32, i / 4
		close = min(1.0, t * 2.5)
		fade = 1 - max(0.0, (t - 0.5) / 0.5)
		fx.ring(c, c, 12, 12, 2, a(STEEL, 255 * fade))
		for k in range(8):
			ang = math.radians(k * 45)
			r0 = 12
			r1 = 12 - 8 * close
			fx.line(c + math.cos(ang) * r0, c + math.sin(ang) * r0, c + math.cos(ang + 0.2) * r1,
				c + math.sin(ang + 0.2) * r1, a(WHITE, 255 * fade))
		if i in (1, 2):
			fx.glow(c, c, 10, a((255, 120, 60, 255), 180))
		frames.append(fx.img)
	return frames, 14, False


MOON = (190, 220, 255, 255)
LEAF = (110, 190, 80, 255)
LEAF_DARK = (60, 110, 40, 255)
BLOOD = (220, 50, 40, 255)
RAGE = (255, 120, 60, 255)

EFFECTS = {
	"arrow_projectile": arrow(WOOD, STEEL),
	"necro_arrow_projectile": arrow(SPECTRAL_DARK, SPECTRAL, glow=SPECTRAL),
	"bone_arrow_projectile": arrow(BONE, (150, 140, 118, 255), glow=(200, 255, 240, 255)),
	"arrow_impact": burst(AMBER, 24, 6, rings=False, frames_n=4),
	"necro_impact": burst(SPECTRAL, 32, 8),
	"steel_slash": slash(WHITE),
	"rot_slash": slash(TOXIC),
	"blade_whirl_blast": lambda: blade_whirl(),
	"plague_rune": toxic_rune(TOXIC, TOXIC_DARK),
	"plague_cloud": toxic_cloud(TOXIC, TOXIC_DARK),
	"volley_rune": reticle(AMBER),
	"volley_blast": arrow_rain(WOOD, None),
	"spirit_rune": reticle(SPECTRAL),
	"spirit_blast": arrow_rain(SPECTRAL_DARK, SPECTRAL),
	"net_rune": reticle(ROPE),
	"net_blast": lambda: net_trap(),
	"wail_blast": lambda: wail(),
	"poison_mark": feet_mark(TOXIC, "bubbles"),
	"necrosis_mark": feet_mark(SPECTRAL, "bubbles"),
	"snared_mark": feet_mark(ROPE, "net"),
	"dread_aura": body_aura(SPECTRAL, "spectral"),
	"brittle_aura": body_aura(SPECTRAL, "shards"),
	"evasion_aura": body_aura((200, 230, 255, 255), "afterimage"),
	"undying_aura": body_aura(TOXIC, "flames"),
	# --- Elfo ---
	"moon_slash": slash(MOON),
	"moon_arrow_projectile": arrow((210, 200, 150, 255), MOON, glow=MOON),
	"root_arrow_projectile": arrow(LEAF_DARK, LEAF, glow=LEAF),
	"moon_impact": burst(MOON, 32, 8),
	"thorn_rune": reticle(LEAF),
	"thorn_blast": thorns(LEAF),
	"star_rune": reticle(MOON),
	"star_blast": arrow_rain((210, 200, 150, 255), MOON),
	"rooted_mark": feet_mark((120, 84, 50, 255), "roots"),
	"forest_veil_aura": body_aura(LEAF, "leaves"),
	# --- Orco ---
	"blood_slash": slash(BLOOD),
	"blood_whirl_blast": lambda: blade_whirl(BLOOD, (170, 170, 180, 255)),
	"serrated_arrow_projectile": arrow((90, 60, 40, 255), (170, 170, 180, 255)),
	"axe_projectile": lambda: spinning_axe(),
	"blood_impact": burst(BLOOD, 32, 8),
	"war_cry_blast": lambda: wail(RAGE),
	"trap_rune": reticle(STEEL),
	"trap_blast": lambda: bear_trap(),
	"bleed_mark": feet_mark(BLOOD, "drops"),
	"stunned_aura": body_aura((255, 230, 120, 255), "stars"),
	"intimidated_aura": body_aura(RAGE, "cracks"),
	"frenzy_aura": body_aura(RAGE, "flames"),
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	out_dir = os.path.join(root, "art", "vfx", "races")
	os.makedirs(out_dir, exist_ok=True)
	for name, build in EFFECTS.items():
		frames, fps, loop = build()
		w, h = frames[0].size
		img, layout = sheet([("default", frames)], w, h)
		img.save(os.path.join(out_dir, f"{name}.png"))
		write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"), f"res://art/vfx/races/{name}.png",
			w, h, layout, [("default", fps, loop)])
	print("ok", len(EFFECTS), "efectos")


if __name__ == "__main__":
	main()
