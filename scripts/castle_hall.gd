# FILE: castle_hall.gd
# PURPOSE: Loob ng castle: sahig, pader, pinto palabas, at mga vendor NPC (tap para lumapit).
# DEPENDS: battle.gd, models.gd, forge.gd, gear_shop.gd, enchanter.gd, market.gd
# VERSION: v3 | 2026-12-31 | Enchanter at Market
extends Node3D

const Models := preload("res://scripts/models.gd")
const Forge := preload("res://scripts/forge.gd")
const GearShop := preload("res://scripts/gear_shop.gd")
const Enchanter := preload("res://scripts/enchanter.gd")
const Market := preload("res://scripts/market.gd")
const Alchemist := preload("res://scripts/alchemist.gd")
const Cook := preload("res://scripts/cook.gd")
const TattooArtist := preload("res://scripts/tattoo_artist.gd")

const HALF := Vector2(16, 11)  # metro: kalahati ng loob
const DOOR := Vector3(0, 0, 10)  # palabas
const START := Vector3(0, 0, 3)  # pagpasok; malayo sa pinto para hindi agad makalabas
# Magdagdag ng vendor dito; lalabas din sa castle map.
const VENDORS := [
	{"name": "Blacksmith", "about": "Forge", "model": "squire", "at": Vector3(-8, 0, -5), "color": "ffb02a"},
	{"name": "Gear Shop", "about": "Buy gear", "model": "scout", "at": Vector3(8, 0, -5), "color": "8fe0ff"},
	{"name": "Enchanter", "about": "Enchant gear", "model": "apprentice", "at": Vector3(-8, 0, 4), "color": "c58bff"},
	{"name": "Market", "about": "Trade and sell junk", "model": "thief", "at": Vector3(8, 0, 4), "color": "7ad060"},
	{"name": "Alchemist", "about": "Brew potions", "model": "acolyte", "at": Vector3(0, 0, -7), "color": "ff7a7a"},
	{"name": "Cook", "about": "Cook food", "model": "fighter", "at": Vector3(-8, 0, 0), "color": "ffd07a"},
	{"name": "Tattoo Artist", "about": "Tattoo and Elemental", "model": "summoner", "at": Vector3(8, 0, 0), "color": "ff7ae0"},
]

var battle: Node
var goal := ""  # pangalan ng vendor o "Exit" na pupuntahan; "" = wala
var approach := Vector3.INF
var forge: Control
var leaving := false


func _ready() -> void:
	var stone := Color("b9b4ab")
	var wood := Color("5a3a1e")
	Models.part(self, Models.box(Vector3(HALF.x * 2 + 2, 0.1, HALF.y * 2 + 2)), Color("7a7468"), Vector3(0, -0.06, 0))
	Models.part(self, Models.box(Vector3(4, 0.02, HALF.y * 2)), Color("8a2f2a"), Vector3(0, 0.01, 0))  # karpet
	Models.part(self, Models.box(Vector3(HALF.x * 2 + 2, 4, 0.6)), stone, Vector3(0, 2, -HALF.y - 0.6))
	for x: float in [-HALF.x - 0.6, HALF.x + 0.6]:
		Models.part(self, Models.box(Vector3(0.6, 3, HALF.y * 2 + 2)), stone.darkened(0.08), Vector3(x, 1.5, 0))
	for x: float in [-9.0, 9.0]:  # mababang pader sa harap para kita ang loob
		Models.part(self, Models.box(Vector3(14, 0.6, 0.6)), stone, Vector3(x, 0.3, HALF.y + 0.6))
	for x: float in [-12.0, -4.0, 4.0, 12.0]:  # bandila sa likod
		Models.part(self, Models.box(Vector3(1.4, 2.2, 0.1)), Color("a8473f"), Vector3(x, 2.4, -HALF.y - 0.25))
	Models.part(self, Models.box(Vector3(3, 0.08, 1.2)), wood, DOOR + Vector3(0, 0.05, 0.4))
	_text("EXIT", DOOR + Vector3(0, 1.6, 0), Color("ffd84a"), 72)
	for vendor: Dictionary in VENDORS:
		var at: Vector3 = vendor.at
		var npc: Node3D = Models.make(vendor.model)
		npc.position = at
		add_child(npc)
		if npc.has_meta("anim"):
			var anim: AnimationPlayer = npc.get_meta("anim")
			if anim.has_animation("Idle_4"):
				anim.play("Idle_4")
		_text("%s\nTap: %s" % [vendor.name, vendor.about], at + Vector3(0, 2.5, 0), Color(vendor.color), 48)
		if vendor.name == "Blacksmith":  # palihan at pugon
			Models.part(self, Models.box(Vector3(1.1, 0.5, 0.6)), Color("4a4d58"), at + Vector3(1.6, 0.25, 0))
			Models.part(self, Models.box(Vector3(1.8, 1.6, 1.4)), Color("6d6f7a"), at + Vector3(-2.2, 0.8, -0.8))
			Models.part(self, Models.box(Vector3(1.0, 0.6, 0.1)), Color("ff6a2a"), at + Vector3(-2.2, 0.6, -0.05))


