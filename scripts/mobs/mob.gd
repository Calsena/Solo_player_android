# FILE: mob.gd
# PURPOSE: Base ng lahat ng mob: formula ng stats, spawn, at paghabol. Ang halaga ay nasa script ng bawat mob.
# DEPENDS: unit.gd
# VERSION: v3 | 2026-12-30 | stats, aggro, at atake galing sa script ng bawat mob
extends "res://scripts/unit.gd"

var data := {}  # DATA ng mismong mob script


# HP, atake, EXP, at Gold ayon sa level. hp/atk/exp/gold/mult = galing sa script ng mob, power = lakas ng mundo.
static func stats(info: Dictionary, level: int, power: float) -> Dictionary:
	var strength: float = info.mult * power
	return {
		"hp": info.hp * (1.0 + 0.12 * (level - 1)) * strength,
		"atk": info.atk * (1.0 + 0.10 * (level - 1)) * strength,
		"exp": roundi(roundi((40 + (level - 1) * 30) / 20.0 * strength) * info.exp),
		"gold": roundi(roundi((1.0 + level * 0.5) * strength) * info.gold),
	}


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
		at = battle._bounded(hero.position + Vector3(randf_range(5, 14), 0, 0).rotated(Vector3.UP, randf() * TAU))
		var gap := at.distance_to(hero.position)
		if gap > 4 and gap < 14 and (battle.world != 0 or battle._zone_of(at) == battle._zone_of(hero.position)):
			break
	return at


# Spawn rule: sa Earth ayon sa "area", sa ibang mundo ayon sa "min_level".
static func can_spawn(rule: Dictionary, world: int, area: int, level: int) -> bool:
	return rule.area == area if world == 0 else level >= rule.min_level


func spawn(battle: Node, at: Vector3, level: int, power: float) -> void:
	var values := stats(data, level, power)
	var title := "%s Lv %d" % [data.name, level]
	setup(data.name, values.hp, values.atk, data)
	exp_reward = values.exp
	set_meta("title", title)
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
	if not angry:
		if not wants_aggro(battle):
			return false
		angry = true
	var hero: Node3D = battle.hero
	face(hero.position)
	if position.distance_to(hero.position) > data.reach:
		position = battle._bounded(position.move_toward(battle._around(position, hero.position), data.speed * delta))
		return false
	cooldown -= delta
	if cooldown <= 0:
		cooldown = data.cooldown
		attack_hero(battle)
		if hero.hp <= 0:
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
	battle.hero.hurt(atk)
	lunge(0.5)
	battle.hero.flinch()
	battle._popup(battle.hero.position, str(int(atk)), Color("ff6b5e"))
	battle._refresh()
