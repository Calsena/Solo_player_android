# FILE: mob_list.gd
# PURPOSE: View List sa loob ng View Radius: NPC, building, boss, mob, at iba pa, may layo ng pinakamalapit.
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v6 | 2026-12-30 | mas malaki, may scroll bar at slide hide
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const ROW := 24.0
const WIDTH := 244.0
const HEAD := 30.0  # taas ng pamagat
const BAR := 22.0  # lapad ng slider sa kanan (abot ng daliri)
const MAX_ROWS := 7  # lampas dito, i-scroll
const GROUPS := ["NPC", "BUILDINGS", "BOSSES", "MOBS", "OTHERS"]  # ayos sa listahan

var battle: Node
var rows := []  # {title, sprite, tint, count, gap, group}
var wait := 0.0
var scroll := 0.0  # pixel na naitaas ng listahan
var content := 0.0  # taas ng buong listahan
var sliding := false  # hawak ang slider
var height := HEAD  # taas ng panel ngayon
var drop := 0.0  # ibinaba dahil sa slide hide
var lines := []  # nakaguhit: pamagat ng grupo (String) o row
var pressed_at := Vector2.INF  # INF = hindi tap (nag-scroll)


func _ready() -> void:
	clip_contents = true  # putol ang lampas sa panel
	set_anchors_preset(PRESET_BOTTOM_LEFT)
	offset_left = 218  # lampas sa abot ng joystick
	offset_right = offset_left + WIDTH
	offset_bottom = -16
	offset_top = offset_bottom - HEAD


# Hilahin ang daliri (o mouse wheel sa PC) para mag-scroll; pindutin ang mob o boss para targetin.
func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		sliding = event.pressed and event.position.x >= WIDTH - BAR and event.position.y >= HEAD
		if event.pressed:
			pressed_at = Vector2.INF if sliding else event.position
		elif pressed_at.distance_to(event.position) < 10.0 and event.position.y >= HEAD:
			_pick(int((event.position.y - HEAD - 2 + scroll) / ROW))
		if sliding:
			_slide_to(event.position.y)
	elif event is InputEventScreenDrag:
		if pressed_at.distance_to(event.position) >= 10.0:
			pressed_at = Vector2.INF
		if sliding:
			_slide_to(event.position.y)
		else:
			_scroll_by(-event.relative.y)
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_scroll_by(-ROW if event.button_index == MOUSE_BUTTON_WHEEL_UP else ROW)
	accept_event()


# Mob: pinakamalapit na may ganoong pangalan. Boss na wala pang katawan: lalakad muna papunta.
func _pick(n: int) -> void:
	if n < 0 or n >= lines.size() or lines[n] is String:
		return
	var row: Dictionary = lines[n]
	var found: Node3D
	if row.group == "MOBS":
		for mob in battle.mobs:
			if not mob.has_meta("tier") and mob.hp > 0 and mob.get_meta("title") == row.title:
				if not found or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(found.position):
					found = mob
	elif row.group == "BOSSES":
		for boss in battle.bosses.list:
			if battle.bosses.alive(boss) and battle.bosses.title_of(boss.tier) == row.title:
				if is_instance_valid(boss.unit):
					found = boss.unit
				else:
					battle._walk_to(boss.pos)
	if found:
		battle.gate_goal = false
		battle.pan = Vector3.ZERO
		battle.hunt.pick(found)


func _scroll_by(amount: float) -> void:
	scroll = clampf(scroll + amount, 0.0, maxf(content - MAX_ROWS * ROW, 0.0))
	queue_redraw()


# Nakadikit sa ibaba; bumababa palabas ng screen kapag itinago.
func place() -> void:
	offset_bottom = -16.0 + drop
	offset_top = offset_bottom - height


# Haba ng hawakan ng slider ayon sa dami ng laman.
func _thumb() -> float:
	var view := minf(content, MAX_ROWS * ROW)
	return clampf(view * view / maxf(content, 1.0), minf(28.0, view), view)


# Ang gitna ng hawakan ay sumusunod sa daliri.
func _slide_to(y: float) -> void:
	var view := minf(content, MAX_ROWS * ROW)
	var room := view - _thumb()
	if room <= 0:
		return
	scroll = clampf((y - HEAD - 2 - _thumb() / 2) / room, 0.0, 1.0) * (content - view)
	queue_redraw()


