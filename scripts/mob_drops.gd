# FILE: mob_drops.gd
# PURPOSE: Sariling drop ng mga mob sa lahat ng 7 tema, pati ang bihirang job drops.
# DEPENDS: loot.gd, mine_data.gd, herb_data.gd
# VERSION: v5 | 2026-12-31 | 30 drops bawat common mob ng 7 tema
extends RefCounted

const Loot := preload("res://scripts/loot.gd")
const MineData := preload("res://scripts/mine_data.gd")
const HerbData := preload("res://scripts/herb_data.gd")
const MobKin := preload("res://scripts/mob_kin.gd")
const MobTrinkets := preload("res://scripts/mob_trinkets.gd")

# ===== Pang-balance =====
const PART_CHANCE := 0.6  # isang drop bawat patay
const JUNK_CHANCE := 0.5  # kung junk ang lalabas sa halip na useful
const RARE_CHANCE := 0.15  # job drop (JOB_PARTS)
const JOB_CHANCE := 0.4  # powder (Mushroom), herb (Treant), ore (Goblin)
const KING_GOLD := 1.5

# 15 useful (pang-recipe), 10 junk (pambenta), 5 job (mining, farming, fishing) bawat mob.
const PARTS := {
	"Slime": ["Slime Gel", "Normal Rock", "Leaves", "Slime Core", "Slime Jelly", "Slime Membrane", "Sticky Fluid", "Clear Gel", "Green Gel", "Slime Nucleus", "Elastic Goo", "Slime Essence", "Healing Ooze", "Gel Droplet", "Slime Crystal"],
	"Green Rat": ["Rat Teeth", "Rat Tail", "Rat Skin", "Rat Liver", "Rat Eyes", "Rat Skull", "Rat Saliva", "Rat Intestines", "Rat Claw", "Rat Whisker", "Rat Fur", "Rat Fang", "Rat Heart", "Rat Meat", "Rat Ear"],
	"Mushroom": ["Raw Poison Mushroom", "Raw Solid Mushroom", "Branches", "Roots", "Mushroom Cap", "Mushroom Stem", "Mushroom Spores", "Mushroom Gills", "Glowing Cap", "Fungal Thread", "Spore Sac", "Tough Fungus", "Mushroom Ring", "Mushroom Essence", "Red Cap"],
	"Bee": ["Bee Wing", "Bee Stinger", "Honey", "Honeycomb", "Beeswax", "Royal Jelly", "Bee Venom", "Pollen", "Bee Antenna", "Bee Eye", "Bee Leg", "Bee Fuzz", "Nectar", "Propolis", "Queen Scent"],
	"Wolf": ["Wolf Claws", "Wolf Giant Teeth", "Wolf Skull", "Wolf Fur", "Wolf Eyes", "Wolf Liver", "Wolf Intestines", "Wolf Heart", "Wolf Brain", "Wolf Tail", "Wolf Meat", "Wolf Skin", "Wolf Fang", "Wolf Paw", "Wolf Ear"],
	"Wild Boar": ["Boar Horns", "Boar Skull", "Boar Tail", "Boar Liver", "Boar Eyes", "Boar Intestines", "Boar Leg Chunk", "Boar Rib Chunk", "Boar Meat", "Boar Hide", "Boar Tusk", "Boar Fat", "Boar Hoof", "Boar Snout", "Boar Heart"],
	"Goblin": ["Small Goblin Fang", "Goblin Head", "Goblin Hand", "Green Goblin Skin", "Goblin Ear", "Goblin Tooth", "Goblin Eye", "Goblin Heart", "Goblin Nose", "Goblin Cloth", "Goblin Dagger Shard", "Goblin Charm", "Goblin Blood", "Goblin Bone", "Goblin Belt"],
	"Treant": ["Small Branch", "Medium Branch", "Large Branch", "Leaves", "Flowers", "Treant Bark", "Treant Heartwood", "Treant Sap", "Treant Seed", "Living Vine", "Ancient Leaf", "Treant Eye", "Hardwood Plank", "Resin", "Treant Core"],
	"King Slime": ["Broken Crown", "Refined Gel", "Slime Gel", "Leaves", "King Slime Core", "Royal Gel", "Crown Shard", "King Slime Essence", "Golden Ooze", "Royal Membrane", "King Jelly", "Slime Scepter Piece", "Crown Jewel Fragment", "Giant Nucleus", "Royal Seal"],
	# Sunscar (desert)
	"Sand Slime": ["Sand Slime Core", "Sandy Gel", "Desert Jelly", "Sand Membrane", "Grainy Goo", "Heat Gel", "Sand Nucleus", "Amber Essence", "Cactus Water Drop", "Glass Bead", "Dune Crystal", "Warm Ooze", "Sand Pearl", "Mirage Droplet", "Golden Grit"],
	"Cactus Imp": ["Cactus Needle", "Cactus Flesh", "Cactus Flower", "Cactus Fruit", "Imp Horn", "Imp Claw", "Imp Tail", "Thorn Core", "Green Spine", "Cactus Juice", "Imp Eye", "Cactus Seed", "Prickly Skin", "Desert Nectar", "Imp Essence"],
	"Sand Lizard": ["Lizard Scale", "Lizard Claw", "Lizard Fang", "Lizard Tail", "Lizard Skin", "Lizard Eye", "Lizard Tongue", "Lizard Heart", "Lizard Meat", "Lizard Liver", "Lizard Spine", "Frill Membrane", "Sand Scale", "Lizard Egg", "Lizard Blood"],
	"Bandit": ["Bandit Mask", "Bandit Scarf", "Bandit Dagger Blade", "Leather Strap", "Bandit Belt", "Bandit Boot Leather", "Lockpick", "Stolen Ring Band", "Coin Pouch Cloth", "Throwing Knife", "Bandit Badge", "Desert Cloak Cloth", "Iron Buckle", "Bowstring", "Smoke Powder"],
	"Desert Wolf": ["Desert Wolf Fur", "Desert Wolf Claw", "Desert Wolf Fang", "Desert Wolf Skin", "Desert Wolf Tail", "Desert Wolf Eye", "Desert Wolf Heart", "Desert Wolf Meat", "Desert Wolf Liver", "Desert Wolf Skull", "Desert Wolf Paw", "Desert Wolf Ear", "Desert Wolf Brain", "Desert Wolf Intestines", "Desert Wolf Whisker"],
	"Mummy": ["Mummy Wrap", "Ancient Bandage", "Mummy Bone", "Mummy Hand", "Mummy Skull", "Cursed Linen", "Embalming Oil", "Ancient Amulet", "Scarab Charm", "Tomb Dust", "Mummy Heart", "Golden Thread", "Canopic Shard", "Pharaoh Seal Piece", "Cursed Essence"],
	"Scorpion": ["Scorpion Stinger", "Scorpion Claw", "Scorpion Shell", "Scorpion Venom", "Scorpion Tail", "Scorpion Leg", "Scorpion Eye", "Venom Sac", "Chitin Plate", "Scorpion Meat", "Scorpion Fang", "Hard Carapace", "Scorpion Heart", "Pincer Tip", "Toxin Gland"],
	"Vulture": ["Vulture Feather", "Vulture Beak", "Vulture Talon", "Vulture Wing", "Vulture Eye", "Vulture Meat", "Vulture Skull", "Flight Feather", "Vulture Claw", "Vulture Heart", "Vulture Liver", "Hollow Bone", "Vulture Down", "Vulture Egg", "Sharp Quill"],
	"Scorpion King": ["King Stinger", "King Pincer", "Royal Carapace", "King Venom", "King Scorpion Core", "Golden Chitin", "King Venom Sac", "Crown Horn", "Royal Claw", "King Eye", "King Tail Segment", "Royal Toxin", "Sand Throne Shard", "King Heart", "Emperor Scale"],
	# Frostholm (snow)
	"Ice Slime": ["Ice Slime Core", "Frozen Gel", "Frost Jelly", "Ice Membrane", "Chilled Goo", "Snow Gel", "Ice Nucleus", "Frost Essence", "Cold Droplet", "Ice Pearl", "Glacier Crystal", "Blue Ooze", "Frozen Bubble", "Rime Shard", "Winter Dew"],
	"Snow Hare": ["Hare Fur", "Hare Ear", "Hare Foot", "Hare Tail", "Hare Meat", "Hare Skin", "Hare Eye", "Hare Tooth", "Hare Heart", "Hare Liver", "White Pelt", "Soft Down", "Hare Whisker", "Hare Bone", "Lucky Paw"],
	"Frost Shroom": ["Frost Cap", "Frost Stem", "Frost Spores", "Frost Gills", "Ice Fungus", "Frozen Thread", "Cold Spore Sac", "Blue Mushroom Ring", "Frost Shroom Essence", "Icy Cap", "Snow Truffle", "Chill Powder", "Glowing Frost Cap", "Hard Ice Stem", "Winter Fungus"],
	"Frost Goblin": ["Frost Goblin Ear", "Frost Goblin Tooth", "Frost Goblin Eye", "Frost Goblin Heart", "Frost Goblin Nose", "Frost Goblin Skin", "Frost Goblin Head", "Frost Goblin Hand", "Frost Goblin Fang", "Fur Cloth", "Ice Dagger Shard", "Frost Charm", "Frost Goblin Bone", "Frost Goblin Belt", "Blue Goblin Blood"],
	"Snow Wolf": ["Snow Wolf Fur", "Snow Wolf Claw", "Snow Wolf Fang", "Snow Wolf Skin", "Snow Wolf Tail", "Snow Wolf Eye", "Snow Wolf Heart", "Snow Wolf Meat", "Snow Wolf Liver", "Snow Wolf Skull", "Snow Wolf Paw", "Snow Wolf Ear", "Snow Wolf Brain", "Snow Wolf Intestines", "Snow Wolf Whisker"],
	"Ice Bat": ["Ice Bat Wing", "Ice Bat Fang", "Ice Bat Ear", "Ice Bat Claw", "Ice Bat Eye", "Ice Bat Membrane", "Ice Bat Heart", "Ice Bat Fur", "Ice Bat Skull", "Ice Bat Blood", "Frost Sac", "Echo Gland", "Ice Bat Meat", "Ice Bat Tongue", "Thin Ice Bone"],
	"Tusk Boar": ["Ivory Tusk", "Thick Boar Hide", "Winter Boar Fat", "Tusk Boar Hoof", "Tusk Boar Snout", "Tusk Boar Heart", "Tusk Boar Liver", "Tusk Boar Meat", "Tusk Boar Skull", "Tusk Boar Tail", "Tusk Boar Eye", "Shaggy Bristle", "Tusk Boar Rib", "Tusk Boar Leg", "Tusk Boar Horn"],
	"Ice Golem": ["Ice Golem Core", "Ice Block", "Golem Heart Crystal", "Frozen Rune", "Golem Arm Shard", "Golem Eye Gem", "Permafrost Chunk", "Glacier Plate", "Ancient Ice", "Golem Finger", "Rune Fragment", "Hard Rime", "Golem Shoulder Stone", "Frozen Gear", "Cold Soul Shard"],
	"Yeti Chief": ["Yeti Fur", "Yeti Horn", "Yeti Claw", "Yeti Fang", "Yeti Heart", "Chief Necklace", "Yeti Hide", "Yeti Skull", "Yeti Hand", "Yeti Eye", "Chief Totem", "Yeti Blood", "Yeti Foot", "Chief Headdress Feather", "Yeti Core"],
	# Mirefen (swamp)
	"Bog Frog": ["Bog Frog Leg", "Bog Frog Skin", "Bog Frog Eye", "Bog Frog Tongue", "Bog Frog Slime", "Bog Frog Toe", "Bog Frog Heart", "Bog Frog Liver", "Bog Frog Meat", "Bog Frog Bone", "Bog Frog Venom Gland", "Bog Frog Egg", "Bog Frog Throat Sac", "Bog Frog Skull", "Bog Frog Blood"],
	"Mud Slime": ["Mud Slime Core", "Mud Slime Gel", "Mud Slime Jelly", "Mud Slime Membrane", "Mud Slime Goo", "Mud Slime Nucleus", "Mud Slime Essence", "Mud Slime Droplet", "Mud Slime Pearl", "Mud Slime Crystal Drop", "Mud Slime Ooze", "Mud Slime Bubble", "Mud Slime Shard", "Mud Slime Dew", "Mud Slime Extract"],
	"Mosquito": ["Mosquito Wing", "Mosquito Fang", "Mosquito Claw", "Mosquito Eye", "Mosquito Membrane", "Mosquito Heart", "Mosquito Stinger", "Mosquito Blood", "Mosquito Feeler", "Mosquito Down", "Mosquito Meat", "Mosquito Tongue", "Mosquito Skull", "Mosquito Thin Bone", "Mosquito Gland"],
	"Poison Shroom": ["Poison Shroom Cap", "Poison Shroom Stem", "Poison Shroom Spores", "Poison Shroom Gills", "Poison Shroom Thread", "Poison Shroom Spore Sac", "Poison Shroom Ring", "Poison Shroom Essence", "Poison Shroom Powder", "Poison Shroom Fungus", "Poison Shroom Truffle", "Poison Shroom Root", "Poison Shroom Bulb", "Poison Shroom Sap", "Poison Shroom Glow Dust"],
	"Lizardman": ["Lizardman Ear", "Lizardman Tooth", "Lizardman Eye", "Lizardman Heart", "Lizardman Hand", "Lizardman Charm", "Lizardman Cloth", "Lizardman Belt", "Lizardman Blade Shard", "Lizardman Bone", "Lizardman Blood", "Lizardman Badge", "Lizardman Mask", "Lizardman Buckle", "Lizardman Essence"],
	"Bog Hound": ["Bog Hound Fur", "Bog Hound Claw", "Bog Hound Fang", "Bog Hound Skin", "Bog Hound Tail", "Bog Hound Eye", "Bog Hound Heart", "Bog Hound Meat", "Bog Hound Liver", "Bog Hound Skull", "Bog Hound Paw", "Bog Hound Ear", "Bog Hound Brain", "Bog Hound Intestines", "Bog Hound Whisker"],
	"Crocodile": ["Crocodile Scale", "Crocodile Claw", "Crocodile Fang", "Crocodile Tail", "Crocodile Skin", "Crocodile Eye", "Crocodile Tongue", "Crocodile Heart", "Crocodile Meat", "Crocodile Liver", "Crocodile Spine", "Crocodile Jaw", "Crocodile Egg", "Crocodile Blood", "Crocodile Armor Plate"],
	"Rotten Treant": ["Rotten Treant Bark", "Rotten Treant Heartwood", "Rotten Treant Sap", "Rotten Treant Seed", "Rotten Treant Vine", "Rotten Treant Old Leaf", "Rotten Treant Eye Knot", "Rotten Treant Plank", "Rotten Treant Resin", "Rotten Treant Core", "Rotten Treant Branch", "Rotten Treant Root", "Rotten Treant Thorn", "Rotten Treant Flower", "Rotten Treant Fiber"],
	"Swamp Hydra": ["Swamp Hydra Head", "Swamp Hydra Fang", "Swamp Hydra Scale", "Swamp Hydra Venom", "Swamp Hydra Heart", "Swamp Hydra Blood", "Swamp Hydra Eye", "Swamp Hydra Claw", "Swamp Hydra Tail", "Swamp Hydra Skin", "Swamp Hydra Spine", "Swamp Hydra Liver", "Swamp Hydra Neck Bone", "Swamp Hydra Core", "Swamp Hydra Horn"],
	# Emberfall (volcano)
	"Lava Slime": ["Lava Slime Core", "Lava Slime Gel", "Lava Slime Jelly", "Lava Slime Membrane", "Lava Slime Goo", "Lava Slime Nucleus", "Lava Slime Essence", "Lava Slime Droplet", "Lava Slime Pearl", "Lava Slime Crystal Drop", "Lava Slime Ooze", "Lava Slime Bubble", "Lava Slime Shard", "Lava Slime Dew", "Lava Slime Extract"],
	"Fire Rat": ["Fire Rat Claw", "Fire Rat Whisker", "Fire Rat Fur", "Fire Rat Fang", "Fire Rat Heart", "Fire Rat Meat", "Fire Rat Ear", "Fire Rat Tail", "Fire Rat Skin", "Fire Rat Liver", "Fire Rat Eye", "Fire Rat Skull", "Fire Rat Saliva", "Fire Rat Intestines", "Fire Rat Paw"],
	"Ember Shroom": ["Ember Shroom Cap", "Ember Shroom Stem", "Ember Shroom Spores", "Ember Shroom Gills", "Ember Shroom Thread", "Ember Shroom Spore Sac", "Ember Shroom Ring", "Ember Shroom Essence", "Ember Shroom Powder", "Ember Shroom Fungus", "Ember Shroom Truffle", "Ember Shroom Root", "Ember Shroom Bulb", "Ember Shroom Sap", "Ember Shroom Glow Dust"],
	"Fire Imp": ["Fire Imp Ear", "Fire Imp Tooth", "Fire Imp Eye", "Fire Imp Heart", "Fire Imp Hand", "Fire Imp Charm", "Fire Imp Cloth", "Fire Imp Belt", "Fire Imp Blade Shard", "Fire Imp Bone", "Fire Imp Blood", "Fire Imp Badge", "Fire Imp Mask", "Fire Imp Buckle", "Fire Imp Essence"],
	"Hell Hound": ["Hell Hound Fur", "Hell Hound Claw", "Hell Hound Fang", "Hell Hound Skin", "Hell Hound Tail", "Hell Hound Eye", "Hell Hound Heart", "Hell Hound Meat", "Hell Hound Liver", "Hell Hound Skull", "Hell Hound Paw", "Hell Hound Ear", "Hell Hound Brain", "Hell Hound Intestines", "Hell Hound Whisker"],
	"Fire Bat": ["Fire Bat Wing", "Fire Bat Fang", "Fire Bat Claw", "Fire Bat Eye", "Fire Bat Membrane", "Fire Bat Heart", "Fire Bat Stinger", "Fire Bat Blood", "Fire Bat Feeler", "Fire Bat Down", "Fire Bat Meat", "Fire Bat Tongue", "Fire Bat Skull", "Fire Bat Thin Bone", "Fire Bat Gland"],
	"Magma Boar": ["Magma Boar Hide", "Magma Boar Tusk", "Magma Boar Fat", "Magma Boar Hoof", "Magma Boar Snout", "Magma Boar Heart", "Magma Boar Liver", "Magma Boar Meat", "Magma Boar Skull", "Magma Boar Tail", "Magma Boar Eye", "Magma Boar Bristle", "Magma Boar Rib", "Magma Boar Leg", "Magma Boar Horn"],
	"Lava Golem": ["Lava Golem Core", "Lava Golem Stone Block", "Lava Golem Heart Crystal", "Lava Golem Rune", "Lava Golem Arm Shard", "Lava Golem Eye Gem", "Lava Golem Chunk", "Lava Golem Plate", "Lava Golem Ancient Rock", "Lava Golem Finger", "Lava Golem Rune Fragment", "Lava Golem Hard Shell", "Lava Golem Shoulder Stone", "Lava Golem Gear", "Lava Golem Soul Shard"],
	"Young Drake": ["Young Drake Head", "Young Drake Fang", "Young Drake Scale", "Young Drake Venom", "Young Drake Heart", "Young Drake Blood", "Young Drake Eye", "Young Drake Claw", "Young Drake Tail", "Young Drake Skin", "Young Drake Spine", "Young Drake Liver", "Young Drake Neck Bone", "Young Drake Core", "Young Drake Horn"],
	# Duskwood (night forest)
	"Shadow Slime": ["Shadow Slime Core", "Shadow Slime Gel", "Shadow Slime Jelly", "Shadow Slime Membrane", "Shadow Slime Goo", "Shadow Slime Nucleus", "Shadow Slime Essence", "Shadow Slime Droplet", "Shadow Slime Pearl", "Shadow Slime Crystal Drop", "Shadow Slime Ooze", "Shadow Slime Bubble", "Shadow Slime Shard", "Shadow Slime Dew", "Shadow Slime Extract"],
	"Night Rat": ["Night Rat Claw", "Night Rat Whisker", "Night Rat Fur", "Night Rat Fang", "Night Rat Heart", "Night Rat Meat", "Night Rat Ear", "Night Rat Tail", "Night Rat Skin", "Night Rat Liver", "Night Rat Eye", "Night Rat Skull", "Night Rat Saliva", "Night Rat Intestines", "Night Rat Paw"],
	"Glow Shroom": ["Glow Shroom Cap", "Glow Shroom Stem", "Glow Shroom Spores", "Glow Shroom Gills", "Glow Shroom Thread", "Glow Shroom Spore Sac", "Glow Shroom Ring", "Glow Shroom Essence", "Glow Shroom Powder", "Glow Shroom Fungus", "Glow Shroom Truffle", "Glow Shroom Root", "Glow Shroom Bulb", "Glow Shroom Sap", "Glow Shroom Glow Dust"],
	"Night Stalker": ["Night Stalker Ear", "Night Stalker Tooth", "Night Stalker Eye", "Night Stalker Heart", "Night Stalker Hand", "Night Stalker Charm", "Night Stalker Cloth", "Night Stalker Belt", "Night Stalker Blade Shard", "Night Stalker Bone", "Night Stalker Blood", "Night Stalker Badge", "Night Stalker Mask", "Night Stalker Buckle", "Night Stalker Essence"],
	"Dire Wolf": ["Dire Wolf Fur", "Dire Wolf Claw", "Dire Wolf Fang", "Dire Wolf Skin", "Dire Wolf Tail", "Dire Wolf Eye", "Dire Wolf Heart", "Dire Wolf Meat", "Dire Wolf Liver", "Dire Wolf Skull", "Dire Wolf Paw", "Dire Wolf Ear", "Dire Wolf Brain", "Dire Wolf Intestines", "Dire Wolf Whisker"],
	"Giant Moth": ["Giant Moth Wing", "Giant Moth Fang", "Giant Moth Claw", "Giant Moth Eye", "Giant Moth Membrane", "Giant Moth Heart", "Giant Moth Stinger", "Giant Moth Blood", "Giant Moth Feeler", "Giant Moth Down", "Giant Moth Meat", "Giant Moth Tongue", "Giant Moth Skull", "Giant Moth Thin Bone", "Giant Moth Gland"],
	"Dark Boar": ["Dark Boar Hide", "Dark Boar Tusk", "Dark Boar Fat", "Dark Boar Hoof", "Dark Boar Snout", "Dark Boar Heart", "Dark Boar Liver", "Dark Boar Meat", "Dark Boar Skull", "Dark Boar Tail", "Dark Boar Eye", "Dark Boar Bristle", "Dark Boar Rib", "Dark Boar Leg", "Dark Boar Horn"],
	"Elder Treant": ["Elder Treant Bark", "Elder Treant Heartwood", "Elder Treant Sap", "Elder Treant Seed", "Elder Treant Vine", "Elder Treant Old Leaf", "Elder Treant Eye Knot", "Elder Treant Plank", "Elder Treant Resin", "Elder Treant Core", "Elder Treant Branch", "Elder Treant Root", "Elder Treant Thorn", "Elder Treant Flower", "Elder Treant Fiber"],
	"Forest Wraith": ["Forest Wraith Ear", "Forest Wraith Tooth", "Forest Wraith Eye", "Forest Wraith Heart", "Forest Wraith Hand", "Forest Wraith Charm", "Forest Wraith Cloth", "Forest Wraith Belt", "Forest Wraith Blade Shard", "Forest Wraith Bone", "Forest Wraith Blood", "Forest Wraith Badge", "Forest Wraith Mask", "Forest Wraith Buckle", "Forest Wraith Essence"],
	# Skyreach (sky)
	"Cloud Slime": ["Cloud Slime Core", "Cloud Slime Gel", "Cloud Slime Jelly", "Cloud Slime Membrane", "Cloud Slime Goo", "Cloud Slime Nucleus", "Cloud Slime Essence", "Cloud Slime Droplet", "Cloud Slime Pearl", "Cloud Slime Crystal Drop", "Cloud Slime Ooze", "Cloud Slime Bubble", "Cloud Slime Shard", "Cloud Slime Dew", "Cloud Slime Extract"],
	"Sky Hare": ["Sky Hare Fur", "Sky Hare Ear", "Sky Hare Foot", "Sky Hare Tail", "Sky Hare Meat", "Sky Hare Skin", "Sky Hare Eye", "Sky Hare Tooth", "Sky Hare Heart", "Sky Hare Liver", "Sky Hare Pelt", "Sky Hare Down", "Sky Hare Whisker", "Sky Hare Bone", "Sky Hare Lucky Paw"],
	"Puff Shroom": ["Puff Shroom Cap", "Puff Shroom Stem", "Puff Shroom Spores", "Puff Shroom Gills", "Puff Shroom Thread", "Puff Shroom Spore Sac", "Puff Shroom Ring", "Puff Shroom Essence", "Puff Shroom Powder", "Puff Shroom Fungus", "Puff Shroom Truffle", "Puff Shroom Root", "Puff Shroom Bulb", "Puff Shroom Sap", "Puff Shroom Glow Dust"],
	"Sky Raider": ["Sky Raider Ear", "Sky Raider Tooth", "Sky Raider Eye", "Sky Raider Heart", "Sky Raider Hand", "Sky Raider Charm", "Sky Raider Cloth", "Sky Raider Belt", "Sky Raider Blade Shard", "Sky Raider Bone", "Sky Raider Blood", "Sky Raider Badge", "Sky Raider Mask", "Sky Raider Buckle", "Sky Raider Essence"],
	"Storm Wolf": ["Storm Wolf Fur", "Storm Wolf Claw", "Storm Wolf Fang", "Storm Wolf Skin", "Storm Wolf Tail", "Storm Wolf Eye", "Storm Wolf Heart", "Storm Wolf Meat", "Storm Wolf Liver", "Storm Wolf Skull", "Storm Wolf Paw", "Storm Wolf Ear", "Storm Wolf Brain", "Storm Wolf Intestines", "Storm Wolf Whisker"],
	"Harpy": ["Harpy Wing", "Harpy Fang", "Harpy Claw", "Harpy Eye", "Harpy Membrane", "Harpy Heart", "Harpy Stinger", "Harpy Blood", "Harpy Feeler", "Harpy Down", "Harpy Meat", "Harpy Tongue", "Harpy Skull", "Harpy Thin Bone", "Harpy Gland"],
	"Ram Beast": ["Ram Beast Hide", "Ram Beast Tusk", "Ram Beast Fat", "Ram Beast Hoof", "Ram Beast Snout", "Ram Beast Heart", "Ram Beast Liver", "Ram Beast Meat", "Ram Beast Skull", "Ram Beast Tail", "Ram Beast Eye", "Ram Beast Bristle", "Ram Beast Rib", "Ram Beast Leg", "Ram Beast Horn"],
	"Stone Sentinel": ["Stone Sentinel Core", "Stone Sentinel Stone Block", "Stone Sentinel Heart Crystal", "Stone Sentinel Rune", "Stone Sentinel Arm Shard", "Stone Sentinel Eye Gem", "Stone Sentinel Chunk", "Stone Sentinel Plate", "Stone Sentinel Ancient Rock", "Stone Sentinel Finger", "Stone Sentinel Rune Fragment", "Stone Sentinel Hard Shell", "Stone Sentinel Shoulder Stone", "Stone Sentinel Gear", "Stone Sentinel Soul Shard"],
	"Thunder Roc": ["Thunder Roc Wing", "Thunder Roc Fang", "Thunder Roc Claw", "Thunder Roc Eye", "Thunder Roc Membrane", "Thunder Roc Heart", "Thunder Roc Stinger", "Thunder Roc Blood", "Thunder Roc Feeler", "Thunder Roc Down", "Thunder Roc Meat", "Thunder Roc Tongue", "Thunder Roc Skull", "Thunder Roc Thin Bone", "Thunder Roc Gland"],
}
const JUNK := {
	"Slime": ["Dirty Slime", "Dried Gel", "Muddy Pebble", "Wet Twig", "Old Button", "Torn Cloth", "Bent Nail", "Soggy Paper", "Empty Shell", "Broken Bottle"],
	"Green Rat": ["Moldy Cheese", "Chewed Rope", "Gnawed Bone", "Dirty Fur Ball", "Rusty Key", "Stale Bread", "Cracked Seed", "Torn Sack", "Old Coin Piece", "Bent Fork"],
	"Mushroom": ["Rotten Cap", "Wilted Stem", "Slimy Fungus", "Dry Spore Dust", "Dirty Soil", "Broken Cap", "Moldy Bark", "Worm Cast", "Dead Leaf", "Small Pebble"],
	"Bee": ["Cracked Comb", "Sticky Wax", "Dead Bee", "Torn Wing", "Wilted Petal", "Spoiled Honey", "Dusty Pollen", "Dry Twig", "Hive Scrap", "Broken Stinger"],
	"Wolf": ["Broken Wolf Fang", "Matted Fur", "Chewed Bone", "Flea Bitten Hide", "Cracked Claw", "Old Collar", "Muddy Paw Print", "Dried Meat Scrap", "Torn Ear", "Splintered Bone"],
	"Wild Boar": ["Muddy Hide", "Chipped Tusk", "Coarse Bristle", "Rotten Apple Core", "Cracked Hoof", "Dirt Clod", "Chewed Acorn", "Broken Root", "Old Arrowhead", "Swine Drool"],
	"Goblin": ["Rusty Spoon", "Broken Club", "Filthy Rag", "Cracked Bowl", "Fake Coin", "Torn Boot", "Stinky Sock", "Snapped Bowstring", "Dented Cup", "Chipped Stone Axe"],
	"Treant": ["Rotten Wood", "Dead Twig", "Dry Leaves", "Cracked Bark", "Bird Nest Scrap", "Termite Wood", "Moss Patch", "Broken Root Tip", "Withered Flower", "Sawdust"],
	"King Slime": ["Murky Royal Gel", "Tarnished Crown Bit", "Dried King Slime", "Cracked Fake Jewel", "Soaked Banner", "Rusty Goblet", "Torn Royal Cape", "Bent Scepter", "Slimy Pebble", "Old Proclamation"],
	# Sunscar (desert)
	"Sand Slime": ["Dry Sand Lump", "Cracked Gel", "Gritty Slime", "Sun Bleached Pebble", "Broken Pottery", "Torn Sandal", "Rusty Buckle", "Empty Waterskin", "Dead Scarab Shell", "Bent Tent Peg"],
	"Cactus Imp": ["Broken Needle", "Shriveled Pad", "Dry Spine", "Rotten Fruit", "Imp Toenail", "Sand Filled Flower", "Cracked Horn", "Withered Root", "Burnt Thorn", "Sticky Pulp"],
	"Sand Lizard": ["Shed Skin", "Broken Claw", "Cracked Scale", "Half Eaten Beetle", "Dry Tail Tip", "Sand Clump", "Chipped Fang", "Old Eggshell", "Dusty Bone", "Smelly Scrap"],
	"Bandit": ["Torn Mask", "Broken Knife", "Empty Pouch", "Forged Coin", "Stale Jerky", "Ripped Glove", "Cracked Flask", "Old Wanted Poster", "Snapped Lockpick", "Frayed Rope"],
	"Desert Wolf": ["Sandy Fur Clump", "Broken Desert Fang", "Chipped Claw", "Gnawed Camel Bone", "Flea Ridden Pelt", "Torn Desert Ear", "Dry Meat Strip", "Old Snare", "Cracked Rib", "Dusty Paw Pad"],
	"Mummy": ["Rotten Bandage", "Crumbled Bone", "Moldy Linen", "Broken Urn", "Fake Scarab", "Faded Papyrus", "Dead Moth", "Cracked Tile", "Old Tooth", "Tarnished Bracelet"],
	"Scorpion": ["Cracked Shell", "Broken Stinger Tip", "Dry Leg", "Molted Skin", "Leaking Sac", "Chipped Pincer", "Sandy Chitin", "Dead Larva", "Old Husk", "Snapped Tail"],
	"Vulture": ["Broken Feather", "Cracked Beak", "Rotten Carrion", "Nest Twig", "Dirty Down", "Chipped Talon", "Bird Dropping", "Empty Eggshell", "Picked Bone", "Shiny Trash"],
	"Scorpion King": ["Dull Royal Shell", "Broken Crown Horn", "Dried Royal Venom", "Cracked King Plate", "Worn Throne Rubble", "Old Offering Bowl", "Faded Royal Cloth", "Bent Gold Trinket", "Molted King Leg", "Sandy Scepter"],
	# Frostholm (snow)
	"Ice Slime": ["Slushy Lump", "Melted Gel", "Dirty Snowball", "Cracked Icicle", "Frozen Pebble", "Lost Mitten", "Broken Sled Nail", "Soggy Wool", "Icy Twig", "Numb Shell"],
	"Snow Hare": ["Matted White Fur", "Chewed Twig", "Broken Hare Tooth", "Frozen Carrot Top", "Torn Pelt", "Snowy Dropping", "Old Burrow Grass", "Cracked Small Bone", "Wet Fluff", "Nibbled Bark"],
	"Frost Shroom": ["Frozen Rotten Cap", "Shriveled Frost Stem", "Icy Slime Fungus", "Stale Spore Ice", "Frozen Soil", "Snapped Frost Cap", "Frosted Mold", "Ice Worm Cast", "Brown Snow Leaf", "Grit Ice"],
	"Frost Goblin": ["Rusty Ice Pick", "Broken Frost Club", "Frozen Rag", "Cracked Horn Cup", "Fake Silver Coin", "Torn Fur Boot", "Frozen Sock", "Snapped Sling", "Dented Lantern", "Chipped Ice Axe"],
	"Snow Wolf": ["Icy Fur Clump", "Broken Snow Fang", "Frostbitten Claw", "Frozen Gnawed Bone", "Ragged White Hide", "Torn Snow Ear", "Frozen Meat Scrap", "Rusted Trap Spring", "Cracked Frozen Rib", "Numb Paw Pad"],
	"Ice Bat": ["Torn Bat Wing", "Cracked Bat Fang", "Frozen Guano", "Broken Small Claw", "Dry Wing Skin", "Cave Icicle Chip", "Dead Frost Moth", "Dusty Fur Tuft", "Split Ear", "Frozen Droppings"],
	"Tusk Boar": ["Chipped Ivory", "Frozen Mud Hide", "Stiff Bristle", "Frozen Acorn Shell", "Split Hoof", "Icy Dirt Clod", "Gnawed Pine Cone", "Snapped Pine Root", "Broken Spear Tip", "Frozen Drool"],
	"Ice Golem": ["Cracked Ice Block", "Melting Chunk", "Faded Rune Chip", "Gravel Ice", "Broken Golem Toe", "Dirty Glacier Bit", "Hollow Stone", "Frozen Mud", "Dull Ice Gem", "Splintered Plate"],
	"Yeti Chief": ["Matted Yeti Hair", "Broken Totem", "Cracked Yeti Nail", "Old Bone Necklace", "Frozen Leftovers", "Torn Hide Drum", "Chipped Horn Tip", "Smelly Fur Ball", "Snapped Club Handle", "Frosted Bead"],
	# Mirefen (swamp)
	"Bog Frog": ["Bog Frog Shriveled Leg", "Bog Frog Peeled Skin", "Bog Frog Cloudy Eye", "Bog Frog Sticky Spit", "Bog Frog Broken Toe", "Bog Frog Muddy Wart", "Bog Frog Dead Tadpole", "Bog Frog Dry Membrane", "Bog Frog Cracked Bone", "Bog Frog Swamp Gunk"],
	"Mud Slime": ["Mud Slime Dried Lump", "Mud Slime Cracked Gel", "Mud Slime Dirty Goo", "Mud Slime Stale Jelly", "Mud Slime Empty Skin", "Mud Slime Gritty Ooze", "Mud Slime Burst Bubble", "Mud Slime Cloudy Drop", "Mud Slime Stuck Pebble", "Mud Slime Soggy Twig"],
	"Mosquito": ["Mosquito Torn Wing", "Mosquito Cracked Fang", "Mosquito Broken Claw", "Mosquito Dry Husk", "Mosquito Dusty Fluff", "Mosquito Split Feeler", "Mosquito Bent Stinger", "Mosquito Droppings", "Mosquito Picked Bone", "Mosquito Faded Down"],
	"Poison Shroom": ["Poison Shroom Rotten Cap", "Poison Shroom Wilted Stem", "Poison Shroom Moldy Gill", "Poison Shroom Dry Dust", "Poison Shroom Snapped Root", "Poison Shroom Broken Ring", "Poison Shroom Slimy Lump", "Poison Shroom Worm Hole Piece", "Poison Shroom Soil Clump", "Poison Shroom Brown Flake"],
	"Lizardman": ["Lizardman Torn Rag", "Lizardman Broken Weapon", "Lizardman Fake Coin", "Lizardman Cracked Cup", "Lizardman Worn Boot", "Lizardman Old Glove", "Lizardman Snapped Cord", "Lizardman Dented Buckle", "Lizardman Stale Ration", "Lizardman Bent Pin"],
	"Bog Hound": ["Bog Hound Matted Fur", "Bog Hound Broken Fang", "Bog Hound Chipped Claw", "Bog Hound Gnawed Bone", "Bog Hound Ragged Pelt", "Bog Hound Torn Ear", "Bog Hound Meat Scrap", "Bog Hound Old Collar", "Bog Hound Cracked Rib", "Bog Hound Worn Paw Pad"],
	"Crocodile": ["Crocodile Shed Skin", "Crocodile Broken Claw", "Crocodile Cracked Scale", "Crocodile Chipped Tooth", "Crocodile Dry Tail Tip", "Crocodile Old Eggshell", "Crocodile Mud Clump", "Crocodile Half Eaten Fish", "Crocodile Split Plate", "Crocodile Smelly Scrap"],
	"Rotten Treant": ["Rotten Treant Rotten Wood", "Rotten Treant Dead Twig", "Rotten Treant Dry Leaves", "Rotten Treant Cracked Bark", "Rotten Treant Termite Chip", "Rotten Treant Moss Patch", "Rotten Treant Root Tip", "Rotten Treant Withered Flower", "Rotten Treant Sawdust", "Rotten Treant Bird Nest Scrap"],
	"Swamp Hydra": ["Swamp Hydra Severed Stump", "Swamp Hydra Broken Fang", "Swamp Hydra Loose Scale", "Swamp Hydra Spoiled Venom", "Swamp Hydra Cracked Claw", "Swamp Hydra Shed Skin", "Swamp Hydra Mud Caked Spine", "Swamp Hydra Dull Horn", "Swamp Hydra Rotten Flesh", "Swamp Hydra Swamp Weed Tangle"],
	# Emberfall (volcano)
	"Lava Slime": ["Lava Slime Dried Lump", "Lava Slime Cracked Gel", "Lava Slime Dirty Goo", "Lava Slime Stale Jelly", "Lava Slime Empty Skin", "Lava Slime Gritty Ooze", "Lava Slime Burst Bubble", "Lava Slime Cloudy Drop", "Lava Slime Stuck Pebble", "Lava Slime Soggy Twig"],
	"Fire Rat": ["Fire Rat Moldy Crumb", "Fire Rat Chewed Rope", "Fire Rat Gnawed Bone", "Fire Rat Fur Ball", "Fire Rat Rusty Key", "Fire Rat Stale Bread", "Fire Rat Cracked Seed", "Fire Rat Torn Sack", "Fire Rat Old Coin Piece", "Fire Rat Bent Fork"],
	"Ember Shroom": ["Ember Shroom Rotten Cap", "Ember Shroom Wilted Stem", "Ember Shroom Moldy Gill", "Ember Shroom Dry Dust", "Ember Shroom Snapped Root", "Ember Shroom Broken Ring", "Ember Shroom Slimy Lump", "Ember Shroom Worm Hole Piece", "Ember Shroom Soil Clump", "Ember Shroom Brown Flake"],
	"Fire Imp": ["Fire Imp Torn Rag", "Fire Imp Broken Weapon", "Fire Imp Fake Coin", "Fire Imp Cracked Cup", "Fire Imp Worn Boot", "Fire Imp Old Glove", "Fire Imp Snapped Cord", "Fire Imp Dented Buckle", "Fire Imp Stale Ration", "Fire Imp Bent Pin"],
	"Hell Hound": ["Hell Hound Matted Fur", "Hell Hound Broken Fang", "Hell Hound Chipped Claw", "Hell Hound Gnawed Bone", "Hell Hound Ragged Pelt", "Hell Hound Torn Ear", "Hell Hound Meat Scrap", "Hell Hound Old Collar", "Hell Hound Cracked Rib", "Hell Hound Worn Paw Pad"],
	"Fire Bat": ["Fire Bat Torn Wing", "Fire Bat Cracked Fang", "Fire Bat Broken Claw", "Fire Bat Dry Husk", "Fire Bat Dusty Fluff", "Fire Bat Split Feeler", "Fire Bat Bent Stinger", "Fire Bat Droppings", "Fire Bat Picked Bone", "Fire Bat Faded Down"],
	"Magma Boar": ["Magma Boar Muddy Hide", "Magma Boar Chipped Tusk", "Magma Boar Coarse Bristle", "Magma Boar Rotten Feed", "Magma Boar Split Hoof", "Magma Boar Dirt Clod", "Magma Boar Chewed Root", "Magma Boar Cracked Horn Tip", "Magma Boar Old Arrowhead", "Magma Boar Drool"],
	"Lava Golem": ["Lava Golem Cracked Block", "Lava Golem Loose Rubble", "Lava Golem Faded Rune Chip", "Lava Golem Gravel", "Lava Golem Broken Toe", "Lava Golem Dirty Stone", "Lava Golem Hollow Rock", "Lava Golem Dry Clay", "Lava Golem Dull Gem", "Lava Golem Splintered Plate"],
	"Young Drake": ["Young Drake Severed Stump", "Young Drake Broken Fang", "Young Drake Loose Scale", "Young Drake Spoiled Venom", "Young Drake Cracked Claw", "Young Drake Shed Skin", "Young Drake Mud Caked Spine", "Young Drake Dull Horn", "Young Drake Rotten Flesh", "Young Drake Swamp Weed Tangle"],
	# Duskwood (night forest)
	"Shadow Slime": ["Shadow Slime Dried Lump", "Shadow Slime Cracked Gel", "Shadow Slime Dirty Goo", "Shadow Slime Stale Jelly", "Shadow Slime Empty Skin", "Shadow Slime Gritty Ooze", "Shadow Slime Burst Bubble", "Shadow Slime Cloudy Drop", "Shadow Slime Stuck Pebble", "Shadow Slime Soggy Twig"],
	"Night Rat": ["Night Rat Moldy Crumb", "Night Rat Chewed Rope", "Night Rat Gnawed Bone", "Night Rat Fur Ball", "Night Rat Rusty Key", "Night Rat Stale Bread", "Night Rat Cracked Seed", "Night Rat Torn Sack", "Night Rat Old Coin Piece", "Night Rat Bent Fork"],
	"Glow Shroom": ["Glow Shroom Rotten Cap", "Glow Shroom Wilted Stem", "Glow Shroom Moldy Gill", "Glow Shroom Dry Dust", "Glow Shroom Snapped Root", "Glow Shroom Broken Ring", "Glow Shroom Slimy Lump", "Glow Shroom Worm Hole Piece", "Glow Shroom Soil Clump", "Glow Shroom Brown Flake"],
	"Night Stalker": ["Night Stalker Torn Rag", "Night Stalker Broken Weapon", "Night Stalker Fake Coin", "Night Stalker Cracked Cup", "Night Stalker Worn Boot", "Night Stalker Old Glove", "Night Stalker Snapped Cord", "Night Stalker Dented Buckle", "Night Stalker Stale Ration", "Night Stalker Bent Pin"],
	"Dire Wolf": ["Dire Wolf Matted Fur", "Dire Wolf Broken Fang", "Dire Wolf Chipped Claw", "Dire Wolf Gnawed Bone", "Dire Wolf Ragged Pelt", "Dire Wolf Torn Ear", "Dire Wolf Meat Scrap", "Dire Wolf Old Collar", "Dire Wolf Cracked Rib", "Dire Wolf Worn Paw Pad"],
	"Giant Moth": ["Giant Moth Torn Wing", "Giant Moth Cracked Fang", "Giant Moth Broken Claw", "Giant Moth Dry Husk", "Giant Moth Dusty Fluff", "Giant Moth Split Feeler", "Giant Moth Bent Stinger", "Giant Moth Droppings", "Giant Moth Picked Bone", "Giant Moth Faded Down"],
	"Dark Boar": ["Dark Boar Muddy Hide", "Dark Boar Chipped Tusk", "Dark Boar Coarse Bristle", "Dark Boar Rotten Feed", "Dark Boar Split Hoof", "Dark Boar Dirt Clod", "Dark Boar Chewed Root", "Dark Boar Cracked Horn Tip", "Dark Boar Old Arrowhead", "Dark Boar Drool"],
	"Elder Treant": ["Elder Treant Rotten Wood", "Elder Treant Dead Twig", "Elder Treant Dry Leaves", "Elder Treant Cracked Bark", "Elder Treant Termite Chip", "Elder Treant Moss Patch", "Elder Treant Root Tip", "Elder Treant Withered Flower", "Elder Treant Sawdust", "Elder Treant Bird Nest Scrap"],
	"Forest Wraith": ["Forest Wraith Torn Rag", "Forest Wraith Broken Weapon", "Forest Wraith Fake Coin", "Forest Wraith Cracked Cup", "Forest Wraith Worn Boot", "Forest Wraith Old Glove", "Forest Wraith Snapped Cord", "Forest Wraith Dented Buckle", "Forest Wraith Stale Ration", "Forest Wraith Bent Pin"],
	# Skyreach (sky)
	"Cloud Slime": ["Cloud Slime Dried Lump", "Cloud Slime Cracked Gel", "Cloud Slime Dirty Goo", "Cloud Slime Stale Jelly", "Cloud Slime Empty Skin", "Cloud Slime Gritty Ooze", "Cloud Slime Burst Bubble", "Cloud Slime Cloudy Drop", "Cloud Slime Stuck Pebble", "Cloud Slime Soggy Twig"],
	"Sky Hare": ["Sky Hare Matted Fluff", "Sky Hare Chewed Twig", "Sky Hare Broken Tooth", "Sky Hare Carrot Top", "Sky Hare Torn Pelt", "Sky Hare Dropping", "Sky Hare Old Burrow Grass", "Sky Hare Small Cracked Bone", "Sky Hare Wet Tuft", "Sky Hare Nibbled Leaf"],
	"Puff Shroom": ["Puff Shroom Rotten Cap", "Puff Shroom Wilted Stem", "Puff Shroom Moldy Gill", "Puff Shroom Dry Dust", "Puff Shroom Snapped Root", "Puff Shroom Broken Ring", "Puff Shroom Slimy Lump", "Puff Shroom Worm Hole Piece", "Puff Shroom Soil Clump", "Puff Shroom Brown Flake"],
	"Sky Raider": ["Sky Raider Torn Rag", "Sky Raider Broken Weapon", "Sky Raider Fake Coin", "Sky Raider Cracked Cup", "Sky Raider Worn Boot", "Sky Raider Old Glove", "Sky Raider Snapped Cord", "Sky Raider Dented Buckle", "Sky Raider Stale Ration", "Sky Raider Bent Pin"],
	"Storm Wolf": ["Storm Wolf Matted Fur", "Storm Wolf Broken Fang", "Storm Wolf Chipped Claw", "Storm Wolf Gnawed Bone", "Storm Wolf Ragged Pelt", "Storm Wolf Torn Ear", "Storm Wolf Meat Scrap", "Storm Wolf Old Collar", "Storm Wolf Cracked Rib", "Storm Wolf Worn Paw Pad"],
	"Harpy": ["Harpy Torn Wing", "Harpy Cracked Fang", "Harpy Broken Claw", "Harpy Dry Husk", "Harpy Dusty Fluff", "Harpy Split Feeler", "Harpy Bent Stinger", "Harpy Droppings", "Harpy Picked Bone", "Harpy Faded Down"],
	"Ram Beast": ["Ram Beast Muddy Hide", "Ram Beast Chipped Tusk", "Ram Beast Coarse Bristle", "Ram Beast Rotten Feed", "Ram Beast Split Hoof", "Ram Beast Dirt Clod", "Ram Beast Chewed Root", "Ram Beast Cracked Horn Tip", "Ram Beast Old Arrowhead", "Ram Beast Drool"],
	"Stone Sentinel": ["Stone Sentinel Cracked Block", "Stone Sentinel Loose Rubble", "Stone Sentinel Faded Rune Chip", "Stone Sentinel Gravel", "Stone Sentinel Broken Toe", "Stone Sentinel Dirty Stone", "Stone Sentinel Hollow Rock", "Stone Sentinel Dry Clay", "Stone Sentinel Dull Gem", "Stone Sentinel Splintered Plate"],
	"Thunder Roc": ["Thunder Roc Torn Wing", "Thunder Roc Cracked Fang", "Thunder Roc Broken Claw", "Thunder Roc Dry Husk", "Thunder Roc Dusty Fluff", "Thunder Roc Split Feeler", "Thunder Roc Bent Stinger", "Thunder Roc Droppings", "Thunder Roc Picked Bone", "Thunder Roc Faded Down"],
}
const JOB_PARTS := {
	"Slime": ["Gel Ore", "Slime Quartz", "Dew Herb", "Moss Clump", "Jelly Bait"],
	"Green Rat": ["Burrow Ore", "Tunnel Flint", "Sewer Herb", "Gnawed Root", "Rat Bait"],
	"Mushroom": ["Fungal Ore", "Spore Crystal", "Truffle", "Mycelium Root", "Fungus Bait"],
	"Bee": ["Amber Ore", "Honey Amber", "Flower Seed", "Wild Nectar Herb", "Bee Larva Bait"],
	"Wolf": ["Moon Fang Ore", "Howling Stone", "Wolf Thistle", "Moonlit Grass", "Wolf Meat Bait"],
	"Wild Boar": ["Tusk Ore", "Buried Ironstone", "Wild Truffle", "Acorn Seed", "Fat Bait"],
	"Goblin": ["Goblin Scrap Ore", "Stolen Gemstone", "Cave Mushroom Herb", "Bitter Root", "Grub Bait"],
	"Treant": ["Fossil Wood Ore", "Petrified Amber", "Sacred Sapling", "Forest Orchid", "Wood Grub Bait"],
	"King Slime": ["Royal Ore", "Crown Crystal", "Regal Blossom", "Gel Lotus", "Royal Jelly Bait"],
	# Sunscar (desert)
	"Sand Slime": ["Sandstone Ore", "Glass Quartz", "Desert Sage", "Dune Grass", "Oasis Jelly Bait"],
	"Cactus Imp": ["Spine Ore", "Imp Ember Stone", "Aloe Leaf", "Prickly Pear Seed", "Cactus Worm Bait"],
	"Sand Lizard": ["Scale Ore", "Sunbaked Flint", "Lizard Grass", "Dry Thyme", "Lizard Egg Bait"],
	"Bandit": ["Smuggled Ore", "Stolen Sapphire Chip", "Smuggled Spice", "Poppy Seed", "Smuggled Bait"],
	"Desert Wolf": ["Dune Fang Ore", "Sand Howl Stone", "Desert Mint", "Night Cactus Bloom", "Desert Meat Bait"],
	"Mummy": ["Tomb Gold Ore", "Lapis Shard", "Tomb Myrrh Resin", "Funeral Incense Leaf", "Tomb Beetle Bait"],
	"Scorpion": ["Chitin Ore", "Venom Crystal", "Bitter Aloe", "Desert Rose", "Scorpion Tail Bait"],
	"Vulture": ["Nest Ore", "Sky Pebble", "Thorn Blossom", "Wind Seed", "Carrion Bait"],
	"Scorpion King": ["King Amber Ore", "Scarab Jewel", "Royal Desert Lily", "Sun Lotus", "Royal Venom Bait"],
	# Frostholm (snow)
	"Ice Slime": ["Frost Ore", "Ice Quartz", "Snowfield Lotus", "Frost Moss", "Frozen Jelly Bait"],
	"Snow Hare": ["Burrow Crystal", "Snow Pebble", "Winter Clover", "Frost Carrot Seed", "Frozen Clover Bait"],
	"Frost Shroom": ["Rime Ore", "Cold Spore Crystal", "Frost Truffle", "Ice Mycelium", "Frost Grub Bait"],
	"Frost Goblin": ["Mined Ice Ore", "Stolen Frost Gem", "Cave Lichen", "Frost Root", "Ice Grub Bait"],
	"Snow Wolf": ["Glacier Fang Ore", "Howling Ice Stone", "Silver Wolf Grass", "Polar Bloom", "Frozen Meat Bait"],
	"Ice Bat": ["Cavern Ice Ore", "Echo Crystal", "Night Frost Flower", "Cave Ice Herb", "Frost Moth Bait"],
	"Tusk Boar": ["Ivory Vein Ore", "Permafrost Ironstone", "Snow Truffle Root", "Pine Seed", "Winter Fat Bait"],
	"Ice Golem": ["Golem Ore", "Deep Ice Gem", "Glacier Lichen", "Stone Flower", "Rune Worm Bait"],
	"Yeti Chief": ["Summit Ore", "Chief Jewel", "Mountain Frost Ginseng", "Summit Edelweiss", "Yeti Jerky Bait"],
	# Mirefen (swamp)
	"Bog Frog": ["Bog Frog Ore", "Bog Frog Gemstone", "Bog Frog Herb", "Bog Frog Wild Seed", "Bog Frog Bait"],
	"Mud Slime": ["Mud Slime Ore", "Mud Slime Gemstone", "Mud Slime Herb", "Mud Slime Wild Seed", "Mud Slime Bait"],
	"Mosquito": ["Mosquito Ore", "Mosquito Gemstone", "Mosquito Herb", "Mosquito Wild Seed", "Mosquito Bait"],
	"Poison Shroom": ["Poison Shroom Ore", "Poison Shroom Gemstone", "Poison Shroom Herb", "Poison Shroom Wild Seed", "Poison Shroom Bait"],
	"Lizardman": ["Lizardman Ore", "Lizardman Gemstone", "Lizardman Herb", "Lizardman Wild Seed", "Lizardman Bait"],
	"Bog Hound": ["Bog Hound Ore", "Bog Hound Gemstone", "Bog Hound Herb", "Bog Hound Wild Seed", "Bog Hound Bait"],
	"Crocodile": ["Crocodile Ore", "Crocodile Gemstone", "Crocodile Herb", "Crocodile Wild Seed", "Crocodile Bait"],
	"Rotten Treant": ["Rotten Treant Ore", "Rotten Treant Gemstone", "Rotten Treant Herb", "Rotten Treant Wild Seed", "Rotten Treant Bait"],
	"Swamp Hydra": ["Swamp Hydra Ore", "Swamp Hydra Gemstone", "Swamp Hydra Herb", "Swamp Hydra Wild Seed", "Swamp Hydra Bait"],
	# Emberfall (volcano)
	"Lava Slime": ["Lava Slime Ore", "Lava Slime Gemstone", "Lava Slime Herb", "Lava Slime Wild Seed", "Lava Slime Bait"],
	"Fire Rat": ["Fire Rat Ore", "Fire Rat Gemstone", "Fire Rat Herb", "Fire Rat Wild Seed", "Fire Rat Bait"],
	"Ember Shroom": ["Ember Shroom Ore", "Ember Shroom Gemstone", "Ember Shroom Herb", "Ember Shroom Wild Seed", "Ember Shroom Bait"],
	"Fire Imp": ["Fire Imp Ore", "Fire Imp Gemstone", "Fire Imp Herb", "Fire Imp Wild Seed", "Fire Imp Bait"],
	"Hell Hound": ["Hell Hound Ore", "Hell Hound Gemstone", "Hell Hound Herb", "Hell Hound Wild Seed", "Hell Hound Bait"],
	"Fire Bat": ["Fire Bat Ore", "Fire Bat Gemstone", "Fire Bat Herb", "Fire Bat Wild Seed", "Fire Bat Bait"],
	"Magma Boar": ["Magma Boar Ore", "Magma Boar Gemstone", "Magma Boar Herb", "Magma Boar Wild Seed", "Magma Boar Bait"],
	"Lava Golem": ["Lava Golem Ore", "Lava Golem Gemstone", "Lava Golem Herb", "Lava Golem Wild Seed", "Lava Golem Bait"],
	"Young Drake": ["Young Drake Ore", "Young Drake Gemstone", "Young Drake Herb", "Young Drake Wild Seed", "Young Drake Bait"],
	# Duskwood (night forest)
	"Shadow Slime": ["Shadow Slime Ore", "Shadow Slime Gemstone", "Shadow Slime Herb", "Shadow Slime Wild Seed", "Shadow Slime Bait"],
	"Night Rat": ["Night Rat Ore", "Night Rat Gemstone", "Night Rat Herb", "Night Rat Wild Seed", "Night Rat Bait"],
	"Glow Shroom": ["Glow Shroom Ore", "Glow Shroom Gemstone", "Glow Shroom Herb", "Glow Shroom Wild Seed", "Glow Shroom Bait"],
	"Night Stalker": ["Night Stalker Ore", "Night Stalker Gemstone", "Night Stalker Herb", "Night Stalker Wild Seed", "Night Stalker Bait"],
	"Dire Wolf": ["Dire Wolf Ore", "Dire Wolf Gemstone", "Dire Wolf Herb", "Dire Wolf Wild Seed", "Dire Wolf Bait"],
	"Giant Moth": ["Giant Moth Ore", "Giant Moth Gemstone", "Giant Moth Herb", "Giant Moth Wild Seed", "Giant Moth Bait"],
	"Dark Boar": ["Dark Boar Ore", "Dark Boar Gemstone", "Dark Boar Herb", "Dark Boar Wild Seed", "Dark Boar Bait"],
	"Elder Treant": ["Elder Treant Ore", "Elder Treant Gemstone", "Elder Treant Herb", "Elder Treant Wild Seed", "Elder Treant Bait"],
	"Forest Wraith": ["Forest Wraith Ore", "Forest Wraith Gemstone", "Forest Wraith Herb", "Forest Wraith Wild Seed", "Forest Wraith Bait"],
	# Skyreach (sky)
	"Cloud Slime": ["Cloud Slime Ore", "Cloud Slime Gemstone", "Cloud Slime Herb", "Cloud Slime Wild Seed", "Cloud Slime Bait"],
	"Sky Hare": ["Sky Hare Ore", "Sky Hare Gemstone", "Sky Hare Herb", "Sky Hare Wild Seed", "Sky Hare Bait"],
	"Puff Shroom": ["Puff Shroom Ore", "Puff Shroom Gemstone", "Puff Shroom Herb", "Puff Shroom Wild Seed", "Puff Shroom Bait"],
	"Sky Raider": ["Sky Raider Ore", "Sky Raider Gemstone", "Sky Raider Herb", "Sky Raider Wild Seed", "Sky Raider Bait"],
	"Storm Wolf": ["Storm Wolf Ore", "Storm Wolf Gemstone", "Storm Wolf Herb", "Storm Wolf Wild Seed", "Storm Wolf Bait"],
	"Harpy": ["Harpy Ore", "Harpy Gemstone", "Harpy Herb", "Harpy Wild Seed", "Harpy Bait"],
	"Ram Beast": ["Ram Beast Ore", "Ram Beast Gemstone", "Ram Beast Herb", "Ram Beast Wild Seed", "Ram Beast Bait"],
	"Stone Sentinel": ["Stone Sentinel Ore", "Stone Sentinel Gemstone", "Stone Sentinel Herb", "Stone Sentinel Wild Seed", "Stone Sentinel Bait"],
	"Thunder Roc": ["Thunder Roc Ore", "Thunder Roc Gemstone", "Thunder Roc Herb", "Thunder Roc Wild Seed", "Thunder Roc Bait"],
}
const POWDERS := ["Poison Mushroom Powder", "Vit Mushroom Powder", "Sleeping Mushroom Powder", "Agility Mushroom Powder", "Crushed Mushroom Powder", "Str Mushroom Powder", "Int Mushroom Powder", "Dex Mushroom Powder", "Luck Mushroom Powder", "Healing Mushroom Powder", "Mana Mushroom Powder", "Paralysis Mushroom Powder", "Spore Mushroom Powder"]  # Farmer, sa Mushroom


