"""AVISO: obsoleto para la clase jugable desde 2026-12-07: sus sprites vienen
de PixelLab (art/pixellab/, tools/art/import_pixellab.py). Ejecutar esto
los sobrescribe con el arte antiguo de 64x48.

Genera la hoja de sprites del Shadow Mage y su SpriteFrames.

Uso (desde la raiz del repo):
	python3 tools/art/gen_shadow_mage.py

Salida:
	art/characters/shadow_mage/shadow_mage_sheet.png
	art/characters/shadow_mage/shadow_mage_frames.tres

Diseno: hechicero encapuchado de tunica indigo, sin rostro visible (solo
dos ojos violetas en la sombra de la capucha), baston con un orbe de
energia umbria y jirones de sombra en el bajo de la tunica. Mira a la
derecha; Godot lo voltea con flip_h para mirar a la izquierda.

Frame de 64x48 (ancho extra para el baston extendido). Los pies estan en
y=44, centro horizontal en x=32.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import Layer, compose, sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

W = 64
H = 48
CX = 32
FEET_Y = 44

# Paleta (16 colores, pensada para leerse sobre suelo oscuro).
OUTLINE = (18, 10, 28, 255)
ROBE_DARK = (34, 20, 58, 255)
ROBE = (58, 34, 100, 255)
ROBE_LIGHT = (88, 56, 146, 255)
TRIM = (196, 176, 232, 255)
TRIM_DARK = (128, 104, 176, 255)
HOOD_INNER = (8, 4, 14, 255)
EYE = (200, 132, 255, 255)
EYE_CORE = (246, 230, 255, 255)
HAND = (150, 138, 176, 255)
STAFF = (74, 50, 42, 255)
STAFF_DARK = (44, 28, 26, 255)
METAL = (150, 150, 176, 255)
ORB = (150, 74, 240, 255)
ORB_LIGHT = (226, 190, 255, 255)
GLOW = (170, 96, 255, 150)
WISP = (110, 60, 190, 170)
SHADOW = (6, 2, 12, 90)


def draw_mage(p: dict) -> "Image":
	"""Dibuja un frame a partir de una pose.

	Claves de la pose (todas opcionales):
	  bob: desplazamiento vertical del cuerpo (positivo = abajo)
	  lean: desplazamiento horizontal del torso (positivo = adelante)
	  crouch: cuanto se hunde el torso (muerte, impacto)
	  hem: balanceo del bajo de la tunica (negativo = hacia atras)
	  feet: (dx_trasero, dx_delantero, alza_trasero, alza_delantero)
	  staff: angulo del baston en grados (0 = vertical, + = hacia delante)
	  hand: (dx, dy) extra de la mano del baston
	  orb: intensidad del orbe 0..1
	  off: posicion de la mano libre: None, "forward", "up", "side"
	  off_glow: brillo de la mano libre 0..1
	  eyes: intensidad de los ojos 0..1
	  fx: lista de funciones fx(layer_fx, ctx) para efectos extra
	"""
	bob = p.get("bob", 0)
	lean = p.get("lean", 0)
	crouch = p.get("crouch", 0)
	hem = p.get("hem", 0)
	feet = p.get("feet", (0, 0, 0, 0))
	staff_ang = p.get("staff", 8)
	hand_extra = p.get("hand", (0, 0))
	orb_i = p.get("orb", 0.6)
	off = p.get("off")
	off_glow = p.get("off_glow", 0.0)
	eyes = p.get("eyes", 0.8)

	shadow = Layer(W, H)
	body = Layer(W, H)
	fx = Layer(W, H)

	shadow.ellipse(CX, FEET_Y, 10, 2.5, SHADOW)

	sy = 23 + bob + crouch  # hombros
	hx = CX + 1 + lean  # centro de la capucha
	hy = 15 + bob + crouch

	# Pies: asoman bajo la tunica.
	bx = CX - 3 + feet[0]
	fxp = CX + 3 + feet[1]
	body.rect(bx - 1, FEET_Y - 1 - feet[2], bx + 1, FEET_Y - feet[2], STAFF_DARK)
	body.rect(fxp - 1, FEET_Y - 1 - feet[3], fxp + 2, FEET_Y - feet[3], STAFF_DARK)

	# Tunica: trapecio con bajo dentado que se balancea.
	hem_y = FEET_Y - 1
	back_sh = (CX - 6 + lean, sy)
	front_sh = (CX + 5 + lean, sy)
	hem_back = CX - 10 + hem
	hem_front = CX + 9 + hem * 0.6
	pts = [back_sh, front_sh, (hem_front, hem_y - 1)]
	# Dientes del bajo, de delante hacia atras.
	n = 6
	for i in range(1, n):
		t = i / n
		x = hem_front + (hem_back - hem_front) * t
		y = hem_y + (1 if i % 2 else -1)
		pts.append((x, y))
	pts.append((hem_back, hem_y - 1))
	body.poly(pts, ROBE)
	# Mitad trasera en sombra.
	mid_top = CX - 1 + lean
	mid_bot = CX - 1 + hem * 0.8
	body.poly([back_sh, (mid_top, sy), (mid_bot, hem_y), (hem_back + 1, hem_y - 1)], ROBE_DARK)
	# Pliegue de luz delantero y ribete.
	body.line(front_sh[0] - 2, sy + 2, hem_front - 2, hem_y - 1, ROBE_LIGHT)
	for i in range(n + 1):
		t = i / n
		x = hem_front + (hem_back - hem_front) * t
		body.px(x, hem_y - 1, TRIM if i % 2 == 0 else TRIM_DARK)
	# Faja.
	belt_y = sy + 8
	body.line(CX - 6 + lean * 0.7 + hem * 0.2, belt_y, CX + 6 + lean * 0.7, belt_y, TRIM_DARK)
	body.px(CX + 3 + lean * 0.7, belt_y, TRIM)
	body.line(CX + 2 + lean * 0.7, belt_y + 1, CX + 1 + lean * 0.5 + hem * 0.5, belt_y + 5, TRIM_DARK)

	# Esclavina sobre los hombros.
	body.ellipse(CX - 0.5 + lean, sy + 1, 7, 3, ROBE_DARK)
	body.line(CX - 6 + lean, sy + 1, CX + 6 + lean, sy + 1, ROBE)

	# Capucha: cabeza redonda con punta caida hacia atras.
	body.poly([(hx - 3, hy - 5), (hx - 10, hy + 1), (hx - 11, hy + 5), (hx - 6, hy + 3)], ROBE_DARK)
	body.ellipse(hx, hy, 6, 6, ROBE)
	body.ellipse(hx - 2, hy + 1, 4, 5, ROBE_DARK)
	# Borde iluminado de la capucha (luz cenital).
	for ang in range(200, 330, 12):
		r = math.radians(ang)
		body.px(hx + math.cos(r) * 5.5, hy + math.sin(r) * 5.5, ROBE_LIGHT)
	# Abertura de la cara.
	body.ellipse(hx + 2.5, hy + 1, 2.6, 3.6, HOOD_INNER)
	body.px(hx + 5, hy - 1, TRIM_DARK)
	body.px(hx + 5, hy + 3, TRIM_DARK)
	# Ojos.
	if eyes > 0:
		eye_c = EYE_CORE if eyes > 0.7 else EYE
		body.px(hx + 2, hy + 1, EYE)
		body.px(hx + 4, hy + 1, eye_c)
		fx.glow(hx + 3, hy + 1, 2.5 + eyes * 1.5, (EYE[0], EYE[1], EYE[2], int(90 * eyes)))

	# Baston: pasa por la mano delantera.
	hand_x = CX + 7 + lean + hand_extra[0]
	hand_y = sy + 8 + hand_extra[1]
	a = math.radians(staff_ang)
	ux, uy = math.sin(a), -math.cos(a)
	top = (hand_x + ux * 17, hand_y + uy * 17)
	bottom = (hand_x - ux * 7, hand_y - uy * 7)
	body.line(bottom[0], bottom[1], top[0], top[1], STAFF)
	body.line(bottom[0] + 1, bottom[1], (bottom[0] + hand_x) / 2 + 1, (bottom[1] + hand_y) / 2, STAFF_DARK)
	# Engaste del orbe: dos puntas de metal.
	px_, py_ = -uy, ux  # perpendicular
	ox, oy = top[0] + ux * 2.5, top[1] + uy * 2.5
	body.line(top[0], top[1], ox + px_ * 2.5, oy + py_ * 2.5, METAL)
	body.line(top[0], top[1], ox - px_ * 2.5, oy - py_ * 2.5, METAL)
	body.ellipse(ox, oy, 1.6, 1.6, ORB)
	body.px(ox - 0.5, oy - 0.5, ORB_LIGHT)
	if orb_i > 0:
		fx.glow(ox, oy, 3 + 4 * orb_i, (GLOW[0], GLOW[1], GLOW[2], int(GLOW[3] * min(orb_i, 1.0))))
		if orb_i > 0.85:
			fx.px(ox, oy, EYE_CORE)

	# Manga y mano del baston.
	body.line(front_sh[0] - 1, sy + 2, hand_x - 1, hand_y, ROBE, width=3)
	body.line(front_sh[0] - 1, sy + 1, hand_x - 1, hand_y - 1, ROBE_LIGHT)
	body.rect(hand_x - 1, hand_y - 1, hand_x, hand_y, HAND)

	# Mano libre.
	if off is not None:
		if off == "forward":
			ex, ey = CX + 12 + lean, sy + 3
		elif off == "up":
			ex, ey = CX + 5 + lean, sy - 9
		else:  # side
			ex, ey = CX - 9 + lean, sy + 5
		body.line(CX + 1 + lean, sy + 2, ex - (1 if off != "side" else -1), ey, ROBE, width=3)
		body.line(CX + 1 + lean, sy + 1, ex, ey - 1, ROBE_LIGHT)
		body.rect(ex, ey - 1, ex + 1, ey, HAND)
		if off_glow > 0:
			fx.glow(ex + 1, ey, 3 + 4 * off_glow, (ORB[0], ORB[1], ORB[2], int(180 * off_glow)))
			if off_glow > 0.6:
				fx.px(ex + 1, ey - 1, EYE_CORE)

	body.outline(OUTLINE)

	ctx = {"hx": hx, "hy": hy, "sy": sy, "orb": (ox, oy), "hem_y": hem_y, "lean": lean,
		"off_hand": (ex + 1, ey) if off is not None else None}
	for f in p.get("fx", []):
		f(fx, ctx)
	return compose(shadow, body, fx)


# ---------------------------------------------------------------- efectos

def wisps(phase: int, behind: bool = False, amount: int = 3):
	"""Jirones de sombra que suben desde el bajo de la tunica."""
	def f(layer: Layer, ctx):
		for i in range(amount):
			t = (phase + i * 2) % 6
			x = CX - 8 + i * 6 + (-(t) if behind else (t % 2))
			if behind:
				x = CX - 10 - t * 1.5 + i * 2
			y = ctx["hem_y"] - 1 - t * 1.6
			alpha = int(WISP[3] * (1 - t / 6))
			if alpha > 0:
				layer.blend_px(x, y, (WISP[0], WISP[1], WISP[2], alpha))
				layer.blend_px(x, y - 1, (WISP[0], WISP[1], WISP[2], alpha // 2))
	return f


def orb_burst(radius: float, strength: float = 1.0):
	def f(layer: Layer, ctx):
		ox, oy = ctx["orb"]
		layer.ring(ox, oy, radius, radius, 1, (ORB_LIGHT[0], ORB_LIGHT[1], ORB_LIGHT[2], int(220 * strength)))
		for k in range(6):
			ang = math.radians(k * 60 + radius * 20)
			layer.px(ox + math.cos(ang) * (radius + 2), oy + math.sin(ang) * (radius + 2), EYE)
	return f


def bolt_release(dist: float):
	"""Dardo saliendo del orbe hacia delante."""
	def f(layer: Layer, ctx):
		ox, oy = ctx["orb"]
		x = ox + dist
		layer.glow(x, oy, 4, (ORB[0], ORB[1], ORB[2], 200))
		layer.ellipse(x, oy, 2, 1.4, ORB)
		layer.px(x + 1, oy, EYE_CORE)
		for k in range(1, 4):
			layer.blend_px(x - k * 2, oy + (k % 2), (WISP[0], WISP[1], WISP[2], 200 - k * 50))
	return f


def swirl(phase: int, radius: float, count: int = 5):
	"""Particulas orbitando el orbe (carga de la Nova)."""
	def f(layer: Layer, ctx):
		ox, oy = ctx["orb"]
		for k in range(count):
			ang = math.radians(phase * 40 + k * (360 / count))
			x = ox + math.cos(ang) * radius
			y = oy + math.sin(ang) * radius * 0.8
			layer.px(x, y, EYE if k % 2 else ORB_LIGHT)
			layer.blend_px(x - math.cos(ang + 1.2), y - math.sin(ang + 1.2), (WISP[0], WISP[1], WISP[2], 140))
	return f


def ground_ring(radius: float, alpha: int):
	def f(layer: Layer, ctx):
		layer.ring(CX + 4, FEET_Y, radius, radius * 0.3, 1, (ORB[0], ORB[1], ORB[2], alpha))
		layer.ring(CX + 4, FEET_Y, radius - 2, (radius - 2) * 0.3, 1, (EYE[0], EYE[1], EYE[2], alpha // 2))
	return f


def sigil(size: float, alpha: int, phase: int = 0):
	"""Runa de la Marca de Decadencia delante de la mano libre."""
	def f(layer: Layer, ctx):
		if ctx["off_hand"] is None:
			return
		x, y = ctx["off_hand"]
		x += 3 + size
		col = (196, 70, 220, alpha)
		layer.glow(x, y, size + 2, (150, 50, 200, alpha // 2))
		layer.ring(x, y, size, size, 1, col)
		# Ojo central de la runa.
		layer.px(x, y, (EYE_CORE[0], EYE_CORE[1], EYE_CORE[2], alpha))
		for k in range(3):
			ang = math.radians(phase * 30 + k * 120)
			layer.px(x + math.cos(ang) * (size + 1.5), y + math.sin(ang) * (size + 1.5), col)
	return f


def hit_spark():
	def f(layer: Layer, ctx):
		x, y = ctx["hx"] + 6, ctx["sy"] + 2
		for k in range(5):
			ang = math.radians(k * 72 + 18)
			layer.line(x + math.cos(ang) * 2, y + math.sin(ang) * 2, x + math.cos(ang) * 4, y + math.sin(ang) * 4,
				(255, 255, 255, 220))
	return f


# ------------------------------------------------------------- animaciones

def anim_idle():
	bobs = [0, 0, 1, 1, 1, 0]
	orbs = [0.5, 0.65, 0.8, 0.95, 0.8, 0.6]
	hems = [0, 0.5, 1, 0.5, 0, -0.5]
	return [draw_mage({"bob": bobs[i], "orb": orbs[i], "hem": hems[i], "staff": 8,
		"fx": [wisps(i, amount=2)]}) for i in range(6)]


def anim_run():
	frames = []
	bobs = [0, -1, 0, 0, -1, 0]
	hems = [-2, -3, -2, -1, -2, -1]
	feet = [(-2, 2, 0, 1), (-1, 1, 0, 0), (0, 0, 1, 0), (2, -2, 1, 0), (1, -1, 0, 0), (0, 0, 0, 1)]
	for i in range(6):
		frames.append(draw_mage({"bob": bobs[i], "lean": 2, "hem": hems[i], "feet": feet[i],
			"staff": 26, "hand": (1, 1), "orb": 0.55, "fx": [wisps(i, behind=True)]}))
	return frames


def anim_attack():
	"""Dardo de Sombra: amago atras, estocada con el baston, sale el dardo."""
	poses = [
		{"lean": -1, "staff": -18, "hand": (-2, 0), "orb": 0.8},
		{"lean": 2, "staff": 48, "hand": (3, -1), "orb": 1.0, "eyes": 1.0},
		{"lean": 2, "staff": 54, "hand": (3, -1), "orb": 1.0, "eyes": 1.0, "fx": [orb_burst(3), bolt_release(4)]},
		{"lean": 1, "staff": 46, "hand": (3, 0), "orb": 0.7, "fx": [bolt_release(8)]},
		{"lean": 0, "staff": 20, "hand": (1, 0), "orb": 0.6},
	]
	return [draw_mage(p) for p in poses]


def anim_cast_nova():
	"""Nova Umbria: alza el baston, carga sombras y golpea el suelo."""
	poses = [
		{"crouch": 1, "staff": 0, "orb": 0.7},
		{"bob": -1, "staff": -4, "hand": (-2, -6), "orb": 0.9, "off": "up", "off_glow": 0.3,
			"fx": [swirl(0, 5)]},
		{"bob": -1, "staff": -4, "hand": (-2, -7), "orb": 1.0, "off": "up", "off_glow": 0.6, "eyes": 1.0,
			"fx": [swirl(1, 6), wisps(1)]},
		{"bob": -1, "staff": -4, "hand": (-2, -7), "orb": 1.0, "off": "up", "off_glow": 0.9, "eyes": 1.0,
			"fx": [swirl(2, 7, 7), orb_burst(4, 0.6), wisps(2)]},
		{"crouch": 2, "lean": 2, "staff": 34, "hand": (2, 2), "orb": 1.0, "eyes": 1.0,
			"fx": [ground_ring(8, 230)]},
		{"crouch": 2, "lean": 2, "staff": 34, "hand": (2, 2), "orb": 0.8,
			"fx": [ground_ring(14, 170)]},
		{"crouch": 1, "lean": 1, "staff": 18, "hand": (1, 1), "orb": 0.6,
			"fx": [ground_ring(19, 80)]},
	]
	return [draw_mage(p) for p in poses]


def anim_cast_mark():
	"""Marca de Decadencia: mano libre al frente, traza una runa y la lanza."""
	poses = [
		{"staff": 0, "off": "forward", "off_glow": 0.2},
		{"lean": 1, "staff": -6, "off": "forward", "off_glow": 0.5, "fx": [sigil(1.5, 150, 0)]},
		{"lean": 1, "staff": -6, "off": "forward", "off_glow": 0.8, "eyes": 1.0, "fx": [sigil(2.5, 210, 1)]},
		{"lean": 1, "staff": -6, "off": "forward", "off_glow": 1.0, "eyes": 1.0, "fx": [sigil(3.5, 255, 2)]},
		{"lean": 2, "staff": -4, "off": "forward", "off_glow": 0.5, "fx": [sigil(5, 110, 3)]},
		{"lean": 0, "staff": 4, "off": None},
	]
	return [draw_mage(p) for p in poses]


def shroud(radius: float, alpha: int, phase: int):
	"""Sombras que envuelven al mago (Velo de Sombras)."""
	def f(layer: Layer, ctx):
		cy = ctx["sy"] + 4
		for k in range(12):
			ang = math.radians(phase * 30 + k * 30)
			x = CX + math.cos(ang) * radius
			y = cy + math.sin(ang) * radius * 1.3
			layer.blend_px(x, y, (ORB[0], ORB[1], ORB[2], alpha))
			layer.blend_px(x, y - 1, (WISP[0], WISP[1], WISP[2], alpha))
			if k % 4 == 0:
				layer.blend_px(x + 1, y, (ORB_LIGHT[0], ORB_LIGHT[1], ORB_LIGHT[2], alpha))
	return f


def anim_cast_veil():
	"""Velo de Sombras: se cubre con la capa y las sombras lo envuelven."""
	poses = [
		{"staff": 0, "off": "side", "off_glow": 0.3, "fx": [shroud(14, 120, 0)]},
		{"crouch": 1, "staff": -4, "off": "up", "off_glow": 0.6, "eyes": 1.0, "fx": [shroud(12, 170, 1)]},
		{"crouch": 2, "staff": -4, "off": "up", "off_glow": 0.9, "eyes": 1.0, "fx": [shroud(10, 220, 2), wisps(1, amount=4)]},
		{"crouch": 1, "staff": 0, "off": "side", "off_glow": 0.5, "eyes": 1.0, "fx": [shroud(12, 200, 3), wisps(3, amount=4)]},
		{"staff": 6, "orb": 0.7, "fx": [shroud(15, 120, 4)]},
	]
	return [draw_mage(p) for p in poses]


def anim_hurt():
	poses = [
		{"lean": -2, "bob": 1, "staff": -14, "hand": (-2, 0), "eyes": 1.0, "orb": 0.3, "hem": 1, "fx": [hit_spark()]},
		{"lean": -1, "bob": 1, "staff": -8, "hand": (-1, 0), "eyes": 0.5, "orb": 0.4, "hem": 0.5},
		{"lean": 0, "bob": 0, "staff": 4, "eyes": 0.8, "orb": 0.5},
	]
	return [draw_mage(p) for p in poses]


def _heap_frame(size: float, eyes: float, wisp_phase: int, wisp_amount: int, staff_drop: float):
	"""Tunica vacia desplomada sobre un charco de sombra (final de la muerte)."""
	shadow = Layer(W, H)
	body = Layer(W, H)
	fx = Layer(W, H)
	shadow.ellipse(CX, FEET_Y, 13, 3, (6, 2, 12, 130))
	# Charco de sombra.
	body.ellipse(CX, FEET_Y - 0.5, 11, 1.8, ROBE_DARK)
	# Baston tirado en el suelo.
	sx0, sx1 = CX - 13, CX + 13
	sy_ = FEET_Y - 1 - staff_drop
	body.line(sx0, sy_ + 1, sx1, sy_, STAFF)
	body.ellipse(sx1 + 2, sy_ - 0.5, 1.6, 1.6, ORB if eyes > 0 else ROBE_LIGHT)
	if size > 0:
		body.ellipse(CX - 1, FEET_Y - 2 - size * 0.4, 6 + size * 0.6, 1.5 + size * 0.5, ROBE)
		body.ellipse(CX - 3, FEET_Y - 2 - size * 0.3, 3 + size * 0.3, 1 + size * 0.3, ROBE_DARK)
		body.ellipse(CX + 4, FEET_Y - 3 - size * 0.6, 2 + size * 0.3, 1.5 + size * 0.4, ROBE)
		body.line(CX - 6, FEET_Y - 1, CX + 7, FEET_Y - 1, TRIM_DARK)
	body.outline(OUTLINE)
	if eyes > 0:
		fx.glow(sx1 + 2, sy_ - 0.5, 3, (GLOW[0], GLOW[1], GLOW[2], int(120 * eyes)))
	for i in range(wisp_amount):
		t = (wisp_phase + i * 2) % 7
		x = CX - 6 + i * 4 + (t % 2)
		y = FEET_Y - 3 - t * 2
		fx.blend_px(x, y, (WISP[0], WISP[1], WISP[2], max(0, 200 - t * 28)))
		fx.blend_px(x, y - 1, (WISP[0], WISP[1], WISP[2], max(0, 120 - t * 20)))
	return compose(shadow, body, fx)


def anim_death():
	frames = [
		draw_mage({"lean": -2, "bob": 1, "staff": -14, "hand": (-2, 0), "eyes": 1.0, "orb": 0.3, "fx": [hit_spark()]}),
		draw_mage({"lean": -1, "crouch": 2, "staff": -30, "hand": (-2, 1), "eyes": 0.8, "orb": 0.3, "hem": 1}),
		draw_mage({"lean": 0, "crouch": 5, "staff": -55, "hand": (-3, 2), "eyes": 0.6, "orb": 0.2, "hem": 2,
			"fx": [wisps(0)]}),
		draw_mage({"lean": 1, "crouch": 9, "staff": -80, "hand": (-3, 3), "eyes": 0.4, "orb": 0.1, "hem": 2,
			"fx": [wisps(2, amount=4)]}),
		_heap_frame(6, 0.4, 0, 5, 0),
		_heap_frame(4, 0.3, 2, 5, 0),
		_heap_frame(2, 0.2, 4, 4, 0),
		_heap_frame(1, 0.0, 6, 2, 0),
	]
	return frames


ANIMS = [
	# nombre, fps, loop
	("idle", 6, True),
	("run", 10, True),
	("attack", 14, False),
	("cast_nova", 12, False),
	("cast_mark", 12, False),
	("cast_veil", 12, False),
	("hurt", 14, False),
	("death", 10, False),
]

BUILDERS = {
	"idle": anim_idle,
	"run": anim_run,
	"attack": anim_attack,
	"cast_nova": anim_cast_nova,
	"cast_mark": anim_cast_mark,
	"cast_veil": anim_cast_veil,
	"hurt": anim_hurt,
	"death": anim_death,
}


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	out_dir = os.path.join(root, "art", "characters", "shadow_mage")
	os.makedirs(out_dir, exist_ok=True)
	frames = [(name, BUILDERS[name]()) for name, _, _ in ANIMS]
	img, layout = sheet(frames, W, H)
	img.save(os.path.join(out_dir, "shadow_mage_sheet.png"))
	write_sprite_frames(
		os.path.join(out_dir, "shadow_mage_frames.tres"),
		"res://art/characters/shadow_mage/shadow_mage_sheet.png",
		W, H, layout, ANIMS,
	)
	print("ok", img.size, layout)


if __name__ == "__main__":
	main()
