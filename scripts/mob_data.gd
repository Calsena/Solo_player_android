const Slime := preload("res://scripts/mobs/slime.gd")
const Mushroom := preload("res://scripts/mobs/mushroom.gd")
const Wolf := preload("res://scripts/mobs/wolf.gd")

# Iisang ayos ang dalawa. Nasa sariling script ng mob ang stats.
const SCRIPTS := [Slime, Mushroom, Wolf]
const MOBS := [Slime.DATA, Mushroom.DATA, Wolf.DATA]


# Mga area sa kontinente ng Earth: gitna = MOBS[0], kanluran = MOBS[1], silangan = MOBS[2].
const CORE := 0.3  # bahagi ng lapad at haba na sakop ng gitna


# at = posisyon hinati sa kalahati ng mapa (-1 hanggang 1).
static func area_of(at: Vector2) -> int:
	if absf(at.x) < CORE and absf(at.y) < CORE:
		return 0
	return 1 if at.x < 0 else 2


# May sariling zone ang bawat mob: tatlo kada area (0-2 gitna, 3-5 kanluran, 6-8 silangan).
# Gitna: hati pahaba (gitna, kanluran, silangan). Gilid: hati pahiga (gitna, hilaga, timog).
static func zone_of(at: Vector2) -> int:
	var area := area_of(at)
	var along := at.x / CORE if area == 0 else at.y
	if absf(along) < 1.0 / 3:
		return area * 3
	return area * 3 + (1 if along < 0 else 2)
