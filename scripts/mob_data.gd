const MOBS := [
	{"name": "Slime", "sprite": preload("res://assets/mobs/slime.svg"), "hp": 40, "atk": 4, "exp": 12},
	{"name": "Mushroom", "sprite": preload("res://assets/mobs/shroom.svg"), "hp": 70, "atk": 7, "exp": 22},
	{"name": "Wolf", "sprite": preload("res://assets/mobs/wolf.svg"), "hp": 120, "atk": 11, "exp": 40},
]


# Mga area sa kontinente ng Earth: gitna = MOBS[0], kanluran = MOBS[1], silangan = MOBS[2].
const CORE := 0.3  # bahagi ng lapad at haba na sakop ng gitna


# at = posisyon hinati sa kalahati ng mapa (-1 hanggang 1).
static func area_of(at: Vector2) -> int:
	if absf(at.x) < CORE and absf(at.y) < CORE:
		return 0
	return 1 if at.x < 0 else 2

