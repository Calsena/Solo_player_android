# FILE: potions.gd
# PURPOSE: NECESSITIES: 3 slot (HP at SP potion, Teleport) sa itaas-kanan ng player skills: pindot = inom, hawak = palitan,
#          AUTO = kusang iinom kapag bumaba sa porsiyentong nasa Settings > Potions.
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v2 | 2026-12-30 | Necessities ang tawag; may slide hide
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
# ===== Pang-balance: dito baguhin =====
const COOLDOWN := 10.0  # segundo, hiwalay ang HP at SP
const HP_HEAL := 0.3  # bahagi ng Max HP kada HP Potion
const SP_HEAL := 30.0  # SP kada SP Potion
const ITEMS := {
	"HP Potion": {"short": "HP", "icon": preload("res://assets/items/hp_potion.png"), "color": Color("a8473f")},
	"SP Potion": {"short": "SP", "icon": preload("res://assets/items/sp_potion.png"), "color": Color("3f6fb5")},
}
const CELL := Vector2(96, 64)  # kasya ang bilang hanggang 99999 nang hindi pumapatong sa icon
const GAP := 8.0
const SLOTS := 3  # HP/SP, HP/SP, Teleport
const PORT := "Teleport Scroll"  # ikatlong slot; walang AUTO
const PORT_ICON := preload("res://assets/items/teleport_scroll.png")
const TOP := 222.0  # pagitan ng minimap at player skills
const CHIP_H := 22.0
const HOLD := 0.5  # segundo ng hawak para palitan ang laman ng slot
const ON := Color("2f8a4a")

var battle: Node
var wait := {}  # item -> segundo ng cooldown
var held := -1  # slot na hinahawakan
var held_time := 0.0
var picker: PanelContainer


func _ready() -> void:
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_right = -12
	offset_left = offset_right - (CELL.x * SLOTS + GAP * (SLOTS - 1))
	offset_top = TOP
	offset_bottom = TOP + CELL.y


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
	if picker and battle.panel_hidden.get("needs", false):
		picker.queue_free()
		picker = null
	queue_redraw()


func _auto() -> void:
	var hero: Node3D = battle.hero
	for i in 2:
		var item: String = battle.potion_slots[i]
		if item == "" or not battle.potion_auto[i]:
			continue
		var now: float = hero.hp / hero.max_hp * 100.0 if item == "HP Potion" else battle.sp
		if now <= battle.potion_at[item]:
			use(item)


# Uminom ng isa. "manual" = may paliwanag kapag hindi puwede.
func use(item: String, manual := false) -> void:
	var hero: Node3D = battle.hero
	if hero.hp <= 0 or battle.cinema or wait.get(item, 0.0) > 0:
		return
	var left: int = battle.loot.get(item, 0)
	if left <= 0:
		if manual:
			battle._popup(hero.position, "No %s" % item, Color("9fb0c8"))
		return
	var is_hp := item == "HP Potion"
	if (hero.hp >= hero.max_hp) if is_hp else (battle.sp >= 100.0):
		if manual:
			battle._popup(hero.position, "%s is full" % ITEMS[item].short, Color("9fb0c8"))
		return
	if left == 1:
		battle.loot.erase(item)
	else:
		battle.loot[item] = left - 1
	wait[item] = COOLDOWN - battle.bonus("alchemy")
	if is_hp:
		var heal := minf(hero.max_hp * HP_HEAL * (1.0 + battle.bonus("medic")), hero.max_hp - hero.hp)
		hero.hp += heal
		hero.bar.value = hero.hp
		battle._popup(hero.position, "+%d HP" % ceili(heal), Color("7dff8a"))
		battle._refresh()
	else:
		var gain := minf(SP_HEAL, 100.0 - battle.sp)
		battle.sp += gain
		battle._popup(hero.position, "+%d SP" % ceili(gain), Color("8fe0ff"))
	battle._store()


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


func _draw_port(font: Font) -> void:
	var area := _cell(2)
	var count: int = battle.loot.get(PORT, 0)
	var box := StyleBoxFlat.new()
	box.bg_color = Color("2f7f8a")
	box.border_color = box.bg_color.darkened(0.45)
	box.set_border_width_all(1)
	box.set_corner_radius_all(12)
	draw_style_box(box, area)
	draw_texture_rect(PORT_ICON, Rect2(area.position + Vector2(6, 5), Vector2(34, 34)), false, Color(1, 1, 1, 1.0 if count else 0.35))
	_text(area.position + Vector2(42, 19), "TP", 16, CELL.x - 44)
	_text(area.position + Vector2(42, 36), "x%d" % count, 14, CELL.x - 44)
	var left: float = wait.get(PORT, 0.0)
	if left > 0:
		draw_rect(Rect2(area.position, Vector2(CELL.x, CELL.y - CHIP_H - 4)), Color(0, 0, 0, 0.6))
		_text(area.position + Vector2(0, 30), str(ceili(left)), 26, CELL.x)
	var chip := Rect2(area.position + Vector2(4, CELL.y - CHIP_H - 3), Vector2(CELL.x - 8, CHIP_H))
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0, 0, 0, 0.55)
	style.set_corner_radius_all(7)
	draw_style_box(style, chip)
	draw_string(font, chip.position + Vector2(0, 16), "USE", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 14, Color.WHITE)


