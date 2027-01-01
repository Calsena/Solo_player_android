# FILE: gear.gd
# PURPOSE: Gear level (1-20), rarity, refine, at stats ng mga suot sa Gear tab. Puro data at formula.
# DEPENDS: item_data.gd
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

const ItemData := preload("res://scripts/item_data.gd")

# Gear tab (12), Rings (10), at Earrings (6) ang may level at refine.
const SLOTS := ["weapon_r", "weapon_l", "helmet", "crown", "facemask", "cape", "breastplate", "gloves", "belt", "shorts", "leggings", "shoes",
	"ring_r1", "ring_r2", "ring_r3", "ring_r4", "ring_r5", "ring_l1", "ring_l2", "ring_l3", "ring_l4", "ring_l5",
	"earring_r1", "earring_r2", "earring_r3", "earring_l1", "earring_l2", "earring_l3"]
const RARITIES := [["Common", "d8dce6"], ["Uncommon", "7dff8a"], ["Rare", "5a8bff"], ["Epic", "c58bff"], ["Legendary", "ffb13b"],
	["Mythic", "ff5a5a"], ["Ancient", "d0a060"], ["Divine", "fff6c8"], ["Celestial", "7affea"], ["Transcendent", "ff7ae0"]]
const MAX_LEVEL := 20  # 2 level bawat rarity
const REFINE_FROM := 5  # gear level kung kailan bukas ang refine
const PLAYER_STEP := 25  # player level na kailangan = (gear lv - 1) x 25
const GROWTH := 1.2  # base stat bawat gear level
const PER_REFINE := 0.02  # dagdag bawat +1
const WEAPON_ATK := 5.0  # base sa gear Lv 1
const ARMOR_HP := 15.0
const ARMOR_DEF := 1.0
const RING_ATK := 0.5  # 10 rings = 1 weapon
const EARRING_HP := 5.0  # 6 earrings = HP ng 2 armor
const SHOP_PRICE := 500  # gold: Common Lv 1 sa Gear Shop
const TRINKET := "Any Mob Trinket"  # kailangan din sa upgrade at Scroll II/III
const TRINKET_STEP := 3  # dagdag na trinket bawat gear level simula Lv 5
const REFINE_FEE := 50  # gold x (tier+1); libre sa Miner
const UPGRADE_FEE := 500
const DROP_CHANCE := [0.3, 0.5, 1.0, 1.0, 0.5]  # extra gear sa boss: Mini, Medium, Big, Elemental, Pet
const DUR_MAX := 100  # durability ng suot na gear
const BROKEN := 0.5  # stats ng sirang gear (0 durability)
const REPAIR_FEE := 2  # gold bawat kulang na durability, x (tier+1)


static func durability(info: Dictionary) -> int:
	return info.get("dur", DUR_MAX)


static func repair_cost(info: Dictionary) -> int:
	return (DUR_MAX - durability(info)) * REPAIR_FEE * (tier(info.get("lv", 1)) + 1)


static func tier(level: int) -> int:  # 0..9: rarity at tier ng materials
	return (level - 1) / 2


static func rarity(level: int) -> String:
	return RARITIES[tier(level)][0]


static func color(level: int) -> Color:
	return Color(RARITIES[tier(level)][1])


static func max_refine(level: int) -> int:
	return 0 if level < REFINE_FROM else 10 + 7 * (level - REFINE_FROM)


# Tsansa ng susunod na refine: huling 3 ay 40%, bago noon 70%, ang mga una ay 100%.
static func chance(level: int, refine: int) -> float:
	var rest := max_refine(level) - (refine + 1)
	if rest < 3:
		return 0.4
	if rest < (6 if level == REFINE_FROM else 5):
		return 0.7
	return 1.0


static func is_weapon(slot: String, item: String) -> bool:
	return slot.begins_with("weapon") and item != "Shield"


# Kabuuang dagdag ng lahat ng suot.
static func totals(equip: Dictionary, worn: Dictionary) -> Dictionary:
	var total := {"atk": 0.0, "hp": 0.0, "def": 0.0}
	for slot: String in equip:
		if not slot in SLOTS:
			continue
		var info: Dictionary = worn.get(slot, {})
		var grow: float = pow(GROWTH, info.get("lv", 1) - 1) * (1.0 + PER_REFINE * info.get("ref", 0))
		if durability(info) <= 0:
			grow *= BROKEN
		if is_weapon(slot, equip[slot]):
			total.atk += WEAPON_ATK * grow
		elif slot.begins_with("ring"):
			total.atk += RING_ATK * grow
		elif slot.begins_with("earring"):
			total.hp += EARRING_HP * grow
		else:
			total.hp += ARMOR_HP * grow
			total.def += ARMOR_DEF * grow
	return total


# "Sword  Lv3 +0"; walang dagdag kung hindi gear na may level.
static func text(slot: String, item: String, info: Dictionary) -> String:
	if not slot in SLOTS:
		return ItemData.label(item)
	var marks: int = info.get("ench", {}).size()
	var broken := "  BROKEN" if durability(info) <= 0 else ""
	return "%s  Lv%d +%d%s%s" % [full_name(item, info), info.get("lv", 1), info.get("ref", 0), " E%d" % marks if marks else "", broken]


# "Lionheart Helmet"; walang set = "Helmet".
static func full_name(item: String, info: Dictionary) -> String:
	var label := ItemData.label(item)
	return "%s %s" % [info["set"], label] if info.has("set") else label


# Pangalan ng gear na galing shop o boss; "" kung walang ganoong gamit ang class.
static func basic_name(slot: String, hero_id: String) -> String:
	if slot.begins_with("weapon"):
		return ItemData.STARTING[hero_id].get(slot, "")
	for entry: Array in ItemData.SLOTS:
		if entry[0] == slot:
			return entry[1]
	return ""


# Ano ang dinadagdag ng slot, para sa Gear Shop.
static func bonus_text(slot: String, item: String) -> String:
	if is_weapon(slot, item) or slot.begins_with("ring"):
		return "Attack"
	return "Max HP" if slot.begins_with("earring") else "Max HP and Defense"


static func random_drop(hero_id: String) -> Dictionary:
	var slots := SLOTS.filter(func(slot): return basic_name(slot, hero_id) != "")
	var slot: String = slots.pick_random()
	var entry := {"slot": slot, "name": basic_name(slot, hero_id)}
	var sets: Variant = load("res://scripts/gear_sets.gd")  # load: iwas paikot na preload
	if slot in sets.PIECES:
		entry["set"] = sets.NAMES[hero_id].pick_random()
	return entry
