# FILE: tame.gd
# PURPOSE: Tame button pagkapatay ng mob, at summoning ritual (libro, bilog, subtitle).
# DEPENDS: battle.gd, pet.gd, models.gd, hud_style.gd
# VERSION: v1 | 2026-12-30
extends Node

const Models := preload("res://scripts/models.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const CHANCE := 0.3  # 30% tagumpay, 70% palya
const OFFER_TIME := 8.0  # segundo na nakalabas ang button
const REACH := 8.0  # lampas dito, nawawala ang alok
# [salitang hindi kilala, subtitle]
const LINES := [
	["Ahn'vel toruun... sha mireh.", "(Espiritung umalis, pakinggan mo ako.)"],
	["Ko'raza ilun, vey thasumi!", "(Sa tubig ng buhay, bumalik ka!)"],
	["Nyx orra... benthal KAI!", "(Sumama ka sa akin... NGAYON!)"],
]

var battle: Node
var button := Button.new()
var subtitle := Label.new()
var found := {}  # DATA ng mob na puwedeng i-tame
var spot := Vector3.ZERO
var left := 0.0
var busy := false


func _ready() -> void:
	button.position = Vector2.ZERO
	button.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_place(button, 260, 190, 70)
	button.theme = HudStyle.theme()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	HudStyle.paint(button, Color("3a9e9a"))
	button.visible = false
	button.pressed.connect(_ritual)
	battle.ui.add_child(button)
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


# Tinatawag ng battle pagkamatay ng mob.
func offer(mob: Node) -> void:
	if busy:
		return
	found = mob.data
	spot = Vector3(mob.position.x, 0, mob.position.z)
	left = OFFER_TIME
	button.text = "Tame %s (30%%)" % found.name
	button.visible = true


func _process(delta: float) -> void:
	if busy or not button.visible:
		return
	left -= delta
	if left <= 0 or battle.hero.hp <= 0 or battle.hero.position.distance_to(spot) > REACH:
		button.visible = false


func _wait(time: float) -> void:
	await get_tree().create_timer(time).timeout


func _ritual() -> void:
	if battle.cinema or battle.hero.hp <= 0:
		return
	busy = true
	button.visible = false
	battle.cinema = self  # nakahinto ang laban habang nagri-ritwal
	battle.move_to = Vector3.INF
	battle.controls.visible = false
	var hero: Node3D = battle.hero
	var ghost: Node3D = Models.make(found.name, found)  # kaluluwa ng napatay
	ghost.position = spot
	battle.add_child(ghost)

	# Lalapit sa napatay na mob.
	var way := hero.position - spot
	way.y = 0.0
	way = way.normalized() if way.length() > 0.1 else Vector3.BACK
	var walk := create_tween()
	walk.tween_property(hero, "position", battle._bounded(spot + way * 1.6), 0.8)
	await walk.finished
	hero.face(spot)

	# Dudukot sa bulsa: yuyuko nang kaunti, lalabas ang libro sa baywang at iaangat.
	var forward := -way
	var book := _book()
	book.position = hero.position + Vector3(0, 0.6, 0) + forward.cross(Vector3.UP) * 0.3
	book.rotation.y = atan2(forward.x, forward.z)
	book.scale = Vector3.ONE * 0.2
	battle.add_child(book)
	var lean := create_tween()
	lean.tween_property(hero.model, "rotation:x", 0.3, 0.3)
	lean.tween_property(hero.model, "rotation:x", 0.0, 0.3)
	await lean.finished
	var draw := create_tween().set_parallel()
	draw.tween_property(book, "position", hero.position + forward * 0.5 + Vector3(0, 1.05, 0), 0.5)
	draw.tween_property(book, "scale", Vector3.ONE, 0.5)
	await draw.finished
	var open := create_tween().set_parallel()
	for i in 2:
		open.tween_property(book.get_child(i), "rotation:z", 0.25 if i == 0 else -0.25, 0.4)
	await open.finished

	# Bilog ng ritwal at pagbigkas.
	var circle := _circle()
	circle.position = spot + Vector3(0, 0.05, 0)
	battle.add_child(circle)
	var spin := circle.create_tween().set_loops()
	spin.tween_property(circle, "rotation:y", TAU, 2.0).from(0.0)
	for line in LINES:
		subtitle.text = "%s\n%s" % line
		hero.cast()
		var rise := ghost.create_tween()
		rise.tween_property(ghost, "position:y", ghost.position.y + 0.25, 1.4)
		await _wait(1.6)

	if randf() < CHANCE:
		subtitle.text = "Na-tame mo si %s!" % found.name
		await _transform(ghost)
	else:
		subtitle.text = "Pumalya... tumakas ang espiritu ni %s." % found.name
		for ring in circle.get_children():
			ring.material_override = _glow(Color("ff5a4a"))
		var flee := create_tween().set_parallel()
		flee.tween_property(ghost, "position:y", ghost.position.y + 3.0, 0.8)
		flee.tween_property(ghost, "scale", Vector3.ONE * 0.01, 0.8)
		await flee.finished
	await _wait(1.0)

	subtitle.text = ""
	ghost.queue_free()
	book.queue_free()
	circle.queue_free()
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


static func _glow(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


# Dalawang pabalat na may pahina; bumubuka sa gitna.
func _book() -> Node3D:
	var root := Node3D.new()
	for side in [-1.0, 1.0]:
		var half := Node3D.new()
		Models.part(half, Models.box(Vector3(0.22, 0.04, 0.32)), Color("5a2f6e"), Vector3(side * 0.11, 0, 0))
		Models.part(half, Models.box(Vector3(0.19, 0.03, 0.29)), Color("fff1c4"), Vector3(side * 0.11, 0.03, 0))
		root.add_child(half)
	return root


func _circle() -> Node3D:
	var root := Node3D.new()
	for radius in [0.6, 1.1]:
		var mesh := TorusMesh.new()
		mesh.inner_radius = radius - 0.06
		mesh.outer_radius = radius
		var ring := MeshInstance3D.new()
		ring.mesh = mesh
		ring.material_override = _glow(Color("8fe0ff"))
		root.add_child(ring)
	for n in 6:  # mga rune sa paligid
		var rune := MeshInstance3D.new()
		rune.mesh = Models.box(Vector3(0.14, 0.02, 0.14))
		rune.material_override = _glow(Color("ffd84a"))
		rune.position = Vector3(0.85, 0, 0).rotated(Vector3.UP, TAU * n / 6)
		root.add_child(rune)
	return root
