"""Rig de pixel art 64x80 para los heroes de Nexus Arena (GDD v1.1).

Dibuja un humanoide a partir de un esqueleto posable y de una "ficha"
(spec) que define proporciones, ropa, cabeza, armas y colores. Asi las
cinco clases base del GDD y las variantes de raza comparten un mismo
estilo y un mismo juego de animaciones.

Estilo (GDD 1.2 / 1.4: "pixel art moderno con iluminacion dinamica y VFX
sobre sprites"):
- Volumen: cada pieza se sombrea por su normal (esfera, cilindro) contra
  una luz clave arriba-izquierda, cuantizada en rampas de 5 tonos con
  desplazamiento de matiz (sombras frias, luces calidas).
- Luz de borde (rim light) del color de energia de la clase en el lado
  opuesto a la luz clave: es lo que da el aire "Hades".
- Contorno selectivo: el borde toma un tono oscuro del color vecino, no
  un negro plano.
- Emisivos (orbes, ojos, runas) con halo cuantizado que NO lleva
  contorno, en una capa por encima.

Frame 64x80, pies en la fila 76 (FEET_Y), mirando a la derecha; Godot lo
voltea con flip_h. El arte es original.
"""
from __future__ import annotations

import math
from PIL import Image

from pixel import Layer

W, H = 64, 80
CX = 32
FEET_Y = 76
LIGHT = (-0.5, -0.72, 0.48)
_LN = math.sqrt(sum(c * c for c in LIGHT))
LIGHT = tuple(c / _LN for c in LIGHT)
OUTLINE_BASE = (16, 10, 24)


# --------------------------------------------------------------------------
# Color
# --------------------------------------------------------------------------

def _clamp(v):
	return int(max(0, min(255, round(v))))


def mix(c0, c1, t):
	return tuple(_clamp(c0[i] * (1 - t) + c1[i] * t) for i in range(3)) + (255,)


def scale_rgb(c, k):
	return (_clamp(c[0] * k), _clamp(c[1] * k), _clamp(c[2] * k), 255)


def rgba(c, alpha):
	return (c[0], c[1], c[2], _clamp(alpha))


def ramp(base, shadow_hue=(48, 30, 96), light_hue=(255, 238, 196)):
	"""5 tonos: [profundo, sombra, medio, luz, brillo] con matiz desplazado."""
	base = tuple(base[:3]) + (255,)
	return [
		mix(scale_rgb(base, 0.36), shadow_hue, 0.32),
		mix(scale_rgb(base, 0.62), shadow_hue, 0.18),
		base,
		mix(scale_rgb(base, 1.16), light_hue, 0.16),
		mix(scale_rgb(base, 1.34), light_hue, 0.45),
	]


def hexc(s):
	s = s.lstrip("#")
	return (int(s[0:2], 16), int(s[2:4], 16), int(s[4:6], 16), 255)


# --------------------------------------------------------------------------
# Geometria
# --------------------------------------------------------------------------

def v_add(a, b):
	return (a[0] + b[0], a[1] + b[1])


def v_mul(a, k):
	return (a[0] * k, a[1] * k)


def limb_dir(deg):
	"""Angulo desde 'abajo'; positivo gira hacia delante (+x) y arriba."""
	r = math.radians(deg)
	return (math.sin(r), math.cos(r))


def screen_dir(deg):
	"""Angulo de pantalla: 0 = derecha, -90 = arriba."""
	r = math.radians(deg)
	return (math.cos(r), math.sin(r))


def rotate(p, pivot, deg):
	if not deg:
		return p
	r = math.radians(deg)
	c, s = math.cos(r), math.sin(r)
	x, y = p[0] - pivot[0], p[1] - pivot[1]
	return (pivot[0] + x * c - y * s, pivot[1] + x * s + y * c)


# --------------------------------------------------------------------------
# Sombreado
# --------------------------------------------------------------------------

def _level(nx, ny, bias=0.0):
	nz2 = 1.0 - nx * nx - ny * ny
	nz = math.sqrt(nz2) if nz2 > 0 else 0.0
	i = nx * LIGHT[0] + ny * LIGHT[1] + nz * LIGHT[2] + bias
	if i < -0.12:
		return 0
	if i < 0.32:
		return 1
	if i < 0.7:
		return 2
	if i < 0.93:
		return 3
	return 4


