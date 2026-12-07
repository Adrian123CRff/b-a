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
	"data/classes/rogue_human.tres": {"sprite_frames": "frames:res://art/characters/rogue_human/rogue_human_frames.tres"},
	"data/classes/rogue_undead.tres": {"sprite_frames": "frames:res://art/characters/rogue_undead/rogue_undead_frames.tres"},
	"data/classes/hunter_human.tres": {"sprite_frames": "frames:res://art/characters/hunter_human/hunter_human_frames.tres"},
	"data/classes/hunter_undead.tres": {"sprite_frames": "frames:res://art/characters/hunter_undead/hunter_undead_frames.tres"},
	"data/abilities/rh_thrust.tres": {"cast_animation": '&"attack"', "impact_frames": f"frames:{RA}steel_slash_frames.tres"},
	"data/abilities/rh_lunge.tres": {"cast_animation": '&"cast_lunge"', "impact_frames": f"frames:{RA}steel_slash_frames.tres"},
	"data/abilities/rh_blade_flurry.tres": {"cast_animation": '&"cast_spin"', "impact_frames": f"frames:{RA}blade_whirl_blast_frames.tres"},
	"data/abilities/rh_evasion.tres": {"cast_animation": '&"cast_buff"'},
	"data/abilities/ru_rot_blade.tres": {"cast_animation": '&"attack"', "impact_frames": f"frames:{RA}rot_slash_frames.tres"},
	"data/abilities/ru_grave_leap.tres": {"cast_animation": '&"cast_lunge"', "impact_frames": f"frames:{RA}rot_slash_frames.tres"},
	"data/abilities/ru_plague_cloud.tres": {"cast_animation": '&"cast_throw"',
		"telegraph_frames": f"frames:{RA}plague_rune_frames.tres", "impact_frames": f"frames:{RA}plague_cloud_frames.tres"},
	"data/abilities/ru_deathless.tres": {"cast_animation": '&"cast_buff"'},
	"data/abilities/hh_true_shot.tres": {"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{RA}arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}arrow_impact_frames.tres"},
	"data/abilities/hh_piercing_arrow.tres": {"cast_animation": '&"cast_power"',
		"projectile_frames": f"frames:{RA}arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}arrow_impact_frames.tres"},
	"data/abilities/hh_arrow_volley.tres": {"cast_animation": '&"cast_volley"',
		"telegraph_frames": f"frames:{RA}volley_rune_frames.tres", "impact_frames": f"frames:{RA}volley_blast_frames.tres"},
	"data/abilities/hh_hunting_net.tres": {"cast_animation": '&"cast_skill"',
		"telegraph_frames": f"frames:{RA}net_rune_frames.tres", "impact_frames": f"frames:{RA}net_blast_frames.tres"},
	"data/abilities/hu_necrotic_arrow.tres": {"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{RA}necro_arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}necro_impact_frames.tres"},
	"data/abilities/hu_bone_arrow.tres": {"cast_animation": '&"cast_power"',
		"projectile_frames": f"frames:{RA}bone_arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}necro_impact_frames.tres"},
	"data/abilities/hu_banshee_wail.tres": {"cast_animation": '&"cast_skill"', "impact_frames": f"frames:{RA}wail_blast_frames.tres"},
	"data/abilities/hu_spirit_volley.tres": {"cast_animation": '&"cast_volley"',
		"telegraph_frames": f"frames:{RA}spirit_rune_frames.tres", "impact_frames": f"frames:{RA}spirit_blast_frames.tres"},
	"data/effects/plague_poison.tres": {"overlay_frames": f"frames:{RA}poison_mark_frames.tres"},
	"data/effects/necrosis.tres": {"overlay_frames": f"frames:{RA}necrosis_mark_frames.tres"},
	"data/effects/snared.tres": {"overlay_frames": f"frames:{RA}snared_mark_frames.tres"},
	"data/effects/dread.tres": {"overlay_frames": f"frames:{RA}dread_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/brittle.tres": {"overlay_frames": f"frames:{RA}brittle_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/evasion.tres": {"overlay_frames": f"frames:{RA}evasion_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/undying.tres": {"overlay_frames": f"frames:{RA}undying_aura_frames.tres", "overlay_on_body": "true"},
	# --- Elfo y Orco ---
	"data/classes/rogue_elf.tres": {"sprite_frames": "frames:res://art/characters/rogue_elf/rogue_elf_frames.tres"},
	"data/classes/rogue_orc.tres": {"sprite_frames": "frames:res://art/characters/rogue_orc/rogue_orc_frames.tres"},
	"data/classes/hunter_elf.tres": {"sprite_frames": "frames:res://art/characters/hunter_elf/hunter_elf_frames.tres"},
	"data/classes/hunter_orc.tres": {"sprite_frames": "frames:res://art/characters/hunter_orc/hunter_orc_frames.tres"},
	"data/abilities/re_moon_cut.tres": {"cast_animation": '&"attack"', "impact_frames": f"frames:{RA}moon_slash_frames.tres"},
	"data/abilities/re_wind_step.tres": {"cast_animation": '&"cast_lunge"', "impact_frames": f"frames:{RA}moon_slash_frames.tres"},
	"data/abilities/re_thorn_trap.tres": {"cast_animation": '&"cast_throw"',
		"telegraph_frames": f"frames:{RA}thorn_rune_frames.tres", "impact_frames": f"frames:{RA}thorn_blast_frames.tres"},
	"data/abilities/re_forest_veil.tres": {"cast_animation": '&"cast_buff"'},
	"data/abilities/ro_brutal_cleave.tres": {"cast_animation": '&"attack"', "impact_frames": f"frames:{RA}blood_slash_frames.tres"},
	"data/abilities/ro_savage_charge.tres": {"cast_animation": '&"cast_lunge"', "impact_frames": f"frames:{RA}blood_impact_frames.tres"},
	"data/abilities/ro_blood_whirl.tres": {"cast_animation": '&"cast_spin"', "impact_frames": f"frames:{RA}blood_whirl_blast_frames.tres"},
	"data/abilities/ro_blood_thirst.tres": {"cast_animation": '&"cast_buff"'},
	"data/abilities/he_moon_arrow.tres": {"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{RA}moon_arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}moon_impact_frames.tres"},
	"data/abilities/he_root_arrow.tres": {"cast_animation": '&"cast_power"',
		"projectile_frames": f"frames:{RA}root_arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}thorn_blast_frames.tres"},
	"data/abilities/he_starfall.tres": {"cast_animation": '&"cast_volley"',
		"telegraph_frames": f"frames:{RA}star_rune_frames.tres", "impact_frames": f"frames:{RA}star_blast_frames.tres"},
	"data/abilities/he_forest_veil.tres": {"cast_animation": '&"cast_skill"'},
	"data/abilities/ho_serrated_arrow.tres": {"cast_animation": '&"attack"',
		"projectile_frames": f"frames:{RA}serrated_arrow_projectile_frames.tres", "impact_frames": f"frames:{RA}blood_impact_frames.tres"},
	"data/abilities/ho_throwing_axe.tres": {"cast_animation": '&"cast_power"',
		"projectile_frames": f"frames:{RA}axe_projectile_frames.tres", "impact_frames": f"frames:{RA}blood_impact_frames.tres"},
	"data/abilities/ho_war_cry.tres": {"cast_animation": '&"cast_skill"', "impact_frames": f"frames:{RA}war_cry_blast_frames.tres"},
	"data/abilities/ho_bear_trap.tres": {"cast_animation": '&"cast_skill"',
		"telegraph_frames": f"frames:{RA}trap_rune_frames.tres", "impact_frames": f"frames:{RA}trap_blast_frames.tres"},
	"data/effects/rooted.tres": {"overlay_frames": f"frames:{RA}rooted_mark_frames.tres"},
	"data/effects/bleed.tres": {"overlay_frames": f"frames:{RA}bleed_mark_frames.tres"},
	"data/effects/forest_veil.tres": {"overlay_frames": f"frames:{RA}forest_veil_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/stunned.tres": {"overlay_frames": f"frames:{RA}stunned_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/intimidated.tres": {"overlay_frames": f"frames:{RA}intimidated_aura_frames.tres", "overlay_on_body": "true"},
	"data/effects/frenzy.tres": {"overlay_frames": f"frames:{RA}frenzy_aura_frames.tres", "overlay_on_body": "true"},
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
