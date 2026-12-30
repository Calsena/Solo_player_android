# FILE: offline_gain.gd
# PURPOSE: Kuwenta ng napatay ng Auto Battle habang sarado o naka-minimize ang app.
# DEPENDS: battle.gd, hero_data.gd, mobs/mob.gd, loot.gd
# VERSION: v5 | 2026-12-30 | stats sa kaliwa, loot sa kanan
extends RefCounted

const HudStyle := preload("res://scripts/hud_style.gd")
const Loot := preload("res://scripts/loot.gd")
const Mob := preload("res://scripts/mobs/mob.gd")
const MobData := preload("res://scripts/mob_data.gd")
const StatData := preload("res://scripts/stat_data.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const WorldData := preload("res://scripts/world_data.gd")

# Kapareho ng kulay ng tactical map.
const INK := Color("101a2b")
const PANEL := Color("18263d")
const GOLD := Color("d9c08a")
const MUTED := Color("9fb0c8")

# Pang-balance: dito baguhin.
const RATE := 0.5  # bahagi ng bilis kumpara sa naglalaro
const MAX_SECONDS := 8 * 3600  # hanggang 8 oras lang ang binibilang
const MIN_SECONDS := 60  # mas maikli dito ay walang reward
const WALK_SECONDS := 2.0  # paghanap at paglapit sa susunod na mob


# Ilang mob, XP, at Gold sa loob ng "away" na segundo. Zero kung hindi kayang talunin ang mob.
static func result(away: int, mob: Dictionary, hero_atk: float, hero_hp: float, interval: float) -> Dictionary:
	var none := {"kills": 0, "xp": 0, "gold": 0}
	if away < MIN_SECONDS:
		return none
	var fight := ceilf(mob.hp / hero_atk) * interval
	if mob.atk * fight / mob.get("cooldown", 1.5) >= hero_hp:  # dami ng tama habang nilalabanan
		return none
	var kills := int(mini(away, MAX_SECONDS) / (fight + WALK_SECONDS) * RATE)
	return {"kills": kills, "xp": kills * int(mob.exp), "gold": kills * int(mob.get("gold", 0))}


# Stats, pangalan, at icon ng mob sa kinalalagyan ng hero.
static func _mob_here(battle: Node) -> Dictionary:
	var power: float = WorldData.place(battle.world, battle.continent).power
	var info: Dictionary
	var level: int = battle.level
	if battle.world != 0:
		var allowed: Array = MobData.SCRIPTS.filter(func(script): return Mob.can_spawn(script.DATA, battle.world, 0, level))
		info = Mob.other_world(allowed[0].DATA)
	else:
		var zone: int = battle._zone_of(battle.hero.position)
		info = MobRoster.area(battle.continent, zone / 3)[zone % 3]
		level = WorldData.area_levels(battle.continent, zone / 3)[zone % 3]
	var mob := Mob.stats(info, level, power)
	mob.merge({"level": level, "magic": Mob.is_magic(info), "cooldown": info.cooldown, "name": info.name, "sprite": info.sprite, "tint": info.get("tint", Color.WHITE), "boss": info.get("boss", false)})
	return mob


# "walked" = segundong naglakad habang wala; hindi binibilang na pakikipaglaban.
static func apply(battle: Node, walked := 0) -> void:
	var now := int(Time.get_unix_time_from_system())
	var away: int = now - int(battle.save.get_value(battle.id, "seen", now)) - walked
	if not battle.auto or away < MIN_SECONDS:
		return
	var mob := _mob_here(battle)
	# Kasama ang depensa at pen, gaya sa totoong laban.
	var magic: bool = battle.STYLES[battle.id].stat == "INT"
	var hit := StatData.damage(battle.hero.atk, mob.mdef if magic else mob.pdef, battle.derived.mpen if magic else battle.derived.ppen)
	hit *= 1.0 + (battle.derived.mcrit if magic else battle.derived.pcrit) * (StatData.CRIT_POWER - 1.0)  # average na crit
	var foe: Dictionary = mob.duplicate()
	foe.atk = StatData.damage(mob.atk, battle.derived.mdef if mob.magic else battle.derived.pdef)
	var gain := result(away, foe, hit, battle.hero.max_hp, battle.derived.interval)
	var before: int = battle.level
	if mob.level - before >= battle.MISS_GAP:  # hindi matatamaan, kaya walang napatay
		gain = {"kills": 0, "xp": 0, "gold": 0}
	if before >= WorldData.MAX_LEVEL:
		gain.xp = 0  # Gold na lang sa max level
	battle.gold += gain.gold
	gain.xp = 0
	for n in gain.kills:  # isa-isa, dahil nagbabago ang porsiyento ng XP kada level up
		gain.xp += battle._gain_xp(mob.exp, mob.level)
	# Laman ng chest ng bawat napatay; ang hindi kasya sa bag ay hindi nakukuha.
	var rolled := {}
	for n in gain.kills:
		for i in Loot.roll(mob.boss):
			var item: String = Loot.ITEMS[i][0]
			rolled[item] = rolled.get(item, 0) + 1
	gain.items = {}
	gain.lost = 0
	for item in rolled:
		var added: int = battle.add_item(item, rolled[item])
		if added > 0:
			gain.items[item] = added
		gain.lost += rolled[item] - added
	battle._store()  # bagong "seen", para hindi maulit ang reward
	battle._refresh()
	_show(battle, away, gain, before, mob)


static func _show(battle: Node, away: int, gain: Dictionary, before: int, mob: Dictionary) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 20  # nasa ibabaw ng map at iba pang screen
	layer.process_mode = Node.PROCESS_MODE_ALWAYS
	battle.add_child(layer)
	var shade := ColorRect.new()
	shade.color = Color(0.03, 0.05, 0.1, 0.75)
	shade.theme = HudStyle.theme()
	layer.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	shade.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var card := PanelContainer.new()
	card.custom_minimum_size.x = 560
	var style := _box(PANEL, GOLD, 3, 24)
	style.set_content_margin_all(28)
	style.shadow_color = Color(0, 0, 0, 0.5)
	style.shadow_size = 18
	card.add_theme_stylebox_override("panel", style)
	center.add_child(card)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	card.add_child(column)

	_label(column, "AUTO BATTLE REWARDS", 36, GOLD)
	var time := "%dm" % (away % 3600 / 60)
	if away >= 3600:
		time = "%dh %s" % [away / 3600, time]
	if away > MAX_SECONDS:
		time += "  (max %dh counted)" % (MAX_SECONDS / 3600)
	_label(column, "You were away for " + time, 22, MUTED)
	var line := HSeparator.new()
	var rule := StyleBoxLine.new()
	rule.color = Color(GOLD, 0.35)
	rule.thickness = 2
	line.add_theme_stylebox_override("separator", rule)
	column.add_child(line)

	# Dalawang hati: stats sa kaliwa, loot sa kanan.
	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 28)
	column.add_child(body)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 504
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 14)
	body.add_child(left)

	# Icon at pangalan ng mob na na-farm.
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	left.add_child(row)
	var icon := TextureRect.new()
	icon.texture = mob.sprite
	icon.modulate = mob.tint
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(56, 56)
	row.add_child(icon)
	_label(row, ("Farmed %s" if gain.kills > 0 else "%s is too strong") % mob.name, 26, Color.WHITE)

	var counts: Array = []  # [label, huling halaga, unahan]
	if gain.kills > 0:
		var tiles := HBoxContainer.new()
		tiles.add_theme_constant_override("separation", 14)
		left.add_child(tiles)
		counts.append([_tile(tiles, "MOBS DEFEATED", Color("ff8a7a")), gain.kills, ""])
		counts.append([_tile(tiles, "XP GAINED", Color("8fe0ff")), gain.xp, "+"])
		counts.append([_tile(tiles, "GOLD", Color("ffd84a")), gain.gold, "+"])
		var leveled: bool = battle.level > before
		var text := "LEVEL UP!  %d > %d" % [before, battle.level] if leveled else "Level %d" % battle.level
		_label(left, text, 30 if leveled else 24, Color("7dff8a") if leveled else Color.WHITE)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size.y = 16
		bar.add_theme_stylebox_override("background", _box(INK, INK, 0, 8))
		bar.add_theme_stylebox_override("fill", _box(Color("e0b341"), INK, 0, 8))
		var maxed: bool = battle.level >= WorldData.MAX_LEVEL
		bar.max_value = 1 if maxed else battle._need_xp()
		bar.value = 1 if maxed else battle.xp
		left.add_child(bar)
	else:
		_label(left, "Move to an easier zone to earn rewards.", 22, MUTED)

	if gain.kills > 0 and (gain.items or gain.lost):
		var right := VBoxContainer.new()
		right.custom_minimum_size.x = 400
		right.add_theme_constant_override("separation", 10)
		body.add_child(right)
		_loot_list(right, gain.items, gain.lost)

	var ok := Button.new()
	ok.text = "COLLECT" if gain.kills > 0 else "OK"
	ok.custom_minimum_size.y = 76
	ok.focus_mode = Control.FOCUS_NONE
	ok.add_theme_font_size_override("font_size", 30)
	HudStyle.paint(ok, battle.AUTO_ON)
	ok.pressed.connect(layer.queue_free)
	column.add_child(ok)

	# Fade in, at umaakyat ang mga bilang.
	shade.modulate.a = 0.0
	var tween := shade.create_tween()
	tween.tween_property(shade, "modulate:a", 1.0, 0.25)
	for count in counts:
		tween.parallel().tween_method(func(value: float): count[0].text = count[2] + _commas(roundi(value)), 0.0, float(count[1]), 0.8)


