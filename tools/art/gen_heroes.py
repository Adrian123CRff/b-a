"""Genera los sprites 64x80 de Dawnkeeper, Shadowblade y Veilbinder.

Uso (desde la raiz del repo):
	python3 tools/art/gen_heroes.py

Usa el rig de tools/art/rig.py y las fichas de tools/art/hero_specs.py.
Son sprites PROVISIONALES con el estilo del GDD (64x80, luz dinamica,
luz de borde, VFX sobre el sprite) hasta que lleguen los de PixelLab
(ver tools/art/import_pixellab.py); el juego no distingue unos de otros.
"""
from __future__ import annotations

import math
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from pixel import sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402
from rig import W, H, CX, FEET_Y, render, rgba, screen_dir, v_add, v_mul  # noqa: E402
from hero_specs import SPECS  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def lerp(a, b, t):
	return a + (b - a) * t


def blend(p0, p1, t):
	out = dict(p0)
	for k, v in p1.items():
		if isinstance(v, (int, float)) and isinstance(p0.get(k), (int, float)):
			out[k] = lerp(p0[k], v, t)
		else:
			out[k] = v
	return out


# --------------------------------------------------------------------------
# FX reutilizables (se dibujan sobre las capas del rig)
# --------------------------------------------------------------------------

def fx_glow_at(joint_key, idx, radius, alpha, spec, offset=(0, 0)):
	def f(cv, j):
		p = v_add(j[joint_key][idx], offset)
		cv.glow(p, radius, rgba(spec["glow_mid"], alpha))
		cv.glow(p, radius * 0.45, rgba(spec["glow_core"], alpha))
	return f


def fx_ring(radius, alpha, spec, y_off=0.0, layer="back", thick=1):
	def f(cv, j):
		lay = cv.back if layer == "back" else cv.front
		cx = j["hip"][0]
		for t in range(thick):
			lay.ring(cx, FEET_Y + y_off, radius - t, radius * 0.38 - t * 0.4, 1, rgba(spec["glow_mid"], alpha))
	return f


def fx_slash(center_key, start, span, radius, alpha, spec, color=None):
	def f(cv, j):
		c = j[center_key] if center_key in ("hip", "neck", "head") else j[center_key][0]
		col = color or spec["glow_mid"]
		for k in range(10):
			a = math.radians(start + span * k / 9)
			fade = alpha * (0.4 + 0.6 * k / 9)
			cv.front.px(c[0] + math.cos(a) * radius, c[1] + math.sin(a) * radius, rgba(col, fade))
			cv.front.px(c[0] + math.cos(a) * (radius - 1), c[1] + math.sin(a) * (radius - 1), rgba(spec["glow_core"], fade * 0.8))
	return f


def fx_speed_lines(phase, spec):
	def f(cv, j):
		for k in range(4):
			y = j["hip"][1] - 14 + k * 7 + (phase % 2)
			x0 = j["hip"][0] - 12 - ((phase + k) % 3) * 3
			cv.back.line(x0 - 8, y, x0, y, rgba(spec["glow_mid"], 120))
	return f


def fx_particles(phase, count, spec, radius=12, rise=True):
	def f(cv, j):
		cx, cy = j["hip"][0], j["hip"][1] - 8
		for k in range(count):
			a = k * 2.399 + phase * 0.6
			r = radius * (0.5 + 0.5 * ((k * 37) % 10) / 10)
			y = cy + math.sin(a) * r * 0.6 - (phase * 2 + k * 3) % 14 if rise else cy + math.sin(a) * r
			cv.front.px(cx + math.cos(a) * r, y, rgba(spec["glow_core"] if k % 3 == 0 else spec["glow_mid"], 200))
	return f


def fx_threads(alpha, spec, spread=1.0):
	"""Hilos de luz entre las dos manos (Veilbinder)."""
	def f(cv, j):
		a, b = j["af"][2], j["ab"][2]
		for k in range(3):
			for t in range(13):
				u = t / 12
				x = lerp(a[0], b[0], u)
				y = lerp(a[1], b[1], u) + math.sin(u * math.pi * (k + 1)) * 3 * spread * (1 if k % 2 else -1)
				cv.front.px(x, y, rgba(spec["glow_mid"] if t % 3 else spec["glow_core"], alpha))
	return f


# --------------------------------------------------------------------------
# Animaciones comunes
# --------------------------------------------------------------------------

