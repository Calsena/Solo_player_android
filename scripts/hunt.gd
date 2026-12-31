# FILE: hunt.gd
# PURPOSE: Piniling uri ng mob: iyon lang ang tina-target hanggang i-cancel; teleport kapag nasa ibang kontinente.
# DEPENDS: battle.gd, mob_roster.gd, tactical_map.gd (PACKS), hud_style.gd
# VERSION: v2 | 2026-12-30 | finish: hinto pagkamatay ng target
extends RefCounted

const HudStyle := preload("res://scripts/hud_style.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const Unit := preload("res://scripts/unit.gd")
const NEXT := Vector3(2.0, 0, 0)  # agwat ng hero sa mob pagdating

var battle: Node
var kind := ""  # pangalan ng mob; walang laman = walang pinili
var jump := []  # [kontinente, puwesto] habang nagte-teleport
var button := Button.new()


func _init(owner: Node) -> void:
	battle = owner


# Cancel button sa kaliwa, sa itaas ng joystick; nakikita lang kapag may pinili.
func build(ui: Node) -> void:
	button.theme = HudStyle.theme()
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 20)
	HudStyle.paint(button, Color("5a6072"))
	button.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	button.offset_left = 16  # sa itaas ng joystick
	button.offset_right = 256
	button.offset_top = -296
	button.offset_bottom = -244
	button.pressed.connect(cancel)
	ui.add_child(button)
	_show()


func _show() -> void:
	button.visible = kind != ""
	button.text = "Cancel target: %s" % kind


func allows(mob: Unit) -> bool:
	return kind == "" or mob.data.name == kind


# Zone (0-8) ng mob sa isang kontinente; -1 kung wala.
func zone_named(continent: int, title: String) -> int:
	for zone in 9:
		if MobRoster.area(continent, zone / 3)[zone % 3].name == title:
			return zone
	return -1


# Gitna ng kawan ng zone, sa metro.
func _spot(zone: int) -> Vector3:
	var at: Vector2 = battle.TacticalMap.PACKS[zone / 3][zone % 3] * battle.BIG_HALF
	return Vector3(at.x, 0, at.y)


func _lock(title: String) -> void:
	if kind != title:
		battle._popup(battle.hero.position, "Target: %s" % title, Color("8fe0ff"))
		print("[hunt] target: ", title)
	kind = title
	_show()


# Pinindot na mob sa laban.
func pick(mob: Unit) -> void:
	_lock(mob.data.name)
	battle.target = mob
	battle.tapped = mob
	if is_instance_valid(battle.locked):  # pumindot ng iba: doon lilipat ang lock
		battle.locked = mob
	battle.move_to = Vector3.INF


func cancel() -> void:
	print("[hunt] cancel: ", kind)
	battle._popup(battle.hero.position, "Target cancelled", Color("9fb0c8"))
	kind = ""
	battle.locked = null
	battle.target = null
	battle.tapped = null
	battle.move_to = Vector3.INF
	_show()
	battle._store()


# Napatay na ang pinili: alisin ang target para hindi lumipat sa iba.
func finish() -> void:
	kind = ""
	battle.locked = null
	battle.target = null
	battle.tapped = null
	_show()
	battle._store()


func _nearest() -> Unit:
	var best: Unit
	for mob in battle.mobs:
		if allows(mob) and (not best or battle.hero.position.distance_to(mob.position) < battle.hero.position.distance_to(best.position)):
			best = mob
	return best


# Pinindot na mob sa tactical map. Parehong kontinente = lakad; ibang kontinente = teleport.
func from_map(continent: int, zone: int, mob: Unit = null) -> void:
	var title: String = MobRoster.area(continent, zone / 3)[zone % 3].name
	if battle.world == 0 and battle.continent == continent:
		_lock(title)
		if not mob:
			mob = _nearest()
		if mob:
			pick(mob)
		else:
			battle.target = null
			battle.tapped = null
			battle._walk_to(_spot(zone))
		battle._store()
		return
	print("[hunt] teleport: continent ", continent + 1, " > ", title)
	kind = title
	jump = [continent, _spot(zone) - NEXT]
	battle.new_area = true
	battle.save.set_value("player", "area", zone / 3)
	battle.save.set_value("player", "arrive", true)
	battle._travel(0, continent)


# Ibang lugar na hindi dahil sa pagpili ng mob: tapos na ang pagpili.
func leaving(to_world: int, to_continent: int) -> void:
	if jump.is_empty() and (to_world != battle.world or to_continent != battle.continent):
		kind = ""


# Pagdating mula sa teleport: ilapit ang isang piniling mob sa tabi ng hero.
func arrive() -> void:
	if not battle.save.get_value("player", "arrive", false):
		return
	battle.save.set_value("player", "arrive", null)
	var mob := _nearest()
	if mob:
		mob.position = battle.Graveyard.push_out(battle, battle._bounded(battle.hero.position + NEXT))
		pick(mob)


# Auto Battle na walang mahanap: bumalik sa zone ng piniling mob.
func go_back() -> void:
	var zone := zone_named(battle.continent, kind) if battle.world == 0 else -1
	if zone >= 0 and battle._zone_of(battle.hero.position) != zone:
		battle.move_to = battle._bounded(_spot(zone))
