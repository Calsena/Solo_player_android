# FILE: mob_list.gd
# PURPOSE: Listahan ng mga uri ng mob sa loob ng SIGHT metro: ilan at gaano kalapit ang pinakamalapit.
# DEPENDS: battle.gd, hud_style.gd
# VERSION: v1 | 2026-12-30
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const ROW := 24.0
const WIDTH := 270.0
const MAX_ROWS := 10

var battle: Node
var rows := []  # {title, sprite, tint, count, gap, boss}
var wait := 0.0


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE  # hindi hinaharang ang tap sa mapa
	position = Vector2(12, 156)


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
		if gap > battle.SIGHT:
			continue
		_add(found, mob.get_meta("title"), mob.get_meta("sprite"), mob.get_meta("tint"), gap, false)
	for boss in battle.bosses.list:  # kasama ang boss na hindi pa lumalabas ang katawan
		var gap: float = boss.pos.distance_to(battle.hero.position)
		if gap <= battle.SIGHT and battle.bosses.alive(boss):
			_add(found, battle.bosses.title_of(boss.tier), null, battle.bosses.TIERS[boss.tier].color, gap, true)
	rows = found.values()
	rows.sort_custom(func(a, b): return a.gap < b.gap if a.boss == b.boss else a.boss)
	queue_redraw()


func _add(found: Dictionary, title: String, sprite: Variant, tint: Color, gap: float, boss: bool) -> void:
	var row: Dictionary = found.get_or_add(title, {"title": title, "sprite": sprite, "tint": tint, "count": 0, "gap": gap, "boss": boss})
	row.count += 1
	row.gap = minf(row.gap, gap)


func _draw() -> void:
	var font := HudStyle.theme().default_font
	var shown := mini(rows.size(), MAX_ROWS)
	draw_rect(Rect2(0, 0, WIDTH, 26 + shown * ROW), Color(0, 0, 0, 0.45))
	draw_string(font, Vector2(8, 19), "Mobs sa %d m" % battle.SIGHT, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("d9c08a"))
	for i in shown:
		var row: Dictionary = rows[i]
		var top := 26 + i * ROW
		var tint: Color = row.tint if row.boss else Color.WHITE
		if row.sprite:
			draw_texture_rect(row.sprite, Rect2(8, top + 1, 20, 20), false, row.tint)
		else:
			draw_circle(Vector2(18, top + 11), 7, row.tint)
		draw_string(font, Vector2(34, top + 17), "%s x%d" % [row.title, row.count], HORIZONTAL_ALIGNMENT_LEFT, 180, 14, tint)
		draw_string(font, Vector2(WIDTH - 58, top + 17), "%d m" % row.gap, HORIZONTAL_ALIGNMENT_RIGHT, 50, 14, tint)
