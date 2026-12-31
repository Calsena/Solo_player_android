# FILE: mine_data.gd
# PURPOSE: Mga job (Miner, Fisher, Farmer): 10 tier (rarity) ng nakukuha, mga site at NPC, at pang-balance.
# VERSION: v5 | 2026-12-31 | tig-3 mining, fishing, farm site bawat kontinente; job skills

const ORE := 0
const CRYSTAL := 1
const GEM := 2
const FISH := 3
const CROP := 4

# Isang job lang sa isang oras; nakukuha sa NPC sa Continent 1. "model" = hero model na gamit ng NPC.
const JOBS := {
	"miner": {"title": "Miner", "verb": "Mining", "model": "fighter", "about": "Mine ores, crystals and gems.", "color": "d9a05a"},
	"fisher": {"title": "Fisher", "verb": "Fishing", "model": "thief", "about": "Stand by the pond and catch fish automatically.", "color": "5ab4ff"},
	"farmer": {"title": "Farmer", "verb": "Farming", "model": "acolyte", "about": "Pick crops at the farm.", "color": "7ad060"},
}
const JOB_OF := ["miner", "miner", "miner", "fisher", "farmer"]  # ayon sa uri (ORE..CROP)

# [rarity, [ore], [crystal], [gem], [isda], [pananim]] -- bawat isa [pangalan, kulay]
const TIERS := [
	["Common", ["Copper Ore", "d08a5a"], ["Magic Crystal", "c58bff"], ["Quartz", "eef2ff"], ["Sardine", "b8c8d8"], ["Rice", "f0e6c0"]],
	["Uncommon", ["Iron Ore", "c9ced6"], ["Earth Crystal", "b5864a"], ["Amethyst", "a45ce0"], ["Tilapia", "8fa8a0"], ["Corn", "ffd93a"]],
	["Rare", ["Silver Ore", "e8eef7"], ["Water Crystal", "4aa8ff"], ["Topaz", "ffc23a"], ["Bangus", "d0e0f0"], ["Tomato", "e83a2a"]],
	["Epic", ["Gold Ore", "ffd21f"], ["Fire Crystal", "ff6a2a"], ["Garnet", "b3203f"], ["Catfish", "8a7a6a"], ["Carrot", "ff8a1f"]],
	["Legendary", ["Mithril Ore", "9fe8ff"], ["Wind Crystal", "a8f0d0"], ["Emerald", "2fd66a"], ["Salmon", "ff8a6a"], ["Cabbage", "8ad060"]],
	["Mythic", ["Adamantite Ore", "6fd6a0"], ["Ice Crystal", "bdf2ff"], ["Sapphire", "3a6aff"], ["Tuna", "4a6a9a"], ["Pumpkin", "e07a10"]],
	["Ancient", ["Titanium Ore", "8f9bb0"], ["Thunder Crystal", "ffe94a"], ["Ruby", "ff3a5a"], ["Swordfish", "6a9ad0"], ["Strawberry", "ff2a55"]],
	["Divine", ["Orichalcum Ore", "ff9a5a"], ["Light Crystal", "fff6c8"], ["Opal", "ffc8ee"], ["Golden Koi", "ffb02a"], ["Golden Apple", "ffcc00"]],
	["Celestial", ["Meteorite", "7a5a8a"], ["Dark Crystal", "5a3a9a"], ["Diamond", "d8fbff"], ["Moonfish", "e0e8ff"], ["Moon Herb", "8ae0d0"]],
	["Transcendent", ["Celestial Stone", "7affea"], ["Void Crystal", "3a2a5a"], ["Star Gem", "fff06a"], ["Leviathan Fin", "2a8a9a"], ["World Tree Fruit", "b0ff70"]],
]

# ===== Pang-balance: dito baguhin =====
const WEIGHTS := [30, 20, 14, 10, 8, 6, 5, 3, 2, 2]  # dalas ng bawat tier sa mapa
const SECONDS := [4.0, 4.0, 4.0, 6.0, 1.0]  # tagal ayon sa uri; ang isda ay paulit-ulit
const RESPAWN := [5 * 60, 5 * 60, 30 * 60, 0, 3 * 60]  # segundo: ore, crystal, gem, isda (hindi nauubos), pananim
const COUNT := [[1, 3], [1, 3], [1, 2], [1, 1], [1, 3]]  # pinakakaunti at pinakamarami na makukuha
const STONE_CHANCE := 0.3  # tsansa ng Upgrade Stone sa ore rock
const MAX_LEVEL := 100


