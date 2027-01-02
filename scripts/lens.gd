# FILE: lens.gd
# PURPOSE: "Magnifying glass" na lumalabas kapag natatakpan ang hero, para makita pa rin siya.
# DEPENDS: battle.gd, obstacles.gd, decor.gd (layer 2 ang palamuti)
# VERSION: v1 | 2027-01-02 | bago
extends CanvasLayer

# ===== Pang-balance =====
const DIAMETER := 170.0  # laki ng bilog sa screen
const ZOOM := 1.3  # gaano kalaki ang nasa loob
const HOLD := 0.25  # segundo bago mawala (iwas kurap)
const HIDDEN_LAYER := 2  # palamuting hindi kita sa loob ng lens

var battle: Node
var view := SubViewport.new()
var eye := Camera3D.new()
var glass := TextureRect.new()
var left := 0.0


func _ready() -> void:
	layer = 0  # sa ilalim ng mga button at frame
	view.size = Vector2i(256, 256)
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.world_3d = battle.get_viewport().find_world_3d()
	add_child(view)
	eye.cull_mask = 0xFFFFF & ~HIDDEN_LAYER  # walang puno at bato: kita ang hero at mga mob
	view.add_child(eye)
	eye.current = true
	var shader := Shader.new()
	shader.code = """shader_type canvas_item;
void fragment() {
	float d = length(UV - vec2(0.5));
	if (d > 0.5) {
		discard;
	}
	vec4 seen = texture(TEXTURE, UV);
	COLOR = d > 0.47 ? vec4(0.90, 0.76, 0.42, 1.0) : (d > 0.455 ? vec4(0.08, 0.06, 0.04, 1.0) : vec4(seen.rgb, 1.0));
}"""
	var paint := ShaderMaterial.new()
	paint.shader = shader
	glass.material = paint
	glass.texture = view.get_texture()
	glass.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	glass.size = Vector2.ONE * DIAMETER
	glass.mouse_filter = Control.MOUSE_FILTER_IGNORE  # tumatagos ang tap
	glass.visible = false
	add_child(glass)


func _process(delta: float) -> void:
	var camera: Camera3D = battle.camera
	var chest: Vector3 = battle.hero.position + Vector3(0, 1.0, 0)
	if not battle.cinema and battle.hero.hp > 0 and battle.obstacles.blocks_view(camera.global_position, chest):
		left = HOLD
	else:
		left -= delta
	var shown := left > 0.0
	glass.visible = shown
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if shown else SubViewport.UPDATE_DISABLED
	if not shown:
		return
	eye.global_position = camera.global_position
	eye.look_at(chest)
	var tall := get_viewport().get_visible_rect().size.y
	eye.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov * 0.5)) * DIAMETER / tall / ZOOM))
	glass.position = camera.unproject_position(chest) - glass.size / 2.0
