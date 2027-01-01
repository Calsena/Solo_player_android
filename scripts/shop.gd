# FILE: shop.gd
# PURPOSE: Diamond Shop: 1 Month / 3 Months / Permanent. Auto Hunt I-V pa lang ang gumagana; ang iba "Soon".
# DEPENDS: battle.gd, forge.gd (hiniram ang mga gamit sa pagguhit)
# VERSION: v1 | 2027-01-01 | bago
extends "res://scripts/forge.gd"

const Promo := preload("res://scripts/promo.gd")
const TIMED := {
	"Auto Hunt": [
		["AUTO HUNT I", "Auto attack mobs up to 1 level above you", 500],
		["AUTO HUNT II", "Auto attack mobs up to 2 levels above you", 900],
		["AUTO HUNT III", "Auto attack mobs up to 3 levels above you", 1400],
		["AUTO HUNT IV", "Auto attack mobs up to 4 levels above you", 2000],
		["AUTO HUNT V", "Auto attack mobs up to 5 levels above you", 2800],
		["AUTO HUNT VI", "Attack other players within 300m of your farming spot", 5000],
	],
	"Hunting": [
		["TITLE HUNT I", "Hunts mobs you still need for titles", 600],
		["TITLE HUNT II", "Also moves to the next continent", 1200],
		["TARGET HUNT", "Choose up to 5 mobs to hunt first", 400],
		["TAME HUNTER", "Hunts one mob until you tame 2 passive + 2 active", 3000],
		["PET HUNT", "Your pet hunts farther", 500],
		["QUEST PILOT", "Completes quests for you", 700],
		["OFFLINE HUNT I", "Offline hunting up to 8 hours", 800],
		["OFFLINE HUNT II", "Offline hunting up to 12 hours", 1300],
		["OFFLINE HUNT III", "Offline hunting up to 24 hours", 2500],
		["AUTO REVIVE", "Revive and return to your farming spot", 700],
		["AUTO LOOT", "Drops go straight to your bag", 500],
	],
	"Boss": [
		["BOSS TRACKER", "Timers and locations of all bosses", 600],
		["BOSS PILOT I", "Goes to Mini Bosses", 900],
		["BOSS PILOT II", "Mini and Giant Bosses", 1500],
		["BOSS PILOT III", "Mini, Giant and Ancient Bosses", 2500],
		["ALPHA PILOT", "Finds Alpha (Pet) Bosses", 3000],
		["BOSS ALARM", "Warns you before a boss spawns", 300],
	],
	"Elemental": [
		["EARTH PILOT", "Auto hunt Earth element", 1200],
		["WATER PILOT", "Auto hunt Water element", 1200],
		["FIRE PILOT", "Auto hunt Fire element", 1200],
		["WIND PILOT", "Auto hunt Wind element", 1200],
		["ELEMENTAL MASTER", "All 4 elements and Elemental Bosses", 4000],
	],
	"Jobs": [
		["MINING PILOT", "Auto mine and move between sites", 700],
		["FARMING PILOT", "Auto farm and move between sites", 700],
		["FISHING PILOT", "Auto fish and move between sites", 700],
		["JOB MASTER", "All 3 job pilots", 1800],
		["JOB XP BOOST", "+50% job XP", 500],
		["SWIFT TOOLS", "Faster mining, farming and fishing", 600],
		["AUTO COOK", "Cooks your chosen recipe", 500],
		["AUTO CRAFT", "Refines your chosen materials", 600],
	],
	"Comfort": [
		["SMART POTION", "Uses potions at the HP and SP you choose", 400],
		["BUFF KEEPER", "Renews your buffs", 500],
		["WORLD PASS", "Free teleport to any continent", 600],
		["REMOTE SHOP", "Open the Market anywhere", 500],
		["REMOTE FORGE", "Forge and Enchant anywhere", 700],
		["REMOTE STORAGE", "Move bag items anywhere", 500],
		["MARKET SLOTS", "+10 selling slots", 800],
		["VIP", "Daily gifts, VIP frame, extra stamina", 2000],
	],
}
const ONCE := {
	"Bags": [
		["TRAVELLERS I BAG", "Storage 399", 1500],
		["TRAVELLERS II BAG", "Storage 499", 2500],
		["TRAVELLERS III BAG", "Storage 599", 4000],
		["MYTHICAL BAG", "Storage 999", 10000],
		["SUPPLY POUCH", "Storage 3,000 (raw materials)", 20000],
		["DIMENSIONAL BAG", "Storage 9,999", 50000],
		["SKILL PRESET", "+1 preset", 1000],
		["CHARACTER SLOT", "+1 character", 3000],
		["PET SLOT", "+5 pets", 2000],
	],
	"Items": [
		["GUARD STONE", "Refine does not drop on failure", 300],
		["BLESSED GUARD STONE", "No drop and +10% success", 800],
		["ENCHANT WARD", "Keep materials if enchant fails", 500],
		["STAMINA FLASK x5", "Extra stamina, daily limit", 300],
		["EXP CARD x5", "+50% EXP for 1 hour each", 500],
		["GOLD CARD x5", "+50% gold for 1 hour each", 500],
		["REVIVE SCROLL x10", "Revive where you fell", 250],
		["TELEPORT SCROLL x20", "Teleport", 200],
		["MEGAPHONE x10", "Server-wide message", 400],
		["RENAME CARD", "Change character name", 800],
		["PET RENAME CARD", "Change pet name", 300],
		["APPEARANCE TICKET", "Change hairstyle and color", 600],
	],
	"Looks": [
		["COSTUME SET", "Full outfit", 3000],
		["MYTHIC COSTUME", "Outfit with effects", 8000],
		["WINGS SKIN", "New wing look", 5000],
		["WEAPON GLOW", "Weapon light color", 2000],
		["PET SKIN", "New pet look", 2500],
		["MOUNT", "Riding animal", 6000],
		["FOOTSTEP TRAIL", "Trail while walking", 1500],
		["TITLE COLOR", "Title color", 1000],
		["NAME FRAME", "Name frame", 1200],
		["CHAT BUBBLE", "Chat design", 800],
		["PORTAL SKIN", "Dimensional portal look", 2000],
	],
	"Packs": [
		["STARTER PACK", "Costume, 10 EXP Cards, Travellers I Bag", 2000],
		["HUNTER PACK", "Auto Hunt III, Title Hunt I, Auto Loot (1 month)", 2000],
		["BOSS PACK", "Boss Pilot III, Alpha Pilot, Boss Alarm (1 month)", 4500],
		["WORKER PACK", "Job Master, Job XP Boost, Swift Tools (1 month)", 2200],
		["SEASON PASS", "Premium reward track", 1500],
	],
}
const WORKING := ["AUTO HUNT I", "AUTO HUNT II", "AUTO HUNT III", "AUTO HUNT IV", "AUTO HUNT V"]
const PLANS := [["1 Month", 30, 1.0], ["3 Months", 90, 2.5], ["Permanent", 0, 10.0]]  # [pangalan, araw, x presyo]

