# FILE: slime.gd
# PURPOSE: Stats, spawn rule at kilos ng Slime.
# DEPENDS: mob.gd
# VERSION: v1 | 2026-12-29 | bago
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Slime", "sprite": preload("res://assets/mobs/slime.svg"), "hp": 40, "atk": 4, "exp": 12, "area": 0, "min_level": 1}


func _init() -> void:
	data = DATA
