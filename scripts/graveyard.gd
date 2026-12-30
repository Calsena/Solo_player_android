# FILE: graveyard.gd
# PURPOSE: Graveyard ng bawat kontinente: random pero fixed na puwesto, model, at cinematic ng muling pagbangon.
# DEPENDS: battle.gd, assets/graveyards/*.glb
extends Node

const HudStyle := preload("res://scripts/hud_style.gd")
const MobData := preload("res://scripts/mob_data.gd")

const MODELS := ["earth", "desert", "snow", "swamp", "volcano", "night_forest", "sky"]  # kapareho ng THEMES
# Taas ng damuhan ng bawat model (bahagi ng kabuuang taas); ang lupa sa ilalim nito ay nakabaon.
const SURFACE := [0.25, 0.355, 0.325, 0.185, 0.195, 0.195, 0.215]
const WIDTH := 10.0  # lapad ng graveyard sa metro
const CLEAR := 9.0  # walang puno o halaman sa loob nito
const SAFE := 15.0  # radius na walang mob (metro mula sa gitna)
const LENGTH := 30.0  # segundo ng cinematic
const RISE_AT := 17.0  # simula ng pagbangon

var battle: Node
var camera := Camera3D.new()
var layer := CanvasLayer.new()
var shade := ColorRect.new()
var time := 0.0
var rising := false
var done := false


# Isang beses lang pipiliin kada kontinente, tapos naka-save na. Sa gitnang area para hindi sa malalakas na mob.
static func spot(game: Node, continent := -1) -> Vector3:
	if continent < 0:
		continent = game.continent
	var key := str(continent)
	if game.save.has_section_key("graveyard", key):
		return game.save.get_value("graveyard", key)
	var reach: Vector2 = game.BIG_HALF * MobData.CORE * 0.9
	var castle: Rect2 = game._castle_of(continent)
	var at := Vector3.ZERO
	for attempt in 100:
		at = Vector3(randf_range(-reach.x, reach.x), 0, randf_range(-reach.y, reach.y))
		# Hindi sa daan at hindi sa kastilyo.
		var on_road := absf(at.x) < CLEAR or absf(at.z) < CLEAR
		if not on_road and not castle.grow(CLEAR).has_point(Vector2(at.x, at.z)):
			break
	game.save.set_value("graveyard", key, at)
	return at


# Nasa loob ba ng safe zone? Laging false sa mundong walang graveyard.
static func inside(game: Node, at: Vector3) -> bool:
	return game.grave != Vector3.INF and at.distance_to(game.grave) < SAFE


# Inilalabas sa gilid ng safe zone ang puntong nasa loob nito.
static func push_out(game: Node, at: Vector3) -> Vector3:
	if not inside(game, at):
		return at
	var way: Vector3 = at - game.grave
	way.y = 0.0
	if way.length() < 0.01:
		way = Vector3.BACK
	return game.grave + way.normalized() * (SAFE + 0.1)


static func build(game: Node, at: Vector3) -> void:
	var kind: int = game.continent % MODELS.size()
	var path := "res://assets/graveyards/%s.glb" % MODELS[kind]
	if not ResourceLoader.exists(path):
		return
	var model: Node3D = load(path).instantiate()
	var box := AABB()
	var first := true
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var place := Transform3D.IDENTITY
		var node: Node = mesh
		while node != model:
			place = node.transform * place
			node = node.get_parent()
		var part: AABB = place * mesh.get_aabb()
		box = part if first else box.merge(part)
		first = false
	var size := WIDTH / maxf(maxf(box.size.x, box.size.z), 0.01)
	var center := box.get_center()
	model.scale = Vector3.ONE * size
	model.position = at - Vector3(center.x, box.position.y + box.size.y * SURFACE[kind], center.z) * size + Vector3(0, 0.02, 0)
	game.add_child(model)


