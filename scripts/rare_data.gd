# FILE: rare_data.gd
# PURPOSE: Wings (drop lang sa Hells Gates at Heavens) at 700 titles (35 x 20).
# DEPENDS: wala
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

# world index (world_data.gd) -> uri ng pakpak
const WING_WORLDS := {5: "Demon", 6: "Angel"}
# [bilang ng pakpak sa pangalan, tsansa bawat patay]; pinakabihira muna
const WINGS := [["Ten", 0.00005], ["Six", 0.0004], ["Four", 0.0015], ["Twin", 0.005]]

const FIRST := ["Fearless", "Silent", "Crimson", "Golden", "Frozen", "Burning", "Shadow", "Radiant", "Savage", "Ancient",
	"Eternal", "Wandering", "Iron", "Silver", "Emerald", "Azure", "Violet", "Thunder", "Storm", "Sacred",
	"Cursed", "Forsaken", "Noble", "Wild", "Phantom", "Celestial", "Infernal", "Lunar", "Solar", "Royal",
	"Mystic", "Ruthless", "Gentle", "Tireless", "Legendary"]
const LAST := ["Slayer", "Hunter", "Guardian", "Wanderer", "Champion", "Scholar", "Warden", "Reaper", "Knight", "Tamer",
	"Miner", "Angler", "Harvester", "Conqueror", "Seeker", "Sentinel", "Monarch", "Phoenix", "Dragon", "Legend"]


static func random_title() -> String:
	return "%s %s" % [FIRST.pick_random(), LAST.pick_random()]


# {} kung walang pakpak; isa lang bawat patay.
static func wing_roll(world: int) -> Dictionary:
	if not WING_WORLDS.has(world):
		return {}
	var roll := randf()
	for wing: Array in WINGS:
		roll -= wing[1]
		if roll < 0.0:
			return {"slot": "wing", "name": "%s %s Wings" % [wing[0], WING_WORLDS[world]]}
	return {}
