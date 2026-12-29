extends Node3D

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
var anim: AnimationPlayer  # null kung basic shapes ang model
var down := false
var last := Vector3.INF


func setup(id: String, health: float, attack: float, look := {}) -> void:
	model = Models.make(id, look)
	add_child(model)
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


func hurt(damage: float) -> void:
	hp = maxf(hp - damage, 0.0)
	bar.value = hp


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
