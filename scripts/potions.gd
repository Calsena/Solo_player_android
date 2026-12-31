# FILE: potions.gd
# PURPOSE: NECESSITIES: 3 preset, tig-10 malayang slot (potion, buff, cure, debuff, Teleport, pagkain), katabi ng View List. Pindot = gamit,
#          hawak = palitan, AUTO = kusa (HP/SP ayon sa porsiyento sa Settings > Necessities). Ang debuff ay laging pindot.
# DEPENDS: battle.gd, hud_style.gd, potion_picker.gd, item_art.gd, food_data.gd
# VERSION: v3 | 2026-12-31 | PVE potions: immunity, cleanse, at tonic
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const Picker := preload("res://scripts/potion_picker.gd")
const ItemArt := preload("res://scripts/item_art.gd")
const FoodData := preload("res://scripts/food_data.gd")
const MineData := preload("res://scripts/mine_data.gd")
# ===== Pang-balance: dito baguhin =====
const COOLDOWN := 10.0  # Teleport; ang potion ay may sariling "cd" sa ITEMS
const THROW := 10.0  # metro: abot ng debuff item
const SLOTS := 10  # malayang slot bawat preset
const PRESETS := 3
const ITEMS := {
	# "heal" = bahagi ng Max HP (HP) o ng 100 SP; "cd" = segundo. Iisa ang cooldown ng lahat ng HP, at ng lahat ng SP.
	"HP Potion": {"short": "HP", "heal": 0.3, "cd": 10.0, "icon": preload("res://assets/items/hp_potion.png"), "color": Color("a8473f")},
	"SP Potion": {"short": "SP", "heal": 0.3, "cd": 10.0, "icon": preload("res://assets/items/sp_potion.png"), "color": Color("3f6fb5")},
	"Yellow HP Potion": {"short": "Y-HP", "heal": 0.5, "cd": 15.0, "icon": preload("res://assets/items/hp_potion.png"), "color": Color("a8861f")},
	"Yellow SP Potion": {"short": "Y-SP", "heal": 0.5, "cd": 15.0, "icon": preload("res://assets/items/sp_potion.png"), "color": Color("a8861f")},
	"Blue HP Potion": {"short": "B-HP", "heal": 1.0, "cd": 30.0, "icon": preload("res://assets/items/hp_potion.png"), "color": Color("1f4fc0")},
	"Blue SP Potion": {"short": "B-SP", "heal": 1.0, "cd": 30.0, "icon": preload("res://assets/items/sp_potion.png"), "color": Color("1f4fc0")},
	# PVE: "slot" = aktibong epekto (isa lang bawat slot), "immune" = debuffs na hindi tatama, "time" = segundo.
	"Antidote": {"short": "ANTI", "cd": 90.0, "color": Color("3f8a4a"), "slot": "immune", "time": 60, "immune": ["poison", "bleed"]},
	"Burn Salve": {"short": "BURN", "cd": 90.0, "color": Color("c0602a"), "slot": "immune", "time": 60, "immune": ["burn", "freeze"]},
	"Clarity Tonic": {"short": "CLAR", "cd": 120.0, "color": Color("3f8aa8"), "slot": "immune", "time": 60, "immune": ["sleep", "silence", "blind", "fear"]},
	"Iron Will Draught": {"short": "IRON", "cd": 180.0, "color": Color("7a6a5a"), "slot": "immune", "time": 30, "immune": ["stun", "root", "slow", "paralysis"]},
	"Purify Elixir": {"short": "PURE", "cd": 60.0, "color": Color("7a7aa8"), "purify": true},
	"Battle Tonic": {"short": "ATK+", "cd": 120.0, "color": Color("a8473f"), "slot": "attack", "time": 60, "key": "power", "value": 0.2},
	"Stone Tonic": {"short": "DEF+", "cd": 120.0, "color": Color("5a6a8a"), "slot": "guard", "time": 60, "key": "reduce", "value": 0.2},
	# "regen" = bahagi ng Max HP bawat segundo; "shield" = bahagi ng Max HP na sasalo; "status" = filename ng status icon.
	"Regen Potion": {"short": "REGEN", "cd": 60.0, "color": Color("3f9a5a"), "slot": "regen", "time": 20, "regen": 0.02, "status": "regen"},
	"Shield Potion": {"short": "SHLD", "cd": 120.0, "color": Color("3f7ac0"), "slot": "shield", "time": 60, "shield": 0.3, "status": "shield"},
	"Focus Tonic": {"short": "CDR", "cd": 120.0, "color": Color("a8861f"), "slot": "focus", "time": 60, "key": "focus", "value": 0.2, "status": "focus"},
	"Teleport Scroll": {"short": "TP", "cd": COOLDOWN, "color": Color("2f7f8a"), "port": true},
	# Debuff: "foe" = [status, segundo, lakas] sa target; iisa ang cooldown ng lahat. Poison: lakas = bahagi ng Attack bawat segundo.
	"Poison Flask": {"short": "PSN", "cd": 20.0, "color": Color("6a2a78"), "foe": ["poison", 6.0, 0.3]},
	"Slow Bomb": {"short": "SLOW", "cd": 20.0, "color": Color("2f5a8a"), "foe": ["slow", 4.0, 0.4]},
	"Silence Powder": {"short": "HUSH", "cd": 20.0, "color": Color("4a4a5a"), "foe": ["silence", 3.0, 0.0]},
	"Armor Break Oil": {"short": "BRK", "cd": 20.0, "color": Color("8a4a2a"), "foe": ["armor_break", 8.0, 0.0]},
}
const CELL := Vector2(72, 64)  # 5 hanay na hindi umaabot sa Tamer button
const GAP := 8.0
const PORT := "Teleport Scroll"  # walang AUTO
const FOOD_CD := 2.0
const LEFT := 472.0  # kanan ng View List
const BOTTOM := -20.0
const COLUMNS := 5
const TABS := 26.0  # taas ng Preset tabs
const CHIP_H := 22.0
const HOLD := 0.5  # segundo ng hawak para palitan ang laman ng slot
const ON := Color("2f8a4a")

