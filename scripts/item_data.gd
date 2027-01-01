# 38 slot ng gamit. Weapon lang ang suot sa panimula.
const SLOTS := [
	["weapon_r", "Weapon R"], ["weapon_l", "Weapon L"], ["helmet", "Helmet"], ["facemask", "Facemask"], ["crown", "Crown"], ["cape", "Cape"],
	["breastplate", "Breastplate"], ["gloves", "Gloves"], ["belt", "Belt"], ["shorts", "Shorts"], ["leggings", "Leggings"], ["shoes", "Shoes"],
	["guardian", "Guardian"], ["elemental", "Elemental"], ["tattoo_head", "Tattoo Head"],
	["ring_r1", "Ring R1"], ["ring_r2", "Ring R2"], ["ring_r3", "Ring R3"], ["ring_r4", "Ring R4"], ["ring_r5", "Ring R5"], ["tattoo_r", "Tattoo R"],
	["ring_l1", "Ring L1"], ["ring_l2", "Ring L2"], ["ring_l3", "Ring L3"], ["ring_l4", "Ring L4"], ["ring_l5", "Ring L5"], ["tattoo_l", "Tattoo L"],
	["earring_r1", "Earring R1"], ["earring_r2", "Earring R2"], ["earring_r3", "Earring R3"], ["earring_l1", "Earring L1"], ["earring_l2", "Earring L2"], ["earring_l3", "Earring L3"],
	["wing", "Wing"], ["title", "Title"], ["pet", "Pet"], ["music", "Music"], ["aura", "Aura"],
]

# Pangalang ipinapakita. Ang lumang pangalan ang nasa save file kaya hindi ito pinapalitan.
const LABELS := {"Espada": "Sword", "Pana": "Bow", "Palaso": "Arrows"}


static func label(item: String) -> String:
	return LABELS.get(item, item)


# Apat na uri ng bag, bawat isa may sariling slot. Ang unang slot lang ang may bag sa panimula.
const BAG_TYPES := {
	"gem": {"label": "Gem & Ore", "slots": 5},  # gem, ore, at bato
	"gear": {"label": "Gear", "slots": 10},
	"potion": {"label": "Potion, Teleport & Food", "card": "Potion, Teleport\n& Food Bag", "slots": 3},
	"other": {"label": "Raw Material", "slots": 5},
}
# Saang bag napupunta ang bawat item; ang wala rito ay sa "other".
const BAG_OF := {"Iron Ore": "gem", "Magic Crystal": "gem", "Mithril Ore": "gem", "Adamantite Ore": "gem",
	"Ruby": "gem", "Sapphire": "gem", "Emerald": "gem", "Upgrade Stone": "gem", "HP Potion": "potion", "SP Potion": "potion", "Yellow HP Potion": "potion", "Yellow SP Potion": "potion", "Blue HP Potion": "potion", "Blue SP Potion": "potion", "Teleport Scroll": "potion", "Antidote": "potion", "Burn Salve": "potion", "Clarity Tonic": "potion", "Iron Will Draught": "potion", "Purify Elixir": "potion", "Battle Tonic": "potion", "Stone Tonic": "potion", "Regen Potion": "potion", "Shield Potion": "potion", "Focus Tonic": "potion", "Poison Flask": "potion", "Slow Bomb": "potion", "Silence Powder": "potion", "Armor Break Oil": "potion",
	"Copper Ore": "gem", "Quartz": "gem", "Earth Crystal": "gem", "Amethyst": "gem", "Silver Ore": "gem", "Water Crystal": "gem",
	"Topaz": "gem", "Gold Ore": "gem", "Fire Crystal": "gem", "Garnet": "gem", "Wind Crystal": "gem", "Ice Crystal": "gem",
	"Titanium Ore": "gem", "Thunder Crystal": "gem", "Orichalcum Ore": "gem", "Light Crystal": "gem", "Opal": "gem", "Meteorite": "gem",
	"Dark Crystal": "gem", "Diamond": "gem", "Celestial Stone": "gem", "Void Crystal": "gem", "Star Gem": "gem",
	"Sardine": "potion", "Tilapia": "potion", "Bangus": "potion", "Catfish": "potion", "Salmon": "potion",
	"Tuna": "potion", "Swordfish": "potion", "Golden Koi": "potion", "Moonfish": "potion", "Leviathan Fin": "potion",
	"Rice": "potion", "Corn": "potion", "Tomato": "potion", "Carrot": "potion", "Cabbage": "potion",
	"Pumpkin": "potion", "Strawberry": "potion", "Golden Apple": "potion", "Moon Herb": "potion", "World Tree Fruit": "potion"}
