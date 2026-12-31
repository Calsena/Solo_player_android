# FILE: potion_picker.gd
# PURPOSE: "Bag" window ng Necessities: nasa kaliwa ang preset at 10 slot, nasa kanan ang items at pagkain.
#          Pindot sa slot = piliin, pindot sa item = ilagay (magpapalit kung nasa ibang slot na).
# DEPENDS: battle.gd, potions.gd, item_art.gd, item_data.gd, hud_style.gd
# VERSION: v2 | 2026-12-31 | icon na bag window
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const ItemArt := preload("res://scripts/item_art.gd")
const ItemData := preload("res://scripts/item_data.gd")
const PAGES := ["Items", "Food"]
const PER_PAGE := 18
const WINDOW := Vector2(940, 466)
const ZOOM := 1.2  # laki ng window sa screen
const GOLD := Color("dec082")
const PICKED := Color("ffd84a")
const PANEL := Color("16121a")
const INSIDE := Color("201a24")
const TILE := Color("2c2430")
const EDGE := Color("6e5c46")
const GREY := Color("aaa5b4")
const GROUPS := ["POTIONS & TELEPORT", "BUFFS", "CURES", "DEBUFFS"]
const DESC := {
	"HP Potion": "Heals 30% of Max HP", "SP Potion": "Restores 30% of Max SP",
	"Yellow HP Potion": "Heals 50% of Max HP", "Yellow SP Potion": "Restores 50% of Max SP",
	"Blue HP Potion": "Heals 100% of Max HP", "Blue SP Potion": "Restores 100% of Max SP",
	"Antidote": "Immune: Poison, Bleed (60s)", "Burn Salve": "Immune: Burn, Freeze (60s)",
	"Clarity Tonic": "Immune: Sleep, Silence, Blind, Fear (60s)", "Iron Will Draught": "Immune: Stun, Root, Slow, Paralysis (30s)",
	"Teleport Scroll": "Go to the place picked on the map",
	"Purify Elixir": "Removes all debuffs", "Battle Tonic": "Attack +20% (60s)", "Stone Tonic": "Damage taken -20% (60s)",
	"Regen Potion": "Restores 2% HP per second (20s)", "Shield Potion": "Shield: 30% of Max HP (60s)",
	"Focus Tonic": "Skill cooldown -20% (60s)", "Poison Flask": "Throw: poison (6s)", "Slow Bomb": "Throw: 40% slower (4s)",
	"Silence Powder": "Throw: no skills (3s)", "Armor Break Oil": "Throw: +30% damage taken (8s)",
}

var battle: Node
var potions: Control
var slot := 0  # napiling slot
var page := 0  # 0 Items, 1 Food
var food_page := 0
var peek := ""  # sangkap na tinitingnan (hindi mailalagay)
var spots := []  # [Rect2, Callable]: mga napipindot, binubuo tuwing guhit


func open(at: int) -> void:
	slot = at
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP  # hindi tumatagos sa laro
	battle.controls.blocked = true  # pati joystick at Attack sa ilalim ng window
	_fit()


func _exit_tree() -> void:
	battle.controls.blocked = false


# Nasa gitna; hindi lalampas sa maliit na screen.
func _fit() -> void:
	var screen := get_viewport_rect().size
	pivot_offset = screen / 2
	scale = Vector2.ONE * minf(ZOOM, minf((screen.x - 20) / WINDOW.x, (screen.y - 20) / WINDOW.y))


func _process(_delta: float) -> void:
	_fit()
	if Engine.get_process_frames() % 6 == 0:
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	accept_event()
	if not event.pressed:
		return
	for spot in spots:
		if spot[0].has_point(event.position):
			spot[1].call()
			queue_redraw()
			return


func _origin() -> Vector2:
	return (size - WINDOW) / 2


func _group_of(item: String) -> int:
	var info: Dictionary = potions.ITEMS[item]
	if info.has("heal") or info.has("port"):
		return 0
	if info.has("foe"):
		return 3
	return 2 if info.has("immune") or info.has("purify") else 1


# Area sa loob ng window.
func _at(x: float, y: float, w: float, h: float) -> Rect2:
	return Rect2(_origin() + Vector2(x, y), Vector2(w, h))