var battle: Node
var wait := {}  # item -> segundo ng cooldown
var held := -1  # slot na hinahawakan
var held_time := 0.0
var picker: Control
var height := CELL.y * 2 + GAP + TABS  # para sa slide hide
var drop := 0.0  # ibinaba dahil sa slide hide
static var dishes := {}  # pangalan ng luto -> info


# Info ng puwedeng ilagay sa slot: potion, scroll, o lutong pagkain.
static func info(item: String) -> Dictionary:
	if ITEMS.has(item):
		return ITEMS[item]
	if dishes.is_empty():
		for tier in MineData.TIERS.size():
			for kind in FoodData.KINDS.size():
				for recipe: Dictionary in FoodData.recipes(tier, kind):
					dishes[recipe.name] = {"short": recipe.name.get_slice(" ", recipe.name.get_slice_count(" ") - 1).left(5).to_upper(), "cd": FOOD_CD,
						"color": Color("8a5a2a"), "food": recipe, "kind": kind}
	return dishes.get(item, ITEMS["HP Potion"])


# Walang AUTO: debuff, Teleport, at PVP na pagkain (wala pang PVP).
static func manual_only(item: String) -> bool:
	if item == "":
		return false
	var data := info(item)
	return data.has("foe") or data.has("port") or data.get("kind", 0) == 2


func _ready() -> void:
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left = LEFT
	offset_right = LEFT + CELL.x * COLUMNS + GAP * (COLUMNS - 1)
	place()


# Nakadikit sa ibaba; bumababa palabas ng screen kapag itinago.
func place() -> void:
	offset_bottom = BOTTOM + drop
	offset_top = offset_bottom - height


