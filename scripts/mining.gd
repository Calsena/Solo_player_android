# FILE: mining.gd
# PURPOSE: Jobs: NPC, mining/fishing/farming sa mga site (tap, lakad, gawa), level ng bawat job, at paglagay sa bag.
# DEPENDS: battle.gd, mine_data.gd, models.gd, graveyard.gd, item_data.gd, hud_style.gd, stamina.gd
# VERSION: v8 | 2026-12-31 | nasa loob ng castle na ang Blacksmith
extends Node3D

const MineData := preload("res://scripts/mine_data.gd")
const Models := preload("res://scripts/models.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const ItemData := preload("res://scripts/item_data.gd")
const HudStyle := preload("res://scripts/hud_style.gd")
const Stamina := preload("res://scripts/stamina.gd")
const JobAnim := preload("res://scripts/job_anim.gd")
const FishData := preload("res://scripts/fish_data.gd")
const HerbData := preload("res://scripts/herb_data.gd")
const CropData := preload("res://scripts/crop_data.gd")
const ToolData := preload("res://scripts/tool_data.gd")

const SHOW := 32.0  # metro: hanggang dito lang ginagawa ang mga node
const BUILD_STEP := 8  # node na ginagawa bawat refresh (iwas hitch)
const REACH := 1.3  # metro: ganito kalapit para makapagmina

var battle: Node
var stamina := Stamina.new()
var act := JobAnim.new()
var levels := {}  # job -> level
var xps := {}  # job -> xp
var tools := {"miner": 0, "fisher": 0}  # tier ng pinakamataas na pickaxe / rod
var used := {}  # key ng node -> oras (unix) kung kailan babalik
var grown := {}  # key ng taniman -> ilang beses nang naani (para mag-iba ang tubo)
var nodes := {}  # key -> {"node", "tier", "kind", "stand"}
var npcs := {}  # job -> {"node", "at"}
var goal := ""  # key ng node na pupuntahan o ginagawa; "" = wala
var talk := ""  # job ng NPC na pupuntahan; "" = wala
var approach := Vector3.INF
var progress := 0.0
var swing := 0.0
var wait := 0.0  # oras bago i-refresh ulit ang mga node
var bar: Label3D
var shapes := {}  # "uri_tier" -> hugis na kinokopya (iwas lag)
var signs := {}  # pangalan ng site -> karatula
var dialog: ColorRect


func _ready() -> void:
	add_child(stamina)
	add_child(act)


func load_state() -> void:
	stamina.load_state(battle.save)
	for key: String in MineData.JOBS:
		var prefix := "mine" if key == "miner" else key
		levels[key] = battle.save.get_value(battle.id, prefix + "_level", 1)
		xps[key] = battle.save.get_value(battle.id, prefix + "_xp", 0)
	for key: String in tools:
		tools[key] = battle.save.get_value(battle.id, key + "_tool", 0)
	used = battle.save.get_value("mine", "used", {}).duplicate()
	grown = battle.save.get_value("mine", "grown", {}).duplicate()
	var now := _now()
	for key in used.keys():
		if used[key] <= now:
			used.erase(key)


func store(save: ConfigFile) -> void:
	stamina.store(save)
	for key: String in MineData.JOBS:
		var prefix := "mine" if key == "miner" else key
		save.set_value(battle.id, prefix + "_level", levels[key])
		save.set_value(battle.id, prefix + "_xp", xps[key])
	for key: String in tools:
		save.set_value(battle.id, key + "_tool", tools[key])
	save.set_value("mine", "used", used)
	save.set_value("mine", "grown", grown)


# Iisang Stamina para sa 3 job; ang pinakamataas na job level ang batayan.
func _best_level() -> int:
	var best := 1
	for key: String in levels:
		best = maxi(best, levels[key])
	return best


func stamina_left() -> int:
	return maxi(stamina_most() - stamina.spent, 0)


func stamina_most() -> int:
	return stamina.most(_best_level()) + int(battle.bonus("endurance"))


func _tired(at: Vector3) -> void:
	battle._popup(at, "Not enough Stamina! Resets at midnight.", Color("ff9a3a"))


func busy() -> bool:
	return goal != "" or talk != ""


func _screen_gap(at: Vector2, point: Vector3) -> float:
	return at.distance_to(battle.camera.unproject_position(point))


# Pinindot ang screen: true kung NPC o node ang tinamaan.
func tap(at: Vector2) -> bool:
	for key: String in npcs:
		if _screen_gap(at, npcs[key].at + Vector3(0, 1.0, 0)) < 70.0:
			_go(npcs[key].at)
			talk = key
			return true
	var picked := ""
	var best := 60.0
	for key in nodes:
		var gap := _screen_gap(at, nodes[key].node.position + Vector3(0, 0.5, 0))
		if gap < best:
			best = gap
			picked = key
	if picked == "":
		return false
	var spot: Dictionary = nodes[picked]
	var owner_job: String = MineData.JOB_OF[spot.kind]
	var info: Dictionary = MineData.JOBS[owner_job]
	var need := MineData.need_level(spot.tier)
	if spot.kind != MineData.FISH and levels[owner_job] < need:
		battle._popup(spot.node.position, "Need %s Lv %d" % [info.verb, need], Color("ff9a3a"))
	elif owner_job == "miner" and spot.tier > tools.miner:
		battle._popup(spot.node.position, "Need %s" % ToolData.NAMES.miner[spot.tier], Color("ff9a3a"))
	elif stamina_left() < MineData.STAMINA[spot.kind]:
		_tired(spot.node.position)
	elif battle.hero.hp > 0:
		_go(spot.stand)
		goal = picked
	return true


# Lakad papunta sa NPC o node; tigil ang hunt at target.
func _go(to: Vector3) -> void:
	if battle.hero.hp <= 0:
		return
	cancel()
	battle.hunt.cancel()
	battle.target = null
	battle.tapped = null
	battle.pan = Vector3.ZERO
	approach = battle._bounded(to)
	battle.move_to = approach


func cancel() -> void:
	goal = ""
	talk = ""
	progress = 0.0
	swing = 0.0
	act.stop()
	if bar:
		bar.queue_free()
		bar = null


func _process(delta: float) -> void:
	if not battle.hero or battle.cinema:
		return
	wait -= delta
	if wait <= 0:
		wait = 0.5
		if not battle.indoors:
			_refresh_nodes()
		_show_jobs()
		_show_stamina()
	if goal != "":
		_work(delta)
	elif talk != "":
		_approach_npc()


# Bawat job: level at porsiyento ng XP sa loob ng bar.
func _show_jobs() -> void:
	for job: String in battle.job_bars:
		var ui: ProgressBar = battle.job_bars[job].bar
		var most: bool = levels[job] >= MineData.MAX_LEVEL
		var percent: int = 100 if most else int(xps[job] * 100.0 / MineData.need_xp(levels[job]))
		ui.value = percent
		battle.job_bars[job].text.text = "%s %d %s" % [battle.JOB_NAMES[job], levels[job], "MAX" if most else "%d%%" % percent]


func _show_stamina() -> void:
	var bar_ui: ProgressBar = battle.stamina_bar
	bar_ui.max_value = stamina_most()
	bar_ui.value = stamina_left()
	battle.stamina_text.text = "Stamina %d / %d%s" % [stamina_left(), stamina_most(), "" if stamina.synced else " (offline)"]


# Titigil kapag gumalaw sa iba, umatake, o may mob na humahabol sa hero.
func _interrupted() -> bool:
	if battle.hero.hp <= 0:
		return true
	if battle.controls.direction != Vector2.ZERO or battle.controls.attacking:
		return true
	if battle.target != null or battle.tapped != null:
		return true
	if battle.move_to != Vector3.INF and battle.move_to != approach:
		return true
	return battle.mobs.any(func(mob): return mob.angry and mob.foe == "hero" and mob.hp > 0)


func _approach_npc() -> void:
	if _interrupted() or not npcs.has(talk):
		cancel()
	elif battle.hero.position.distance_to(npcs[talk].at) <= 2.2:
		battle.move_to = Vector3.INF
		battle.hero.face(npcs[talk].at)
		var who := talk
		cancel()
		_open_dialog(who)
	elif battle.move_to == Vector3.INF:  # huminto bago nakarating
		cancel()


func _work(delta: float) -> void:
	if _interrupted() or not nodes.has(goal):
		cancel()
		return
	var spot: Dictionary = nodes[goal]
	var at: Vector3 = spot.node.position
	var reach := 0.5 if spot.kind == MineData.FISH else REACH
	if battle.hero.position.distance_to(spot.stand) > reach:
		if battle.move_to == Vector3.INF:  # huminto bago nakarating
			cancel()
		return
	battle.move_to = Vector3.INF
	battle.hero.face(at)
	if not act.on:
		act.tier = tools.miner
		act.start(battle.hero, MineData.JOB_OF[spot.kind], at)
	swing -= delta
	if swing <= 0:
		swing = 1.0
		if spot.kind != MineData.FISH:
			act.strike()
		spot.node.scale = Vector3(1.15, 0.85, 1.15)
		spot.node.create_tween().tween_property(spot.node, "scale", Vector3.ONE, 0.25)
	progress += delta
	if not bar:
		bar = _text(self, "", 64, Color("ffd84a"))
	bar.position = battle.hero.position + Vector3(0, 2.6, 0)
	var seconds: float = MineData.SECONDS[spot.kind]
	if spot.kind != MineData.CROP and has_skill(MineData.JOB_OF[spot.kind], 0):  # Quick Swing / Quick Cast
		seconds *= 0.75
	var filled := clampi(int(progress / seconds * 10), 0, 10)
	var job: String = MineData.JOB_OF[spot.kind]
	bar.text = "%s Lv %d\n%s%s" % [MineData.JOBS[job].verb, levels[job], "■".repeat(filled), "□".repeat(10 - filled)]
	if progress >= seconds:
		_finish(spot)


func _finish(spot: Dictionary) -> void:
	var kind: int = spot.kind
	var job: String = MineData.JOB_OF[kind]
	# Ang isda ay galing sa mga tier na kaya na ng Fishing Lv.
	var tier: int = _catch_tier() if kind == MineData.FISH else spot.tier
	if kind == MineData.FISH and has_skill(job, 2):  # Rare Lure: dalawang subok, mas mataas ang kukunin
		tier = maxi(tier, _catch_tier())
	var item: String = MineData.TIERS[tier][kind + 1][0]
	if kind == MineData.FISH and randf() >= FishData.MAIN_CHANCE:
		item = FishData.FISH[tier].pick_random()
	elif goal.contains("_Herb Garden_"):
		item = HerbData.HERBS[tier].pick_random()
	elif kind == MineData.CROP:
		item = spot.crop
	var at: Vector3 = battle.hero.position
	var count := randi_range(MineData.COUNT[kind][0], MineData.COUNT[kind][1])
	if kind == MineData.CROP:
		if has_skill(job, 1):  # Bountiful Harvest
			count += 1
		if has_skill(job, 2) and randf() < 0.1:  # Golden Seed
			count *= 3
	elif has_skill(job, 1) and randf() < 0.25:  # Lucky Strike / Double Catch
		count *= 2
	if randf() < battle.bonus("gather"):  # gear set
		count += 1
	var got: int = battle.add_item(item, count)
	if got == 0:
		battle._popup(at, "%s bag full!" % ItemData.BAG_TYPES[ItemData.bag_of(item)].label, Color("ff6b5e"))
		cancel()
		return
	battle._popup(at, "+%d %s" % [got, item], Color("8fe0ff"))
	stamina.spend(MineData.STAMINA[kind])
	if kind == MineData.ORE and randf() < MineData.STONE_CHANCE * (2.0 if has_skill(job, 2) else 1.0) and battle.add_item("Upgrade Stone", 1):
		battle._popup(at + Vector3(0, 0.5, 0), "+1 Upgrade Stone", Color("ffd84a"))
	var leveled := _gain(job, MineData.xp_of(tier, kind), at)
	if kind == MineData.FISH:  # tuloy-tuloy ang pangingisda
		progress = 0.0
		act.strike()  # hatak ng huli
		if stamina_left() < MineData.STAMINA[kind]:
			_tired(at + Vector3(0, 1.5, 0))
			cancel()
	else:
		var regrow: int = MineData.RESPAWN[kind]
		if kind == MineData.CROP and has_skill(job, 0):  # Green Thumb
			regrow /= 2
		used[goal] = _now() + regrow
		if spot.get("crop", "") != "":  # iba na ang susunod na tutubo
			grown[goal] = grown.get(goal, 0) + 1
			while _crop(goal, spot.tier) == spot.crop:
				grown[goal] += 1
		spot.node.queue_free()
		nodes.erase(goal)
		cancel()
		wait = 0.0
	if leveled:
		_clear_nodes()  # para ma-update ang mga label
		wait = 0.0
	battle._store()


func _gain(job: String, amount: int, at: Vector3) -> bool:
	if levels[job] >= MineData.MAX_LEVEL:
		return false
	var before: int = levels[job]
	xps[job] += amount
	while levels[job] < MineData.MAX_LEVEL and xps[job] >= MineData.need_xp(levels[job]):
		xps[job] -= MineData.need_xp(levels[job])
		levels[job] += 1
		battle._popup(at + Vector3(0, 1.0, 0), "%s Lv %d!" % [MineData.JOBS[job].verb.to_upper(), levels[job]], Color("7dff8a"))
		for skill: Array in MineData.SKILLS[job]:
			if skill[0] == levels[job]:
				battle._popup(at + Vector3(0, 1.5, 0), "NEW SKILL: %s" % skill[1], Color("8fe0ff"))
	if levels[job] == MineData.MAX_LEVEL:
		xps[job] = 0
	return levels[job] != before


# Bukas na ba ang ika-n na skill (0-2) ng job na ito?
func has_skill(job: String, n: int) -> bool:
	return levels[job] >= MineData.SKILLS[job][n][0]


func _catch_tier() -> int:
	var open := 1
	var most := mini(MineData.continent_tier(battle.continent) + 2, MineData.TIERS.size())
	while open < most and MineData.need_level(open) <= levels.fisher and open <= tools.fisher:
		open += 1
	var total := 0
	for i in open:
		total += MineData.WEIGHTS[i]
	var pick := randi_range(1, total)
	for i in open:
		pick -= MineData.WEIGHTS[i]
		if pick <= 0:
			return i
	return 0


# Kausap ang NPC: ipinapakita ang level at mga skill ng job niya.
func _open_dialog(who: String) -> void:
	_close_dialog()
	var info: Dictionary = MineData.JOBS[who]
	dialog = ColorRect.new()  # harang para hindi mapindot ang nasa likod
	dialog.color = Color(0, 0, 0, 0.5)
	dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dialog.theme = HudStyle.theme()
	battle.ui.add_child(dialog)
	var window := Panel.new()
	window.size = Vector2(560, 440)
	window.position = (get_viewport().get_visible_rect().size - window.size) / 2
	var style := StyleBoxFlat.new()
	style.bg_color = Color("18263d")
	style.border_color = Color("d9c08a")
	style.set_border_width_all(3)
	style.set_corner_radius_all(20)
	window.add_theme_stylebox_override("panel", style)
	dialog.add_child(window)
	var lines := [["%s NPC" % info.title, 32, Color("d9c08a")], [info.about, 20, Color.WHITE],
		["%s Lv %d" % [info.verb, levels[who]], 22, Color("7dff8a")], ["XP %d / %d" % [xps[who], MineData.need_xp(levels[who])], 18, Color("9fb0c8")]]
	var y := 24.0
	for entry: Array in lines:
		var label := Label.new()
		label.text = entry[0]
		label.position = Vector2(24, y)
		label.size = Vector2(512, 40)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", entry[1])
		label.add_theme_color_override("font_color", entry[2])
		window.add_child(label)
		y += 40
	for skill: Array in MineData.SKILLS[who]:
		var open: bool = levels[who] >= skill[0]
		var line := Label.new()
		line.text = "Lv %d  %s: %s" % [skill[0], skill[1], skill[2]]
		line.position = Vector2(24, y + 6)
		line.size = Vector2(512, 28)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.add_theme_font_size_override("font_size", 17)
		line.add_theme_color_override("font_color", Color("7dff8a") if open else Color("6d7488"))
		window.add_child(line)
		y += 30
	var close := Rect2(165, 350, 230, 62)
	if ToolData.has_tool(who):
		var next: int = tools[who] + 1
		var held := Label.new()
		held.text = "Tool: %s%s" % [ToolData.NAMES[who][tools[who]], "" if next < ToolData.NAMES[who].size() else " (best)"]
		held.position = Vector2(24, y + 8)
		held.size = Vector2(512, 28)
		held.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		held.add_theme_font_size_override("font_size", 19)
		held.add_theme_color_override("font_color", Color("ffd84a"))
		window.add_child(held)
		if next < ToolData.NAMES[who].size():
			var need := MineData.need_level(next)
			var price: int = ToolData.PRICES[next]
			var text := "%s  %dg" % [ToolData.NAMES[who][next], price]
			if levels[who] < need:
				text = "%s  (Lv %d)" % [ToolData.NAMES[who][next], need]
			var buy := _dialog_button(window, "Buy " + text, Rect2(24, 350, 372, 62), Color("3f7a4a"))
			buy.add_theme_font_size_override("font_size", 19)
			buy.disabled = levels[who] < need or battle.gold < price
			buy.pressed.connect(_buy_tool.bind(who))
			close = Rect2(410, 350, 126, 62)
	_dialog_button(window, "Close", close, Color("a8473f")).pressed.connect(_close_dialog)


# Bili ng susunod na pickaxe o rod sa NPC.
func _buy_tool(who: String) -> void:
	var next: int = tools[who] + 1
	var price: int = ToolData.PRICES[next]
	if levels[who] < MineData.need_level(next) or battle.gold < price:
		return
	battle.gold -= price
	tools[who] = next
	battle._store()
	_clear_nodes()  # para ma-update ang mga label
	wait = 0.0
	_open_dialog(who)


func _dialog_button(parent: Control, text: String, rect: Rect2, tint: Color) -> Button:
	var button := Button.new()
	button.text = text
	button.position = rect.position
	button.size = rect.size
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 24)
	HudStyle.paint(button, tint)
	parent.add_child(button)
	return button


