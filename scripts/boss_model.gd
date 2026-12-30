# FILE: boss_model.gd
# PURPOSE: GLB ng boss: pili ng model, sukat, at pangalan ng mga clip. "" = walang clip, code ang gagalaw.
extends RefCounted

const HEIGHT := 1.1  # taas bago i-multiply sa tier.size
const DIR := "res://assets/mobs/models/%s.glb"
# model: [idle, run, attack, hit, death]
const CLIPS := {
	"goblin": ["Idle", "Running", "Charged_Upward_Slash", "Hit_Reaction_1", "Dead"],
	"treant": ["Idle", "Running", "Boxing_Guard_Right_Straight_Kick", "Hit_Reaction_1", "Shot_and_Slow_Fall_Backward"],
	"wild_boar": ["deer_idle01", "dog_run", "", "", "rabbit_ANIM_Rabbit_Death"],
	"wolf": ["", "dog_run", "", "", ""],
}
const SHAPES := {"wolf": "wolf", "boar": "wild_boar", "tree": "treant", "slime": "slime"}


# Aling model ang bagay sa mob na ito; "" = basic shape pa rin.
static func pick(info: Dictionary) -> String:
	if String(info.name).contains("Goblin"):
		return "goblin"
	var shapes := {"Wolf": "wolf", "Slime": "slime"}  # lumang mob na walang "shape"
	return SHAPES.get(info.get("shape", ""), shapes.get(info.name, ""))


static func make(file: String) -> Node3D:
	var root := Node3D.new()
	var holder := Node3D.new()  # dito ang laki ng tier
	root.add_child(holder)
	var body: Node3D = load(DIR % file).instantiate()
	var low := INF
	var high := -INF
	var skeletons := body.find_children("*", "Skeleton3D", true, false)
	if skeletons:  # sa buto sumusukat: iba ang unit ng skinned mesh
		var skeleton: Skeleton3D = skeletons[0]
		var xform := skeleton.transform
		var parent := skeleton.get_parent()
		while parent != body:
			xform = (parent as Node3D).transform * xform
			parent = parent.get_parent()
		xform = body.transform * xform
		for bone in skeleton.get_bone_count():
			var y: float = (xform * skeleton.get_bone_global_rest(bone).origin).y
			low = minf(low, y)
			high = maxf(high, y)
	else:
		var box: AABB = load("res://scripts/models.gd").bounds(body, body.transform)
		low = box.position.y
		high = box.end.y
	var size := HEIGHT / maxf(high - low, 0.001)
	var fit := Node3D.new()
	fit.scale = Vector3.ONE * size
	fit.position.y = -low * size
	fit.add_child(body)
	holder.add_child(fit)
	root.set_meta("glb", true)
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if players and CLIPS.has(file):
		var anim: AnimationPlayer = players[0]
		var clips := {}
		var keys := ["idle", "run", "attack", "hit", "death"]
		for i in keys.size():
			var clip: String = CLIPS[file][i]
			clips[keys[i]] = clip if anim.has_animation(clip) else ""
			if i < 2 and clips[keys[i]] != "":
				anim.get_animation(clip).loop_mode = Animation.LOOP_LINEAR
		root.set_meta("anim", anim)
		root.set_meta("clips", clips)
		root.set_meta("attack", clips.attack)
	return root
