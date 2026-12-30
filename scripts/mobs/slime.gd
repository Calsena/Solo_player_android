# FILE: slime.gd
# PURPOSE: Lahat tungkol sa Slime (Greenvale, zone 1): stats, aggro, atake.
# DEPENDS: mob.gd
# VERSION: v3 | 2026-12-30 | sariling stats, aggro, at atake
extends "res://scripts/mobs/mob.gd"

const DATA := {
	"name": "Slime", "shape": "slime", "boss": false,
	"color": Color("7fd36b"), "tint": Color.WHITE,
	"sprite": preload("res://assets/mobs/slime.svg"),
	# Stats sa Level 1; lumalaki ayon sa level (tingnan ang stats() sa mob.gd).
	"hp": 40.0, "atk": 4.0, "exp": 1.0, "gold": 1.0, "mult": 1.0,
	# Kilos
	"aggro": 3.0,  # metro: lulusob kapag ganito na kalapit; 0 = hindi kusang lulusob
	"deaggro": 9.0,  # metro: bibitaw kapag lumampas dito ang hero
	"speed": 1.2,  # metro bawat segundo
	"reach": 1.1,  # abot ng atake, metro
	"cooldown": 1.60,  # segundo sa pagitan ng atake
	# Sa ibang mundo (Elemental, Hells Gates, Heavens)
	"area": 0, "min_level": 1, "world_mult": 1.0,
}


func _init() -> void:
	data = DATA


# Kailan siya kusang lulusob.
func wants_aggro(battle: Node) -> bool:
	return near(battle, data.aggro)


# Atake niya. Dito ilagay ang sariling skill.
func attack_hero(battle: Node) -> void:
	basic_attack(battle)