class Canvas:
	"""Capas del personaje: sombra, fx detras, cuerpo, fx delante."""

	def __init__(self):
		self.shadow = Layer(W, H)
		self.back = Layer(W, H)
		self.body = Layer(W, H)
		self.front = Layer(W, H)
		self.fall_pivot = (CX, FEET_Y)
		self.fall = 0.0

	def P(self, p):
		return rotate(p, self.fall_pivot, self.fall)

	# --- primitivas sombreadas sobre la capa del cuerpo -----------------
	def sphere(self, c, rx, ry, rmp, bias=0.0, layer=None):
		layer = layer or self.body
		cx, cy = self.P(c)
		for y in range(int(cy - ry) - 1, int(cy + ry) + 2):
			for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
				nx = (x - cx) / (rx + 0.4)
				ny = (y - cy) / (ry + 0.4)
				if nx * nx + ny * ny <= 1.0:
					layer.px(x, y, rmp[_level(nx, ny, bias)])

	def capsule(self, a, b, r0, r1, rmp, bias=0.0, layer=None):
		layer = layer or self.body
		a, b = self.P(a), self.P(b)
		ax, ay = a
		dx, dy = b[0] - ax, b[1] - ay
		ll = dx * dx + dy * dy or 1e-6
		rmax = max(r0, r1)
		for y in range(int(min(ay, b[1]) - rmax) - 1, int(max(ay, b[1]) + rmax) + 2):
			for x in range(int(min(ax, b[0]) - rmax) - 1, int(max(ax, b[0]) + rmax) + 2):
				t = max(0.0, min(1.0, ((x - ax) * dx + (y - ay) * dy) / ll))
				px, py = ax + dx * t, ay + dy * t
				r = r0 + (r1 - r0) * t + 0.45
				ox, oy = x - px, y - py
				d2 = ox * ox + oy * oy
				if d2 <= r * r:
					layer.px(x, y, rmp[_level(ox / r, oy / r, bias)])

	def poly(self, pts, rmp, bias=0.0, mode="cyl", layer=None, top_tilt=-0.25):
		"""Poligono sombreado como un cilindro vertical (ropa, torsos)."""
		layer = layer or self.body
		pts = [self.P(p) for p in pts]
		mask = Image.new("L", (W, H), 0)
		from PIL import ImageDraw
		ImageDraw.Draw(mask).polygon([(round(x), round(y)) for x, y in pts], fill=255)
		m = mask.load()
		bbox = mask.getbbox()
		if not bbox:
			return
		x0, y0, x1, y1 = bbox
		hgt = max(1, y1 - y0)
		for y in range(y0, y1):
			row = [x for x in range(x0, x1) if m[x, y]]
			if not row:
				continue
			lx, rx = row[0], row[-1]
			mid = (lx + rx) / 2.0
			half = max(1.0, (rx - lx) / 2.0 + 0.6)
			ny = top_tilt + 0.45 * (y - y0) / hgt
			for x in row:
				if mode == "flat":
					lv = _level(-0.25, -0.2, bias)
				else:
					nx = (x - mid) / half * 0.92
					lv = _level(nx, ny, bias)
				layer.px(x, y, rmp[lv])

	def flat_poly(self, pts, c, layer=None):
		layer = layer or self.body
		layer.poly([self.P(p) for p in pts], c)

	def line(self, a, b, c, width=1, layer=None):
		layer = layer or self.body
		a, b = self.P(a), self.P(b)
		layer.line(a[0], a[1], b[0], b[1], c, width)

	def dot(self, p, c, layer=None):
		layer = layer or self.body
		p = self.P(p)
		layer.px(p[0], p[1], c)

	def glow(self, p, radius, c, strength=1.0, layer=None):
		layer = layer or self.front
		p = self.P(p)
		layer.glow(p[0], p[1], radius, c, strength)

	# --- post proceso --------------------------------------------------
	def finish(self, rim, rim_strength=0.7):
		img = self.body.img
		src = img.copy()
		d = src.load()
		out = img.load()
		# Luz de borde: lado derecho/superior derecho (opuesto a la clave).
		if rim is not None:
			for y in range(H):
				for x in range(W):
					if d[x, y][3] < 200:
						continue
					edge = 0
					for nx, ny, wgt in ((x + 1, y, 1.0), (x + 1, y - 1, 0.6), (x, y - 1, 0.35)):
						if not (0 <= nx < W and 0 <= ny < H) or d[nx, ny][3] < 40:
							edge = max(edge, wgt)
					if edge:
						r, g, b, _ = d[x, y]
						k = rim_strength * edge
						out[x, y] = (_clamp(r + (rim[0] - r) * k), _clamp(g + (rim[1] - g) * k),
								_clamp(b + (rim[2] - b) * k), 255)
		# Contorno selectivo.
		src = img.copy()
		d = src.load()
		for y in range(H):
			for x in range(W):
				if d[x, y][3] != 0:
					continue
				best = None
				for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
					if 0 <= nx < W and 0 <= ny < H and d[nx, ny][3] > 200:
						c = d[nx, ny]
						lum = c[0] + c[1] + c[2]
						if best is None or lum < best[0]:
							best = (lum, c)
				if best:
					c = best[1]
					out[x, y] = (_clamp(c[0] * 0.22 + OUTLINE_BASE[0] * 0.7),
							_clamp(c[1] * 0.22 + OUTLINE_BASE[1] * 0.7),
							_clamp(c[2] * 0.22 + OUTLINE_BASE[2] * 0.7), 255)
		base = Image.new("RGBA", (W, H), (0, 0, 0, 0))
		for layer in (self.shadow, self.back, self.body, self.front):
			base.alpha_composite(layer.img)
		return base


