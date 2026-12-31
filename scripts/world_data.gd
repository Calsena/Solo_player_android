# 7 mundo. Iisa ang layout; kulay, palamuti, at lakas ng mob ang iba.
# Earth lang ang may level. Ang iba ay by events: every = kada ilang buwan, once = sa ika-ilang buwan.
# power = multiplier ng HP, atake, at EXP ng mob.
const WORLDS := [
	{"name": "Earth", "level": 1, "power": 1.0, "prop": "pine",
		"sky": "9fc9e8", "ground": "5e8c4a", "path": "c2a675", "leaf": "2f6b3a"},
	{"name": "Earth Elemental World", "every": 1, "power": 1.4, "prop": "rock",
		"sky": "c9b48a", "ground": "8a6a44", "path": "b89a6a", "leaf": "6e6258"},
	{"name": "Water Elemental World", "every": 1, "power": 1.9, "prop": "rock",
		"sky": "9fd8e8", "ground": "3f86a8", "path": "d8cc9a", "leaf": "5fc6c0"},
	{"name": "Fire Elemental World", "every": 1, "power": 2.5, "prop": "rock",
		"sky": "7a3b2e", "ground": "3a2e2e", "path": "d9622b", "leaf": "55403c"},
	{"name": "Wind Elemental World", "every": 1, "power": 3.2, "prop": "cloud",
		"sky": "cdeee0", "ground": "8cc8a0", "path": "e8f4e0", "leaf": "e8fff6"},
	{"name": "Hells Gates", "every": 6, "power": 4.0, "prop": "dead",
		"sky": "2a0a10", "ground": "2a1418", "path": "8a1c1c", "leaf": "140808"},
	{"name": "Heavens", "once": 7, "power": 5.0, "prop": "cloud",
		"sky": "7ec8f5", "ground": "f4f0ff", "path": "ffd76a", "leaf": "ffffff"},
]

# Kulay ng mga kontinente ng Earth, paulit-ulit.
const THEMES := [
	{"name": "Earth", "level": 1, "power": 1.0, "prop": "pine",
		"sky": "9fc9e8", "ground": "5e8c4a", "path": "c2a675", "leaf": "2f6b3a"},
	{"name": "Desert", "level": 5, "power": 1.4, "prop": "cactus",
		"sky": "f3d9a4", "ground": "d9b36c", "path": "b08850", "leaf": "4f8a4a"},
	{"name": "Snow", "level": 10, "power": 1.9, "prop": "pine",
		"sky": "c9dcea", "ground": "e8eef4", "path": "a9bccd", "leaf": "7fa8a0"},
	{"name": "Swamp", "level": 15, "power": 2.5, "prop": "dead",
		"sky": "8a9a7a", "ground": "4a5a3a", "path": "6e5f45", "leaf": "3f4a2a"},
	{"name": "Volcano", "level": 20, "power": 3.2, "prop": "rock",
		"sky": "7a3b2e", "ground": "3a2e2e", "path": "d9622b", "leaf": "55403c"},
	{"name": "Night Forest", "level": 25, "power": 4.0, "prop": "pine",
		"sky": "1b2140", "ground": "2c4a46", "path": "5a5f7a", "leaf": "4b3a7a"},
	{"name": "Sky", "level": 30, "power": 5.0, "prop": "cloud",
		"sky": "7ec8f5", "ground": "f4f0ff", "path": "ffd76a", "leaf": "ffffff"},
]


# Ang Earth (World 1) ay may 33 kontinente. Hiram muna ang itsura ng 7 mundo, paulit-ulit.
const CONTINENTS := 33

# Mga kontinenteng may kastilyo (0 = Continent 1): 1, 6, 11, 16, 21, 26, 31.
# Kada 5 kontinente, kaya tig-isang kastilyo ang 7 tema.
const CASTLES := [0, 5, 10, 15, 20, 25, 30]