func _close_dialog() -> void:
	if dialog:
		dialog.queue_free()
		dialog = null


func _now() -> int:
	return int(Time.get_unix_time_from_system())


func _clear_nodes() -> void:
	for key in nodes:
		nodes[key].node.queue_free()
	nodes = {}


# Ang puwesto at laman ng bawat node ay laging pareho (galing sa seed), kaya walang kailangang i-save.
func _refresh_nodes() -> void:
	var center: Vector3 = battle.hero.position
	var now := _now()
	var keep := {}
	var rng := RandomNumberGenerator.new()
	var built := 0
	for site: Dictionary in MineData.sites(battle.half, battle.castle, battle.grave, battle.continent, battle.world):
		var near: bool = center.distance_to(site.at) < SHOW + site.radius
		_sign(site, near)
		if not near:
			continue
		var pond: bool = site.kind == MineData.FISH
		var count := int(site.nodes)
		for n in count:
			var key := "%d_%d_%s_%d" % [battle.world, battle.continent, site.name, n]
			if used.get(key, 0) > now:
				continue
			rng.seed = hash(key)
			# pantay na kalat sa loob ng bilog (paikot na parang sunflower); ang pangisdaan ay paikot sa gilid ng tubig
			var spread: float = MineData.POND - 0.8 if pond else site.radius * sqrt((n + 1.0) / count)
			var turn := TAU * n / count if pond else n * 2.4 + rng.randf_range(-0.2, 0.2)
			var way := Vector3(cos(turn), 0, sin(turn))
			var at: Vector3 = site.at + way * spread
			var stand: Vector3 = site.at + way * (MineData.POND + 1.0) if pond else at
			var tier := _tier(rng, n)
			if center.distance_to(at) > SHOW or not _free_ground(at):
				continue
			keep[key] = true
			if not nodes.has(key) and built < BUILD_STEP:
				built += 1
				var herbs: bool = site.name == "Herb Garden"
				var crop := _crop(key, tier) if site.kind == MineData.CROP and not herbs else ""
				nodes[key] = _build(at, tier, site.kind, herbs, crop)
				nodes[key].stand = stand
	for key in nodes.keys():
		if not keep.has(key) and key != goal:
			nodes[key].node.queue_free()
			nodes.erase(key)


