"""Importa sprites hechos en PixelLab (u otra herramienta) al formato del juego.

Uso (desde la raiz del repo):
	python3 tools/art/import_pixellab.py <clase> [<clase>...]
	python3 tools/art/import_pixellab.py --all

Entrada: art/pixellab/<clase>/ con PNG de fondo transparente, mirando a la
derecha. Vale cualquiera de estas formas por animacion:
- tira horizontal: <clase>_<anim>.png (frames cuadrados o del ancho que
  diga info.json -> "frame_width");
- frames sueltos: <clase>_<anim>_<n>.png (n desde 0).
Opcional: <clase>_base.png (pose quieta) e info.json.

Nombres de animacion aceptados (se traducen a los del juego):
	idle, breathing-idle -> idle      walk, run, running -> run
	attack, slash, cast  -> attack    hurt, hit, damage  -> hurt
	death, die, falling  -> death     dash               -> dash
	cast_<x> se conserva tal cual (p. ej. cast_nova, cast_bastion).

Salida: art/characters/<clase>/<clase>_sheet.png + <clase>_frames.tres en
el formato del GDD (80 de alto, pies en la fila 76; 64 de ancho o el del
lienzo de origen si es mayor, para no cortar armas). Si falta una animacion
basica se sintetiza (p. ej. hurt con un retroceso de la pose quieta) y
las de lanzamiento que pida la clase y no existan usan "attack" (ver
CharacterVisual._play_action). No toca ningun .tres de datos: la clase
ya apunta a <clase>_frames.tres.
"""
from __future__ import annotations

import json
import os
import re
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(__file__))
from pixel import sheet  # noqa: E402
from godot_res import write_sprite_frames  # noqa: E402

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
W, H = 64, 80
FEET_Y = 76
ALIASES = {
	"idle": "idle", "breathing-idle": "idle", "breathing_idle": "idle", "base": "idle",
	"walk": "run", "walking": "run", "run": "run", "running": "run",
	"attack": "attack", "slash": "attack", "cast": "attack", "punch": "attack",
	"hurt": "hurt", "hit": "hurt", "damage": "hurt", "taking-punch": "hurt",
	"death": "death", "die": "death", "falling": "death", "falling-back-death": "death",
	"dash": "dash",
}
FPS = {"idle": 6, "run": 11, "attack": 14, "hurt": 12, "death": 9, "dash": 14}
LOOP = {"idle", "run", "dash"}


def _load_strip(path: str, frame_w: int | None) -> list[Image.Image]:
	img = Image.open(path).convert("RGBA")
	fw = frame_w or img.height  # tiras de frames cuadrados por defecto
	if img.width <= fw:
		return [img]
	return [img.crop((x, 0, x + fw, img.height)) for x in range(0, img.width - fw + 1, fw)]


def collect(folder: str, name: str) -> dict[str, list[Image.Image]]:
	info = {}
	info_path = os.path.join(folder, "info.json")
	if os.path.exists(info_path):
		with open(info_path, encoding="utf-8") as f:
			info = json.load(f)
	frame_w = info.get("frame_width") or (info.get("frame_size") or [None])[0]
	singles: dict[str, dict[int, Image.Image]] = {}
	strips: dict[str, list[Image.Image]] = {}
	pat_single = re.compile(rf"^{re.escape(name)}_(.+)_(\d+)\.png$", re.I)
	pat_strip = re.compile(rf"^{re.escape(name)}_(.+)\.png$", re.I)
	for fname in sorted(os.listdir(folder)):
		m = pat_single.match(fname)
		if m:
			singles.setdefault(m.group(1).lower(), {})[int(m.group(2))] = Image.open(os.path.join(folder, fname)).convert("RGBA")
			continue
		m = pat_strip.match(fname)
		if m:
			strips[m.group(1).lower()] = _load_strip(os.path.join(folder, fname), frame_w)
	raw = dict(strips)
	for anim, frames in singles.items():
		raw[anim] = [frames[k] for k in sorted(frames)]
	result: dict[str, list[Image.Image]] = {}
	for anim, frames in raw.items():
		game = anim if anim.startswith("cast_") else ALIASES.get(anim)
		if game is None:
			print(f"  aviso: animacion '{anim}' sin equivalente; se ignora")
			continue
		if game == "idle" and anim == "base" and "idle" in result:
			continue
		result[game] = frames
	return result


