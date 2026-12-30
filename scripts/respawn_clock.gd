# FILE: respawn_clock.gd
# PURPOSE: Orasan at count-down sa puwesto ng napatay: maliit sa mob, malaki sa boss.
# DEPENDS: hud_style.gd, assets/ui/icons/clock.svg
# VERSION: v1 | 2026-12-30
extends Node3D

const HudStyle := preload("res://scripts/hud_style.gd")

var label := Label3D.new()


func _init(at: Vector3, big: bool, color := Color.WHITE) -> void:
	position = Vector3(at.x, 0, at.z)
	var width := 2.2 if big else 0.7  # metro
	var face := Sprite3D.new()
	face.texture = HudStyle.icon("clock")
	face.pixel_size = width / face.texture.get_width()
	face.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	face.no_depth_test = true
	face.position.y = width * 0.5 + (0.6 if big else 0.4)
	add_child(face)
	label.font_size = 128 if big else 56
	label.outline_size = 32 if big else 16
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position.y = 0.3 if big else 0.2
	add_child(label)


func show_time(seconds: float) -> void:
	label.text = format(seconds)


# 7205 -> "2:00:05", 65 -> "1:05"
static func format(seconds: float) -> String:
	var left := maxi(ceili(seconds), 0)
	if left >= 3600:
		return "%d:%02d:%02d" % [left / 3600, left / 60 % 60, left % 60]
	return "%d:%02d" % [left / 60, left % 60]
