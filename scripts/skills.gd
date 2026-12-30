# FILE: skills.gd
# PURPOSE: Mga natutunang skill ng hero: saang slot nakalagay, alin ang bago (NEW), at cooldown.
# DEPENDS: skill_data.gd, battle.gd
# VERSION: v1 | 2026-12-30 | bago
extends RefCounted

const SkillData := preload("res://scripts/skill_data.gd")
const SLOTS := 30  # 3 tab x 10, bawat uri

var battle: Node
var learned: Array = []  # id, ayon sa pagkakasunod na natutunan
var fresh: Array = []  # hindi pa nakikita sa Skill Book
var slots := {"active": [], "passive": []}  # "" = bakante
var wait := {}  # id -> segundo ng cooldown


func _init(owner: Node) -> void:
	battle = owner


func load_data(saved: Dictionary) -> void:
	var known := func(skill): return skill == "" or SkillData.SKILLS.has(skill)
	learned = saved.get("learned", []).filter(known)
	fresh = saved.get("fresh", []).filter(known)
	for type in slots:
		var list: Array = saved.get(type, []).map(func(skill): return skill if known.call(skill) else "")
		while list.size() < SLOTS:
			list.append("")
		slots[type] = list


func data() -> Dictionary:
	return {"learned": learned.duplicate(), "fresh": fresh.duplicate(),
		"active": slots.active.duplicate(), "passive": slots.passive.duplicate()}


# Lahat ng skill na abot na ng level. Ibinabalik ang mga bagong natutunan.
func check(level: int) -> Array:
	var found := []
	for skill in SkillData.SKILLS:
		if level >= SkillData.SKILLS[skill].level and learn(skill):
			found.append(skill)
	return found


# Puwede ring tawagin mula sa drop o NPC. Papasok sa unang bakanteng slot; kung puno, sa Skill Book muna.
func learn(skill: String) -> bool:
	if learned.has(skill):
		return false
	learned.append(skill)
	var type: String = SkillData.SKILLS[skill].type
	var empty: int = slots[type].find("")
	if empty >= 0:
		slots[type][empty] = skill
		if type == "active" and skill != "class":  # class skill: sundin ang naka-save na AUTO
			battle.player_skill_auto[empty] = false  # bagong skill: naka-OFF ang AUTO
	if skill != "class":
		fresh.append(skill)
	return true


func slot_of(skill: String) -> int:
	return slots[SkillData.SKILLS[skill].type].find(skill)


# Ilipat sa slot "to"; kapag may laman doon, magpapalit sila (o babalik sa book ang dating laman).
func equip(skill: String, to: int) -> void:
	var type: String = SkillData.SKILLS[skill].type
	var list: Array = slots[type]
	var from := list.find(skill)
	var other: String = list[to]
	if from >= 0:
		list[from] = other
	list[to] = skill
	if type == "active":  # kasama ng skill ang AUTO niya
		var autos: Array = battle.player_skill_auto
		var moved: bool = autos[from] if from >= 0 else false
		if from >= 0:
			autos[from] = autos[to] if other != "" else false
		autos[to] = moved


func unequip(skill: String) -> void:
	var at := slot_of(skill)
	if at >= 0:
		slots[SkillData.SKILLS[skill].type][at] = ""


# Kabuuang dagdag ng mga passive na nakalagay sa slot.
func bonus(stat: String) -> float:
	var total := 0.0
	for skill in slots.passive:
		if skill != "" and SkillData.SKILLS[skill].stat == stat:
			total += SkillData.SKILLS[skill].power
	return total


func tick(delta: float) -> void:
	for skill in wait:
		wait[skill] = maxf(wait[skill] - delta, 0.0)