def _frame_width(frames_by_anim: dict[str, list[Image.Image]]) -> int:
	"""Ancho de salida: 64 (GDD) o el del lienzo de PixelLab si es mayor.

	PixelLab entrega las animaciones en un lienzo mas ancho (84-88 px) para
	que quepan los golpes; recortarlo a 64 cortaria armas y tajos. El alto
	siempre es 80 y el personaje queda centrado, asi que el juego lo
	coloca igual con cualquier ancho.
	"""
	widest = max(fr.width for frames in frames_by_anim.values() for fr in frames)
	return max(W, (widest + 7) // 8 * 8)


def _recenter(frames: list[Image.Image]) -> list[Image.Image]:
	"""Quita la deriva horizontal de un ciclo de caminar generado por IA."""
	centers = []
	for fr in frames:
		b = fr.getbbox()
		centers.append((b[0] + b[2]) / 2 if b else None)
	valid = [c for c in centers if c is not None]
	if not valid:
		return frames
	mean = sum(valid) / len(valid)
	out = []
	for fr, c in zip(frames, centers):
		shift = 0 if c is None else round(mean - c)
		if shift == 0:
			out.append(fr)
			continue
		canvas = Image.new("RGBA", fr.size, (0, 0, 0, 0))
		canvas.paste(fr, (shift, 0), fr)
		out.append(canvas)
	return out


def _fit(frames_by_anim: dict[str, list[Image.Image]], out_w: int) -> dict[str, list[Image.Image]]:
	"""Recoloca todo en out_w x 80 con los pies en la fila 76.

	El desplazamiento se calcula UNA vez con la pose quieta, para que el
	personaje no "salte" entre animaciones. Si el arte es mas grande que
	el frame, se reduce a escala entera (vecino mas cercano).
	"""
	ref = (frames_by_anim.get("idle") or next(iter(frames_by_anim.values())))[0]
	bbox = ref.getbbox() or (0, 0, ref.width, ref.height)
	art_h = bbox[3] - bbox[1]
	factor = 1
	while art_h / factor > H - 8:
		factor += 1
	feet = bbox[3] / factor
	center = (bbox[0] + bbox[2]) / 2 / factor
	dx = round(out_w / 2 - center)
	dy = round(FEET_Y - feet)
	out = {}
	for anim, frames in frames_by_anim.items():
		fitted = []
		for fr in frames:
			if factor > 1:
				fr = fr.resize((fr.width // factor, fr.height // factor), Image.NEAREST)
			canvas = Image.new("RGBA", (out_w, H), (0, 0, 0, 0))
			canvas.paste(fr, (dx, dy), fr)
			fitted.append(canvas)
		out[anim] = fitted
	return out


def _synth(anims: dict[str, list[Image.Image]], out_w: int) -> None:
	idle = anims.get("idle") or next(iter(anims.values()))
	base = idle[0]
	anims.setdefault("idle", [base])
	anims.setdefault("run", idle)
	anims.setdefault("attack", idle)
	if "hurt" not in anims:
		hurt = []
		for shift in (-3, -2, -1):
			c = Image.new("RGBA", (out_w, H), (0, 0, 0, 0))
			c.paste(base, (shift, 0), base)
			hurt.append(c)
		anims["hurt"] = hurt
	if "death" not in anims:
		death = []
		for k, ang in enumerate((0, 10, 25, 45, 65, 82, 90, 90)):
			rot = base.rotate(ang, resample=Image.NEAREST, center=(out_w / 2, FEET_Y), translate=(k, 0))
			if k >= 6:
				alpha = rot.getchannel("A").point(lambda v: int(v * 0.85))
				rot.putalpha(alpha)
			death.append(rot)
		anims["death"] = death


def import_class(name: str) -> None:
	folder = os.path.join(ROOT, "art", "pixellab", name)
	if not os.path.isdir(folder):
		print(f"{name}: no existe {folder}")
		return
	anims = collect(folder, name)
	if not anims:
		print(f"{name}: no hay PNG reconocibles")
		return
	if "run" in anims:
		anims["run"] = _recenter(anims["run"])
	out_w = _frame_width(anims)
	anims = _fit(anims, out_w)
	_synth(anims, out_w)
	order = ["idle", "run", "attack"] + sorted(a for a in anims if a.startswith("cast_")) + \
		[a for a in ("dash", "hurt", "death") if a in anims]
	img, layout = sheet([(a, anims[a]) for a in order], out_w, H)
	out_dir = os.path.join(ROOT, "art", "characters", name)
	os.makedirs(out_dir, exist_ok=True)
	img.save(os.path.join(out_dir, f"{name}_sheet.png"))
	write_sprite_frames(os.path.join(out_dir, f"{name}_frames.tres"),
			f"res://art/characters/{name}/{name}_sheet.png", out_w, H, layout,
			[(a, FPS.get(a, 12), a in LOOP) for a in order])
	print(f"{name}: " + ", ".join(f"{a}={len(anims[a])}" for a in order))


def main() -> None:
	args = sys.argv[1:]
	if args == ["--all"]:
		base = os.path.join(ROOT, "art", "pixellab")
		args = sorted(d for d in os.listdir(base) if os.path.isdir(os.path.join(base, d))) if os.path.isdir(base) else []
	if not args:
		print(__doc__)
		return
	for name in args:
		import_class(name)


if __name__ == "__main__":
	main()
