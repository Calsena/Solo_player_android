# FILE: job_anim.gd
# PURPOSE: Animation ng job: nakatago ang weapons, dinadampot ang gamit (pickaxe, asarol, pamingwit), saka gumagawa.
# DEPENDS: mining.gd, models.gd, tool_data.gd
# VERSION: v1 | 2026-12-31 | bago
extends Node3D

const Models := preload("res://scripts/models.gd")
const ToolData := preload("res://scripts/tool_data.gd")
const TOOL_DIR := "res://assets/tools/%s.glb"  # hal. meteor_pickaxe.glb
const PICK_HEIGHT := 0.95  # metro
# Kulay ng ulo kapag wala pang sariling model, kasunod ng ToolData.NAMES.miner.
const METALS := [Color("d08a5a"), Color("8d939e"), Color("e8eef7"), Color("ffd21f"), Color("9fe8ff"),
	Color("6fd6a0"), Color("8f9bb0"), Color("ff9a5a"), Color("7a5a8a"), Color("7affea")]
const GRAB := 0.5  # segundo ng pagdampot
const WOOD := Color("8a5a2b")
const IRON := Color("c9ced6")

var on := false
var hero: Node3D
var job := ""
var tier := 0  # tier ng hawak na pickaxe
var spot := Vector3.ZERO  # node na ginagawa
var age := 0.0
var time := 0.0  # oras mula sa huling hampas
var model: Node3D  # model na nakatago ang weapons
var skeleton: Skeleton3D
var tool: Node3D
var line: MeshInstance3D
var bobber: MeshInstance3D


func start(who: Node3D, work: String, target: Vector3) -> void:
	stop()
	on = true
	hero = who
	job = work
	spot = target
	age = 0.0
	time = 0.0
	_make_tool()
	_wear()
	_pose()


func stop() -> void:
	if not on:
		return
	on = false
	if is_instance_valid(model):
		model.rotation.x = 0.0
		_show_weapons(true)
	for node in [tool, line, bobber]:
		if node:
			node.queue_free()
	tool = null
	line = null
	bobber = null
	model = null


# Bawat hampas (mining, farming) o huli (fishing).
func strike() -> void:
	time = 0.0
	if not on or job == "fisher" or not hero.anim:
		return
	var clip: String = "Thrust_Slash" if hero.anim.has_animation("Thrust_Slash") else hero.model.get_meta("attack", "")
	if clip != "":  # galaw ng braso
		hero.anim.stop()
		hero.anim.play(clip, -1, hero.anim.get_animation(clip).length)


# Bagong model (nagpalit ng suot habang gumagawa): itago ulit ang weapons.
func _wear() -> void:
	model = hero.model
	var found := model.find_children("*", "Skeleton3D", true, false)
	skeleton = found[0] if not found.is_empty() else null
	_show_weapons(false)


func _show_weapons(shown: bool) -> void:
	for holder: Node3D in model.get_meta("weapons", []):
		holder.visible = shown


func _make_tool() -> void:
	tool = Node3D.new()  # hawakan sa gitna ng mundo, nakaturo pataas
	add_child(tool)
	if job == "fisher":
		Models.part(tool, Models.tube(0.012, 0.03, 1.4), WOOD, Vector3(0, 0.6, 0))
		Models.part(tool, Models.ball(0.06), Color("5a6072"), Vector3(0, 0.12, 0.05))
		line = Models.part(self, Models.box(Vector3(0.012, 0.012, 1.0)), Color.WHITE, Vector3.ZERO)
		bobber = Models.part(self, Models.ball(0.08), Color("e0352b"), Vector3.ZERO)
	elif job == "miner":
		if _pick_model():
			return
		var metal: Color = METALS[tier]
		Models.part(tool, Models.tube(0.035, 0.035, 0.85), WOOD, Vector3(0, 0.3, 0))
		Models.part(tool, Models.box(Vector3(0.08, 0.08, 0.5)), metal, Vector3(0, 0.72, 0))
		for side in [-1.0, 1.0]:  # matulis na dulo
			Models.part(tool, Models.tube(0.0, 0.05, 0.18), metal, Vector3(0, 0.69, side * 0.32), Vector3(side * 110, 0, 0))
	else:
		Models.part(tool, Models.tube(0.03, 0.03, 1.0), WOOD, Vector3(0, 0.35, 0))
		Models.part(tool, Models.box(Vector3(0.26, 0.05, 0.18)), IRON, Vector3(0, 0.85, 0.08))


