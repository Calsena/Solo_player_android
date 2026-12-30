extends ColorRect
# Screen ng gamit: character sa gitna, slot sa magkabilang gilid, bag sa baba.
# Pindot sa slot = hubarin; pindot sa gear sa bag = isuot.

const RespawnClock := preload("res://scripts/respawn_clock.gd")
const ItemData := preload("res://scripts/item_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")
const Loot := preload("res://scripts/loot.gd")
const StatData := preload("res://scripts/stat_data.gd")

const BOARD := Vector2(1280, 720)
const SLOT_COLOR := Color("2b3045")
const WORN_COLOR := Color("7a5a2a")
const ITEM_DIR := "res://assets/items/"  # dito ilalagay ang mga image galing Meshy
const ICON_SIZE := 32.0
const BOB := 4.0  # taas ng pag-angat-baba (px)
# Paliwanag sa ilalim ng bawat stat.
const STAT_HELP := {
	"STR": "P.Def, P.Pen, HP regen", "AGI": "Attack speed, walk speed",
	"VIT": "Max HP, HP regen", "INT": "M.Def, M.Pen, CDR, SP regen",
	"DEX": "P.Pen, SP regen", "PLUK": "Physical crit", "MLUK": "Magic crit",
}
# tab -> [slot sa kaliwa, slot sa kanan]
const TABS := {
	"Gear": [["crown", "helmet", "facemask", "weapon_r", "gloves", "leggings"], ["cape", "breastplate", "weapon_l", "belt", "shorts", "shoes"]],
	"Rings": [["ring_r1", "ring_r2", "ring_r3", "ring_r4", "ring_r5"], ["ring_l1", "ring_l2", "ring_l3", "ring_l4", "ring_l5"]],
	"Earrings": [["earring_r1", "earring_r2", "earring_r3"], ["earring_l1", "earring_l2", "earring_l3"]],
	"Tattoo": [["tattoo_head", "tattoo_r"], ["tattoo_l"]],
	"Elemental": [["elemental_1", "elemental_2"], ["elemental_3", "elemental_4"]],
	"Others": [["guardian", "wing", "pet"], ["aura", "title", "music"]],
	"Stats": [[], []],  # walang slot; tingnan ang _fill_stats
}

var battle: Node
var tab := "Gear"
var pets_open := false
var open_bag := ""  # uri ng bag na nakabukas ang window; "" = sarado
var board := Control.new()
var content := Control.new()  # binubuo ulit kapag may nagbago
var portrait := HudPortrait.new()


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS  # naka-pause ang laban habang bukas
	get_tree().paused = true
	color = Color(0.11, 0.12, 0.17, 0.97)
	theme = HudStyle.theme()
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)

	add_child(board)
	board.set_anchors_and_offsets_preset(PRESET_CENTER)
	board.offset_left = -BOARD.x / 2
	board.offset_right = BOARD.x / 2
	board.offset_top = -BOARD.y / 2
	board.offset_bottom = BOARD.y / 2

	var title := Label.new()
	title.text = "%s's Items" % battle.hero_name
	title.position = Vector2(32, 18)
	title.add_theme_font_size_override("font_size", 32)
	board.add_child(title)
	_button(board, "X", Rect2(1180, 14, 72, 56), Color("a8473f")).pressed.connect(func():
		get_tree().paused = false
		queue_free())

	portrait.position = Vector2(440, 76)
	portrait.size = Vector2(400, 440)
	board.add_child(portrait)
	portrait.show_hero(battle.id, battle._look())
	board.add_child(content)
	_fill()


