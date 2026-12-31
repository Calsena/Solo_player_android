# FILE: item_art.gd
# PURPOSE: Icon ng Necessities items. PNG sa assets/items kapag meron; kung wala, iginuguhit dito:
#          bote = potion, flask na may arrow = buff, garapon na may krus = cure, bomba = debuff,
#          mangkok = luto, isda at prutas = sangkap.
# DEPENDS: hud_style.gd
# VERSION: v1 | 2026-12-31 | bago

const HudStyle := preload("res://scripts/hud_style.gd")
const GLASS := Color("e1ebfa")
const CORK := Color("a06939")
const INK := Color("140e16")
const FISH := ["Sardine", "Tilapia", "Bangus", "Catfish", "Salmon", "Tuna", "Swordfish", "Golden Koi", "Moonfish", "Leviathan Fin"]


static var found := {}  # path -> meron bang PNG


# "info" = galing sa Potions.info(), o {"raw": true} sa sangkap. "at" = gitna ng icon, "side" = lapad nito.
static func draw(canvas: CanvasItem, item: String, info: Dictionary, at: Vector2, side: float, alpha := 1.0) -> void:
	var path := "res://assets/items/%s.png" % item.to_snake_case()
	if not found.has(path):
		found[path] = ResourceLoader.exists(path)  # minsan lang hanapin
	if found[path]:
		canvas.draw_texture_rect(HudStyle.art(path), Rect2(at - Vector2(side, side) / 2, Vector2(side, side)), false, Color(1, 1, 1, alpha))
		return
	canvas.draw_set_transform(at, 0.0, Vector2.ONE * side / 40.0)  # 40 x 40 ang guhit
	var fill: Color = info.color.lightened(0.15)
	fill.a = alpha
	var glass := Color(GLASS, alpha)
	var cork := Color(CORK, alpha)
	var white := Color(1, 1, 1, alpha)
	if info.has("food"):
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-18, 0), Vector2(18, 0), Vector2(11, 17), Vector2(-11, 17)]), Color(GLASS, alpha))
		canvas.draw_circle(Vector2(-7, -3), 6, Color(0.93, 0.75, 0.35, alpha))
		canvas.draw_circle(Vector2(4, -5), 7, Color(0.8, 0.33, 0.24, alpha))
		canvas.draw_circle(Vector2(10, -1), 4, Color(0.4, 0.68, 0.3, alpha))
	elif info.has("raw") and item in FISH:
		canvas.draw_circle(Vector2(-3, 0), 12, Color(0.47, 0.66, 0.85, alpha))
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(5, 0), Vector2(18, -11), Vector2(18, 11)]), Color(0.47, 0.66, 0.85, alpha))
		canvas.draw_circle(Vector2(-8, -3), 2.5, Color(INK, alpha))
	elif info.has("raw"):
		canvas.draw_circle(Vector2(0, 3), 13, fill)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, -9), Vector2(6, -18), Vector2(14, -16), Vector2(8, -9)]), Color(0.35, 0.6, 0.25, alpha))
	elif info.has("heal"):
		canvas.draw_rect(Rect2(-5, -18, 10, 13), glass)
		canvas.draw_rect(Rect2(-6, -20, 12, 6), cork)
		canvas.draw_circle(Vector2(0, 4), 15, glass)
		canvas.draw_circle(Vector2(0, 4), 12, fill)
		canvas.draw_circle(Vector2(-5, 0), 3, fill.lightened(0.5))
	elif info.has("foe"):
		canvas.draw_circle(Vector2(0, 5), 14, Color(INK, alpha))
		canvas.draw_circle(Vector2(0, 5), 12, fill)
		canvas.draw_rect(Rect2(-6, -14, 12, 8), Color(0.35, 0.35, 0.4, alpha))
		canvas.draw_polyline(PackedVector2Array([Vector2(0, -13), Vector2(6, -20), Vector2(12, -17)]), Color(cork.lightened(0.3), alpha), 2.5)
		canvas.draw_circle(Vector2(12.5, -17.5), 3.5, Color(1, 0.85, 0.29, alpha))
		canvas.draw_circle(Vector2(-5, 0), 3, fill.lightened(0.5))
	elif info.has("immune") or info.has("purify"):
		canvas.draw_rect(Rect2(-10, -20, 20, 6), cork)
		canvas.draw_rect(Rect2(-13, -14, 26, 33), glass)
		canvas.draw_rect(Rect2(-10, -7, 20, 23), fill)
		canvas.draw_rect(Rect2(-3, -3, 6, 15), white)
		canvas.draw_rect(Rect2(-8, 2, 16, 6), white)
	else:
		canvas.draw_rect(Rect2(-6, -19, 12, 5), cork)
		canvas.draw_rect(Rect2(-4, -15, 8, 11), glass)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-5, -6), Vector2(5, -6), Vector2(17, 18), Vector2(-17, 18)]), glass)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(-5, 0), Vector2(5, 0), Vector2(13, 15), Vector2(-13, 15)]), fill)
		canvas.draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(7, 8), Vector2(3, 8), Vector2(3, 13), Vector2(-3, 13), Vector2(-3, 8), Vector2(-7, 8)]), white)
	canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
