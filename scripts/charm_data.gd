# FILE: charm_data.gd
# PURPOSE: Level 1-30 ng Tattoo at Elemental: bonus at gastos.
# DEPENDS: wala
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

# ===== Pang-balance: dito baguhin =====
const MAX_LEVEL := 30
const PER_LEVEL := 0.01  # bonus kada level
const GOLD_PER_LEVEL := 500
const TROPHY := "Any Boss Trophy"  # Core, Heart, Grand Fang, Grand Hide ng boss
# slot -> [mga stat key na dinadagdagan, paliwanag]
const SLOTS := {
	"tattoo_head": [["vitality"], "Max HP"],
	"tattoo_r": [["power"], "Attack"],
	"tattoo_l": [["guard", "ward"], "Defense"],
	"elemental": [["elem"], "Damage vs Elemental bosses"],
}


# Gastos mula sa "level" papunta sa susunod.
static func parts(level: int) -> Dictionary:
	return {TROPHY: ceili(level / 2.0)}


static func price(level: int) -> int:
	return level * GOLD_PER_LEVEL


static func text(slot: String, level: int) -> String:
	return "%s +%d%%" % [SLOTS[slot][1], roundi(level * PER_LEVEL * 100)]
