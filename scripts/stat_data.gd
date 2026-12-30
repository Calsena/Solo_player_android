# FILE: stat_data.gd
# PURPOSE: Stat points at mga hinangong stat (pen, def, bilis, CDR). Dito ang lahat ng pang-balance.
# DEPENDS: hero_data.gd
# VERSION: v3 | 2026-12-30 | VIT para sa HP lang; P.Def sa STR, M.Def sa INT
# v4 | 2026-12-30 | HP regen (VIT+STR) at SP regen (INT+DEX)
extends RefCounted

const HeroData := preload("res://scripts/hero_data.gd")

const POINTS_PER_LEVEL := 5
const ADDABLE := ["STR", "AGI", "VIT", "INT", "DEX", "PLUK", "MLUK"]
const LABELS := {"PLUK": "P.LUK", "MLUK": "M.LUK"}
const CRIT_PER_LUK := 0.005  # 0.5% bawat LUK
const MAX_CRIT := 0.5
const CRIT_POWER := 1.5  # damage kapag crit
const WALK := 3.0  # metro kada segundo sa simula
const MAX_WALK := 4.5
const MAX_CDR := 0.4
const MIN_INTERVAL := 0.3  # pinakamabilis na atake, segundo
# Regen: kabuuan ng 2 stat; bawat REGEN_STEP points ay may dagdag.
const REGEN_STEP := 10
const HP_REGEN_BASE := 0.005  # 0.5% ng Max HP kada segundo
const HP_REGEN_PLUS := 0.0025  # +0.25% bawat hakbang (VIT + STR)
const MAX_HP_REGEN := 0.03
const SP_REGEN_BASE := 4.0  # SP kada segundo
const SP_REGEN_PLUS := 0.5  # bawat hakbang (INT + DEX)
const MAX_SP_REGEN := 10.0


# Points na hindi pa nailalagay. Kinukuwenta, kaya may points din ang mga lumang character.
static func points_left(level: int, added: Dictionary) -> int:
	var used := 0
	for key in added:
		used += added[key]
	return maxi((level - 1) * POINTS_PER_LEVEL - used, 0)


static func totals(id: String, added: Dictionary) -> Dictionary:
	var stats: Dictionary = HeroData.HEROES[id].stats.duplicate()
	# Hati ang LUK: parehong nagsisimula sa LUK ng class.
	stats.PLUK = stats.LUK
	stats.MLUK = stats.LUK
	stats.erase("LUK")
	for key in added:
		stats[key] += added[key]
	return stats


# Auto Add: hati ayon sa panimulang stat ng class (mas mataas = mas madalas dagdagan).
static func auto_add(id: String, level: int, added: Dictionary) -> void:
	var base := totals(id, {})
	# Isa lang ang uri ng atake ng class, kaya sa LUK na iyon lang naglalagay.
	var unused := "PLUK" if base.INT > maxi(base.STR, base.DEX) else "MLUK"
	for n in points_left(level, added):
		var pick: String = ADDABLE[0]
		for key in ADDABLE:
			if key != unused and (added.get(key, 0) + 1.0) / base[key] < (added.get(pick, 0) + 1.0) / base[pick]:
				pick = key
		added[pick] = added.get(pick, 0) + 1


static func derive(id: String, added: Dictionary) -> Dictionary:
	var stats := totals(id, added)
	var agi: int = HeroData.HEROES[id].stats.AGI
	var extra: int = added.get("AGI", 0)
	var hp_steps: int = (stats.VIT + stats.STR) / REGEN_STEP
	var sp_steps: int = (stats.INT + stats.DEX) / REGEN_STEP
	return {
		"hp_regen": minf(HP_REGEN_BASE + hp_steps * HP_REGEN_PLUS, MAX_HP_REGEN),  # bahagi ng Max HP
		"sp_regen": minf(SP_REGEN_BASE + sp_steps * SP_REGEN_PLUS, MAX_SP_REGEN),
		"ppen": stats.STR * 0.5 + stats.DEX * 0.3,
		"mpen": stats.INT * 0.6,
		"pdef": stats.STR * 0.8,
		"mdef": stats.INT * 0.8,
		"interval": maxf((1.3 - agi * 0.07) / (1.0 + extra * 0.01), MIN_INTERVAL),
		"walk": minf(WALK * (1.0 + extra * 0.005), MAX_WALK),
		"cdr": minf(stats.INT * 0.005, MAX_CDR),
		"pcrit": minf(stats.PLUK * CRIT_PER_LUK, MAX_CRIT),
		"mcrit": minf(stats.MLUK * CRIT_PER_LUK, MAX_CRIT),
	}


# Damage pagkatapos ng depensa at penetration.
static func damage(raw: float, defense: float, pen := 0.0) -> float:
	return maxf(raw * 100.0 / (100.0 + maxf(defense - pen, 0.0)), 1.0)
