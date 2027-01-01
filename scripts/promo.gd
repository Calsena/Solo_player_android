# FILE: promo.gd
# PURPOSE: Weekly / Monthly / Quarterly promo sa Diamond Shop: banner na may countdown at 3 bundle na may palamuti.
# DEPENDS: shop.gd (WORKING list), hud_style.gd
# VERSION: v1 | 2027-01-01 | bago
extends Control

const HudStyle := preload("res://scripts/hud_style.gd")
const AREA := Vector2(940, 416)
const CARD := Vector2(304, 344)
const TOP := 72.0  # simula ng mga card
const RESET_UTC_OFFSET := 8 * 3600  # hatinggabi sa UTC+8, gaya ng stamina

# bundle: [pangalan, icon, dating presyo, presyo, [[icon, item, pangalan sa WORKING], ...]]
const DEALS := {
	"Weekly": {"title": "Weekly Deals", "note": "New bundles every Monday - 1 purchase each per week",
		"tint": Color("7dff8a"), "dark": Color("14402a"), "cards": [
			["Adventurer Box", "bag", 1250, 800, [["card", "EXP Card x5", "EXP CARD x5"], ["coin", "Gold Card x5", "GOLD CARD x5"], ["scroll", "Revive Scroll x10", "REVIVE SCROLL x10"]]],
			["Smith's Kit", "shield", 2500, 1700, [["stone", "Guard Stone x5", "GUARD STONE"], ["shield", "Enchant Ward x2", "ENCHANT WARD"]]],
			["Traveller Pack", "scroll", 750, 500, [["scroll", "Teleport Scroll x20", "TELEPORT SCROLL x20"], ["flask", "Stamina Flask x5", "STAMINA FLASK x5"], ["scroll", "Revive Scroll x10", "REVIVE SCROLL x10"]]],
		]},
	"Monthly": {"title": "Monthly Packs", "note": "All passes last 30 days - 1 purchase each per month",
		"tint": Color("5ab0ff"), "dark": Color("14324f"), "cards": [
			["Hunter Pack", "sword", 2500, 2000, [["sword", "Auto Hunt III", "AUTO HUNT III"], ["crown", "Title Hunt I", "TITLE HUNT I"], ["bag", "Auto Loot", "AUTO LOOT"]]],
			["Boss Pack", "crown", 5800, 4500, [["crown", "Boss Pilot III", "BOSS PILOT III"], ["sword", "Alpha Pilot", "ALPHA PILOT"], ["bell", "Boss Alarm", "BOSS ALARM"]]],
			["Worker Pack", "gear", 2900, 2200, [["gear", "Job Master", "JOB MASTER"], ["card", "Job XP Boost", "JOB XP BOOST"], ["gear", "Swift Tools", "SWIFT TOOLS"]]],
		]},
	"Quarterly": {"title": "Quarterly Specials", "note": "All passes last 90 days - biggest savings",
		"tint": Color("c58bff"), "dark": Color("2f1f4f"), "cards": [
			["Grand Hunter", "sword", 13250, 10000, [["sword", "Auto Hunt V", "AUTO HUNT V"], ["crown", "Title Hunt II", "TITLE HUNT II"], ["scroll", "Offline Hunt II", "OFFLINE HUNT II"]]],
			["Boss Lord", "crown", 23750, 17000, [["crown", "Boss Pilot III", "BOSS PILOT III"], ["sword", "Alpha Pilot", "ALPHA PILOT"], ["stone", "Elemental Master", "ELEMENTAL MASTER"]]],
			["Tycoon", "coin", 11000, 8500, [["gear", "Job Master", "JOB MASTER"], ["crown", "VIP", "VIP"], ["gear", "Auto Craft", "AUTO CRAFT"]]],
		]},
}

var kind := "Weekly"
var now := 0  # oras ng server (unix)
var working: Array = []
var time := 0.0
var best_button: Button


