"""Genera los sprites de las clases con variante de raza (Picaro y Cazador,
cada una en Humano y No-muerto) y sus SpriteFrames.

Uso (desde la raiz del repo):
	python3 tools/art/gen_races.py

Un mismo cuerpo humanoide con dos "looks" por raza:
- Humano: piel calida, cuero y tela de colores vivos, armas de acero.
- No-muerto: piel gris verdosa, ojos que brillan, mandibula de hueso
  asomando, ropa hecha jirones y armas con veneno o energia espectral.

Las animaciones son las mismas por clase para ambas razas (cambia el
look y los efectos), asi cada habilidad apunta a una animacion comun.
Frame 64x48, pies en y=44, mirando a la derecha.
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
OUTLINE = (14, 12, 18, 255)
SHADOW = (6, 4, 10, 95)
STEEL = (196, 204, 218, 255)
STEEL_DARK = (110, 116, 132, 255)
BONE = (224, 216, 190, 255)
BONE_DARK = (150, 140, 118, 255)
WOOD = (120, 80, 46, 255)
WOOD_DARK = (78, 50, 30, 255)
STRING = (230, 226, 210, 255)


def a(c, alpha):
	return (c[0], c[1], c[2], int(max(0, min(255, alpha))))


LOOKS = {
	"rogue_human": {
		"skin": (232, 184, 146, 255), "skin_dark": (184, 132, 100, 255),
		"main": (54, 92, 96, 255), "main_dark": (32, 56, 62, 255), "main_light": (88, 134, 136, 255),
		"accent": (196, 52, 52, 255), "pants": (52, 44, 52, 255), "boots": (70, 46, 34, 255),
		"head": "hood_mask", "eye": (40, 30, 30, 255), "eye_glow": None, "undead": False,
		"blade": STEEL, "blade_glow": None,
	},
	"rogue_undead": {
		"skin": (150, 168, 146, 255), "skin_dark": (100, 116, 100, 255),
		"main": (70, 50, 74, 255), "main_dark": (42, 28, 46, 255), "main_light": (104, 80, 106, 255),
		"accent": (110, 160, 60, 255), "pants": (44, 36, 40, 255), "boots": (50, 40, 36, 255),
		"head": "hood_mask", "eye": (214, 255, 90, 255), "eye_glow": (190, 255, 80, 140), "undead": True,
		"blade": (150, 200, 110, 255), "blade_glow": (120, 230, 60, 120),
	},
	"hunter_human": {
		"skin": (226, 176, 136, 255), "skin_dark": (176, 124, 92, 255),
		"main": (70, 116, 56, 255), "main_dark": (42, 76, 36, 255), "main_light": (112, 160, 84, 255),
		"accent": (204, 132, 52, 255), "pants": (96, 70, 46, 255), "boots": (70, 46, 34, 255),
		"head": "hair", "hair": (110, 64, 34, 255), "eye": (40, 30, 30, 255), "eye_glow": None,
		"undead": False, "bow": WOOD, "bow_dark": WOOD_DARK, "arrow_glow": None,
	},
	"hunter_undead": {
		"skin": (152, 170, 160, 255), "skin_dark": (100, 118, 110, 255),
		"main": (70, 78, 86, 255), "main_dark": (40, 46, 54, 255), "main_light": (108, 118, 126, 255),
		"accent": (90, 220, 210, 255), "pants": (46, 48, 56, 255), "boots": (44, 40, 40, 255),
		"head": "hood", "eye": (150, 255, 240, 255), "eye_glow": (110, 255, 230, 140), "undead": True,
		"bow": BONE, "bow_dark": BONE_DARK, "arrow_glow": (110, 255, 230, 170),
	},
	"rogue_elf": {
		"skin": (238, 222, 202, 255), "skin_dark": (196, 172, 150, 255),
		"main": (40, 84, 64, 255), "main_dark": (24, 52, 40, 255), "main_light": (76, 130, 96, 255),
		"accent": (200, 210, 230, 255), "pants": (40, 46, 50, 255), "boots": (60, 50, 40, 255),
		"head": "hood_mask", "eye": (90, 200, 160, 255), "eye_glow": None, "undead": False, "ears": True,
		"blade": (210, 226, 255, 255), "blade_glow": (180, 210, 255, 110), "fx": (190, 220, 255, 255),
	},
	"rogue_orc": {
		"skin": (108, 150, 80, 255), "skin_dark": (72, 104, 54, 255),
		"main": (92, 60, 44, 255), "main_dark": (58, 36, 26, 255), "main_light": (130, 92, 66, 255),
		"accent": (200, 44, 40, 255), "pants": (60, 48, 40, 255), "boots": (48, 36, 30, 255),
		"head": "mohawk", "hair": (30, 24, 24, 255), "eye": (255, 210, 60, 255), "eye_glow": None,
		"undead": False, "tusks": True, "bulk": 1,
		"blade": (170, 170, 180, 255), "blade_glow": (255, 70, 50, 110), "fx": (255, 90, 60, 255),
	},
	"hunter_elf": {
		"skin": (238, 222, 202, 255), "skin_dark": (196, 172, 150, 255),
		"main": (58, 96, 120, 255), "main_dark": (34, 60, 80, 255), "main_light": (96, 140, 166, 255),
		"accent": (220, 220, 240, 255), "pants": (50, 60, 70, 255), "boots": (60, 50, 40, 255),
		"head": "long_hair", "hair": (220, 224, 236, 255), "eye": (90, 200, 160, 255), "eye_glow": None,
		"undead": False, "ears": True, "bow": (210, 200, 150, 255), "bow_dark": (150, 130, 90, 255),
		"arrow_glow": (190, 220, 255, 150), "fx": (190, 220, 255, 255),
	},
	"hunter_orc": {
		"skin": (108, 150, 80, 255), "skin_dark": (72, 104, 54, 255),
		"main": (110, 74, 50, 255), "main_dark": (70, 46, 30, 255), "main_light": (150, 108, 72, 255),
		"accent": (200, 44, 40, 255), "pants": (70, 56, 44, 255), "boots": (48, 36, 30, 255),
		"head": "mohawk", "hair": (150, 36, 30, 255), "eye": (255, 210, 60, 255), "eye_glow": None,
		"undead": False, "tusks": True, "bulk": 1, "bow": (90, 60, 40, 255), "bow_dark": (60, 40, 26, 255),
		"arrow_glow": None, "fx": (255, 120, 60, 255),
	},
}


def draw_humanoid(look: dict, kind: str, p: dict):
	"""Pose comun:
	  bob, lean, crouch, legs=(dx_tras, dx_del, alza_tras, alza_del), sway (capa)
	  front=(dx, dy) mano delantera, back=(dx, dy) mano trasera
	  Picaro: blade=angulo de la daga delantera, back_blade=angulo de la trasera
	  Cazador: bow=angulo del arco, draw=tension 0..1 (flecha cargada si > 0)
	  glow: brillo del arma/mano 0..1 (color de raza)
	  fx: funciones extra
	"""
	bob, lean, crouch = p.get("bob", 0), p.get("lean", 0), p.get("crouch", 0)
	legs = p.get("legs", (0, 0, 0, 0))
	sway = p.get("sway", 0)
	fdx, fdy = p.get("front", (0, 0))
	bdx, bdy = p.get("back", (0, 0))
	glow = p.get("glow", 0.0)
	shadow, body, fx = Layer(W, H), Layer(W, H), Layer(W, H)
	shadow.ellipse(CX, FEET_Y, 9, 2.5, SHADOW)
	hip = 34 + bob + crouch
	sy = hip - 11
	hx, hy = CX + 1 + lean, sy - 5
	main, dark, light = look["main"], look["main_dark"], look["main_light"]

	# Capa (cazador) por detras de todo.
	if kind == "hunter":
		tatter = look["undead"]
		pts = [(CX - 4 + lean, sy), (CX + 1 + lean, sy), (CX - 4 + sway * 0.5, hip + 4),
			(CX - 8 + sway, hip + 6)]
		if tatter:
			pts += [(CX - 9 + sway, hip + 3), (CX - 10 + sway, hip + 6), (CX - 11 + sway, hip + 2)]
		pts.append((CX - 7 + sway * 0.6, sy + 3))
		body.poly(pts, dark)
		# Carcaj.
		body.line(CX - 5 + lean, sy + 1, CX - 2 + lean, sy - 4, look["bow_dark"], width=2)
		body.px(CX - 2 + lean, sy - 5, look["accent"])
		body.px(CX - 3 + lean, sy - 5, STRING)

	# Brazo trasero.
	bh = (CX - 3 + lean + bdx, sy + 8 + bdy)
	body.line(CX - 2 + lean, sy + 1, bh[0], bh[1], dark, width=2)
	body.rect(bh[0] - 1, bh[1] - 1, bh[0], bh[1], look["skin_dark"])
	if kind == "rogue":
		ang = math.radians(p.get("back_blade", 160))
		body.line(bh[0], bh[1], bh[0] + math.sin(ang) * 5, bh[1] - math.cos(ang) * 5, STEEL_DARK)

	# Piernas.
	for i, (dx, lift, col) in enumerate(((legs[0], legs[2], look["pants"]), (legs[1], legs[3], look["pants"]))):
		foot = (CX - 2 + i * 4 + dx, FEET_Y - lift)
		body.line(CX - 1 + i * 2 + lean * 0.4, hip, foot[0], foot[1] - 1, col, width=2)
		body.rect(foot[0] - 1, foot[1] - 1, foot[0] + 2, foot[1], look["boots"])

	# Torso (los orcos son mas anchos).
	bw = 4 + look.get("bulk", 0)
	body.poly([(CX - bw + lean, sy), (CX + bw + lean, sy), (CX + bw + lean * 0.5, hip + 2),
		(CX - bw + lean * 0.5, hip + 2)], main)
	body.poly([(CX - 4 + lean, sy), (CX - 1 + lean, sy), (CX - 1 + lean * 0.5, hip + 2),
		(CX - 4 + lean * 0.5, hip + 2)], dark)
	body.line(CX + 2 + lean, sy + 1, CX + 2 + lean * 0.6, hip, light)
	body.line(CX - 4 + lean * 0.5, hip - 1, CX + 4 + lean * 0.5, hip - 1, look["boots"])
	body.px(CX + 1 + lean * 0.5, hip - 1, look["accent"])
	if look["undead"]:
		# Jirones en el bajo y costillas asomando.
		for k in range(3):
			body.px(CX - 3 + k * 3 + lean * 0.5, hip + 3, main)
		body.px(CX + 1 + lean, sy + 4, BONE_DARK)
		body.px(CX + 1 + lean, sy + 6, BONE_DARK)

	# Cabeza.
	skin = look["skin"]
	body.ellipse(hx, hy, 4, 4.5, skin)
	head = look["head"]
	if head == "hood_mask":
		body.poly([(hx - 4, hy - 4), (hx + 2, hy - 6), (hx + 5, hy - 2), (hx - 6, hy + 4)], main)
		body.ellipse(hx - 1, hy - 1, 4, 4, main)
		body.poly([(hx - 3, hy - 3), (hx - 9, hy + 2), (hx - 5, hy + 3)], dark)
		# Mascara / panuelo que tapa nariz y boca.
		body.rect(hx, hy + 1, hx + 4, hy + 3, look["accent"])
		body.px(hx + 4, hy + 4, look["accent"])
		body.rect(hx + 1, hy - 1, hx + 4, hy, skin)
	elif head == "hood":
		body.ellipse(hx - 1, hy - 1, 5, 5, main)
		body.poly([(hx - 3, hy - 4), (hx - 9, hy + 1), (hx - 10, hy + 5), (hx - 5, hy + 3)], dark)
		body.ellipse(hx + 2, hy + 1, 2.5, 3, look["skin_dark"])
		body.px(hx + 3, hy + 3, BONE)
		body.px(hx + 2, hy + 3, BONE_DARK)
	elif head == "mohawk":
		# Cabeza rapada con cresta y pintura de guerra.
		hair = look["hair"]
		for k in range(6):
			body.rect(hx - 3 + k, hy - 6 + abs(k - 2) * 0.5, hx - 2 + k, hy - 4, hair)
		body.line(hx + 1, hy - 1, hx + 4, hy + 1, look["accent"])
		body.px(hx + 3, hy + 2, look["skin_dark"])
	elif head == "long_hair":
		hair = look["hair"]
		body.ellipse(hx - 1, hy - 2, 4.5, 3, hair)
		body.poly([(hx - 4, hy - 3), (hx - 6, hy + 8), (hx - 2, hy + 6), (hx - 1, hy)], hair)
		body.line(hx - 3, hy - 4, hx + 3, hy - 4, look["accent"])  # diadema
		body.px(hx + 3, hy + 2, look["skin_dark"])
	else:  # pelo con cinta
		hair = look["hair"]
		body.ellipse(hx - 1, hy - 2, 4.5, 3, hair)
		body.poly([(hx - 4, hy - 2), (hx - 8, hy + 3), (hx - 4, hy + 2)], hair)
		body.line(hx - 4, hy - 2, hx + 3, hy - 3, look["accent"])
		body.line(hx - 5, hy - 2, hx - 8, hy, look["accent"])
		body.px(hx + 3, hy + 2, look["skin_dark"])
	body.px(hx + 3, hy, look["eye"])
	if look.get("ears"):
		# Oreja puntiaguda de elfo, asomando por encima de capucha o pelo.
		body.line(hx - 1, hy + 1, hx - 5, hy - 4, skin)
		body.px(hx - 2, hy, look["skin_dark"])
	if look.get("tusks"):
		body.px(hx + 3, hy + 3, BONE)
		body.px(hx + 3, hy + 2, BONE)
		body.px(hx + 1, hy + 3, BONE)
	if look["undead"] and head != "hood":
		body.px(hx + 2, hy + 3, BONE)
		body.px(hx + 4, hy + 3, BONE)

	# Brazo delantero y arma.
	fh = (CX + 5 + lean + fdx, sy + 7 + fdy)
	body.line(CX + 2 + lean, sy + 1, fh[0], fh[1], main, width=2)
	body.rect(fh[0], fh[1] - 1, fh[0] + 1, fh[1], skin)
	ctx = {"hand": fh, "back_hand": bh, "sy": sy, "hx": hx, "hy": hy, "tip": fh}
	if kind == "rogue":
		ang = math.radians(p.get("blade", 70))
		tip = (fh[0] + math.sin(ang) * 7, fh[1] - math.cos(ang) * 7)
		body.line(fh[0], fh[1], tip[0], tip[1], look["blade"])
		body.px(fh[0] + math.cos(ang) * 1.5, fh[1] + math.sin(ang) * 1.5, look["accent"])
		ctx["tip"] = tip
		if look["blade_glow"] and glow > 0:
			fx.glow(tip[0], tip[1], 3 + 3 * glow, a(look["blade_glow"], look["blade_glow"][3] * glow / 0.5))
	else:
		bow_ang = math.radians(p.get("bow", 0))
		draw = p.get("draw", 0.0)
		ux, uy = math.cos(bow_ang), math.sin(bow_ang)  # eje del arco (perpendicular al tiro)
		dx_, dy_ = -uy, ux  # direccion del tiro rotada
		dx_, dy_ = uy * -1, ux
		shot = (math.cos(bow_ang - math.pi / 2 + math.pi / 2), math.sin(bow_ang))
		shot = (math.cos(bow_ang), math.sin(bow_ang))  # hacia donde dispara
		perp = (-shot[1], shot[0])
		pts = []
		for k in range(9):
			t = (k - 4) / 4
			x = fh[0] + 1 + perp[0] * t * 8 + shot[0] * (1 - t * t) * 3
			y = fh[1] + perp[1] * t * 8 + shot[1] * (1 - t * t) * 3
			pts.append((x, y))
		for k in range(8):
			body.line(pts[k][0], pts[k][1], pts[k + 1][0], pts[k + 1][1], look["bow"])
		top, bottom = pts[0], pts[-1]
		nock = (fh[0] + 1 - shot[0] * (draw * 7), fh[1] - shot[1] * (draw * 7))
		body.line(top[0], top[1], nock[0], nock[1], STRING)
		body.line(nock[0], nock[1], bottom[0], bottom[1], STRING)
		if draw > 0:
			tip = (nock[0] + shot[0] * 11, nock[1] + shot[1] * 11)
			body.line(nock[0], nock[1], tip[0], tip[1], WOOD if not look["undead"] else BONE_DARK)
			body.px(tip[0], tip[1], STEEL if not look["undead"] else look["accent"])
			ctx["tip"] = tip
			if look["arrow_glow"]:
				fx.glow(tip[0], tip[1], 2 + 3 * draw, a(look["arrow_glow"], look["arrow_glow"][3] * draw))
		ctx["nock"] = nock

	body.outline(OUTLINE)
	if look["eye_glow"]:
		fx.glow(hx + 3, hy, 2.5, look["eye_glow"])
		fx.px(hx + 3, hy, look["eye"])
	ctx["look"] = look
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


# ---------------------------------------------------------------- efectos

def race_color(ctx, human, undead):
	if "fx" in ctx["look"]:
		return ctx["look"]["fx"]
	return undead if ctx["look"]["undead"] else human


def slash_arc(alpha, start=-70, span=140):
	def f(layer, ctx):
		x, y = ctx["hand"]
		col = race_color(ctx, (240, 244, 255, 255), (170, 255, 110, 255))
		layer.ring(x - 2, y, 9, 9, 2, a(col, alpha), start, start + span)
	return f


def spin_ring(radius, alpha, phase):
	def f(layer, ctx):
		col = race_color(ctx, (240, 244, 255, 255), (170, 255, 110, 255))
		cy = ctx["sy"] + 8
		layer.ring(CX, cy, radius, radius * 0.45, 1, a(col, alpha))
		for k in range(4):
			ang = math.radians(phase * 50 + k * 90)
			layer.line(CX + math.cos(ang) * radius, cy + math.sin(ang) * radius * 0.45,
				CX + math.cos(ang + 0.5) * (radius - 3), cy + math.sin(ang + 0.5) * (radius - 3) * 0.45, a(col, alpha))
	return f


def speed_lines(phase):
	def f(layer, ctx):
		for k in range(3):
			y = ctx["sy"] + 3 + k * 5
			x0 = CX - 9 - ((phase + k) % 3) * 3
			layer.line(x0, y, x0 - 5, y, (220, 226, 240, 150))
	return f


def hand_glow(strength):
	def f(layer, ctx):
		x, y = ctx["back_hand"]
		col = race_color(ctx, (255, 236, 170, 255), (140, 255, 90, 255))
		if ctx["look"]["head"] == "hood" and "fx" not in ctx["look"]:
			col = (110, 255, 230, 255)
		layer.glow(x, y - 1, 3 + 4 * strength, a(col, 200 * strength))
	return f


def aura(radius, alpha, phase):
	def f(layer, ctx):
		col = race_color(ctx, (220, 240, 255, 255), (120, 230, 60, 255))
		if ctx["look"]["head"] == "hood" and "fx" not in ctx["look"]:
			col = (110, 255, 230, 255)
		cy = ctx["sy"] + 6
		for k in range(10):
			ang = math.radians(phase * 36 + k * 36)
			layer.blend_px(CX + math.cos(ang) * radius, cy + math.sin(ang) * radius * 1.3, a(col, alpha))
	return f


def tip_flash(r, alpha):
	def f(layer, ctx):
		x, y = ctx["tip"]
		col = race_color(ctx, (255, 244, 200, 255), (120, 255, 230, 255))
		if ctx["look"].get("blade_glow") and "fx" not in ctx["look"]:
			col = (150, 255, 90, 255)
		layer.glow(x, y, r, a(col, alpha))
	return f


def scream(radius, alpha):
	def f(layer, ctx):
		x, y = ctx["hx"] + 5, ctx["hy"] + 2
		for k in range(3):
			r = radius + k * 3
			layer.ring(x, y, r, r, 1, a(ctx["look"].get("fx", (110, 255, 230, 255)), alpha - k * 60), -50, 50)
	return f


# ------------------------------------------------------------ animaciones

RUN_LEGS = [(-3, 3, 0, 0), (-1, 1, 0, 2), (1, -1, 1, 0), (3, -3, 0, 0), (1, -1, 2, 0), (-1, 1, 0, 1)]


def rogue_anims(look):
	d = lambda p: draw_humanoid(look, "rogue", p)  # noqa: E731
	return [
		("idle", 6, True, [d({"bob": b, "front": (0, b), "blade": 70, "glow": 0.3}) for b in (0, 0, 1, 1, 1, 0)]),
		("run", 12, True, [d({"bob": -(i % 2), "lean": 2, "legs": RUN_LEGS[i], "front": (1, -1), "back": (-4, -2),
			"blade": 100, "back_blade": 220}) for i in range(6)]),
		("attack", 16, False, [
			d({"lean": -1, "front": (-4, -1), "blade": 80}),
			d({"lean": 3, "front": (6, -2), "blade": 90, "legs": (-2, 3, 0, 0), "glow": 1.0, "fx": [slash_arc(230)]}),
			d({"lean": 3, "front": (6, -1), "blade": 95, "legs": (-2, 3, 0, 0), "fx": [slash_arc(120)]}),
			d({"lean": 1, "front": (2, 0), "blade": 80}),
		]),
		("cast_lunge", 14, False, [
			d({"crouch": 2, "lean": 1, "front": (-2, 1), "blade": 90, "legs": (-2, 2, 0, 0)}),
			d({"crouch": 2, "lean": 4, "front": (4, -1), "blade": 95, "legs": (-4, 4, 0, 1), "fx": [speed_lines(0)]}),
		]),
		("dash", 16, True, [d({"crouch": 1, "lean": 5, "front": (6, -1), "back": (-6, -3), "blade": 95,
			"back_blade": 230, "legs": [(-5, 5, 0, 0), (-2, 2, 2, 0), (5, -5, 0, 0), (2, -2, 0, 2)][i],
			"fx": [speed_lines(i)]}) for i in range(4)]),
		("cast_spin", 16, False, [
			d({"crouch": 1, "front": (-3, 0), "back": (3, 0), "blade": 90}),
			d({"crouch": 2, "lean": -1, "front": (5, -2), "back": (-6, -2), "blade": 90, "back_blade": 270,
				"glow": 1.0, "fx": [spin_ring(10, 230, 0)]}),
			d({"crouch": 2, "lean": 1, "front": (-5, -2), "back": (5, -2), "blade": 270, "back_blade": 90,
				"glow": 1.0, "fx": [spin_ring(13, 200, 1)]}),
			d({"crouch": 2, "lean": -1, "front": (5, -2), "back": (-6, -2), "blade": 90, "back_blade": 270,
				"glow": 0.8, "fx": [spin_ring(15, 150, 2)]}),
			d({"crouch": 1, "front": (2, 0), "blade": 80, "fx": [spin_ring(17, 70, 3)]}),
		]),
		("cast_throw", 14, False, [
			d({"lean": -1, "back": (-3, -8), "front": (-1, 0), "glow": 0.5, "fx": [hand_glow(0.6)]}),
			d({"lean": -1, "back": (-2, -10), "front": (-1, 0), "glow": 0.8, "fx": [hand_glow(1.0)]}),
			d({"lean": 3, "back": (12, -4), "front": (0, 1), "legs": (-2, 3, 0, 0), "fx": [hand_glow(0.6)]}),
			d({"lean": 1, "back": (6, 0), "front": (0, 0)}),
		]),
		("cast_buff", 12, False, [
			d({"crouch": 1, "glow": 0.5, "fx": [aura(10, 150, 0)]}),
			d({"crouch": 2, "back": (2, -6), "glow": 1.0, "fx": [aura(9, 220, 1), hand_glow(0.8)]}),
			d({"crouch": 2, "back": (2, -6), "glow": 1.0, "fx": [aura(8, 255, 2), hand_glow(1.0)]}),
			d({"crouch": 1, "glow": 0.6, "fx": [aura(11, 160, 3)]}),
			d({"glow": 0.3, "fx": [aura(13, 80, 4)]}),
		]),
		("hurt", 14, False, [d({"lean": -3, "bob": 1, "front": (-3, -1), "blade": 40}),
			d({"lean": -1, "bob": 1}), d({})]),
		("death", 10, False, [
			d({"lean": -3, "bob": 1, "front": (-3, -1), "blade": 40}),
			d({"crouch": 3, "lean": -1, "front": (-1, 3), "blade": 140, "legs": (-1, 2, 0, 0)}),
			d({"crouch": 5, "lean": 1, "front": (2, 4), "blade": 160, "legs": (-3, 3, 0, 0)}),
			_fallen(look, "rogue", 1.0), _fallen(look, "rogue", 0.5), _fallen(look, "rogue", 0.0),
		]),
	]


def hunter_anims(look):
	d = lambda p: draw_humanoid(look, "hunter", p)  # noqa: E731
	return [
		("idle", 6, True, [d({"bob": b, "front": (0, b), "bow": 35, "sway": [0, 0.5, 1, 1, 0.5, 0][i]})
			for i, b in enumerate((0, 0, 1, 1, 1, 0))]),
		("run", 12, True, [d({"bob": -(i % 2), "lean": 2, "legs": RUN_LEGS[i], "front": (0, -1), "back": (-4, -2),
			"bow": 30, "sway": -1 - (i % 2)}) for i in range(6)]),
		("attack", 16, False, [
			d({"front": (3, -2), "back": (2, -2), "bow": 0, "draw": 0.4}),
			d({"front": (4, -2), "back": (-2, -2), "bow": 0, "draw": 1.0, "lean": -1}),
			d({"front": (4, -2), "back": (-1, -2), "bow": 0, "draw": 0.0, "fx": [tip_flash(4, 200)]}),
			d({"front": (2, -1), "bow": 20}),
		]),
		("cast_power", 12, False, [
			d({"front": (3, -2), "back": (2, -2), "bow": 0, "draw": 0.3, "crouch": 1}),
			d({"front": (4, -2), "back": (-2, -2), "bow": 0, "draw": 0.8, "crouch": 1, "lean": -1,
				"fx": [tip_flash(3, 160)]}),
			d({"front": (4, -2), "back": (-3, -2), "bow": 0, "draw": 1.0, "crouch": 2, "lean": -1,
				"fx": [tip_flash(5, 230)]}),
			d({"front": (5, -2), "back": (-3, -2), "bow": 0, "draw": 1.0, "crouch": 2, "lean": -1,
				"fx": [tip_flash(6, 255)]}),
			d({"front": (4, -2), "back": (0, -2), "bow": 0, "draw": 0.0, "lean": -2, "fx": [tip_flash(3, 160)]}),
			d({"front": (2, -1), "bow": 20}),
		]),
		("cast_volley", 12, False, [
			d({"front": (2, -6), "back": (0, -6), "bow": -50, "draw": 0.4}),
			d({"front": (2, -8), "back": (-2, -4), "bow": -55, "draw": 1.0, "lean": -1}),
			d({"front": (2, -8), "back": (-2, -4), "bow": -55, "draw": 0.0, "lean": -1, "fx": [tip_flash(4, 220)]}),
			d({"front": (2, -8), "back": (-2, -4), "bow": -55, "draw": 1.0, "lean": -1}),
			d({"front": (2, -8), "back": (-1, -4), "bow": -55, "draw": 0.0, "fx": [tip_flash(4, 220)]}),
			d({"front": (1, -2), "bow": 20}),
		]),
		("cast_skill", 12, False, [
			d({"back": (-2, -6), "bow": 60, "fx": [hand_glow(0.4)]}),
			d({"back": (-1, -8), "bow": 60, "lean": -1, "fx": [hand_glow(0.9)]}),
			d({"back": (10, -3), "bow": 60, "lean": 2, "legs": (-2, 3, 0, 0), "fx": [hand_glow(0.6), scream(4, 220)]}),
			d({"back": (8, -2), "bow": 60, "lean": 2, "legs": (-2, 3, 0, 0), "fx": [scream(8, 160)]}),
			d({"bow": 35}),
		]),
		("hurt", 14, False, [d({"lean": -3, "bob": 1, "bow": 40, "sway": 1.5}), d({"lean": -1, "bow": 30}), d({"bow": 35})]),
		("death", 10, False, [
			d({"lean": -3, "bob": 1, "bow": 40, "sway": 1.5}),
			d({"crouch": 3, "lean": -1, "bow": 110, "front": (0, 3), "legs": (-1, 2, 0, 0)}),
			d({"crouch": 5, "lean": 1, "bow": 140, "front": (2, 4), "legs": (-3, 3, 0, 0)}),
			_fallen(look, "hunter", 1.0), _fallen(look, "hunter", 0.5), _fallen(look, "hunter", 0.0),
		]),
	]


def _fallen(look, kind, glow):
	shadow, body, fx = Layer(W, H), Layer(W, H), Layer(W, H)
	shadow.ellipse(CX, FEET_Y, 14, 3, SHADOW)
	y = FEET_Y - 2
	body.line(CX - 12, y + 1, CX - 5, y + 1, look["pants"], width=2)
	body.ellipse(CX - 1, y, 6, 2.5, look["main"])
	body.ellipse(CX - 3, y, 3, 2, look["main_dark"])
	body.ellipse(CX + 7, y - 1, 3.5, 3, look["skin"])
	if look["head"] != "hair":
		body.ellipse(CX + 6, y - 2, 3, 2.5, look["main"])
	else:
		body.ellipse(CX + 6, y - 2, 3, 2, look["hair"])
	if kind == "rogue":
		body.line(CX + 13, FEET_Y - 1, CX + 18, FEET_Y - 2, look["blade"])
	else:
		for k in range(7):
			body.px(CX + 12 + k * 1.5, FEET_Y - 1 - math.sin(k / 6 * math.pi) * 2, look["bow"])
	body.outline(OUTLINE)
	if look["eye_glow"] and glow > 0:
		fx.px(CX + 9, y - 1, a(look["eye"], 255 * glow))
	return compose(shadow, body, fx)


BUILDERS = {
	"rogue_human": rogue_anims,
	"rogue_undead": rogue_anims,
	"hunter_human": hunter_anims,
	"hunter_undead": hunter_anims,
	"rogue_elf": rogue_anims,
	"rogue_orc": rogue_anims,
	"hunter_elf": hunter_anims,
	"hunter_orc": hunter_anims,
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	for name, build in BUILDERS.items():
		anims = build(LOOKS[name])
		out_dir = os.path.join(root, "art", "characters", name)
		os.makedirs(out_dir, exist_ok=True)
		img, layout = sheet([(n, frames) for n, _, _, frames in anims], W, H)
		img.save(os.path.join(out_dir, f"{name}_sheet.png"))
		write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"),
			f"res://art/characters/{name}/{name}_sheet.png", W, H, layout,
			[(n, fps, loop) for n, fps, loop, _ in anims])
		print("ok", name, img.size)


if __name__ == "__main__":
	main()
