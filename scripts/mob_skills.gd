# FILE: mob_skills.gd
# PURPOSE: Passive (◆), active (★), at ultimate ng mobs, bosses, at pets. Data at mga patakaran.
# DEPENDS: stat_data.gd
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

const StatData := preload("res://scripts/stat_data.gd")
const MobKin := preload("res://scripts/mob_kin.gd")

# ===== Pang-balance: dito baguhin =====
const WILD_POWER := 0.7  # lakas ng active ng common mob (boss: buo)
const TAME_PENALTY := 0.1  # bawas sa tame chance bawat skill
const AREA := 4.0  # metro: radius ng "sa lugar" na active
const ULT_AREA := 7.0
const WARNING := 2.0  # segundo ng pulang bilog bago ang ultimate ng boss
const ENRAGE_HP := 0.3
const BAD := ["stun", "root", "slow", "sleep", "poison", "burn", "tempest", "taunt", "paralysis", "freeze", "silence", "fear", "bleed", "blind", "curse", "armor_break"]
# [passives, actives, timbang]
const VARIANTS := [[0, 0, 35], [1, 0, 18], [2, 0, 8], [1, 1, 10], [2, 2, 1], [0, 1, 15], [0, 2, 6], [2, 1, 4], [1, 2, 3]]

const PASSIVES := {
	"tough_body": {"name": "Tough Body", "desc": "Max HP +10%", "hp": 0.10},
	"fierce": {"name": "Fierce", "desc": "Attack +8%", "atk": 0.08},
	"thick_hide": {"name": "Thick Hide", "desc": "Physical Defense +12%", "pdef": 0.12},
	"magic_ward": {"name": "Magic Ward", "desc": "Magical Defense +12%", "mdef": 0.12},
	"swift": {"name": "Swift", "desc": "Attack speed +8%", "haste": 0.08},
	"keen_eye": {"name": "Keen Eye", "desc": "Critical chance +5%", "crit": 0.05},
	"regeneration": {"name": "Regeneration", "desc": "Restores 1% HP every 3s", "regen": 0.00333},
	"thorns": {"name": "Thorns", "desc": "Returns 8% of damage taken", "thorns": 0.08},
	"life_steal": {"name": "Life Steal", "desc": "5% of damage dealt heals", "steal": 0.05},
	"evasion": {"name": "Evasion", "desc": "6% chance to dodge", "dodge": 0.06},
	"elemental_skin": {"name": "Elemental Skin", "desc": "Magic damage taken -15%", "resist": 0.15},
	"last_stand": {"name": "Last Stand", "desc": "Attack +15% below 30% HP", "last": 0.15},
	"critical_force": {"name": "Critical Force", "desc": "Critical damage +20%", "critdmg": 0.20},
	"armor_pierce": {"name": "Armor Pierce", "desc": "Physical Penetration +10%", "ppen": 0.10},
	"arcane_pierce": {"name": "Arcane Pierce", "desc": "Magical Penetration +10%", "mpen": 0.10},
	"quick_feet": {"name": "Quick Feet", "desc": "Movement speed +15%", "speed": 0.15},
	"iron_will": {"name": "Iron Will", "desc": "Stun and root last 30% shorter", "will": 0.30},
	"berserk": {"name": "Berserk", "desc": "Attack speed +15% below 50% HP", "berserk": 0.15},
	"venom_fang": {"name": "Venom Fang", "desc": "10% chance to poison", "venom": 0.10},
	"frost_touch": {"name": "Frost Touch", "desc": "10% chance to slow", "frost": 0.10},
	"burning_body": {"name": "Burning Body", "desc": "Burns close attackers", "scorch": 0.20},
	"second_wind": {"name": "Second Wind", "desc": "Revives with 20% HP once every 3 min", "wind": 0.20},
	"hunter": {"name": "Hunter", "desc": "Damage to common mobs +12%", "hunter": 0.12},
	"giant_slayer": {"name": "Giant Slayer", "desc": "Damage to bosses +8%", "slayer": 0.08},
	# Pang-boss lang
	"colossus": {"name": "Colossus", "desc": "Max HP +20%", "hp": 0.20},
	"tyrant": {"name": "Tyrant", "desc": "Attack +15%", "atk": 0.15},
	"unstoppable": {"name": "Unstoppable", "desc": "Cannot be stunned or rooted", "unstoppable": 1.0},
	"vampiric": {"name": "Vampiric", "desc": "8% of damage dealt heals", "steal": 0.08},
	"ancient_armor": {"name": "Ancient Armor", "desc": "All damage taken -15%", "armor": 0.15},
	"dread_presence": {"name": "Dread Presence", "desc": "Nearby enemies deal 8% less", "dread": 0.08},
}

