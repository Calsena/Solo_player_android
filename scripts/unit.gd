extends CharacterBody3D
# VERSION: v3 | 2026-12-30 | HP (pula) at SP (asul) sa itaas ng ulo

const BODY_RADIUS := 0.35

const Models := preload("res://scripts/models.gd")

var hp := 1.0
var max_hp := 1.0
var atk := 1.0
var pdef := 0.0  # depensa ng mob; sa hero, nasa battle.derived
var mdef := 0.0
var cooldown := 0.0
var exp_reward := 0
var angry := false
var model: Node3D
var bar := ProgressBar.new()
var sp := 100.0
var sp_bar := ProgressBar.new()  # anak ng bar, kaya sabay silang gumagalaw at nabubura
var anim: AnimationPlayer  # null kung basic shapes ang model
var down := false
var last := Vector3.INF


func setup(id: String, health: float, attack: float, look := {}) -> void:
	model = Models.make(id, look)
	add_child(model)
	motion_mode = MOTION_MODE_FLOATING  # patag ang mapa, walang gravity
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = BODY_RADIUS
	capsule.height = 1.4
	shape.shape = capsule
	shape.position.y = 0.7
	add_child(shape)
	if model.has_meta("anim"):
		anim = model.get_meta("anim")
	max_hp = health
	hp = health
	atk = attack
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.size = Vector2(90, 10)
	bar.position = Vector2(-200, -200)
	bar.max_value = health
	bar.value = health
	_paint(bar, Color("c0504d"))
	sp_bar.show_percentage = false
	sp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sp_bar.position = Vector2(0, 11)
	sp_bar.size = Vector2(90, 6)
	sp_bar.max_value = 100.0
	sp_bar.value = sp
	_paint(sp_bar, Color("4f81bd"))
	bar.add_child(sp_bar)


func _paint(target: ProgressBar, color: Color) -> void:
	for part in [["background", Color(0, 0, 0, 0.6)], ["fill", color]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		target.add_theme_stylebox_override(part[0], style)


func hurt(damage: float) -> void:
	hp = maxf(hp - damage, 0.0)
	bar.value = hp
	if hp <= 0:
		collision_layer = 0  # puwedeng daanan ang patay


# Lakad papunta sa puntong ito; umiikot sa katawang nakaharang. True kung may nabangga.
func step_to(point: Vector3) -> bool:
	var motion := point - position
	motion.y = 0.0
	var hit := move_and_collide(motion)
	if hit:
		var rest := hit.get_remainder()
		var slid := rest.slide(hit.get_normal())
		if slid.length() < rest.length() * 0.2:  # harapang bangga: tumabi
			slid = hit.get_normal().cross(Vector3.UP) * rest.length()
		move_and_collide(slid)
	position.y = 0.0
	return hit != null


func face(point: Vector3) -> void:
	var dir := point - position
	model.rotation.y = atan2(dir.x, dir.z)


# Takbo kapag gumagalaw, idle kapag nakahinto at walang ibang animation.
func _process(_delta: float) -> void:
	if not anim:
		return
	var moved := last != Vector3.INF and position.distance_to(last) > 0.001
	last = position
	if down:
		return
	if moved:
		if anim.current_animation != model.get_meta("attack"):  # tapusin muna ang atake
			anim.play("Running")
	elif anim.current_animation in ["", "Running"]:
		anim.play("Idle_4")


func attack() -> void:
	anim.stop()
	var clip: String = model.get_meta("attack")
	anim.play(clip, -1, anim.get_animation(clip).length)  # mga 1 segundo


func cast() -> void:
	if anim:
		attack()
	else:
		flinch()


func fall() -> void:
	down = true
	if anim:
		anim.play("Fall_Dead_from_Abdominal_Injury", -1, 1.3)
	else:
		model.rotation.x = -PI / 2  # nakahiga


func revive() -> void:
	down = false
	collision_layer = 1
	model.rotation.x = 0.0
	if anim:
		anim.play("Idle_4")
		last = Vector3.INF


func lunge(distance: float) -> void:
	if anim:
		attack()
		return
	var forward := Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
	var tween := model.create_tween()
	tween.tween_property(model, "position", forward * distance, 0.1)
	tween.tween_property(model, "position", Vector3.ZERO, 0.15)


func flinch() -> void:
	if anim:
		if anim.current_animation != model.get_meta("attack"):
			anim.play("Hit_Reaction_1", -1, 2.0)
		return
	model.scale = Vector3(1.3, 0.7, 1.3)
	model.create_tween().tween_property(model, "scale", Vector3.ONE, 0.2)
