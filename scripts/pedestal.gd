# FILE: pedestal.gd
# PURPOSE: Pedestal at background ng character sa loob ng slot card.
# DEPENDS: models.gd
# VERSION: v2 | 2026-12-29 | pedestal.glb

const Models := preload("res://scripts/models.gd")
const MODEL_PATH := "res://assets/props/pedestal.glb"
const WIDTH := 1.1
const HEIGHT := 0.24  # pinakamataas, para hindi maputol sa baba


# Tawagin pagkatapos mailagay ang character sa stage.
# Puwedeng palitan ang background: assets/backgrounds/<class id>.png
static func add(card: Control, stage: Node, camera: Camera3D, id: String) -> void:
	var color: Color = HeroData.HEROES[id].color
	var base := Node3D.new()
	stage.add_child(base)
	# Parehong model ng pedestal sa pagpili ng hero; ang ibabaw ay nasa y = 0 (paa).
	var mesh: Node3D = load(MODEL_PATH).instantiate()
	var area := Models.bounds(mesh, mesh.transform)
	var size := WIDTH / maxf(maxf(area.size.x, area.size.z), 0.001)
	var fit := Vector3(size, minf(size, HEIGHT / maxf(area.size.y, 0.001)), size)
	var top := Vector3(area.get_center().x, area.end.y, area.get_center().z)
	var holder := Node3D.new()
	holder.scale = fit
	holder.position = -top * fit
	holder.add_child(mesh)
	stage.add_child(holder)

	# Iniatras ang camera para kasya ang pedestal.
	camera.look_at_from_position(Vector3(0, 1.45, 3.75), Vector3(0, 0.73, 0))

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