# hit = x Attack; hits = ilang tama; area = sa lugar; foe/me = [status, segundo, lakas]; drain/heal = bahagi.
const ACTIVES := {
	"heavy_bite": {"name": "Heavy Bite", "desc": "250% damage", "cd": 8.0, "hit": 2.5},
	"tackle": {"name": "Tackle", "desc": "150% damage and stun 1s", "cd": 12.0, "hit": 1.5, "foe": ["stun", 1.0, 0.0]},
	"dash_slash": {"name": "Dash Slash", "desc": "Leaps at the target for 220%", "cd": 10.0, "hit": 2.2, "range": 6.0},
	"poison_spit": {"name": "Poison Spit", "desc": "40% damage each second for 5s", "cd": 12.0, "foe": ["poison", 5.0, 0.4], "range": 5.0},
	"fire_breath": {"name": "Fire Breath", "desc": "180% damage in an area", "cd": 14.0, "hit": 1.8, "area": true},
	"frost_nova": {"name": "Frost Nova", "desc": "120% area damage and slow 3s", "cd": 16.0, "hit": 1.2, "area": true, "foe": ["slow", 3.0, 0.4]},
	"thunder_jolt": {"name": "Thunder Jolt", "desc": "200% damage, jumps to 2 more", "cd": 14.0, "hit": 2.0, "area": true, "most": 3},
	"life_drain": {"name": "Life Drain", "desc": "180% damage, heals half", "cd": 15.0, "hit": 1.8, "drain": 0.5},
	"root": {"name": "Root", "desc": "Holds the target for 3s", "cd": 18.0, "foe": ["root", 3.0, 0.0], "range": 5.0},
	"shell_guard": {"name": "Shell Guard", "desc": "Damage taken -40% for 5s", "cd": 20.0, "me": ["guard", 5.0, 0.4]},
	"war_cry": {"name": "War Cry", "desc": "Attack +20% for 8s", "cd": 25.0, "me": ["might", 8.0, 0.2]},
	"heal_pulse": {"name": "Heal Pulse", "desc": "Heals 15% HP of pet and owner", "cd": 20.0, "heal": 0.15},
	"triple_strike": {"name": "Triple Strike", "desc": "3 hits of 90%", "cd": 9.0, "hit": 0.9, "hits": 3},
	"ground_slam": {"name": "Ground Slam", "desc": "160% area damage and stun 1s", "cd": 18.0, "hit": 1.6, "area": true, "foe": ["stun", 1.0, 0.0]},
	"charge": {"name": "Charge", "desc": "Rushes straight in for 200%", "cd": 12.0, "hit": 2.0, "range": 7.0},
	"rock_throw": {"name": "Rock Throw", "desc": "190% damage from afar", "cd": 10.0, "hit": 1.9, "range": 8.0},
	"wind_slash": {"name": "Wind Slash", "desc": "170% damage through enemies", "cd": 11.0, "hit": 1.7, "area": true, "range": 6.0},
	"toxic_cloud": {"name": "Toxic Cloud", "desc": "Poison cloud for 6s", "cd": 18.0, "area": true, "foe": ["poison", 6.0, 0.4]},
	"sleep_spore": {"name": "Sleep Spore", "desc": "Sleep 4s, wakes when hit", "cd": 22.0, "foe": ["sleep", 4.0, 0.0], "range": 5.0},
	"howl": {"name": "Howl", "desc": "Attack speed +25% for 8s", "cd": 25.0, "me": ["haste", 8.0, 0.25]},
	"taunt": {"name": "Taunt", "desc": "Enemies attack the pet for 5s", "cd": 20.0, "area": true, "foe": ["taunt", 5.0, 0.0]},
	"mirror_coat": {"name": "Mirror Coat", "desc": "Returns 30% damage for 5s", "cd": 22.0, "me": ["reflect", 5.0, 0.3]},
	"cleanse": {"name": "Cleanse", "desc": "Removes bad effects from pet and owner", "cd": 24.0, "cleanse": true},
	"guardian_aura": {"name": "Guardian Aura", "desc": "Owner damage taken -20% for 8s", "cd": 25.0, "ally": ["guard", 8.0, 0.2]},
	"paralyzing_sting": {"name": "Paralyzing Sting", "desc": "120% damage, paralysis 5s (30% miss)", "cd": 16.0, "hit": 1.2, "foe": ["paralysis", 5.0, 0.0], "range": 5.0},
	"ice_fang": {"name": "Ice Fang", "desc": "130% damage, freeze 2s", "cd": 18.0, "hit": 1.3, "foe": ["freeze", 2.0, 0.0]},
	"hush_spore": {"name": "Hush Spore", "desc": "Silence 4s: no skills", "cd": 20.0, "foe": ["silence", 4.0, 0.0], "range": 5.0},
	"scare": {"name": "Scare", "desc": "Fear 2s: target runs away", "cd": 22.0, "foe": ["fear", 2.0, 0.0], "range": 4.0},
	"rend": {"name": "Rend", "desc": "150% damage, bleed 5s (double while moving)", "cd": 14.0, "hit": 1.5, "foe": ["bleed", 5.0, 0.25]},
	"sand_throw": {"name": "Sand Throw", "desc": "Blind 4s (40% miss)", "cd": 18.0, "foe": ["blind", 4.0, 0.0], "range": 5.0},
	"hex": {"name": "Hex", "desc": "Curse 8s: healing halved", "cd": 20.0, "foe": ["curse", 8.0, 0.0], "range": 6.0},
	"armor_crush": {"name": "Armor Crush", "desc": "150% damage, armor break 6s (+30% damage taken)", "cd": 18.0, "hit": 1.5, "foe": ["armor_break", 6.0, 0.0]},
	# Pang-boss lang
	"crushing_blow": {"name": "Crushing Blow", "desc": "350% damage", "cd": 12.0, "hit": 3.5},
	"earthshaker": {"name": "Earthshaker", "desc": "220% area damage and stun 1.5s", "cd": 20.0, "hit": 2.2, "area": true, "foe": ["stun", 1.5, 0.0]},
	"devour": {"name": "Devour", "desc": "250% damage, heals all of it", "cd": 25.0, "hit": 2.5, "drain": 1.0},
	"call_minions": {"name": "Call Minions", "desc": "Boss: calls 3 mobs. Pet: 3 hits of 80%", "cd": 40.0, "hit": 0.8, "hits": 3, "summon": 3},
	"stone_skin": {"name": "Stone Skin", "desc": "Damage taken -60% for 6s", "cd": 30.0, "me": ["guard", 6.0, 0.6]},
	"terror_roar": {"name": "Terror Roar", "desc": "Slows everyone nearby for 4s", "cd": 28.0, "area": true, "foe": ["slow", 4.0, 0.4]},
	# Ultimate
	"cataclysm": {"name": "Cataclysm", "desc": "500% damage in a wide area", "cd": 60.0, "hit": 5.0, "area": true, "ult": true},
	"tidal_wrath": {"name": "Tidal Wrath", "desc": "400% area damage and slow 5s", "cd": 60.0, "hit": 4.0, "area": true, "foe": ["slow", 5.0, 0.4], "ult": true},
	"inferno": {"name": "Inferno", "desc": "Burns the area for 8s", "cd": 60.0, "area": true, "foe": ["burn", 8.0, 0.6], "ult": true},
	"tempest": {"name": "Tempest", "desc": "A whirlwind chases for 6s", "cd": 60.0, "area": true, "foe": ["tempest", 6.0, 0.7], "ult": true},
	"titan_quake": {"name": "Titan Quake", "desc": "450% area damage and stun 2s", "cd": 60.0, "hit": 4.5, "area": true, "foe": ["stun", 2.0, 0.0], "ult": true},
}

