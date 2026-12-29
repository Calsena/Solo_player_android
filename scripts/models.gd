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
	return mesh


static func tube(top: float, bottom: float, height: float) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = height
	return mesh


static func box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh


static func eyes(m: Node3D, y: float, z: float) -> void:
	for x in [-0.13, 0.13]:
		part(m, ball(0.06), Color("2b1d1a"), Vector3(x, y, z))


const HAIR_STYLES := ["Maikli", "Mahaba", "Ponytail"]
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


# look = {"female": bool, "style": int, "color": int}
static func make(id: String, look := {}) -> Node3D:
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
		if id == "squire":
			part(m, ball(0.33, 0.34), Color("b8c0cc"), Vector3(0, 1.73, -0.04))
			part(m, box(Vector3(0.09, 0.9, 0.04)), Color("dfe5ee"), Vector3(0.45, 1.15, 0.1))
			part(m, box(Vector3(0.08, 0.55, 0.45)), Color("b8c0cc"), Vector3(-0.5, 0.75, 0.1))
		elif id == "apprentice":
			part(m, tube(0.55, 0.55, 0.06), main, Vector3(0, 1.6, 0))
			part(m, tube(0.0, 0.32, 0.6), main, Vector3(0, 1.9, 0))
			part(m, tube(0.04, 0.04, 1.4), Color("8a5a2b"), Vector3(0.46, 0.75, 0.08))
			part(m, ball(0.14), Color("7fe0ff"), Vector3(0.46, 1.55, 0.08))
		else:
			part(m, tube(0.0, 0.42, 0.45), main, Vector3(0, 1.72, -0.05))
			part(m, box(Vector3(0.05, 1.1, 0.05)), Color("8a5a2b"), Vector3(0.45, 0.8, 0.15))
			part(m, box(Vector3(0.2, 0.6, 0.2)), Color("8a5a2b"), Vector3(0, 1.0, -0.35), Vector3(0, 0, 30))
	elif id == "Slime":
		part(m, ball(0.55, 0.85), Color("7fd36b"), Vector3(0, 0.4, 0))
		eyes(m, 0.5, 0.52)
	elif id == "Kabute":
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