# Pangalan sa gitna ng site, at sa Continent 1: ang NPC sa bungad (at ang tubig ng pangisdaan).
func _sign(site: Dictionary, shown: bool) -> void:
	if not shown:
		if signs.has(site.name):
			signs[site.name].queue_free()
			signs.erase(site.name)
			if site.job and npcs.has(site.job):
				npcs[site.job].node.queue_free()
				npcs.erase(site.job)
		return
	if signs.has(site.name):
		return
	var root := Node3D.new()
	add_child(root)
	signs[site.name] = root
	var label := _text(root, site.name.to_upper(), 96, site.color)
	label.position = site.at + Vector3(0, 4.0, 0)
	if site.kind == MineData.FISH:
		var water := CylinderMesh.new()
		water.top_radius = MineData.POND
		water.bottom_radius = MineData.POND
		water.height = 0.06
		Models.part(root, water, Color("2f7fc0"), site.at + Vector3(0, 0.04, 0))
	if site.job:
		var info: Dictionary = MineData.JOBS[site.job]
		var npc: Node3D = Models.make(info.model)
		npc.position = site.npc
		npc.rotation.y = atan2(-site.npc.x, -site.npc.z)  # paharap sa simula
		add_child(npc)
		if npc.has_meta("anim"):
			var anim: AnimationPlayer = npc.get_meta("anim")
			if anim.has_animation("Idle_4"):
				anim.play("Idle_4")
		var tag := _text(root, "%s NPC\nTap to talk" % info.title, 48, Color(info.color))
		tag.position = site.npc + Vector3(0, 2.5, 0)
		npcs[site.job] = {"node": npc, "at": site.npc}


