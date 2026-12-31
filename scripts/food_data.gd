# FILE: food_data.gd
# PURPOSE: 500 luto ng Cook NPC: bawat rarity: 50 Basic, 5 PVE, 5 PVP (600 lahat). Pangalan = pananim + uri ng luto.
# DEPENDS: mine_data.gd, crop_data.gd
# VERSION: v3 | 2026-12-31 | resist sa PVE na luto
extends RefCounted

const MineData := preload("res://scripts/mine_data.gd")
const CropData := preload("res://scripts/crop_data.gd")

# ===== Pang-balance: dito baguhin =====
const MINUTES := 10  # tagal ng buff
const CROPS_NEEDED := 3
# [luto, buff key, dagdag kada tier, pangalan ng buff, "Fish" o "Herb", ilan]
const DISHES := [
	["Soup", "vitality", 0.03, "Max HP", "Fish", 1],
	["Stew", "guard", 0.04, "Physical Defense", "Fish", 1],
	["Grill", "power", 0.02, "Attack", "Fish", 1],
	["Salad", "spirit", 0.10, "SP Regen", "Herb", 2],
	["Pie", "wisdom", 0.02, "EXP", "Herb", 2],
	["Bowl", "recovery", 0.10, "HP Regen", "Fish", 1],
	["Skewer", "haste", 0.01, "Attack Speed", "Fish", 1],
	["Porridge", "ward", 0.04, "Magical Defense", "Herb", 2],
	["Roast", "fury", 0.03, "Critical Damage", "Herb", 2],
	["Dumplings", "critical", 0.005, "Critical Chance", "Fish", 1],
]


const KINDS := ["Basic", "PVE", "PVP"]  # isang aktibong buff bawat uri
# PVE: [luto, buff key, dagdag kada tier, pangalan ng buff]
const PVE := [
	["Bento", "hunter", 0.03, "Damage to Mobs"],
	["Curry", "slayer", 0.02, "Damage to Bosses"],
	["Jerky", "pve_guard", 0.015, "Damage Reduction from Monsters"],
	["Sushi", "fortune", 0.05, "Gold"],
	["Broth", "tamer", 0.005, "Tame Chance"],
]
# PVP: gagana pa lang kapag may online PvP na
const PVP := [
	["Burger", "pvp_power", 0.02, "PVP Damage"],
	["Noodles", "pvp_guard", 0.015, "PVP Damage Reduction"],
	["Tart", "pvp_vitality", 0.02, "PVP Max HP"],
	["Tea", "pvp_resist", 0.04, "PVP Stun and Root Resist"],
	["Dango", "pvp_thrift", 0.02, "PVP SP Cost Reduction"],
]


# Dagdag na resist ng PVE luto: [key, kada tier, pangalan]
const PVE_RESIST := {
	"Bento": ["res_venom", 0.04, "Poison/Bleed Resist"],
	"Curry": ["res_heat", 0.04, "Burn/Freeze Resist"],
	"Jerky": ["res_body", 0.04, "Stun/Slow Resist"],
	"Sushi": ["res_mind", 0.04, "Silence/Blind Resist"],
	"Broth": ["res_all", 0.02, "All Debuff Resist"],
}


static func crops(tier: int) -> Array:
	return [MineData.TIERS[tier][MineData.CROP + 1][0]] + CropData.CROPS[tier]


static func _recipe(dish: Array, crop: String, parts: Dictionary, tier: int) -> Dictionary:
	var value: float = dish[2] * (tier + 1)
	return {"name": "%s %s" % [crop, dish[0]], "parts": parts, "key": dish[1], "value": value,
		"buff": "%s +%s%%" % [dish[3], String.num(value * 100.0, 1).trim_suffix(".0")]}


# Mga luto ng isang rarity at uri: {name, parts, key, value, buff}.
static func recipes(tier: int, kind := 0) -> Array:
	var found := []
	var all := crops(tier)
	var rank: String = MineData.TIERS[tier][0]
	if kind == 0:
		for i in all.size():
			var dish: Array = DISHES[i % DISHES.size()]
			var parts := {all[i]: CROPS_NEEDED}
			parts["Any %s %s" % [rank, dish[4]]] = dish[5]
			found.append(_recipe(dish, all[i], parts, tier))
		return found
	for i in 5:  # PVE: unang 5 pananim; PVP: sumunod na 5
		var dish: Array = (PVE if kind == 1 else PVP)[i]
		var crop: String = all[i if kind == 1 else i + 5]
		var parts := {crop: 4 if kind == 1 else 5}
		parts["Any %s Fish" % rank] = 2
		if kind == 2:
			parts["Any %s Herb" % rank] = 2
		var made := _recipe(dish, crop, parts, tier)
		if kind == 1:
			var extra: Array = PVE_RESIST[dish[0]]
			made.extra_key = extra[0]
			made.extra_value = extra[1] * (tier + 1)
			made.buff += ", %s +%d%%" % [extra[2], roundi(made.extra_value * 100)]
		found.append(made)
	return found
