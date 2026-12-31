# FILE: enchant.gd
# PURPOSE: Data at formula ng enchant: scroll, listahan, slot, at kabuuang bonus ng mga suot.
# DEPENDS: gear.gd
# VERSION: v2 | 2026-12-31 | debuff at resist na enchant
extends RefCounted

const Gear := preload("res://scripts/gear.gd")
const MineData := preload("res://scripts/mine_data.gd")

# Level I, II, III
const SCROLLS := ["Enchant Scroll I", "Enchant Scroll II", "Enchant Scroll III"]
const SCROLL_PARTS := [{"Any Common Fish": 5, "Rice": 5, "Any Common Herb": 3},
	{"Any Legendary Fish": 5, "Cabbage": 5, "Any Legendary Herb": 3, "Any Mob Trinket": 5},
	{"Any Transcendent Fish": 10, "World Tree Fruit": 10, "Any Transcendent Herb": 10, "Any Boss Soul Crystal": 5, "Any Elemental Sigil": 3, "Any Mob Trinket": 20}]
# Tier ng gem at crystal bawat enchant level (I, II, III); salit-salit ang dalawang magkasunod na tier.
const MATERIAL_TIER := [0, 4, 8]
const MATERIAL_COUNT := [1, 2, 10]  # ilan ng gem at ng crystal
const SCROLL_FEE := [100, 500, 10000]  # libre sa Fisher at Farmer
const CHANCE := [0.9, 0.6, 0.25]
const FEE := [200, 1000, 25000]  # bayad sa pagkabit
const STAR := "Star Gem"
const STAR_BONUS := 0.2

# kind: "weapon", "armor", o "any". "pct" = porsiyento (0.03 = 3%); hindi pct = buong numero.
const LIST := {
	"power": {"name": "Power", "kind": "weapon", "text": "Attack", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"critical": {"name": "Critical", "kind": "weapon", "text": "Crit chance", "pct": true, "values": [0.01, 0.02, 0.04], "cap": 0.3},
	"fury": {"name": "Fury", "kind": "weapon", "text": "Crit damage", "pct": true, "values": [0.05, 0.1, 0.2], "cap": 1.0},
	"pierce": {"name": "Pierce", "kind": "weapon", "text": "Penetration", "pct": false, "values": [3.0, 6.0, 10.0], "cap": 60.0},
	"haste": {"name": "Haste", "kind": "weapon", "text": "Attack speed", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"execute": {"name": "Execute", "kind": "weapon", "text": "Damage vs low HP", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"slayer": {"name": "Slayer", "kind": "weapon", "text": "Damage vs bosses", "pct": true, "values": [0.04, 0.08, 0.12], "cap": 0.6},
	"hunter": {"name": "Hunter", "kind": "weapon", "text": "Damage vs normal mobs", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"vitality": {"name": "Vitality", "kind": "armor", "text": "Max HP", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"guard": {"name": "Guard", "kind": "armor", "text": "Physical Defense", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"ward": {"name": "Ward", "kind": "armor", "text": "Magical Defense", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.6},
	"recovery": {"name": "Recovery", "kind": "armor", "text": "HP regen", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"spirit": {"name": "Spirit", "kind": "armor", "text": "SP regen", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"medic": {"name": "Medic", "kind": "armor", "text": "HP Potion heal", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.75},
	"fortune": {"name": "Fortune", "kind": "any", "text": "Gold", "pct": true, "values": [0.05, 0.1, 0.15], "cap": 0.5},
	"wisdom": {"name": "Wisdom", "kind": "any", "text": "XP", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"focus": {"name": "Focus", "kind": "any", "text": "Skill cooldown cut", "pct": true, "values": [0.02, 0.04, 0.06], "cap": 0.3},
	"thrift": {"name": "Thrift", "kind": "any", "text": "Skill SP cost cut", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"alchemy": {"name": "Alchemy", "kind": "any", "text": "Potion cooldown cut (seconds)", "pct": false, "values": [0.5, 1.0, 2.0], "cap": 5.0},
	"beast": {"name": "Beast Bond", "kind": "any", "text": "Pet damage", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.5},
	"tamer": {"name": "Tamer", "kind": "any", "text": "Tame chance", "pct": true, "values": [0.01, 0.03, 0.05], "cap": 0.25},
	"endurance": {"name": "Endurance", "kind": "any", "text": "Max Stamina", "pct": false, "values": [3.0, 6.0, 10.0], "cap": 50.0},
	"celestial": {"name": "Celestial", "kind": "any", "text": "Attack, HP and Defense", "pct": true, "values": [0.02, 0.04, 0.06], "cap": 0.6},
	# Debuff sa tama (weapon) at resist (armor); nasa dulo para hindi nagbabago ang materials ng iba
	"on_poison": {"name": "Venom Edge", "kind": "weapon", "text": "Poison chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_burn": {"name": "Ember Edge", "kind": "weapon", "text": "Burn chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_slow": {"name": "Chill Edge", "kind": "weapon", "text": "Slow chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_paralysis": {"name": "Shock Edge", "kind": "weapon", "text": "Paralysis chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_freeze": {"name": "Frost Edge", "kind": "weapon", "text": "Freeze chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_bleed": {"name": "Rending Edge", "kind": "weapon", "text": "Bleed chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_silence": {"name": "Hush Edge", "kind": "weapon", "text": "Silence chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"on_armor_break": {"name": "Shatter Edge", "kind": "weapon", "text": "Armor Break chance on hit", "pct": true, "values": [0.03, 0.06, 0.1], "cap": 0.3},
	"res_venom": {"name": "Antivenom", "kind": "armor", "text": "Poison and Bleed resist", "pct": true, "values": [0.1, 0.2, 0.3], "cap": 0.7},
	"res_heat": {"name": "Weatherproof", "kind": "armor", "text": "Burn, Freeze, Tempest resist", "pct": true, "values": [0.1, 0.2, 0.3], "cap": 0.7},
	"res_body": {"name": "Steadfast", "kind": "armor", "text": "Stun, Root, Slow, Paralysis, Armor Break resist", "pct": true, "values": [0.1, 0.2, 0.3], "cap": 0.7},
	"res_mind": {"name": "Clear Mind", "kind": "armor", "text": "Sleep, Silence, Blind, Fear, Curse resist", "pct": true, "values": [0.1, 0.2, 0.3], "cap": 0.7},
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


# [gem, crystal] ng enchant sa level na ito.
static func materials(id: String, level: int) -> Array:
	var n := LIST.keys().find(id)
	var base: int = MATERIAL_TIER[level - 1]
	return [MineData.TIERS[base + n % 2][MineData.GEM + 1][0], MineData.TIERS[base + (n / 2) % 2][MineData.CRYSTAL + 1][0]]


# Kabuuan ng lahat ng suot, hanggang cap: id -> halaga.
static func totals(equip: Dictionary, worn: Dictionary) -> Dictionary:
	var total := {}
	for slot: String in equip:
		var ench: Dictionary = worn.get(slot, {}).get("ench", {})
		for id: String in ench:
			if LIST.has(id):
				total[id] = minf(total.get(id, 0.0) + LIST[id].values[ench[id] - 1], LIST[id].cap)
	return total