# Ang tumutubo sa taniman: nakadepende sa puwesto at sa bilang ng naani na. Hati-hati ang
# 49 na pananim ng tier sa mga kontinenteng may ganoong tier.
func _crop(key: String, tier: int) -> String:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%s_%d" % [key, grown.get(key, 0)])
	if rng.randf() < CropData.MAIN_CHANCE:
		return MineData.TIERS[tier][MineData.CROP + 1][0]
	var homes := range(33).filter(func(c): return MineData.continent_tier(c) == tier)
	var part: int = homes.find(battle.continent)
	if part < 0:
		part = int(battle.continent) % homes.size()
	var pool: Array = CropData.CROPS[tier]
	var mine := range(part, pool.size(), homes.size())
	return pool[mine[rng.randi_range(0, mine.size() - 1)]]


# Unang 3 node: isang tier pababa (para sa baguhan); sunod na 2: tier ng kontinente; ang iba ay 25% mas mababa, 15% mas mataas.
func _tier(rng: RandomNumberGenerator, n: int) -> int:
	var base := MineData.continent_tier(battle.continent)
	var step := -1 if n < 3 else 0
	if n >= 5:
		var roll := rng.randf()
		step = -1 if roll < 0.25 else (1 if roll > 0.85 else 0)
	return clampi(base + step, 0, MineData.TIERS.size() - 1)


