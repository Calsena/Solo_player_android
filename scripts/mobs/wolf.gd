# FILE: wolf.gd
# PURPOSE: Stats, spawn rule at kilos ng Wolf.
# DEPENDS: mob.gd
# VERSION: v2 | 2026-12-29 | stats ayon sa level ng mob
extends "res://scripts/mobs/mob.gd"

const DATA := {"name": "Wolf", "sprite": preload("res://assets/mobs/wolf.svg"), "mult": 1.2, "area": 2, "min_level": 6}


func _init() -> void:
	data = DATA
