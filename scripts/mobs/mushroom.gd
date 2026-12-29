# FILE: mushroom.gd
# PURPOSE: Stats, spawn rule at kilos ng Mushroom.
# DEPENDS: mob.gd
# VERSION: v1 | 2026-12-29 | bago
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Mushroom", "sprite": preload("res://assets/mobs/shroom.svg"), "hp": 70, "atk": 7, "exp": 22, "area": 1, "min_level": 3}


func _init() -> void:
	data = DATA
