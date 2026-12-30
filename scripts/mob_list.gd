# FILE: mob_list.gd
# PURPOSE: View List sa loob ng View Radius: NPC, building, boss, mob, at iba pa, may layo ng pinakamalapit.
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v2 | 2026-12-30 | general na View List, nasa ilalim ng minimap
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const ROW := 24.0
const WIDTH := 270.0
const MAX_ROWS := 10
const GROUPS := ["NPC", "BUILDINGS", "BOSSES", "MOBS", "OTHERS"]  # ayos sa listahan

var battle: Node
var rows := []  # {title, sprite, tint, count, gap, group}
var wait := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap sa mapa
	set_anchors_preset(PRESET_TOP_RIGHT)
	offset_right = -24
	offset_left = offset_right - WIDTH
	offset_top = 208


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
	var shown := mini(lines.size(), MAX_ROWS)
	draw_rect(Rect2(0, 0, WIDTH, 26 + shown * ROW), Color(0, 0, 0, 0.45))
	draw_string(font, Vector2(8, 19), "View List (%d m)" % battle.view_radius, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("d9c08a"))
	for i in shown:
		var top := 26 + i * ROW
		if lines[i] is String:
			draw_string(font, Vector2(8, top + 17), lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("9fb0c8"))
			continue
		var row: Dictionary = lines[i]
		var tint: Color = row.tint if row.group == "BOSSES" else Color.WHITE
		if row.sprite:
			draw_texture_rect(row.sprite, Rect2(8, top + 1, 20, 20), false, row.tint)
		else:
			draw_circle(Vector2(18, top + 11), 7, row.tint)
		var text: String = row.title if row.group == "BUILDINGS" else "%s x%d" % [row.title, row.count]
		draw_string(font, Vector2(34, top + 17), text, HORIZONTAL_ALIGNMENT_LEFT, 180, 14, tint)
		draw_string(font, Vector2(WIDTH - 58, top + 17), "%d m" % row.gap, HORIZONTAL_ALIGNMENT_RIGHT, 50, 14, tint)
