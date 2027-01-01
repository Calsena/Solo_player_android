# Low-poly na 3D models na gawa sa basic shapes. Nakaharap sa +Z.
static func part(parent: Node3D, mesh: Mesh, color: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mesh.material = mat
	node.mesh = mesh
	node.position = pos
	node.rotation_degrees = rot
	parent.add_child(node)
	return node


static func ball(radius: float, height := 0.0) -> SphereMesh:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = height if height else radius * 2
	mesh.radial_segments = 16  # 64 ang default, sobra para sa phone
	mesh.rings = 8
	return mesh


static func tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 1
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func eyes(m: Node3D, y: float, z: float) -> void:
	for x in [-0.13, 0.13]:
		part(m, ball(0.06), Color("2b1d1a"), Vector3(x, y, z))


const HAIR_STYLES := ["Short", "Long", "Ponytail"]
const HAIR_COLORS := ["2b1d1a", "7a4a21", "e8d27a", "b5542b", "c8d0e0", "d96aa8"]


static func hair(m: Node3D, style: int, color: Color) -> void:
	part(m, ball(0.38), color, Vector3(0, 1.39, -0.07))
	part(m, ball(0.3, 0.22), color, Vector3(0, 1.57, 0.14))  # bangs
	for x in [-0.34, 0.34]:
		part(m, box(Vector3(0.1, 0.4, 0.2)), color, Vector3(x, 1.3, 0.05))
	if style == 1:
		part(m, box(Vector3(0.62, 0.65, 0.18)), color, Vector3(0, 1.05, -0.3))
	elif style == 2:
		part(m, ball(0.17), color, Vector3(0, 1.4, -0.5))
		part(m, tube(0.12, 0.03, 0.55), color, Vector3(0, 1.1, -0.56))


const ItemData := preload("res://scripts/item_data.gd")
const MALE := preload("res://assets/models/hero_male.glb")
const SwordFit := preload("res://scripts/sword_fit.gd")
const FEMALE_PATH := "res://assets/models/hero_female.glb"  # basic shapes muna kung wala pa
const CLIPS := {
	"apprentice": ["cast", "spell"], "acolyte": ["cast", "spell"], "summoner": ["cast_1", "spell"],
	"fighter": ["punch"], "scout": ["bow", "archery"],
}


# Gamit ng bawat class. Hiwalay ang magulang ng bawat piraso para sumunod sa buto.
static func gear(id: String, main: Color, head: Node3D, right: Node3D, left: Node3D, back: Node3D) -> void:
	if id == "squire":
		part(head, ball(0.33, 0.34), Color("b8c0cc"), Vector3(0, 1.73, -0.04))
		part(right, box(Vector3(0.09, 0.9, 0.04)), Color("dfe5ee"), Vector3(0.45, 1.15, 0.1))
		part(left, box(Vector3(0.08, 0.55, 0.45)), Color("b8c0cc"), Vector3(-0.5, 0.75, 0.1))
	elif id == "apprentice":
		part(head, tube(0.55, 0.55, 0.06), main, Vector3(0, 1.6, 0))
		part(head, tube(0.0, 0.32, 0.6), main, Vector3(0, 1.9, 0))
		part(right, tube(0.04, 0.04, 1.4), Color("8a5a2b"), Vector3(0.46, 0.75, 0.08))
		part(right, ball(0.14), Color("7fe0ff"), Vector3(0.46, 1.55, 0.08))
	elif id == "acolyte":
		var halo := TorusMesh.new()
		halo.inner_radius = 0.2
		halo.outer_radius = 0.27
		part(head, halo, Color("ffd84a"), Vector3(0, 1.92, 0))
		part(right, tube(0.04, 0.04, 0.7), Color("8a5a2b"), Vector3(0.45, 0.95, 0.1))
		part(right, ball(0.13), Color("fff1c4"), Vector3(0.45, 1.35, 0.1))
	elif id == "thief":
		part(head, ball(0.4, 0.36), main.darkened(0.3), Vector3(0, 1.62, -0.04))
		for dagger in [[right, 0.45], [left, -0.45]]:
			part(dagger[0], box(Vector3(0.07, 0.45, 0.03)), Color("dfe5ee"), Vector3(dagger[1], 1.0, 0.1))
	elif id == "fighter":
		part(head, tube(0.39, 0.39, 0.09), Color("c0392b"), Vector3(0, 1.55, -0.04))
		part(right, ball(0.17), Color("c0392b"), Vector3(0.45, 0.75, 0.1))
		part(left, ball(0.17), Color("c0392b"), Vector3(-0.45, 0.75, 0.1))
	elif id == "summoner":
		for x in [-0.22, 0.22]:
			part(head, tube(0.0, 0.09, 0.35), main.darkened(0.4), Vector3(x, 1.85, -0.04), Vector3(0, 0, -x * 100))
		part(left, box(Vector3(0.1, 0.4, 0.3)), Color("8a5a2b"), Vector3(-0.45, 0.75, 0.1))
		part(right, ball(0.15), Color("b58cff"), Vector3(0.45, 0.95, 0.2))
	else:
		part(head, tube(0.0, 0.42, 0.45), main, Vector3(0, 1.72, -0.05))
		part(left, box(Vector3(0.05, 1.1, 0.05)), Color("8a5a2b"), Vector3(0.45, 0.8, 0.15))
		part(back, box(Vector3(0.2, 0.6, 0.2)), Color("8a5a2b"), Vector3(0, 1.0, -0.35), Vector3(0, 0, 30))


# Meshy models: ilagay sa assets/weapons/. Kung wala pa ang file, basic shapes ang gamit.
# pangalan ng gamit -> [file, haba sa laro, hawakan (0 = dulo sa baba, 1 = dulo sa taas)]
const WEAPONS := {
	"Espada": ["sword", 0.9, 0.15], "Shield": ["shield", 0.6, 0.5], "Staff": ["staff", 1.4, 0.4],
	"Pana": ["bow", 1.1, 0.5], "Palaso": ["arrow", 0.7, 0.5], "Rod": ["rod", 0.75, 0.25],
	"Dagger": ["dagger", 0.45, 0.2], "Knuckle": ["knuckle", 0.35, 0.5], "Orb": ["orb", 0.3, 0.5],
	"Grimoire": ["grimoire", 0.4, 0.5],
}


# Kabuuang sukat ng lahat ng mesh sa loob ng node.
static func bounds(node: Node, xform := Transform3D()) -> AABB:
	var out := AABB()
	if node is MeshInstance3D:
		out = xform * node.get_aabb()
	for child in node.get_children():
		var inner := bounds(child, xform * child.transform if child is Node3D else xform)
		if inner.has_surface():
			out = out.merge(inner) if out.has_surface() else inner
	return out


# Ilagay ang GLB sa puntong "grip". false kung wala pang file.
static func glb(parent: Node3D, item: String, grip: Vector3) -> bool:
	if not WEAPONS.has(item):
		return false
	var info: Array = WEAPONS[item]
	var path := "res://assets/weapons/%s.glb" % info[0]
	if not ResourceLoader.exists(path):
		return false
	var mesh: Node3D = load(path).instantiate()
	var area := bounds(mesh, mesh.transform)
	var size: float = info[1] / maxf(area.get_longest_axis_size(), 0.001)
	var hold := area.get_center() + Vector3(0, (info[2] - 0.5) * area.size.y, 0)
	var holder := Node3D.new()
	holder.scale = Vector3.ONE * size
	holder.position = grip - hold * size
	holder.add_child(mesh)
	parent.add_child(holder)
	return true


# Weapon set ng class nang walang katawan, nakagitna at sinukat para sa display.
static func display(id: String) -> Node3D:
	var set_node := Node3D.new()
	var none := Node3D.new()
	var right := set_node
	var left := set_node
	var back := set_node
	var items: Dictionary = ItemData.STARTING[id]
	if glb(set_node, items.get("weapon_r", ""), Vector3(0.3, 0.9, 0)):
		right = none
		if id == "scout":
			back = none
	if glb(set_node, items.get("weapon_l", ""), Vector3(-0.3, 0.9, 0)):
		left = none
	gear(id, HeroData.HEROES[id].color, none, right, left, back)
	none.free()
	var area := bounds(set_node)
	var size := minf(1.3 / maxf(area.size.y, 0.001), 1.1 / maxf(maxf(area.size.x, area.size.z), 0.001))
	set_node.scale = Vector3.ONE * size
	set_node.position = -area.get_center() * size
	var pivot := Node3D.new()
	pivot.add_child(set_node)
	return pivot


# Holder na nakadikit sa buto. Ang puntong "from" (sukat ng lumang model) ay
# mapupunta sa "to" (sukat ng mesh), tapos susunod na sa galaw ng buto.
static func attach(skeleton: Skeleton3D, bone: String, from: Vector3, to: Vector3, size: float, turn := Basis()) -> Node3D:
	var joint := BoneAttachment3D.new()
	joint.bone_name = bone
	skeleton.add_child(joint)
	var holder := Node3D.new()
	var fit := Transform3D(turn.scaled(Vector3.ONE * size), to) * Transform3D(Basis(), -from)
	holder.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * fit
	joint.add_child(holder)
	return holder


# Mesh na may animation. Kalbo ang mesh kaya hiwalay pa rin ang buhok.
static func rigged(scene: PackedScene, id: String, look: Dictionary) -> Node3D:
	var m := Node3D.new()
	var body := scene.instantiate()
	m.add_child(body)
	var skeleton: Skeleton3D = body.find_children("*", "Skeleton3D", true, false)[0]
	var head := attach(skeleton, "mixamorig_Head", Vector3(0, 1.33, 0), Vector3(0, 1.43, 0), 0.75)
	hair(head, look.get("style", 0), Color(HAIR_COLORS[look.get("color", 1)]))
	var hand_r := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_RightHand")).origin
	var hand_l := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_LeftHand")).origin
	var right_from := Vector3(0.46, 0.75, 0.08)
	var turn := Basis()
	if id == "squire":
		right_from = Vector3(0.45, 0.75, 0.1)
	var left_from := Vector3(-0.5, 0.75, 0.1) if id == "squire" else Vector3(0.45, 0.8, 0.15)
	var left_turn := Basis()
	if id in ["acolyte", "thief", "fighter", "summoner"]:
		right_from = Vector3(0.45, 0.75, 0.1)
		left_from = Vector3(-0.45, 0.75, 0.1)
		if id == "thief":
			turn = Basis(Vector3.RIGHT, PI / 2)
			left_turn = turn
	var right_bone := "mixamorig_RightHand"
	var left_bone := "mixamorig_LeftHand"
	if id == "squire":  # espada sa kamao, shield sa bisig
		var blade: Array = SwordFit.sword(skeleton)
		var guard: Array = SwordFit.shield(skeleton)
		hand_r = blade[0]
		turn = blade[1]
		hand_l = guard[0]
		left_turn = guard[1]
		left_bone = "mixamorig_LeftForeArm"
	var right := attach(skeleton, right_bone, right_from, hand_r, 0.75, turn)
	var left := attach(skeleton, left_bone, left_from, hand_l, 0.75, left_turn)
	var back := attach(skeleton, "mixamorig_Spine2", Vector3(0, 1.0, -0.35), Vector3(0, 0.95, -0.22), 0.75)
	m.set_meta("weapons", [right, left, back])  # itinatago habang may job
	# Weapon lang ang suot sa panimula. Walang sumbrero hangga't walang helmet.
	var worn: Dictionary = look.get("equip", ItemData.STARTING[id])
	var none := Node3D.new()  # saluhan ng mga pirasong hindi suot
	var held := right if worn.has("weapon_r") else none
	var off := left if worn.has("weapon_l") else none
	var quiver := back if worn.has("weapon_r") else none
	# Kapag may Meshy model na, iyon ang hawak imbes na basic shape.
	if held != none:
		if id == "scout":
			if glb(back, worn.weapon_r, Vector3(0, 1.0, -0.35)):
				quiver = none
		elif glb(right, worn.weapon_r, right_from):
			held = none
	if off != none and glb(left, worn.weapon_l, left_from):
		off = none
	gear(id, HeroData.HEROES[id].color, none, held, off, quiver)
	none.free()

	var anim: AnimationPlayer = body.find_children("*", "AnimationPlayer", true, false)[0]
	# Kung walang "cast" ang mesh, hiramin sa lalaki (pareho ang mga buto).
	if not anim.has_animation("cast"):
		var donor := MALE.instantiate()
		var source: AnimationPlayer = donor.find_children("*", "AnimationPlayer", true, false)[0]
		anim.get_animation_library("").add_animation("cast", source.get_animation("cast").duplicate())
		donor.free()
	for n in ["Idle_4", "Running"]:
		anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
	# Unang animation na may ganitong salita sa pangalan; kung wala, saksak.
	var attack := "Thrust_Slash"
	for n in anim.get_animation_list():
		if CLIPS.get(id, []).any(func(word): return n.to_lower().contains(word)):
			attack = n
			break
	if id == "squire":
		SwordFit.add_slash(anim, skeleton)
		attack = SwordFit.SLASH
	m.set_meta("attack", attack)
	# Umaabante ang atake; pinapanatili sa pwesto dahil code ang nagpapagalaw.
	var slash := anim.get_animation(attack)
	var rest := skeleton.get_bone_rest(skeleton.find_bone("mixamorig_Hips")).origin
	for t in slash.get_track_count():
		if slash.track_get_type(t) == Animation.TYPE_POSITION_3D and str(slash.track_get_path(t)).ends_with("Hips"):
			for k in slash.track_get_key_count(t):
				var p: Vector3 = slash.track_get_key_value(t, k)
				slash.track_set_key_value(t, k, Vector3(rest.x, p.y, rest.z))
	anim.playback_default_blend_time = 0.15
	anim.autoplay = "Idle_4"
	m.set_meta("anim", anim)
	return m


# look = {"female": bool, "style": int, "color": int}
static func make(id: String, look := {}) -> Node3D:
	if look.has("glb"):
		return load("res://scripts/boss_model.gd").make(look.glb)
	if look.has("shape"):
		return creature(look)
	if HeroData.HEROES.has(id):
		if not look.get("female"):
			return rigged(MALE, id, look)
		if ResourceLoader.exists(FEMALE_PATH):
			return rigged(load(FEMALE_PATH), id, look)
	var m := Node3D.new()
	if HeroData.HEROES.has(id):
		var main: Color = HeroData.HEROES[id].color
		var skin := Color("f4c7a1")
		for x in [-0.14, 0.14]:
			part(m, tube(0.1, 0.1, 0.4), main.darkened(0.45), Vector3(x, 0.2, 0))
		part(m, tube(0.22, 0.48 if look.get("female") else 0.36, 0.6), main, Vector3(0, 0.7, 0))
		for x in [-0.38, 0.38]:
			part(m, ball(0.1), skin, Vector3(x, 0.7, 0.05))
		part(m, ball(0.36), skin, Vector3(0, 1.33, 0))
		eyes(m, 1.33, 0.34)
		hair(m, look.get("style", 0), Color(HAIR_COLORS[look.get("color", 1)]))
		gear(id, main, m, m, m, m)
	elif id == "Slime":
		part(m, ball(0.55, 0.85), Color("7fd36b"), Vector3(0, 0.4, 0))
		eyes(m, 0.5, 0.52)
	elif id == "Mushroom":
		part(m, tube(0.25, 0.3, 0.6), Color("f1e3c6"), Vector3(0, 0.3, 0))
		part(m, ball(0.6, 0.65), Color("d9574a"), Vector3(0, 0.82, 0))
		eyes(m, 0.35, 0.3)
	else:
		var fur := Color("9a9fb0")
		part(m, box(Vector3(0.55, 0.45, 0.9)), fur, Vector3(0, 0.55, -0.15))
		part(m, ball(0.32), fur, Vector3(0, 0.85, 0.4))
		for x in [-0.18, 0.18]:
			part(m, tube(0.0, 0.11, 0.25), fur, Vector3(x, 1.2, 0.35))
			for z in [-0.45, 0.15]:
				part(m, tube(0.08, 0.08, 0.35), fur.darkened(0.3), Vector3(x, 0.18, z))
		eyes(m, 0.92, 0.69)
	return m


# Simpleng hugis ng mga mob. Nasa loob na node ang laki para hindi mabura ng flinch.
static func creature(look: Dictionary) -> Node3D:
	var root := Node3D.new()
	var m := Node3D.new()
	root.add_child(m)
	m.scale = Vector3.ONE * (1.7 if look.boss else 1.0)
	var c: Color = look.color
	var dark := c.darkened(0.35)
	match look.shape:
		"slime":
			part(m, ball(0.55, 0.85), c, Vector3(0, 0.4, 0))
			eyes(m, 0.5, 0.52)
		"shroom":
			part(m, tube(0.25, 0.3, 0.6), Color("f1e3c6"), Vector3(0, 0.3, 0))
			part(m, ball(0.6, 0.65), c, Vector3(0, 0.82, 0))
			eyes(m, 0.35, 0.3)
		"flyer":
			part(m, ball(0.32), c, Vector3(0, 1.0, 0))
			for x in [-0.55, 0.55]:
				part(m, box(Vector3(0.6, 0.06, 0.35)), dark, Vector3(x, 1.1, 0))
			eyes(m, 1.05, 0.31)
		"humanoid", "golem":
			var wide := 0.4 if look.shape == "golem" else 0.26
			for x in [-0.15, 0.15]:
				part(m, tube(0.1, 0.1, 0.4), dark, Vector3(x, 0.2, 0))
			part(m, tube(wide * 0.8, wide, 0.6), c, Vector3(0, 0.7, 0))
			for x in [-wide - 0.12, wide + 0.12]:
				part(m, ball(wide * 0.5), dark, Vector3(x, 0.7, 0))
			part(m, ball(0.32), c, Vector3(0, 1.28, 0))
			eyes(m, 1.3, 0.3)
		"tree", "cactus":
			part(m, tube(0.2, 0.3, 0.9), c if look.shape == "cactus" else Color("6e5236"), Vector3(0, 0.45, 0))
			if look.shape == "tree":
				part(m, ball(0.55), c, Vector3(0, 1.25, 0))
			else:
				for x in [-0.34, 0.34]:
					part(m, tube(0.1, 0.1, 0.45), c, Vector3(x, 0.7, 0))
			eyes(m, 0.6, 0.27)
		_:  # apat na paa: wolf, rat, boar, hare, lizard, frog, scorpion, hydra
			var low: bool = look.shape in ["lizard", "frog", "scorpion", "rat"]
			var y := 0.35 if low else 0.55
			part(m, box(Vector3(0.55, 0.4, 0.9)), c, Vector3(0, y, -0.15))
			for x in [-0.2, 0.2]:
				for z in [-0.45, 0.15]:
					part(m, tube(0.08, 0.08, y - 0.15), dark, Vector3(x, (y - 0.15) / 2, z))
			if look.shape == "hydra":
				for x in [-0.35, 0.0, 0.35]:
					part(m, ball(0.22), c, Vector3(x, y + 0.65 - absf(x) * 0.4, 0.45))
					part(m, tube(0.08, 0.1, 0.5), dark, Vector3(x * 0.6, y + 0.3, 0.3))
			else:
				part(m, ball(0.3), c, Vector3(0, y + 0.28, 0.4))
				eyes(m, y + 0.35, 0.68)
			if look.shape in ["wolf", "rat", "hare"]:
				for x in [-0.17, 0.17]:
					part(m, tube(0.0, 0.1, 0.55 if look.shape == "hare" else 0.25), c, Vector3(x, y + 0.65, 0.35))
			if look.shape == "boar":
				for x in [-0.16, 0.16]:
					part(m, tube(0.0, 0.06, 0.28), Color("fff4d6"), Vector3(x, y + 0.2, 0.68))
			if look.shape == "scorpion":
				part(m, tube(0.08, 0.13, 0.6), dark, Vector3(0, y + 0.35, -0.6))
				part(m, ball(0.14), c, Vector3(0, y + 0.7, -0.55))
	return root
