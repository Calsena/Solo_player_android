# FILE: player_attack.gd
# PURPOSE: Atake ng player: basic attack, projectile, skill at spirit.
# DEPENDS: unit.gd, hero_data.gd
# VERSION: v3 | 2026-12-30 | sumasabay ang pet sa inatake ng player
extends RefCounted

const MobSkills := preload("res://scripts/mob_skills.gd")
const Unit := preload("res://scripts/unit.gd")
const StatData := preload("res://scripts/stat_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const SkillData := preload("res://scripts/skill_data.gd")

# Isang mob lang ang tinatamaan ng skill at splash. false = ibalik ang AoE sa susunod na update.
const SINGLE_TARGET := true

var battle: Node
var spirit: Node3D  # tawag ng Summoner
var spirit_time := 0.0
var spirit_wait := 0.0


func _init(owner: Node) -> void:
	battle = owner


# Pagpili ng target at basic attack; "stick" = galaw ng joystick.
func turn(delta: float, stick: Vector2) -> void:
	var hunting: bool = battle.hunt.kind != ""
	# Defend (AUTO o hawak ang button): puntahan ang nananakot, maliban kung may sariling pinindot na target.
	var guard: bool = battle.defend or battle.controls.defending
	var threat: Unit = _threat() if guard else null
	if is_instance_valid(battle.locked) and battle.locked.hp > 0:
		battle.target = battle.locked
	elif threat and (not is_instance_valid(battle.target) or battle.target.hp <= 0 or not (_threatens(battle.target) or is_same(battle.target, battle.tapped))):
		battle.target = threat
	if not is_instance_valid(battle.target) or battle.target.hp <= 0 or not (battle.hunt.allows(battle.target) or (guard and _threatens(battle.target)) or is_same(battle.target, battle.locked)):
		battle.target = null
		battle.blocked_note -= delta
		if battle.auto or battle.controls.attacking or hunting:
			var too_high := false
			for mob in battle.mobs:
				if not battle.hunt.allows(mob):
					continue
				# Auto: hanggang level ng hero lang; may Auto Hunt pass para sa mas mataas.
				if not battle.controls.attacking and not mob.angry and int(mob.get_meta("level", 1)) > battle.level + battle.auto_reach():
					too_high = true
					continue
				# Hindi kusang dadayo sa malayong mob maliban kung may piniling target.
				if not hunting and not battle._near(mob.position):
					continue
				# Hayaan sa pet ang mob na siya ang hinahabol.
				if mob.angry and mob.foe == "pet" and not battle.controls.attacking:
					continue
				# Hindi kusang susugod sa tahimik na boss; kailangan siyang pindutin o siya ang lumusob.
				if mob.has_meta("tier") and not mob.angry and not battle.controls.attacking:
					continue
				# Auto sa Earth: sa zone lang ng hero (o mob na umaatake) para hindi lumipat ng zone.
				if not hunting and battle.world == 0 and not battle.controls.attacking and not mob.angry and battle._zone_of(mob.position) != battle._zone_of(battle.hero.position):
					continue
				if not battle.target or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(battle.target.position):
					battle.target = mob
			if too_high and not battle.target and battle.blocked_note <= 0.0:
				battle.blocked_note = 10.0
				battle._popup(battle.hero.position, "Mobs too high for Auto Hunt. See the Diamond Shop", Color("8fe0ff"))
			if hunting and battle.auto and not battle.target and stick == Vector2.ZERO:
				battle.hunt.go_back()
	if not battle.target or not (hunting or battle.auto or battle.controls.attacking or is_same(battle.target, battle.tapped) or (guard and _threatens(battle.target))):
		return
	var style: Dictionary = battle.STYLES[battle.id]
	# Bawal umatake mula sa loob ng graveyard: lalabas muna.
	if battle.hero.position.distance_to(battle.target.position) > style.range or Graveyard.inside(battle, battle.hero.position):
		if stick == Vector2.ZERO:
			battle.hero.face(battle.target.position)
			battle._walk(battle.target.position, delta)
		return
	# AUTO ng skill slot: kusang gumagamit habang lumalaban; ang heal ng Acolyte ay kapag bawas na ang HP.
	if _auto_skill():
		return
	if battle.hero.cooldown > 0:
		return
	battle.hero.cooldown = battle.derived.interval
	battle.wear_gear(true)
	battle.hero.face(battle.target.position)
	if style.range < 2.0:  # melee
		battle.hero.lunge(0.7)
		_strike(battle.target.position, battle.target)
		return
	battle.hero.lunge(-0.2)
	var shot := Node3D.new()
	battle.add_child(shot)
	shot.position = battle.hero.position + Vector3(0, 1.0, 0)
	if battle.id == "apprentice":
		Unit.Models.part(shot, Unit.Models.ball(0.22), Color("ff8a2a"), Vector3.ZERO)
	elif battle.id == "acolyte":
		Unit.Models.part(shot, Unit.Models.ball(0.18), Color("fff1a8"), Vector3.ZERO)
	elif battle.id == "summoner":
		Unit.Models.part(shot, Unit.Models.ball(0.18), Color("b58cff"), Vector3.ZERO)
	else:
		Unit.Models.part(shot, Unit.Models.box(Vector3(0.07, 0.07, 0.7)), Color("fff1c4"), Vector3.ZERO)
		shot.look_at(battle.target.position + Vector3(0, 0.5, 0))
	var tween := shot.create_tween()
	tween.tween_property(shot, "position", battle.target.position + Vector3(0, 0.5, 0), 0.25)
	tween.tween_callback(_strike.bind(battle.target.position, battle.target))
	tween.tween_callback(shot.queue_free)


# Unang slot na naka-AUTO at handa. Ang heal ay kapag bawas na ang HP.
func _auto_skill() -> bool:
	if battle.hero.fx.has("silence"):
		return false
	var slots: Array = battle.skills.slots.active
	for n in slots.size():
		var id: String = slots[n]
		if id == "" or not battle.player_skill_auto[n]:
			continue
		if id == "class":
			if battle.controls.skill_wait <= 0 and battle.sp >= _cost(30) and (battle.id != "acolyte" or battle.hero.hp < battle.hero.max_hp * 0.6) and (battle.id in ["acolyte", "summoner"] or _aim(_radius())):
				skill()
				return true
		elif (SkillData.SKILLS[id].kind != "heal" or battle.hero.hp < battle.hero.max_hp * 0.6) and cast_learned(id):
			return true
	return false


# Skill mula sa Skill Book. "manual" = may paliwanag kapag hindi tumuloy. True kung nagamit.
func cast_learned(id: String, manual := false) -> bool:
	var info: Dictionary = SkillData.SKILLS[id]
	if battle.hero.fx.has("silence"):
		if manual:
			battle._popup(battle.hero.position, "Silenced", Color("9fb0c8"))
		return false
	if battle.hero.hp <= 0 or battle.skills.wait.get(id, 0.0) > 0 or battle.sp < _cost(info.sp):
		return false
	if info.kind == "heal":
		if battle.hero.hp >= battle.hero.max_hp:
			if manual:
				battle._popup(battle.hero.position, "HP is full", Color("9fb0c8"))
			return false
		var heal := minf(battle.hero.max_hp * info.power, battle.hero.max_hp - battle.hero.hp)
		battle.hero.hurt(-heal)
		battle._popup(battle.hero.position, "+%d" % int(heal), Color("7dff8a"))
		battle.hero.cast()
		battle._refresh()
	else:
		var aim: Unit = _aim(_radius())
		if not aim:
			if manual:
				battle._popup(battle.hero.position, "No target", Color("9fb0c8"))
			return false
		battle.hero.face(aim.position)
		battle.hero.cast()
		battle.pet.assist(aim)
		_hit(aim, info.power, true)
	battle.sp -= _cost(info.sp)
	battle.skills.wait[id] = info.cd * (1.0 - battle.derived.cdr)
	return true


# Malakas na atake sa lahat ng mob sa paligid; 6 seconds ang cooldown, bawas ng CDR.
func skill() -> void:
	if battle.hero.fx.has("silence"):
		battle._popup(battle.hero.position, "Silenced", Color("9fb0c8"))
		return
	var radius := _radius()
	var aim: Unit = _aim(radius)
	if SINGLE_TARGET and not aim and not battle.id in ["acolyte", "summoner"]:
		battle._popup(battle.hero.position, "No target", Color("9fb0c8"))
		return  # walang bawas na SP at cooldown
	battle.controls.skill_wait = 6.0 * (1.0 - battle.derived.cdr)
	battle.sp -= _cost(30)
	battle.hero.cast()
	if battle.id == "acolyte":  # heal sa halip na atake
		var heal := minf(battle.hero.max_hp * 0.4, battle.hero.max_hp - battle.hero.hp)
		battle.hero.hurt(-heal)
		battle.hero.hp = minf(battle.hero.hp, battle.hero.max_hp)
		battle._popup(battle.hero.position, "+%d" % int(heal), Color("7dff8a"))
		battle._refresh()
		return
	if battle.id == "summoner":
		_summon()
		return
	_blast(battle.hero.position, radius)
	for mob in battle.mobs.duplicate():
		if is_same(mob, aim) if SINGLE_TARGET else battle.hero.position.distance_to(mob.position) < radius:
			battle.pet.assist(mob)
			_hit(mob, 2.5, true)


# SP cost pagkatapos ng Thrift.
func _cost(sp: float) -> float:
	return sp * (1.0 - battle.bonus("thrift"))


func _radius() -> float:
	return 2.5 if battle.STYLES[battle.id].range < 2.0 else 5.0


# Ang tina-target kung abot; kung wala, ang pinakamalapit na puwedeng tamaan.
func _aim(radius: float) -> Unit:
	var best: Unit
	if Graveyard.inside(battle, battle.hero.position):
		return best
	for mob in battle.mobs:
		if not battle.hunt.allows(mob) or battle.hero.position.distance_to(mob.position) >= radius:
			continue
		if is_same(mob, battle.target):
			return mob
		if not best or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(best.position):
			best = mob
	return best


# Espiritu na sumusunod at umaatake nang 10 segundo.
func _summon() -> void:
	if not spirit:
		spirit = Node3D.new()
		Unit.Models.part(spirit, Unit.Models.ball(0.3), Color("b58cff"), Vector3.ZERO)
		Unit.Models.eyes(spirit, 0.05, 0.27)
		battle.add_child(spirit)
		spirit.position = battle.hero.position + Vector3(1, 1, 0)
	spirit_time = 10.0


func spirit_turn(delta: float) -> void:
	if not spirit:
		return
	spirit_time -= delta
	if spirit_time <= 0:
		spirit.queue_free()
		spirit = null
		return
	var goal: Vector3 = battle.hero.position + Vector3(1, 1, 0)
	var prey: Unit
	for mob in battle.mobs:
		if battle.hunt.allows(mob) and not Graveyard.inside(battle, battle.hero.position) and battle.hero.position.distance_to(mob.position) < 6.0 and (not prey or spirit.position.distance_to(mob.position) < spirit.position.distance_to(prey.position)):
			prey = mob
	if prey:
		goal = prey.position + Vector3(0, 0.8, 0)
		spirit.rotation.y = atan2(goal.x - spirit.position.x, goal.z - spirit.position.z)
	spirit.position = spirit.position.move_toward(goal, 6.0 * delta)
	spirit_wait -= delta
	if prey and spirit_wait <= 0 and spirit.position.distance_to(goal) < 0.8:
		spirit_wait = 1.0
		_hit(prey, 0.6)


func _blast(center: Vector3, radius: float) -> void:
	var blast := Unit.Models.part(battle, Unit.Models.ball(radius, 0.4), Color("ffb13b"), center + Vector3(0, 0.2, 0))
	blast.scale = Vector3(0.1, 1, 0.1)
	var tween := blast.create_tween()
	tween.tween_property(blast, "scale", Vector3.ONE, 0.2)
	tween.tween_callback(blast.queue_free)


func _strike(center: Vector3, aimed: Variant) -> void:
	var radius: float = battle.STYLES[battle.id].splash
	if radius > 0:
		_blast(center, radius)
	for mob in battle.mobs.duplicate():
		if is_same(mob, aimed) or (not SINGLE_TARGET and center.distance_to(mob.position) < radius):
			battle.pet.assist(mob)
			_hit(mob)


func _hit(mob: Unit, power := 1.0, is_skill := false) -> void:
	mob.foe = "hero"
	mob.angry = true
	if mob.get_meta("level") - battle.level >= battle.MISS_GAP:
		battle._popup(mob.position, "MISS", Color("9fb0c8"))
		return
	if MobSkills.misses(battle.hero.fx):  # paralysis o blind
		battle._popup(mob.position, "MISS", Color("9fb0c8"))
		return
	var magic: bool = battle.STYLES[battle.id].stat == "INT"
	var dealt := StatData.damage(battle.hero.atk * power, mob.mdef if magic else mob.pdef, battle.derived.mpen if magic else battle.derived.ppen)
	var crit: bool = randf() < (battle.derived.mcrit if magic else battle.derived.pcrit)
	if crit:
		dealt *= StatData.CRIT_POWER + battle.bonus("fury")
	var boost: float = battle.bonus("slayer" if mob.has_meta("tier") else "hunter")
	if mob.hp < mob.max_hp * 0.3:
		boost += battle.bonus("execute")
	if is_skill:
		boost += battle.bonus("skill")
	if mob.get_meta("tier", -1) == 3:  # Elemental boss
		boost += battle.bonus("elem")
	if mob.hp >= mob.max_hp:
		boost += battle.bonus("opener")
	if battle.hero.hp < battle.hero.max_hp * 0.4:
		boost += battle.bonus("berserk")
	dealt *= 1.0 + boost
	dealt = MobSkills.incoming(mob.skills, mob.fx, dealt, magic)
	if dealt <= 0:
		battle._popup(mob.position, "DODGE", Color("9fb0c8"))
		return
	# Thorns, Mirror Coat, at Burning Body ng mob; hindi nakakapatay.
	var back: float = dealt * (MobSkills.total(mob.skills, "thorns") + MobSkills.value(mob.fx, "reflect"))
	if battle.hero.position.distance_to(mob.position) < 2.5:
		back += mob.atk * MobSkills.total(mob.skills, "scorch")
	if back > 0 and battle.hero.hp > 1.0:
		battle.hero.hurt(minf(back, battle.hero.hp - 1.0))
		battle._refresh()
	var steal: float = minf(dealt, mob.hp) * battle.bonus("lifesteal")
	if steal > 0 and battle.hero.hp > 0:
		battle.hero.hp = minf(battle.hero.hp + steal * MobSkills.healing(battle.hero.fx), battle.hero.max_hp)
		battle.hero.bar.value = battle.hero.hp
	mob.hurt(dealt)
	mob.flinch()
	for kind: String in MobSkills.ON_HIT:  # debuff ng weapon enchant
		if randf() < battle.bonus("on_" + kind):
			var info: Array = MobSkills.ON_HIT[kind]
			var strength: float = info[1] * dealt if kind in ["poison", "burn", "bleed"] else info[1]
			if MobSkills.put(mob.fx, [kind, info[0], strength], -1.0, mob.skills):
				battle._popup(mob.position + Vector3(0, 0.4, 0), kind.capitalize().to_upper(), Color("ffd84a"))
	battle._popup(mob.position, str(int(dealt)) + ("!" if crit else ""), Color("ffd84a") if crit else Color.WHITE)
	if mob.hp > 0:
		return
	battle._reward(mob)


func _threatens(mob: Unit) -> bool:
	return mob.angry and mob.foe == "hero" and mob.hp > 0


func _threat() -> Unit:
	var best: Unit
	for mob in battle.mobs:
		if _threatens(mob) and (not best or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(best.position)):
			best = mob
	return best