# Bawat mob: [passive, passive, active, active]
const SPECIES := {
	"Slime": ["tough_body", "regeneration", "tackle", "poison_spit"], "Green Rat": ["swift", "evasion", "heavy_bite", "poison_spit"],
	"Mushroom": ["magic_ward", "regeneration", "sleep_spore", "toxic_cloud"], "Bee": ["swift", "venom_fang", "triple_strike", "poison_spit"],
	"Wolf": ["fierce", "swift", "heavy_bite", "howl"], "Wild Boar": ["thick_hide", "berserk", "charge", "tackle"],
	"Goblin": ["keen_eye", "hunter", "dash_slash", "rock_throw"], "Treant": ["thick_hide", "regeneration", "root", "guardian_aura"],
	"King Slime": ["tough_body", "second_wind", "ground_slam", "heal_pulse"],
	"Sand Slime": ["tough_body", "thick_hide", "tackle", "shell_guard"], "Scorpion": ["venom_fang", "thick_hide", "poison_spit", "shell_guard"],
	"Cactus Imp": ["thorns", "evasion", "triple_strike", "mirror_coat"], "Vulture": ["keen_eye", "life_steal", "dash_slash", "wind_slash"],
	"Desert Wolf": ["fierce", "quick_feet", "heavy_bite", "howl"], "Sand Lizard": ["quick_feet", "evasion", "charge", "poison_spit"],
	"Bandit": ["keen_eye", "critical_force", "dash_slash", "triple_strike"], "Mummy": ["second_wind", "iron_will", "life_drain", "root"],
	"Scorpion King": ["thick_hide", "venom_fang", "toxic_cloud", "ground_slam"],
	"Ice Slime": ["tough_body", "frost_touch", "frost_nova", "tackle"], "Snow Hare": ["evasion", "quick_feet", "dash_slash", "cleanse"],
	"Frost Shroom": ["magic_ward", "frost_touch", "frost_nova", "sleep_spore"], "Ice Bat": ["life_steal", "evasion", "life_drain", "wind_slash"],
	"Snow Wolf": ["fierce", "frost_touch", "heavy_bite", "howl"], "Tusk Boar": ["thick_hide", "berserk", "charge", "ground_slam"],
	"Frost Goblin": ["keen_eye", "armor_pierce", "rock_throw", "triple_strike"], "Ice Golem": ["thick_hide", "iron_will", "ground_slam", "shell_guard"],
	"Yeti Chief": ["tough_body", "last_stand", "war_cry", "rock_throw"],
	"Mud Slime": ["regeneration", "tough_body", "root", "tackle"], "Bog Frog": ["evasion", "venom_fang", "poison_spit", "heal_pulse"],
	"Poison Shroom": ["venom_fang", "magic_ward", "toxic_cloud", "sleep_spore"], "Mosquito": ["life_steal", "swift", "life_drain", "triple_strike"],
	"Bog Hound": ["fierce", "iron_will", "heavy_bite", "taunt"], "Crocodile": ["thick_hide", "armor_pierce", "heavy_bite", "shell_guard"],
	"Lizardman": ["keen_eye", "second_wind", "dash_slash", "war_cry"], "Rotten Treant": ["thorns", "regeneration", "root", "toxic_cloud"],
	"Swamp Hydra": ["regeneration", "second_wind", "toxic_cloud", "triple_strike"],
	"Lava Slime": ["burning_body", "tough_body", "fire_breath", "tackle"], "Fire Rat": ["burning_body", "swift", "heavy_bite", "fire_breath"],
	"Ember Shroom": ["elemental_skin", "burning_body", "fire_breath", "sleep_spore"], "Fire Bat": ["evasion", "burning_body", "life_drain", "fire_breath"],
	"Hell Hound": ["fierce", "berserk", "heavy_bite", "howl"], "Magma Boar": ["thick_hide", "burning_body", "charge", "ground_slam"],
	"Fire Imp": ["arcane_pierce", "keen_eye", "fire_breath", "war_cry"], "Lava Golem": ["elemental_skin", "iron_will", "ground_slam", "mirror_coat"],
	"Young Drake": ["giant_slayer", "fierce", "fire_breath", "dash_slash"],
	"Shadow Slime": ["evasion", "tough_body", "life_drain", "tackle"], "Night Rat": ["critical_force", "evasion", "dash_slash", "poison_spit"],
	"Glow Shroom": ["magic_ward", "regeneration", "heal_pulse", "sleep_spore"], "Giant Moth": ["elemental_skin", "evasion", "sleep_spore", "wind_slash"],
	"Dire Wolf": ["fierce", "hunter", "heavy_bite", "howl"], "Dark Boar": ["last_stand", "thick_hide", "charge", "war_cry"],
	"Night Stalker": ["critical_force", "life_steal", "dash_slash", "life_drain"], "Elder Treant": ["thorns", "second_wind", "root", "guardian_aura"],
	"Forest Wraith": ["arcane_pierce", "evasion", "life_drain", "toxic_cloud"],
	"Cloud Slime": ["magic_ward", "regeneration", "heal_pulse", "tackle"], "Sky Hare": ["quick_feet", "swift", "dash_slash", "cleanse"],
	"Puff Shroom": ["elemental_skin", "magic_ward", "sleep_spore", "cleanse"], "Harpy": ["keen_eye", "swift", "wind_slash", "howl"],
	"Storm Wolf": ["fierce", "quick_feet", "thunder_jolt", "howl"], "Ram Beast": ["thick_hide", "iron_will", "charge", "tackle"],
	"Sky Raider": ["armor_pierce", "critical_force", "dash_slash", "thunder_jolt"], "Stone Sentinel": ["thick_hide", "thorns", "ground_slam", "taunt"],
	"Thunder Roc": ["giant_slayer", "swift", "thunder_jolt", "wind_slash"],
}

