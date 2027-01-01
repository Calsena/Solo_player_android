# FILE: mob.gd
# PURPOSE: Base ng lahat ng mob: formula ng stats, spawn, at paghabol. Ang halaga ay nasa script ng bawat mob.
# DEPENDS: unit.gd
# VERSION: v4 | 2026-12-30 | de-aggro range ng bawat mob
extends "res://scripts/unit.gd"

const StatData := preload("res://scripts/stat_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")

const MobSkills := preload("res://scripts/mob_skills.gd")
const ONE_HIT_GAP := 30  # boss na mas mataas nang ganito sa player: isang tama lang, patay

var bled_at := Vector3.ZERO
var data := {}  # DATA ng mismong mob script
var waits := {}  # active -> segundo ng cooldown
var gap := 1.0  # pahinga sa pagitan ng dalawang skill
var charging := []  # [ultimate, segundo, pulang bilog]
var wind_at := 0  # kailan puwede ulit ang Second Wind


# HP, atake, EXP, at Gold ayon sa level. hp/atk/exp/gold/mult = galing sa script ng mob, power = lakas ng mundo.
static func stats(info: Dictionary, level: int, power: float) -> Dictionary:
	var strength: float = info.mult * power
	var guard: float = (level - 1) * 0.8 * strength  # pdef at mdef ng mob
	return {
		"pdef": info.get("pdef", guard),
		"mdef": info.get("mdef", guard),
		"hp": info.hp * (1.0 + 0.12 * (level - 1)) * strength,
		"atk": info.atk * (1.0 + 0.10 * (level - 1)) * strength,
		"exp": roundi(roundi((40 + (level - 1) * 30) / 20.0 * strength) * info.exp),
		"gold": roundi(roundi((1.0 + level * 0.5) * strength) * info.gold),
	}


# Magic ang atake ng mga shroom at wraith; puwede ring lagyan ng "magic" sa DATA ng mob.
static func is_magic(info: Dictionary) -> bool:
	var title: String = info.name.to_lower()
	return info.get("magic", title.contains("shroom") or title.contains("wraith"))


# Data ng Slime/Mushroom/Wolf kapag nasa ibang mundo: dating model at lakas.
static func other_world(info: Dictionary) -> Dictionary:
	var changed := info.duplicate()
	changed.erase("shape")
	changed.mult = info.world_mult
	changed.tint = Color.WHITE
	return changed


# Saan lalabas: malapit sa hero, at sa Earth ay sa parehong zone.
# Static, dahil pinipili muna ang puwesto bago malaman kung anong mob.
static func spawn_point(battle: Node) -> Vector3:
	var hero: Node3D = battle.hero
	var at := Vector3.ZERO
	for attempt in 200:  # makitid ang mga zone, kaya maraming subok
		at = battle._bounded(hero.position + Vector3(randf_range(5, 35), 0, 0).rotated(Vector3.UP, randf() * TAU))
		var gap := at.distance_to(hero.position)
		if gap > 4 and gap < 36 and not Graveyard.inside(battle, at) and (battle.world != 0 or battle._zone_of(at) == battle._zone_of(hero.position)):
			break
	return Graveyard.push_out(battle, at)


# Spawn rule: sa Earth ayon sa "area", sa ibang mundo ayon sa "min_level".
static func can_spawn(rule: Dictionary, world: int, area: int, level: int) -> bool:
	return rule.area == area if world == 0 else level >= rule.min_level


func spawn(battle: Node, at: Vector3, level: int, power: float) -> void:
	var values := stats(data, level, power)
	if skills.is_empty():
		skills = MobSkills.roll(data.name)
	var title := "%s Lv %d%s" % [data.name, level, MobSkills.mark(skills)]
	setup(data.name, values.hp * (1.0 + MobSkills.total(skills, "hp")), values.atk, data)
	exp_reward = values.exp
	pdef = values.pdef * (1.0 + MobSkills.total(skills, "pdef"))
	mdef = values.mdef * (1.0 + MobSkills.total(skills, "mdef"))
	# Stats na walang passive: ito ang kinokopya kapag na-tame.
	set_meta("base", {"hp": values.hp, "atk": values.atk, "pdef": values.pdef, "mdef": values.mdef})
	for id: String in skills.a + ([skills.u] if skills.u else []):
		waits[id] = MobSkills.ACTIVES[id].cd * randf_range(0.3, 0.7)
	set_meta("title", title)
	set_meta("level", level)
	set_meta("gold", values.gold)
	set_meta("sprite", data.sprite)
	set_meta("tint", data.get("tint", Color.WHITE))
	set_meta("boss", data.get("boss", false))
	position = at
	battle._add_unit(self)
	face(battle.hero.position)
	battle._tag(self, title, Color("ffd0c8"))
	battle.mobs.append(self)


