# FILE: mob_roster.gd
# PURPOSE: 9 mobs bawat kontinente (3 bawat area: gitna, kanluran, silangan). Ang huli ay mini boss.
# VERSION: v1 | 2026-12-29 | bago

# Pangalan:hugis:kulay. Ang kontinente 8-33 ay inuulit muna ito (Phase 4).
const LIST := [
	"Slime:slime:7fd36b,Green Rat:rat:7a9e5a,Mushroom:shroom:d9574a,Bee:flyer:f2c230,Wolf:wolf:9a9fb0,Wild Boar:boar:8a5a3a,Goblin:humanoid:6fae4a,Treant:tree:6b8f3a,King Slime:slime:4fc8a0",
	"Sand Slime:slime:e0c070,Scorpion:scorpion:b5652f,Cactus Imp:cactus:4f9a4a,Vulture:flyer:8a6a5a,Desert Wolf:wolf:d0a060,Sand Lizard:lizard:c8a850,Bandit:humanoid:a0503c,Mummy:humanoid:d8cfb0,Scorpion King:scorpion:8a2f1f",
	"Ice Slime:slime:a8e4ff,Snow Hare:hare:f0f4ff,Frost Shroom:shroom:6fb8e8,Ice Bat:flyer:8fb0d8,Snow Wolf:wolf:e8eef8,Tusk Boar:boar:b8c0d0,Frost Goblin:humanoid:6fc0c8,Ice Golem:golem:9fd4f0,Yeti Chief:humanoid:dfefff",
	"Mud Slime:slime:7a6040,Bog Frog:frog:5f9a3a,Poison Shroom:shroom:9a4fc0,Mosquito:flyer:6a7a5a,Bog Hound:wolf:5a6a48,Crocodile:lizard:3f7a3a,Lizardman:humanoid:4a9a68,Rotten Treant:tree:6a6a3a,Swamp Hydra:hydra:2f8a70",
	"Lava Slime:slime:ff6a20,Fire Rat:rat:d8482a,Ember Shroom:shroom:ff9a30,Fire Bat:flyer:e04830,Hell Hound:wolf:8a2420,Magma Boar:boar:b8401c,Fire Imp:humanoid:ff5030,Lava Golem:golem:5a3430,Young Drake:flyer:d82818",
	"Shadow Slime:slime:5a4a8a,Night Rat:rat:4a4a6a,Glow Shroom:shroom:60e0c0,Giant Moth:flyer:b8a0d8,Dire Wolf:wolf:44485c,Dark Boar:boar:3c3248,Night Stalker:humanoid:36305a,Elder Treant:tree:2f5a4a,Forest Wraith:humanoid:8ad0c8",
	"Cloud Slime:slime:f0f4ff,Sky Hare:hare:cfe8ff,Puff Shroom:shroom:ffc8e0,Harpy:flyer:e8a8c0,Storm Wolf:wolf:6a80c8,Ram Beast:boar:e8dcc0,Sky Raider:humanoid:5090d0,Stone Sentinel:golem:b0b0b8,Thunder Roc:flyer:ffd030",
]
const MULTS := [1.0, 1.0, 1.1, 1.0, 1.1, 1.2, 1.1, 1.2, 1.3]
# May sariling icon ang tatlong dati; ang iba ay puti na tinitintahan ng kulay ng mob.
const ICONS := {"slime": "slime", "shroom": "shroom", "wolf": "wolf", "rat": "beast", "boar": "beast", "hare": "beast",
	"lizard": "beast", "frog": "beast", "scorpion": "beast", "flyer": "flyer", "humanoid": "humanoid", "golem": "humanoid",
	"tree": "tree", "cactus": "tree", "hydra": "beast"}


static func area(continent: int, at: int) -> Array:
	var all: PackedStringArray = LIST[continent % LIST.size()].split(",")
	var found := []
	for i in range(at * 3, at * 3 + 3):
		var part := all[i].split(":")
		var original := continent % LIST.size() == 0 and i in [0, 2, 4]
		found.append({"name": part[0], "shape": part[1], "color": Color(part[2]), "mult": MULTS[i], "boss": i == 8,
			"sprite": load("res://assets/mobs/%s.svg" % ICONS[part[1]]),
			"tint": Color.WHITE if original else Color(part[2])})
	return found