# --------------------------------------------------------------------------
# Pose
# --------------------------------------------------------------------------

DEFAULT_POSE = {
	"dx": 0.0, "bob": 0.0, "lean": 0.0, "fall": 0.0, "crouch": 0.0,
	"lf_hip": 4.0, "lf_knee": 4.0, "lb_hip": -6.0, "lb_knee": 6.0,
	"af_sh": 12.0, "af_el": 18.0, "ab_sh": -10.0, "ab_el": 14.0,
	"w_front": None, "w_back": None, "head_dy": 0.0, "head_dx": 0.0,
	"cape": 0.0, "phase": 0, "glow": 0.5, "eyes": 1.0, "bow_draw": 0.0,
	"hide_front_weapon": False, "lift": 0.0,
}


def skeleton(spec, pose):
	p = dict(DEFAULT_POSE)
	p.update(pose)
	s = spec.get("scale", 1.0)
	bulk = spec.get("bulk", 1.0)
	thigh, shin = 8.6 * s, 8.4 * s
	torso_len = 17.0 * s
	hip = (CX + p["dx"], FEET_Y - thigh - shin - 0.5 + p["bob"] + p["crouch"] - p["lift"])
	lean = math.radians(p["lean"])
	up = (math.sin(lean), -math.cos(lean))
	right = (math.cos(lean), math.sin(lean))

	def T(u, v):
		return (hip[0] + right[0] * u + up[0] * v, hip[1] + right[1] * u + up[1] * v)

	neck = T(0.5, torso_len)
	j = {"hip": hip, "neck": neck, "T": T, "up": up, "right": right, "pose": p, "s": s, "bulk": bulk}
	j["head"] = (neck[0] + up[0] * 7.4 * s + p["head_dx"], neck[1] + up[1] * 7.4 * s + p["head_dy"])
	j["sh_f"] = T(2.2 * bulk, torso_len - 2.4)
	j["sh_b"] = T(-2.8 * bulk, torso_len - 2.0)
	for side, hx in (("lf", 1.4 * bulk), ("lb", -2.0 * bulk)):
		h = T(hx, 0.5)
		k = v_add(h, v_mul(limb_dir(p[side + "_hip"]), thigh))
		f = v_add(k, v_mul(limb_dir(p[side + "_hip"] - p[side + "_knee"]), shin))
		j[side] = (h, k, f)
	upper, fore = 7.2 * s, 6.8 * s
	for side, sh in (("af", j["sh_f"]), ("ab", j["sh_b"])):
		e = v_add(sh, v_mul(limb_dir(p[side + "_sh"]), upper))
		hnd = v_add(e, v_mul(limb_dir(p[side + "_sh"] + p[side + "_el"]), fore))
		j[side] = (sh, e, hnd)
	return j


# --------------------------------------------------------------------------
# Piezas
# --------------------------------------------------------------------------

def draw_shadow(cv, j, spec):
	p = j["pose"]
	w = 14 * spec.get("bulk", 1.0) * (1.0 - min(0.4, p["lift"] / 30.0))
	alpha = 110 if p["fall"] == 0 else 90
	cv.shadow.ellipse(CX + p["dx"] * 0.6 + (8 if abs(p["fall"]) > 45 else 0), FEET_Y, w + abs(p["fall"]) / 9, 3.2,
			(8, 4, 14, alpha))


def draw_leg(cv, j, spec, side):
	h, k, f = j[side]
	back = side == "lb"
	bias = -0.28 if back else 0.0
	pal = spec["pal"]
	legw = 2.5 * j["bulk"]
	cv.capsule(h, k, legw + 0.3, legw, pal["pants"], bias)
	cv.capsule(k, f, legw, legw - 0.4, pal["pants"], bias)
	# Bota
	boot = pal.get("boots", pal["pants"])
	ftip = (f[0] + 3.2 * j["s"], f[1] + 0.2)
	cv.capsule((k[0] * 0.35 + f[0] * 0.65, k[1] * 0.35 + f[1] * 0.65), f, legw + 0.1, legw + 0.2, boot, bias)
	cv.capsule(f, ftip, 1.8, 1.4, boot, bias)
	if spec.get("greaves"):
		cv.sphere(k, 2.2, 2.0, pal["metal"], bias)


