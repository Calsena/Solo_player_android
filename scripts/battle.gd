extends Node3D

const HeroSelect := preload("res://scripts/hero_select.gd")
const Unit := preload("res://scripts/unit.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")
const Settings := preload("res://scripts/settings.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const Minimap := preload("res://scripts/minimap.gd")
const CAM := Vector3(0, 6.5, 9)
const Controls := preload("res://scripts/controls.gd")
const MobData := preload("res://scripts/mob_data.gd")
const WorldData := preload("res://scripts/world_data.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const WorldSelect := preload("res://scripts/world_select.gd")
const ItemData := preload("res://scripts/item_data.gd")
const Equipment := preload("res://scripts/equipment.gd")

# range = abot ng atake, splash = radius ng AoE
const STYLES := {
	"squire": {"stat": "STR", "range": 1.3, "splash": 0.0},
	"apprentice": {"stat": "INT", "range": 3.5, "splash": 1.8},
	"scout": {"stat": "DEX", "range": 4.5, "splash": 0.0},
	"acolyte": {"stat": "INT", "range": 3.0, "splash": 0.0},
	"thief": {"stat": "DEX", "range": 1.3, "splash": 0.0},
	"fighter": {"stat": "STR", "range": 1.3, "splash": 0.0},
	"summoner": {"stat": "INT", "range": 4.0, "splash": 0.0},
}

var save := ConfigFile.new()
var id := ""
var hero_name := ""
var level := 1
var world := 0
var continent := 0  # sa Earth lang
var equip := {}  # slot -> pangalan ng gamit
var bag := []
var xp := 0
var hero: Unit
var target: Unit
var mobs: Array[Unit] = []
var auto := true
var spawn_timer := 0.0
var down_timer := 0.0
var save_timer := 0.0
var clock := 0.0
var camera: Camera3D
var ui := CanvasLayer.new()
var controls := Controls.new()
var saved: Label
var portrait: HudPortrait
var sp := 100.0
var sp_bar: ProgressBar
var tapped: Unit
var move_to := Vector3.INF
var marker: MeshInstance3D
var spirit: Node3D  # tawag ng Summoner
var spirit_time := 0.0
var spirit_wait := 0.0
var title: Label
var hp_bar: ProgressBar
var xp_bar: ProgressBar


func _ready() -> void:
	save.load(HeroSelect.save_path())
	id = save.get_value("player", "hero", "squire")
	hero_name = save.get_value("player", "name", "Hero")
	level = save.get_value(id, "level", 1)
	xp = save.get_value(id, "xp", 0)
	world = clampi(save.get_value("player", "world", 0), 0, WorldData.WORLDS.size() - 1)
	continent = clampi(save.get_value("player", "continent", 0), 0, WorldData.CONTINENTS - 1)
	if not WorldData.is_open(world):  # tapos na ang event habang wala ang player
		world = 0
		save.set_value("player", "world", world)
	var place := WorldData.place(world, continent)
	equip = save.get_value(id, "equip", ItemData.STARTING[id]).duplicate()
	bag = save.get_value(id, "bag", []).duplicate(true)
	# Libreng aura sa bag ng bawat character, luma man o bago.
	if not equip.has("aura") and not bag.any(func(entry): return entry.slot == "aura"):
		bag.append({"slot": "aura", "name": ItemData.AURA})

	camera = Camera3D.new()
	camera.fov = 45
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 6.5, 10.5), Vector3(0, 0.3, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.7
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(place.sky)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.25
	add_child(env)
	var ground := PlaneMesh.new()
	ground.size = Vector2(64, 48)
	Unit.Models.part(self, ground, Color(place.ground), Vector3.ZERO)
	for size in [Vector3(44, 0.02, 2.5), Vector3(2.5, 0.03, 32)]:
		Unit.Models.part(self, Unit.Models.box(size), Color(place.path), Vector3.ZERO)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7  # pareho ang map tuwing bubuksan
	for i in 170:
		var spot := Vector3(rng.randf_range(-28, 28), 0, rng.randf_range(-22, 22))
		if absf(spot.x) < 23 and spot.z > -17 and spot.z < 17:
			var tint: Color = [Color("ffe066"), Color("ff9ecb"), Color.WHITE][i % 3]
			Unit.Models.part(self, Unit.Models.ball(0.09), tint, spot + Vector3(0, 0.08, 0))
		else:
			_prop(place.prop, Color(place.leaf), spot)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.42
	marker = Unit.Models.part(self, ring, Color("ffd84a"), Vector3.ZERO)
	marker.visible = false
	add_child(ui)

	hero = Unit.new()
	hero.setup(id, 1, 1, _look())
	hero.position = Vector3(-4, 0, 0)
	_add_unit(hero)
	_tag(hero, hero_name, Color("8fe0ff"))
	_apply_stats()

	_build_ui()
	for i in 8:
		_spawn()


const AUTO_ON := Color("2f8a4a")
const AUTO_OFF := Color("5a6072")


func _build_ui() -> void:
	# Walang kahon: buong katawan sa kaliwa, pangalan at bar sa tabi.
	var row := HBoxContainer.new()
	row.position = Vector2(12, 8)
	row.theme = HudStyle.theme()
	# Pindutin ang character frame: bubukas ang Items.
	row.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_open_items())
	row.add_theme_constant_override("separation", 6)
	ui.add_child(row)
	portrait = HudPortrait.new()
	row.add_child(portrait)
	portrait.show_hero(id, _look())
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 250
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	row.add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 22)
	_outline(title)
	box.add_child(title)
	hp_bar = _bar(box, Color("c0504d"), 18)
	sp_bar = _bar(box, Color("4f81bd"), 18)
	xp_bar = _bar(box, Color("e0b341"), 6)
	_bar_text(hp_bar, func(): return "%d / %d" % [ceili(hp_bar.value), int(hp_bar.max_value)])
	_bar_text(sp_bar, func(): return "%d / %d" % [int(sp_bar.value), int(sp_bar.max_value)])
	var xp_text := Label.new()
	xp_text.add_theme_font_size_override("font_size", 13)
	_outline(xp_text)
	box.add_child(xp_text)
	var show_xp := func(): xp_text.text = "XP %d%%" % int(xp_bar.ratio * 100)
	xp_bar.changed.connect(show_xp)
	xp_bar.value_changed.connect(func(_value): show_xp.call())
	saved = Label.new()
	saved.add_theme_font_size_override("font_size", 12)
	_outline(saved)
	box.add_child(saved)

	var toggle := _button(ui, "Auto: ON", Vector2.ZERO)
	_pin(toggle, 372)
	HudStyle.button(toggle, "auto", AUTO_ON)
	toggle.pressed.connect(func():
		auto = not auto
		toggle.text = "Auto: ON" if auto else "Auto: OFF"
		HudStyle.paint(toggle, AUTO_ON if auto else AUTO_OFF))
	var leave := _button(ui, "Leave", Vector2.ZERO)
	_pin(leave, 520)
	HudStyle.button(leave, "leave", Color("a8473f"))
	leave.pressed.connect(func():
		_store()
		get_tree().change_scene_to_file("res://scenes/slot_select.tscn"))
	var settings := _button(ui, "Settings", Vector2.ZERO)
	_pin(settings, 224)
	HudStyle.button(settings, "settings", Color("5a6072"))
	settings.pressed.connect(func():
		var screen := Settings.new()
		screen.battle = self
		ui.add_child(screen))
	var minimap := Minimap.new()
	minimap.battle = self
	ui.add_child(minimap)
	# Pindutin ang mapa: pagpili ng mundo.
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_world_menu())
	_pin(minimap, 24)
	ui.add_child(controls)
	_refresh()