# Pangatlong posibleng active ng ilang mob (mga bagong debuff)
const EXTRA := {
	"Bee": "paralyzing_sting", "Scorpion": "paralyzing_sting", "Scorpion King": "paralyzing_sting", "Mosquito": "paralyzing_sting", "Storm Wolf": "paralyzing_sting", "Sky Raider": "paralyzing_sting",
	"Ice Slime": "ice_fang", "Frost Shroom": "ice_fang", "Snow Wolf": "ice_fang", "Yeti Chief": "ice_fang", "Ice Golem": "ice_fang",
	"Mushroom": "hush_spore", "Puff Shroom": "hush_spore", "Mummy": "hush_spore", "Glow Shroom": "hush_spore",
	"Night Stalker": "scare", "Forest Wraith": "scare", "Dire Wolf": "scare",
	"Wolf": "rend", "Desert Wolf": "rend", "Crocodile": "rend", "Hell Hound": "rend", "Wild Boar": "rend",
	"Goblin": "sand_throw", "Bandit": "sand_throw", "Sand Slime": "sand_throw", "Frost Goblin": "sand_throw", "Harpy": "sand_throw",
	"Fire Imp": "hex", "Rotten Treant": "hex", "Shadow Slime": "hex", "Cactus Imp": "hex",
	"Tusk Boar": "armor_crush", "Magma Boar": "armor_crush", "Ram Beast": "armor_crush", "Dark Boar": "armor_crush",
}

