# FILE: gear_sets.gd
# PURPOSE: Gear sets: 30 bawat class. Bonus kapag 4, 8, o lahat ng piraso sa Gear tab ay iisang set.
# DEPENDS: gear.gd
# VERSION: v2 | 2026-12-31 | debuff resist sa 8 piraso at kumpleto
extends RefCounted

const Gear := preload("res://scripts/gear.gd")

# Gear tab lang ang may set; hindi kasama ang rings at earrings.
const PIECES := ["weapon_r", "weapon_l", "helmet", "crown", "facemask", "cape", "breastplate", "gloves", "belt", "shorts", "leggings", "shoes"]
const STEPS := [1.0, 2.5, 4.5]  # lakas sa 4, 8, at kumpleto
const PER_RARITY := 0.25  # dagdag bawat rarity ng pinakamababang piraso
const SET_FEE := 500  # gold x (tier+1) para palitan ang set sa Forge; libre sa Miner
const RESIST_AT := [0.0, 0.15, 0.3]  # debuff resist sa 4, 8, at kumpleto; kalahati kapag "res_all"
# grupo ng resist bawat set, kapareho ng order ng FOCUS (mob_skills.gd RESIST)
const RESIST := [
	"res_body", "res_body", "res_venom", "res_mind", "res_body", "res_venom", "res_mind", "res_venom", "res_mind", "res_mind",
	"res_heat", "res_venom", "res_mind", "res_mind", "res_body", "res_venom", "res_heat", "res_venom", "res_body", "res_body",
	"res_heat", "res_mind", "res_venom", "res_heat", "res_heat", "res_mind", "res_heat", "res_heat", "res_mind", "res_all"
]

const LABELS := {"power": "Attack", "guard": "Physical Defense", "ward": "Magical Defense", "vitality": "Max HP", "critical": "Crit chance", "haste": "Attack speed", "recovery": "HP regen", "skill": "Skill damage", "lifesteal": "Lifesteal", "focus": "Skill cooldown cut", "dodge": "Dodge chance", "slayer": "Damage vs bosses", "fortune": "Gold", "drops": "Extra mob drop chance", "wisdom": "XP", "fury": "Crit damage", "medic": "HP Potion heal", "endurance": "Max Stamina", "reduce": "Damage reduction", "elem": "Damage vs Elemental bosses", "beast": "Pet damage", "hunter": "Damage vs normal mobs", "reflect": "Damage returned", "execute": "Damage vs low HP", "berserk": "Damage while your HP is low", "opener": "Damage vs full HP", "gather": "Extra gathering chance", "tamer": "Tame chance", "celestial": "Attack, HP and Defense", "res_venom": "Poison/Bleed resist", "res_heat": "Burn/Freeze resist", "res_body": "Stun/Slow resist", "res_mind": "Silence/Blind resist", "res_all": "All debuff resist"}

