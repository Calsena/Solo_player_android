# FILE: boss.gd
# PURPOSE: Mini, medium, at big boss: gumagala sa buong kontinente, malaki ang aggro, humahabol.
# DEPENDS: mob.gd, bosses.gd
# VERSION: v3 | 2026-12-30 | sariling de-aggro range | bitaw pagkalabas ng hero sa aggro range
extends "res://scripts/mobs/mob.gd"

var goal := Vector3.ZERO  # pupuntahan habang gumagala


func take_turn(battle: Node, delta: float) -> bool:
	var chased: Node3D = battle.pet.node if _on_pet(battle) else battle.hero
	var gap := position.distance_to(chased.position)
	if angry and (gap > data.deaggro or Graveyard.inside(battle, battle.hero.position)):
		give_up(battle)
	if angry or wants_aggro(battle):
		return super(battle, delta)
	if hp < max_hp:  # nakalayo ang hero: buo ulit ang buhay
		hp = max_hp
		bar.value = hp
	if position.distance_to(goal) < 2.0:
		goal = battle.bosses.random_spot(get_meta("tier"))
	face(goal)
	var next := position.move_toward(battle._around(position, goal), data.roam * delta)
	step_to(Graveyard.push_out(battle, battle._bounded(next)))
	return false


# Alon sa idle at takbo ng GLB na walang animation.
var bob := 0.0


func _process(delta: float) -> void:
	var moving := last != Vector3.INF and position.distance_to(last) > 0.001
	super(delta)
	if anim or down or not model.has_meta("glb"):
		return
	last = position
	bob += delta * (10.0 if moving else 2.5)
	(model.get_child(0) as Node3D).position.y = absf(sin(bob)) * (0.3 if moving else 0.08)


# Nakatakas ang hero: tigil ang habol, at hindi rin siya babalik nang kusa sa boss.
func give_up(battle: Node) -> void:
	super(battle)
	if battle.hunt.kind == data.name:
		battle.hunt.finish()


func wants_aggro(battle: Node) -> bool:
	return not Graveyard.inside(battle, battle.hero.position) and near(battle, data.aggro)
