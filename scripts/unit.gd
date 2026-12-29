extends Node3D

const Models := preload("res://scripts/models.gd")

var hp := 1.0
var max_hp := 1.0
var atk := 1.0
var cooldown := 0.0
var exp_reward := 0
var angry := false
var model: Node3D
var bar := ProgressBar.new()


func setup(id: String, health: float, attack: float, look := {}) -> void:
	model = Models.make(id, look)
	add_child(model)
	max_hp = health
	hp = health
	atk = attack
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(90, 10)
	bar.position = Vector2(-200, -200)
	bar.max_value = health
	bar.value = health


func hurt(damage: float) -> void:
	hp = maxf(hp - damage, 0.0)
	bar.value = hp


func face(point: Vector3) -> void:
	var dir := point - position
	model.rotation.y = atan2(dir.x, dir.z)


func lunge(distance: float) -> void:
	var forward := Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
	var tween := model.create_tween()
	tween.tween_property(model, "position", forward * distance, 0.1)
	tween.tween_property(model, "position", Vector3.ZERO, 0.15)


func flinch() -> void:
	model.scale = Vector3(1.3, 0.7, 1.3)
	model.create_tween().tween_property(model, "scale", Vector3.ONE, 0.2)