func _box(area: Rect2, fill: Color, radius := 10, edge := Color.TRANSPARENT, width := 2) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.set_corner_radius_all(radius)
	if edge.a > 0:
		style.border_color = edge
		style.set_border_width_all(width)
	draw_style_box(style, area)


func _write(at: Vector2, text: String, font_size: int, color := Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, align, width, font_size, 3, Color("0a080c"))
	draw_string(font, at, text, align, width, font_size, color)


func _tap_area(area: Rect2, text: String, fill: Color, action: Callable, ink := Color.WHITE) -> void:
	_box(area, fill, 8)
	draw_string(HudStyle.theme().default_font, area.position + Vector2(0, area.size.y / 2 + 6), text, HORIZONTAL_ALIGNMENT_CENTER, area.size.x, 16, ink)
	spots.append([area, action])


# Kahon ng slot o item: icon sa gitna, bilang sa ibaba.
func _tile(area: Rect2, item: String, picked: bool, action: Callable) -> void:
	_box(area, TILE, 12, PICKED if picked else EDGE, 4 if picked else 2)
	if item != "":
		var count: int = battle.loot.get(item, 0)
		ItemArt.draw(self, item, potions.info(item), area.get_center() - Vector2(0, 5), area.size.x * 0.58, 1.0 if count else 0.35)
		_write(Vector2(area.position.x, area.end.y - 6), str(count), 14, Color.WHITE if count else GREY, HORIZONTAL_ALIGNMENT_RIGHT, area.size.x - 6)
	spots.append([area, action])


func _draw() -> void:
	spots = []
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))
	_box(Rect2(_origin(), WINDOW), PANEL, 20, GOLD, 3)
	_write(_origin() + Vector2(26, 44), "NECESSITIES", 26, GOLD)
	_tap_area(_at(878, 14, 44, 40), "X", Color("a8473f"), queue_free)
	for n in potions.PRESETS:
		var active: bool = n == battle.potion_preset
		_tap_area(_at(26 + n * 108, 62, 102, 32), "Preset %d" % (n + 1), GOLD if active else TILE, battle.set_potion_preset.bind(n), Color("1e140a") if active else GREY)

	for at in potions.SLOTS:
		var area := _at(26 + (at % 4) * 82, 112 + (at / 4) * 84, 74, 74)
		var item: String = battle.potion_slots[at]
		_tile(area, item, at == slot, _pick_slot.bind(at))
		if item == "":
			_write(area.position + Vector2(0, 46), "+", 28, EDGE, HORIZONTAL_ALIGNMENT_CENTER, area.size.x)

	_box(_at(360, 64, 562, 388), INSIDE, 14)
	for n in PAGES.size():
		_tap_area(_at(376 + n * 188, 72, 180, 30), PAGES[n], GOLD if n == page else TILE, _pick_page.bind(n), Color("1e140a") if n == page else GREY)
	var held: String = battle.potion_slots[slot]
	if page == 0:
		_draw_items(held)
	else:
		_draw_food(held)
	_detail(held if peek == "" else peek)


func _draw_items(held: String) -> void:
	for row in GROUPS.size():
		_write(_origin() + Vector2(376, 118 + row * 85), GROUPS[row], 13, GOLD)
	var used := [0, 0, 0, 0]  # ilan na ang nasa bawat hanay
	for item in potions.ITEMS:
		var row := _group_of(item)
		_tile(_at(376 + used[row] * 76, 123 + row * 85, 68, 68), item, item == held, _put.bind(item))
		used[row] += 1


# Lahat ng pagkain sa bag: luto muna (puwedeng ilagay sa slot), saka sangkap (isda at pananim).
func _foods() -> Array:
	var made := []
	var raw := []
	for item in battle.loot:
		if battle.loot[item] <= 0 or potions.ITEMS.has(item):
			continue
		if potions.info(item).has("food"):
			made.append(item)
		elif ItemData.bag_of(item) == "potion":
			raw.append(item)
	made.sort()
	raw.sort()
	return made + raw


