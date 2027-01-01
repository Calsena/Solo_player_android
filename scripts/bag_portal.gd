# FILE: bag_portal.gd
# PURPOSE: Animation ng Dimensional Bag: bubukas ang portal, ipapasok ng player ang kamay, saka bubukas ang bag.
# DEPENDS: models.gd
# VERSION: v1 | 2026-12-31 | bago
extends ColorRect

signal done

const Models := preload("res://scripts/models.gd")
const PORTAL := Vector3(-0.7, 1.15, 0.35)  # sa kanang kamay ng player
const LENGTH := 1.7  # segundo ng buong animation

var battle: Node
var age := 0.0
var model: Node3D
var portal := Node3D.new()
var sparks := Node3D.new()
var skeleton: Skeleton3D
var arm := -1
var forearm := -1
var hand := -1
var arm_rest := Quaternion.IDENTITY
var forearm_rest := Quaternion.IDENTITY


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	color = Color(0, 0, 0, 0.75)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var view := SubViewportContainer.new()
	view.stretch = true
	view.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(view)
	view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var stage := SubViewport.new()
	stage.own_world_3d = true
	stage.transparent_bg = true
	view.add_child(stage)
	var camera := Camera3D.new()
	camera.fov = 40
	stage.add_child(camera)
	camera.look_at_from_position(Vector3(-0.3, 1.4, 3.6), Vector3(-0.3, 1.0, 0))
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	stage.add_child(sun)
	model = Models.make(battle.id, battle._look())
	stage.add_child(model)
	for holder: Node3D in model.get_meta("weapons", []):
		holder.visible = false
	for player: AnimationPlayer in model.find_children("*", "AnimationPlayer", true, false):
		if player.has_animation("Idle_4"):
			player.play("Idle_4")
			player.advance(0.0)
			player.stop(true)  # tumigil sa tindig para magalaw ang braso
	var found := model.find_children("*", "Skeleton3D", true, false)
	if not found.is_empty():
		skeleton = found[0]
		arm = skeleton.find_bone("mixamorig_RightArm")
		forearm = skeleton.find_bone("mixamorig_RightForeArm")
		hand = skeleton.find_bone("mixamorig_RightHand")
		if arm >= 0 and forearm >= 0 and hand >= 0:
			arm_rest = skeleton.get_bone_pose_rotation(arm)
			forearm_rest = skeleton.get_bone_pose_rotation(forearm)
	_make_portal(stage)
	_pose()


func _make_portal(stage: Node) -> void:
	portal.position = PORTAL
	portal.rotation_degrees = Vector3(0, 40, 0)
	stage.add_child(portal)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.4
	_glow(Models.part(portal, ring, Color("b56bff"), Vector3.ZERO, Vector3(90, 0, 0)))
	_glow(Models.part(portal, Models.tube(0.31, 0.31, 0.01), Color("2a0f52"), Vector3.ZERO, Vector3(90, 0, 0)))
	portal.add_child(sparks)
	for n in 8:
		var turn := TAU * n / 8
		_glow(Models.part(sparks, Models.ball(0.025 + 0.01 * (n % 3)), Color("8fe0ff"), Vector3(cos(turn), sin(turn), 0) * (0.12 + 0.05 * (n % 3))))


func _glow(node: MeshInstance3D) -> void:
	node.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED


# Ituro ang buto (papunta sa kasunod nito) sa target; weight 0..1.
func _aim(bone: int, next: int, target: Vector3, weight: float) -> void:
	var at := skeleton.get_bone_global_pose(bone).origin
	var now := (skeleton.get_bone_global_pose(next).origin - at).normalized()
	var turn := Quaternion.IDENTITY.slerp(Quaternion(now, (target - at).normalized()), weight)
	var parent := skeleton.get_bone_parent(bone)
	var above := skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent >= 0 else Quaternion.IDENTITY
	skeleton.set_bone_pose_rotation(bone, above.inverse() * turn * skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion())


func _pose() -> void:
	var open := clampf(age / 0.5, 0.0, 1.0)
	portal.scale = Vector3.ONE * maxf(open, 0.001)
	sparks.rotation.z = age * 6.0
	var reach := smoothstep(0.45, 1.1, age)
	model.rotation.y = -0.45 * reach  # harap sa portal
	if skeleton and arm >= 0 and forearm >= 0 and hand >= 0:
		skeleton.set_bone_pose_rotation(arm, arm_rest)
		skeleton.set_bone_pose_rotation(forearm, forearm_rest)
		var target := skeleton.global_transform.affine_inverse() * PORTAL
		_aim(arm, forearm, target, reach)
		_aim(forearm, hand, target, reach)
	else:
		model.rotation.z = 0.2 * reach


func _process(delta: float) -> void:
	age += delta
	_pose()
	if age >= LENGTH:
		_finish()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and age > 0.2:  # pindot = laktawan
		_finish()


func _finish() -> void:
	set_process(false)
	done.emit()
	queue_free()
