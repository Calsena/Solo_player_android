# FILE: portals.gd
# PURPOSE: Portal sa bawat daang may katabing kontinente: pindutin (o lakaran) para lumipat.
# DEPENDS: battle.gd, world_map.gd, world_data.gd
# VERSION: v1 | 2027-01-02 | bago
extends Node3D

const WorldMap := preload("res://scripts/world_map.gd")
const WorldData := preload("res://scripts/world_data.gd")
const PATH := "res://assets/portals/portal.glb"
const THEMED := {4: "res://assets/portals/portal_volcano.glb"}  # tema -> sariling portal

# ===== Pang-balance =====
const DISTANCE := 34.0  # metro mula sa gitna ng mapa (para hindi na lalakarin ang 2.5 km)
const HEIGHT := 5.0
const REACH := 1.8  # ganito kalapit sa harap ng portal para makalipat
const ARRIVE := 5.0  # layo mula sa portal pagdating, para hindi agad makabalik
const TURN := {"N": 0.0, "S": 0.0, "W": 0.9, "E": -0.9}  # bahagyang nakaharap sa camera

var battle: Node
var doors := {}  # "N"/"S"/"W"/"E" -> {"at": puwesto, "to": kontinente}
var goal := ""  # daan ng portal na pupuntahan


# Puwesto ng portal sa daan; ang pahilaga ay lampas ng castle para hindi magpatong.
static func spot(way: String, castle: Rect2) -> Vector3:
	var dir: Vector2 = WorldMap.WAYS[way]
	var far := DISTANCE
	if way == "N" and castle.has_area():
		far = maxf(far, -castle.position.y + 16.0)
	return Vector3(dir.x * far, 0, dir.y * far)


# Puwesto ng hero pagdating sa "to" galing sa "from": katabi ng portal na pabalik.
static func arrival(from: int, to: int, castle: Rect2) -> Vector3:
	var near := WorldMap.neighbours(to)
	for way: String in WorldMap.WAYS:
		if near[way] == from:
			var dir: Vector2 = WorldMap.WAYS[way]
			return spot(way, castle) - Vector3(dir.x, 0, dir.y) * ARRIVE
	return Vector3.INF


func _ready() -> void:
	var near := WorldMap.neighbours(battle.continent)
	for way: String in WorldMap.WAYS:
		if near[way] < 0:
			continue
		var at := spot(way, battle.castle)
		doors[way] = {"at": at, "to": near[way]}
		var path: String = THEMED.get(battle.continent % WorldData.THEMES.size(), PATH)
		if not ResourceLoader.exists(path):
			path = PATH
		var holder := Node3D.new()
		holder.position = at
		holder.rotation.y = TURN[way]
		add_child(holder)
		if ResourceLoader.exists(path):
			holder.add_child(fit(path, HEIGHT))
		var sign_text := Label3D.new()
		sign_text.text = "PORTAL\nto %d. %s" % [near[way] + 1, WorldData.continent_name(near[way])]
		sign_text.font_size = 48
		sign_text.outline_size = 12
		sign_text.modulate = Color("d9a8ff")
		sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		sign_text.no_depth_test = true
		sign_text.position = at + Vector3(0, HEIGHT + 0.6, 0)
		add_child(sign_text)


# Model na pinaliit sa taas na "height" at nakatayo sa lupa.
static func fit(path: String, height: float) -> Node3D:
	var body: Node3D = (load(path) as PackedScene).instantiate()
	var box := AABB()
	var first := true
	for node: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		var xform := node.transform
		var parent := node.get_parent()
		while parent != body:
			xform = (parent as Node3D).transform * xform
			parent = parent.get_parent()
		var bounds := xform * node.mesh.get_aabb()
		box = bounds if first else box.merge(bounds)
		first = false
	var size := height / maxf(box.size.y, 0.001)
	var wrap := Node3D.new()
	wrap.add_child(body)
	wrap.scale = Vector3.ONE * size
	var middle := box.get_center()
	wrap.position = Vector3(-middle.x, -box.position.y, -middle.z) * size
	return wrap


# Harap ng portal (gilid na papunta sa gitna ng mapa).
func _front(way: String) -> Vector3:
	var dir: Vector2 = WorldMap.WAYS[way]
	return doors[way].at - Vector3(dir.x, 0, dir.y) * 2.2


# Pinindot ang screen: true kung portal ang tinamaan (lalakad papunta rito).
func tap(at: Vector2) -> bool:
	for way: String in doors:
		var middle: Vector3 = doors[way].at + Vector3(0, HEIGHT * 0.5, 0)
		if battle.camera.is_position_behind(middle):
			continue
		if at.distance_to(battle.camera.unproject_position(middle)) < 90.0:
			goal = way
			battle._walk_to(_front(way))
			return true
	return false


# Tinatawag bawat frame: true kung lumilipat na.
func check() -> bool:
	if battle.hero.hp <= 0:
		goal = ""
		return false
	var steer: Vector2 = battle.controls.direction
	if steer != Vector2.ZERO:
		goal = ""
	for way: String in doors:
		if battle.hero.position.distance_to(_front(way)) > REACH:
			continue
		if goal == way or steer.dot(WorldMap.WAYS[way]) > 0.6:
			goal = ""
			battle.use_portal(doors[way].to)
			return true
	return false