def draw_arm(cv, j, spec, side):
	sh, e, hnd = j[side]
	back = side == "ab"
	bias = -0.3 if back else 0.0
	pal = spec["pal"]
	sleeve = pal.get("sleeve", pal["main"])
	armw = 2.1 * j["bulk"]
	cv.capsule(sh, e, armw + 0.3, armw, sleeve, bias)
	glove = pal.get("glove", sleeve)
	cv.capsule(e, hnd, armw, armw - 0.3, glove, bias)
	cv.sphere(hnd, 1.7, 1.7, pal.get("hand", pal["skin"]), bias)
	if spec.get("pauldrons"):
		cv.sphere(v_add(sh, (-0.5, 1.2)), 3.8 * j["bulk"], 3.0, pal["metal"], bias - 0.05)
		cv.line(v_add(sh, (-3, 2.5)), v_add(sh, (3, 2.5)), pal["trim"][3] if not back else pal["trim"][1])
	elif spec.get("shoulder_cloth"):
		cv.sphere(v_add(sh, (0, 0.5)), 3.2, 2.8, sleeve, bias)


def draw_cape(cv, j, spec):
	cape = spec.get("cape")
	if not cape:
		return
	p = j["pose"]
	T = j["T"]
	pal = spec["pal"]
	flow = p["cape"]
	length = cape.get("length", 26)
	wave = math.sin(p["phase"] * 1.3) * 1.4
	top_l, top_r = T(-4.5, 16.5), T(2.0, 17.0)
	hem_y = min(FEET_Y - 2, j["hip"][1] + length - 17 + p["crouch"] * 0.3)
	bx = j["hip"][0] - 5 - flow * 9
	pts = [top_r, top_l, (bx - 4 + wave, hem_y - 2 - flow * 6), (bx + 1, hem_y + 1 - flow * 4),
		(bx + 6 - wave, hem_y - flow * 2), (j["hip"][0] + 1, j["hip"][1] + 4)]
	cv.poly(pts, pal[cape.get("color", "cape")], bias=-0.2)
	if cape.get("trim"):
		cv.line(pts[2], pts[3], pal["trim"][2])
		cv.line(pts[3], pts[4], pal["trim"][2])