def anim_idle(spec, frames=6, base=None):
	base = base or {}
	out = []
	for i in range(frames):
		t = i / frames
		breath = (1 - math.cos(t * math.tau)) / 2
		p = dict(base)
		p.update({"bob": round(breath * 1.0), "af_sh": base.get("af_sh", 12) + breath * 3,
			"ab_sh": base.get("ab_sh", -10) - breath * 2, "phase": i, "glow": 0.4 + 0.3 * breath, "cape": 0.05 * breath})
		out.append(render(spec, p))
	return out


def anim_run(spec, frames=8, base=None):
	base = base or {}
	out = []
	for i in range(frames):
		a = i / frames * math.tau
		s = math.sin(a)
		p = dict(base)
		p.update({
			"lean": 9, "bob": -abs(math.cos(a)) * 1.6 + 0.6,
			"lf_hip": 28 * s, "lf_knee": 10 + max(0, -s) * 40, "lb_hip": -28 * s, "lb_knee": 10 + max(0, s) * 40,
			"af_sh": base.get("af_sh", 12) - 26 * s, "ab_sh": base.get("ab_sh", -10) + 26 * s,
			"phase": i, "cape": 0.6 + 0.15 * s, "glow": 0.5,
		})
		out.append(render(spec, p))
	return out


def anim_hurt(spec, base=None):
	base = base or {}
	out = []
	for k, amt in enumerate((1.0, 0.6, 0.2)):
		p = dict(base)
		p.update({"lean": -12 * amt, "dx": -2 * amt, "af_sh": 30 * amt + 10, "ab_sh": -30 * amt,
			"head_dx": -1 * amt, "phase": k, "glow": 0.2, "lf_knee": 14, "lb_knee": 14})
		out.append(render(spec, p))
	return out


def anim_death(spec, base=None):
	base = base or {}
	out = []
	steps = [(0, 0, 0, 1.0), (-8, 6, 2, 0.8), (-20, 10, 4, 0.6), (-40, 12, 5, 0.4), (-62, 12, 5, 0.25),
		(-80, 12, 4, 0.1), (-88, 12, 3, 0.0), (-90, 12, 3, 0.0)]
	for k, (fall, knee, crouch, eyes) in enumerate(steps):
		p = dict(base)
		p.update({"fall": fall, "dx": -fall / 90.0 * 20.0, "lf_knee": knee + 10, "lb_knee": knee + 16, "crouch": crouch, "eyes": eyes,
			"glow": eyes * 0.5, "af_sh": 40 + k * 8, "ab_sh": -20 - k * 4, "phase": 0, "cape": 0.3})
		out.append(render(spec, p))
	return out


def anim_dash(spec, frames=4, base=None):
	base = base or {}
	out = []
	for i in range(frames):
		p = dict(base)
		p.update({"lean": 26, "crouch": 3, "lf_hip": 40, "lf_knee": 50, "lb_hip": -45, "lb_knee": 30,
			"af_sh": 70, "ab_sh": -60, "phase": i, "cape": 1.0})
		out.append(render(spec, p, fx_back=[fx_speed_lines(i, spec)]))
	return out


def keyed(spec, keys, base=None, fx=None):
	"""keys: lista de poses (dict) ya resueltas por frame; fx(i) -> (back, front)."""
	base = base or {}
	out = []
	for i, k in enumerate(keys):
		p = dict(base)
		p.update(k)
		p.setdefault("phase", i)
		back, front = fx(i) if fx else (None, None)
		out.append(render(spec, p, back, front))
	return out


# --------------------------------------------------------------------------
# Dawnkeeper: maza solar + escudo redondo
# --------------------------------------------------------------------------

DK_BASE = {"af_sh": 30, "af_el": 40, "ab_sh": -5, "ab_el": 30, "w_back": -70}


