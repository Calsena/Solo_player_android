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

