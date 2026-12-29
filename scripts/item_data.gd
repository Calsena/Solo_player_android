# 41 slot ng gamit. Weapon lang ang suot sa panimula.
const SLOTS := [
	["weapon_r", "Weapon R"], ["weapon_l", "Weapon L"], ["helmet", "Helmet"], ["facemask", "Facemask"], ["crown", "Crown"], ["cape", "Cape"],
	["breastplate", "Breastplate"], ["gloves", "Gloves"], ["belt", "Belt"], ["shorts", "Shorts"], ["leggings", "Leggings"], ["shoes", "Shoes"],
	["guardian", "Guardian"], ["elemental_1", "Elemental 1"], ["elemental_2", "Elemental 2"], ["elemental_3", "Elemental 3"], ["elemental_4", "Elemental 4"], ["tattoo_head", "Tattoo Head"],
	["ring_r1", "Ring R1"], ["ring_r2", "Ring R2"], ["ring_r3", "Ring R3"], ["ring_r4", "Ring R4"], ["ring_r5", "Ring R5"], ["tattoo_r", "Tattoo R"],
	["ring_l1", "Ring L1"], ["ring_l2", "Ring L2"], ["ring_l3", "Ring L3"], ["ring_l4", "Ring L4"], ["ring_l5", "Ring L5"], ["tattoo_l", "Tattoo L"],
	["earring_r1", "Earring R1"], ["earring_r2", "Earring R2"], ["earring_r3", "Earring R3"], ["earring_l1", "Earring L1"], ["earring_l2", "Earring L2"], ["earring_l3", "Earring L3"],
	["wing", "Wing"], ["title", "Title"], ["pet", "Pet"], ["music", "Music"], ["aura", "Aura"],
]

# Pangalang ipinapakita. Ang lumang pangalan ang nasa save file kaya hindi ito pinapalitan.
const LABELS := {"Espada": "Sword", "Pana": "Bow", "Palaso": "Arrows"}


static func label(item: String) -> String:
	return LABELS.get(item, item)


const AURA := "Golden Aura"  # libreng aura sa bag

const STARTING := {
	"squire": {"weapon_r": "Espada", "weapon_l": "Shield"},
	"thief": {"weapon_r": "Dagger", "weapon_l": "Dagger"},
	"fighter": {"weapon_r": "Knuckle", "weapon_l": "Knuckle"},
	"scout": {"weapon_r": "Palaso", "weapon_l": "Pana"},
	"apprentice": {"weapon_r": "Staff"},
	"acolyte": {"weapon_r": "Rod"},
	"summoner": {"weapon_r": "Orb", "weapon_l": "Grimoire"},
}