# Sariling GLB ng pickaxe: nakatayo sa pinagmulan, ulo sa taas. false kung wala pa.
func _pick_model() -> bool:
	var path := TOOL_DIR % String(ToolData.NAMES.miner[tier]).to_snake_case()
	if not ResourceLoader.exists(path):
		return false
	var body: Node3D = (load(path) as PackedScene).instantiate()
	var box: AABB = Models.bounds(body, body.transform)
	var middle := box.get_center()
	body.position -= Vector3(middle.x, box.position.y, middle.z)
	var fit := Node3D.new()
	fit.add_child(body)
	fit.scale = Vector3.ONE * (PICK_HEIGHT / maxf(box.size.y, 0.001))
	fit.rotation.y = PI / 2  # ang mga dulo ng ulo ay paharap at palikod
	fit.position.y = -0.18  # nasa ibabang bahagi ng tangkay ang kamay
	tool.add_child(fit)
	return true


func _hand(facing: Basis) -> Vector3:
	if skeleton:
		var bone := skeleton.find_bone("mixamorig_RightHand")
		if bone >= 0:
			return skeleton.global_transform * skeleton.get_bone_global_pose(bone).origin
	return hero.global_position + facing * Vector3(-0.35, 0.8, 0.2)


# Anggulo ng gamit: 0 = nakatayo, positibo = nakahilig paharap. Pangalawa: yuko ng katawan.
func _angles() -> Vector2:
	if job == "fisher":
		if age < 1.1:  # hagis
			return Vector2(lerpf(-0.6, 0.9, clampf((age - GRAB) / 0.6, 0.0, 1.0)), 0.0)
		var yank := sin(time / 0.4 * PI) * 0.8 if time < 0.4 and age > 2.0 else 0.0
		return Vector2(0.9 + sin(age * 2.0) * 0.05 - yank, -yank * 0.2)
	var low := job == "farmer"
	var raised := -0.2 if low else -0.7
	var down := 2.3 if low else 1.9
	var swing := 1.0  # 1 = nakababa
	if time < 0.55:
		swing = 1.0 - time / 0.55  # pataas
	elif time < 0.75:
		swing = (time - 0.55) / 0.2  # hampas
	return Vector2(lerpf(raised, down, swing), (0.35 if low else 0.1) + swing * (0.15 if low else 0.25))


func _pose() -> void:
	var facing := Basis(Vector3.UP, model.rotation.y)
	var angles := _angles()
	var grab := clampf(age / GRAB, 0.0, 1.0)
	var angle := angles.x
	var at := _hand(facing)
	var lean := angles.y
	if grab < 1.0:  # nakahiga sa harap, dinadampot
		var ground := hero.global_position + facing * Vector3(0, 0.08, 0.7)
		at = ground.lerp(at, grab)
		angle = lerpf(PI / 2, angle, grab)
		lean = sin(grab * PI) * 0.5
	model.rotation.x = lean
	tool.global_transform = Transform3D(facing * Basis(Vector3.RIGHT, angle), at)
	if not line:
		return
	line.visible = age > GRAB
	bobber.visible = line.visible
	var tip := tool.global_transform * Vector3(0, 1.3, 0)
	var water := spot + Vector3(0, 0.15 + sin(age * 3.0) * 0.05, 0)
	bobber.global_position = tip.lerp(water, clampf((age - GRAB) / 0.6, 0.0, 1.0))
	var way := bobber.global_position - tip
	if way.length() > 0.05 and absf(way.normalized().y) < 0.99:
		line.global_transform = Transform3D(Basis.looking_at(way.normalized()) * Basis.from_scale(Vector3(1, 1, way.length())), tip + way / 2)


func _process(delta: float) -> void:
	if not on:
		return
	if not is_instance_valid(hero):
		stop()
		return
	age += delta
	time += delta
	if hero.model != model:
		_wear()
	_pose()
