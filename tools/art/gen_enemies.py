"""Genera los sprites de los enemigos PvE de la Cripta Olvidada y sus VFX.

Uso (desde la raiz del repo):
	python3 tools/art/gen_enemies.py

| Enemigo            | Silueta                                  | Lectura en combate        |
| ------------------ | ---------------------------------------- | ------------------------- |
| Necrofago (ghoul)  | Encorvado, flaco, brazos largos y garras | Rapido, cuerpo a cuerpo   |
| Bruto (brute)      | Masivo, hombrera de hueso, punos enormes | Lento, golpes y pisoton   |
| Hechicero Maldito  | Calavera encapuchada que flota, varita   | A distancia, proyectiles  |

Mismo formato que los heroes: frame 64x48, pies en y=44, mirando a la
derecha. VFX en art/vfx/enemies/.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, compose, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

W, H = 64, 48
CX = 32
FEET_Y = 44
OUTLINE = (14, 12, 16, 255)
SHADOW = (6, 4, 10, 95)
BONE = (222, 214, 188, 255)
BONE_DARK = (150, 140, 118, 255)
CLOTH = (86, 62, 44, 255)


def a(c, alpha):
	return (c[0], c[1], c[2], int(max(0, min(255, alpha))))


def _frame():
	shadow, body, fx = Layer(W, H), Layer(W, H), Layer(W, H)
	return shadow, body, fx


# ------------------------------------------------------------------ ghoul

G_SKIN = (118, 150, 104, 255)
G_DARK = (70, 96, 68, 255)
G_LIGHT = (164, 194, 142, 255)
G_EYE = (255, 222, 90, 255)


def draw_ghoul(p: dict):
	bob, lean = p.get("bob", 0), p.get("lean", 0)
	legs = p.get("legs", (0, 0, 0, 0))
	adx, ady = p.get("arm", (0, 0))
	bdx, bdy = p.get("back_arm", (0, 0))
	shadow, body, fx = _frame()
	shadow.ellipse(CX, FEET_Y, 10, 2.5, SHADOW)
	hip = (CX - 2 + lean * 0.3, 34 + bob)
	sh = (CX + 2 + lean, 27 + bob)
	# Brazo trasero.
	bh = (CX + 6 + lean + bdx, 37 + bob + bdy)
	body.line(sh[0] - 2, sh[1] + 1, bh[0], bh[1], G_DARK, width=2)
	for k in range(3):
		body.line(bh[0], bh[1], bh[0] + 2, bh[1] + k, BONE_DARK)
	# Piernas flexionadas.
	for i, (dx, lift, col) in enumerate(((legs[0], legs[2], G_DARK), (legs[1], legs[3], G_SKIN))):
		foot = (CX - 3 + i * 5 + dx, FEET_Y - lift)
		knee = ((hip[0] + foot[0]) / 2 + 3, (hip[1] + foot[1]) / 2)
		body.line(hip[0] + i * 2, hip[1], knee[0], knee[1], col, width=2)
		body.line(knee[0], knee[1], foot[0], foot[1] - 1, col, width=2)
		body.rect(foot[0], foot[1] - 1, foot[0] + 2, foot[1], col)
	# Torso encorvado con joroba.
	body.ellipse(CX - 1 + lean * 0.7, 30 + bob, 6, 5, G_SKIN)
	body.ellipse(CX - 4 + lean * 0.6, 28 + bob, 4, 4, G_DARK)
	for k in range(3):
		body.px(CX - 4 + k * 2 + lean * 0.7, 32 + bob, G_DARK)  # costillas
	body.rect(hip[0] - 4, hip[1] - 1, hip[0] + 4, hip[1] + 2, CLOTH)
	body.line(hip[0] - 3, hip[1] + 3, hip[0] - 1, hip[1] + 5, CLOTH)
	# Cabeza adelantada.
	hx, hy = CX + 6 + lean, 26 + bob
	body.ellipse(hx, hy, 3.5, 3.5, G_SKIN)
	body.line(hx - 1, hy - 3, hx + 2, hy - 3, G_LIGHT)
	body.rect(hx + 1, hy + 2, hx + 4, hy + 3, G_DARK)  # mandibula
	body.px(hx + 2, hy + 2, BONE)
	body.px(hx + 4, hy + 2, BONE)
	body.px(hx + 2, hy - 1, G_EYE)
	# Brazo delantero largo con garras.
	fh = (CX + 9 + lean + adx, 36 + bob + ady)
	body.line(sh[0] + 1, sh[1] + 1, fh[0], fh[1], G_SKIN, width=2)
	for k in range(3):
		body.line(fh[0], fh[1], fh[0] + 3, fh[1] - 1 + k * 1.5, BONE)
	body.outline(OUTLINE)
	fx.glow(hx + 2, hy - 1, 2.5, a(G_EYE, 110))
	ctx = {"hand": fh}
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


def claw_trail(alpha: int):
	def f(layer, ctx):
		x, y = ctx["hand"]
		for k in range(3):
			layer.ring(x - 4, y - 2 + k * 2, 7, 7, 1, a((240, 240, 210, 255), alpha - k * 40), 300, 390)
	return f


def ghoul_anims():
	run_legs = [(-3, 3, 0, 0), (-1, 1, 0, 2), (1, -1, 1, 0), (3, -3, 0, 0), (1, -1, 2, 0), (-1, 1, 0, 1)]
	return [
		("idle", 6, True, [draw_ghoul({"bob": b, "arm": (0, b)}) for b in (0, 0, 1, 1)]),
		("run", 12, True, [draw_ghoul({"bob": -(i % 2), "lean": 2, "legs": run_legs[i], "arm": (2, -2 + i % 3),
			"back_arm": (-6, -2)}) for i in range(6)]),
		("attack", 14, False, [
			draw_ghoul({"lean": -1, "arm": (-6, -10)}),
			draw_ghoul({"lean": 2, "arm": (2, -8)}),
			draw_ghoul({"lean": 3, "arm": (6, 0), "legs": (-2, 3, 0, 0), "fx": [claw_trail(230)]}),
			draw_ghoul({"lean": 3, "arm": (5, 3), "legs": (-2, 3, 0, 0), "fx": [claw_trail(120)]}),
			draw_ghoul({"lean": 1, "arm": (1, 1)}),
		]),
		("hurt", 14, False, [draw_ghoul({"lean": -3, "bob": 1, "arm": (-4, -3)}),
			draw_ghoul({"lean": -2, "bob": 1}), draw_ghoul({})]),
		("death", 10, False, [
			draw_ghoul({"lean": -3, "bob": 1, "arm": (-4, -3)}),
			draw_ghoul({"lean": -2, "bob": 3, "arm": (-2, 3), "legs": (-1, 2, 0, 0)}),
			draw_ghoul({"lean": 0, "bob": 6, "arm": (2, 3), "legs": (-3, 4, 0, 0)}),
			_corpse(G_SKIN, G_DARK, G_EYE, 1.0),
			_corpse(G_SKIN, G_DARK, G_EYE, 0.4),
			_corpse(G_SKIN, G_DARK, G_EYE, 0.0),
		]),
	]


def _corpse(skin, dark, eye, eye_alpha, width=10):
	shadow, body, fx = _frame()
	shadow.ellipse(CX, FEET_Y, width + 3, 2.5, SHADOW)
	y = FEET_Y - 2
	body.ellipse(CX - 2, y, width * 0.6, 2.5, skin)
	body.ellipse(CX - 4, y - 1, width * 0.35, 2, dark)
	body.ellipse(CX + width * 0.6, y, 3, 2.5, skin)
	body.line(CX - width, y + 1, CX - width * 0.5, y + 1, dark, width=2)
	body.outline(OUTLINE)
	if eye_alpha > 0:
		fx.px(CX + width * 0.6 + 1, y - 1, a(eye, 255 * eye_alpha))
	return compose(shadow, body, fx)


# ------------------------------------------------------------------ bruto

B_SKIN = (176, 104, 62, 255)
B_DARK = (116, 64, 40, 255)
B_LIGHT = (214, 148, 96, 255)
B_EYE = (255, 90, 60, 255)
IRON = (90, 90, 100, 255)


def draw_brute(p: dict):
	bob, lean, crouch = p.get("bob", 0), p.get("lean", 0), p.get("crouch", 0)
	legs = p.get("legs", (0, 0, 0, 0))
	fdx, fdy = p.get("fist", (0, 0))
	bdx, bdy = p.get("back_fist", (0, 0))
	shadow, body, fx = _frame()
	shadow.ellipse(CX, FEET_Y, 15, 3, SHADOW)
	cy = 28 + bob + crouch
	# Puno trasero.
	bf = (CX - 10 + lean + bdx, cy + 10 + bdy)
	body.line(CX - 6 + lean, cy - 4, bf[0], bf[1], B_DARK, width=4)
	body.ellipse(bf[0], bf[1], 3, 3, B_DARK)
	# Piernas cortas y gruesas.
	for i, (dx, lift, col) in enumerate(((legs[0], legs[2], B_DARK), (legs[1], legs[3], B_SKIN))):
		foot = (CX - 4 + i * 8 + dx, FEET_Y - lift)
		body.line(CX - 3 + i * 6 + lean * 0.3, cy + 7, foot[0], foot[1] - 1, col, width=4)
		body.rect(foot[0] - 2, foot[1] - 1, foot[0] + 3, foot[1], IRON)
	# Torso enorme.
	body.ellipse(CX + lean, cy, 10, 9, B_SKIN)
	body.ellipse(CX - 4 + lean, cy, 6, 8, B_DARK)
	body.ellipse(CX + 3 + lean, cy + 2, 4, 4, B_LIGHT)  # panza
	body.line(CX - 9 + lean, cy + 6, CX + 9 + lean, cy + 6, IRON, width=2)  # cinturon de hierro
	body.px(CX + 2 + lean, cy + 6, BONE)
	# Hombrera de craneo.
	body.ellipse(CX + 4 + lean, cy - 7, 5, 3.5, BONE)
	body.px(CX + 3 + lean, cy - 7, OUTLINE)
	body.px(CX + 6 + lean, cy - 7, OUTLINE)
	body.line(CX + 1 + lean, cy - 9, CX + 7 + lean, cy - 9, BONE_DARK)
	# Cabeza hundida con colmillos.
	hx, hy = CX + 4 + lean, cy - 11
	body.ellipse(hx, hy, 4, 3.5, B_SKIN)
	body.line(hx - 3, hy - 3, hx + 3, hy - 3, B_DARK)
	body.px(hx + 2, hy - 1, B_EYE)
	body.px(hx + 3, hy + 2, BONE)
	body.px(hx + 1, hy + 2, BONE)
	# Puno delantero.
	ff = (CX + 12 + lean + fdx, cy + 8 + fdy)
	body.line(CX + 6 + lean, cy - 4, ff[0], ff[1], B_SKIN, width=4)
	body.ellipse(ff[0], ff[1], 3.5, 3.5, B_SKIN)
	body.line(ff[0] - 2, ff[1] - 2, ff[0] + 2, ff[1] - 2, IRON)  # nudillera
	body.outline(OUTLINE)
	fx.glow(hx + 2, hy - 1, 2.5, a(B_EYE, 120))
	ctx = {"fist": ff}
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


def dust_ring(radius, alpha):
	def f(layer, ctx):
		layer.ring(CX + 8, FEET_Y, radius, radius * 0.3, 1, a((200, 170, 120, 255), alpha))
		for k in range(6):
			ang = math.radians(k * 60 + radius * 10)
			layer.rect(CX + 8 + math.cos(ang) * radius, FEET_Y - 2 + math.sin(ang) * radius * 0.3 - radius * 0.2,
				CX + 9 + math.cos(ang) * radius, FEET_Y - 1 + math.sin(ang) * radius * 0.3 - radius * 0.2,
				a((140, 110, 80, 255), alpha))
	return f


def brute_anims():
	run_legs = [(-3, 3, 0, 0), (-1, 1, 0, 2), (1, -1, 1, 0), (3, -3, 0, 0), (1, -1, 2, 0), (-1, 1, 0, 1)]
	return [
		("idle", 5, True, [draw_brute({"bob": b, "fist": (0, b)}) for b in (0, 0, 1, 1)]),
		("run", 9, True, [draw_brute({"bob": -(i % 2), "lean": 1, "legs": run_legs[i], "fist": (0, -2 + i % 3),
			"back_fist": (2, -1 - i % 2)}) for i in range(6)]),
		("attack", 12, False, [
			draw_brute({"lean": -1, "fist": (-6, -16), "crouch": 1}),
			draw_brute({"lean": -1, "fist": (-4, -18), "bob": -1}),
			draw_brute({"lean": 3, "fist": (4, 2), "crouch": 2, "legs": (-2, 3, 0, 0), "fx": [dust_ring(6, 230)]}),
			draw_brute({"lean": 3, "fist": (4, 2), "crouch": 2, "legs": (-2, 3, 0, 0), "fx": [dust_ring(10, 140)]}),
			draw_brute({"lean": 1, "fist": (1, 0)}),
		]),
		("cast_quake", 10, False, [
			draw_brute({"crouch": 1, "fist": (-3, -6)}),
			draw_brute({"bob": -3, "fist": (-6, -18), "back_fist": (6, -18), "legs": (0, 0, 2, 2)}),
			draw_brute({"bob": -4, "fist": (-6, -19), "back_fist": (6, -19), "legs": (0, 0, 3, 3)}),
			draw_brute({"crouch": 3, "lean": 2, "fist": (2, 4), "back_fist": (14, 3), "legs": (-3, 3, 0, 0),
				"fx": [dust_ring(8, 255)]}),
			draw_brute({"crouch": 3, "lean": 2, "fist": (2, 4), "back_fist": (14, 3), "legs": (-3, 3, 0, 0),
				"fx": [dust_ring(14, 180)]}),
			draw_brute({"crouch": 1, "fist": (0, 1), "fx": [dust_ring(18, 80)]}),
		]),
		("hurt", 12, False, [draw_brute({"lean": -2, "bob": 1, "fist": (-3, -2)}),
			draw_brute({"lean": -1}), draw_brute({})]),
		("death", 8, False, [
			draw_brute({"lean": -2, "bob": 1, "fist": (-3, -2)}),
			draw_brute({"crouch": 3, "fist": (0, 4), "legs": (-2, 3, 0, 0)}),
			draw_brute({"crouch": 6, "lean": 2, "fist": (4, 6), "back_fist": (2, 3), "legs": (-4, 4, 0, 0)}),
			_corpse(B_SKIN, B_DARK, B_EYE, 1.0, width=15),
			_corpse(B_SKIN, B_DARK, B_EYE, 0.4, width=15),
			_corpse(B_SKIN, B_DARK, B_EYE, 0.0, width=15),
		]),
	]


# --------------------------------------------------------------- hechicero

X_ROBE = (148, 40, 98, 255)
X_DARK = (88, 20, 60, 255)
X_LIGHT = (200, 80, 140, 255)
X_FIRE = (120, 255, 140, 255)
X_FIRE_DARK = (40, 170, 90, 255)


def draw_hexer(p: dict):
	"""Flota: no hay pies, el bajo de la tunica termina en jirones."""
	bob, lean = p.get("bob", 0), p.get("lean", 0)
	wand = p.get("wand", 20)
	flame = p.get("flame", 0.6)
	hem = p.get("hem", 0)
	shadow, body, fx = _frame()
	shadow.ellipse(CX, FEET_Y, 8, 2, a(SHADOW, 70))
	top = 22 + bob
	bottom = 40 + bob
	# Tunica: rombo alargado que termina en tiras.
	body.poly([(CX - 5 + lean, top), (CX + 5 + lean, top), (CX + 7 + hem, bottom - 3), (CX + 3 + hem, bottom),
		(CX + hem, bottom - 2), (CX - 3 + hem, bottom + 1), (CX - 7 + hem, bottom - 3)], X_ROBE)
	body.poly([(CX - 5 + lean, top), (CX - 1 + lean, top), (CX - 1 + hem, bottom - 2), (CX - 3 + hem, bottom + 1),
		(CX - 7 + hem, bottom - 3)], X_DARK)
	body.line(CX + 2 + lean, top + 2, CX + 4 + hem, bottom - 3, X_LIGHT)
	# Cinturon de huesos.
	for k in range(4):
		body.px(CX - 4 + k * 2 + lean, top + 8, BONE if k % 2 else BONE_DARK)
	# Capucha con calavera.
	hx, hy = CX + 1 + lean, top - 5
	body.poly([(hx - 3, hy - 5), (hx - 8, hy + 1), (hx - 4, hy + 3)], X_DARK)
	body.ellipse(hx, hy, 5, 5, X_ROBE)
	body.ellipse(hx + 2, hy + 1, 3, 3.5, BONE)
	body.px(hx + 2, hy, OUTLINE)
	body.px(hx + 4, hy, OUTLINE)
	body.line(hx + 2, hy + 3, hx + 4, hy + 3, BONE_DARK)
	# Varita torcida con llama.
	hand = (CX + 7 + lean, top + 6)
	ang = math.radians(wand)
	ux, uy = math.sin(ang), -math.cos(ang)
	tip = (hand[0] + ux * 9, hand[1] + uy * 9)
	body.line(hand[0] - ux * 3, hand[1] - uy * 3, tip[0], tip[1], BONE_DARK)
	body.px(tip[0], tip[1], BONE)
	body.line(CX + 3 + lean, top + 2, hand[0], hand[1], X_ROBE, width=2)
	body.rect(hand[0] - 1, hand[1] - 1, hand[0], hand[1], BONE)
	body.outline(OUTLINE)
	fx.glow(hx + 3, hy, 2.5, a(X_FIRE, 150))
	fx.px(hx + 2, hy, X_FIRE)
	fx.px(hx + 4, hy, X_FIRE)
	if flame > 0:
		fx.glow(tip[0], tip[1] - 1, 3 + flame * 3, a(X_FIRE, 180 * flame))
		fx.px(tip[0], tip[1] - 2, a(X_FIRE, 255))
		fx.px(tip[0], tip[1] - 3, a(X_FIRE_DARK, 220))
	ctx = {"tip": tip}
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


def hex_charge(r, alpha):
	def f(layer, ctx):
		x, y = ctx["tip"]
		layer.ring(x, y - 1, r, r, 1, a(X_FIRE, alpha))
	return f


def hexer_anims():
	return [
		("idle", 6, True, [draw_hexer({"bob": [0, -1, -1, 0, 1, 1][i], "flame": 0.5 + 0.1 * (i % 3),
			"hem": [0, 1, 0, -1, 0, 1][i]}) for i in range(6)]),
		("run", 8, True, [draw_hexer({"bob": -(i % 2), "lean": 2, "hem": -2 - (i % 2), "wand": 40}) for i in range(4)]),
		("attack", 12, False, [
			draw_hexer({"wand": -10, "flame": 0.8, "fx": [hex_charge(4, 200)]}),
			draw_hexer({"wand": -15, "flame": 1.0, "bob": -1, "fx": [hex_charge(6, 240)]}),
			draw_hexer({"wand": 60, "lean": 2, "flame": 1.0}),
			draw_hexer({"wand": 70, "lean": 2, "flame": 0.4}),
			draw_hexer({"wand": 30, "flame": 0.5}),
		]),
		("hurt", 14, False, [draw_hexer({"lean": -2, "bob": 1, "wand": 0, "flame": 0.2, "hem": 2}),
			draw_hexer({"lean": -1, "flame": 0.3}), draw_hexer({})]),
		("death", 10, False, [
			draw_hexer({"lean": -2, "bob": 1, "wand": 0, "flame": 0.2, "hem": 2}),
			draw_hexer({"bob": 3, "wand": -40, "flame": 0.1, "hem": 2}),
			draw_hexer({"bob": 6, "wand": -80, "flame": 0.0, "hem": 3}),
			_robe_pile(1.0), _robe_pile(0.5), _robe_pile(0.0),
		]),
	]


def _robe_pile(glow):
	shadow, body, fx = _frame()
	shadow.ellipse(CX, FEET_Y, 10, 2.5, SHADOW)
	body.ellipse(CX - 1, FEET_Y - 2, 8, 2.5, X_ROBE)
	body.ellipse(CX - 3, FEET_Y - 2, 4, 2, X_DARK)
	body.ellipse(CX + 6, FEET_Y - 3, 2.5, 2.5, BONE)
	body.px(CX + 6, FEET_Y - 3, OUTLINE)
	body.line(CX + 10, FEET_Y - 1, CX + 17, FEET_Y - 2, BONE_DARK)
	body.outline(OUTLINE)
	if glow > 0:
		fx.glow(CX + 17, FEET_Y - 3, 3, a(X_FIRE, 160 * glow))
	return compose(shadow, body, fx)


# ------------------------------------------------------------------- vfx

def hex_projectile():
	frames = []
	for i in range(4):
		fx = Layer(20, 14)
		cx, cy = 13, 7
		for k in range(5):
			fx.blend_px(cx - 3 - k * 2, cy + round(math.sin(i + k) * 1.2), a(X_FIRE_DARK, 200 - k * 35))
		fx.glow(cx, cy, 5, a(X_FIRE, 150))
		fx.ellipse(cx, cy, 2.5, 2, X_ROBE)
		fx.ellipse(cx + 0.5, cy, 1.5, 1.2, X_FIRE)
		fx.px(cx + 1, cy - (i % 2), (230, 255, 230, 255))
		frames.append(fx.img)
	return frames, 14, True


def hex_impact():
	frames = []
	for i in range(5):
		fx = Layer(32, 32)
		c, t = 16, i / 4
		if i < 2:
			fx.glow(c, c, 6 + 3 * i, a(X_FIRE, 220))
		fx.ring(c, c, 3 + t * 11, 3 + t * 11, 2 if i < 2 else 1, a(X_FIRE, 255 * (1 - t)))
		for k in range(6):
			ang = math.radians(k * 60 + 30)
			d = 4 + t * 10
			fx.px(c + math.cos(ang) * d, c + math.sin(ang) * d - t * 4, a(X_LIGHT, 255 * (1 - t)))
		frames.append(fx.img)
	return frames, 16, False


def claw_slash():
	frames = []
	for i in range(4):
		fx = Layer(32, 32)
		t = i / 3
		for k in range(3):
			off = (k - 1) * 4
			start = -60 + t * 40
			fx.ring(16 + off * 0.3, 16 + off, 10, 10, 2 if i < 2 else 1, a((240, 240, 210, 255), 255 * (1 - t * 0.8)),
				start, start + 110)
		frames.append(fx.img)
	return frames, 16, False


CHARACTERS = {"ghoul": ghoul_anims, "brute": brute_anims, "hexer": hexer_anims}
VFX = {"hex_bolt_projectile": hex_projectile, "hex_bolt_impact": hex_impact, "claw_slash": claw_slash}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	for name, build in CHARACTERS.items():
		anims = build()
		out_dir = os.path.join(root, "art", "characters", "enemies", name)
		os.makedirs(out_dir, exist_ok=True)
		img, layout = sheet([(n, frames) for n, _, _, frames in anims], W, H)
		img.save(os.path.join(out_dir, f"{name}_sheet.png"))
		write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"),
			f"res://art/characters/enemies/{name}/{name}_sheet.png", W, H, layout,
			[(n, fps, loop) for n, fps, loop, _ in anims])
		print("ok", name, img.size)
	out_dir = os.path.join(root, "art", "vfx", "enemies")
	os.makedirs(out_dir, exist_ok=True)
	for name, build in VFX.items():
		frames, fps, loop = build()
		w, h = frames[0].size
		img, layout = sheet([("default", frames)], w, h)
		img.save(os.path.join(out_dir, f"{name}.png"))
		write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"), f"res://art/vfx/enemies/{name}.png",
			w, h, layout, [("default", fps, loop)])
		print("ok", name)


if __name__ == "__main__":
	main()