static func add(drop: Node, mob: String) -> void:
	var own: Array = MobTrinkets.OWN.get(mob, [])  # sariling pambenta ng bagong mob
	mob = MobKin.of(mob)
	if not PARTS.has(mob):
		return
	if randf() < PART_CHANCE:
		_put(drop, (own if own else JUNK[mob]).pick_random() if randf() < JUNK_CHANCE else PARTS[mob].pick_random())
	if randf() < RARE_CHANCE:
		_put(drop, JOB_PARTS[mob].pick_random())
	if mob in ["King Slime", "Scorpion King", "Yeti Chief", "Swamp Hydra", "Young Drake", "Forest Wraith", "Thunder Roc"]:
		drop.gold = roundi(drop.gold * KING_GOLD)
	if randf() >= JOB_CHANCE:
		return
	if mob == "Mushroom":
		_put(drop, POWDERS.pick_random())
	elif mob == "Treant":
		_put(drop, HerbData.HERBS[_tier()].pick_random())
	elif mob == "Goblin":  # unang level na materials lang
		_put(drop, MineData.TIERS[0][randi_range(1, 3)][0])


# Mas bihira ang mataas na tier, gaya sa pagmimina.
static func _tier() -> int:
	var total := 0
	for weight: int in MineData.WEIGHTS:
		total += weight
	var pick := randi_range(1, total)
	for tier in MineData.WEIGHTS.size():
		pick -= MineData.WEIGHTS[tier]
		if pick <= 0:
			return tier
	return 0


static func _put(drop: Node, item: String) -> void:
	for i in Loot.ITEMS.size():
		if Loot.ITEMS[i][0] == item:
			drop.items.append(i)
			return
