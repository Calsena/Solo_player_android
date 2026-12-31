# FILE: hud_style.gd
# PURPOSE: 3D na itsura at icon ng mga button sa battle HUD.
# DEPENDS: assets/ui/icons/*.svg
# VERSION: v3 | 2026-12-30 | iisang itsura ng lahat ng button

const DEPTH := 8  # kapal ng button
const FONT_PATH := "res://assets/fonts/fredoka.ttf"

static var shared: Theme


# Font ng battle HUD.
static func theme() -> Theme:
	if not shared:
		var font := FontVariation.new()
		font.base_font = load(FONT_PATH)
		font.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): 600}
		shared = Theme.new()
		shared.default_font = font
	return shared


# Naka-cache: kapag walang may hawak, nabubura ang texture at puti ang lumalabas.
static var cache := {}


static func icon(id: String) -> Texture2D:
	if not cache.has(id):
		cache[id] = load("res://assets/ui/icons/%s.svg" % id)
	return cache[id]


# PNG na dino-draw (skill, status, potion): naka-cache rin para hindi maging puting kahon.
static func art(path: String) -> Texture2D:
	if not cache.has(path):
		cache[path] = load(path)
	return cache[path]


static func button(target: Button, id: String, color: Color) -> void:
	target.theme = theme()
	target.icon = icon(id)
	target.expand_icon = true
	target.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	target.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	target.add_theme_font_size_override("font_size", 20)
	target.focus_mode = Control.FOCUS_NONE
	paint(target, color)


static func paint(target: Button, color: Color, border := Color.TRANSPARENT) -> void:
	target.add_theme_font_override("font", theme().default_font)
	target.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	for state in ["normal", "hover", "pressed", "disabled"]:
		var down: bool = state == "pressed"
		var style := StyleBoxFlat.new()
		style.bg_color = color.lightened(0.1) if state == "hover" else color.darkened(0.35) if state == "disabled" else color
		style.border_color = color.darkened(0.45)
		style.border_width_bottom = 2 if down else DEPTH
		style.set_corner_radius_all(16)
		if border.a > 0:  # napili o may-ari ng card
			style.border_color = border
			style.set_border_width_all(3)
			style.border_width_bottom = 2 if down else DEPTH
		style.shadow_color = Color(0, 0, 0, 0.35)
		style.shadow_size = 2 if down else 6
		style.shadow_offset = Vector2(0, 2 if down else 4)
		# Bumababa ang laman kapag pinindot.
		style.content_margin_top = 12 if down else 6
		style.content_margin_bottom = 6 if down else 12
		target.add_theme_stylebox_override(state, style)


# Bilog na button (Attack at Skill) na iginuguhit sa Control.
static func round_button(canvas: Control, at: Vector2, radius: float, color: Color, id: String, text: String, down: bool, font_size := 24) -> void:
	var solid := Color(color, 1.0)
	var top := at + Vector2(0, 7 if down else 0)
	canvas.draw_circle(at + Vector2(0, 14), radius, Color(0, 0, 0, 0.3))  # anino
	canvas.draw_circle(at + Vector2(0, 9), radius, solid.darkened(0.45))  # gilid
	canvas.draw_circle(top, radius, solid)
	canvas.draw_circle(top - Vector2(0, radius * 0.1), radius * 0.82, solid.lightened(0.12))
	var side := radius * 0.82
	if id != "":  # walang laman = ang tumawag ang guguhit ng icon
		canvas.draw_texture_rect(icon(id), Rect2(top - Vector2(side / 2, side * 0.72), Vector2(side, side)), false)
	canvas.draw_string(theme().default_font, top + Vector2(-radius, radius * 0.55), text, HORIZONTAL_ALIGNMENT_CENTER, radius * 2, font_size)
