class_name HeroData

# Magdagdag ng class dito; kusa itong lalabas sa Pick Hero.
const HEROES := {
	"squire": {
		"sprite": preload("res://assets/heroes/squire.svg"),
		"name": "Squire", "role": "Tank, melee", "color": Color("c0504d"),
		"desc": "Tough on the front line. Hard to kill.",
		"stats": {"STR": 8, "AGI": 4, "VIT": 9, "INT": 2, "DEX": 4, "LUK": 3},
	},
	"apprentice": {
		"sprite": preload("res://assets/heroes/apprentice.svg"),
		"name": "Apprentice", "role": "AoE magic", "color": Color("4f81bd"),
		"desc": "Strong against groups of mobs, but fragile.",
		"stats": {"STR": 2, "AGI": 3, "VIT": 3, "INT": 10, "DEX": 8, "LUK": 4},
	},
	"scout": {
		"sprite": preload("res://assets/heroes/scout.svg"),
		"name": "Scout", "role": "Ranged DPS", "color": Color("6aa84f"),
		"desc": "Attacks from far away.",
		"stats": {"STR": 3, "AGI": 8, "VIT": 4, "INT": 3, "DEX": 9, "LUK": 3},
	},
	"acolyte": {
		"sprite": preload("res://assets/heroes/acolyte.svg"),
		"name": "Acolyte", "role": "Healer", "color": Color("d9a441"),
		"desc": "Heals itself with its skill.",
		"stats": {"STR": 3, "AGI": 3, "VIT": 7, "INT": 8, "DEX": 6, "LUK": 3},
	},
	"thief": {
		"sprite": preload("res://assets/heroes/thief.svg"),
		"name": "Thief", "role": "Fast, melee", "color": Color("7a5ca8"),
		"desc": "Rapid attacks, but fragile.",
		"stats": {"STR": 6, "AGI": 10, "VIT": 4, "INT": 2, "DEX": 6, "LUK": 6},
	},
	"fighter": {
		"sprite": preload("res://assets/heroes/fighter.svg"),
		"name": "Fighter", "role": "Fists, melee", "color": Color("d9702e"),
		"desc": "Heavy punches and very sturdy.",
		"stats": {"STR": 10, "AGI": 6, "VIT": 7, "INT": 1, "DEX": 4, "LUK": 3},
	},
	"summoner": {
		"sprite": preload("res://assets/heroes/summoner.svg"),
		"name": "Summoner", "role": "Spirit caller", "color": Color("3a9e9a"),
		"desc": "Calls a spirit to fight as an ally.",
		"stats": {"STR": 2, "AGI": 4, "VIT": 4, "INT": 9, "DEX": 6, "LUK": 5},
	},
}