const FOCUS := [
	"Attack",
	"Defense",
	"Max HP",
	"Critical Rate",
	"Attack Speed",
	"HP Regen",
	"Skill Damage",
	"Lifesteal",
	"Cooldown",
	"Dodge",
	"Boss Damage",
	"Gold and Drops",
	"XP Gain",
	"Critical Damage",
	"Attack and Defense",
	"Attack and Max HP",
	"Defense and Max HP",
	"Potion Effect",
	"Stamina",
	"Damage Reduction",
	"Elemental Damage",
	"Pet Damage",
	"Mob Damage",
	"Revenge",
	"Execute",
	"Berserk",
	"First Strike",
	"Gathering",
	"Taming",
	"All Stats",
]
# stat key -> halaga sa 4 piraso ng Common (kapareho ng order ng FOCUS)
const STATS := [
	{"power": 0.03},
	{"guard": 0.03, "ward": 0.03},
	{"vitality": 0.03},
	{"critical": 0.01},
	{"haste": 0.02},
	{"recovery": 0.05},
	{"skill": 0.04},
	{"lifesteal": 0.006},
	{"focus": 0.015},
	{"dodge": 0.015},
	{"slayer": 0.04},
	{"fortune": 0.04, "drops": 0.03},
	{"wisdom": 0.03},
	{"fury": 0.05},
	{"power": 0.02, "guard": 0.02, "ward": 0.02},
	{"power": 0.02, "vitality": 0.02},
	{"guard": 0.02, "ward": 0.02, "vitality": 0.02},
	{"medic": 0.05},
	{"endurance": 3.0},
	{"reduce": 0.01},
	{"elem": 0.05},
	{"beast": 0.04},
	{"hunter": 0.03},
	{"reflect": 0.05},
	{"execute": 0.05},
	{"berserk": 0.05},
	{"opener": 0.08},
	{"gather": 0.05},
	{"tamer": 0.01},
	{"celestial": 0.015},
]
# class -> pangalan ng set, kapareho ng order ng FOCUS
const NAMES := {
	"squire": ["Lionheart", "Bulwark", "Titanforge", "Kingsblade", "Valiant", "Oathkeeper", "Paladin", "Bloodoath", "Stalwart", "Mirageguard", "Dragonslayer", "Noblecrest", "Squireswill", "Executioner", "Crusader", "Warlord", "Ironwall", "Quartermaster", "Vanguard", "Aegis", "Sunsteel", "Stablemaster", "Sellsword", "Retribution", "Headsman", "Berserker", "Charger", "Frontiersman", "Cavalier", "Emperor"],
	"thief": ["Nightfang", "Shadowveil", "Nightstalker", "Deathmark", "Phantomstep", "Bloodmoon", "Assassin", "Crimsonveil", "Quicksilver", "Ghostwalk", "Kingslayer", "Goldshadow", "Streetwise", "Heartpiercer", "Duskblade", "Ravager", "Nightshell", "Venombrew", "Prowler", "Smokescreen", "Toxinfang", "Shadowhound", "Cutthroat", "Backstab", "Reaper", "Frenzy", "Silent Opening", "Scavenger", "Snakecharmer", "Eclipse"],
	"fighter": ["Dragonfist", "Ironbody", "Mountainborn", "Tigerclaw", "Flashstrike", "Stillwater", "Spiritwave", "Redfang", "Rushingwind", "Flowingriver", "Giantbreaker", "Prizewinner", "Disciple", "Bonecrusher", "Warmonk", "Brawler", "Stoneskin", "Herbalfist", "Endurance", "Iron Shirt", "Thunderpalm", "Beastfist", "Whirlwind", "Counterpalm", "Finishing Blow", "Wildfist", "Opening Palm", "Woodcutter", "Tigertamer", "Ascendant"],
	"scout": ["Hawkeye", "Warden", "Wildheart", "Deadeye", "Windrunner", "Forestborn", "Stormarrow", "Thornstalker", "Swiftquiver", "Mistrunner", "Beasthunter", "Treasureseeker", "Trailblazer", "Longshot", "Skirmisher", "Huntmaster", "Thornguard", "Herbalist", "Pathfinder", "Barkskin", "Frostfletch", "Falconer", "Volley", "Ambusher", "Coup de Grace", "Desperado", "First Arrow", "Forager", "Wildspeaker", "Skylord"],
	"apprentice": ["Inferno", "Frostguard", "Ancientroot", "Starfire", "Stormweave", "Manaspring", "Archmage", "Soulfire", "Timeweaver", "Phasewalker", "Runebreaker", "Alchemist", "Scholar", "Meteorfall", "Battlemage", "Pyrelord", "Runeward", "Elixir", "Aetherflow", "Arcane Barrier", "Elementalist", "Familiar", "Firestorm", "Spellreflect", "Obliterator", "Overload", "Spellrush", "Geomancer", "Mindbinder", "Cosmos"],
	"acolyte": ["Judgment", "Sanctuary", "Saintblood", "Radiant", "Zealot", "Seraph", "Prophet", "Martyr", "Devotion", "Angelveil", "Exorcist", "Pilgrim", "Acolyte's Path", "Divine Wrath", "Templar", "Inquisitor", "Holyshield", "Chalice", "Wayfarer", "Blessed Ward", "Holyflame", "Shepherd", "Purifier", "Atonement", "Last Rites", "Fanatic", "Dawnbringer", "Harvest Blessing", "Gentle Hand", "Archangel"],
	"summoner": ["Dragoncaller", "Beastshell", "Soulbond", "Omen", "Wildpack", "Lifegrove", "Voidpact", "Soulfeaster", "Echocaller", "Spiritveil", "Titancaller", "Starpact", "Apprenticed Soul", "Doomherald", "Warlock", "Overlord", "Carapace", "Moonbrew", "Tireless Pack", "Golemheart", "Primalcaller", "Beastlord", "Swarmlord", "Blood Pact", "Soulharvest", "Feral Bond", "Herald", "Earthcaller", "Packmaster", "Worldsoul"],
}


static func focus_of(hero_id: String, set_name: String) -> String:
	var at: int = NAMES[hero_id].find(set_name)
	return "" if at < 0 else FOCUS[at]


# Ilang piraso ang puwedeng suotin ng class (11 kung iisa ang weapon).
static func most(hero_id: String) -> int:
	return PIECES.filter(func(slot): return Gear.basic_name(slot, hero_id) != "").size()


# Bawat set na suot: {"name", "count", "step" (0 = wala pa), "bonus": key -> halaga}
static func active(hero_id: String, equip: Dictionary, worn: Dictionary) -> Array:
	var levels := {}  # set -> mga gear level ng suot
	for slot: String in PIECES:
		var info: Dictionary = worn.get(slot, {})
		if equip.has(slot) and info.has("set"):
			if not levels.has(info["set"]):
				levels[info["set"]] = []
			levels[info["set"]].append(info.get("lv", 1))
	var found := []
	for set_name: String in levels:
		var at: int = NAMES[hero_id].find(set_name)
		if at < 0:
			continue
		var count: int = levels[set_name].size()
		var step := 0
		if count >= most(hero_id):
			step = 3
		elif count >= 8:
			step = 2
		elif count >= 4:
			step = 1
		var bonus := {}
		if step:
			var scale: float = STEPS[step - 1] * (1.0 + PER_RARITY * Gear.tier(levels[set_name].min()))
			for key: String in STATS[at]:
				bonus[key] = STATS[at][key] * scale
			if RESIST_AT[step - 1] > 0:  # hindi lumalaki sa rarity
				bonus[RESIST[at]] = RESIST_AT[step - 1] * (0.5 if RESIST[at] == "res_all" else 1.0)
		found.append({"name": set_name, "count": count, "step": step, "bonus": bonus})
	return found


static func totals(hero_id: String, equip: Dictionary, worn: Dictionary) -> Dictionary:
	var total := {}
	for entry: Dictionary in active(hero_id, equip, worn):
		for key: String in entry.bonus:
			total[key] = total.get(key, 0.0) + entry.bonus[key]
	return total
