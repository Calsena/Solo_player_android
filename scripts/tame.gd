# FILE: tame.gd
# PURPOSE: Alok na i-tame pagkapatay ng mob, at summoning ritual (libro, pedestal, zoom, subtitle).
# DEPENDS: battle.gd, pet.gd, models.gd, hud_style.gd, summon_anim.gd
# VERSION: v7 | 2026-12-30 | Tame button inilipat sa Pet Skills; summon_book.glb, summoning animation at maliit na libro, glow ng pedestal, kopya ng stats, mas malaking pedestal, camera zoom, English subtitle
extends Node

const Models := preload("res://scripts/models.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const SummonAnim := preload("res://scripts/summon_anim.gd")
const BOOK_SIZE := 0.7  # maliit na libro
const BOOK_PATH := "res://assets/ritual/summon_book.glb"
const BOOK_WIDTH := 0.55  # bago paliitin ng BOOK_SIZE
const Mob := preload("res://scripts/mobs/mob.gd")
const WorldData := preload("res://scripts/world_data.gd")
const GLOW_OK := Color("5fe8ff")
const GLOW_FAIL := Color("ff5a4a")
const CHANCE := 0.3  # 30% tagumpay, 70% palya
const OFFER_TIME := 8.0  # segundo na bukas ang Tamer button
const REACH := 8.0  # lampas dito, nawawala ang alok
const PEDESTAL_PATH := "res://assets/ritual/ritual_pedestal.glb"
const PEDESTAL_WIDTH := 2.2
const PEDESTAL_FLOOR := 0.3  # taas ng gitnang patungan kumpara sa buong model (mga poste sa gilid)
# [salitang hindi kilala, subtitle]
const LINES := [
	["Ahn'vel toruun... sha mireh.", "(Departed spirit, hear me.)"],
	["Ko'raza ilun, vey thasumi!", "(By the water of life, return!)"],
	["Nyx orra... benthal KAI!", "(Come with me... NOW!)"],
]

var battle: Node
var offered := false  # may puwedeng i-tame; pinipindot sa Tamer button ng controls.gd
var subtitle := Label.new()
var found := {}  # DATA ng mob na puwedeng i-tame
var spot := Vector3.ZERO
var left := 0.0
var busy := false
var held: Node3D  # libro na sumusunod sa kaliwang kamay
var bones: Skeleton3D


func _ready() -> void:
	subtitle.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_place(subtitle, 800, 200, 90)
	subtitle.theme = HudStyle.theme()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_constant_override("outline_size", 8)
	subtitle.add_theme_color_override("font_outline_color", Color.BLACK)
	battle.ui.add_child(subtitle)


func _place(node: Control, width: float, up: float, height: float) -> void:
	node.offset_left = -width / 2
	node.offset_right = width / 2
	node.offset_top = -up
	node.offset_bottom = -up + height


# Mas maraming skill, mas mahirap i-tame.
func chance() -> float:
	var count := Mob.MobSkills.count(found.get("skills", {}))
	return (CHANCE + battle.bonus("tamer")) * (1.0 - Mob.MobSkills.TAME_PENALTY * count)


# Tinatawag ng battle pagkamatay ng mob.
func offer(mob: Node) -> void:
	if busy or battle.hero.position.distance_to(mob.position) > REACH:  # pinatay ng pet sa malayo
		return
	# Buong kopya ng napatay: stats at level.
	var strength: float = mob.data.mult * WorldData.place(battle.world, battle.continent).power
	found = mob.data.duplicate()
	found.merge(mob.get_meta("base"), true)
	found.merge({"level": mob.get_meta("level"), "magic": Mob.is_magic(mob.data), "guard": 0.0 if mob.data.has("pdef") else 0.8 * strength, "skills": mob.skills.duplicate(true)}, true)
	spot = Vector3(mob.position.x, 0, mob.position.z)
	left = OFFER_TIME
	offered = true


func _process(delta: float) -> void:
	if held:
		var ahead: Vector3 = battle.hero.model.global_basis.z.normalized()
		held.global_position = SummonAnim.left_hand(bones) + ahead * 0.08 + Vector3(0, 0.04, 0)
	if busy or not offered:
		return
	left -= delta
	if left <= 0 or battle.hero.hp <= 0 or battle.hero.position.distance_to(spot) > REACH:
		offered = false


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _ritual() -> void:
	if not offered or battle.cinema or battle.hero.hp <= 0:
		return
	busy = true
	offered = false
	battle.cinema = self  # nakahinto ang laban habang nagri-ritwal
	battle.move_to = Vector3.INF
	battle.controls.visible = false
	var hero: Node3D = battle.hero
	var ghost: Node3D = Models.make(found.name, found)  # kaluluwa ng napatay
	ghost.position = spot
	battle.add_child(ghost)

	# Lalapit sa napatay na mob.
	# Sa gilid tatayo para hindi matakpan ng hero ang libro at pedestal.
	var way := Vector3.LEFT if hero.position.x < spot.x else Vector3.RIGHT
	var stand: Vector3 = battle._bounded(spot + way * 2.1)
	if stand.distance_to(spot) < 1.7:  # nasa gilid ng mapa o pader: sa kabila
		way = -way
		stand = battle._bounded(spot + way * 2.1)
	battle.pet.prey = null
	battle.pet.side = way.x * 1.2  # sa likod ng hero ang pet, hindi sa ibabaw ng pedestal
	if battle.pet.node.position.distance_to(stand) > 12.0:  # malayo ang pet: isama agad sa ritwal
		battle.pet.node.position = stand + Vector3(battle.pet.side, 0, 0.6)
	battle.pan = Vector3.ZERO
	battle.focus = (spot + stand) / 2 + Vector3(0, 0.7, 0)
	var walk := create_tween()
	walk.tween_property(hero, "position", stand, 0.8)
	await walk.finished
	hero.face(spot)

	# Dudukot sa bulsa, iaangat ang maliit na libro sa kaliwang kamay, saka bubuksan.
	var forward := -way
	var book := _book()
	book.position = hero.position + Vector3(0, 0.6, 0) + forward.cross(Vector3.UP) * 0.3
	book.rotation.y = atan2(forward.x, forward.z)
	book.scale = Vector3.ONE * 0.2
	battle.add_child(book)
	bones = SummonAnim.setup(hero.model)
	await get_tree().process_frame  # tapos na ang lakad bago palitan ang animation
	var draw := create_tween()
	if bones:
		SummonAnim.free_hands(bones, true)
		hero.anim.play(SummonAnim.DRAW, 0.15)
		draw.tween_interval(0.35)  # aabot muna sa baywang
		draw.tween_callback(func(): held = book)
		draw.tween_property(book, "scale", Vector3.ONE * BOOK_SIZE, 0.55)
		book.visible = false
		draw.parallel().tween_callback(func(): book.visible = true)
	else:  # basic shapes: lilipad ang libro sa harap
		draw.tween_property(book, "position", hero.position + forward * 0.5 + Vector3(0, 1.05, 0), 0.5)
		draw.parallel().tween_property(book, "scale", Vector3.ONE * BOOK_SIZE, 0.5)
	await draw.finished
	if not book.has_meta("model"):  # nakabukas na ang model; ang pansamantalang libro lang ang bumubuka
		var open := create_tween().set_parallel()
		for i in 2:
			open.tween_property(book.get_child(i), "rotation:z", 0.25 if i == 0 else -0.25, 0.4)
		await open.finished

	# Pedestal ng ritwal at pagbigkas.
	# Aangat ang pedestal sa ilalim ng napatay, at sasampa dito ang kaluluwa.
	var stone := _pedestal()
	var height: float = stone.get_meta("height", 0.0)
	stone.position = spot
	stone.scale = Vector3.ONE * 0.01
	battle.add_child(stone)
	var appear := create_tween().set_parallel()
	appear.tween_property(stone, "scale", Vector3.ONE, 0.5)
	appear.tween_property(ghost, "position:y", height, 0.5)
	await appear.finished
	for line in LINES:
		subtitle.text = "%s\n%s" % line
		if bones:
			hero.anim.play(SummonAnim.CAST, 0.2)
		else:
			hero.cast()
		var rise := ghost.create_tween()
		rise.tween_property(ghost, "position:y", ghost.position.y + 0.25, 1.4)
		await _wait(1.6)

	if randf() < chance():
		subtitle.text = "You tamed %s!" % found.name
		_glow(stone, GLOW_OK, false)
		await _transform(ghost)
	else:
		subtitle.text = "Failed... the spirit of %s escaped." % found.name
		_glow(stone, GLOW_FAIL, true)
		var flee := create_tween().set_parallel()
		flee.tween_property(ghost, "position:y", ghost.position.y + 3.0, 0.8)
		flee.tween_property(ghost, "scale", Vector3.ONE * 0.01, 0.8)
		await flee.finished
	await _wait(1.0)

	subtitle.text = ""
	var vanish := create_tween().set_parallel()
	vanish.tween_property(stone, "scale", Vector3.ONE * 0.01, 0.4)
	await vanish.finished
	stone.queue_free()
	battle.focus = Vector3.INF  # babalik ang zoom sa dati
	battle.pet.side = -1.2
	ghost.queue_free()
	held = null
	book.queue_free()
	if bones:
		hero.anim.play("Idle_4", 0.3)
		SummonAnim.free_hands(bones, false)
	battle.controls.visible = true
	battle.controls.attacking = false
	battle.controls.skill_pressed = false
	battle.cinema = null
	busy = false


# Hihigop ang kaluluwa sa pet, matutunaw ang tubig, at aangat ang bagong anyo.
func _transform(ghost: Node3D) -> void:
	var pet: RefCounted = battle.pet
	var pull := create_tween().set_parallel()
	pull.tween_property(ghost, "position", pet.node.position, 0.7)
	pull.tween_property(ghost, "scale", Vector3.ONE * 0.01, 0.7)
	await pull.finished
	var melt := create_tween()
	melt.tween_property(pet.node, "scale", Vector3(1.6, 0.05, 1.6), 0.6)
	await melt.finished
	pet.set_form(found)
	pet.node.scale = Vector3(1.6, 0.05, 1.6)
	var up := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	up.tween_property(pet.node, "scale", Vector3.ONE, 0.7)
	await up.finished
	battle._store()


# Iilaw ang pedestal; kapag "fade", saglit lang at mawawala.
func _glow(stone: Node3D, color: Color, fade: bool) -> void:
	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 0.0
	light.omni_range = 3.0
	light.position.y = 1.0
	stone.add_child(light)
	var tween := stone.create_tween().set_parallel()
	tween.tween_property(light, "light_energy", 3.0, 0.4)
	var lit: Array[StandardMaterial3D] = []
	for mesh: MeshInstance3D in stone.find_children("*", "MeshInstance3D", true, false):
		var material := mesh.get_active_material(0).duplicate() as StandardMaterial3D
		if not material:
			continue
		material.emission_enabled = true
		material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		material.emission_texture = material.albedo_texture
		material.emission = color
		material.emission_energy_multiplier = 0.0
		mesh.material_override = material
		lit.append(material)
		tween.tween_property(material, "emission_energy_multiplier", 2.5, 0.4)
	if not fade:
		return
	tween.chain().tween_interval(0.4)
	tween.chain().tween_property(light, "light_energy", 0.0, 0.5)
	for material in lit:
		tween.tween_property(material, "emission_energy_multiplier", 0.0, 0.5)


# Ang summon_book.glb; kung wala, dalawang pabalat na may pahina na bumubuka sa gitna.
func _book() -> Node3D:
	var root := Node3D.new()
	if ResourceLoader.exists(BOOK_PATH):
		var mesh: Node3D = load(BOOK_PATH).instantiate()
		var area := Models.bounds(mesh, mesh.transform)
		var size := BOOK_WIDTH / maxf(area.size.x, 0.001)
		var holder := Node3D.new()
		holder.scale = Vector3.ONE * size
		mesh.position -= area.get_center()
		holder.add_child(mesh)
		var tilt := Node3D.new()
		tilt.rotation = Vector3(0.35, PI, 0)  # ibaba ng pahina sa hero, nakahilig para mabasa
		tilt.add_child(holder)
		root.add_child(tilt)
		root.set_meta("model", true)
		return root
	for side in [-1.0, 1.0]:
		var half := Node3D.new()
		Models.part(half, Models.box(Vector3(0.22, 0.04, 0.32)), Color("5a2f6e"), Vector3(side * 0.11, 0, 0))
		Models.part(half, Models.box(Vector3(0.19, 0.03, 0.29)), Color("fff1c4"), Vector3(side * 0.11, 0.03, 0))
		root.add_child(half)
	return root


# Sinusukat sa lapad; ang ilalim ay nasa lupa. Walang laman kung wala pang model.
func _pedestal() -> Node3D:
	var root := Node3D.new()
	if not ResourceLoader.exists(PEDESTAL_PATH):
		return root
	var mesh: Node3D = load(PEDESTAL_PATH).instantiate()
	var area := Models.bounds(mesh, mesh.transform)
	var size := PEDESTAL_WIDTH / maxf(maxf(area.size.x, area.size.z), 0.001)
	var bottom := Vector3(area.get_center().x, area.position.y, area.get_center().z)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * size
	holder.position = -bottom * size
	holder.add_child(mesh)
	root.add_child(holder)
	root.set_meta("height", area.size.y * size * PEDESTAL_FLOOR)
	return root