# Tig-3 site ng bawat job sa lahat ng kontinente. "at" = puwesto hinati sa kalahati ng mapa (iwas sa rehiyon ng boss).
# "home" = sa Continent 1, ang site na may NPC: bawat job sa sariling sulok.
const SITES := [
	{"name": "Ore Quarry", "kind": ORE, "at": Vector2(-0.24, -0.22), "nodes": 14, "color": "d08a5a", "home": Vector2(-0.92, -0.92)},
	{"name": "Crystal Grove", "kind": CRYSTAL, "at": Vector2(0.24, -0.22), "nodes": 14, "color": "6fc8ff"},
	{"name": "Gem Cave", "kind": GEM, "at": Vector2(-0.22, 0.24), "nodes": 6, "color": "ff7ae0"},
	{"name": "Fishing Pond", "kind": FISH, "at": Vector2(0.32, 0.36), "nodes": 8, "color": "5ab4ff", "home": Vector2(0.92, -0.92)},
	{"name": "River Bend", "kind": FISH, "at": Vector2(0.55, -0.18), "nodes": 8, "color": "5ad0e0"},
	{"name": "Deep Lake", "kind": FISH, "at": Vector2(-0.55, 0.18), "nodes": 8, "color": "6a8aff"},
	{"name": "Farm", "kind": CROP, "at": Vector2(-0.55, -0.18), "nodes": 12, "color": "7ad060", "home": Vector2(-0.92, 0.92)},
	{"name": "Orchard", "kind": CROP, "at": Vector2(0.55, 0.18), "nodes": 12, "color": "ffb04a"},
	{"name": "Herb Garden", "kind": CROP, "at": Vector2(0.24, -0.56), "nodes": 12, "color": "8ae0c0"},
]
# Skill ng job (kusang gumagana): [job level, pangalan, ginagawa]. Ang epekto ay nasa mining.gd.
const SKILLS := {
	"miner": [[10, "Quick Swing", "Mine 25% faster"], [25, "Lucky Strike", "25% chance of double yield"], [50, "Stone Sense", "Upgrade Stone 30% -> 60%"]],
	"fisher": [[10, "Quick Cast", "Fish 25% faster"], [25, "Double Catch", "25% chance to catch two"], [50, "Rare Lure", "Better chance of rare fish"]],
	"farmer": [[10, "Green Thumb", "Crops regrow 50% faster"], [25, "Bountiful Harvest", "+1 crop per pick"], [50, "Golden Seed", "10% chance of triple harvest"]],
}
const STAMINA := [1, 1, 5, 1, 1]  # gastos sa Stamina bawat kuha, ayon sa uri (gem = 5)
# Forge
const REFINE := 5  # raw para sa 1 refined
const REFINE_FEE := 100  # gold x (tier+1) sa Blacksmith; libre sa Miner
const CORE_FEE := 500
const CORE_PARTS := [[1, 2, 1], [2, 1, 1]]  # [Ingot, Prism, Cut Gem]: Weapon Core, Armor Core
const CORES := [["Fang", "Hide"], ["Blade", "Shield"], ["Tiger", "Turtle"], ["Falcon", "Bear"], ["Wolf", "Golem"],
	["Wyvern", "Titan"], ["Storm", "Fortress"], ["Dragon", "Aegis"], ["Phoenix", "Sanctuary"], ["Godslayer", "Immortal"]]
const SITE_RADIUS := 22.0  # metro: sakop ng mga node sa isang mining place
const POND := 6.0  # radius ng tubig


# Puwesto ng mga site; iniuusog kapag tumama sa kastilyo o graveyard.
# "npc" (job) ay may laman lang sa tatlong site na may NPC sa Continent 1 ng Earth.
static func sites(half: Vector2, castle: Rect2, grave: Vector3, continent: int, world: int) -> Array:
	var found := []
	var first := world == 0 and continent == 0
	for site: Dictionary in SITES:
		var home: bool = first and site.has("home")
		var radius := SITE_RADIUS
		var spot: Vector2 = site.home if home else site.at
		var way := spot.normalized()
		var at := Vector3(spot.x * half.x, 0, spot.y * half.y)
		for attempt in 4:
			var taken := castle.has_area() and castle.grow(radius).has_point(Vector2(at.x, at.z))
			if not taken and (grave == Vector3.INF or at.distance_to(grave) > radius + 16):
				break
			at -= Vector3(way.x, 0, way.y) * radius * 2  # papaloob, para hindi lumabas ng mapa
		var entry := {"name": site.name, "kind": site.kind, "at": at, "nodes": site.nodes, "color": Color(site.color), "radius": radius, "job": ""}
		if home:
			entry.job = JOB_OF[site.kind]
			entry.npc = at - Vector3(way.x, 0, way.y) * (radius + 3)  # sa bungad, paharap sa gitna
		found.append(entry)
	return found


# Tier na karaniwan sa kontinente: kapareho ng tier ng gear na kaya ng level doon (50 level bawat tier).
static func continent_tier(continent: int) -> int:
	return clampi((continent * 500 / 33 + 1) / 50, 0, TIERS.size() - 1)


# Mining Level na kailangan: tier 1 = Lv 1, tier 2 = Lv 10, ... tier 10 = Lv 90.
static func need_level(tier: int) -> int:
	return maxi(tier * 10, 1)


static func need_xp(level: int) -> int:
	return 12 + level * 3


static func xp_of(tier: int, kind: int) -> int:
	return (4 + tier * 2) * (2 if kind == GEM else 1)


# kind 0 = Ingot, 1 = Prism, 2 = Cut Gem
static func refined(tier: int, kind: int) -> String:
	var raw: String = TIERS[tier][kind + 1][0]
	if kind == ORE:
		return raw.trim_suffix(" Ore").trim_suffix(" Stone") + " Ingot"
	if kind == CRYSTAL:
		return raw.trim_suffix(" Crystal") + " Prism"
	return "Cut " + raw


# side 0 = Weapon Core, 1 = Armor Core
static func core(tier: int, side: int) -> String:
	return CORES[tier][side] + " Core"