func _process(delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal
	for item in wait:
		wait[item] = maxf(wait[item] - delta, 0.0)
	if held >= 0:
		held_time += delta
		if held_time >= HOLD:
			_open_picker(held)
			held = -1
	_auto()
	if not visible or battle.panel_hidden.get("needs", false):
		_close_picker()
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()


func _auto() -> void:
	var hero: Node3D = battle.hero
	for i in battle.potion_slots.size():
		var item: String = battle.potion_slots[i]
		if item == "" or manual_only(item) or not battle.potion_auto[i]:
			continue
		if info(item).has("food"):
			var buff: Dictionary = battle.food.get(FoodData.KINDS[info(item).kind], {})
			if int(buff.get("until", 0)) <= int(Time.get_unix_time_from_system()):
				use(item)
			continue
		if _is_tonic(item):
			if _wanted(item):
				use(item)
			continue
		var now: float = hero.hp / hero.max_hp * 100.0 if _family(item) == "HP Potion" else battle.sp
		if now <= battle.potion_at[_family(item)]:
			use(item)


# Uminom ng isa. "manual" = may paliwanag kapag hindi puwede.
func use(item: String, manual := false) -> void:
	var hero: Node3D = battle.hero
	if hero.hp <= 0 or battle.cinema or wait.get(_family(item), 0.0) > 0:
		return
	var left: int = battle.loot.get(item, 0)
	if left <= 0:
		if manual:
			battle._popup(hero.position, "No %s" % item, Color("9fb0c8"))
		return
	if info(item).has("foe"):
		_throw(item, left)
		return
	if info(item).has("port"):
		_teleport()
		return
	if info(item).has("food"):
		_consume(item, left)
		battle.eat(info(item).food, FoodData.KINDS[info(item).kind])
		return
	if _is_tonic(item):
		_consume(item, left)
		battle.drink(item, ITEMS[item])
		return
	var is_hp := _family(item) == "HP Potion"
	if (hero.hp >= hero.max_hp) if is_hp else (battle.sp >= 100.0):
		if manual:
			battle._popup(hero.position, "%s is full" % ITEMS[item].short, Color("9fb0c8"))
		return
	_consume(item, left)
	if is_hp:
		var heal := minf(hero.max_hp * ITEMS[item].heal * (1.0 + battle.bonus("medic")) * MobSkills.healing(hero.fx), hero.max_hp - hero.hp)
		hero.hp += heal
		hero.bar.value = hero.hp
		battle._popup(hero.position, "+%d HP" % ceili(heal), Color("7dff8a"))
		battle._refresh()
	else:
		var gain := minf(ITEMS[item].heal * 100.0, 100.0 - battle.sp)
		battle.sp += gain
		battle._popup(hero.position, "+%d SP" % ceili(gain), Color("8fe0ff"))
	battle._store()


# Ibato sa target; kailangang may kalaban na abot.
func _throw(item: String, left: int) -> void:
	var hero: Node3D = battle.hero
	var mob: Variant = battle.target
	if not is_instance_valid(mob) or mob.hp <= 0:
		battle._popup(hero.position, "No target", Color("9fb0c8"))
		return
	if hero.position.distance_to(mob.position) > THROW:
		battle._popup(hero.position, "Too far", Color("9fb0c8"))
		return
	_consume(item, left)
	var status: Array = ITEMS[item].foe
	var power: float = hero.atk * status[2] if status[0] == "poison" else status[2]
	MobSkills.put(mob.fx, status, power, mob.skills)
	if not mob.angry:
		mob.angry = true
		mob.foe = "hero"
	battle._popup(mob.position + Vector3(0, 0.6, 0), item, Color("d08aff"))
	battle._store()


func _consume(item: String, left: int) -> void:
	if left == 1:
		battle.loot.erase(item)
	else:
		battle.loot[item] = left - 1
	wait[_family(item)] = info(item).cd - battle.bonus("alchemy")


static func _is_tonic(item: String) -> bool:
	return not info(item).has("heal")


# AUTO ng PVE potion: immunity/Purify kapag may tumamang debuff; tonic kapag may kalaban at ubos na.
func _wanted(item: String) -> bool:
	var info: Dictionary = ITEMS[item]
	var fx: Dictionary = battle.hero.fx
	if info.has("purify"):
		return MobSkills.BAD.any(func(kind): return fx.has(kind))
	if info.has("immune"):
		return info.immune.any(func(kind): return fx.has(kind))
	return not battle.tonics.has(info.slot) and battle.mobs.any(func(mob): return mob.angry and mob.hp > 0)


# "HP Potion" o "SP Potion": iisa ang cooldown at AUTO threshold bawat uri. Ang PVE potion ay may kanya-kanya.
func _family(item: String) -> String:
	if info(item).has("foe"):
		return "Debuff"
	if _is_tonic(item):
		return item
	return "HP Potion" if item.ends_with("HP Potion") else "SP Potion"


# Isang scroll = lipat sa location na pinili sa tactical map.
func _teleport() -> void:
	if wait.get(PORT, 0.0) > 0:
		return
	var left: int = battle.loot.get(PORT, 0)
	if left <= 0:
		battle._popup(battle.hero.position, "No %s" % PORT, Color("9fb0c8"))
		return
	if not battle.teleport():
		return
	if left == 1:
		battle.loot.erase(PORT)
	else:
		battle.loot[PORT] = left - 1
	wait[PORT] = COOLDOWN
	battle._store()


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(0, TABS) + Vector2(i % COLUMNS, i / COLUMNS) * (CELL + Vector2(GAP, GAP)), CELL)


