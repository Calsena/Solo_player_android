# FILE: mob.gd
# PURPOSE: Base ng lahat ng mob: stats, spawn, paghabol at pag-atake sa hero.
# DEPENDS: unit.gd
# VERSION: v2 | 2026-12-29 | stats ayon sa level ng mob, mini boss
extends "res://scripts/unit.gd"

var data := {}  # DATA ng mismong mob script


# HP, atake, at EXP ayon sa level. mult = lakas ng uri ng mob, power = lakas ng mundo.
static func stats(info: Dictionary, level: int, power: float) -> Dictionary:
	var strength: float = info.mult * power
	var boss: bool = info.get("boss", false)
	return {
		"hp": 40.0 * (1.0 + 0.12 * (level - 1)) * strength * (3.0 if boss else 1.0),
		"atk": 4.0 * (1.0 + 0.10 * (level - 1)) * strength * (1.5 if boss else 1.0),
		"exp": roundi((40 + (level - 1) * 30) / 20.0 * strength) * (4 if boss else 1),
	}


# Saan lalabas: malapit sa hero, at sa Earth ay sa parehong area.
# Static, dahil pinipili muna ang puwesto bago malaman kung anong mob.
static func spawn_point(battle: Node) -> Vector3:
	var hero: Node3D = battle.hero
	var at := Vector3.ZERO
	for attempt in 30:
		at = battle._bounded(hero.position + Vector3(randf_range(5, 14), 0, 0).rotated(Vector3.UP, randf() * TAU))
		var gap := at.distance_to(hero.position)
		if gap > 4 and gap < 14 and (battle.world != 0 or battle._area_of(at) == battle._area_of(hero.position)):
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
		return false
	var hero: Node3D = battle.hero
	face(hero.position)
	if position.distance_to(hero.position) > 1.1:
		position = battle._bounded(position.move_toward(battle._around(position, hero.position), 1.2 * delta))
		return false
	cooldown -= delta
	if cooldown <= 0:
		cooldown = 1.5
		attack_hero(battle)
		if hero.hp <= 0:
			battle._fall()
			return true
	return false


# I-override sa mob script kung may kakaibang atake.
func attack_hero(battle: Node) -> void:
	battle.hero.hurt(atk)
	lunge(0.5)
	battle.hero.flinch()
	battle._popup(battle.hero.position, str(int(atk)), Color("ff6b5e"))
	battle._refresh()
