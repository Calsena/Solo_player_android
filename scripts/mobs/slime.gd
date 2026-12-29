# FILE: slime.gd
# PURPOSE: Stats, spawn rule at kilos ng Slime.
# DEPENDS: mob.gd
# VERSION: v2 | 2026-12-29 | stats ayon sa level ng mob
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Slime", "sprite": preload("res://assets/mobs/slime.svg"), "mult": 1.0, "area": 0, "min_level": 1}


func _init() -> void:
	data = DATA
