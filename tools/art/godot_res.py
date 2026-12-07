"""Escribe recursos SpriteFrames (.tres) de Godot 4 a partir de una hoja.

Cada animacion es una fila de la hoja; cada frame es un AtlasTexture que
recorta su celda. Asi un solo PNG alimenta todas las animaciones.
"""
from __future__ import annotations


def write_sprite_frames(path: str, texture_res_path: str, frame_w: int, frame_h: int,
		layout: dict, anims: list) -> None:
	"""anims: lista de (nombre, fps, loop[, duraciones_por_frame])."""
	subs = []
	anim_blocks = []
	for spec in anims:
		name, fps, loop = spec[0], spec[1], spec[2]
		durations = spec[3] if len(spec) > 3 else None
		row, count = layout[name]
		frame_entries = []
		for col in range(count):
			sub_id = f"AtlasTexture_{name}_{col}"
			subs.append(
				f'[sub_resource type="AtlasTexture" id="{sub_id}"]\n'
				f'atlas = ExtResource("1_sheet")\n'
				f'region = Rect2({col * frame_w}, {row * frame_h}, {frame_w}, {frame_h})\n'
			)
			duration = durations[col] if durations else 1.0
			frame_entries.append(
				'{\n"duration": %s,\n"texture": SubResource("%s")\n}' % (_num(duration), sub_id)
			)
		anim_blocks.append(
			'{\n"frames": [%s],\n"loop": %s,\n"name": &"%s",\n"speed": %s\n}'
			% (", ".join(frame_entries), "true" if loop else "false", name, _num(fps))
		)
	text = (
		f'[gd_resource type="SpriteFrames" load_steps={len(subs) + 2} format=3]\n\n'
		f'[ext_resource type="Texture2D" path="{texture_res_path}" id="1_sheet"]\n\n'
		+ "\n".join(subs)
		+ "\n[resource]\nanimations = [" + ", ".join(anim_blocks) + "]\n"
	)
	with open(path, "w", encoding="utf-8", newline="\n") as f:
		f.write(text)


def _num(v: float) -> str:
	return f"{float(v):.1f}" if float(v).is_integer() else f"{float(v):g}"
