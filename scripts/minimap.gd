extends Control

const HALF := Vector2(22, 16)  # kalahati ng laki ng map

var battle: Node


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	size = Vector2(200, 146)


func _process(_delta: float) -> void:
	queue_redraw()


func _dot(at: Vector3, color: Color, radius: float) -> void:
	draw_circle((Vector2(at.x, at.z) / HALF + Vector2.ONE) / 2 * size, radius, color)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	for mob in battle.mobs:
		_dot(mob.position, Color("ff6b5e"), 4)
	_dot(battle.hero.position, Color.WHITE, 6)
