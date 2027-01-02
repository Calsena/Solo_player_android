# FILE: obstacles.gd
# PURPOSE: Banggaan (puno, bato, atbp.) at pag-alam kung natatakpan ang hero. Walang physics body para magaan sa phone.
# DEPENDS: wala
# VERSION: v1 | 2027-01-02 | bago
extends RefCounted

const CELL := 40.0  # kapareho ng laki ng piraso ng mapa

var cells := {}  # piraso -> [[gitna (x,z), radius na bawal daanan, radius na nakakatakip, taas], ...]
var fixed: Array = []  # hindi nawawala kasama ng piraso (hal. portal ng castle)


func add(key: Vector2i, at: Vector3, solid: float, cover: float, height: float) -> void:
	if not cells.has(key):
		cells[key] = []
	cells[key].append([Vector2(at.x, at.z), solid, cover, height])


func clear(key: Vector2i) -> void:
	cells.erase(key)


func _around(at: Vector3) -> Array:
	var found := fixed.duplicate()
	var here := Vector2i((Vector2(at.x, at.z) / CELL).floor())
	for x in range(here.x - 1, here.x + 2):
		for z in range(here.y - 1, here.y + 2):
			found.append_array(cells.get(Vector2i(x, z), []))
	return found


# Inilalabas sa loob ng puno o bato; bahagyang iniikot para makaikot sa gilid at hindi maipit.
func push_out(at: Vector3, body: float) -> Vector3:
	var p := Vector2(at.x, at.z)
	for item: Array in _around(at):
		if item[1] <= 0.0:
			continue
		var gap: Vector2 = p - item[0]
		var least: float = item[1] + body
		if gap.length() < least - 0.01:
			var way := gap.normalized() if gap.length() > 0.01 else Vector2.DOWN
			p = item[0] + way.rotated(0.12) * least
	return Vector3(p.x, at.y, p.y)


# May puno o bato ba sa pagitan ng camera at ng hero?
func blocks_view(eye: Vector3, target: Vector3) -> bool:
	var a := Vector2(eye.x, eye.z)
	var b := Vector2(target.x, target.z)
	for item: Array in _around(target):
		var near := Geometry2D.get_closest_point_to_segment(item[0], a, b)
		if near.distance_to(item[0]) > item[2] or a.distance_to(b) < 0.01:
			continue
		var t := a.distance_to(near) / a.distance_to(b)
		if lerpf(eye.y, target.y, t) < item[3]:
			return true
	return false