def dawnkeeper_anims(spec):
	b = DK_BASE
	# Q - Lanza de Alba: alza la maza y lanza un haz hacia delante.
	attack = keyed(spec, [
		{"ab_sh": 40, "ab_el": 80, "w_back": -110, "glow": 0.6, "lean": -3},
		{"ab_sh": 120, "ab_el": 40, "w_back": -100, "glow": 0.9, "lean": -4},
		{"ab_sh": 95, "ab_el": 5, "w_back": -20, "glow": 1.0, "lean": 6},
		{"ab_sh": 85, "ab_el": 0, "w_back": -5, "glow": 0.8, "lean": 6},
		{"ab_sh": 40, "ab_el": 30, "w_back": -50, "glow": 0.5, "lean": 2},
	], b, fx=lambda i: (None, [fx_glow_at("ab", 2, 6 + 3 * (i == 2), 200, spec, (6, -4))] if i in (2, 3) else None))
	# E - Egida Solar: escudo al frente, cupula.
	shield = keyed(spec, [
		{"af_sh": 50, "af_el": 50, "glow": 0.6, "crouch": 1},
		{"af_sh": 80, "af_el": 20, "glow": 0.9, "crouch": 2, "lean": 4},
		{"af_sh": 85, "af_el": 10, "glow": 1.0, "crouch": 2, "lean": 4},
		{"af_sh": 85, "af_el": 10, "glow": 1.0, "crouch": 2, "lean": 4},
		{"af_sh": 60, "af_el": 30, "glow": 0.7, "crouch": 1},
	], b, fx=lambda i: (None, [fx_glow_at("af", 2, 7 + 2 * i, 160, spec)] if 1 <= i <= 3 else None))
	# R - Sello del Amanecer: salto y golpe al suelo con la maza.
	seal = keyed(spec, [
		{"crouch": 3, "ab_sh": 60, "ab_el": 60, "w_back": -120, "glow": 0.5},
		{"lift": 4, "ab_sh": 160, "ab_el": 10, "w_back": -95, "glow": 0.9, "lean": -4},
		{"lift": 6, "ab_sh": 170, "ab_el": 0, "w_back": -90, "glow": 1.0, "lean": -5},
		{"crouch": 4, "ab_sh": 60, "ab_el": 0, "w_back": 60, "glow": 1.0, "lean": 14},
		{"crouch": 4, "ab_sh": 50, "ab_el": 0, "w_back": 70, "glow": 0.8, "lean": 14},
		{"crouch": 2, "ab_sh": 30, "ab_el": 20, "w_back": 0, "glow": 0.5, "lean": 6},
		{"ab_sh": 0, "ab_el": 30, "w_back": -60, "glow": 0.4},
	], b, fx=lambda i: ([fx_ring(10 + 5 * (i - 3), 220 - 40 * (i - 3), spec, thick=2)] if i >= 3 else None,
			[fx_glow_at("ab", 2, 8, 200, spec, (0, -8))] if i in (1, 2) else None))
	# F - Plegaria de Aurora: brazos al cielo, luz que baja.
	prayer = keyed(spec, [
		{"ab_sh": 60, "af_sh": 50, "glow": 0.6},
		{"ab_sh": 140, "ab_el": 10, "w_back": -95, "af_sh": 120, "af_el": 10, "glow": 0.9, "head_dy": -1},
		{"ab_sh": 165, "ab_el": 0, "w_back": -90, "af_sh": 150, "af_el": 0, "glow": 1.0, "head_dy": -1, "lift": 2},
		{"ab_sh": 165, "ab_el": 0, "w_back": -90, "af_sh": 150, "af_el": 0, "glow": 1.0, "head_dy": -1, "lift": 2},
		{"ab_sh": 120, "ab_el": 20, "w_back": -95, "af_sh": 100, "af_el": 20, "glow": 0.8},
		{"ab_sh": 20, "af_sh": 40, "glow": 0.6},
	], b, fx=lambda i: ([fx_ring(14, 200, spec, thick=2)] if 2 <= i <= 4 else None,
			[fx_particles(i, 10, spec), fx_glow_at("ab", 2, 9, 220, spec, (0, -8))] if 1 <= i <= 4 else None))
	return [
		("idle", anim_idle(spec, 6, b), 6, True),
		("run", anim_run(spec, 8, b), 11, True),
		("attack", attack, 13, False),
		("cast_shield", shield, 12, False),
		("cast_seal", seal, 13, False),
		("cast_prayer", prayer, 10, False),
		("hurt", anim_hurt(spec, b), 14, False),
		("death", anim_death(spec, b), 10, False),
	]


# --------------------------------------------------------------------------
# Shadowblade: dos dagas curvas, bufanda
# --------------------------------------------------------------------------

SB_BASE = {"af_sh": 40, "af_el": 50, "ab_sh": -20, "ab_el": 40, "w_front": 10, "w_back": -150, "crouch": 2,
	"lean": 5, "lf_hip": 12, "lf_knee": 22, "lb_hip": -14, "lb_knee": 16}