func _draw_food(held: String) -> void:
	var foods := _foods()
	var pages := maxi(ceili(foods.size() / float(PER_PAGE)), 1)
	food_page = clampi(food_page, 0, pages - 1)
	if foods.is_empty():
		_write(_origin() + Vector2(360, 250), "No food yet - cook at the Cook NPC", 16, GREY, HORIZONTAL_ALIGNMENT_CENTER, 562)
	for n in mini(PER_PAGE, foods.size() - food_page * PER_PAGE):
		var item: String = foods[food_page * PER_PAGE + n]
		var made: bool = potions.info(item).has("food")
		var area := _at(376 + (n % 6) * 90, 110 + (n / 6) * 100, 84, 94)
		_box(area, TILE, 12, PICKED if item == held or item == peek else EDGE, 4 if item == held or item == peek else 2)
		ItemArt.draw(self, item, potions.info(item) if made else {"raw": true, "color": Color("6a9a4a")}, area.position + Vector2(42, 28), 36)
		draw_multiline_string(HudStyle.theme().default_font, area.position + Vector2(2, 58), item, HORIZONTAL_ALIGNMENT_CENTER, 80, 11, 2, Color.WHITE if made else GREY)
		_write(area.position + Vector2(0, 90), "x%d" % battle.loot[item], 12, Color.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, 78)
		spots.append([area, _put.bind(item) if made else _look.bind(item)])
	if pages > 1:
		_tap_area(_at(560, 414, 50, 30), "<", TILE, _turn.bind(-1))
		_write(_origin() + Vector2(616, 434), "%d / %d" % [food_page + 1, pages], 14, GREY, HORIZONTAL_ALIGNMENT_CENTER, 80)
		_tap_area(_at(702, 414, 50, 30), ">", TILE, _turn.bind(1))


func _pick_slot(at: int) -> void:
	slot = at
	peek = ""


func _pick_page(n: int) -> void:
	page = n
	peek = ""


func _turn(step: int) -> void:
	food_page += step


func _look(item: String) -> void:
	peek = item


# Ibaba sa kaliwa: ano ang nasa napiling slot.
func _detail(held: String) -> void:
	_box(_at(26, 362, 320, 90), INSIDE, 12)
	if held == "":
		_write(_origin() + Vector2(26, 412), "Empty slot - tap an item", 16, GREY, HORIZONTAL_ALIGNMENT_CENTER, 320)
		return
	var made: bool = potions.ITEMS.has(held) or potions.info(held).has("food")
	var info: Dictionary = potions.info(held) if made else {"raw": true, "color": Color("6a9a4a")}
	ItemArt.draw(self, held, info, _origin() + Vector2(58, 407), 44)
	_write(_origin() + Vector2(92, 384), "%s  x%d" % [held, battle.loot.get(held, 0)], 16)
	var text: String = info.food.buff if info.has("food") else DESC.get(held, "Ingredient - cook it first")
	draw_multiline_string(HudStyle.theme().default_font, _origin() + Vector2(92, 399), text, HORIZONTAL_ALIGNMENT_LEFT, 250, 10, 2, GREY)
	if not made:
		return
	_tap_area(_at(92, 418, 112, 30), "Remove", Color("a8473f"), _put.bind(""))
	if potions.manual_only(held):
		_box(_at(212, 418, 112, 30), TILE, 8)
		_write(_origin() + Vector2(212, 438), "TAP only", 15, GREY, HORIZONTAL_ALIGNMENT_CENTER, 112)
	else:
		var on: bool = battle.potion_auto[slot]
		_tap_area(_at(212, 418, 112, 30), "AUTO ON" if on else "AUTO OFF", Color("2f8a4a") if on else Color("5a6072"), _tap_auto)


# Ilagay sa napiling slot; walang doble sa isang preset.
func _put(item: String) -> void:
	var from: int = battle.potion_slots.find(item) if item != "" else -1
	if from >= 0 and from != slot:
		battle.potion_slots[from] = battle.potion_slots[slot]
		var auto: bool = battle.potion_auto[from]
		battle.potion_auto[from] = battle.potion_auto[slot]
		battle.potion_auto[slot] = auto
	battle.potion_slots[slot] = item
	peek = ""
	battle._store()


func _tap_auto() -> void:
	battle.potion_auto[slot] = not battle.potion_auto[slot]
	battle._store()
