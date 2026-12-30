# FILE: battle_status.gd
# PURPOSE: Icon sa itaas ng hero: baligtad na espada habang may humahabol, kalasag pagka-de-aggro.
# DEPENDS: battle.gd, assets/ui/status/*.png
# VERSION: v1 | 2026-12-30
extends TextureRect

const IN_BATTLE := preload("res://assets/ui/status/in_battle.png")
const OUT_BATTLE := preload("res://assets/ui/status/out_battle.png")
const SIZE := Vector2(48, 48)
const OUT_TIME := 2.0  # segundo na nakikita ang icon pagkalaya

var battle: Node
var fighting := false
var left := 0.0


func _init() -> void:
	expand_mode = EXPAND_IGNORE_SIZE
	size = SIZE
	mouse_filter = MOUSE_FILTER_IGNORE
	visible = false


func _process(delta: float) -> void:
	var now: bool = battle.hero.hp > 0 and battle.mobs.any(func(mob): return mob.angry and mob.hp > 0)
	if now:
		texture = IN_BATTLE
	elif fighting:
		texture = OUT_BATTLE
		left = OUT_TIME
	left -= delta
	fighting = now
	var head: Vector3 = battle.hero.position + Vector3(0, 2.3, 0)
	visible = (now or left > 0) and not battle.camera.is_position_behind(head)
	position = battle.camera.unproject_position(head) - Vector2(SIZE.x / 2, SIZE.y + 6)
