# 7 mundo. Iisa ang layout; kulay, palamuti, at lakas ng mob ang iba.
# level = kailangan para mabuksan, power = multiplier ng HP, atake, at EXP ng mob.
const WORLDS := [
	{"name": "Earth", "level": 1, "power": 1.0, "prop": "pine",
		"sky": "9fc9e8", "ground": "5e8c4a", "path": "c2a675", "leaf": "2f6b3a"},
	{"name": "Earth Elemental", "level": 5, "power": 1.4, "prop": "rock",
		"sky": "c9b48a", "ground": "8a6a44", "path": "b89a6a", "leaf": "6e6258"},
	{"name": "Water Elemental", "level": 10, "power": 1.9, "prop": "rock",
		"sky": "9fd8e8", "ground": "3f86a8", "path": "d8cc9a", "leaf": "5fc6c0"},
	{"name": "Fire Elemental", "level": 15, "power": 2.5, "prop": "rock",
		"sky": "7a3b2e", "ground": "3a2e2e", "path": "d9622b", "leaf": "55403c"},
	{"name": "Wind Elemental", "level": 20, "power": 3.2, "prop": "cloud",
		"sky": "cdeee0", "ground": "8cc8a0", "path": "e8f4e0", "leaf": "e8fff6"},
	{"name": "Hells Gates", "level": 25, "power": 4.0, "prop": "dead",
		"sky": "2a0a10", "ground": "2a1418", "path": "8a1c1c", "leaf": "140808"},
	{"name": "Heavens", "level": 30, "power": 5.0, "prop": "cloud",
		"sky": "7ec8f5", "ground": "f4f0ff", "path": "ffd76a", "leaf": "ffffff"},
]

# Kulay ng mga kontinente ng Earth, paulit-ulit.
const THEMES := [
	{"name": "Earth", "level": 1, "power": 1.0, "prop": "pine",
		"sky": "9fc9e8", "ground": "5e8c4a", "path": "c2a675", "leaf": "2f6b3a"},
	{"name": "Disyerto", "level": 5, "power": 1.4, "prop": "cactus",
		"sky": "f3d9a4", "ground": "d9b36c", "path": "b08850", "leaf": "4f8a4a"},
	{"name": "Niyebe", "level": 10, "power": 1.9, "prop": "pine",
		"sky": "c9dcea", "ground": "e8eef4", "path": "a9bccd", "leaf": "7fa8a0"},
	{"name": "Latian", "level": 15, "power": 2.5, "prop": "dead",
		"sky": "8a9a7a", "ground": "4a5a3a", "path": "6e5f45", "leaf": "3f4a2a"},
	{"name": "Bulkan", "level": 20, "power": 3.2, "prop": "rock",
		"sky": "7a3b2e", "ground": "3a2e2e", "path": "d9622b", "leaf": "55403c"},
	{"name": "Gabing Gubat", "level": 25, "power": 4.0, "prop": "pine",
		"sky": "1b2140", "ground": "2c4a46", "path": "5a5f7a", "leaf": "4b3a7a"},
	{"name": "Langit", "level": 30, "power": 5.0, "prop": "cloud",
		"sky": "7ec8f5", "ground": "f4f0ff", "path": "ffd76a", "leaf": "ffffff"},
]


# Ang Earth (World 1) ay may 33 kontinente. Hiram muna ang itsura ng 7 mundo, paulit-ulit.
const CONTINENTS := 33


static func continent_level(i: int) -> int:
	return maxi(i * 5, 1)  # 1, 5, 10, ... 160


# Ang lugar na lalaruin: kontinente kung Earth, kung hindi ay ang mundo mismo.
static func place(world: int, continent: int) -> Dictionary:
	if world != 0:
		return WORLDS[world]
	var area: Dictionary = THEMES[continent % THEMES.size()].duplicate()
	area.name = "Kontinente %d" % (continent + 1)
	area.level = continent_level(continent)
	area.power = 1.0 + continent * 0.4
	return area