# Nakadikit sa kanang itaas; "right" = layo ng kanang gilid ng control.
func _pin(control: Control, right: float) -> void:
	var box_size := control.size if control is Minimap else Vector2(136, 96)
	control.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	control.offset_left = -right - box_size.x
	control.offset_right = -right
	control.offset_top = 16
	control.offset_bottom = 16 + box_size.y


# Palamuti sa gilid ng map, depende sa mundo.
func _prop(kind: String, color: Color, spot: Vector3) -> void:
	var models := Unit.Models
	if kind == "cactus":
		models.part(self, models.tube(0.2, 0.22, 1.8), color, spot + Vector3(0, 0.9, 0))
		for x in [-0.4, 0.4]:
			models.part(self, models.tube(0.12, 0.12, 0.6), color, spot + Vector3(x, 1.2 + x * 0.4, 0))
	elif kind == "dead":
		models.part(self, models.tube(0.08, 0.22, 2.0), color, spot + Vector3(0, 1.0, 0))
		models.part(self, models.tube(0.04, 0.08, 0.9), color, spot + Vector3(0.3, 1.5, 0), Vector3(0, 0, -50))
	elif kind == "rock":
		models.part(self, models.ball(0.8, 1.1), color, spot + Vector3(0, 0.3, 0))
	elif kind == "cloud":
		for x in [-0.6, 0.0, 0.6]:
			models.part(self, models.ball(0.6 if x == 0.0 else 0.4), color, spot + Vector3(x, 0.5, 0))
	else:
		models.part(self, models.tube(0.15, 0.2, 1.0), Color("7a4a21"), spot + Vector3(0, 0.5, 0))
		models.part(self, models.tube(0.0, 0.9, 1.8), color, spot + Vector3(0, 1.8, 0))