func _button(parent: Control, text: String, rect: Rect2, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.clip_text = true
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	HudStyle.paint(button, tint)
	button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	parent.add_child(button)
	return button


func _fill() -> void:
	for node in content.get_children():
		content.remove_child(node)
		node.queue_free()

	var names := {}
	for slot in ItemData.SLOTS:
		names[slot[0]] = slot[1]
	for side in 2:
		var ids: Array = TABS[tab][side]
		for row in ids.size():
			var item: String = battle.equip.get(ids[row], "")
			var rect := Rect2(150 if side == 0 else 870, 80 + row * 72, 260, 66)
			var button := _button(content, "%s\n%s" % [names[ids[row]], ItemData.label(item) if item else "-"], rect, WORN_COLOR if item else SLOT_COLOR)
			button.disabled = item.is_empty()
			button.pressed.connect(_unequip.bind(ids[row]))

	if tab == "Stats":
		_fill_stats()

	var i := 0
	for key in TABS:
		var button := _button(content, key, Rect2(150 + i * 142, 524, 132, 56), Color("3f6fa8") if key == tab else SLOT_COLOR)
		button.pressed.connect(func():
			tab = key
			_fill())
		i += 1

	var resting: Array = battle.pet.resting
	_button(content, "Pets in Bag (%d)" % resting.size(), Rect2(1010, 524, 228, 56), Color("7a4fa8")).pressed.connect(func():
		pets_open = true
		_fill())

	_fill_bag()
	if pets_open:
		_pet_window()


# Mga pet na nasa bag: Summon kapag tapos na ang cooldown at nasa clear state.
func _pet_window() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.6)
	shade.position = Vector2(-2000, -2000)
	shade.size = Vector2(5280, 4720)
	content.add_child(shade)
	var window := Panel.new()
	window.position = Vector2(290, 80)
	window.size = Vector2(700, 560)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18263d")
	style.border_color = Color("d9c08a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	window.add_theme_stylebox_override("panel", style)
	content.add_child(window)
	_text(window, "Pets in Bag", Vector2(32, 18), 32, Color("d9c08a"))
	var clear: bool = battle.is_clear()
	_text(window, "Ready to summon" if clear else "In battle: get clear first", Vector2(32, 66), 20, Color("9fb0c8") if clear else Color("ff6b5e"))
	_button(window, "X", Rect2(606, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		pets_open = false
		_fill())
	var pet: RefCounted = battle.pet
	if pet.resting.is_empty():
		_text(window, "No pet in your bag.", Vector2(32, 130), 22, Color.WHITE)
		return
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 110)
	scroll.size = Vector2(640, 420)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	for i in pet.resting.size():
		var entry: Dictionary = pet.resting[i]
		var left: int = pet.rest_left(entry)
		var row := Control.new()
		row.custom_minimum_size = Vector2(630, 64)
		list.add_child(row)
		_text(row, "%s  Lv %d" % [entry.form.name, entry.level], Vector2(8, 16), 24, Color.WHITE)
		var ready := left == 0 and clear
		var button := _button(row, "Summon" if left == 0 else "CD %s" % RespawnClock.format(left), Rect2(430, 4, 190, 56), Color("2f8a4a") if ready else Color("5a6072"))
		button.disabled = not ready
		button.pressed.connect(func():
			pet.summon(battle, i)
			pets_open = false
			_fill())


# Kaliwa: stat points at Auto Add. Kanan: mga hinangong stat.
func _fill_stats() -> void:
	var left: int = StatData.points_left(battle.level, battle.added)
	_text(content, "Points: %d" % left, Vector2(150, 92), 24, Color("ffd84a") if left else Color("9fb0c8"))
	var toggle := _button(content, "Auto Add: %s" % ("ON" if battle.auto_stats else "OFF"), Rect2(280, 80, 160, 54), Color("2f8a4a") if battle.auto_stats else Color("5a6072"))
	toggle.add_theme_font_size_override("font_size", 18)
	toggle.pressed.connect(func():
		battle.set_auto_stats(not battle.auto_stats)
		_fill())

	var stats: Dictionary = StatData.totals(battle.id, battle.added)
	var row := 0
	for key in stats:
		var y := 142 + row * 52
		var bonus: int = battle.added.get(key, 0)
		_text(content, "%s   %d%s" % [StatData.LABELS.get(key, key), stats[key], "  (+%d)" % bonus if bonus else ""], Vector2(160, y), 22, Color.WHITE)
		# Ang pangunahing stat ng class ang nagpapataas din ng Attack.
		var attack: String = "Attack, " if battle.STYLES[battle.id].stat == key else ""
		_text(content, attack + STAT_HELP[key], Vector2(160, y + 29), 12, Color("9fb0c8"))
		if key in StatData.ADDABLE:
			var plus := _button(content, "+", Rect2(360, y, 80, 46), Color("3f6fa8") if left else SLOT_COLOR)
			plus.disabled = left <= 0
			plus.pressed.connect(func():
				battle.add_point(key)
				_fill())
		row += 1

	var d: Dictionary = battle.derived
	var lines := [
		["Attack", "%d" % battle.hero.atk], ["Max HP", "%d" % battle.hero.max_hp],
		["Physical Pen", "%.1f" % d.ppen], ["Magical Pen", "%.1f" % d.mpen],
		["Physical Def", "%.1f" % d.pdef], ["Magical Def", "%.1f" % d.mdef],
		["Physical Crit", "%.1f%%" % (d.pcrit * 100)], ["Magic Crit", "%.1f%%" % (d.mcrit * 100)],
		["Attack Speed", "%.2f / s" % (1.0 / d.interval)], ["Walk Speed", "%.2f m/s" % d.walk],
		["HP Regen", "%.1f / s" % (battle.hero.max_hp * d.hp_regen)], ["SP Regen", "%.1f / s" % d.sp_regen],
		["Skill Cooldown", "%.1f s  (-%d%%)" % [6.0 * (1.0 - d.cdr), roundi(d.cdr * 100)]],
	]
	for n in lines.size():
		var y := 84 + n * 33  # kasya ang 13 linya sa itaas ng mga tab
		_text(content, lines[n][0], Vector2(850, y), 21, Color("9fb0c8"))
		_text(content, lines[n][1], Vector2(1030, y), 21, Color.WHITE)


# Apat na uri ng bag sa baba; pindot = bubukas ang window ng laman.
func _fill_bag() -> void:
	var column := 0
	for type in ItemData.BAG_TYPES:
		var used: int = battle.bag_used(type)
		var capacity: int = battle.bag_capacity(type)
		var card := _button(content, "%s Bag\n%d / %d slots" % [ItemData.BAG_TYPES[type].label, used, capacity], Rect2(150 + column * 248, 600, 236, 96), WORN_COLOR)
		card.add_theme_font_size_override("font_size", 19)
		_bag_icon(card, type, Rect2(12, 18, 52, 52))
		if used >= capacity:
			card.add_theme_color_override("font_color", Color("ff6b5e"))
		card.pressed.connect(func():
			open_bag = type
			_fill())
		column += 1
	if open_bag:
		_bag_window()


# Window sa ibabaw ng Items screen: mga bag na nakakabit, at lahat ng puwesto na naka-scroll.
func _bag_window() -> void:
	var shade := ColorRect.new()  # harang para hindi mapindot ang nasa likod
	shade.color = Color(0, 0, 0, 0.6)
	shade.position = Vector2(-2000, -2000)
	shade.size = Vector2(5280, 4720)
	content.add_child(shade)
	var window := Panel.new()
	window.position = Vector2(140, 40)
	window.size = Vector2(1000, 640)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18263d")
	style.border_color = Color("d9c08a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	window.add_theme_stylebox_override("panel", style)
	content.add_child(window)

	var used: int = battle.bag_used(open_bag)
	var capacity: int = battle.bag_capacity(open_bag)
	_text(window, "%s Bag" % ItemData.BAG_TYPES[open_bag].label, Vector2(32, 18), 32, Color("d9c08a"))
	_text(window, "Total slots: %d    Used: %d    Free: %d" % [capacity, used, maxi(capacity - used, 0)], Vector2(32, 66), 20, Color("ff6b5e") if used >= capacity else Color("9fb0c8"))
	_button(window, "X", Rect2(906, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		open_bag = ""
		_fill())

	var slots: Array = battle.bags[open_bag]
	for n in slots.size():
		var size: int = slots[n]
		var slot := _button(window, "Bag %d\n%s" % [n + 1, size if size else "empty"], Rect2(32 + n * 94, 104, 88, 56), WORN_COLOR if size else SLOT_COLOR)
		slot.add_theme_font_size_override("font_size", 15)
		slot.disabled = true  # pang-display muna: wala pang ibang bag na makukuha
		_bag_icon(slot, open_bag if size else "empty", Rect2(4, 12, 28, 28))  # X kapag walang bag

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 180)
	scroll.size = Vector2(940, 440)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 7
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	if open_bag == "gear":
		for entry in battle.bag:
			_cell(grid, entry.name, ItemData.label(entry.name), Color("d9c08a")).pressed.connect(_wear.bind(entry))
	else:
		for item in Loot.ITEMS:
			if ItemData.bag_of(item[0]) != open_bag:
				continue
			var left: int = battle.loot.get(item[0], 0)
			while left > 0:
				_cell(grid, item[0], "%s\nx%d" % [item[0], mini(left, ItemData.STACK)], Color(item[2]))
				left -= ItemData.STACK
	# Mga bakanteng puwesto, para kita ang kabuuan.
	for n in range(grid.get_child_count(), capacity):
		var empty := Panel.new()
		empty.custom_minimum_size = Vector2(126, 90)
		empty.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
		var box := StyleBoxFlat.new()
		box.bg_color = Color("101a2b")
		box.border_color = Color(1, 1, 1, 0.1)
		box.set_border_width_all(2)
		box.set_corner_radius_all(10)
		empty.add_theme_stylebox_override("panel", box)
		grid.add_child(empty)
		_text(empty, str(n + 1), Vector2(10, 4), 14, Color(1, 1, 1, 0.25))


func _text(parent: Control, text: String, at: Vector2, font_size: int, tint: Color) -> void:
	var label := Label.new()
	label.text = text
	label.position = at
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)


# Isang puwestong may laman: image ng item sa itaas (nag-aangat-baba), text sa ibaba.
func _cell(grid: Control, item: String, text: String, tint: Color) -> Button:
	var button := _button(grid, text, Rect2(0, 0, 126, 90), SLOT_COLOR)
	button.custom_minimum_size = Vector2(126, 90)
	button.add_theme_font_size_override("font_size", 15)
	button.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.content_margin_top = 40  # puwang para sa image
		style.content_margin_bottom = 8
		button.add_theme_stylebox_override(state, style)
	_image(button, item, tint, Rect2((126 - ICON_SIZE) / 2, 8, ICON_SIZE, ICON_SIZE))
	return button


# PNG ng bag sa kaliwa ng button (bag_gem, bag_gear, bag_potion, bag_other, bag_empty); umuusog pakanan ang text.
func _bag_icon(button: Button, type: String, rect: Rect2) -> TextureRect:
	for state in ["normal", "hover", "pressed", "disabled"]:
		var style := button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.content_margin_left = rect.end.x
		button.add_theme_stylebox_override(state, style)
	return _image(button, "bag_" + type, Color("d9c08a"), rect)


# Kapag wala pang PNG, bilog na kakulay muna.
func _image(parent: Control, item: String, tint: Color, rect: Rect2) -> TextureRect:
	var image := TextureRect.new()
	var path := ITEM_DIR + item.to_snake_case() + ".png"
	if ResourceLoader.exists(path):
		image.texture = load(path)
	else:
		var gradient := Gradient.new()
		gradient.offsets = PackedFloat32Array([0.0, 0.85, 1.0])
		gradient.colors = PackedColorArray([tint.lightened(0.5), tint, Color(tint, 0.0)])
		var orb := GradientTexture2D.new()
		orb.gradient = gradient
		orb.fill = GradientTexture2D.FILL_RADIAL
		orb.fill_from = Vector2(0.5, 0.5)
		orb.fill_to = Vector2(1.0, 0.5)
		image.texture = orb
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.position = rect.position
	image.size = rect.size
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(image)
	# Gumagalaw kahit naka-pause ang laro, dahil PROCESS_MODE_ALWAYS ang screen.
	var tween := image.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(image, "position:y", rect.position.y - BOB, 0.7)
	tween.tween_property(image, "position:y", rect.position.y, 0.7)
	return image


func _unequip(slot: String) -> void:
	if battle.bag_used("gear") >= battle.bag_capacity("gear"):  # puno na: hindi mahuhubad
		return
	battle.bag.append({"slot": slot, "name": battle.equip[slot]})
	battle.equip.erase(slot)
	_changed()


func _wear(entry: Dictionary) -> void:
	battle.bag.erase(entry)
	if battle.equip.has(entry.slot):  # ibalik sa bag ang dating suot
		battle.bag.append({"slot": entry.slot, "name": battle.equip[entry.slot]})
	battle.equip[entry.slot] = entry.name
	_changed()


func _changed() -> void:
	battle.refresh_gear()
	portrait.show_hero(battle.id, battle._look())
	_fill()