# Ayon sa tier: Mini, Medium, Big, Elemental, Pet. "u" ng Elemental ay ayon sa elemento.
const BOSSES := [
	{"p": ["colossus", "tyrant"], "a": ["crushing_blow", "stone_skin"], "u": "", "enrage": false},
	{"p": ["ancient_armor", "vampiric"], "a": ["earthshaker", "terror_roar"], "u": "cataclysm", "enrage": false},
	{"p": ["colossus", "unstoppable"], "a": ["devour", "call_minions"], "u": "cataclysm", "enrage": true},
	{"p": ["unstoppable", "dread_presence"], "a": ["earthshaker", "stone_skin"], "u": "cataclysm", "enrage": true},
	{"p": ["tyrant", "vampiric"], "a": ["crushing_blow", "call_minions"], "u": "cataclysm", "enrage": true},
]
const ELEMENT_ULTS := {"Earth": "titan_quake", "Water": "tidal_wrath", "Fire": "inferno", "Wind": "tempest"}


# Enhancement ng pet skill: rank 0 = base, hanggang MAX_RANK.
const MAX_RANK := 33
const RANK_POWER := 0.03  # +damage, heal, buff, at passive bawat rank
const RANK_CD := 0.006  # -cooldown bawat rank


static func roman(number: int) -> String:
	var text := ""
	for pair in [[10, "X"], [9, "IX"], [5, "V"], [4, "IV"], [1, "I"]]:
		while number >= pair[0]:
			text += pair[1]
			number -= pair[0]
	return text