func _tab_area(n: int) -> Rect2:
	var wide := (size.x - GAP * (PRESETS - 1)) / PRESETS
	return Rect2(n * (wide + GAP), 0, wide, TABS - 4)


func _switch(n: int) -> void:
	held = -1
	_close_picker()
	battle.set_potion_preset(n)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	accept_event()
	if not event.pressed:
		if held >= 0:
			use(battle.potion_slots[held], true)
			held = -1
		return
	for n in PRESETS:
		if _tab_area(n).has_point(event.position):
			_switch(n)
			return
	for i in battle.potion_slots.size():
		if not _cell(i).has_point(event.position):
			continue
		var item: String = battle.potion_slots[i]
		if not manual_only(item) and event.position.y > _cell(i).end.y - CHIP_H - 4:  # ibabang bahagi = AUTO
			battle.potion_auto[i] = not battle.potion_auto[i]
			battle._store()
		elif battle.potion_slots[i] == "":
			_open_picker(i)
		else:
			held = i
			held_time = 0.0


func _open_picker(slot: int) -> void:
	_close_picker()
	picker = Picker.new()
	picker.battle = battle
	picker.potions = self
	battle.ui.add_child(picker)  # huli sa ui para nasa ibabaw ng ibang panel
	picker.open(slot)


func _close_picker() -> void:
	if is_instance_valid(picker):
		picker.queue_free()
	picker = null


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(12)
	draw_style_box(back, Rect2(-6, -5, size.x + 12, size.y + 10))
	var font := HudStyle.theme().default_font
	for n in PRESETS:
		var tab := StyleBoxFlat.new()
		tab.bg_color = Color("d9c08a") if n == battle.potion_preset else Color(1, 1, 1, 0.12)
		tab.set_corner_radius_all(7)
		draw_style_box(tab, _tab_area(n))
		var ink := Color("15100a") if n == battle.potion_preset else Color.WHITE
		draw_string(font, _tab_area(n).position + Vector2(0, 16), "Preset %d" % (n + 1), HORIZONTAL_ALIGNMENT_CENTER, _tab_area(n).size.x, 14, ink)
	for i in battle.potion_slots.size():
		var item: String = battle.potion_slots[i]
		var area := _cell(i)
		var tint: Color = info(item).color if item else Color(0, 0, 0, 0.35)
		var thrown: bool = manual_only(item)
		var auto: bool = battle.potion_auto[i] and not thrown
		var box := StyleBoxFlat.new()
		box.bg_color = tint
		box.border_color = Color("ffd84a") if auto else tint.darkened(0.45)
		box.set_border_width_all(2 if auto else 1)
		box.set_corner_radius_all(12)
		draw_style_box(box, area)
		if item:
			var count: int = battle.loot.get(item, 0)
			ItemArt.draw(self, item, info(item), area.position + Vector2(16.5, 19.5), 27, 1.0 if count else 0.35)
			_text(area.position + Vector2(28, 18), info(item).short, 13, CELL.x - 29)
			_text(area.position + Vector2(28, 34), "x%d" % count, 12, CELL.x - 29)
			var left: float = wait.get(_family(item), 0.0)
			if left > 0:
				draw_rect(Rect2(area.position, Vector2(CELL.x, CELL.y - CHIP_H - 4)), Color(0, 0, 0, 0.6))
				_text(area.position + Vector2(0, 30), str(ceili(left)), 26, CELL.x)
		else:
			_text(area.position + Vector2(0, 26), "+ SET", 13, CELL.x)
		var chip := Rect2(area.position + Vector2(4, CELL.y - CHIP_H - 3), Vector2(CELL.x - 8, CHIP_H))
		var style := StyleBoxFlat.new()
		style.bg_color = ON if auto else Color(0, 0, 0, 0.55)
		style.set_corner_radius_all(7)
		draw_style_box(style, chip)
		draw_string(font, chip.position + Vector2(0, 16), "USE" if item == PORT else "TAP" if thrown else "AUTO", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 14, Color.WHITE)


func _text(at: Vector2, text: String, font_size: int, width: float) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color.WHITE)