func _open_items() -> void:
	var screen := Equipment.new()
	screen.battle = self
	ui.add_child(screen)


# Screen ng 7 mundo.
func _world_menu() -> void:
	_open_screen(WorldSelect.new())


# Mapa ng Earth.
func _continent_menu() -> void:
	_open_screen(WorldMap.new())


# Sariling layer para nasa ibabaw ng HUD at HP bar ng mobs.
func _open_screen(screen: Control) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	screen.battle = self
	screen.tree_exited.connect(layer.queue_free)
	layer.add_child(screen)


func _travel(to_world: int, to_continent: int) -> void:
	save.set_value("player", "world", to_world)
	save.set_value("player", "continent", to_continent)
	_store()
	get_tree().reload_current_scene()


func _look() -> Dictionary:
	var look: Dictionary = save.get_value("player", "look", {}).duplicate()
	look.equip = equip
	return look


# Palitan ang model pagkatapos magsuot o maghubad, tapos i-save.
func refresh_gear() -> void:
	var angle := hero.model.rotation.y
	hero.model.free()
	hero.model = Unit.Models.make(id, _look())
	hero.model.rotation.y = angle
	hero.add_child(hero.model)
	hero.anim = hero.model.get_meta("anim", null)
	hero.last = Vector3.INF
	portrait.show_hero(id, _look())
	_store()