def draw_torso(cv, j, spec):
	T = j["T"]
	pal = spec["pal"]
	b = j["bulk"]
	kind = spec["torso"]
	p = j["pose"]
	lf, lb = j["lf"], j["lb"]
	feet_l = min(lf[2][0], lb[2][0])
	feet_r = max(lf[2][0], lb[2][0])
	if kind in ("robe", "long_tabard"):
		# Falda larga acampanada: el bajo sigue a las piernas.
		hem = min(FEET_Y - 1.5, max(lf[2][1], lb[2][1]) - (1.5 if kind == "robe" else 4.5))
		hem_l = min(feet_l - 3.5, j["hip"][0] - 7.5 * b)
		hem_r = max(feet_r + 3.0, j["hip"][0] + 6.5 * b)
		sway = math.sin(p["phase"] * 1.1) * 0.8 - p["cape"] * 2
		skirt = [T(-4.6 * b, 3.0), T(4.4 * b, 3.0), (hem_r + sway, hem), (hem_r - 3 + sway, hem + 1),
			((hem_l + hem_r) / 2, hem + 0.5), (hem_l + 3, hem + 1), (hem_l + sway * 0.5, hem)]
		cv.poly(skirt, pal["robe"] if "robe" in pal else pal["main"], top_tilt=-0.05)
		if spec.get("robe_trim", True):
			trim = pal["trim"]
			cv.line((hem_l + 1, hem), (hem_r + sway - 1, hem), trim[2])
			if kind == "long_tabard":
				mid_x = (hem_l + hem_r) / 2 + 1
				cv.poly([T(-1.6, 3), T(2.4, 3), (mid_x + 2.4, hem), (mid_x - 2.0, hem)], pal["tabard"], top_tilt=0)
				cv.line(T(0.4, 2), (mid_x + 0.2, hem - 1), pal["trim"][3])
	elif kind in ("tunic", "leather"):
		skirt_len = 9.0 if kind == "tunic" else 6.0
		hem_y = j["hip"][1] + skirt_len
		skirt = [T(-4.2 * b, 3), T(4.0 * b, 3), (j["hip"][0] + 5.0 * b - p["cape"] * 2, hem_y),
			(j["hip"][0] - 5.6 * b - p["cape"] * 2, hem_y)]
		cv.poly(skirt, pal.get("skirt", pal["main"]))
	elif kind == "plate":
		tasset = [T(-5.0 * b, 3.5), T(5.0 * b, 3.5), T(5.6 * b, -4.5), T(-5.8 * b, -4.5)]
		cv.poly(tasset, pal["metal"], top_tilt=-0.1)
		cv.line(T(-5.0 * b, -1), T(5.0 * b, -1), pal["metal"][1])
		# Sobreveste
		cv.poly([T(-2.2, 3), T(2.6, 3), T(2.8, -6.5), T(-2.4, -6.5)], pal["tabard"], top_tilt=0)
		cv.line(T(-2.4, -6.5), T(2.8, -6.5), pal["trim"][3])
	# Pecho
	chest_w = spec.get("chest_w", 5.0) * b
	chest = [T(-chest_w, 4.0), T(chest_w - 0.6, 4.0), T(chest_w + 0.6, 12.5), T(chest_w - 0.4, 16.8),
		T(-chest_w + 0.6, 16.8), T(-chest_w - 0.6, 12.0)]
	chest_col = pal["metal"] if kind == "plate" else pal.get("chest", pal["main"])
	cv.poly(chest, chest_col, top_tilt=-0.35)
	if kind == "plate":
		cv.line(T(0.6, 15.5), T(0.6, 6.0), pal["metal"][4])
		cv.poly([T(-2.2, 5), T(2.8, 5), T(2.6, 13), T(-2.0, 13)], pal["tabard"], top_tilt=-0.2)
		cv.line(T(0.4, 12.0), T(0.4, 6.0), pal["trim"][3])
		cv.line(T(-0.8, 10.0), T(1.8, 10.0), pal["trim"][3])
	if spec.get("sash"):
		cv.line(T(-chest_w, 15.5), T(chest_w, 6.0), pal["accent"][2], 2)
	# Cinturon
	belt = pal.get("belt", pal["trim"])
	cv.capsule(T(-chest_w, 4.6), T(chest_w - 0.6, 4.6), 1.3, 1.3, belt)
	cv.dot(T(1.2, 4.6), pal["trim"][4])
	if spec.get("collar"):
		cv.capsule(T(-3.2, 16.6), T(3.0, 16.8), 1.7, 1.7, pal[spec["collar"]])
	if spec.get("emblem"):
		e = T(0.8, 10.5)
		cv.dot(e, spec["glow_core"])
		cv.dot((e[0] + 1, e[1]), spec["glow_mid"])
		cv.dot((e[0] - 1, e[1]), spec["glow_mid"])
		cv.dot((e[0], e[1] - 1), spec["glow_mid"])
		cv.dot((e[0], e[1] + 1), spec["glow_mid"])
		cv.glow(e, 4, rgba(spec["glow_mid"], 90 * j["pose"]["glow"] + 30))


