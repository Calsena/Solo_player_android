extends CharacterBody3D
# VERSION: v3 | 2026-12-30 | HP (pula) at SP (asul) sa itaas ng ulo

const BODY_RADIUS := 0.35

const Models := preload("res://scripts/models.gd")

const HERO_ATTACK := 0.6  # haba ng atake ng player
const SWING_DONE := 0.55  # bahagi ng animation: tapos na ang tama

var hp := 1.0
var max_hp := 1.0
var atk := 1.0
var pdef := 0.0  # depensa ng mob; sa hero, nasa battle.derived
var mdef := 0.0
var cooldown := 0.0
var exp_reward := 0
var angry := false
var fx := {}  # mga status (mob_skills.gd): stun, poison, guard, atbp.
var shield := {}  # hero lang: {left} ng Shield Potion, unang nababawasan bago ang HP
var skills := {}  # mob lang: {p: [passive], a: [active], u: ultimate}
var foe := "hero"  # sino ang hinahabol ng mob: "hero" o "pet"
var model: Node3D
var bar := ProgressBar.new()
var sp := 100.0
var sp_bar := ProgressBar.new()  # anak ng bar, kaya sabay silang gumagalaw at nabubura
var anim: AnimationPlayer  # null kung basic shapes ang model
var down := false
var clips := {"idle": "Idle_4", "run": "Running", "hit": "Hit_Reaction_1", "death": "Fall_Dead_from_Abdominal_Injury"}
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
		clips = model.get_meta("clips", clips)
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
	if damage < 0 and fx.has("curse"):  # kalahati ang heal
		damage *= 0.5
	if damage > 0 and not shield.is_empty():
		var blocked := minf(shield.left, damage)
		shield.left -= blocked
		damage -= blocked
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
		# Tapusin muna ang hiwa; pagkatama, puwede nang putulin ng paglalakad.
		if anim.current_animation != model.get_meta("attack") or anim.current_animation_position > anim.current_animation_length * SWING_DONE:
			if clips.run != "":
				anim.play(clips.run)
	elif anim.current_animation in ["", clips.run]:
		if clips.idle != "":
			anim.play(clips.idle)
		elif anim.is_playing() and anim.current_animation == clips.run:
			anim.stop()


func attack() -> void:
	anim.stop()
	var clip: String = model.get_meta("attack")
	var time := HERO_ATTACK if model.has_meta("weapons") else 1.0  # segundo
	anim.play(clip, -1, anim.get_animation(clip).length / time)


func cast() -> void:
	if anim and model.get_meta("attack") != "":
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
	if anim and model.get_meta("attack") != "":
		attack()
		return
	var forward := Vector3(sin(model.rotation.y), 0, cos(model.rotation.y))
	var tween := model.create_tween()
	tween.tween_property(model, "position", forward * distance, 0.1)
	tween.tween_property(model, "position", Vector3.ZERO, 0.15)


# Pagkamatay ng boss: death clip kung meron, kung wala ay tutumba. Ibinabalik kung ilang segundo.
func die() -> float:
	down = true
	if anim and clips.death != "":
		anim.play(clips.death, -1, 1.3)
		return anim.get_animation(clips.death).length / 1.3
	if anim:
		anim.stop()
	model.create_tween().tween_property(model, "rotation:z", PI / 2, 0.5)
	return 0.8


func flinch() -> void:
	if anim and clips.hit != "":
		if anim.current_animation != model.get_meta("attack"):
			anim.play(clips.hit, -1, 2.0)
		return
	model.scale = Vector3(1.3, 0.7, 1.3)
	model.create_tween().tween_property(model, "scale", Vector3.ONE, 0.2)
