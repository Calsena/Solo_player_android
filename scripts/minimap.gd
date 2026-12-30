extends Control

var battle: Node
var wait := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(184, 184)


func _process(delta: float) -> void:
	wait -= delta
	if wait > 0:
		return
	wait = 0.1  # 10 beses kada segundo ay sapat na (iwas lag)
	queue_redraw()


# Bilog lang ang napipindot, hindi ang mga kanto.
func _has_point(point: Vector2) -> bool:
	return point.distance_to(size / 2) <= size.x / 2


# Kasya ang buong mapa (pati mga kanto) sa loob ng bilog.
func _dot(at: Vector3, color: Color, radius: float) -> void:
	# Sa malaking mapa, paligid lang ng hero (View Radius) ang ipinapakita.
	var big: bool = battle.half.length() > 100.0
	var offset: Vector3 = at - (battle.hero.position if big else Vector3.ZERO)
	var reach: float = battle.view_radius if big else battle.half.length()
	draw_circle(size / 2 + (Vector2(offset.x, offset.z) / reach).limit_length(1.0) * (size.x / 2 - 6), radius, color)


func _draw() -> void:
	draw_circle(size / 2, size.x / 2, Color(0, 0, 0, 0.45))
	draw_arc(size / 2, size.x / 2 - 2, 0, TAU, 64, Color("d9c08a"), 4, true)
	for mob in battle.mobs:
		if mob.has_meta("tier"):
			_dot(mob.position, Color("ffd84a"), 8)
		else:
			_dot(mob.position, Color("ff6b5e"), 4)
	_dot(battle.hero.position, Color.WHITE, 6)