# Petsa ng launch ng laro: dito nagsisimula ang pagbilang ng buwan. Palitan bago i-release.
const LAUNCH := {"year": 2027, "month": 1, "day": 1}


# Petsa ng ika-n buwan mula launch. Kung wala ang araw sa buwan (hal. Feb 31), huling araw.
static func event_date(n: int) -> Dictionary:
	var total: int = LAUNCH.month - 1 + n
	var year: int = LAUNCH.year + total / 12
	var month := total % 12 + 1
	var days: int = [31, 28, 31, 30, 31, 30, 31, 31, 30, 31, 30, 31][month - 1]
	if month == 2 and year % 4 == 0 and (year % 100 != 0 or year % 400 == 0):
		days = 29
	return {"year": year, "month": month, "day": mini(LAUNCH.day, days)}


static func _day_key(date: Dictionary) -> int:
	return date.year * 10000 + date.month * 100 + date.day


# Susunod na araw na bukas ang mundo (kasama ang ngayon). Walang laman = hindi na magbubukas.
static func next_open(world: int, today := Time.get_date_dict_from_system()) -> Dictionary:
	var data: Dictionary = WORLDS[world]
	if data.has("once"):
		var only := event_date(data.once)
		return only if _day_key(only) >= _day_key(today) else {}
	var n: int = data.every
	while _day_key(event_date(n)) < _day_key(today):
		n += data.every
	return event_date(n)


static func is_open(world: int, today := Time.get_date_dict_from_system()) -> bool:
	if world == 0:
		return true
	var date := next_open(world, today)
	return not date.is_empty() and _day_key(date) == _day_key(today)


const MAX_LEVEL := 500


static func continent_level(i: int) -> int:
	return i * MAX_LEVEL / CONTINENTS + 1  # 1, 16, 31, ... 485


static func continent_last_level(i: int) -> int:
	return continent_level(i + 1) - 1 if i + 1 < CONTINENTS else MAX_LEVEL


# Pangalan ng 33 kontinente, ayon sa pagkakasunod. Bagay sa tema: Earth, Desert, Snow, Swamp, Volcano, Night Forest, Sky.
const NAMES := [
	"Greenvale", "Sunscar", "Frostholm", "Mirefen", "Emberfall", "Duskwood", "Skyreach",
	"Oakheart", "Dunemar", "Whitepeak", "Bogmoor", "Ashcrag", "Moonshade", "Cloudrest",
	"Fernhollow", "Goldsand", "Icevein", "Blackmarsh", "Cinderholm", "Nightbloom", "Starspire",
	"Elderglen", "Mirage Reach", "Snowmere", "Rotwater", "Magmaris", "Gloomroot", "Halocrest",
	"Willowmere", "Amberwaste", "Glacierfang", "Venomfen", "Dragonmaw",
]


static func continent_name(i: int) -> String:
	return NAMES[i]


static func has_castle(continent: int) -> bool:
	return continent in CASTLES


# Pinakamataas na kontinenteng bukas na sa level na ito.
static func highest_continent(level: int) -> int:
	var i := 0
	while i + 1 < CONTINENTS and level >= continent_level(i + 1):
		i += 1
	return i


# Level ng mga mob sa isang area: gitna = 0, kanluran = 1, silangan = 2.
static func area_levels(continent: int, area: int) -> Array:
	var first := continent_level(continent)
	var levels: Array = [[0, 1, 2], [3, 5, 7], [9, 11]][area].map(func(offset): return first + offset)
	if area == 2:
		levels.append(continent_last_level(continent))
	return levels


# Ang lugar na lalaruin: kontinente kung Earth, kung hindi ay ang mundo mismo.
static func place(world: int, continent: int) -> Dictionary:
	if world != 0:
		return WORLDS[world]
	var area: Dictionary = THEMES[continent % THEMES.size()].duplicate()
	area.name = continent_name(continent)
	area.level = continent_level(continent)
	area.power = 1.0  # sa level ng mob na galing ang lakas
	return area
