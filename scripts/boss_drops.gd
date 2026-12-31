# FILE: boss_drops.gd
# PURPOSE: Drop ng mga boss: 10 junk, 7 useful, 7 job bawat boss, at bihirang boss pet (10%, 50%, o 100% na stats).
# DEPENDS: loot.gd
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

const Loot := preload("res://scripts/loot.gd")
const MobKin := preload("res://scripts/mob_kin.gd")

# Pangalan ng item = "<pangalan ng boss> <dulo>", hal. "Elder Wolf Core".
const JUNK := ["Broken Shard", "Cracked Trinket", "Rusty Scrap", "Torn Cloth", "Dull Pebble", "Dry Husk", "Bent Nail", "Old Rag", "Faded Token", "Splinter"]
const USEFUL := ["Core", "Heart", "Grand Fang", "Grand Hide", "Essence", "Soul Crystal", "Sigil"]
const JOB := ["Ore", "Gemstone", "Ingot", "Bait", "Lure", "Seed", "Herb"]  # 3 mining, 2 fishing, 2 farming

# ===== Pang-balance =====
const JUNK_PER_KILL := 3
const USEFUL_PER_KILL := 2
const JOB_CHANCE := 0.5  # isang job drop
# Boss pet: [tsansa, bahagi ng stats ng boss]. Isa lang ang puwedeng lumabas bawat patay.
const PET_GRADES := [[0.0003, 1.0], [0.0015, 0.5], [0.005, 0.1]]


static func add(drop: Node, boss: String) -> void:
	boss = MobKin.of(boss)
	for n in JUNK_PER_KILL:
		_put(drop, "%s %s" % [boss, JUNK.pick_random()])
	for n in USEFUL_PER_KILL:
		_put(drop, "%s %s" % [boss, USEFUL.pick_random()])
	if randf() < JOB_CHANCE:
		_put(drop, "%s %s" % [boss, JOB.pick_random()])


# Kopya ng boss bilang pet (parehong level at kilos; stats lang ang nababawasan); walang laman kung walang drop.
static func pet_roll(form: Dictionary) -> Dictionary:
	var roll := randf()
	for grade: Array in PET_GRADES:
		roll -= grade[0]
		if roll < 0.0:
			var copy := form.duplicate()
			for key in ["hp", "atk", "pdef", "mdef"]:
				copy[key] = form[key] * grade[1]
			copy.name = "%s %d%%" % [form.name, roundi(grade[1] * 100)]
			return copy
	return {}


static func _put(drop: Node, item: String) -> void:
	for i in Loot.ITEMS.size():
		if Loot.ITEMS[i][0] == item:
			drop.items.append(i)
			return