static func none() -> Dictionary:
	return {"p": [], "a": [], "u": ""}


# Bunot ng variant ng isang common mob.
static func roll(mob_name: String) -> Dictionary:
	var out := none()
	mob_name = MobKin.of(mob_name)
	if not SPECIES.has(mob_name):
		return out
	var pick := randi() % 100
	for variant: Array in VARIANTS:
		pick -= variant[2]
		if pick < 0:
			var own: Array = SPECIES[mob_name]
			var passives := own.slice(0, 2)
			var actives := own.slice(2, 4)
			if EXTRA.has(mob_name):
				actives.append(EXTRA[mob_name])
			passives.shuffle()
			actives.shuffle()
			out.p = passives.slice(0, variant[0])
			out.a = actives.slice(0, variant[1])
			break
	return out


static func boss(tier: int, element: String) -> Dictionary:
	var info: Dictionary = BOSSES[tier]
	return {"p": info.p.duplicate(), "a": info.a.duplicate(), "u": ELEMENT_ULTS.get(element, info.u) if tier == 3 else info.u}


static func count(skills: Dictionary) -> int:
	return skills.get("p", []).size() + skills.get("a", []).size()


# Palatandaan sa tabi ng pangalan.
static func mark(skills: Dictionary) -> String:
	var text := "◆".repeat(skills.p.size()) + (" " if skills.p and skills.a else "") + "★".repeat(skills.a.size())
	return "  " + text if text else ""


# Kabuuan ng isang stat mula sa mga passive.
static func total(skills: Dictionary, key: String) -> float:
	var sum := 0.0
	var ranks: Dictionary = skills.get("ranks", {})  # pet lang ang may enhancement
	for id: String in skills.get("p", []):
		sum += PASSIVES[id].get(key, 0.0) * (1.0 + RANK_POWER * ranks.get(id, 0))
	return sum