def shadowblade_anims(spec):
	b = SB_BASE
	attack = keyed(spec, [
		{"af_sh": 120, "af_el": 50, "w_front": -100, "lean": -2},
		{"af_sh": 150, "af_el": 20, "w_front": -80, "lean": -3},
		{"af_sh": 70, "af_el": 0, "w_front": 30, "lean": 14, "dx": 2},
		{"af_sh": 50, "af_el": 10, "w_front": 60, "lean": 14, "dx": 2},
		{"af_sh": 40, "af_el": 40, "w_front": 20, "lean": 8, "dx": 1},
	], b, fx=lambda i: (None, [fx_slash("neck", -70, 150, 15, 230 - (i - 2) * 60, spec)] if i in (2, 3) else None))
	lunge = keyed(spec, [
		{"crouch": 5, "lean": 2, "af_sh": 10, "ab_sh": -40, "lf_knee": 40, "lb_knee": 40},
		{"crouch": 6, "lean": 20, "af_sh": 70, "ab_sh": -70, "lf_hip": 30, "lf_knee": 40, "lb_hip": -40, "lb_knee": 20},
		{"crouch": 4, "lean": 28, "af_sh": 85, "af_el": 0, "w_front": 0, "ab_sh": -80, "lf_hip": 45, "lb_hip": -50, "cape": 1.0},
	], b, fx=lambda i: ([fx_speed_lines(i, spec)] if i >= 1 else None, None))
	spin = []
	for i in range(7):
		side = i % 2
		p = {"af_sh": 90 if side == 0 else -60, "af_el": 0, "w_front": 0 if side == 0 else 180,
			"ab_sh": -90 if side == 0 else 80, "ab_el": 0, "w_back": 180 if side == 0 else 0,
			"crouch": 3, "lean": 0, "cape": 0.8 * (1 if side else -0.3), "phase": i, "glow": 1.0}
		fxf = [fx_slash("hip", i * 70, 200, 20, 220, spec), fx_slash("hip", i * 70 + 180, 120, 17, 160, spec)] if 1 <= i <= 5 else None
		spin.append(render(spec, {**b, **p}, None, fxf))
	buff = keyed(spec, [
		{"af_sh": 20, "ab_sh": 10, "crouch": 4, "glow": 0.5},
		{"af_sh": 30, "af_el": 90, "ab_sh": 30, "ab_el": 90, "crouch": 5, "glow": 0.8, "head_dy": 1},
		{"af_sh": 140, "af_el": 10, "w_front": -60, "ab_sh": 150, "ab_el": 10, "w_back": -120, "glow": 1.0, "lift": 2},
		{"af_sh": 140, "af_el": 10, "w_front": -60, "ab_sh": 150, "ab_el": 10, "w_back": -120, "glow": 1.0, "lift": 1},
		{"af_sh": 60, "af_el": 40, "glow": 0.7},
	], b, fx=lambda i: ([fx_ring(13, 210, spec, thick=2)] if i >= 2 else None,
			[fx_particles(i, 9, spec)] if i >= 1 else None))
	return [
		("idle", anim_idle(spec, 6, b), 7, True),
		("run", anim_run(spec, 8, {**b, "crouch": 0}), 13, True),
		("attack", attack, 16, False),
		("cast_lunge", lunge, 14, False),
		("dash", anim_dash(spec, 4, b), 14, True),
		("cast_spin", spin, 16, False),
		("cast_buff", buff, 12, False),
		("hurt", anim_hurt(spec, b), 14, False),
		("death", anim_death(spec, b), 10, False),
	]


# --------------------------------------------------------------------------
# Veilbinder: grimorio flotante, hilos de luz
# --------------------------------------------------------------------------

VB_BASE = {"af_sh": 50, "af_el": 30, "ab_sh": 10, "ab_el": 50}