# Isang frame ng kilos ng mob. true = bumagsak ang hero.
func take_turn(battle: Node, delta: float) -> bool:
	var dot := MobSkills.tick(fx, delta, position.distance_to(bled_at) > 0.01)  # lason o sunog galing sa pet
	bled_at = position
	if dot > 0:
		hurt(dot)
		battle._popup(position, str(int(dot)), Color("b07aff"))
		if hp <= 0:
			battle._reward(self)
			return false
	if Graveyard.inside(battle, battle.hero.position):  # ligtas ang hero sa graveyard
		angry = false
		return false
	# Kapag ang pet ang kalaban, sa pet sinusukat ang de-aggro para kaya niyang lumaban sa malayo.
	var chased: Node3D = battle.pet.node if _on_pet(battle) else battle.hero
	if angry and position.distance_to(chased.position) > data.deaggro:
		give_up(battle)
		return false
	if not angry:
		if not wants_aggro(battle):
			return false
		angry = true
		foe = "hero"
	var regen := MobSkills.total(skills, "regen")
	if regen > 0 and hp < max_hp:
		hp = minf(hp + max_hp * regen * MobSkills.healing(fx) * delta, max_hp)
		bar.value = hp
	for id in waits:
		waits[id] -= delta
	gap -= delta
	if fx.has("taunt") and battle.pet.node != null and battle.pet.down <= 0:
		foe = "pet"
	if MobSkills.held(fx):
		return false
	var hero: Node3D = battle.hero
	var prey: Node3D = battle.pet.node if _on_pet(battle) else hero
	if fx.has("fear"):  # tumatakbo palayo
		var away: Vector3 = position + (position - prey.position).normalized() * 3.0
		face(away)
		if not fx.has("root"):
			step_to(Graveyard.push_out(battle, battle._bounded(position.move_toward(away, data.speed * delta))))
		return false
	face(prey.position)
	if not charging.is_empty():
		return _charge(battle, prey, delta)
	if _try_skill(battle, prey):
		if hero.hp <= 0:
			battle._fall()
			return true
		return false
	if position.distance_to(prey.position) > data.reach:
		if not fx.has("root"):
			var run: float = data.speed * (1.0 + MobSkills.total(skills, "speed")) * MobSkills.pace(fx)
			step_to(Graveyard.push_out(battle, battle._bounded(position.move_toward(battle._around(position, prey.position), run * delta))))
		return false
	var haste := MobSkills.speed(skills, fx, hp / max_hp)
	if _enraged():
		haste += 0.3
	cooldown -= delta * haste
	if cooldown <= 0:
		cooldown = data.cooldown
		attack_hero(battle)
		if hero.hp <= 0:
			battle._fall()
			return true
	return false


# Nakalayo ang hero: tigil ang habol, buo ulit ang buhay, at hindi na siya target.
func give_up(battle: Node) -> void:
	angry = false
	_reset_fight()
	hp = max_hp
	bar.value = hp
	if battle.target == self:
		battle.target = null
		battle.tapped = null


func _on_pet(battle: Node) -> bool:
	return foe == "pet" and battle.pet.node != null and battle.pet.down <= 0


# Inatake ng pet. Elemental Boss (3) at Pet Boss (4): ang amo ang binabalikan.
func pet_hit() -> void:
	if int(get_meta("tier", -1)) >= 3:
		foe = "hero"
	elif not angry:
		foe = "pet"
	angry = true


# Burahin ang laban: kalmado at buo ulit ang buhay.
func calm() -> void:
	angry = false
	foe = "hero"
	_reset_fight()
	hp = max_hp
	bar.value = hp


func _reset_fight() -> void:
	fx.clear()
	if not charging.is_empty():
		charging[2].queue_free()
		charging = []


# Second Wind: isang beses kada 3 minuto, hindi natutumba.
func hurt(damage: float) -> void:
	var wind := MobSkills.total(skills, "wind") if not skills.is_empty() else 0.0
	if wind > 0 and damage >= hp and int(Time.get_unix_time_from_system()) >= wind_at:
		wind_at = int(Time.get_unix_time_from_system()) + 180
		hp = max_hp * wind
		bar.value = hp
		return
	super(damage)


