# FILE: mob_roster.gd
# PURPOSE: 9 mobs bawat kontinente (3 bawat area: gitna, kanluran, silangan). Ang huli ay mini boss.
# VERSION: v3 | 2026-12-30 | bawat mob ay may sariling script

# Ayon sa zone. Ang stats, aggro, at atake ay nasa script ng mob.
# Ang kontinente 8-33 ay inuulit muna ito (Phase 4).
const LIST := [
	[  # 1. Greenvale
		preload("res://scripts/mobs/slime.gd"),
		preload("res://scripts/mobs/earth/green_rat.gd"),
		preload("res://scripts/mobs/mushroom.gd"),
		preload("res://scripts/mobs/earth/bee.gd"),
		preload("res://scripts/mobs/wolf.gd"),
		preload("res://scripts/mobs/earth/wild_boar.gd"),
		preload("res://scripts/mobs/earth/goblin.gd"),
		preload("res://scripts/mobs/earth/treant.gd"),
		preload("res://scripts/mobs/earth/king_slime.gd"),
	],
	[  # 2. Sunscar
		preload("res://scripts/mobs/desert/sand_slime.gd"),
		preload("res://scripts/mobs/desert/scorpion.gd"),
		preload("res://scripts/mobs/desert/cactus_imp.gd"),
		preload("res://scripts/mobs/desert/vulture.gd"),
		preload("res://scripts/mobs/desert/desert_wolf.gd"),
		preload("res://scripts/mobs/desert/sand_lizard.gd"),
		preload("res://scripts/mobs/desert/bandit.gd"),
		preload("res://scripts/mobs/desert/mummy.gd"),
		preload("res://scripts/mobs/desert/scorpion_king.gd"),
	],
	[  # 3. Frostholm
		preload("res://scripts/mobs/snow/ice_slime.gd"),
		preload("res://scripts/mobs/snow/snow_hare.gd"),
		preload("res://scripts/mobs/snow/frost_shroom.gd"),
		preload("res://scripts/mobs/snow/ice_bat.gd"),
		preload("res://scripts/mobs/snow/snow_wolf.gd"),
		preload("res://scripts/mobs/snow/tusk_boar.gd"),
		preload("res://scripts/mobs/snow/frost_goblin.gd"),
		preload("res://scripts/mobs/snow/ice_golem.gd"),
		preload("res://scripts/mobs/snow/yeti_chief.gd"),
	],
	[  # 4. Mirefen
		preload("res://scripts/mobs/swamp/mud_slime.gd"),
		preload("res://scripts/mobs/swamp/bog_frog.gd"),
		preload("res://scripts/mobs/swamp/poison_shroom.gd"),
		preload("res://scripts/mobs/swamp/mosquito.gd"),
		preload("res://scripts/mobs/swamp/bog_hound.gd"),
		preload("res://scripts/mobs/swamp/crocodile.gd"),
		preload("res://scripts/mobs/swamp/lizardman.gd"),
		preload("res://scripts/mobs/swamp/rotten_treant.gd"),
		preload("res://scripts/mobs/swamp/swamp_hydra.gd"),
	],
	[  # 5. Emberfall
		preload("res://scripts/mobs/volcano/lava_slime.gd"),
		preload("res://scripts/mobs/volcano/fire_rat.gd"),
		preload("res://scripts/mobs/volcano/ember_shroom.gd"),
		preload("res://scripts/mobs/volcano/fire_bat.gd"),
		preload("res://scripts/mobs/volcano/hell_hound.gd"),
		preload("res://scripts/mobs/volcano/magma_boar.gd"),
		preload("res://scripts/mobs/volcano/fire_imp.gd"),
		preload("res://scripts/mobs/volcano/lava_golem.gd"),
		preload("res://scripts/mobs/volcano/young_drake.gd"),
	],
	[  # 6. Duskwood
		preload("res://scripts/mobs/night_forest/shadow_slime.gd"),
		preload("res://scripts/mobs/night_forest/night_rat.gd"),
		preload("res://scripts/mobs/night_forest/glow_shroom.gd"),
		preload("res://scripts/mobs/night_forest/giant_moth.gd"),
		preload("res://scripts/mobs/night_forest/dire_wolf.gd"),
		preload("res://scripts/mobs/night_forest/dark_boar.gd"),
		preload("res://scripts/mobs/night_forest/night_stalker.gd"),
		preload("res://scripts/mobs/night_forest/elder_treant.gd"),
		preload("res://scripts/mobs/night_forest/forest_wraith.gd"),
	],
	[  # 7. Skyreach
		preload("res://scripts/mobs/sky/cloud_slime.gd"),
		preload("res://scripts/mobs/sky/sky_hare.gd"),
		preload("res://scripts/mobs/sky/puff_shroom.gd"),
		preload("res://scripts/mobs/sky/harpy.gd"),
		preload("res://scripts/mobs/sky/storm_wolf.gd"),
		preload("res://scripts/mobs/sky/ram_beast.gd"),
		preload("res://scripts/mobs/sky/sky_raider.gd"),
		preload("res://scripts/mobs/sky/stone_sentinel.gd"),
		preload("res://scripts/mobs/sky/thunder_roc.gd"),
	],
]


static func script_of(continent: int, at: int, slot: int) -> GDScript:
	return LIST[continent % LIST.size()][at * 3 + slot]


static func area(continent: int, at: int) -> Array:
	return LIST[continent % LIST.size()].slice(at * 3, at * 3 + 3).map(func(script): return script.DATA)