def veilbinder_anims(spec):
	b = VB_BASE
	attack = keyed(spec, [
		{"af_sh": 40, "af_el": 70, "glow": 0.6},
		{"af_sh": 60, "af_el": 70, "glow": 0.9, "lean": -3},
		{"af_sh": 88, "af_el": 0, "glow": 1.0, "lean": 6},
		{"af_sh": 85, "af_el": 5, "glow": 0.7, "lean": 4},
		{"af_sh": 55, "af_el": 30, "glow": 0.5},
	], b, fx=lambda i: (None, [fx_glow_at("af", 2, 4 + 2 * i, 200, spec, (2, 0))] if 1 <= i <= 3 else None))
	bind = keyed(spec, [
		{"af_sh": 60, "af_el": 40, "ab_sh": 40, "ab_el": 40, "glow": 0.6},
		{"af_sh": 100, "af_el": 10, "ab_sh": 110, "ab_el": 10, "glow": 0.9, "lift": 1},
		{"af_sh": 120, "af_el": 0, "ab_sh": 150, "ab_el": 0, "glow": 1.0, "lift": 2},
		{"af_sh": 80, "af_el": 0, "ab_sh": -60, "ab_el": 0, "glow": 1.0, "lean": 6},
		{"af_sh": 80, "af_el": 0, "ab_sh": -60, "ab_el": 0, "glow": 0.8, "lean": 6},
		{"af_sh": 50, "af_el": 30, "glow": 0.5},
	], b, fx=lambda i: (None, [fx_threads(220 - 30 * max(0, i - 2), spec, 1.0 + 0.3 * i)] if 1 <= i <= 4 else None))
	weave = keyed(spec, [
		{"af_sh": 70, "af_el": 60, "ab_sh": 60, "ab_el": 60, "glow": 0.7},
		{"af_sh": 90, "af_el": 70, "ab_sh": 80, "ab_el": 70, "glow": 1.0},
		{"af_sh": 150, "af_el": 10, "ab_sh": 150, "ab_el": 10, "glow": 1.0, "lift": 2, "head_dy": -1},
		{"af_sh": 150, "af_el": 10, "ab_sh": 150, "ab_el": 10, "glow": 1.0, "lift": 2, "head_dy": -1},
		{"af_sh": 60, "af_el": 30, "glow": 0.6},
	], b, fx=lambda i: ([fx_ring(15, 200, spec, thick=2)] if i >= 2 else None,
			[fx_threads(200, spec, 1.2), fx_particles(i, 8, spec)] if 1 <= i <= 3 else None))
	rupture = keyed(spec, [
		{"af_sh": 20, "af_el": 100, "ab_sh": 20, "ab_el": 100, "glow": 0.6, "crouch": 2},
		{"af_sh": 30, "af_el": 110, "ab_sh": 30, "ab_el": 110, "glow": 1.0, "crouch": 3, "lean": -4},
		{"af_sh": 92, "af_el": 0, "ab_sh": 88, "ab_el": 0, "glow": 1.0, "lean": 10, "dx": 1},
		{"af_sh": 90, "af_el": 0, "ab_sh": 86, "ab_el": 0, "glow": 0.8, "lean": 10, "dx": 1},
		{"af_sh": 55, "af_el": 30, "glow": 0.5},
	], b, fx=lambda i: (None, [fx_glow_at("af", 2, 5 + 3 * i, 220, spec, (3, 0))] if 1 <= i <= 3 else None))
	return [
		("idle", anim_idle(spec, 6, b), 6, True),
		("run", anim_run(spec, 8, b), 11, True),
		("attack", attack, 13, False),
		("cast_bind", bind, 12, False),
		("cast_weave", weave, 11, False),
		("cast_rupture", rupture, 13, False),
		("hurt", anim_hurt(spec, b), 14, False),
		("death", anim_death(spec, b), 10, False),
	]


BUILDERS = {"dawnkeeper": dawnkeeper_anims, "shadowblade": shadowblade_anims, "veilbinder": veilbinder_anims}


def build(name: str) -> None:
	spec = SPECS[name]
	anims = BUILDERS[name](spec)
	img, layout = sheet([(n, f) for n, f, _, _ in anims], W, H)
	out_dir = os.path.join(ROOT, "art", "characters", name)
	os.makedirs(out_dir, exist_ok=True)
	img.save(os.path.join(out_dir, f"{name}_sheet.png"))
	write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"),
			f"res://art/characters/{name}/{name}_sheet.png", W, H, layout,
			[(n, fps, loop) for n, _, fps, loop in anims])
	print(f"{name}: {img.size[0]}x{img.size[1]}, {len(anims)} animaciones")


def main() -> None:
	names = sys.argv[1:] or list(BUILDERS)
	for name in names:
		build(name)


if __name__ == "__main__":
	main()
