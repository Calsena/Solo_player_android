# FILE: enchant.gd
# PURPOSE: Data at formula ng enchant: scroll, listahan, slot, at kabuuang bonus ng mga suot.
# DEPENDS: gear.gd
# VERSION: v1 | 2026-12-31 | bago (mga stat na enchant muna)
extends RefCounted

const Gear := preload("res://scripts/gear.gd")

# Level I, II, III
const SCROLLS := ["Enchant Scroll I", "Enchant Scroll II", "Enchant Scroll III"]
const SCROLL_PARTS := [{"Sardine": 5, "Rice": 5}, {"Salmon": 5, "Cabbage": 5}, {"Golden Koi": 3, "Golden Apple": 3}]
const SCROLL_FEE := [100, 500, 2500]  # libre sa Fisher at Farmer
const CHANCE := [0.9, 0.6, 0.35]
const FEE := [200, 1000, 5000]  # bayad sa pagkabit
const STAR := "Star Gem"
const STAR_BONUS := 0.2

# kind: "weapon", "armor", o "any". "pct" = porsiyento (0.03 = 3%); hindi pct = buong numero.
const LIST := {
	"power": {"name": "Power", "kind": "weapon", "gem": "Ruby", "crystal": "Fire Crystal", "text": "Attack", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"critical": {"name": "Critical", "kind": "weapon", "gem": "Topaz", "crystal": "Thunder Crystal", "text": "Crit chance", "pct": true, "values": [0.01, 0.02, 0.04], "cap": 0.3},
	"fury": {"name": "Fury", "kind": "weapon", "gem": "Diamond", "crystal": "Thunder Crystal", "text": "Crit damage", "pct": true, "values": [0.05, 0.1, 0.2], "cap": 1.0},
	"pierce": {"name": "Pierce", "kind": "weapon", "gem": "Garnet", "crystal": "Earth Crystal", "text": "Penetration", "pct": false, "values": [3.0, 6.0, 10.0], "cap": 60.0},
	"haste": {"name": "Haste", "kind": "weapon", "gem": "Opal", "crystal": "Wind Crystal", "text": "Attack speed", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"execute": {"name": "Execute", "kind": "weapon", "gem": "Garnet", "crystal": "Dark Crystal", "text": "Damage vs low HP", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"slayer": {"name": "Slayer", "kind": "weapon", "gem": "Diamond", "crystal": "Dark Crystal", "text": "Damage vs bosses", "pct": true, "values": [0.04, 0.08, 0.12], "cap": 0.6},
	"hunter": {"name": "Hunter", "kind": "weapon", "gem": "Topaz", "crystal": "Earth Crystal", "text": "Damage vs normal mobs", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"vitality": {"name": "Vitality", "kind": "armor", "gem": "Emerald", "crystal": "Earth Crystal", "text": "Max HP", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"guard": {"name": "Guard", "kind": "armor", "gem": "Sapphire", "crystal": "Earth Crystal", "text": "Physical Defense", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"ward": {"name": "Ward", "kind": "armor", "gem": "Sapphire", "crystal": "Magic Crystal", "text": "Magical Defense", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"recovery": {"name": "Recovery", "kind": "armor", "gem": "Quartz", "crystal": "Water Crystal", "text": "HP regen", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"spirit": {"name": "Spirit", "kind": "armor", "gem": "Amethyst", "crystal": "Water Crystal", "text": "SP regen", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"medic": {"name": "Medic", "kind": "armor", "gem": "Emerald", "crystal": "Water Crystal", "text": "HP Potion heal", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"fortune": {"name": "Fortune", "kind": "any", "gem": "Topaz", "crystal": "Light Crystal", "text": "Gold", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.5},
	"wisdom": {"name": "Wisdom", "kind": "any", "gem": "Amethyst", "crystal": "Light Crystal", "text": "XP", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"focus": {"name": "Focus", "kind": "any", "gem": "Amethyst", "crystal": "Ice Crystal", "text": "Skill cooldown cut", "pct": true, "values": [0.02, 0.04, 0.06], "cap": 0.3},
	"thrift": {"name": "Thrift", "kind": "any", "gem": "Amethyst", "crystal": "Magic Crystal", "text": "Skill SP cost cut", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"alchemy": {"name": "Alchemy", "kind": "any", "gem": "Quartz", "crystal": "Magic Crystal", "text": "Potion cooldown cut (seconds)", "pct": false, "values": [0.5, 1.0, 2.0], "cap": 5.0},
	"beast": {"name": "Beast Bond", "kind": "any", "gem": "Emerald", "crystal": "Wind Crystal", "text": "Pet damage", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"tamer": {"name": "Tamer", "kind": "any", "gem": "Quartz", "crystal": "Light Crystal", "text": "Tame chance", "pct": true, "values": [0.01, 0.03, 0.05], "cap": 0.25},
	"endurance": {"name": "Endurance", "kind": "any", "gem": "Emerald", "crystal": "Thunder Crystal", "text": "Max Stamina", "pct": false, "values": [3.0, 6.0, 10.0], "cap": 50.0},
	"celestial": {"name": "Celestial", "kind": "any", "gem": "Diamond", "crystal": "Light Crystal", "text": "Attack, HP and Defense", "pct": true, "values": [0.02, 0.04, 0.06], "cap": 0.6},
}
const ROMAN := ["I", "II", "III"]


# Lv 1-6 = 1, Lv 7-14 = 2, Lv 15-20 = 3
static func slots(level: int) -> int:
	return 3 if level >= 15 else (2 if level >= 7 else 1)


static func fits(id: String, slot: String, item: String) -> bool:
	var kind: String = LIST[id].kind
	if kind == "any":
		return true
	if slot.begins_with("ring") or slot.begins_with("earring"):
		return false
	return (kind == "weapon") == Gear.is_weapon(slot, item)


static func value_text(id: String, level: int) -> String:
	var value: float = LIST[id].values[level - 1]
	var shown := "%d%%" % roundi(value * 100) if LIST[id].pct else str(snappedf(value, 0.1)).trim_suffix(".0")
	return "+%s %s" % [shown, LIST[id].text]


# Kabuuan ng lahat ng suot, hanggang cap: id -> halaga.
static func totals(equip: Dictionary, worn: Dictionary) -> Dictionary:
	var total := {}
	for slot: String in equip:
		var ench: Dictionary = worn.get(slot, {}).get("ench", {})
		for id: String in ench:
			if LIST.has(id):
				total[id] = minf(total.get(id, 0.0) + LIST[id].values[ench[id] - 1], LIST[id].cap)
	return total