# Puwesto ng vendor o ng pinto.
func spot(key: String) -> Vector3:
	for vendor: Dictionary in VENDORS:
		if vendor.name == key:
			return vendor.at
	return DOOR


# Lalakad papunta sa vendor o pinto; doon pa lang bubukas.
func go(key: String) -> void:
	goal = key
	approach = battle._bounded(spot(key))
	battle._walk_to(approach)
	battle.pan = Vector3.ZERO


func tap(at: Vector2) -> bool:
	if _on_door(at):
		go("Exit")
		return true
	for key: String in VENDORS.map(func(vendor): return vendor.name):
		if at.distance_to(battle.camera.unproject_position(spot(key) + Vector3(0, 1.0, 0))) < 80.0:
			go(key)
			return true
	goal = ""
	return false


# Tinamaan ba ang tabla ng pinto o ang salitang "EXIT" sa screen?
func _on_door(at: Vector2) -> bool:
	var first := DOOR + Vector3(-1.8, 0, 1.0)
	if battle.camera.is_position_behind(first):
		return false
	var area := Rect2(battle.camera.unproject_position(first), Vector2.ZERO)
	for corner in [Vector3(1.8, 0, 1.0), Vector3(-1.8, 2.2, 0), Vector3(1.8, 2.2, 0)]:
		area = area.expand(battle.camera.unproject_position(DOOR + corner))
	return area.grow(16).has_point(at)


func update() -> void:
	# Pagdating sa pinto (joystick man o pindot), labas na.
	if not leaving and battle.hero.position.distance_to(DOOR) <= 1.6:
		leaving = true
		battle.leave_castle()
	if leaving or goal == "":
		return
	if battle.hero.position.distance_to(spot(goal)) <= 2.2:
		var key := goal
		goal = ""
		battle.move_to = Vector3.INF
		if key == "Exit":
			battle.leave_castle()
		else:
			battle.hero.face(spot(key))
			_open(key)
	elif battle.move_to != approach:  # gumalaw sa iba
		goal = ""


func _open(key: String) -> void:
	if is_instance_valid(forge):
		return
	forge = {"Blacksmith": Forge, "Gear Shop": GearShop, "Enchanter": Enchanter, "Market": Market, "Alchemist": Alchemist, "Cook": Cook, "Tattoo Artist": TattooArtist}[key].new()
	forge.battle = battle
	battle.ui.add_child(forge)


func _text(text: String, at: Vector3, color: Color, font_size: int) -> void:
	var label := Label3D.new()
	label.text = text
	label.position = at
	label.font_size = font_size
	label.outline_size = font_size / 4
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	add_child(label)