# Hindi sa labas ng mapa, daan, kastilyo, o graveyard.
func _free_ground(at: Vector3) -> bool:
	var half: Vector2 = battle.half
	if absf(at.x) > half.x - 1 or absf(at.z) > half.y - 1 or absf(at.x) < 3 or absf(at.z) < 3:
		return false
	if battle.castle.has_area() and battle.castle.grow(3).has_point(Vector2(at.x, at.z)):
		return false
	return not Graveyard.inside(battle, at)


# Basic shapes muna: bato na may tipak ng ore, kumpol ng kristal, o ugat ng gem.
func _build(at: Vector3, tier: int, kind: int, herbs := false, crop := "") -> Dictionary:
	if kind == MineData.FISH:
		tier = 0
	var key := "%d_%d" % [kind, tier]
	if not shapes.has(key):
		shapes[key] = _shape(tier, kind)
	var root: Node3D = shapes[key].duplicate()  # iisang mesh at material sa lahat ng kopya
	root.position = at
	add_child(root)
	if kind != MineData.FISH:
		var info: Array = MineData.TIERS[tier][kind + 1]
		var color := Color(info[1])
		var need := MineData.need_level(tier)
		var owner_job: String = MineData.JOB_OF[kind]
		var open: bool = levels[owner_job] >= need
		var lock := "" if open else "\n%s Lv %d" % [MineData.JOBS[owner_job].verb, need]
		if open and owner_job == "miner" and tier > tools.miner:
			open = false
			lock = "\nNeed %s" % ToolData.NAMES.miner[tier]
		var text := "%s%s" % ["Herbs (%s)" % MineData.TIERS[tier][0] if herbs else (crop if crop else info[0]), lock]
		var label := _text(root, text, 40, color if open else Color("8a8f9c"))
		label.position = Vector3(0, 1.45, 0)
	return {"node": root, "tier": tier, "kind": kind, "stand": at, "crop": crop}