var page := "Weekly"


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	get_tree().paused = true
	tree_exiting.connect(func(): get_tree().paused = false)
	super()


func _fill() -> void:
	for node in window.get_children():
		window.remove_child(node)
		node.queue_free()
	_label(window, "Diamond Shop", Vector2(32, 16), 32, Color("d9c08a"))
	_label(window, "Diamonds: %d" % battle.diamonds, Vector2(260, 26), 19, Color("8fe0ff"))
	_label(window, message, Vector2(32, 604), 18, Color("8fe0ff"))
	_button(window, "X", Rect2(906, 14, 70, 56), Color("a8473f")).pressed.connect(func():
		queue_free())
	var pages: Array = Promo.DEALS.keys() + TIMED.keys() + ONCE.keys()
	for i in pages.size():
		var title: String = pages[i]
		var at := Vector2(32 + (i % 7) * 135, 78 + (i / 7) * 48)
		var tint: Color = Promo.DEALS[title].dark.lightened(0.15) if Promo.DEALS.has(title) else Color("2b3045")
		var tab_button := _button(window, title, Rect2(at.x, at.y, 130, 42), Color("3f6fa8") if title == page else tint)
		tab_button.add_theme_font_size_override("font_size", 17)
		tab_button.pressed.connect(func():
			page = title
			scroll_at = 0
			message = ""
			_fill())
	if Promo.DEALS.has(page):
		var promo := Promo.new()
		promo.kind = page
		promo.now = battle.mining.stamina.server_now()
		promo.working = WORKING
		promo.position = Vector2(30, 180)
		window.add_child(promo)
		return
	var list := _list(Vector2(32, 180), Vector2(940, 416))
	for item: Array in TIMED.get(page, ONCE.get(page, [])):
		_row(list, item[0], item[1], item[2], TIMED.has(page))


func _row(list: Control, title: String, note: String, price: int, timed: bool) -> void:
	var row := _box(list)
	var working := title in WORKING
	_label(row, title, Vector2(14, 10), 19, Color("ffd84a") if working else Color.WHITE)
	var owned: String = battle.pass_text(title)
	var info := note if working else note + "  (Coming soon)"
	_label(row, info if owned == "" else owned, Vector2(14, 44), 13, Color("9fb0c8") if owned == "" else Color("7dff8a"))
	for n in (PLANS.size() if timed else 1):
		var plan: Array = PLANS[n]
		var cost := roundi(price * plan[2]) if timed else price
		var text: String = ("%s\n%d" % [plan[0], cost]) if timed else str(cost)
		var can: bool = working and battle.diamonds >= cost and battle.passes.get(title, -1) != 0
		var button := _button(row, text, Rect2(480 + n * 144, 10, 138, 54), Color("2f8a4a") if can else Color("5a6072"))
		button.add_theme_font_size_override("font_size", 16)
		button.mouse_filter = MOUSE_FILTER_PASS
		button.disabled = not can
		button.modulate.a = 1.0 if can else 0.5
		button.pressed.connect(_buy.bind(title, cost, plan[1]))


func _buy(title: String, cost: int, days: int) -> void:
	if battle.diamonds < cost or battle.passes.get(title, -1) == 0:
		return
	battle.diamonds -= cost
	battle.add_pass(title, days)
	message = "Bought %s" % title
	_fill()
