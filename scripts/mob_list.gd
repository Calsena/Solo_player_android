# FILE: mob_list.gd
# PURPOSE: View List sa loob ng View Radius: NPC, building, boss, mob, at iba pa, may layo ng pinakamalapit.
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v4 | 2026-12-30 | mas maliit, may panel at scroll
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const ROW := 20.0
const WIDTH := 220.0
const HEAD := 26.0  # taas ng pamagat
const MAX_ROWS := 7  # lampas dito, i-scroll
const GROUPS := ["NPC", "BUILDINGS", "BOSSES", "MOBS", "OTHERS"]  # ayos sa listahan

var battle: Node
var rows := []  # {title, sprite, tint, count, gap, group}
var wait := 0.0
var scroll := 0.0  # pixel na naitaas ng listahan
var content := 0.0  # taas ng buong listahan


func _ready() -> void:
	clip_contents = true  # putol ang lampas sa panel
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_right = -224  # kapantay ng Settings, hindi sumasagi sa minimap
	offset_left = offset_right - WIDTH
	offset_top = 100
	offset_bottom = offset_top + HEAD


# Hilahin ang daliri (o mouse wheel sa PC) para mag-scroll.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		_scroll_by(-event.relative.y)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_by(-ROW if event.button_index == MOUSE_BUTTON_WHEEL_UP else ROW)
	accept_event()


func _scroll_by(amount: float) -> void:
	scroll = clampf(scroll + amount, 0.0, maxf(content - MAX_ROWS * ROW, 0.0))
	queue_redraw()


func _process(delta: float) -> void:
	wait -= delta
	if wait > 0:
		return
	wait = 0.5
	var found := {}
	for mob in battle.mobs:
		if mob.has_meta("tier") or mob.hp <= 0:
			continue
		var gap: float = mob.position.distance_to(battle.hero.position)
		if gap > battle.view_radius:
			continue
		_add(found, mob.get_meta("title"), mob.get_meta("sprite"), mob.get_meta("tint"), gap, "MOBS")
	for boss in battle.bosses.list:  # kasama ang boss na hindi pa lumalabas ang katawan
		var gap: float = boss.pos.distance_to(battle.hero.position)
		if gap <= battle.view_radius and battle.bosses.alive(boss):
			_add(found, battle.bosses.title_of(boss.tier), null, battle.bosses.TIERS[boss.tier].color, gap, "BOSSES")
	_add_places(found)
	rows = found.values()
	rows.sort_custom(func(a, b): return a.gap < b.gap if a.group == b.group else GROUPS.find(a.group) < GROUPS.find(b.group))
	queue_redraw()


# Kastilyo, graveyard, at mga loot na nakahulog. Wala pang NPC sa laro.
func _add_places(found: Dictionary) -> void:
	var here := Vector2(battle.hero.position.x, battle.hero.position.z)
	if battle.castle.has_area():
		var gap := here.distance_to(here.clamp(battle.castle.position, battle.castle.end))
		if gap <= battle.view_radius:
			_add(found, "Castle", null, Color("b9b4ab"), gap, "BUILDINGS")
	if battle.grave != Vector3.INF:
		var gap: float = battle.hero.position.distance_to(battle.grave)
		if gap <= battle.view_radius:
			_add(found, "Graveyard", null, Color("9fb0c8"), gap, "BUILDINGS")
	for node in battle.get_children():
		if node.get_script() == battle.Loot:
			var gap: float = node.position.distance_to(battle.hero.position)
			if gap <= battle.view_radius:
				_add(found, "Loot drop", null, Color("ffd84a"), gap, "OTHERS")


func _add(found: Dictionary, title: String, sprite: Variant, tint: Color, gap: float, group: String) -> void:
	var row: Dictionary = found.get_or_add(title, {"title": title, "sprite": sprite, "tint": tint, "count": 0, "gap": gap, "group": group})
	row.count += 1
	row.gap = minf(row.gap, gap)


func _draw() -> void:
	var font := HudStyle.theme().default_font
	var lines := []  # pamagat ng grupo (String) o row
	var group := ""
	for row in rows:
		if row.group != group:
			group = row.group
			lines.append(group)
		lines.append(row)
	content = lines.size() * ROW
	var view := minf(content, MAX_ROWS * ROW)
	var height := HEAD + view + 6
	size.y = height
	scroll = clampf(scroll, 0.0, content - view)
	var more := content > view
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	panel.set_corner_radius_all(12)
	draw_style_box(panel, Rect2(0, 0, WIDTH, height))
	for i in lines.size():
		var top := HEAD + 2 + i * ROW - scroll
		if top + ROW < HEAD or top > HEAD + view:
			continue
		if lines[i] is String:
			draw_string(font, Vector2(8, top + 14), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color("8fe0ff"))
			draw_line(Vector2(70, top + 10), Vector2(WIDTH - 12, top + 10), Color(1, 1, 1, 0.15), 1)
			continue
		var row: Dictionary = lines[i]
		var tint: Color = row.tint if row.group == "BOSSES" else Color.WHITE
		draw_rect(Rect2(5, top + 1, WIDTH - 15, ROW - 2), Color(1, 1, 1, 0.07))
		if row.sprite:
			draw_texture_rect(row.sprite, Rect2(9, top + 2, 16, 16), false, row.tint)
		else:
			draw_circle(Vector2(17, top + 10), 5, row.tint)
		var text: String = row.title if row.group == "BUILDINGS" else "%s x%d" % [row.title, row.count]
		draw_string(font, Vector2(30, top + 15), text, HORIZONTAL_ALIGNMENT_LEFT, 134, 12, tint)
		draw_string(font, Vector2(WIDTH - 62, top + 15), "%d m" % row.gap, HORIZONTAL_ALIGNMENT_RIGHT, 48, 12, Color("d9c08a"))
	if more:  # scroll bar
		var thumb := view * view / content
		draw_rect(Rect2(WIDTH - 7, HEAD + 2 + scroll / content * view, 3, thumb), Color("d9c08a"))
	# Pamagat sa ibabaw para matakpan ang umakyat na row.
	var head := StyleBoxFlat.new()
	head.bg_color = Color(0.1, 0.12, 0.18, 1.0)
	head.corner_radius_top_left = 12
	head.corner_radius_top_right = 12
	draw_style_box(head, Rect2(0, 0, WIDTH, HEAD))
	draw_string(font, Vector2(0, 18), "View List (%d m)" % battle.view_radius, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 13, Color("d9c08a"))
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = Color("d9c08a")
	border.set_border_width_all(2)
	border.set_corner_radius_all(12)
	draw_style_box(border, Rect2(0, 0, WIDTH, height))