func _process(delta: float) -> void:
	visible = battle.controls.visible  # nakatago habang may ritwal (para sa subtitle)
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
	for boss in [] if battle.indoors else battle.bosses.list:  # kasama ang boss na hindi pa lumalabas ang katawan
		var gap: float = boss.pos.distance_to(battle.hero.position)
		if gap <= battle.view_radius and battle.bosses.alive(boss):
			_add(found, battle.bosses.title_of(boss.tier), null, battle.bosses.TIERS[boss.tier].color, gap, "BOSSES")
	_add_places(found)
	rows = found.values()
	rows.sort_custom(func(a, b): return a.gap < b.gap if a.group == b.group else GROUPS.find(a.group) < GROUPS.find(b.group))
	queue_redraw()


# Vendor sa loob ng castle, kastilyo, graveyard, at mga loot na nakahulog.
func _add_places(found: Dictionary) -> void:
	var here := Vector2(battle.hero.position.x, battle.hero.position.z)
	if battle.indoors:
		for vendor: Dictionary in battle.hall.VENDORS:
			_add(found, vendor.name, null, Color(vendor.color), battle.hero.position.distance_to(vendor.at), "NPC")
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
	lines = []
	var group := ""
	for row in rows:
		if row.group != group:
			group = row.group
			lines.append(group)
		lines.append(row)
	content = lines.size() * ROW
	var view := minf(content, MAX_ROWS * ROW)
	height = HEAD + view + 6
	place()
	scroll = clampf(scroll, 0.0, content - view)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.08, 0.12, 0.6)
	panel.set_corner_radius_all(12)
	draw_style_box(panel, Rect2(0, 0, WIDTH, height))
	for i in lines.size():
		var top := HEAD + 2 + i * ROW - scroll
		if top + ROW < HEAD or top > HEAD + view:
			continue
		if lines[i] is String:
			draw_string(font, Vector2(8, top + 16), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("8fe0ff"))
			draw_line(Vector2(80, top + 12), Vector2(WIDTH - BAR - 6, top + 12), Color(1, 1, 1, 0.15), 1)
			continue
		var row: Dictionary = lines[i]
		var tint: Color = row.tint if row.group == "BOSSES" else Color.WHITE
		draw_rect(Rect2(5, top + 1, WIDTH - BAR - 7, ROW - 2), Color(1, 1, 1, 0.07))
		if row.sprite:
			draw_texture_rect(row.sprite, Rect2(9, top + 3, 18, 18), false, row.tint)
		else:
			draw_circle(Vector2(18, top + 12), 6, row.tint)
		var text: String = row.title if row.group == "BUILDINGS" else "%s x%d" % [row.title, row.count]
		draw_string(font, Vector2(32, top + 17), text, HORIZONTAL_ALIGNMENT_LEFT, 136, 14, tint)
		draw_string(font, Vector2(WIDTH - BAR - 54, top + 17), "%d m" % row.gap, HORIZONTAL_ALIGNMENT_RIGHT, 48, 13, Color("d9c08a"))
	# Slider: riles at hawakan; puno ang hawakan kapag kasya ang lahat.
	var track := Rect2(WIDTH - 16, HEAD + 2, 10, view)
	draw_rect(track, Color(1, 1, 1, 0.12))
	var at := scroll / (content - view) * (view - _thumb()) if content > view else 0.0
	var grip := StyleBoxFlat.new()
	grip.bg_color = Color("d9c08a")
	grip.set_corner_radius_all(6)
	draw_style_box(grip, Rect2(WIDTH - 18, HEAD + 2 + at, 14, _thumb()))
	# Pamagat sa ibabaw para matakpan ang umakyat na row.
	var head := StyleBoxFlat.new()
	head.bg_color = Color(0.1, 0.12, 0.18, 1.0)
	head.corner_radius_top_left = 12
	head.corner_radius_top_right = 12
	draw_style_box(head, Rect2(0, 0, WIDTH, HEAD))
	draw_string(font, Vector2(0, 21), "View List (%d m)" % battle.view_radius, HORIZONTAL_ALIGNMENT_CENTER, WIDTH, 16, Color("d9c08a"))
	var border := StyleBoxFlat.new()
	border.draw_center = false
	border.border_color = Color("d9c08a")
	border.set_border_width_all(2)
	border.set_corner_radius_all(12)
	draw_style_box(border, Rect2(0, 0, WIDTH, height))