func _ready() -> void:
	get_tree().quit_on_go_back = false  # ang Back ng phone ay Skip muna
	battle.ui.visible = false
	_show_mobs(false)
	battle.pan = Vector3.ZERO
	battle.hero.position = battle._bounded(battle.grave + Vector3(0, 0, WIDTH / 2 + 1.5))
	battle.hero.model.rotation.y = 0.0  # nakaharap sa timog
	battle.hero.fall()
	battle.camera.position = battle._camera_goal()
	camera.fov = 45
	battle.add_child(camera)
	camera.make_current()
	_move(0.0)

	layer.layer = 30
	add_child(layer)
	var screen := Control.new()  # sinasalo ang lahat ng pindot
	layer.add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.add_child(shade)
	shade.color = Color.BLACK
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in [Control.PRESET_TOP_WIDE, Control.PRESET_BOTTOM_WIDE]:
		var bar := ColorRect.new()  # itim na guhit na parang pelikula
		bar.color = Color.BLACK
		screen.add_child(bar)
		bar.set_anchors_preset(edge)
		if edge == Control.PRESET_TOP_WIDE:
			bar.offset_bottom = 70
		else:
			bar.offset_top = -70
	var skip := Button.new()
	skip.text = "SKIP"
	skip.focus_mode = Control.FOCUS_NONE
	skip.add_theme_font_size_override("font_size", 28)
	HudStyle.paint(skip, Color("5a6072"))
	screen.add_child(skip)
	skip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	skip.offset_left = -190
	skip.offset_right = -30
	skip.offset_top = 8
	skip.offset_bottom = 62
	skip.pressed.connect(finish)


func _process(delta: float) -> void:
	if done:
		return
	time += delta
	if time >= LENGTH:
		finish()
		return
	shade.color.a = clampf(1.0 - time / 1.5, 0.0, 1.0)  # fade in
	if time >= RISE_AT and not rising:
		_rise()
	_move(time)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		finish()


# Baligtad na animation ng pagbagsak, kaya parang bumabangon.
func _rise() -> void:
	rising = true
	var hero: Node3D = battle.hero
	if hero.anim:
		var clip := "Fall_Dead_from_Abdominal_Injury"
		hero.anim.play(clip, -1, -hero.anim.get_animation(clip).length / 6.0, true)  # tayo sa loob ng 6 s
	else:
		hero.model.create_tween().tween_property(hero.model, "rotation:x", 0.0, 3.0)


func _show_mobs(on: bool) -> void:
	for mob in battle.mobs:
		mob.visible = on


func _look(from: Vector3, to: Vector3) -> void:
	camera.look_at_from_position(from, to)


# Mga kuha: taas, paikot, POV, pagbangon, at balik sa laro.
func _move(t: float) -> void:
	var grave: Vector3 = battle.grave
	var hero: Vector3 = battle.hero.position
	battle.hero.model.visible = t < 12.0 or t >= RISE_AT  # POV: sariling mata ng hero
	if t < 6.0:  # pababa mula sa taas
		var k := smoothstep(0.0, 1.0, t / 6.0)
		_look(grave + Vector3(0, 28, 32).lerp(Vector3(10, 9, 16), k), grave + Vector3(0, 1, 0))
	elif t < 12.0:  # mabagal na ikot sa nakahigang hero
		var angle := lerpf(-0.9, 0.9, (t - 6.0) / 6.0)
		_look(hero + Vector3(sin(angle) * 4.5, 2.2, cos(angle) * 4.5), hero + Vector3(0, 0.4, 0))
	elif t < RISE_AT:  # POV: tingin sa langit, tapos sa graveyard
		var k := smoothstep(0.0, 1.0, (t - 13.0) / 3.5)
		var eye := hero + Vector3(0, lerpf(0.35, 1.1, k), 0)
		_look(eye, eye + Vector3(0, 6, -1).lerp(Vector3(0, 0.3, -6), k))
	elif t < 24.0:  # harap ng hero habang bumabangon
		var k := (t - RISE_AT) / 7.0
		_look(hero + Vector3(1.5, 0.9, 4.0).lerp(Vector3(0, 1.8, 3.2), k), hero + Vector3(0, 0.9, 0))
	else:  # balik sa karaniwang camera ng laro
		var start := Transform3D(Basis.IDENTITY, hero + Vector3(0, 1.8, 3.2)).looking_at(hero + Vector3(0, 0.9, 0))
		camera.global_transform = start.interpolate_with(battle.camera.global_transform, smoothstep(0.0, 1.0, (t - 24.0) / 6.0))


func finish() -> void:
	if done:
		return
	done = true
	battle.hero.model.visible = true
	battle._apply_stats()
	battle.hero.revive()
	battle._refresh()
	battle.controls.direction = Vector2.ZERO
	battle.ui.visible = true
	_show_mobs(true)
	battle.camera.make_current()
	camera.queue_free()
	battle.cinema = null
	get_tree().set_deferred("quit_on_go_back", true)
	queue_free()