func _enraged() -> bool:
	var tier: int = get_meta("tier", -1)
	return tier >= 0 and MobSkills.BOSSES[tier].enrage and hp < max_hp * MobSkills.ENRAGE_HP


# Gamitin ang unang active na handa. True kung may ginawa.
func _try_skill(battle: Node, prey: Node3D) -> bool:
	if gap > 0 or fx.has("silence"):
		return false
	var away := position.distance_to(prey.position)
	for id: String in ([skills.u] if skills.u else []) + skills.a:
		if waits.get(id, 0.0) > 0:
			continue
		var info: Dictionary = MobSkills.ACTIVES[id]
		if info.has("heal"):
			if hp > max_hp * 0.7:
				continue
			hp = minf(hp + max_hp * info.heal * MobSkills.healing(fx), max_hp)
			bar.value = hp
		elif info.has("cleanse"):
			if not MobSkills.BAD.any(func(kind): return fx.has(kind)):
				continue
			MobSkills.cleanse(fx)
		elif info.has("me") or info.has("ally"):
			MobSkills.put(fx, info.get("me", info.get("ally")))
		else:
			var reach: float = info.get("range", MobSkills.ULT_AREA if info.has("ult") else (MobSkills.AREA if info.has("area") else data.reach + 0.3))
			if away > reach:
				continue
		waits[id] = info.cd * (0.5 if info.has("ult") and _enraged() else 1.0)
		gap = 2.0
		battle._popup(position + Vector3(0, 0.6, 0), info.name, Color("ffb13b"))
		if info.has("ult"):
			_warn(id)
		elif info.has("summon"):
			_summon(battle, info.summon)
		elif info.has("hit") or info.has("foe"):
			_cast(battle, info)
		return true
	return false


func _cast(battle: Node, info: Dictionary) -> void:
	var power := 1.0 if has_meta("tier") else MobSkills.WILD_POWER
	lunge(0.7)
	if info.get("foe", [""])[0] == "taunt":  # hihilahin ang pet papunta sa kanya
		battle.pet.locked = self
		return
	for n in info.get("hits", 1):
		if battle.hero.hp <= 0:
			return
		strike(battle, info.get("hit", 0.0) * power, is_magic(data), info.get("foe", []), info.get("drain", 0.0), power, info.has("ult"))


func _summon(battle: Node, count: int) -> void:
	for n in count:
		if battle.mobs.size() >= 40:
			return
		var before: int = battle.mobs.size()
		battle._spawn(battle._bounded(position + Vector3(2.5, 0, 0).rotated(Vector3.UP, TAU * n / count)))
		if battle.mobs.size() > before:
			battle.mobs.back().angry = true


# Pulang bilog sa lupa bago tumama ang ultimate: puwedeng takbuhan.
func _warn(id: String) -> void:
	var disk := Models.part(self, Models.tube(MobSkills.ULT_AREA, MobSkills.ULT_AREA, 0.05), Color.RED, Vector3(0, 0.06, 0))
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.albedo_color = Color(1, 0.1, 0.1, 0.35)
	disk.material_override = paint
	charging = [id, MobSkills.WARNING, disk]


func _charge(battle: Node, prey: Node3D, delta: float) -> bool:
	charging[1] -= delta
	if charging[1] > 0:
		return false
	var info: Dictionary = MobSkills.ACTIVES[charging[0]]
	charging[2].queue_free()
	charging = []
	if position.distance_to(prey.position) <= MobSkills.ULT_AREA:
		_cast(battle, info)
		if battle.hero.hp <= 0:
			battle._fall()
			return true
	return false


# Nasa loob ba ng "radius" metro ang hero? Zero = hindi kailanman.
func near(battle: Node, radius: float) -> bool:
	return position.distance_to(battle.hero.position) < radius


# I-override sa mob script.
func wants_aggro(_battle: Node) -> bool:
	return false


func attack_hero(battle: Node) -> void:
	basic_attack(battle)


# Karaniwang suntok; tinatawag ng mga mob script.
func basic_attack(battle: Node) -> void:
	strike(battle, 1.0, is_magic(data))
	lunge(0.5)


