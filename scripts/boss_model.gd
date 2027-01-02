# FILE: boss_model.gd
# PURPOSE: GLB ng boss: pili ng model, sukat, at pangalan ng mga clip. "" = walang clip, code ang gagalaw.
extends RefCounted

const HEIGHT := 1.1  # taas bago i-multiply sa tier.size
const LONG_MAX := 1.8  # walang buto at pahaba (buwaya, butiki): hanggang ganitong beses lang ng taas ang haba
const DIR := "res://assets/mobs/models/%s.glb"
# Salitang hahanapin sa pangalan ng clip; kaya kahit anong bagong GLB ay gagana.
const KEYS := {"idle": ["idle"], "run": ["running", "dog_run"], "attack": ["slash", "kick", "cast", "attack", "hook", "slam", "push"], "hit": ["reaction"], "death": ["dead", "death", "dying", "fall"]}
const SHAPES := {"wolf": "wolf", "boar": "wild_boar", "tree": "treant", "slime": "slime"}


# Aling model ang bagay sa mob na ito; "" = basic shape pa rin.
static func pick(info: Dictionary, title := "") -> String:
	var own := title.to_lower().replace(" ", "_")  # hal. "Elder Snow Wolf" -> elder_snow_wolf.glb
	if own and ResourceLoader.exists(DIR % own):
		return own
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
		high = maxf(box.end.y, low + maxf(box.size.x, box.size.z) / LONG_MAX)
	var size := HEIGHT / maxf(high - low, 0.001)
	var fit := Node3D.new()
	fit.scale = Vector3.ONE * size
	fit.position.y = -low * size
	fit.add_child(body)
	holder.add_child(fit)
	root.set_meta("glb", true)
	var players := body.find_children("*", "AnimationPlayer", true, false)
	if players:
		var anim: AnimationPlayer = players[0]
		var clips := {}
		for key in KEYS:
			clips[key] = _find(anim, key)
			if key in ["idle", "run"] and clips[key] != "":
				anim.get_animation(clips[key]).loop_mode = Animation.LOOP_LINEAR
		root.set_meta("anim", anim)
		root.set_meta("clips", clips)
		root.set_meta("attack", clips.attack)
	return root


static func _find(anim: AnimationPlayer, key: String) -> String:
	for word in KEYS[key]:
		for clip in anim.get_animation_list():
			# Ang "..._Reaction" ay pang-hit lang, hindi atake.
			if clip.to_lower().contains(word) and (key == "hit" or not clip.contains("Reaction")):
				return clip
	return ""
