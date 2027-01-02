# FILE: loading.gd
# PURPOSE: "Loading" na takip habang binubuo ang mapa, para hindi mukhang nag-hang ang laro.
# DEPENDS: battle.gd (chunks_left)
# VERSION: v1 | 2027-01-02 | bago

extends CanvasLayer

const NODE_NAME := "LoadingScreen"
const SELF_PATH := "res://scripts/loading.gd"
const TIPS := [
	"Boss levels far above yours can defeat you in one hit.",
	"Repair your gear at the Forge before it breaks.",
	"Stamina refills based on server time.",
	"Tamed pets can learn and enhance skills.",
]
const SETTLE := 4  # frame na hihintayin matapos mabuo, bago alisin ang takip
const TIMEOUT := 25.0  # segundo: aalis kahit ano ang mangyari

var next := ""  # scene na bubuksan; "" = i-reload ang kasalukuyan
var old: Node
var started := false
var settled := 0
var waited := 0.0
var shown := 0.0  # porsiyento na nakikita (0..1)
var bar: ProgressBar
var text: Label
var cover: ColorRect


# Ipakita ang takip, saka buksan ang scene.
static func go(tree: SceneTree, scene := "") -> void:
	if tree.root.has_node(NODE_NAME):
		return
	var screen: Node = (load(SELF_PATH) as GDScript).new()
	screen.name = NODE_NAME
	screen.set("next", scene)
	if tree.current_scene:  # huwag nang gumalaw o mag-save ang lumang scene
		tree.current_scene.process_mode = Node.PROCESS_MODE_DISABLED
	tree.root.add_child(screen)


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	cover = ColorRect.new()
	cover.color = Color("0d1120")
	add_child(cover)
	cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	cover.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 18)
	center.add_child(column)
	_line(column, "LOADING", 44, Color("ffd76a"))
	bar = ProgressBar.new()
	bar.custom_minimum_size = Vector2(520, 22)
	bar.show_percentage = false
	bar.max_value = 1.0
	bar.step = 0.0
	var back := StyleBoxFlat.new()
	back.bg_color = Color("232a42")
	back.set_corner_radius_all(11)
	var fill := back.duplicate() as StyleBoxFlat
	fill.bg_color = Color("f2b233")
	bar.add_theme_stylebox_override("background", back)
	bar.add_theme_stylebox_override("fill", fill)
	column.add_child(bar)
	text = _line(column, "Preparing...", 20, Color("c9d2ee"))
	_line(column, "Tip: " + TIPS[randi() % TIPS.size()], 18, Color("8b95b8"))
	_start()


func _line(parent: Node, words: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	parent.add_child(label)
	return label


func _start() -> void:
	# Dalawang frame muna para maiguhit ang takip bago ang mabigat na pag-load.
	await get_tree().process_frame
	await get_tree().process_frame
	old = get_tree().current_scene
	if next.is_empty():
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(next)
	started = true


func _process(delta: float) -> void:
	if not started:
		return
	waited += delta
	var scene := get_tree().current_scene
	var ready_now := scene != null and scene != old and scene.is_node_ready()
	var target := 0.3
	if ready_now:
		var left := 0
		var total := 1
		if scene.has_method("chunks_left"):
			left = scene.chunks_left()
			total = maxi(scene.chunk_total, 1)
		target = 0.3 + 0.7 * (1.0 - clampf(float(left) / total, 0.0, 1.0))
		settled = settled + 1 if left == 0 else 0
		text.text = "Building the world..." if left > 0 else "Almost ready..."
	shown = move_toward(shown, target, delta * 2.5)
	bar.value = shown
	if settled >= SETTLE or waited >= TIMEOUT:
		set_process(false)
		bar.value = 1.0
		var fade := create_tween()
		fade.tween_property(cover, "modulate:a", 0.0, 0.25)
		fade.tween_callback(queue_free)
