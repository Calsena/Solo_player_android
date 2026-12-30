# FILE: summon_anim.gd
# PURPOSE: Animation ng summoning (dukot ng libro, hawak, at pagkumpas) para sa lalaki at babae.
# DEPENDS: unit.gd (model na may Skeleton3D at AnimationPlayer)
# VERSION: v1 | 2026-12-30
extends RefCounted

const DRAW := "summon_draw"
const CAST := "summon_cast"


# Gagawin ang dalawang clip sa model. null kung basic shapes lang (walang buto).
static func setup(model: Node3D) -> Skeleton3D:
	if not model.has_meta("anim"):
		return null
	var anim: AnimationPlayer = model.get_meta("anim")
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		return null
	var skeleton: Skeleton3D = found[0]
	if anim.has_animation(DRAW):
		return skeleton
	# Panimulang tindig: unang frame ng Idle_4.
	anim.stop()  # walang blend mula sa lakad, para tuwid ang panimulang tindig
	anim.play("Idle_4")
	anim.seek(0.0, true)
	var base: Array[Quaternion] = []
	for i in skeleton.get_bone_count():
		base.append(skeleton.get_bone_pose_rotation(i))
	# Ang direksiyon sa ibaba ay ayon sa model: +Z ang harap. side = panig ng kaliwang kamay.
	var frame := Basis()
	var node: Node = skeleton
	while node != model:
		frame = node.transform.basis * frame
		node = node.get_parent()
	var to_bone := frame.orthonormalized().inverse()
	var side := signf((frame * skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_LeftHand")).origin).x)

	var rest := _arms(side, Vector3(0.25, -1, 0), Vector3(0.1, -1, 0.15), Vector3(-0.25, -1, 0), Vector3(-0.1, -1, 0.15))
	var waist := _arms(side, Vector3(0.3, -1, -0.1), Vector3(-0.2, -0.7, 0.5), Vector3(-0.25, -1, 0), Vector3(-0.1, -1, 0.15))
	var hold := _arms(side, Vector3(0.25, -0.9, 0.3), Vector3(-0.25, 0.1, 1), Vector3(-0.25, -1, 0), Vector3(-0.1, -1, 0.3))
	var reach := _arms(side, Vector3(0.25, -0.9, 0.3), Vector3(-0.25, 0.1, 1), Vector3(-0.3, -0.2, 1), Vector3(-0.1, 0.2, 1))
	var raise := _arms(side, Vector3(0.25, -0.9, 0.3), Vector3(-0.25, 0.1, 1), Vector3(-0.8, 0.5, 0.3), Vector3(-0.1, 1, 0.3))

	# [oras, mga braso, yuko ng ulo]
	_add(anim, skeleton, base, to_bone, DRAW, [[0.0, rest, 0.0], [0.35, waist, 0.35], [0.9, hold, 0.3]], false)
	_add(anim, skeleton, base, to_bone, CAST, [[0.0, hold, 0.3], [0.5, reach, 0.15], [1.0, raise, -0.15], [1.6, hold, 0.3]], true)
	return skeleton


static func _arms(side: float, left_up: Vector3, left_fore: Vector3, right_up: Vector3, right_fore: Vector3) -> Dictionary:
	var flip := Vector3(side, 1, 1)
	return {"LeftArm": left_up * flip, "LeftForeArm": left_fore * flip, "RightArm": right_up * flip, "RightForeArm": right_fore * flip}


static func _add(anim: AnimationPlayer, skeleton: Skeleton3D, base: Array[Quaternion], to_bone: Basis, title: String, keys: Array, loop: bool) -> void:
	var clip := Animation.new()
	clip.length = keys.back()[0]
	clip.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var path := str(anim.get_node(anim.root_node).get_path_to(skeleton))
	var tracks: Array[int] = []
	for i in skeleton.get_bone_count():
		var track := clip.add_track(Animation.TYPE_ROTATION_3D)
		clip.track_set_path(track, "%s:%s" % [path, skeleton.get_bone_name(i)])
		tracks.append(track)
	var hips := skeleton.find_bone("mixamorig_Hips")
	var place := clip.add_track(Animation.TYPE_POSITION_3D)  # hindi maiiwan ang balakang sa hakbang
	clip.track_set_path(place, "%s:%s" % [path, skeleton.get_bone_name(hips)])
	clip.position_track_insert_key(place, 0.0, skeleton.get_bone_pose_position(hips))
	for key in keys:
		for i in base.size():
			skeleton.set_bone_pose_rotation(i, base[i])
		# Balikat muna bago siko, para tama ang batayan ng susunod na buto.
		for name in ["LeftArm", "LeftForeArm", "RightArm", "RightForeArm"]:
			var child: String = name.replace("ForeArm", "Hand") if name.ends_with("ForeArm") else name.replace("Arm", "ForeArm")
			var bone := skeleton.find_bone("mixamorig_" + name)
			var from := skeleton.get_bone_global_pose(bone)
			var way := skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_" + child)).origin - from.origin
			var turn := Quaternion(way.normalized(), (to_bone * key[1][name]).normalized())
			_turn(skeleton, bone, turn)
		var across := (to_bone * Vector3.RIGHT).normalized()
		_turn(skeleton, skeleton.find_bone("mixamorig_Neck"), Quaternion(across, key[2]))
		for i in base.size():
			clip.rotation_track_insert_key(tracks[i], key[0], skeleton.get_bone_pose_rotation(i))
	for i in base.size():
		skeleton.set_bone_pose_rotation(i, base[i])
	anim.get_animation_library("").add_animation(title, clip)


# Iikot ang buto ayon sa space ng skeleton.
static func _turn(skeleton: Skeleton3D, bone: int, turn: Quaternion) -> void:
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(bone)).basis.get_rotation_quaternion()
	var now := skeleton.get_bone_global_pose(bone).basis.get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(bone, parent.inverse() * turn * now)


# Puwesto ng kaliwang palad sa mundo, para doon ilagay ang libro.
static func left_hand(skeleton: Skeleton3D) -> Vector3:
	return skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.find_bone("mixamorig_LeftHand")).origin


# Itinatago ang sandata sa dalawang kamay para sa libro at pagkumpas; ibinabalik pagkatapos.
static func free_hands(skeleton: Skeleton3D, free: bool) -> void:
	for child in skeleton.get_children():
		if child is BoneAttachment3D and child.bone_name in ["mixamorig_LeftHand", "mixamorig_RightHand"]:
			child.visible = not free
