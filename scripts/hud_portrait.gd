# FILE: hud_portrait.gd
# PURPOSE: Buong katawan ng character sa tabi ng health bar.
# DEPENDS: models.gd
# VERSION: v1 | 2026-12-29 | bago
extends SubViewportContainer

const Models := preload("res://scripts/models.gd")

var stage := SubViewport.new()
var model: Node3D


func _init() -> void:
	custom_minimum_size = Vector2(100, 150)
	stretch = true
	mouse_filter = MOUSE_FILTER_IGNORE
	stage.own_world_3d = true
	stage.transparent_bg = true
	add_child(stage)


func _ready() -> void:
	var camera := Camera3D.new()
	camera.fov = 35
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.35, 3.45), Vector3(0, 0.88, 0))  # kasya pati aura
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)


# Tawagin din pagkatapos magpalit ng suot.
func show_hero(id: String, look: Dictionary) -> void:
	if model:
		model.free()
	model = Models.make(id, look)
	stage.add_child(model)
