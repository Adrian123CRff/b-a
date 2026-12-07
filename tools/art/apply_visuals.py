"""Enlaza el arte generado con los .tres de datos (idempotente).

Uso (desde la raiz del repo):
	python3 tools/art/apply_visuals.py

Para cada recurso de la tabla VISUALS anade (o reemplaza) los ext_resource
de SpriteFrames y las propiedades visuales. No toca valores de balance.
"""
from __future__ import annotations

import os
import re

SM = "res://art/vfx/shadow_mage/"
IV = "res://art/vfx/ironveil/"
EN = "res://art/vfx/enemies/"
RA = "res://art/vfx/races/"

# ruta del .tres -> {propiedad: valor}; los valores "frames:<ruta>" se
# convierten en ExtResource de tipo SpriteFrames.
VISUALS = {
	"data/classes/shadow_mage.tres": {"sprite_frames": "frames:res://art/characters/shadow_mage/shadow_mage_frames.tres"},
	"data/abilities/shadow_dart.tres": {
		"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{SM}shadow_dart_projectile_frames.tres",
		"impact_frames": f"frames:{SM}shadow_dart_impact_frames.tres",
	},
	"data/abilities/umbral_nova.tres": {
		"cast_animation": '&"cast_nova"',
		"impact_frames": f"frames:{SM}umbral_nova_blast_frames.tres",
		"telegraph_frames": f"frames:{SM}umbral_nova_rune_frames.tres",
	},
	"data/abilities/mark_of_decay.tres": {"cast_animation": '&"cast_mark"'},
	"data/abilities/veil_of_shadows.tres": {"cast_animation": '&"cast_veil"'},
	"data/effects/decay.tres": {"overlay_frames": f"frames:{SM}decay_mark_frames.tres"},
	"data/effects/veil.tres": {
		"overlay_frames": f"frames:{SM}veil_aura_frames.tres",
		"overlay_on_body": "true",
	},
	"data/classes/ironveil.tres": {"sprite_frames": "frames:res://art/characters/ironveil/ironveil_frames.tres"},
	"data/abilities/shield_bash.tres": {
		"cast_animation": '&"attack"',
		"impact_frames": f"frames:{IV}melee_impact_frames.tres",
	},
	"data/abilities/iron_charge.tres": {
		"cast_animation": '&"cast_charge"',
		"impact_frames": f"frames:{IV}melee_impact_frames.tres",
	},
	"data/abilities/earthshatter.tres": {
		"cast_animation": '&"cast_quake"',
		"impact_frames": f"frames:{IV}earthshatter_blast_frames.tres",
		"telegraph_frames": f"frames:{IV}earthshatter_rune_frames.tres",
	},
	"data/abilities/bastion.tres": {"cast_animation": '&"cast_bastion"'},
	"data/effects/bastion.tres": {
		"overlay_frames": f"frames:{IV}bastion_aura_frames.tres",
		"overlay_on_body": "true",
	},
	"data/enemies/ghoul.tres": {"sprite_frames": "frames:res://art/characters/enemies/ghoul/ghoul_frames.tres"},
	"data/enemies/brute.tres": {"sprite_frames": "frames:res://art/characters/enemies/brute/brute_frames.tres"},
	"data/enemies/hexer.tres": {"sprite_frames": "frames:res://art/characters/enemies/hexer/hexer_frames.tres"},
	"data/abilities/ghoul_claw.tres": {
		"cast_animation": '&"attack"',
		"impact_frames": f"frames:{EN}claw_slash_frames.tres",
	},
	"data/abilities/hex_bolt.tres": {
		"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{EN}hex_bolt_projectile_frames.tres",
		"impact_frames": f"frames:{EN}hex_bolt_impact_frames.tres",
	},
	"data/abilities/brute_smash.tres": {
		"cast_animation": '&"attack"',
		"impact_frames": f"frames:{IV}melee_impact_frames.tres",
	},
	"data/abilities/brute_quake.tres": {
		"cast_animation": '&"cast_quake"',
		"impact_frames": f"frames:{IV}earthshatter_blast_frames.tres",
		"telegraph_frames": f"frames:{IV}earthshatter_rune_frames.tres",
	},
	# --- Razas: Picaro y Cazador (Humano / No-muerto) ---
	# --- Elfo y Orco ---
}


def apply(path: str, props: dict) -> None:
	with open(path, encoding="utf-8") as f:
		text = f.read()
	head, sep, body = text.partition("\n[resource]\n")
	for key, value in props.items():
		if value.startswith("frames:"):
			res_path = value[len("frames:"):]
			res_id = "v_" + key
			line = f'[ext_resource type="SpriteFrames" path="{res_path}" id="{res_id}"]'
			head = re.sub(r'\[ext_resource type="SpriteFrames" path="[^"]*" id="%s"\]\n?' % res_id, "", head)
			idx = head.rfind("[ext_resource")
			end = head.index("\n", idx) + 1
			head = head[:end] + line + "\n" + head[end:]
			value = f'ExtResource("{res_id}")'
		body = re.sub(r"^%s = .*\n?" % re.escape(key), "", body, flags=re.M)
		body = body.rstrip("\n") + f"\n{key} = {value}\n"
	head = re.sub(r" load_steps=\d+", "", head, count=1)
	with open(path, "w", encoding="utf-8", newline="\n") as f:
		f.write(head + sep + body)


def main() -> None:
	root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
	for rel, props in VISUALS.items():
		path = os.path.join(root, rel)
		if os.path.exists(path):
			apply(path, props)
			print("ok", rel)
		else:
			print("falta", rel)


if __name__ == "__main__":
	main()
