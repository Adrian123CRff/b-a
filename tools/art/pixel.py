"""Utilidades minimas de pixel art para los generadores de sprites.

Todo se dibuja a 1x, sin antialiasing, sobre capas RGBA. Godot escala el
resultado con filtro Nearest, asi que cada pixel aqui es un pixel de arte.
"""
from __future__ import annotations

import math
from PIL import Image, ImageDraw


class Layer:
	"""Capa RGBA con primitivas de dibujo pixel a pixel."""

	def __init__(self, w: int, h: int):
		self.w = w
		self.h = h
		self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
		self.draw = ImageDraw.Draw(self.img)

	def px(self, x: float, y: float, c) -> None:
		x, y = int(round(x)), int(round(y))
		if 0 <= x < self.w and 0 <= y < self.h:
			self.img.putpixel((x, y), c)

	def blend_px(self, x: float, y: float, c) -> None:
		"""Mezcla un color con alfa sobre lo que ya hay (para brillos)."""
		x, y = int(round(x)), int(round(y))
		if not (0 <= x < self.w and 0 <= y < self.h):
			return
		r, g, b, a = self.img.getpixel((x, y))
		cr, cg, cb, ca = c
		fa = ca / 255.0
		na = min(255, int(a + ca * (1 - a / 255.0)))
		if na == 0:
			return
		nr = int(r * (1 - fa) + cr * fa) if a else cr
		ng = int(g * (1 - fa) + cg * fa) if a else cg
		nb = int(b * (1 - fa) + cb * fa) if a else cb
		self.img.putpixel((x, y), (nr, ng, nb, na))

	def rect(self, x0, y0, x1, y1, c) -> None:
		self.draw.rectangle([int(round(x0)), int(round(y0)), int(round(x1)), int(round(y1))], fill=c)

	def ellipse(self, cx, cy, rx, ry, c) -> None:
		if rx <= 0 or ry <= 0:
			return
		for y in range(int(math.floor(cy - ry)), int(math.ceil(cy + ry)) + 1):
			for x in range(int(math.floor(cx - rx)), int(math.ceil(cx + rx)) + 1):
				dx = (x - cx) / (rx + 0.35)
				dy = (y - cy) / (ry + 0.35)
				if dx * dx + dy * dy <= 1.0:
					self.px(x, y, c)

	def ring(self, cx, cy, rx, ry, thickness, c, start=0.0, end=360.0, step=None) -> None:
		"""Anillo eliptico; start/end en grados para arcos parciales."""
		steps = step or max(24, int((rx + ry) * 3))
		for i in range(steps + 1):
			ang = math.radians(start + (end - start) * i / steps)
			for t in range(thickness):
				self.px(cx + math.cos(ang) * (rx - t), cy + math.sin(ang) * (ry - t * ry / max(rx, 1)), c)

	def poly(self, pts, c) -> None:
		self.draw.polygon([(int(round(x)), int(round(y))) for x, y in pts], fill=c)

	def line(self, x0, y0, x1, y1, c, width: int = 1) -> None:
		x0, y0, x1, y1 = (int(round(v)) for v in (x0, y0, x1, y1))
		dx, dy = abs(x1 - x0), -abs(y1 - y0)
		sx = 1 if x0 < x1 else -1
		sy = 1 if y0 < y1 else -1
		err = dx + dy
		while True:
			for ox in range(width):
				for oy in range(width):
					self.px(x0 + ox - width // 2, y0 + oy - width // 2, c)
			if x0 == x1 and y0 == y1:
				break
			e2 = 2 * err
			if e2 >= dy:
				err += dy
				x0 += sx
			if e2 <= dx:
				err += dx
				y0 += sy

	def glow(self, cx, cy, radius, c, strength: float = 1.0) -> None:
		"""Halo radial suave cuantizado en 3 escalones (mantiene look pixel)."""
		r0 = int(math.ceil(radius))
		for y in range(int(cy) - r0, int(cy) + r0 + 1):
			for x in range(int(cx) - r0, int(cx) + r0 + 1):
				d = math.hypot(x - cx, y - cy) / max(radius, 0.01)
				if d > 1.0:
					continue
				level = 3 if d < 0.34 else (2 if d < 0.67 else 1)
				alpha = int(c[3] * strength * level / 3)
				if alpha > 0:
					self.blend_px(x, y, (c[0], c[1], c[2], alpha))

	def outline(self, c) -> None:
		"""Contorno de 1 px alrededor de todo lo opaco (vecindad de 4)."""
		src = self.img.copy()
		w, h = self.w, self.h
		data = src.load()
		out = self.img.load()
		for y in range(h):
			for x in range(w):
				if data[x, y][3] != 0:
					continue
				for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
					if 0 <= nx < w and 0 <= ny < h and data[nx, ny][3] > 200:
						out[x, y] = c
						break

	def paste(self, other: "Layer") -> None:
		self.img.alpha_composite(other.img)


def compose(*layers: Layer) -> Image.Image:
	base = Image.new("RGBA", (layers[0].w, layers[0].h), (0, 0, 0, 0))
	for layer in layers:
		base.alpha_composite(layer.img)
	return base


def sheet(frames_by_anim, frame_w: int, frame_h: int):
	"""Une las animaciones en una hoja: una fila por animacion.

	Devuelve (imagen, {nombre: (fila, numero_de_frames)}).
	"""
	cols = max(len(f) for _, f in frames_by_anim)
	img = Image.new("RGBA", (cols * frame_w, len(frames_by_anim) * frame_h), (0, 0, 0, 0))
	layout = {}
	for row, (name, frames) in enumerate(frames_by_anim):
		for col, frame in enumerate(frames):
			img.alpha_composite(frame, (col * frame_w, row * frame_h))
		layout[name] = (row, len(frames))
	return img, layout
