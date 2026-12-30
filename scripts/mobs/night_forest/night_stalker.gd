# FILE: night_stalker.gd
# PURPOSE: Lahat tungkol sa Night Stalker (Duskwood, zone 7): stats, aggro, atake.
# DEPENDS: mob.gd
# VERSION: v3 | 2026-12-30 | sariling stats, aggro, at atake
extends "res://scripts/mobs/mob.gd"

const DATA := {
	"name": "Night Stalker", "shape": "humanoid", "boss": false,
	"color": Color("36305a"), "tint": Color("36305a"),
	"sprite": preload("res://assets/mobs/humanoid.svg"),
	# Stats sa Level 1; lumalaki ayon sa level (tingnan ang stats() sa mob.gd).
	"hp": 40.0, "atk": 4.0, "exp": 1.0, "gold": 1.0, "mult": 1.1,
	# Kilos
	"aggro": 6.0,  # metro: lulusob kapag ganito na kalapit; 0 = hindi kusang lulusob
	"deaggro": 12.0,  # metro: bibitaw kapag lumampas dito ang hero
	"speed": 1.2,  # metro bawat segundo
	"reach": 1.1,  # abot ng atake, metro
	"cooldown": 1.40,  # segundo sa pagitan ng atake
}


func _init() -> void:
	data = DATA


# Kailan siya kusang lulusob.
func wants_aggro(battle: Node) -> bool:
	return near(battle, data.aggro)


# Atake niya. Dito ilagay ang sariling skill.
func attack_hero(battle: Node) -> void:
	basic_attack(battle)