def draw_head(cv, j, spec):
	hc = j["head"]
	pal = spec["pal"]
	kind = spec["head"]
	p = j["pose"]
	s = j["s"]
	skin = pal["skin"]
	eye_c = spec.get("eye", (30, 20, 26, 255))
	eye_glow = spec.get("eye_glow")
	if kind in ("hood", "hood_mask", "cowl"):
		hood = pal[spec.get("hood_color", "hood")]
		# Punta de la capucha cayendo atras
		tip = (hc[0] - 7.5 - p["cape"] * 3, hc[1] + 3.5 + math.sin(p["phase"]) * 0.6)
		cv.poly([(hc[0] - 3, hc[1] - 6.2), tip, (hc[0] - 4.5, hc[1] + 4)], hood, bias=-0.15)
		cv.sphere(hc, 6.4 * s, 6.6 * s, hood)
		# Abertura (cara en sombra)
		cv.sphere((hc[0] + 2.4, hc[1] + 1.0), 3.6, 4.0, [hood[0]] * 5)
		if kind == "hood_mask":
			cv.sphere((hc[0] + 3.0, hc[1] + 0.6), 2.6, 1.8, skin)
			cv.poly([(hc[0] + 0.5, hc[1] + 2.4), (hc[0] + 6.4, hc[1] + 2.0), (hc[0] + 5.6, hc[1] + 5.2), (hc[0] + 0.5, hc[1] + 5.2)],
					pal[spec.get("mask_color", "accent")])
		elif kind == "cowl":
			cv.poly([(hc[0] + 0.2, hc[1] + 2.6), (hc[0] + 6.2, hc[1] + 2.2), (hc[0] + 5.0, hc[1] + 8.5), (hc[0] + 0.4, hc[1] + 6.4)],
					pal["veil"], top_tilt=0)
		ey = hc[1] + 0.8
		_eyes(cv, (hc[0] + 4.4, ey), (hc[0] + 1.6, ey), eye_c, eye_glow, p["eyes"])
		if spec.get("hood_trim"):
			cv.line((hc[0] - 1.0, hc[1] - 5.6), (hc[0] + 5.4, hc[1] - 3.0), pal["trim"][3])
	elif kind == "helm":
		metal = pal["metal"]
		plume = spec.get("plume")
		if plume:
			sway = math.sin(p["phase"] * 1.2) * 1.0 - p["cape"] * 3
			cv.capsule((hc[0] - 1, hc[1] - 6), (hc[0] - 7 + sway, hc[1] - 3), 2.0, 1.2, pal[plume], bias=-0.1)
			cv.capsule((hc[0] - 6 + sway, hc[1] - 3), (hc[0] - 9 + sway, hc[1] + 2), 1.4, 0.9, pal[plume], bias=-0.1)
		cv.sphere(hc, 6.2 * s, 6.6 * s, metal)
		cv.capsule((hc[0] - 5.5, hc[1] + 3.5), (hc[0] + 5.5, hc[1] + 3.5), 1.6, 1.6, metal, bias=-0.05)
		# Visera en T
		vis = (8, 8, 14, 255)
		cv.line((hc[0] + 1.6, hc[1] - 0.2), (hc[0] + 6.0, hc[1] - 0.2), vis)
		cv.line((hc[0] + 3.4, hc[1] - 0.2), (hc[0] + 3.4, hc[1] + 3.4), vis)
		if spec.get("eye_glow"):
			cv.dot((hc[0] + 5, hc[1] - 0.2), eye_c)
			cv.glow((hc[0] + 5, hc[1] - 0.2), 3, rgba(spec["eye_glow"], 120 * p["eyes"]))
		cv.line((hc[0] - 0.5, hc[1] - 6.4), (hc[0] - 0.5, hc[1] - 1), metal[4])
	else:
		# Cara visible: pelo / diadema / velo
		hair = pal.get("hair")
		long_hair = spec.get("long_hair")
		if hair and long_hair:
			sway = math.sin(p["phase"] * 1.1) * 0.8 - p["cape"] * 3
			cv.poly([(hc[0] - 4, hc[1] - 4), (hc[0] - 6 + sway, hc[1] + 10), (hc[0] - 1 + sway, hc[1] + 11),
				(hc[0] + 1, hc[1] + 2)], hair, bias=-0.15)
		if spec.get("ears"):
			cv.poly([(hc[0] - 1, hc[1]), (hc[0] - 6.5, hc[1] - 4.5), (hc[0] - 2, hc[1] + 2.5)], skin, bias=-0.05)
		cv.sphere(hc, 5.6 * s, 6.0 * s, skin, bias=0.35)
		if spec.get("jaw"):
			cv.sphere((hc[0] + 2.6, hc[1] + 3.0), 3.6, 2.8, skin, bias=0.35)
		if hair:
			cv.sphere((hc[0] - 1.8, hc[1] - 2.8), 5.0 * s, 3.8 * s, hair, bias=0.05)
			cv.poly([(hc[0] - 5.4, hc[1] - 2), (hc[0] - 1.0, hc[1] - 2.5), (hc[0] - 2.0, hc[1] + 3.5), (hc[0] - 5.6, hc[1] + 3)], hair)
			if spec.get("mohawk"):
				cv.capsule((hc[0] - 3, hc[1] - 6), (hc[0] + 2.5, hc[1] - 7), 1.6, 1.2, hair)
		if spec.get("circlet"):
			cv.line((hc[0] - 4.5, hc[1] - 3.2), (hc[0] + 5.2, hc[1] - 2.0), pal["trim"][3])
			cv.dot((hc[0] + 4.6, hc[1] - 2.2), spec["glow_core"])
			cv.glow((hc[0] + 4.6, hc[1] - 2.2), 3, rgba(spec["glow_mid"], 110))
		if spec.get("tusks"):
			cv.dot((hc[0] + 5.0, hc[1] + 3.2), (236, 226, 196, 255))
			cv.dot((hc[0] + 5.0, hc[1] + 2.2), (236, 226, 196, 255))
			cv.dot((hc[0] + 2.8, hc[1] + 3.6), (210, 200, 170, 255))
		if spec.get("warpaint"):
			cv.line((hc[0] + 2.2, hc[1] - 0.8), (hc[0] + 2.2, hc[1] + 2.4), pal["accent"][2])
		if spec.get("headband"):
			cv.line((hc[0] - 4.8, hc[1] - 2.8), (hc[0] + 5.4, hc[1] - 2.2), pal["accent"][2])
			cv.line((hc[0] - 5.4, hc[1] - 2.4), (hc[0] - 8 - p["cape"] * 2, hc[1] + 1 + math.sin(p["phase"])), pal["accent"][2])
		ey = hc[1] + 0.2
		_eyes(cv, (hc[0] + 4.0, ey), (hc[0] + 1.6, ey), eye_c, eye_glow, p["eyes"])
		if spec.get("undead"):
			cv.dot((hc[0] + 3.6, hc[1] + 3.6), (60, 52, 46, 255))
			cv.dot((hc[0] + 4.6, hc[1] + 3.6), (214, 206, 180, 255))


