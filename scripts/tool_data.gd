# FILE: tool_data.gd
# PURPOSE: Pickaxe at fishing rod: isa bawat tier. Kailangan para makuha ang tier na iyon.
# DEPENDS: wala
# VERSION: v1 | 2027-01-02 | bago
extends RefCounted

const NAMES := {
	"miner": ["Copper Pickaxe", "Iron Pickaxe", "Silver Pickaxe", "Gold Pickaxe", "Mithril Pickaxe", "Adamantite Pickaxe", "Titanium Pickaxe", "Orichalcum Pickaxe", "Meteor Pickaxe", "Celestial Pickaxe"],
	"fisher": ["Bamboo Rod", "Oak Rod", "Silver Rod", "Golden Rod", "Mithril Rod", "Adamantite Rod", "Titanium Rod", "Orichalcum Rod", "Moonlight Rod", "Leviathan Rod"],
}
# ===== Pang-balance: gold bawat tier (libre ang una) =====
const PRICES := [0, 1000, 3000, 8000, 20000, 45000, 90000, 170000, 300000, 500000]


static func has_tool(job: String) -> bool:
	return NAMES.has(job)
