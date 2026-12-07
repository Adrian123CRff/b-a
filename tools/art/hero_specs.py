"""Fichas de los heroes dibujados con tools/art/rig.py (64x80)."""
from __future__ import annotations

from rig import ramp, hexc

STEEL = ramp(hexc("#AEB6C6"), shadow_hue=(40, 40, 90))
GOLD = ramp(hexc("#D8A840"), shadow_hue=(90, 40, 40))
WOOD = ramp(hexc("#6A4630"))
LEATHER = ramp(hexc("#5A3E30"))


def _orb(core, mid):
	return ramp(mid, shadow_hue=(30, 10, 60), light_hue=core)


DAWNKEEPER = {
	"name": "dawnkeeper",
	"bulk": 1.05,
	"torso": "long_tabard",
	"head": "face",
	"long_hair": True,
	"circlet": True,
	"pauldrons": True,
	"collar": "metal",
	"emblem": True,
	"cape": {"length": 30, "color": "cape", "trim": True},
	"eye": hexc("#3A2A20"),
	"rim": (255, 214, 120),
	"rim_strength": 0.45,
	"glow_core": (255, 250, 220, 255),
	"glow_mid": (255, 200, 90, 255),
	"weapons": {
		"front": {"kind": "round_shield"},
		"back": {"kind": "mace", "angle": -70},
	},
	"pal": {
		"skin": ramp(hexc("#E8BC98")),
		"hair": ramp(hexc("#E8C060"), shadow_hue=(120, 60, 40)),
		"main": ramp(hexc("#EDE4D0")),
		"robe": ramp(hexc("#EDE4D0"), shadow_hue=(110, 90, 130)),
		"tabard": ramp(hexc("#E07A5F")),
		"cape": ramp(hexc("#C85C48")),
		"chest": STEEL,
		"metal": ramp(hexc("#E6E0D2"), shadow_hue=(110, 90, 70)),
		"trim": GOLD,
		"belt": GOLD,
		"pants": ramp(hexc("#CFC4AE")),
		"boots": ramp(hexc("#B08848")),
		"sleeve": ramp(hexc("#EDE4D0")),
		"glove": ramp(hexc("#D8CDB4")),
		"shield": ramp(hexc("#E8B850"), shadow_hue=(120, 60, 40)),
		"wood": WOOD,
		"blade": STEEL,
		"accent": ramp(hexc("#E07A5F")),
	},
}

SHADOWBLADE = {
	"name": "shadowblade",
	"bulk": 0.9,
	"scale": 1.0,
	"torso": "leather",
	"head": "hood_mask",
	"mask_color": "mask",
	"hood_color": "hood",
	"sash": True,
	"shoulder_cloth": True,
	"cape": {"length": 24, "color": "cape"},
	"eye": (255, 110, 110, 255),
	"eye_glow": (255, 60, 80, 255),
	"rim": (255, 80, 100),
	"rim_strength": 0.65,
	"glow_core": (255, 220, 220, 255),
	"glow_mid": (255, 70, 90, 255),
	"weapons": {
		"front": {"kind": "curved", "angle": 20, "glow": (255, 70, 90, 255)},
		"back": {"kind": "curved", "angle": -30, "glow": (255, 70, 90, 255)},
	},
	"pal": {
		"skin": ramp(hexc("#D8A888")),
		"main": ramp(hexc("#3A3846")),
		"chest": ramp(hexc("#34323E")),
		"skirt": ramp(hexc("#2C2A34")),
		"hood": ramp(hexc("#2E2C38")),
		"mask": ramp(hexc("#24232C")),
		"cape": ramp(hexc("#C0303C"), shadow_hue=(60, 10, 40)),
		"accent": ramp(hexc("#C0303C")),
		"trim": ramp(hexc("#8A8C98")),
		"belt": LEATHER,
		"pants": ramp(hexc("#2A2932")),
		"boots": ramp(hexc("#3E3030")),
		"sleeve": ramp(hexc("#3A3846")),
		"glove": ramp(hexc("#24232C")),
		"hand": ramp(hexc("#24232C")),
		"blade": ramp(hexc("#C8CCD8"), shadow_hue=(60, 20, 50)),
		"wood": LEATHER,
	},
}

VEILBINDER = {
	"name": "veilbinder",
	"bulk": 0.92,
	"torso": "robe",
	"head": "cowl",
	"hood_color": "hood",
	"hood_trim": True,
	"collar": "trim",
	"emblem": True,
	"shoulder_cloth": True,
	"cape": {"length": 28, "color": "cape", "trim": True},
	"eye": (200, 255, 250, 255),
	"eye_glow": (92, 242, 230, 255),
	"rim": (92, 242, 230),
	"rim_strength": 0.45,
	"glow_core": (214, 255, 251, 255),
	"glow_mid": (92, 242, 230, 255),
	"weapons": {"front": {"kind": "tome"}},
	"pal": {
		"skin": ramp(hexc("#C8A8B8")),
		"main": ramp(hexc("#2E9A9A")),
		"robe": ramp(hexc("#1F6E74"), shadow_hue=(40, 20, 80)),
		"chest": ramp(hexc("#2E9A9A")),
		"hood": ramp(hexc("#3B2456")),
		"veil": ramp(hexc("#7AB8C0")),
		"cape": ramp(hexc("#3B2456")),
		"trim": ramp(hexc("#B89A54")),
		"belt": ramp(hexc("#B89A54")),
		"pants": ramp(hexc("#2A1E40")),
		"boots": ramp(hexc("#2A1E40")),
		"sleeve": ramp(hexc("#3B2456")),
		"glove": ramp(hexc("#C8A8B8")),
		"tome": ramp(hexc("#5A3A6A")),
		"wood": WOOD,
		"blade": STEEL,
		"accent": ramp(hexc("#5CF2E6")),
	},
}

SPECS = {s["name"]: s for s in (DAWNKEEPER, SHADOWBLADE, VEILBINDER)}