func _ready() -> void:
	size = AREA
	mouse_filter = MOUSE_FILTER_PASS
	var cards: Array = DEALS[kind].cards
	for i in cards.size():
		var card: Array = cards[i]
		var best := i == 1
		# Hindi pa mabibili hangga't hindi gumagana ang lahat ng laman.
		var can := (card[4] as Array).all(func(item): return item[2] in working)
		var button := Button.new()
		button.text = "BUY  %s diamonds%s" % [_money(card[3]), "" if can else "\nComing soon"]
		button.position = Vector2(_left(i) + 14, TOP + 272)
		button.size = Vector2(CARD.x - 28, 62)
		button.pivot_offset = button.size / 2
		button.focus_mode = FOCUS_NONE
		button.disabled = true
		button.add_theme_font_size_override("font_size", 18)
		HudStyle.paint(button, Color("f2b01e") if best else Color("2f8a4a"))
		button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
		button.add_theme_color_override("font_disabled_color", Color("2a1f00") if best else Color.WHITE)
		add_child(button)
		if best:
			best_button = button


func _process(delta: float) -> void:
	time += delta
	if best_button:
		best_button.scale = Vector2.ONE * (1.0 + 0.02 * sin(time * 4.5))
	queue_redraw()


func _left(i: int) -> float:
	return i * (CARD.x + 14)


func _money(value: int) -> String:
	return str(value) if value < 1000 else "%d,%03d" % [value / 1000, value % 1000]


# Natitirang oras bago ang susunod na Lunes / buwan / quarter.
func _ends_in() -> String:
	var local := now + int(time) + RESET_UTC_OFFSET
	var today := local / 86400
	var end := 0
	if kind == "Weekly":
		end = (today + 7 - (today + 3) % 7) * 86400  # unix day 0 = Huwebes
	else:
		var date := Time.get_datetime_dict_from_unix_time(local)
		var year: int = date.year
		var month: int = date.month + 1 if kind == "Monthly" else (date.month - 1) / 3 * 3 + 4
		if month > 12:
			month -= 12
			year += 1
		end = Time.get_unix_time_from_datetime_dict({"year": year, "month": month, "day": 1, "hour": 0, "minute": 0, "second": 0})
	var left := maxi(end - local, 0)
	if left >= 86400:
		return "%dd %dh" % [left / 86400, left % 86400 / 3600]
	return "%dh %dm" % [left / 3600, left % 3600 / 60]


func _draw() -> void:
	var deal: Dictionary = DEALS[kind]
	var tint: Color = deal.tint
	var dark: Color = deal.dark
	# banner
	_panel(Rect2(0, 0, AREA.x, 64), dark, tint, 3, 12)
	for n in 3:
		_icon("gem", Vector2(34 + n * 30, 34 - (8 if n == 1 else 0)), 20.0 if n == 1 else 13.0)
	_text(deal.title, Vector2(128, 32), 26, Color.WHITE)
	_text(deal.note, Vector2(128, 52), 14, Color("d8e4f5"))
	_panel(Rect2(AREA.x - 162, 7, 150, 50), Color(0, 0, 0, 0.5), Color("ffd84a"), 2, 10)
	_text("ENDS IN", Vector2(AREA.x - 162, 25), 12, Color.WHITE, 150)
	_text(_ends_in(), Vector2(AREA.x - 162, 50), 22, Color("ffd84a"), 150)
	# mga card
	var cards: Array = deal.cards
	for i in cards.size():
		_card(cards[i], Vector2(_left(i), TOP), i == 1, dark, tint)
	var spots := [Vector2(112, 12), Vector2(560, 18), Vector2(748, 46), Vector2(70, 100), Vector2(230, 124),
		Vector2(390, 96), Vector2(545, 128), Vector2(708, 102), Vector2(866, 126)]
	for n in spots.size():
		_spark(spots[n], 3.0 + 5.0 * (0.5 + 0.5 * sin(time * 3.0 + n * 1.7)))


