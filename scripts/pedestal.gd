# FILE: pedestal.gd
# PURPOSE: Pedestal at background ng character sa loob ng slot card.
# DEPENDS: models.gd
# VERSION: v1 | 2026-12-29 | bago

const Models := preload("res://scripts/models.gd")


# Tawagin pagkatapos mailagay ang character sa stage.
# Puwedeng palitan ang background: assets/backgrounds/<class id>.png
static func add(card: Control, stage: Node, camera: Camera3D, id: String) -> void:
	var color: Color = HeroData.HEROES[id].color
	var base := Node3D.new()
	stage.add_child(base)
	# Ang paa ng character ay nasa y = 0, kaya pababa ang pedestal.
	Models.part(base, Models.tube(0.48, 0.52, 0.08), Color("8b93a8"), Vector3(0, -0.04, 0))
	Models.part(base, Models.tube(0.52, 0.58, 0.12), Color("4a5169"), Vector3(0, -0.14, 0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.40
	ring.outer_radius = 0.44
	var glow := Models.part(base, ring, color, Vector3.ZERO)
	glow.scale.y = 0.3
	glow.mesh.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	# Iniatras ang camera para kasya ang pedestal.
	camera.look_at_from_position(Vector3(0, 1.45, 3.7), Vector3(0, 0.75, 0))

	var back := TextureRect.new()
	back.texture = _background(id, color)
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(back)
	card.move_child(back, 0)  # nasa likod ng character at ng text
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 6)


# Sariling larawan kung meron; kung wala, liwanag na kakulay ng class.
static func _background(id: String, color: Color) -> Texture2D:
	var path := "res://assets/backgrounds/%s.png" % id
	if ResourceLoader.exists(path):
		return load(path)
	var gradient := Gradient.new()
	gradient.set_color(0, Color("23273a").lerp(color, 0.45))
	gradient.set_color(1, Color("23273a"))
	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.42)
	texture.fill_to = Vector2(1.0, 0.42)
	return texture