func _cell(i: int) -> Rect2:
	return Rect2(Vector2(i * (CELL.x + GAP), 0), CELL)


func _gui_input(event: InputEvent) -> void:
	if not event is InputEventScreenTouch:
		return
	accept_event()
	if not event.pressed:
		if held >= 0:
			use(battle.potion_slots[held], true)
			held = -1
		return
	if _cell(2).has_point(event.position):
		_teleport()
		return
	for i in 2:
		if not _cell(i).has_point(event.position):
			continue
		if event.position.y > CELL.y - CHIP_H - 4:  # ibabang bahagi = AUTO
			battle.potion_auto[i] = not battle.potion_auto[i]
			battle._store()
		elif battle.potion_slots[i] == "":
			_open_picker(i)
		else:
			held = i
			held_time = 0.0


func _open_picker(slot: int) -> void:
	if picker:
		picker.queue_free()
	picker = PanelContainer.new()
	picker.theme = HudStyle.theme()
	picker.position = Vector2(-180, 0)
	add_child(picker)
	var list := VBoxContainer.new()
	picker.add_child(list)
	for item in ["HP Potion", "SP Potion", ""]:
		var button := Button.new()
		button.text = item if item else "Empty"
		button.custom_minimum_size = Vector2(160, 46)
		button.focus_mode = Control.FOCUS_NONE
		HudStyle.paint(button, ITEMS[item].color if item else Color("5a6072"))
		button.pressed.connect(func():
			battle.potion_slots[slot] = item
			battle._store()
			picker.queue_free()
			picker = null)
		list.add_child(button)


func _draw() -> void:
	var back := StyleBoxFlat.new()
	back.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	back.border_color = Color("d9c08a")
	back.set_border_width_all(2)
	back.set_corner_radius_all(12)
	draw_style_box(back, Rect2(-6, -18, size.x + 12, size.y + 22))
	var font := HudStyle.theme().default_font
	draw_string(font, Vector2(0, -5), "NECESSITIES", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color("d9c08a"))
	_draw_port(font)
	for i in 2:
		var item: String = battle.potion_slots[i]
		var area := _cell(i)
		var tint: Color = ITEMS[item].color if item else Color(0, 0, 0, 0.35)
		var box := StyleBoxFlat.new()
		box.bg_color = tint
		box.border_color = Color("ffd84a") if battle.potion_auto[i] else tint.darkened(0.45)
		box.set_border_width_all(2 if battle.potion_auto[i] else 1)
		box.set_corner_radius_all(12)
		draw_style_box(box, area)
		if item:
			var count: int = battle.loot.get(item, 0)
			draw_texture_rect(ITEMS[item].icon, Rect2(area.position + Vector2(6, 5), Vector2(34, 34)), false, Color(1, 1, 1, 1.0 if count else 0.35))
			_text(area.position + Vector2(42, 19), ITEMS[item].short, 16, CELL.x - 44)
			_text(area.position + Vector2(42, 36), "x%d" % count, 14, CELL.x - 44)
			var left: float = wait.get(item, 0.0)
			if left > 0:
				draw_rect(Rect2(area.position, Vector2(CELL.x, CELL.y - CHIP_H - 4)), Color(0, 0, 0, 0.6))
				_text(area.position + Vector2(0, 30), str(ceili(left)), 26, CELL.x)
		else:
			_text(area.position + Vector2(0, 28), "+ SET", 16, CELL.x)
		var chip := Rect2(area.position + Vector2(4, CELL.y - CHIP_H - 3), Vector2(CELL.x - 8, CHIP_H))
		var style := StyleBoxFlat.new()
		style.bg_color = ON if battle.potion_auto[i] else Color(0, 0, 0, 0.55)
		style.set_corner_radius_all(7)
		draw_style_box(style, chip)
		draw_string(font, chip.position + Vector2(0, 16), "AUTO", HORIZONTAL_ALIGNMENT_CENTER, chip.size.x, 14, Color.WHITE)


func _text(at: Vector2, text: String, font_size: int, width: float) -> void:
	var font := HudStyle.theme().default_font
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, 4, Color.BLACK)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, font_size, Color.WHITE)
