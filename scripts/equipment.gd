extends ColorRect
# Screen ng gamit: character sa gitna, slot sa magkabilang gilid, bag sa baba.
# Pindot sa slot = hubarin; pindot sa gear sa bag = isuot.

const ItemData := preload("res://scripts/item_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")
const MineData := preload("res://scripts/mine_data.gd")
const Loot := preload("res://scripts/loot.gd")
const StatData := preload("res://scripts/stat_data.gd")
const Gear := preload("res://scripts/gear.gd")
const GearSets := preload("res://scripts/gear_sets.gd")
const BagPicker := preload("res://scripts/bag_picker.gd")
const BagPortal := preload("res://scripts/bag_portal.gd")

const BOARD := Vector2(1280, 720)
const SLOT_COLOR := Color("2b3045")
const WORN_COLOR := Color("7a5a2a")
const ITEM_DIR := "res://assets/items/"  # dito ilalagay ang mga image galing Meshy
const ICON_SIZE := 32.0
const BOB := 4.0  # taas ng pag-angat-baba (px)
# Paliwanag sa ilalim ng bawat stat.
const STAT_HELP := {
	"STR": "P.Def, P.Pen, HP regen", "AGI": "Attack speed",
	"VIT": "Max HP, HP regen", "INT": "M.Def, M.Pen, CDR, SP regen",
	"DEX": "P.Pen, SP regen", "PLUK": "Physical crit", "MLUK": "Magic crit",
}
# tab -> [slot sa kaliwa, slot sa kanan]
const TABS := {
	"Gear": [["crown", "helmet", "facemask", "weapon_r", "gloves", "leggings"], ["cape", "breastplate", "weapon_l", "belt", "shorts", "shoes"]],
	"Rings": [["ring_r1", "ring_r2", "ring_r3", "ring_r4", "ring_r5"], ["ring_l1", "ring_l2", "ring_l3", "ring_l4", "ring_l5"]],
	"Earrings": [["earring_r1", "earring_r2", "earring_r3"], ["earring_l1", "earring_l2", "earring_l3"]],
	"Tattoo": [["tattoo_head", "tattoo_r"], ["tattoo_l"]],
	"Elemental": [["elemental"], []],
	"Others": [["guardian", "wing", "pet"], ["aura", "title", "music"]],
	"Stats": [[], []],  # walang slot; tingnan ang _fill_stats
}

# Paano pagsamahin ang mga stat, ayon sa formula sa stat_data.gd.
const COMBOS := [
	["TANK", "VIT + STR", "VIT raises Max HP. STR raises Physical Defense and Physical Pen. Both help HP regen. Best if you want to survive bosses.", ["STR"]],
	["ATTACK SPEED", "STR or DEX + AGI", "Your main stat makes each hit stronger and AGI makes you attack more often. AGI does not change walk speed.", ["STR", "DEX"]],
	["CRITICAL", "DEX or STR + P.LUK", "Each P.LUK point gives +0.5% physical crit, up to 50%.", ["STR", "DEX"]],
	["SHARPSHOOTER", "DEX + AGI", "DEX adds Attack (for DEX classes), Physical Pen and SP regen. AGI adds attack speed.", ["DEX"]],
	["MAGE", "INT + M.LUK", "INT raises Magical Pen, Magical Defense, SP regen and shortens skill cooldowns. M.LUK adds magic crit.", ["INT"]],
	["SUPPORT", "INT + VIT", "More SP regen and Magical Defense from INT, and more Max HP from VIT.", ["INT"]],
]

