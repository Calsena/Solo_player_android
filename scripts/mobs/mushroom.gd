# FILE: mushroom.gd
# PURPOSE: Stats, spawn rule at kilos ng Mushroom.
# DEPENDS: mob.gd
# VERSION: v2 | 2026-12-29 | stats ayon sa level ng mob
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Mushroom", "sprite": preload("res://assets/mobs/shroom.svg"), "mult": 1.1, "area": 1, "min_level": 3}


func _init() -> void:
	data = DATA