def _eyes(cv, near, far, eye_c, eye_glow, amount):
	if amount <= 0:
		return
	cv.dot(near, eye_c)
	cv.dot((near[0], near[1] - 1 if eye_glow else near[1]), eye_c if eye_glow else eye_c)
	cv.dot(far, eye_c)
	if eye_glow:
		cv.glow(near, 2.2, rgba(eye_glow, 120 * amount))
		cv.glow(far, 1.8, rgba(eye_glow, 80 * amount))


# --------------------------------------------------------------------------
# Armas
# --------------------------------------------------------------------------

def draw_weapon(cv, j, spec, weapon, hand, back):
	if not weapon:
		return
	p = j["pose"]
	kind = weapon["kind"]
	ang = weapon.get("angle")
	ang = p["w_back" if back else "w_front"] if p["w_back" if back else "w_front"] is not None else ang
	d = screen_dir(ang if ang is not None else -90)
	bias = -0.25 if back else 0.0
	pal = spec["pal"]
	g = p["glow"]
	if kind == "staff":
		top = v_add(hand, v_mul(d, 21))
		bot = v_add(hand, v_mul(d, -9))
		cv.capsule(bot, top, 1.0, 1.1, pal["wood"], bias)
		head = v_add(top, v_mul(d, 2.5))
		cv.line(v_add(top, (-2, 0)), v_add(head, (-2, -1)), pal["trim"][3])
		cv.line(v_add(top, (2, 0)), v_add(head, (2, -1)), pal["trim"][3])
		orb = v_add(top, v_mul(d, 3.2))
		cv.sphere(orb, 2.6, 2.6, spec["orb_ramp"], bias=0.1)
		cv.dot(v_add(orb, (-0.8, -0.8)), (255, 255, 255, 255))
		cv.glow(orb, 6 + 5 * g, rgba(spec["glow_mid"], 70 + 110 * g))
	elif kind in ("sword", "dagger", "curved"):
		length = {"sword": 15, "dagger": 9, "curved": 12}[kind]
		blade = weapon.get("ramp", pal["blade"])
		tip = v_add(hand, v_mul(d, length))
		base = v_add(hand, v_mul(d, 2.0))
		if kind == "curved":
			mid = v_add(v_add(hand, v_mul(d, length * 0.55)), v_mul((d[1], -d[0]), 1.8))
			cv.capsule(base, mid, 1.4, 1.2, blade, bias)
			cv.capsule(mid, tip, 1.2, 0.4, blade, bias)
		else:
			cv.capsule(base, tip, 1.4 if kind == "sword" else 1.1, 0.4, blade, bias)
			cv.line(base, v_add(base, v_mul(d, length - 3)), blade[4] if not back else blade[2])
		perp = (d[1], -d[0])
		cv.line(v_add(base, v_mul(perp, -2.4)), v_add(base, v_mul(perp, 2.4)), pal["trim"][2 if back else 3])
		cv.line(hand, v_add(hand, v_mul(d, -2.5)), pal["wood"][1])
		if weapon.get("glow"):
			cv.glow(v_add(hand, v_mul(d, length * 0.6)), 4 + 3 * g, rgba(weapon["glow"], 50 + 90 * g))
	elif kind == "tower_shield":
		c = v_add(hand, (2.0, -1.0))
		pts = [(c[0] - 3, c[1] - 9), (c[0] + 4, c[1] - 9), (c[0] + 4.5, c[1] + 5), (c[0] + 0.6, c[1] + 10), (c[0] - 3.4, c[1] + 5)]
		cv.poly(pts, pal["shield"], top_tilt=-0.3)
		cv.line(pts[0], pts[1], pal["trim"][3])
		cv.line(pts[1], pts[2], pal["trim"][2])
		cv.line((c[0] + 0.6, c[1] - 7), (c[0] + 0.6, c[1] + 7), pal["trim"][3])
		cv.line((c[0] - 1.8, c[1] - 2), (c[0] + 3.0, c[1] - 2), pal["trim"][3])
		if g > 0.7:
			cv.glow((c[0] + 0.6, c[1] - 1), 9 * g, rgba(spec["glow_mid"], 120 * g))
	elif kind == "round_shield":
		c = v_add(hand, (1.5, 0))
		cv.sphere(c, 5.0, 5.6, pal["shield"])
		cv.sphere(c, 1.6, 1.6, pal["metal"])
		for k in range(8):
			a = k * math.pi / 4
			cv.dot((c[0] + math.cos(a) * 3.5, c[1] + math.sin(a) * 3.9), pal["trim"][3])
		cv.glow(c, 4 + 4 * g, rgba(spec["glow_mid"], 40 + 90 * g))
	elif kind == "mace":
		top = v_add(hand, v_mul(d, 12))
		cv.capsule(v_add(hand, v_mul(d, -3)), top, 0.9, 0.9, pal["wood"], bias)
		cv.sphere(top, 2.8, 2.8, pal["metal"], bias)
		for k in range(6):
			a = k * math.pi / 3 + p["phase"] * 0.2
			cv.dot((top[0] + math.cos(a) * 3.6, top[1] + math.sin(a) * 3.6), pal["trim"][3])
		cv.glow(top, 5 + 5 * g, rgba(spec["glow_mid"], 60 + 120 * g))
	elif kind == "bow":
		bow = pal["bow"]
		up_tip = v_add(hand, (-2.0, -11))
		lo_tip = v_add(hand, (-2.0, 11))
		mid = v_add(hand, (1.5, 0))
		cv.capsule(up_tip, mid, 0.8, 1.1, bow, bias)
		cv.capsule(mid, lo_tip, 1.1, 0.8, bow, bias)
		pull = p["bow_draw"]
		string_mid = v_add(hand, (-2.0 - pull * 8, 0))
		sc = (236, 230, 214, 200)
		cv.line(up_tip, string_mid, sc)
		cv.line(string_mid, lo_tip, sc)
		if pull > 0.2:
			cv.line(string_mid, v_add(hand, (4, 0)), pal["wood"][3])
			cv.dot(v_add(hand, (5, 0)), pal["blade"][4])
			if weapon.get("glow"):
				cv.glow(v_add(hand, (4, 0)), 3 + 3 * pull, rgba(weapon["glow"], 80 + 100 * pull))
	elif kind == "tome":
		# Grimorio flotante junto a la mano (Veilbinder)
		bob = math.sin(p["phase"] * 1.3) * 1.2
		c = v_add(hand, (4.5, -5.5 + bob))
		cv.poly([(c[0] - 4, c[1] - 3), (c[0] + 4, c[1] - 3.6), (c[0] + 4.4, c[1] + 2.6), (c[0] - 3.6, c[1] + 3)], pal["tome"], top_tilt=-0.4)
		cv.line((c[0] - 3, c[1] - 1.8), (c[0] + 3.4, c[1] - 2.4), (236, 226, 210, 255))
		cv.dot((c[0] + 0.3, c[1] + 0.2), spec["glow_core"])
		cv.glow((c[0] + 0.3, c[1]), 5 + 4 * g, rgba(spec["glow_mid"], 60 + 120 * g))


