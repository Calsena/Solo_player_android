# FILE: nocturne_empress.gd
# PURPOSE: Nocturne Empress (Nightbloom, zone 9 (mini boss)). Stats at kilos gaya ng Forest Wraith.
# DEPENDS: mob.gd
# VERSION: v1 | 2026-12-31 | bagong mob
extends "res://scripts/mobs/mob.gd"

const DATA := {
	"name": "Nocturne Empress", "shape": "humanoid", "boss": true,
	"color": Color("e070d8"), "tint": Color("e070d8"), "magic": true,
	"sprite": preload("res://assets/mobs/humanoid.svg"),
	# Stats sa Level 1; lumalaki ayon sa level (tingnan ang stats() sa mob.gd).
	"hp": 120.0, "atk": 6.0, "exp": 4.0, "gold": 4.0, "mult": 1.3,
	# Kilos
	"aggro": 8.0,  # metro: lulusob kapag ganito na kalapit; 0 = hindi kusang lulusob
	"deaggro": 14.0,  # metro: bibitaw kapag lumampas dito ang hero
	"speed": 1.2,  # metro bawat segundo
	"reach": 1.1,  # abot ng atake, metro
	"cooldown": 1.47,  # segundo sa pagitan ng atake
}


func _init() -> void:
	data = DATA


# Kailan siya kusang lulusob.
func wants_aggro(battle: Node) -> bool:
	return near(battle, data.aggro)


# Atake niya. Dito ilagay ang sariling skill.
func attack_hero(battle: Node) -> void:
	basic_attack(battle)
