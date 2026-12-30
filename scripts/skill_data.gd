# FILE: skill_data.gd
# PURPOSE: Listahan ng lahat ng skill. Magdagdag o magbago dito; "level" = kusang natututunan sa level na iyon.
# DEPENDS: wala
# VERSION: v1 | 2026-12-30 | bago
extends RefCounted

# active: kind "strike" (power = lakas ng atake) o "heal" (power = bahagi ng Max HP); sp = gastos, cd = segundo.
# passive: stat "hp" o "atk", power = dagdag na bahagi (0.05 = +5%).
# "class" = dating skill ng class (BLAST/HEAL/SUMMON); nasa player_attack.gd ang galaw nito.
const SKILLS := {
	"class": {"type": "active", "level": 1, "name": "BLAST", "sp": 30, "desc": "Class skill"},
	"power_strike": {"type": "active", "level": 3, "name": "STRIKE", "kind": "strike", "power": 3.0, "sp": 25, "cd": 8.0,
		"desc": "Malakas na tira sa isang kalaban (3x)"},
	"first_aid": {"type": "active", "level": 5, "name": "FIRST AID", "kind": "heal", "power": 0.25, "sp": 30, "cd": 15.0,
		"desc": "Gamot: +25% ng Max HP"},
	"toughness": {"type": "passive", "level": 2, "name": "TOUGH", "stat": "hp", "power": 0.05, "desc": "Max HP +5%"},
	"might": {"type": "passive", "level": 4, "name": "MIGHT", "stat": "atk", "power": 0.05, "desc": "Attack +5%"},
}
const CLASS_NAMES := {"acolyte": "HEAL", "summoner": "SUMMON"}  # ibang class: BLAST


static func title(skill: String, hero_id: String) -> String:
	return CLASS_NAMES.get(hero_id, "BLAST") if skill == "class" else SKILLS[skill].name