# Mga nakuha sa chest; naka-scroll para kahit marami ay hindi lumalaki ang card.
static func _loot_list(parent: Control, items: Dictionary, lost: int) -> void:
	_label(parent, "LOOT", 20, GOLD)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 80 if lost else 120  # kasya pa rin kapag may babala
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL  # kasing-taas ng kaliwang hati
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	parent.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	scroll.add_child(list)
	for entry in Loot.ITEMS:  # pareho palagi ang pagkakasunod
		if not items.has(entry[0]):
			continue
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_PASS  # para ma-swipe
		var style := _box(INK, Color(GOLD, 0.25), 1, 10)
		style.set_content_margin_all(6)
		style.content_margin_left = 14
		style.content_margin_right = 18
		panel.add_theme_stylebox_override("panel", style)
		list.add_child(panel)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		panel.add_child(row)
		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(22, 22)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_PASS
		swatch.add_theme_stylebox_override("panel", _box(Color(entry[2]), INK, 0, 6))
		row.add_child(swatch)
		var path: String = Loot.ITEM_DIR + String(entry[0]).to_snake_case() + ".png"
		if ResourceLoader.exists(path):  # image ng item kapalit ng kulay
			var image := TextureRect.new()
			image.texture = load(path)
			image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			image.custom_minimum_size = Vector2(28, 28)
			image.mouse_filter = Control.MOUSE_FILTER_PASS
			row.add_child(image)
			row.move_child(image, 0)
			swatch.free()
		var title := _label(row, entry[0], 20, Color.WHITE)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_label(row, "x" + _commas(items[entry[0]]), 22, Color("8fe0ff"))
	if lost:
		_label(parent, "Bag full: %s item(s) not collected" % _commas(lost), 18, Color("ff6b5e"))


static func _box(fill: Color, edge: Color, border: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(border)
	style.set_corner_radius_all(radius)
	return style


static func _label(parent: Control, text: String, font_size: int, tint: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", tint)
	parent.add_child(label)
	return label


# Kahon ng isang bilang: malaking numero sa itaas, pangalan sa ibaba. Ibinabalik ang numero.
static func _tile(parent: Control, caption: String, tint: Color) -> Label:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := _box(INK, Color(tint, 0.5), 2, 16)
	style.set_content_margin_all(12)
	panel.add_theme_stylebox_override("panel", style)
	parent.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 0)
	panel.add_child(column)
	var number := _label(column, "0", 44, tint)
	_label(column, caption, 18, MUTED)
	return number


# 12345 -> "12,345"
static func _commas(value: int) -> String:
	var text := str(value)
	for i in range(text.length() - 3, 0, -3):
		text = text.insert(i, ",")
	return text
