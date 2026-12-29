# FILE: mob.gd
# PURPOSE: Base ng lahat ng mob: stats, spawn, paghabol at pag-atake sa hero.
# DEPENDS: unit.gd
# VERSION: v1 | 2026-12-29 | bago
extends "res://scripts/unit.gd"

var data := {}  # DATA ng mismong mob script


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


func spawn(battle: Node, at: Vector3, power: float) -> void:
	setup(data.name, data.hp * power, data.atk * power)
	exp_reward = roundi(data.exp * power)
	set_meta("title", data.name)
	position = at
	battle._add_unit(self)
	face(battle.hero.position)
	battle._tag(self, data.name, Color("ffd0c8"))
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
