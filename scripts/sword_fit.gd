# FILE: sword_fit.gd
# PURPOSE: Espada sa loob ng kamao, shield na nakakabit sa bisig, at sariling hiwa ng espada (Squire).
# DEPENDS: models.gd (tumatawag)
# VERSION: v1 | 2026-12-31 | bago
extends RefCounted

const SLASH := "sword_slash"
# [segundo, itaas ng braso, bisig, talim, pihit ng katawan]. +Z = harap, -X = kanan ng player.
const KEYS := [
	[0.2, Vector3(-0.75, 0.45, -0.3), Vector3(-0.15, 0.95, -0.25), Vector3(0.1, 0.35, -1.0), -0.45],  # angat
	[0.34, Vector3(-0.35, 0.05, 1.0), Vector3(0.05, -0.05, 1.0), Vector3(0.1, 0.25, 1.0), 0.3],  # tama
	[0.55, Vector3(-0.15, -0.65, 0.75), Vector3(0.45, -0.55, 0.7), Vector3(0.6, -0.55, 0.55), 0.5],  # tuloy pababa
]


static func _at(skeleton: Skeleton3D, bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_" + bone)).origin


static func _basis(up: Vector3, face: Vector3) -> Basis:
	var y := up.normalized()
	var z := (face - y * face.dot(y)).normalized()
	return Basis(y.cross(z), y, z)


static func _blade(skeleton: Skeleton3D) -> Vector3:
	var fingers := (_at(skeleton, "RightHandMiddle1") - _at(skeleton, "RightHand")).normalized()
	var across := (_at(skeleton, "RightHandIndex1") - _at(skeleton, "RightHandPinky1")).normalized()
	return (across + fingers * 0.35).normalized()


# [puwesto, ikot] ng espada sa rest pose: nasa palad, talim sa panig ng hinlalaki.
static func sword(skeleton: Skeleton3D) -> Array:
	var hand := _at(skeleton, "RightHand")
	var fingers := _at(skeleton, "RightHandMiddle1") - hand
	var across := _at(skeleton, "RightHandIndex1") - _at(skeleton, "RightHandPinky1")
	return [hand + fingers * 0.7, _basis(_blade(skeleton), fingers.normalized().cross(across.normalized()))]


# [puwesto, ikot] ng shield sa rest pose: nasa bisig, mukha palabas.
static func shield(skeleton: Skeleton3D) -> Array:
	var elbow := _at(skeleton, "LeftForeArm")
	var hand := _at(skeleton, "LeftHand")
	var arm := (hand - elbow).normalized()
	var out := Vector3(1.0, 0.0, 0.35).normalized()
	out = (out - arm * out.dot(arm)).normalized()
	var across := (_at(skeleton, "LeftHandIndex1") - _at(skeleton, "LeftHandPinky1")).normalized()
	return [elbow.lerp(hand, 0.75) + out * 0.07, _basis(across * 0.8 - arm, out)]


static func _global(skeleton: Skeleton3D, bone: int) -> Transform3D:
	var pose := skeleton.get_bone_pose(bone)
	var parent := skeleton.get_bone_parent(bone)
	while parent >= 0:
		pose = skeleton.get_bone_pose(parent) * pose
		parent = skeleton.get_bone_parent(parent)
	return pose


# Iikot ang buto ayon sa "by" (sukat ng buong katawan).
static func _turn(skeleton: Skeleton3D, name: String, by: Basis) -> void:
	var bone := skeleton.find_bone("mixamorig_" + name)
	var parent := skeleton.get_bone_parent(bone)
	var above := _global(skeleton, parent).basis.orthonormalized() if parent >= 0 else Basis()
	var now := _global(skeleton, bone).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(bone, (above.inverse() * by * now).get_rotation_quaternion())


static func _way(skeleton: Skeleton3D, from: String, to: String) -> Vector3:
	return (_global(skeleton, skeleton.find_bone("mixamorig_" + to)).origin - _global(skeleton, skeleton.find_bone("mixamorig_" + from)).origin).normalized()


static func _aim(skeleton: Skeleton3D, bone: String, next: String, target: Vector3) -> void:
	_turn(skeleton, bone, Basis(Quaternion(_way(skeleton, bone, next), target.normalized())))


# Direksiyon sa rest pose -> direksiyon sa loob ng buto.
static func _local(skeleton: Skeleton3D, bone: String, way: Vector3) -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_" + bone)).basis.orthonormalized().inverse() * way


static func _now(skeleton: Skeleton3D, bone: String, local: Vector3) -> Vector3:
	return (_global(skeleton, skeleton.find_bone("mixamorig_" + bone)).basis.orthonormalized() * local).normalized()


static func _pose(skeleton: Skeleton3D, idle: Animation) -> void:
	skeleton.reset_bone_poses()
	for track in idle.get_track_count():
		var bone := skeleton.find_bone(str(idle.track_get_path(track)).get_slice(":", 1))
		if bone < 0:
			continue
		if idle.track_get_type(track) == Animation.TYPE_ROTATION_3D:
			skeleton.set_bone_pose_rotation(bone, idle.rotation_track_interpolate(track, 0.0))
		elif idle.track_get_type(track) == Animation.TYPE_POSITION_3D:
			skeleton.set_bone_pose_position(bone, idle.position_track_interpolate(track, 0.0))


# Gumawa ng hiwa (1 segundo): tindig, angat, tama, tuloy, tindig. Nakaharang ang shield.
static func add_slash(anim: AnimationPlayer, skeleton: Skeleton3D) -> void:
	if anim.has_animation(SLASH):
		return
	var idle := anim.get_animation("Idle_4")
	var shield_basis: Basis = shield(skeleton)[1]
	var face := _local(skeleton, "LeftForeArm", shield_basis.z)
	var blade := _local(skeleton, "RightHand", _blade(skeleton))
	var slash := Animation.new()
	slash.length = 1.0
	var root := str(idle.track_get_path(0)).get_slice(":", 0)
	var tracks := []
	for bone in skeleton.get_bone_count():
		var track := slash.add_track(Animation.TYPE_ROTATION_3D)
		slash.track_set_path(track, "%s:%s" % [root, skeleton.get_bone_name(bone)])
		tracks.append(track)
	_pose(skeleton, idle)
	for bone in skeleton.get_bone_count():
		slash.rotation_track_insert_key(tracks[bone], 0.0, skeleton.get_bone_pose_rotation(bone))
		slash.rotation_track_insert_key(tracks[bone], 1.0, skeleton.get_bone_pose_rotation(bone))
	for key: Array in KEYS:
		_pose(skeleton, idle)
		_turn(skeleton, "Spine", Basis(Vector3.UP, key[4]))
		# kaliwa: nakaharang ang shield sa harap
		_aim(skeleton, "LeftArm", "LeftForeArm", Vector3(0.55, -0.7, 0.35))
		_aim(skeleton, "LeftForeArm", "LeftHand", Vector3(-0.55, 0.15, 0.8))
		var axis := _way(skeleton, "LeftForeArm", "LeftHand")
		var now := _now(skeleton, "LeftForeArm", face)
		var want := Vector3(0.1, 0.0, 1.0)
		now = (now - axis * now.dot(axis)).normalized()
		want = (want - axis * want.dot(axis)).normalized()
		_turn(skeleton, "LeftForeArm", Basis(Quaternion(now, want)))
		# kanan: hiwa ng espada
		_aim(skeleton, "RightArm", "RightForeArm", key[1])
		_aim(skeleton, "RightForeArm", "RightHand", key[2])
		_turn(skeleton, "RightHand", Basis(Quaternion(_now(skeleton, "RightHand", blade), key[3].normalized())))
		for bone in skeleton.get_bone_count():
			slash.rotation_track_insert_key(tracks[bone], key[0], skeleton.get_bone_pose_rotation(bone))
	skeleton.reset_bone_poses()
	anim.get_animation_library("").add_animation(SLASH, slash)