var battle: Node
var tab := "Gear"
var open_bag := ""  # uri ng bag na nakabukas ang window; "" = sarado
var board := Control.new()
var content := Control.new()  # binubuo ulit kapag may nagbago
var portrait := HudPortrait.new()
var show_sets := false  # window ng set bonus (Gear tab)
const PER_PAGE := 98  # puwesto bawat page ng bag (7 x 14), iwas lag
var bag_page := 0
var show_guide := false  # gabay sa stat combination (Stats tab)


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
			var button := _button(content, "%s\n%s" % [names[ids[row]], Gear.text(ids[row], item, battle.worn.get(ids[row], {})) if item else "-"], rect, WORN_COLOR if item else SLOT_COLOR)
			button.disabled = item.is_empty()
			if battle.worn.get(ids[row], {}).has("set"):
				button.add_theme_font_size_override("font_size", 17)  # mas mahaba ang pangalan
			button.pressed.connect(_unequip.bind(ids[row]))

	if tab == "Stats":
		_fill_stats()

	var i := 0
	for key in TABS:
		var button := _button(content, key, Rect2(150 + i * 142, 524, 132, 56), Color("3f6fa8") if key == tab else SLOT_COLOR)
		button.pressed.connect(func():
			tab = key
			show_guide = false
			show_sets = false
			portrait.visible = true
			_fill())
		if key == "Stats" and StatData.points_left(battle.level, battle.added) > 0:
			_alert(Vector2(150 + i * 142 + 108, 510))
		i += 1

	if tab == "Gear":
		_button(content, "Set Bonus", Rect2(1000, 14, 164, 56), Color("7a5a2a")).pressed.connect(func():
			show_sets = true
			_fill())

	_fill_bag()
	if show_sets:
		_set_window()
	if show_guide:
		_stat_guide()


# Pulang "!" sa kanto ng button: may stat points pa na hindi nailalagay.
func _alert(at: Vector2) -> void:
	var mark := Label.new()
	mark.text = "!"
	mark.position = at
	mark.size = Vector2(30, 30)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.add_theme_font_size_override("font_size", 22)
	mark.add_theme_color_override("font_color", Color.WHITE)
	var dot := StyleBoxFlat.new()
	dot.bg_color = Color("e0352b")
	dot.border_color = Color.WHITE
	dot.set_border_width_all(2)
	dot.set_corner_radius_all(15)
	mark.add_theme_stylebox_override("normal", dot)
	content.add_child(mark)