func _bar(parent: Control, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE  # para umabot sa frame ang pindot
	bar.custom_minimum_size.y = height
	for part in [["background", Color(0, 0, 0, 0.5)], ["fill", color]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(int(height / 2))
		bar.add_theme_stylebox_override(part[0], style)
	parent.add_child(bar)
	return bar


# Numero sa gitna ng bar; kusang nagbabago kasama ng bar.
func _bar_text(bar: ProgressBar, text: Callable) -> void:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	_outline(label)
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var update := func(): label.text = text.call()
	bar.changed.connect(update)
	bar.value_changed.connect(func(_value): update.call())


func _outline(label: Label) -> void:
	label.add_theme_constant_override("outline_size", 5)  # mabasa kahit walang kahon
	label.add_theme_color_override("font_outline_color", Color.BLACK)


func _button(parent: Node, text: String, pos: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(224, 84)
	button.add_theme_font_size_override("font_size", 30)
	parent.add_child(button)
	return button


func _need_xp() -> int:
	return 40 + (level - 1) * 30


func _apply_stats() -> void:
	var stats: Dictionary = HeroData.HEROES[id].stats
	hero.max_hp = 80 + stats.VIT * 12 + level * 15
	hero.hp = hero.max_hp
	hero.atk = 6 + stats[STYLES[id].stat] * 1.5 + level * 2
	hero.bar.max_value = hero.max_hp
	hero.bar.value = hero.hp


func _refresh() -> void:
	title.text = "%s   Lv %d %s" % [hero_name, level, HeroData.HEROES[id].name]
	hp_bar.max_value = hero.max_hp
	hp_bar.value = hero.hp
	xp_bar.max_value = _need_xp()
	xp_bar.value = xp


func _spawn() -> void:
	# Mas malakas na mob ang lumalabas habang tumataas ang level.
	var data: Dictionary = MobData.MOBS[randi() % clampi(1 + int(level / 3.0), 1, MobData.MOBS.size())]
	var mob := Unit.new()
	var power: float = WorldData.place(world, continent).power
	mob.setup(data.name, data.hp * power, data.atk * power)
	mob.exp_reward = roundi(data.exp * power)
	for attempt in 10:
		mob.position = Vector3(randf_range(-20, 20), 0, randf_range(-14, 14))
		var gap := mob.position.distance_to(hero.position)
		if gap > 4 and gap < 14:
			break
	_add_unit(mob)
	mob.face(hero.position)
	_tag(mob, data.name, Color("ffd0c8"))
	mobs.append(mob)


func _add_unit(unit: Unit) -> void:
	add_child(unit)
	ui.add_child(unit.bar)
	ui.move_child(unit.bar, 0)  # nasa likod ng mga button ang HP bar


func _tag(unit: Unit, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 48
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = -0.15
	label.no_depth_test = true
	unit.add_child(label)


# Tap sa mob = atakihin. Tap sa lupa = lakad papunta doon.
func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton and event.pressed) or controls.covers(event.position):
		return
	for mob in mobs:
		if event.position.distance_to(camera.unproject_position(mob.position + Vector3(0, 0.5, 0))) < 60:
			target = mob
			tapped = mob
			move_to = Vector3.INF
			return
	var point: Variant = Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(event.position), camera.project_ray_normal(event.position))
	if point != null:
		move_to = point.clamp(Vector3(-22, 0, -16), Vector3(22, 0, 16))
		target = null


# Auto save din kapag na-minimize, sinara, o pinindot ang back ng phone.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_EXIT_TREE]:
		if id:
			_store()


func _process(delta: float) -> void:
	camera.position = camera.position.lerp(hero.position + CAM, minf(delta * 6.0, 1.0))
	marker.visible = move_to != Vector3.INF
	if marker.visible:
		marker.position = move_to + Vector3(0, 0.1, 0)
	sp = minf(sp + delta * 4.0, 100.0)
	sp_bar.value = sp
	for unit in mobs + [hero]:
		unit.bar.position = camera.unproject_position(unit.position + Vector3(0, 2.3, 0)) - Vector2(45, 0)
	save_timer += delta
	if save_timer > 10.0:
		_store()
		if not WorldData.is_open(world):  # natapos ang event habang naglalaro
			_travel(0, continent)
			return
	if down_timer > 0:
		down_timer -= delta
		if down_timer <= 0:
			_apply_stats()
			hero.revive()
			hero.position = Vector3(-4, 0, 0)
			_refresh()
		return

	spawn_timer += delta
	if mobs.size() < 8 and spawn_timer > 2.0:
		spawn_timer = 0.0
		_spawn()

	_hero_turn(delta)
	_spirit_turn(delta)
	for mob in mobs:
		if not mob.angry:
			continue
		mob.face(hero.position)
		if mob.position.distance_to(hero.position) > 1.1:
			mob.position = mob.position.move_toward(hero.position, 1.2 * delta)
			continue
		mob.cooldown -= delta
		if mob.cooldown <= 0:
			mob.cooldown = 1.5
			hero.hurt(mob.atk)
			mob.lunge(0.5)
			hero.flinch()
			_popup(hero.position, str(int(mob.atk)), Color("ff6b5e"))
			_refresh()
			if hero.hp <= 0:
				_fall()
				return


func _hero_turn(delta: float) -> void:
	hero.cooldown -= delta
	if controls.skill_pressed:
		controls.skill_pressed = false
		if controls.skill_wait <= 0 and sp >= 30:
			_skill()
	var stick := controls.direction
	if stick != Vector2.ZERO:
		var step := Vector3(stick.x, 0, stick.y)
		move_to = Vector3.INF
		hero.face(hero.position + step)
		_walk(hero.position + step, delta * stick.length())
		if not controls.attacking:
			return
	elif move_to != Vector3.INF and not controls.attacking:
		hero.face(move_to)
		_walk(move_to, delta)
		if hero.position.distance_to(move_to) < 0.1:
			move_to = Vector3.INF
		return
	if not is_instance_valid(target) or target.hp <= 0:
		target = null
		if auto or controls.attacking:
			for mob in mobs:
				if not target or hero.position.distance_to(mob.position) < hero.position.distance_to(target.position):
					target = mob
	if not target or not (auto or controls.attacking or is_same(target, tapped)):
		return
	var style: Dictionary = STYLES[id]
	if hero.position.distance_to(target.position) > style.range:
		if stick == Vector2.ZERO:
			hero.face(target.position)
			_walk(target.position, delta)
		return
	if hero.cooldown > 0:
		return
	hero.cooldown = 1.3 - HeroData.HEROES[id].stats.AGI * 0.07
	hero.face(target.position)
	if style.range < 2.0:  # melee
		hero.lunge(0.7)
		_strike(target.position, target)
		return
	hero.lunge(-0.2)
	var shot := Node3D.new()
	add_child(shot)
	shot.position = hero.position + Vector3(0, 1.0, 0)
	if id == "apprentice":
		Unit.Models.part(shot, Unit.Models.ball(0.22), Color("ff8a2a"), Vector3.ZERO)
	elif id == "acolyte":
		Unit.Models.part(shot, Unit.Models.ball(0.18), Color("fff1a8"), Vector3.ZERO)
	elif id == "summoner":
		Unit.Models.part(shot, Unit.Models.ball(0.18), Color("b58cff"), Vector3.ZERO)
	else:
		Unit.Models.part(shot, Unit.Models.box(Vector3(0.07, 0.07, 0.7)), Color("fff1c4"), Vector3.ZERO)
		shot.look_at(target.position + Vector3(0, 0.5, 0))
	var tween := shot.create_tween()
	tween.tween_property(shot, "position", target.position + Vector3(0, 0.5, 0), 0.25)
	tween.tween_callback(_strike.bind(target.position, target))
	tween.tween_callback(shot.queue_free)


func _walk(to: Vector3, delta: float) -> void:
	hero.position = hero.position.move_toward(to, 3.0 * delta)
	hero.position.x = clampf(hero.position.x, -22.0, 22.0)
	hero.position.z = clampf(hero.position.z, -16.0, 16.0)
	clock += delta
	if not hero.anim:
		hero.model.position.y = absf(sin(clock * 12.0)) * 0.15  # hakbang


# Malakas na atake sa lahat ng mob sa paligid; 6 seconds ang cooldown.
func _skill() -> void:
	var radius := 2.5 if STYLES[id].range < 2.0 else 5.0
	controls.skill_wait = 6.0
	sp -= 30
	hero.cast()
	if id == "acolyte":  # heal sa halip na atake
		var heal := minf(hero.max_hp * 0.4, hero.max_hp - hero.hp)
		hero.hurt(-heal)
		hero.hp = minf(hero.hp, hero.max_hp)
		_popup(hero.position, "+%d" % int(heal), Color("7dff8a"))
		_refresh()
		return
	if id == "summoner":
		_summon()
		return
	_blast(hero.position, radius)
	for mob in mobs.duplicate():
		if hero.position.distance_to(mob.position) < radius:
			_hit(mob, 2.5)


# Espiritu na sumusunod at umaatake nang 10 segundo.
func _summon() -> void:
	if not spirit:
		spirit = Node3D.new()
		Unit.Models.part(spirit, Unit.Models.ball(0.3), Color("b58cff"), Vector3.ZERO)
		Unit.Models.eyes(spirit, 0.05, 0.27)
		add_child(spirit)
		spirit.position = hero.position + Vector3(1, 1, 0)
	spirit_time = 10.0


func _spirit_turn(delta: float) -> void:
	if not spirit:
		return
	spirit_time -= delta
	if spirit_time <= 0:
		spirit.queue_free()
		spirit = null
		return
	var goal := hero.position + Vector3(1, 1, 0)
	var prey: Unit
	for mob in mobs:
		if hero.position.distance_to(mob.position) < 6.0 and (not prey or spirit.position.distance_to(mob.position) < spirit.position.distance_to(prey.position)):
			prey = mob
	if prey:
		goal = prey.position + Vector3(0, 0.8, 0)
		spirit.rotation.y = atan2(goal.x - spirit.position.x, goal.z - spirit.position.z)
	spirit.position = spirit.position.move_toward(goal, 6.0 * delta)
	spirit_wait -= delta
	if prey and spirit_wait <= 0 and spirit.position.distance_to(goal) < 0.8:
		spirit_wait = 1.0
		_hit(prey, 0.6)


func _blast(center: Vector3, radius: float) -> void:
	var blast := Unit.Models.part(self, Unit.Models.ball(radius, 0.4), Color("ffb13b"), center + Vector3(0, 0.2, 0))
	blast.scale = Vector3(0.1, 1, 0.1)
	var tween := blast.create_tween()
	tween.tween_property(blast, "scale", Vector3.ONE, 0.2)
	tween.tween_callback(blast.queue_free)


func _strike(center: Vector3, aimed: Variant) -> void:
	var radius: float = STYLES[id].splash
	if radius > 0:
		_blast(center, radius)
	for mob in mobs.duplicate():
		if is_same(mob, aimed) or center.distance_to(mob.position) < radius:
			_hit(mob)


func _popup(at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 96
	label.outline_size = 24
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = at + Vector3(randf_range(-0.3, 0.3), 1.6, 0)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 1.2, 0.7)
	tween.tween_callback(label.queue_free)


func _hit(mob: Unit, power := 1.0) -> void:
	mob.angry = true
	mob.hurt(hero.atk * power)
	mob.flinch()
	_popup(mob.position, str(int(hero.atk * power)), Color.WHITE)
	if mob.hp > 0:
		return
	mobs.erase(mob)
	mob.bar.queue_free()
	var tween := mob.create_tween()
	tween.tween_property(mob, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_callback(mob.queue_free)
	xp += mob.exp_reward
	while xp >= _need_xp():
		xp -= _need_xp()
		level += 1
		_apply_stats()
		_popup(hero.position + Vector3(0, 0.5, 0), "LEVEL UP!", Color("ffd84a"))
	_store()
	_refresh()


func _fall() -> void:
	down_timer = 3.0
	hero.fall()
	move_to = Vector3.INF
	target = null
	for mob in mobs:
		mob.angry = false


func _store() -> void:
	save.set_value(id, "level", level)
	save.set_value(id, "xp", xp)
	save.set_value(id, "equip", equip)
	save.set_value(id, "bag", bag)
	save_timer = 0.0
	if save.save(HeroSelect.save_path()) == OK and saved:
		saved.text = "Auto-saved " + Time.get_time_string_from_system()