const DEFAULT_BAG := 99  # capacity ng panimulang bag
const OTHER_BAG := 3000  # Raw Material: maraming klase ng drop, herbs, at isda
const STACK := 999  # max na patong ng isang klase sa isang puwesto; gear ay hindi nagpapatong


# Mga bag, ayon sa laki. "parts" = craft, "diamonds" = binibili lang. Ang Supply Pouch ay panimulang Raw Material bag.
const DIMENSIONAL := 9999  # isa lang bawat uri, at hindi puwede sa pet
const BAGS := [
	{"size": DEFAULT_BAG, "name": "Pouch"},
	{"size": 199, "name": "Pouch II", "parts": {"Copper Ore": 30, "Any Common Herb": 20}},
	{"size": 299, "name": "Pouch III", "parts": {"Iron Ore": 50, "Any Common Fish": 30, "Any Mob Trinket": 10}},
	{"size": 399, "name": "Travellers I Bag", "diamonds": 100},
	{"size": 499, "name": "Travellers II Bag", "diamonds": 200},
	{"size": 599, "name": "Travellers III Bag", "diamonds": 300},
	{"size": 999, "name": "Mythical Bag", "diamonds": 1000},
	{"size": OTHER_BAG, "name": "Supply Pouch"},
	{"size": DIMENSIONAL, "name": "Dimensional Bag", "diamonds": 5000},
]


static func bag_name(size: int) -> String:
	for info: Dictionary in BAGS:
		if info.size == size:
			return info.name
	return "Bag"


# uri -> capacity ng bawat slot; 0 = walang bag.
static func starting_bags() -> Dictionary:
	var bags := {}
	for type in BAG_TYPES:
		var slots: Array = [OTHER_BAG if type == "other" else DEFAULT_BAG]
		for i in range(1, BAG_TYPES[type].slots):
			slots.append(0)
		bags[type] = slots
	return bags


# Pangalan sa maliit na card; dalawang linya kapag mahaba.
static func card_name(type: String) -> String:
	return BAG_TYPES[type].get("card", BAG_TYPES[type].label + " Bag")


static func bag_of(item: String) -> String:
	# Galing sa Forge: Ingot, Prism, Cut Gem, at Core.
	if item.begins_with("Cut ") or item.ends_with(" Ingot") or item.ends_with(" Prism") or item.ends_with(" Core"):
		return "gem"
	return BAG_OF.get(item, "other")


# Nagamit na puwesto ng isang uri: isa bawat gear, at isa bawat stack ng item.
static func used(type: String, gear: Array, loot: Dictionary) -> int:
	if type == "gear":
		return gear.size()
	var total := 0
	for item in loot:
		if bag_of(item) == type:
			total += ceili(loot[item] / float(STACK))
	return total


const STARTING := {
	"squire": {"weapon_r": "Espada", "weapon_l": "Shield"},
	"thief": {"weapon_r": "Dagger", "weapon_l": "Dagger"},
	"fighter": {"weapon_r": "Knuckle", "weapon_l": "Knuckle"},
	"scout": {"weapon_r": "Palaso", "weapon_l": "Pana"},
	"apprentice": {"weapon_r": "Staff"},
	"acolyte": {"weapon_r": "Rod"},
	"summoner": {"weapon_r": "Orb", "weapon_l": "Grimoire"},
}
