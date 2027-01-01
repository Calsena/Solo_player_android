# FILE: bosses.gd
# PURPOSE: Mini, medium, big, elemental, at pet boss bawat kontinente: puwesto, paggala, 2 oras na respawn, at drop.
# DEPENDS: battle.gd, boss.gd, mob_roster.gd, world_data.gd, loot.gd
# VERSION: v5 | 2026-12-30 | peek: mga boss ng ibang kontinente para sa tactical map
extends RefCounted

const Boss := preload("res://scripts/boss.gd")
const Mob := preload("res://scripts/mobs/mob.gd")
const BossModel := preload("res://scripts/boss_model.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const WorldData := preload("res://scripts/world_data.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const Loot := preload("res://scripts/loot.gd")
const RespawnClock := preload("res://scripts/respawn_clock.gd")

# ===== Pang-balance: dito baguhin =====
const RESPAWN := 2 * 60 * 60  # segundo
const SHOW := 60.0  # metro: dito lumalabas ang katawan ng boss
const HIDE := 80.0  # metro: lampas dito, puwesto na lang ang ginagalaw
# Dagdag na lakas ng lahat ng boss sa lahat ng kontinente. Hindi kasama ang na-tame na pet.
const POWER_HP := 2.0
const POWER_ATK := 2.5
# Mas mabilis tumaas ang HP at depensa ng hero, kaya may dagdag na atake ang boss sa mataas na level.
const LATE_FROM := 40  # level na simula ng dagdag
const LATE_STEP := 120.0  # kada ganitong level, +100% ng atake
# source = pang-ilang mob sa roster ang itsura (0-8). level = dagdag sa pinakamataas na mob level ng kontinente.
# hp, atk, exp, gold = multiplier ng karaniwang mob. haste = multiplier ng pagitan ng atake. size = laki ng model. rare = tsansa ng BAWAT uri ng rare.
const TIERS := [
	{"title": "Mini Boss", "prefix": "Elder", "haste": 0.9, "source": 4, "level": 10, "hp": 15.0, "atk": 1.5, "exp": 10.0, "gold": 20.0,
		"size": 2.2, "aggro": 20.0, "deaggro": 20.0, "speed": 2.8, "materials": 3, "rare": 0.005, "color": Color("ffd84a")},
	{"title": "Medium Boss", "prefix": "Giant", "haste": 1.15, "source": 7, "level": 20, "hp": 40.0, "atk": 2.0, "exp": 25.0, "gold": 50.0,
		"size": 3.0, "aggro": 25.0, "deaggro": 25.0, "speed": 3.0, "materials": 5, "rare": 0.01, "color": Color("ff9a3a")},
	{"title": "Big Boss", "prefix": "Ancient", "haste": 1.3, "source": 8, "level": 35, "hp": 100.0, "atk": 3.0, "exp": 60.0, "gold": 150.0,
		"size": 4.0, "aggro": 30.0, "deaggro": 30.0, "speed": 3.2, "materials": 8, "rare": 0.02, "color": Color("ff4d3d")},
	# "rares" = sariling tsansa bawat uri. Itsura at pangalan ayon sa ELEMENTS.
	{"title": "Elemental Boss", "prefix": "", "haste": 1.05, "source": 8, "level": 65, "hp": 150.0, "atk": 3.5, "exp": 80.0, "gold": 200.0,
		"size": 4.5, "aggro": 30.0, "deaggro": 30.0, "speed": 3.2, "materials": 10, "color": Color("c58bff"),
		"rares": {"Elemental": 0.0001, "Title": 0.005, "Music": 0.002, "Aura": 0.005, "Gear": 0.02}},
	# Boss pet: lahat ng boss, tingnan ang boss_drops.gd. Gear: siguradong drop.
	{"title": "Pet Boss", "prefix": "Alpha", "haste": 0.8, "source": 5, "level": 65, "hp": 60.0, "atk": 2.5, "exp": 30.0, "gold": 80.0,
		"size": 2.8, "aggro": 25.0, "deaggro": 25.0, "speed": 3.0, "materials": 6, "color": Color("ff7ae0"),
		"rares": {"Gear": 1.0, "Tattoo": 0.0001, "Title": 0.002, "Music": 0.002}},
]
const ELEMENTAL := 3  # index sa TIERS
# Kanya-kanyang rehiyon ang 5 boss (bahagi ng kalahati ng mapa), umiikot bawat kontinente.
const HOMES := [Vector2(-0.65, -0.62), Vector2(0.65, -0.62), Vector2(-0.65, 0.62), Vector2(0.65, 0.62), Vector2(0.0, 0.7)]
const SPREAD := 0.22  # layo ng gala mula sa gitna ng rehiyon
# Salit-salit bawat kontinente: [pangalan, kulay]
const ELEMENTS := [
	["Earth", Color("a0783c")], ["Water", Color("3f8fe0")],
	["Fire", Color("f2552a")], ["Wind", Color("a8f0d0")],
]
# Rare na gamit: uri -> mga slot na puwedeng lumabas.
const Gear := preload("res://scripts/gear.gd")
const BossDrops := preload("res://scripts/boss_drops.gd")
const RareData := preload("res://scripts/rare_data.gd")
const RARES := {
	"Earring": ["earring_r1", "earring_r2", "earring_r3", "earring_l1", "earring_l2", "earring_l3"],
	"Ring": ["ring_r1", "ring_r2", "ring_r3", "ring_r4", "ring_r5", "ring_l1", "ring_l2", "ring_l3", "ring_l4", "ring_l5"],
	"Gear": ["crown", "helmet", "facemask", "cape", "breastplate", "gloves", "belt", "shorts", "leggings", "shoes"],
	"Tattoo": ["tattoo_head", "tattoo_r", "tattoo_l"],
	"Guardian": ["guardian"], "Aura": ["aura"], "Title": ["title"], "Music": ["music"],
}

var battle: Node
var list: Array = []  # {tier, pos, goal, dead_until, unit}


func _init(owner: Node) -> void:
	battle = owner


func _key(tier: int) -> String:
	return "c%d_%d" % [battle.continent, tier]


# Sa mga kontinente lang (Earth).
func load_state() -> void:
	if battle.world != 0:
		return
	for tier in TIERS.size():
		var saved: Dictionary = battle.save.get_value("boss", _key(tier), {})
		var pos: Vector3 = saved.pos if saved.has("pos") and _in_home(saved.pos, tier, battle.continent) else random_spot(tier)
		list.append({"tier": tier, "pos": pos, "goal": random_spot(tier),
			"dead_until": saved.get("dead_until", 0), "unit": null, "clock": null})


# Mga boss ng kahit anong kontinente. Kung hindi pa napupuntahan, pipili ng puwesto at ise-save
# para doon din sila lumabas pagdating ng hero.
func peek(continent: int) -> Array:
	if battle.world == 0 and battle.continent == continent:
		return list
	var found := []
	for tier in TIERS.size():
		var key := "c%d_%d" % [continent, tier]
		var saved: Dictionary = battle.save.get_value("boss", key, {})
		if not saved.has("pos") or not _in_home(saved.pos, tier, continent):  # lumang puwesto: ikalat
			saved = {"pos": random_spot(tier, continent), "dead_until": saved.get("dead_until", 0)}
			battle.save.set_value("boss", key, saved)
		found.append({"tier": tier, "pos": saved.pos, "dead_until": saved.get("dead_until", 0)})
	return found


func store(save: ConfigFile) -> void:
	for boss in list:
		save.set_value("boss", _key(boss.tier), {"pos": boss.pos, "dead_until": boss.dead_until})


func _home(tier: int, continent: int) -> Vector2:
	return HOMES[(tier + continent) % HOMES.size()]


func _in_home(at: Vector3, tier: int, continent: int) -> bool:
	var half: Vector2 = battle.BIG_HALF
	var off := Vector2(at.x, at.z) / half - _home(tier, continent)
	return absf(off.x) <= SPREAD + 0.01 and absf(off.y) <= SPREAD + 0.01


# Pinakamataas na mob level ng kontinente + dagdag ng uri.
# Kabuuang dagdag sa atake ng boss ayon sa level niya.
static func atk_power(level: int) -> float:
	return POWER_ATK * (1.0 + maxi(level - LATE_FROM, 0) / LATE_STEP)


func level_of(tier: int, continent := -1) -> int:
	if continent < 0:
		continent = battle.continent
	return WorldData.continent_last_level(continent) + TIERS[tier].level


func random_spot(tier: int, continent := -1) -> Vector3:
	var half: Vector2 = battle.half
	var castle: Rect2 = battle.castle
	var grave: Vector3 = battle.grave
	var home := _home(tier, battle.continent if continent < 0 else continent)
	if continent >= 0:  # ibang kontinente: sarili niyang kastilyo at graveyard
		half = battle.BIG_HALF
		castle = battle._castle_of(continent)
		grave = Graveyard.spot(battle, continent)
	var at := Vector3.ZERO
	for attempt in 20:
		at = Vector3((home.x + randf_range(-SPREAD, SPREAD)) * half.x, 0, (home.y + randf_range(-SPREAD, SPREAD)) * half.y)
		# Hindi sa loob ng kastilyo o malapit sa graveyard at simula.
		if not castle.grow(5).has_point(Vector2(at.x, at.z)) and at.distance_to(grave) > 150 and at.length() > 150:
			break
	return at


func alive(boss: Dictionary) -> bool:
	return int(Time.get_unix_time_from_system()) >= boss.dead_until


func element(continent := -1) -> Array:
	return ELEMENTS[(battle.continent if continent < 0 else continent) % ELEMENTS.size()]


func title_of(tier: int, continent := -1) -> String:
	if continent < 0:
		continent = battle.continent
	if tier == ELEMENTAL:
		return "%s Elemental" % element(continent)[0]
	var source: Dictionary = MobRoster.LIST[continent % MobRoster.LIST.size()][TIERS[tier].source].DATA
	return "%s %s" % [TIERS[tier].prefix, source.name]


func count() -> int:
	return list.filter(func(boss): return is_instance_valid(boss.unit)).size()


func update(delta: float) -> void:
	for boss in list:
		if is_instance_valid(boss.unit):
			boss.pos = boss.unit.position
			boss.goal = boss.unit.goal
			var unit: Node = boss.unit
			if not unit.angry and unit.position.distance_to(battle.hero.position) > HIDE and unit != battle.target and unit != battle.tapped:
				_hide(boss)
		elif not alive(boss):
			_tick(boss)
		else:
			if boss.clock:
				boss.clock.queue_free()
				boss.clock = null
			if boss.pos.distance_to(boss.goal) < 2.0:
				boss.goal = random_spot(boss.tier)
			boss.pos = boss.pos.move_toward(boss.goal, TIERS[boss.tier].speed * 0.5 * delta)
			if boss.pos.distance_to(battle.hero.position) < SHOW:
				_show(boss)


func seconds_left(boss: Dictionary) -> int:
	return maxi(boss.dead_until - int(Time.get_unix_time_from_system()), 0)


# Malaking orasan sa kung saan namatay, habang malapit ang hero.
func _tick(boss: Dictionary) -> void:
	var near: bool = boss.pos.distance_to(battle.hero.position) < SHOW
	if near and not boss.clock:
		boss.clock = RespawnClock.new(boss.pos, true, TIERS[boss.tier].color)
		battle.add_child(boss.clock)
	elif not near and boss.clock:
		boss.clock.queue_free()
		boss.clock = null
	if boss.clock:
		boss.clock.show_time(seconds_left(boss))


func _hide(boss: Dictionary) -> void:
	battle.mobs.erase(boss.unit)
	boss.unit.bar.queue_free()
	boss.unit.queue_free()
	boss.unit = null


func _show(boss: Dictionary) -> void:
	var tier: Dictionary = TIERS[boss.tier]
	var source: Dictionary = MobRoster.LIST[battle.continent % MobRoster.LIST.size()][tier.source].DATA
	var info := source.duplicate()
	info.merge({"name": title_of(boss.tier), "boss": true, "magic": Mob.is_magic(source),
		"hp": source.hp * tier.hp * POWER_HP, "atk": source.atk * tier.atk * atk_power(level_of(boss.tier)), "exp": source.exp * tier.exp, "gold": source.gold * tier.gold,
		"aggro": tier.aggro, "deaggro": tier.deaggro, "speed": tier.speed, "roam": tier.speed * 0.5,
		"reach": 1.0 + tier.size * 0.4, "cooldown": snappedf(source.cooldown * tier.haste, 0.01)}, true)
	if boss.tier == ELEMENTAL:  # golem na kakulay ng elemento, magic ang atake
		info.merge({"shape": "golem", "color": element()[1], "tint": element()[1], "magic": true}, true)
	elif BossModel.pick(source, info.name) != "":
		info.glb = BossModel.pick(source, info.name)
	var level := level_of(boss.tier)
	var unit := Boss.new()
	unit.data = info
	unit.goal = boss.goal
	unit.skills = unit.MobSkills.boss(boss.tier, element()[0])
	unit.spawn(battle, boss.pos, level, 1.0)
	unit.set_meta("tier", boss.tier)
	# Sa loob na node ang laki para hindi mabura ng flinch.
	if (unit.model.has_meta("glb") or not unit.model.has_meta("anim")) and unit.model.get_child_count() > 0:
		unit.model.get_child(0).scale = Vector3.ONE * tier.size
	boss.unit = unit
	battle._popup(battle.hero.position, "%s is near: %s!" % [tier.title, info.name], tier.color)


# Patay na: magsimula ang 2 oras.
func defeated(unit: Node) -> void:
	var boss: Dictionary = list[unit.get_meta("tier")]
	boss.unit = null
	boss.dead_until = int(Time.get_unix_time_from_system()) + RESPAWN
	boss.pos = unit.position  # dito lalabas ang orasan at dito rin siya babalik
	if battle.hunt.kind == unit.data.name:
		battle.hunt.finish()


# Laging may materials; ang rare na gamit ay napakababa ng tsansa.
func fill_drop(drop: Node, unit: Node) -> void:
	var tier: Dictionary = TIERS[unit.get_meta("tier")]
	drop.items = Loot.roll_materials(tier.materials)
	BossDrops.add(drop, unit.data.name)
	var rares := []
	var place := WorldData.continent_name(battle.continent)
	var chances: Dictionary = tier.get("rares", {})
	for kind in (chances if chances else RARES):
		if randf() >= chances.get(kind, tier.get("rare", 0.0)):
			continue
		if kind == "Elemental":
			rares.append({"slot": "elemental", "name": "%s Elemental" % element()[0]})
		elif kind == "Title":
			rares.append({"slot": "title", "name": RareData.random_title()})
		else:
			rares.append({"slot": RARES[kind].pick_random(), "name": "%s %s" % [place, kind]})
	drop.set_meta("rares", rares)
	if randf() < Gear.DROP_CHANCE[unit.get_meta("tier")]:
		drop.set_meta("gear", Gear.random_drop(battle.id))
	var beast := BossDrops.pet_roll(tamed_form(unit))
	if not beast.is_empty():
		drop.set_meta("tame", beast)


# Kopya ng stats ng boss, gaya ng ginagawa ng tame.gd.
func tamed_form(unit: Node) -> Dictionary:
	var form: Dictionary = unit.data.duplicate()
	form.merge(unit.get_meta("base"), true)
	form.hp /= POWER_HP  # pet: dating lakas
	form.atk /= atk_power(unit.get_meta("level"))
	form.merge({"level": unit.get_meta("level"), "guard": 0.0, "skills": unit.skills.duplicate(true)}, true)
	return form
