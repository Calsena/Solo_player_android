# FILE: wolf.gd
# PURPOSE: Stats, spawn rule at kilos ng Wolf.
# DEPENDS: mob.gd
# VERSION: v1 | 2026-12-29 | bago
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Wolf", "sprite": preload("res://assets/mobs/wolf.svg"), "hp": 120, "atk": 11, "exp": 40, "area": 2, "min_level": 6}


func _init() -> void:
	data = DATA
