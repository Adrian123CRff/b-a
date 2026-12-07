"""AVISO: obsoleto para la clase jugable desde 2026-12-07: sus sprites vienen
de PixelLab (art/pixellab/, tools/art/import_pixellab.py). Ejecutar esto
los sobrescribe con el arte antiguo de 64x48.

Genera la hoja de sprites de Ironveil y su SpriteFrames.

Uso (desde la raiz del repo):
	python3 tools/art/gen_ironveil.py

Diseno: caballero tanque de armadura de placas, yelmo cerrado con visera
en T y penacho rojo, sobreveste azul con ribete dorado, escudo torre
(paves) al frente y espada corta en la mano trasera. Silueta ancha y
baja, opuesta a la del Shadow Mage (alta y estrecha), para leerse al
instante en combate.

Frame de 64x48, pies en y=44, centro x=32. Mira a la derecha.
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

OUTLINE = (16, 14, 22, 255)
STEEL_DARK = (70, 76, 94, 255)
STEEL = (126, 134, 152, 255)
STEEL_LIGHT = (188, 196, 212, 255)
SHINE = (238, 242, 250, 255)
GOLD = (220, 176, 76, 255)
GOLD_DARK = (150, 106, 40, 255)
TABARD = (42, 64, 128, 255)
TABARD_DARK = (26, 38, 82, 255)
PLUME = (196, 54, 50, 255)
PLUME_DARK = (122, 30, 36, 255)
LEATHER = (84, 56, 38, 255)
VISOR = (10, 10, 16, 255)
GLINT = (255, 232, 164, 255)
SHADOW = (6, 4, 10, 95)


def draw_knight(p: dict):
	"""Pose:
	  bob, lean, crouch: igual que el mago
	  legs: (dx_trasera, dx_delantera, alza_trasera, alza_delantera)
	  shield: (dx, dy) del escudo respecto a su sitio
	  sword: angulo de la espada (0 = hacia arriba, 90 = hacia delante)
	  hand: (dx, dy) de la mano de la espada
	  sway: balanceo de penacho y sobreveste
	  glow: brillo dorado del escudo 0..1
	  fx: funciones extra fx(layer, ctx)
	"""
	bob = p.get("bob", 0)
	lean = p.get("lean", 0)
	crouch = p.get("crouch", 0)
	legs = p.get("legs", (0, 0, 0, 0))
	sdx, sdy = p.get("shield", (0, 0))
	sword_ang = p.get("sword", 35)
	hdx, hdy = p.get("hand", (0, 0))
	sway = p.get("sway", 0)
	glow = p.get("glow", 0.0)

	shadow = Layer(W, H)
	body = Layer(W, H)
	fx = Layer(W, H)
	shadow.ellipse(CX, FEET_Y, 12, 3, SHADOW)

	hip_y = 35 + bob + crouch
	sy = hip_y - 12
	hx, hy = CX + 1 + lean, sy - 5

	# Espada (mano trasera): detras del torso.
	hand_x, hand_y = CX - 5 + lean + hdx, sy + 9 + hdy
	a = math.radians(sword_ang)
	ux, uy = math.sin(a), -math.cos(a)
	tip = (hand_x + ux * 15, hand_y + uy * 15)
	body.line(hand_x + ux * 2, hand_y + uy * 2, tip[0], tip[1], STEEL_LIGHT, width=2)
	body.line(hand_x + ux * 3, hand_y + uy * 3, tip[0] - ux, tip[1] - uy, SHINE)
	px_, py_ = -uy, ux
	body.line(hand_x + ux * 2 + px_ * 3, hand_y + uy * 2 + py_ * 3,
		hand_x + ux * 2 - px_ * 3, hand_y + uy * 2 - py_ * 3, GOLD)
	body.line(hand_x, hand_y, hand_x - ux * 2, hand_y - uy * 2, LEATHER)
	body.px(hand_x - ux * 3, hand_y - uy * 3, GOLD)
	# Brazo trasero.
	body.line(CX - 4 + lean, sy + 2, hand_x, hand_y, STEEL_DARK, width=3)
	body.rect(hand_x - 1, hand_y - 1, hand_x + 1, hand_y + 1, STEEL)

	# Piernas.
	back_foot = (CX - 3 + legs[0], FEET_Y - legs[2])
	front_foot = (CX + 3 + legs[1], FEET_Y - legs[3])
	body.line(CX - 2 + lean * 0.5, hip_y, back_foot[0], back_foot[1] - 1, STEEL_DARK, width=3)
	body.rect(back_foot[0] - 1, back_foot[1] - 1, back_foot[0] + 2, back_foot[1], STEEL_DARK)
	body.line(CX + 2 + lean * 0.5, hip_y, front_foot[0], front_foot[1] - 1, STEEL, width=3)
	body.rect(front_foot[0] - 1, front_foot[1] - 1, front_foot[0] + 3, front_foot[1], STEEL)
	body.px(front_foot[0], (hip_y + front_foot[1]) / 2, STEEL_LIGHT)  # rodillera

	# Torso: peto.
	body.poly([(CX - 7 + lean, sy), (CX + 6 + lean, sy), (CX + 5 + lean * 0.5, hip_y),
		(CX - 6 + lean * 0.5, hip_y)], STEEL)
	body.poly([(CX - 7 + lean, sy), (CX - 2 + lean, sy), (CX - 2 + lean * 0.5, hip_y),
		(CX - 6 + lean * 0.5, hip_y)], STEEL_DARK)
	body.line(CX + 2 + lean, sy + 2, CX + 2 + lean * 0.6, sy + 7, STEEL_LIGHT)
	# Sobreveste.
	tx = lean * 0.5
	body.poly([(CX - 4 + lean, sy + 4), (CX + 4 + lean, sy + 4), (CX + 4 + tx + sway, hip_y + 6),
		(CX - 4 + tx + sway, hip_y + 6)], TABARD)
	body.line(CX - 4 + lean, sy + 4, CX - 4 + tx + sway, hip_y + 6, TABARD_DARK)
	body.line(CX - 4 + tx + sway, hip_y + 6, CX + 4 + tx + sway, hip_y + 6, GOLD)
	body.px(CX + tx * 1.2, sy + 8, GOLD)
	body.px(CX + tx * 1.2, sy + 7, GOLD_DARK)
	# Cinturon.
	body.line(CX - 6 + tx, hip_y, CX + 5 + tx, hip_y, LEATHER)
	body.px(CX + 1 + tx, hip_y, GOLD)

	# Hombreras.
	body.ellipse(CX - 5 + lean, sy + 1, 4, 3, STEEL_DARK)
	body.ellipse(CX + 4 + lean, sy + 1, 4, 3, STEEL)
	body.line(CX + 2 + lean, sy - 1, CX + 6 + lean, sy - 1, STEEL_LIGHT)
	body.px(CX + 4 + lean, sy + 3, GOLD)

	# Yelmo con penacho.
	for i in range(8):
		t = i / 7
		x = hx - 1 - t * 8
		y = hy - 5 + t * 3 + math.sin(t * 3 + sway) * 1.2 + sway * t
		body.rect(x, y, x + 1, y + 1, PLUME if i < 6 else PLUME_DARK)
	body.ellipse(hx, hy, 5, 5, STEEL)
	body.ellipse(hx - 2, hy + 1, 3, 4, STEEL_DARK)
	for ang in range(200, 300, 15):
		r = math.radians(ang)
		body.px(hx + math.cos(r) * 4, hy + math.sin(r) * 4, STEEL_LIGHT)
	body.line(hx + 1, hy, hx + 5, hy, VISOR)
	body.line(hx + 3, hy, hx + 3, hy + 3, VISOR)
	body.px(hx + 4, hy, GLINT)
	body.line(hx - 4, hy + 4, hx + 4, hy + 4, GOLD_DARK)

	# Escudo torre al frente.
	sx0 = CX + 6 + lean + sdx
	sy0 = sy + 1 + sdy
	sw, sh = 9, 15
	shield_pts = [(sx0, sy0), (sx0 + sw, sy0), (sx0 + sw, sy0 + sh - 4), (sx0 + sw / 2, sy0 + sh),
		(sx0, sy0 + sh - 4)]
	body.poly(shield_pts, GOLD)
	inner = [(sx0 + 1, sy0 + 1), (sx0 + sw - 1, sy0 + 1), (sx0 + sw - 1, sy0 + sh - 5),
		(sx0 + sw / 2, sy0 + sh - 2), (sx0 + 1, sy0 + sh - 5)]
	body.poly(inner, STEEL)
	body.poly([(sx0 + 1, sy0 + 1), (sx0 + sw / 2, sy0 + 1), (sx0 + sw / 2, sy0 + sh - 2),
		(sx0 + 1, sy0 + sh - 5)], STEEL_DARK)
	# Emblema: torre dorada sobre campo azul.
	ex, ey = sx0 + sw / 2, sy0 + 6
	body.rect(ex - 2, ey - 2, ex + 2, ey + 3, TABARD)
	body.rect(ex - 1, ey - 1, ex + 1, ey + 2, GOLD)
	body.px(ex - 1, ey - 2, GOLD)
	body.px(ex + 1, ey - 2, GOLD)
	body.px(sx0 + 2, sy0 + 2, SHINE)

	body.outline(OUTLINE)
	if glow > 0:
		fx.glow(sx0 + sw / 2, sy0 + sh / 2, 8 + 6 * glow, (GOLD[0], GOLD[1], GOLD[2], int(150 * glow)))
		fx.ring(sx0 + sw / 2, sy0 + sh / 2, 8 + 3 * glow, 10 + 3 * glow, 1,
			(255, 236, 170, int(200 * glow)))

	ctx = {"hx": hx, "hy": hy, "sy": sy, "hip_y": hip_y,
		"shield_front": (sx0 + sw + 1, sy0 + sh / 2), "tip": tip}
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


# ---------------------------------------------------------------- efectos

def sparks(strength: float = 1.0):
	def f(layer: Layer, ctx):
		x, y = ctx["shield_front"]
		for k in range(6):
			ang = math.radians(-70 + k * 28)
			d0, d1 = 2, 2 + 4 * strength
			layer.line(x + math.cos(ang) * d0, y + math.sin(ang) * d0,
				x + math.cos(ang) * d1, y + math.sin(ang) * d1, (255, 236, 170, int(240 * strength)))
	return f


def speed_lines(phase: int):
	def f(layer: Layer, ctx):
		for k in range(4):
			y = ctx["sy"] + 2 + k * 5
			x0 = CX - 12 - ((phase + k) % 3) * 3
			layer.line(x0, y, x0 - 6, y, (220, 226, 240, 150))
		for k in range(3):
			x = CX - 6 - k * 4 - phase % 2
			layer.blend_px(x, FEET_Y - 1 - (k % 2), (150, 130, 110, 160))
	return f


def ground_cracks(radius: float, alpha: int):
	def f(layer: Layer, ctx):
		cx = CX + 12
		layer.ring(cx, FEET_Y, radius, radius * 0.3, 1, (GOLD[0], GOLD[1], GOLD[2], alpha))
		for k in range(5):
			ang = math.radians(k * 72 + 10)
			layer.line(cx, FEET_Y, cx + math.cos(ang) * radius * 0.8,
				FEET_Y + math.sin(ang) * radius * 0.25, (90, 70, 50, alpha))
	return f


def debris(t: float):
	def f(layer: Layer, ctx):
		cx = CX + 12
		for k in range(6):
			dx = (k - 2.5) * 4 * (0.5 + t)
			y = FEET_Y - 2 - math.sin(t * math.pi) * (4 + k % 3 * 2)
			layer.rect(cx + dx, y, cx + dx + 1, y + 1, (120, 96, 70, 230))
	return f


# ------------------------------------------------------------- animaciones

def anim_idle():
	bobs = [0, 0, 0, 1, 1, 0]
	sways = [0, 0.5, 1, 1, 0.5, 0]
	return [draw_knight({"bob": bobs[i], "sway": sways[i]}) for i in range(6)]


RUN_LEGS = [(-4, 4, 0, 0), (-2, 2, 0, 2), (0, 0, 1, 1), (4, -4, 0, 0), (2, -2, 2, 0), (0, 0, 1, 1)]


def anim_run():
	bobs = [0, -1, 0, 0, -1, 0]
	return [draw_knight({"bob": bobs[i], "lean": 1, "legs": RUN_LEGS[i], "shield": (1, 0),
		"sway": -1 - (i % 2), "sword": 55}) for i in range(6)]


def anim_attack():
	"""Golpe de Escudo."""
	poses = [
		{"lean": -1, "shield": (-3, 0), "sword": 20, "legs": (-1, 2, 0, 0)},
		{"lean": 3, "shield": (5, -1), "sword": 60, "legs": (-3, 4, 0, 0)},
		{"lean": 3, "shield": (7, -1), "sword": 60, "legs": (-3, 4, 0, 0), "fx": [sparks(1.0)]},
		{"lean": 2, "shield": (4, 0), "sword": 50, "legs": (-2, 3, 0, 0), "fx": [sparks(0.5)]},
		{"lean": 0, "shield": (1, 0), "sword": 35},
	]
	return [draw_knight(p) for p in poses]


def anim_cast_charge():
	"""Arranque de la Carga de Hierro."""
	poses = [
		{"crouch": 1, "lean": 1, "shield": (1, 1), "sword": 70, "legs": (-2, 2, 0, 0)},
		{"crouch": 2, "lean": 3, "shield": (3, 1), "sword": 80, "legs": (-4, 3, 0, 0)},
		{"crouch": 2, "lean": 4, "shield": (4, 1), "sword": 85, "legs": (-5, 4, 0, 1), "fx": [speed_lines(0)]},
	]
	return [draw_knight(p) for p in poses]


def anim_dash():
	"""Bucle mientras dura la carga."""
	legs = [(-6, 5, 0, 0), (-2, 2, 2, 0), (5, -5, 0, 0), (2, -2, 0, 2)]
	return [draw_knight({"crouch": 1, "lean": 4, "shield": (4, 1), "sword": 85, "legs": legs[i],
		"sway": -2, "bob": -(i % 2), "fx": [speed_lines(i)]}) for i in range(4)]


def anim_cast_quake():
	"""Quiebratierra: salta con la espada en alto y la clava en el suelo."""
	poses = [
		{"crouch": 2, "sword": 20, "hand": (1, 0)},
		{"bob": -2, "sword": -10, "hand": (3, -10), "shield": (-1, 0), "legs": (-1, 1, 1, 1)},
		{"bob": -4, "sword": 5, "hand": (4, -11), "shield": (-1, 0), "legs": (-1, 1, 2, 2)},
		{"bob": -2, "lean": 2, "sword": 70, "hand": (8, -6), "legs": (-1, 1, 1, 1)},
		{"crouch": 3, "lean": 3, "sword": 150, "hand": (12, 2), "legs": (-3, 3, 0, 0),
			"fx": [ground_cracks(8, 255), debris(0.2)]},
		{"crouch": 3, "lean": 3, "sword": 150, "hand": (12, 2), "legs": (-3, 3, 0, 0),
			"fx": [ground_cracks(14, 200), debris(0.6)]},
		{"crouch": 1, "lean": 1, "sword": 110, "hand": (8, 1), "fx": [ground_cracks(18, 90), debris(0.95)]},
	]
	return [draw_knight(p) for p in poses]


def anim_cast_bastion():
	"""Bastion: planta el escudo y se cubre."""
	poses = [
		{"crouch": 1, "shield": (2, 0), "sword": 40},
		{"crouch": 2, "shield": (2, 3), "sword": 50, "glow": 0.3, "legs": (-2, 2, 0, 0)},
		{"crouch": 3, "shield": (2, 4), "sword": 55, "glow": 0.7, "legs": (-2, 2, 0, 0)},
		{"crouch": 3, "shield": (2, 4), "sword": 55, "glow": 1.0, "legs": (-2, 2, 0, 0)},
		{"crouch": 3, "shield": (2, 4), "sword": 55, "glow": 0.6, "legs": (-2, 2, 0, 0)},
		{"crouch": 2, "shield": (1, 2), "sword": 45, "glow": 0.2},
	]
	return [draw_knight(p) for p in poses]


def anim_hurt():
	poses = [
		{"lean": -2, "bob": 1, "shield": (-2, 1), "sword": 15, "sway": 1.5},
		{"lean": -1, "bob": 1, "shield": (-1, 0), "sword": 25, "sway": 1},
		{"lean": 0, "sword": 35},
	]
	return [draw_knight(p) for p in poses]


def _fallen(phase: float, sink: float):
	"""Caballero tendido boca abajo; phase 0..1 apaga el brillo del visor."""
	shadow = Layer(W, H)
	body = Layer(W, H)
	shadow.ellipse(CX, FEET_Y, 16, 3, SHADOW)
	y = FEET_Y - 3 + sink
	# Piernas hacia atras, cuerpo, yelmo delante.
	body.line(CX - 14, y + 1, CX - 6, y + 1, STEEL_DARK, width=3)
	body.ellipse(CX - 1, y, 7, 3, STEEL)
	body.ellipse(CX - 1, y + 1, 6, 1.5, TABARD)
	body.ellipse(CX + 9, y, 4, 3, STEEL)
	body.px(CX + 11, y, GLINT if phase < 0.5 else VISOR)
	for i in range(5):
		body.px(CX + 6 - i, y - 3 + (i % 2), PLUME)
	# Escudo caido de lado y espada en el suelo.
	body.line(CX - 4, y - 4, CX + 5, y - 4, GOLD, width=2)
	body.line(CX + 15, FEET_Y - 1, CX + 26, FEET_Y - 2, STEEL_LIGHT)
	body.line(CX + 15, FEET_Y - 3, CX + 15, FEET_Y + 0, GOLD)
	body.outline(OUTLINE)
	return compose(shadow, body)


def anim_death():
	return [
		draw_knight({"lean": -2, "bob": 1, "shield": (-2, 1), "sword": 15, "sway": 1.5}),
		draw_knight({"crouch": 3, "lean": 0, "shield": (0, 3), "sword": 80, "legs": (-2, 3, 0, 0)}),
		draw_knight({"crouch": 4, "lean": 2, "shield": (1, 3), "sword": 120, "legs": (-4, 4, 0, 0)}),
		draw_knight({"crouch": 5, "lean": 4, "shield": (2, 3), "sword": 150, "legs": (-5, 5, 0, 0)}),
		_fallen(0.0, -1),
		_fallen(0.2, 0),
		_fallen(0.6, 0),
		_fallen(1.0, 0),
	]


ANIMS = [
	("idle", 6, True),
	("run", 11, True),
	("attack", 14, False),
	("cast_charge", 14, False),
	("dash", 14, True),
	("cast_quake", 12, False),
	("cast_bastion", 12, False),
	("hurt", 14, False),
	("death", 10, False),
]

BUILDERS = {
	"idle": anim_idle,
	"run": anim_run,
	"attack": anim_attack,
	"cast_charge": anim_cast_charge,
	"dash": anim_dash,
	"cast_quake": anim_cast_quake,
	"cast_bastion": anim_cast_bastion,
	"hurt": anim_hurt,
	"death": anim_death,
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	out_dir = os.path.join(root, "art", "characters", "ironveil")
	os.makedirs(out_dir, exist_ok=True)
	frames = [(name, BUILDERS[name]()) for name, _, _ in ANIMS]
	img, layout = sheet(frames, W, H)
	img.save(os.path.join(out_dir, "ironveil_sheet.png"))
	write_sprite_frames(
		os.path.join(out_dir, "ironveil_frames.tres"),
		"res://art/characters/ironveil/ironveil_sheet.png",
		W, H, layout, ANIMS,
	)
	print("ok", img.size, layout)


if __name__ == "__main__":
	main()