# Isang tama sa hero o pet, kasama ang mga passive. mult 0 = status lang.
func strike(battle: Node, mult: float, magic: bool, status := [], drain := 0.0, weaken := 1.0, ult := false) -> void:
	var on_pet := _on_pet(battle)
	var pet: RefCounted = battle.pet
	var theirs: Dictionary = pet.skills() if on_pet else MobSkills.none()
	var states: Dictionary = pet.fx if on_pet else battle.hero.fx
	var raw: float = atk * mult * MobSkills.power(skills, fx, hp / max_hp)
	if randf() < MobSkills.total(skills, "crit"):
		raw *= StatData.CRIT_POWER + MobSkills.total(skills, "critdmg")
	var spot: Vector3 = pet.node.position if on_pet else battle.hero.position
	if not on_pet and randf() < battle.bonus("dodge"):
		battle._popup(spot, "DODGE", Color("9fb0c8"))
		return
	if MobSkills.misses(fx):  # paralysis o blind ng mob
		battle._popup(spot, "MISS", Color("9fb0c8"))
		return
	var guard: float = pet.defense(magic) if on_pet else (battle.derived.mdef if magic else battle.derived.pdef)
	var pierce: float = guard * MobSkills.total(skills, "mpen" if magic else "ppen")
	var dealt := 0.0
	if mult > 0:
		dealt = StatData.damage(raw, guard, pierce)
		dealt = MobSkills.incoming(theirs, states, dealt, magic)
		if not on_pet:  # ang Dread Presence ng pet ay para rin sa amo
			dealt *= (1.0 - battle.bonus("reduce")) * (1.0 - MobSkills.total(pet.skills(), "dread"))
		if dealt <= 0:
			battle._popup(spot, "DODGE", Color("9fb0c8"))
			return
	# Status ng skill at ng Venom Fang / Frost Touch
	var bite: float = StatData.damage(atk * weaken, guard, pierce)
	if status:
		var strength: float = status[2] * bite if status[0] in ["poison", "burn", "tempest", "bleed"] else status[2]
		var immune: bool = not on_pet and battle.immune(status[0])
		if immune and not ult:
			battle._popup(spot + Vector3(0, 0.4, 0), "IMMUNE", Color("7dff8a"))
		else:  # ang ultimate ng boss ay tumatama pa rin, kalahati lang ang tagal
			var applied: Array = [status[0], status[1] * 0.5, status[2]] if immune else status
			if not on_pet:  # resist ng armor enchant at food
				applied = [applied[0], applied[1] * (1.0 - battle.resist(applied[0])), applied[2]]
			if MobSkills.put(states, applied, strength, theirs):
				battle._popup(spot + Vector3(0, 0.4, 0), status[0].capitalize().to_upper(), Color("b07aff"))
	if mult > 0 and randf() < MobSkills.total(skills, "venom") and (on_pet or not battle.immune("poison")):
		MobSkills.put(states, ["poison", 3.0 * (1.0 if on_pet else 1.0 - battle.resist("poison")), 0.0], bite * 0.2)
	if mult > 0 and randf() < MobSkills.total(skills, "frost") and (on_pet or not battle.immune("slow")):
		MobSkills.put(states, ["slow", 2.0 * (1.0 if on_pet else 1.0 - battle.resist("slow")), 0.3], -1.0, theirs)
	if dealt <= 0:
		return
	# Ibinabalik na damage; hindi nakakapatay.
	var back: float = dealt * (MobSkills.total(theirs, "thorns") + MobSkills.value(states, "reflect") + (0.0 if on_pet else battle.bonus("reflect")))
	if position.distance_to(spot) < 2.5:
		back += (pet.atk() if on_pet else 0.0) * MobSkills.total(theirs, "scorch")
	if back > 0 and hp > 1.0:
		hurt(minf(back, hp - 1.0))
	var heal: float = dealt * (MobSkills.total(skills, "steal") + drain) * MobSkills.healing(fx)
	if heal > 0:
		hp = minf(hp + heal, max_hp)
		bar.value = hp
	if on_pet:
		pet.hurt(battle, dealt)
		return
	if has_meta("tier") and int(get_meta("level")) - battle.level >= ONE_HIT_GAP:
		battle.hero.shield.clear()  # walang bawas: shield, armor, o food
		dealt = battle.hero.hp
		battle.hero.hurt(dealt)
	else:
		battle.hero.hurt(dealt * (1.0 - battle.bonus("pve_guard")))  # PVE food buff
	battle.wear_gear(false)
	battle.hero.flinch()
	battle._popup(spot, str(int(dealt)), Color("ff6b5e"))
	battle._refresh()
