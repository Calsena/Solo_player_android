# FILE: intro.gd
# PURPOSE: Production logo video pagbukas ng app (CMPC), tapos slot select.
# DEPENDS: scenes/slot_select.tscn, assets/ui/intro/cmpc_intro.ogv
# VERSION: v3 | 2026-12-30 | video lang

extends Control

const NEXT_SCENE := "res://scenes/slot_select.tscn"
const VIDEO_PATH := "res://assets/ui/intro/cmpc_intro.ogv"

var done := false


func _ready() -> void:
	var black := ColorRect.new()
	black.color = Color.BLACK
	black.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(black)
	black.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if not ResourceLoader.exists(VIDEO_PATH):
		_finish()
		return
	# 16:9 ang video: itim ang gilid sa mas mahabang screen, hindi binabanat.
	var frame := AspectRatioContainer.new()
	frame.ratio = 16.0 / 9.0
	frame.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(frame)
	frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var player := VideoStreamPlayer.new()
	player.stream = load(VIDEO_PATH)
	player.expand = true
	player.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(player)
	player.finished.connect(_finish)
	player.play()


# Tap o key: laktaw. Ang touch ay dumarating din bilang mouse click.
func _input(event: InputEvent) -> void:
	if (event is InputEventMouseButton or event is InputEventKey) and event.is_pressed() and not event.is_echo():
		_finish()


func _finish() -> void:
	if done:
		return
	done = true
	get_tree().change_scene_to_file.call_deferred(NEXT_SCENE)