func _shape(tier: int, kind: int) -> Node3D:
	var info: Array = MineData.TIERS[tier][kind + 1]
	var color := Color(info[1])
	var root := Node3D.new()
	if kind == MineData.FISH:  # alon sa tubig
		var ring := TorusMesh.new()
		ring.inner_radius = 0.35
		ring.outer_radius = 0.45
		Models.part(root, ring, Color("cfeeff"), Vector3(0, 0.1, 0))
		return root
	var crop := kind == MineData.CROP
	if crop:  # lupang taniman, halaman, at bunga
		Models.part(root, Models.box(Vector3(1.3, 0.12, 1.3)), Color("6a4a2a"), Vector3(0, 0.06, 0))
		Models.part(root, Models.box(Vector3(0.5, 0.5, 0.5)), Color("3f9a3f"), Vector3(0, 0.36, 0), Vector3(0, 45, 0))
		for side: Vector3 in [Vector3(-0.28, 0.5, 0.18), Vector3(0.28, 0.55, 0.05), Vector3(0.02, 0.7, -0.2)]:
			var fruit := SphereMesh.new()
			fruit.radius = 0.14
			fruit.height = 0.28
			Models.part(root, fruit, color, side)
	var rock := Color("6d6f7a") if kind != MineData.GEM else Color("3a3448")
	if not crop:
		Models.part(root, Models.box(Vector3(1.0, 0.55, 0.9)), rock, Vector3(0, 0.25, 0), Vector3(0, 25, 6))
		Models.part(root, Models.box(Vector3(0.6, 0.6, 0.6)), rock.darkened(0.15), Vector3(0.3, 0.35, -0.2), Vector3(12, 40, 0))
	for spot: Vector3 in ([] if crop else [Vector3(-0.3, 0.6, 0.2), Vector3(0.1, 0.72, -0.05), Vector3(0.4, 0.65, 0.15)]):
		if kind == MineData.CRYSTAL:
			var prism := CylinderMesh.new()
			prism.top_radius = 0.0
			prism.bottom_radius = 0.14
			prism.height = 0.7
			prism.radial_segments = 6
			Models.part(root, prism, color, spot + Vector3(0, 0.2, 0), Vector3(spot.z * 60, 0, -spot.x * 50))
		elif kind == MineData.GEM:
			var gem := SphereMesh.new()
			gem.radius = 0.16
			gem.height = 0.32
			gem.radial_segments = 6
			gem.rings = 2
			Models.part(root, gem, color, spot)
		else:
			Models.part(root, Models.box(Vector3(0.22, 0.2, 0.22)), color, spot, Vector3(30, 45, 20))
	for part in root.get_children():
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return root


func _exit_tree() -> void:
	for shape: Node3D in shapes.values():
		shape.free()
	shapes.clear()


func _text(parent: Node3D, text: String, font_size: int, color: Color) -> Label3D:
	var label := Label3D.new()
	label.text = text
	label.font_size = font_size
	label.outline_size = font_size / 4
	label.modulate = color
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	parent.add_child(label)
	return label