# Kaliwa: stat points at Auto Add. Kanan: mga hinangong stat.
func _fill_stats() -> void:
	var left: int = StatData.points_left(battle.level, battle.added)
	_text(content, "Points: %d" % left, Vector2(150, 92), 24, Color("ffd84a") if left else Color("9fb0c8"))
	var toggle := _button(content, "Auto Add: %s" % ("ON" if battle.auto_stats else "OFF"), Rect2(280, 80, 160, 54), Color("2f8a4a") if battle.auto_stats else Color("5a6072"))
	toggle.add_theme_font_size_override("font_size", 18)
	toggle.pressed.connect(func():
		battle.set_auto_stats(not battle.auto_stats)
		_fill())

	var guide := _button(content, "Combos", Rect2(448, 80, 120, 54), Color("7a5a2a"))
	guide.add_theme_font_size_override("font_size", 18)
	guide.pressed.connect(func():
		show_guide = true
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
			var minus := _button(content, "-", Rect2(350, y, 44, 46), Color("a8473f") if bonus else SLOT_COLOR)
			minus.disabled = bonus <= 0
			minus.modulate.a = 1.0 if bonus else 0.4
			minus.pressed.connect(func():
				battle.remove_point(key)
				_fill())
			var plus := _button(content, "+", Rect2(398, y, 44, 46), Color("3f6fa8") if left else SLOT_COLOR)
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
	portrait.visible = not show_guide


# Sariling window sa ibabaw ng Items screen (English ang paliwanag).
func _stat_guide() -> void:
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
	_text(window, "Stat Combos", Vector2(32, 18), 32, Color("d9c08a"))
	var main: String = battle.STYLES[battle.id].stat
	_text(window, "Your class attacks with %s: +1.5 Attack per point." % main, Vector2(32, 68), 22, Color("ffd84a"))
	_button(window, "X", Rect2(906, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		show_guide = false
		_fill())

	var scroll := ScrollContainer.new()  # i-drag pataas o pababa
	scroll.position = Vector2(32, 116)
	scroll.size = Vector2(940, 500)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	for combo: Array in COMBOS:
		var fits: bool = main in combo[3]
		var tint := Color("7dff8a") if fits else Color.WHITE
		_guide_line(list, "%s:  %s%s" % [combo[0], combo[1], "   (recommended for you)" if fits else ""], 28, tint)
		_guide_line(list, combo[2] + "\n", 22, Color("9fb0c8"))
	_guide_line(list, "Use the \"-\" button in the Stats tab to take back a point you added. This turns Auto Add off.", 22, Color("d9c08a"))


func _guide_line(list: Control, text: String, font_size: int, tint: Color) -> void:
	var line := Label.new()
	line.text = text
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.add_theme_font_size_override("font_size", font_size)
	line.add_theme_color_override("font_color", tint)
	list.add_child(line)


# Mga set na suot at ang bonus nila.
func _set_window() -> void:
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
	portrait.visible = false
	var most := GearSets.most(battle.id)
	_text(window, "Set Bonus", Vector2(32, 18), 32, Color("d9c08a"))
	_text(window, "Wear 4, 8, or %d pieces of one set in the Gear tab." % most, Vector2(32, 68), 20, Color("9fb0c8"))
	_button(window, "X", Rect2(906, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		show_sets = false
		portrait.visible = true
		_fill())
	var scroll := ScrollContainer.new()
	scroll.position = Vector2(32, 110)
	scroll.size = Vector2(940, 506)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	window.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	var sets := GearSets.active(battle.id, battle.equip, battle.worn)
	if sets.is_empty():
		_guide_line(list, "You are not wearing any set piece yet. Buy one at the Gear Shop, or use the Set tab of the Forge.", 22, Color.WHITE)
	for entry: Dictionary in sets:
		var tint := Color("7dff8a") if entry.step else Color.WHITE
		_guide_line(list, "%s Set  (%d / %d)  -  %s" % [entry.name, entry.count, most, GearSets.focus_of(battle.id, entry.name)], 26, tint)
		var parts := PackedStringArray()
		for key: String in entry.bonus:
			var value: float = entry.bonus[key]
			var shown := "%d" % roundi(value) if key == "endurance" else "%.1f%%" % (value * 100)
			parts.append("+%s %s" % [shown, GearSets.LABELS[key]])
		_guide_line(list, ",  ".join(parts) if parts.size() else "Wear 4 pieces to start the bonus.", 20, Color("9fb0c8"))


# Apat na uri ng bag sa baba; pindot = bubukas ang window ng laman.
func _fill_bag() -> void:
	var column := 0
	for type in ItemData.BAG_TYPES:
		var used: int = battle.bag_used(type)
		var capacity: int = battle.bag_capacity(type)
		var card := _button(content, "%s\n%d / %d slots" % [ItemData.card_name(type), used, capacity], Rect2(150 + column * 248, 600, 236, 96), WORN_COLOR)
		card.add_theme_font_size_override("font_size", 15 if ItemData.BAG_TYPES[type].has("card") else 19)
		_bag_icon(card, type, Rect2(12, 18, 52, 52))
		if used >= capacity:
			card.add_theme_color_override("font_color", Color("ff6b5e"))
		card.pressed.connect(_open_bag.bind(type))
		column += 1
	if open_bag:
		_bag_window()


# Kapag may Dimensional Bag ang uri, portal muna bago bumukas.
func _open_bag(type: String) -> void:
	var show_bag := func():
		open_bag = type
		bag_page = 0
		_fill()
	if not battle.bags[type].has(ItemData.DIMENSIONAL):
		show_bag.call()
		return
	var portal := BagPortal.new()
	portal.battle = battle
	portal.done.connect(show_bag)
	add_child(portal)


# Change Bag window; slot -1 = bag ng pet.
func _change_bag(type: String, slot: int) -> void:
	var picker := BagPicker.new()
	picker.battle = battle
	picker.bag_type = type
	picker.bag_slot = slot
	picker.changed = _fill
	add_child(picker)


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
	if open_bag == "gem":
		_text(window, "Mining Lv %d  (%d / %d XP)" % [battle.mining.levels.miner, battle.mining.xps.miner, MineData.need_xp(battle.mining.levels.miner)], Vector2(560, 30), 22, Color("7dff8a"))
		_text(window, "To forge: visit the Blacksmith inside a castle", Vector2(520, 120), 18, Color("9fb0c8"))
	elif open_bag == "potion":
		_text(window, "Fishing Lv %d    Farming Lv %d" % [battle.mining.levels.fisher, battle.mining.levels.farmer], Vector2(560, 30), 22, Color("7dff8a"))
	_button(window, "X", Rect2(906, 18, 70, 56), Color("a8473f")).pressed.connect(func():
		open_bag = ""
		_fill())

	var slots: Array = battle.bags[open_bag]
	for n in slots.size():
		var size: int = slots[n]
		var slot := _button(window, "Bag %d\n%s" % [n + 1, size if size else "empty"], Rect2(32 + n * 94, 104, 88, 56), WORN_COLOR if size else SLOT_COLOR)
		slot.add_theme_font_size_override("font_size", 15)
		slot.pressed.connect(_change_bag.bind(open_bag, n))  # palit ng bag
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
			var cell := _cell(grid, entry.name, Gear.text(entry.slot, entry.name, entry).replace("  ", "\n"), Gear.color(entry.get("lv", 1)))
			if entry.has("set"):
				cell.add_theme_font_size_override("font_size", 12)
			cell.pressed.connect(_wear.bind(entry))
	else:
		var stacks := []  # [item, bilang] ng buong bag
		for item in Loot.ITEMS:
			if ItemData.bag_of(item[0]) != open_bag:
				continue
			var left: int = battle.loot.get(item[0], 0)
			while left > 0:
				stacks.append([item, mini(left, ItemData.STACK)])
				left -= ItemData.STACK
		var pages := maxi(ceili(stacks.size() / float(PER_PAGE)), 1)
		bag_page = clampi(bag_page, 0, pages - 1)
		if pages > 1:
			_text(window, "Page %d / %d" % [bag_page + 1, pages], Vector2(700, 68), 20, Color("d9c08a"))
			for step in [-1, 1]:
				var turn := _button(window, "<" if step < 0 else ">", Rect2(824 if step < 0 else 906, 104, 70, 56), Color("3f6fa8"))
				turn.pressed.connect(func():
					bag_page = wrapi(bag_page + step, 0, pages)
					_fill())
		for stack: Array in stacks.slice(bag_page * PER_PAGE, (bag_page + 1) * PER_PAGE):
			_cell(grid, stack[0][0], "%s\nx%d" % [stack[0][0], stack[1]], Color(stack[0][2]))
	# Mga bakanteng puwesto, para kita ang kabuuan.
	for n in range(grid.get_child_count(), mini(capacity, maxi(grid.get_child_count(), ItemData.DEFAULT_BAG)) if bag_page == 0 or open_bag == "gear" else 0):  # iwas lag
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
	if parent.get_parent() is GridContainer and parent.get_parent().get_child_count() > 40:
		return image
	# Gumagalaw kahit naka-pause ang laro, dahil PROCESS_MODE_ALWAYS ang screen.
	var tween := image.create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(image, "position:y", rect.position.y - BOB, 0.7)
	tween.tween_property(image, "position:y", rect.position.y, 0.7)
	return image


# Entry sa bag ng suot na gear, kasama ang level at refine nito.
func _stored(slot: String) -> Dictionary:
	var entry := {"slot": slot, "name": battle.equip[slot]}
	entry.merge(battle.worn.get(slot, {}))
	return entry


func _unequip(slot: String) -> void:
	if battle.bag_used("gear") >= battle.bag_capacity("gear"):  # puno na: hindi mahuhubad
		return
	battle.bag.append(_stored(slot))
	battle.equip.erase(slot)
	battle.worn.erase(slot)
	_changed()


func _wear(entry: Dictionary) -> void:
	battle.bag.erase(entry)
	if battle.equip.has(entry.slot):  # ibalik sa bag ang dating suot
		battle.bag.append(_stored(entry.slot))
	battle.equip[entry.slot] = entry.name
	battle.worn.erase(entry.slot)
	if entry.has("lv"):
		battle.worn[entry.slot] = {"lv": entry.lv, "ref": entry.get("ref", 0)}
		if entry.has("ench"):
			battle.worn[entry.slot].ench = entry.ench.duplicate()
	if entry.has("set"):
		if not battle.worn.has(entry.slot):
			battle.worn[entry.slot] = {}
		battle.worn[entry.slot]["set"] = entry["set"]
	if entry.has("dur"):  # hindi naaayos ng hubad-suot
		if not battle.worn.has(entry.slot):
			battle.worn[entry.slot] = {}
		battle.worn[entry.slot]["dur"] = entry.dur
	_changed()


func _changed() -> void:
	battle.refresh_gear()
	portrait.show_hero(battle.id, battle._look())
	_fill()