func _card(card: Array, at: Vector2, best: bool, dark: Color, tint: Color) -> void:
	var edge := Color("ffd84a") if best else tint.darkened(0.25)
	if best:
		_panel(Rect2(at, CARD).grow(4), Color(1, 0.85, 0.29, 0.22 + 0.12 * sin(time * 3.0)), Color.TRANSPARENT, 0, 20)
	_panel(Rect2(at, CARD), Color("18263d"), edge, 3 if best else 2, 16)
	_panel(Rect2(at + Vector2(4, 4), Vector2(CARD.x - 8, 88)), Color("5a4310") if best else dark, Color.TRANSPARENT, 0, 12)
	# emblem na may liwanag
	var middle := at + Vector2(CARD.x / 2, 34)
	var light := Color("ffd84a") if best else tint
	for n in 3:
		draw_circle(middle, 34.0 - n * 7.0, Color(light, 0.08 + 0.05 * n))
	_icon(card[1], middle, 22.0)
	# bilog na OFF
	var badge := at + Vector2(34, 34)
	draw_circle(badge, 25, Color("ffe9a8"))
	draw_circle(badge, 22, Color("c0392b"))
	_text("%d%%" % roundi(100.0 * (card[2] - card[3]) / card[2]), badge + Vector2(-25, -1), 15, Color.WHITE, 50)
	_text("OFF", badge + Vector2(-25, 14), 12, Color.WHITE, 50)
	_text(card[0], at + Vector2(0, 84), 20, Color.WHITE, CARD.x)
	var items: Array = card[4]
	for n in items.size():
		var row := at + Vector2(14, 96 + n * 46)
		_panel(Rect2(row, Vector2(CARD.x - 28, 40)), Color("0b1220"), Color(1, 1, 1, 0.12), 1, 10)
		_icon(items[n][0], row + Vector2(22, 20), 12.0)
		_text(items[n][1], row + Vector2(42, 26), 16, Color.WHITE)
	# dating presyo (may guhit) at natipid
	var old := _money(card[2])
	var wide := get_theme_default_font().get_string_size(old, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
	_text(old, at + Vector2(60, 258), 15, Color("a9b6cf"))
	draw_line(at + Vector2(60, 253), at + Vector2(60 + wide, 253), Color("a9b6cf"), 2)
	_text("You save %s" % _money(card[2] - card[3]), at + Vector2(70 + wide, 258), 15, Color("7dff8a"))
	if best:
		draw_set_transform(at + Vector2(CARD.x - 38, 34), PI / 4)
		draw_rect(Rect2(-55, -11, 110, 22), Color("ffd84a"))
		_text("BEST DEAL", Vector2(-55, 5), 13, Color("2a1f00"), 110)
		draw_set_transform(Vector2.ZERO)


# "wide" > 0 = naka-gitna sa lapad na iyon.
func _text(text: String, at: Vector2, font_size: int, tint: Color, wide := -1.0) -> void:
	var align := HORIZONTAL_ALIGNMENT_CENTER if wide > 0 else HORIZONTAL_ALIGNMENT_LEFT
	draw_string(get_theme_default_font(), at, text, align, wide, font_size, tint)


func _panel(rect: Rect2, fill: Color, edge: Color, width: int, radius: int) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.set_corner_radius_all(radius)
	draw_style_box(style, rect)


func _shape(at: Vector2, r: float, points: Array, tint: Color) -> void:
	var out := PackedVector2Array()
	for point: Vector2 in points:
		out.append(at + point * r)
	draw_colored_polygon(out, tint)


func _spark(at: Vector2, r: float) -> void:
	_shape(at, r, [Vector2(0, -1), Vector2(0.22, -0.22), Vector2(1, 0), Vector2(0.22, 0.22),
		Vector2(0, 1), Vector2(-0.22, 0.22), Vector2(-1, 0), Vector2(-0.22, -0.22)], Color("fff6c2"))


func _icon(icon: String, at: Vector2, r: float) -> void:
	match icon:
		"gem":
			_shape(at, r, [Vector2(-0.6, -0.8), Vector2(0.6, -0.8), Vector2(1, -0.25), Vector2(0, 1), Vector2(-1, -0.25)], Color("8fe0ff"))
			_shape(at, r, [Vector2(-0.4, -0.25), Vector2(0, -0.8), Vector2(0.4, -0.25), Vector2(0, 1)], Color("d6f4ff"))
		"coin":
			draw_circle(at, r, Color("ffd84a"))
			draw_circle(at, r * 0.6, Color("c99200"))
			draw_circle(at, r * 0.4, Color("ffd84a"))
		"card":
			draw_rect(Rect2(at - Vector2(r, r * 0.75), Vector2(r * 2, r * 1.5)), Color("5ab0ff"))
			_spark(at, r * 0.65)
		"scroll":
			draw_rect(Rect2(at - Vector2(r * 0.65, r), Vector2(r * 1.3, r * 2)), Color("f0ddb0"))
			for n in 3:
				draw_line(at + Vector2(-r * 0.4, -r * 0.5 + n * r * 0.5), at + Vector2(r * 0.4, -r * 0.5 + n * r * 0.5), Color("7a5a20"), 2)
		"stone":
			_shape(at, r, [Vector2(0, -1), Vector2(0.85, -0.35), Vector2(0.55, 1), Vector2(-0.55, 1), Vector2(-0.85, -0.35)], Color("7dff8a"))
		"shield":
			_shape(at, r, [Vector2(0, -1), Vector2(0.85, -0.65), Vector2(0.7, 0.45), Vector2(0, 1), Vector2(-0.7, 0.45), Vector2(-0.85, -0.65)], Color("c58bff"))
			draw_line(at + Vector2(0, -r * 0.55), at + Vector2(0, r * 0.55), Color.WHITE, 2)
			draw_line(at + Vector2(-r * 0.45, -r * 0.1), at + Vector2(r * 0.45, -r * 0.1), Color.WHITE, 2)
		"flask":
			draw_rect(Rect2(at + Vector2(-r * 0.25, -r), Vector2(r * 0.5, r)), Color("cfe6ff"))
			draw_circle(at + Vector2(0, r * 0.3), r * 0.7, Color("ff7a59"))
		"sword":
			draw_line(at + Vector2(-r * 0.4, r * 0.4), at + Vector2(r, -r), Color("e8eefc"), r * 0.3)
			draw_line(at + Vector2(-r * 0.8, -r * 0.05), at + Vector2(r * 0.05, r * 0.8), Color("ffd84a"), r * 0.22)
			draw_line(at + Vector2(-r * 0.4, r * 0.4), at + Vector2(-r, r), Color("b0813c"), r * 0.25)
		"crown":
			_shape(at, r, [Vector2(-1, -0.6), Vector2(-0.45, 0), Vector2(0, -0.9), Vector2(0.45, 0), Vector2(1, -0.6), Vector2(0.75, 0.6), Vector2(-0.75, 0.6)], Color("ffd84a"))
			draw_rect(Rect2(at + Vector2(-r * 0.75, r * 0.7), Vector2(r * 1.5, r * 0.22)), Color("ffd84a"))
		"bell":
			_shape(at, r, [Vector2(-0.35, -0.9), Vector2(0.35, -0.9), Vector2(0.65, -0.3), Vector2(0.65, 0.3), Vector2(0.95, 0.65), Vector2(-0.95, 0.65), Vector2(-0.65, 0.3), Vector2(-0.65, -0.3)], Color("ffd84a"))
			draw_circle(at + Vector2(0, r * 0.85), r * 0.2, Color("ffd84a"))
		"gear":
			for n in 8:
				draw_circle(at + Vector2.from_angle(n * TAU / 8) * r * 0.78, r * 0.22, Color("ffb35c"))
			draw_circle(at, r * 0.72, Color("ffb35c"))
			draw_circle(at, r * 0.3, Color("101a2b"))
		"bag":
			draw_circle(at + Vector2(0, r * 0.25), r * 0.75, Color("d9a05a"))
			_shape(at, r, [Vector2(-0.6, -1), Vector2(0.6, -1), Vector2(0.3, -0.4), Vector2(-0.3, -0.4)], Color("d9a05a"))
			draw_line(at + Vector2(-r * 0.4, -r * 0.4), at + Vector2(r * 0.4, -r * 0.4), Color("6b4018"), 2)