# --------------------------------------------------------------------------
# Personaje completo
# --------------------------------------------------------------------------

def render(spec, pose, fx_back=None, fx_front=None):
	cv = Canvas()
	j = skeleton(spec, pose)
	cv.fall = j["pose"]["fall"]
	draw_shadow(cv, j, spec)
	if fx_back:
		for f in fx_back:
			f(cv, j)
	weapons = spec.get("weapons", {})
	shield_front = weapons.get("front", {}).get("kind") in ("tower_shield", "round_shield")
	# Detras: brazo trasero y su arma, pierna trasera, capa
	draw_cape(cv, j, spec)
	draw_weapon(cv, j, spec, weapons.get("back"), j["ab"][2], True)
	draw_arm(cv, j, spec, "ab")
	draw_leg(cv, j, spec, "lb")
	draw_leg(cv, j, spec, "lf")
	draw_torso(cv, j, spec)
	draw_head(cv, j, spec)
	if not shield_front:
		draw_arm(cv, j, spec, "af")
	if not j["pose"]["hide_front_weapon"]:
		draw_weapon(cv, j, spec, weapons.get("front"), j["af"][2], False)
	if shield_front:
		draw_arm(cv, j, spec, "af")
	if fx_front:
		for f in fx_front:
			f(cv, j)
	return cv.finish(spec.get("rim"), spec.get("rim_strength", 0.7))
