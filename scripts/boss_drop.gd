# FILE: boss_drop.gd
# PURPOSE: Drop ng boss bilang pet o elemental: rarity roll at mga button.
extends VBoxContainer

const Mob := preload("res://scripts/mobs/mob.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
# [rarity, tsansa, bahagi ng stats]; ang natitirang 80% = walang drop
const TIERS := [["Rare", 0.01, 1.0], ["Common", 0.05, 0.5], ["Uncommon", 0.14, 0.1]]

var battle: Node
var found := {}
var ratio := 1.0
var label := Label.new()


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	offset_left = -170
	offset_right = 170
	theme = HudStyle.theme()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	for choice in [["Set as Pet", _use.bind(false)], ["Set as Elemental", _use.bind(true)], ["Discard", hide]]:
		var button := Button.new()
		button.text = choice[0]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size.y = 56
		HudStyle.paint(button, Color("a8473f") if choice[0] == "Discard" else Color("3f6fa8"))
		button.pressed.connect(choice[1])
		add_child(button)
	hide()


func offer(mob: Node) -> void:
	var roll := randf()
	for tier in TIERS:
		roll -= tier[1]
		if roll < 0.0:
			ratio = tier[2]
			found = mob.data.duplicate()
			found.merge({"level": mob.get_meta("level"), "hp": mob.max_hp, "atk": mob.atk, "pdef": mob.pdef, "mdef": mob.mdef, "magic": Mob.is_magic(mob.data), "guard": 0.0}, true)
			label.text = "%s drop: %s Lv %d" % [tier[0], found.name, found.level]
			show()
			return


func _use(as_elemental: bool) -> void:
	if battle.cinema:
		return
	var pet: RefCounted = battle.elemental if as_elemental else battle.pet
	pet.set_form(found)
	pet.scale_stats(ratio)
	if not pet.node:
		pet.spawn(battle, battle.hero.position)
	hide()
	battle._store()