# ----- Status: fx = {uri: [segundo, lakas, orasan]} -----
static func put(fx: Dictionary, status: Array, power := -1.0, skills := {}) -> bool:
	var kind: String = status[0]
	var time: float = status[1]
	if kind in ["stun", "root", "sleep", "freeze", "paralysis", "fear"]:
		if total(skills, "unstoppable") > 0:
			return false
		time *= 1.0 - total(skills, "will")
	fx[kind] = [time, status[2] if power < 0 else power, 0.0]
	return true


static func value(fx: Dictionary, kind: String) -> float:
	return fx[kind][1] if fx.has(kind) else 0.0


static func held(fx: Dictionary) -> bool:
	return fx.has("stun") or fx.has("sleep") or fx.has("freeze")


# Resist: pinaiikli ang debuff. Grupo -> mga status na sakop.
const RESIST := {"res_venom": ["poison", "bleed"], "res_heat": ["burn", "freeze", "tempest"],
	"res_body": ["stun", "root", "slow", "paralysis", "armor_break"], "res_mind": ["sleep", "silence", "blind", "fear", "curse"]}
# Weapon enchant: uri -> [segundo, lakas]; ang lakas ng DoT ay bahagi ng damage ng tama, bawat segundo.
const ON_HIT := {"poison": [3.0, 0.2], "burn": [3.0, 0.3], "slow": [2.0, 0.3], "paralysis": [3.0, 0.0],
	"freeze": [1.5, 0.0], "bleed": [4.0, 0.15], "silence": [3.0, 0.0], "armor_break": [4.0, 0.0]}


# Sablay ang atake dahil sa paralysis o blind ng umaatake.
static func misses(fx: Dictionary) -> bool:
	return (fx.has("paralysis") and randf() < 0.3) or (fx.has("blind") and randf() < 0.4)


# Kalahati ang heal kapag may curse.
static func healing(fx: Dictionary) -> float:
	return 0.5 if fx.has("curse") else 1.0


static func pace(fx: Dictionary) -> float:
	return 1.0 - value(fx, "slow")


static func cleanse(fx: Dictionary) -> void:
	for kind in BAD:
		fx.erase(kind)


# Binabawasan ang oras; ibinabalik ang damage ng lason/sunog kapag may lumipas na 1 segundo.
static func tick(fx: Dictionary, delta: float, moving := false) -> float:
	var damage := 0.0
	for kind: String in fx.keys():
		var entry: Array = fx[kind]
		entry[0] -= delta
		if kind in ["poison", "burn", "tempest", "bleed"]:
			entry[2] += delta
			if entry[2] >= 1.0:
				entry[2] -= 1.0
				damage += entry[1] * (2.0 if kind == "bleed" and moving else 1.0)
		if entry[0] <= 0 and entry[2] < 0.99:
			fx.erase(kind)
	return damage


# Damage na tatama sa may skills na "skills" at status na "fx". 0 = nakaiwas.
static func incoming(skills: Dictionary, fx: Dictionary, dealt: float, magic: bool) -> float:
	if randf() < total(skills, "dodge"):
		return 0.0
	fx.erase("sleep")
	if fx.has("freeze"):  # basag ang yelo
		dealt *= 1.5
		fx.erase("freeze")
	if fx.has("armor_break"):
		dealt *= 1.3
	dealt *= 1.0 - total(skills, "armor")
	if magic:
		dealt *= 1.0 - total(skills, "resist")
	return dealt * (1.0 - value(fx, "guard")) * (1.0 - total(skills, "dread"))


# Attack multiplier: passive, Last Stand, at War Cry.
static func power(skills: Dictionary, fx: Dictionary, health: float) -> float:
	return 1.0 + total(skills, "atk") + (total(skills, "last") if health < 0.3 else 0.0) + value(fx, "might")


# Bilis ng atake: passive, Berserk, Howl, at slow.
static func speed(skills: Dictionary, fx: Dictionary, health: float) -> float:
	return (1.0 + total(skills, "haste") + (total(skills, "berserk") if health < 0.5 else 0.0) + value(fx, "haste")) * pace(fx)
