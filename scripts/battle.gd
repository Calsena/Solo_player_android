extends Node3D

const HeroSelect := preload("res://scripts/hero_select.gd")
const Unit := preload("res://scripts/unit.gd")
const HudPortrait := preload("res://scripts/hud_portrait.gd")
const Settings := preload("res://scripts/settings.gd")
const Shop := preload("res://scripts/shop.gd")
const Decor := preload("res://scripts/decor.gd")
const Loading := preload("res://scripts/loading.gd")
const Portals := preload("res://scripts/portals.gd")
const Obstacles := preload("res://scripts/obstacles.gd")
const Lens := preload("res://scripts/lens.gd")
var obstacles := Obstacles.new()  # banggaan at panakip
var portals: Node3D
var arrive_pos := []  # puwesto pagdating galing sa portal
var exits := {}  # katabing kontinente sa N/S/W/E; walang laman = lahat ng daan
const HudStyle := preload("res://scripts/hud_style.gd")
const Minimap := preload("res://scripts/minimap.gd")
const MobList := preload("res://scripts/mob_list.gd")
const TargetFrame := preload("res://scripts/target_frame.gd")
const StatusRow := preload("res://scripts/status_row.gd")
const PlayerAttack := preload("res://scripts/player_attack.gd")
const Mob := preload("res://scripts/mobs/mob.gd")
const CASTLE_SCALE := 1.6
const CASTLE_PORTAL := 9.0  # taas ng portal papasok sa castle
const BIG_HALF := Vector2(2500, 2500)  # lahat ng kontinente: 5 km x 5 km (1 unit = 1 metro)
const GROUND_VIEW := 200.0  # kalahati ng lupang iginuguhit sa malaking mapa
const CHUNK := 40.0  # laki ng bawat piraso ng palamuti sa malaking mapa
const CAM := Vector3(0, 13.65, 18.9)  # naka-zoom out para mas malawak ang tanaw
const FOCUS_CAM := Vector3(0, 3.9, 6.6)  # malapit na tanaw, parehong anggulo ng camera
const ZOOM_MIN := 70  # porsiyento; mas mababa = mas malayo ang camera
const ZOOM_MAX := 160
const ZOOM_STEP := 10
const PAN_LIMIT := 15.0  # metro na puwedeng ilayo ng camera sa hero
const DRAG_START := 16.0  # pixel bago ituring na drag ang pindot
const Controls := preload("res://scripts/controls.gd")
const MobData := preload("res://scripts/mob_data.gd")
const MobRoster := preload("res://scripts/mob_roster.gd")
const WorldData := preload("res://scripts/world_data.gd")
const WorldMap := preload("res://scripts/world_map.gd")
const TacticalMap := preload("res://scripts/tactical_map.gd")
const WorldSelect := preload("res://scripts/world_select.gd")
const ItemData := preload("res://scripts/item_data.gd")
const Equipment := preload("res://scripts/equipment.gd")
const OfflineGain := preload("res://scripts/offline_gain.gd")
const Graveyard := preload("res://scripts/graveyard.gd")
const Loot := preload("res://scripts/loot.gd")
const StatData := preload("res://scripts/stat_data.gd")
const Hunt := preload("res://scripts/hunt.gd")
const Pet := preload("res://scripts/pet.gd")
const PetFrame := preload("res://scripts/pet_frame.gd")
const PetBag := preload("res://scripts/pet_bag.gd")
const PetSkills := preload("res://scripts/pet_skills.gd")
const PlayerSkills := preload("res://scripts/player_skills.gd")
const Tame := preload("res://scripts/tame.gd")
const MobSkills := preload("res://scripts/mob_skills.gd")
const FoodData := preload("res://scripts/food_data.gd")
const Mining := preload("res://scripts/mining.gd")
const CastleHall := preload("res://scripts/castle_hall.gd")
const CastleMap := preload("res://scripts/castle_map.gd")
const Gear := preload("res://scripts/gear.gd")
const Enchant := preload("res://scripts/enchant.gd")
const GearSets := preload("res://scripts/gear_sets.gd")
const CharmData := preload("res://scripts/charm_data.gd")
const MobDrops := preload("res://scripts/mob_drops.gd")
const RareData := preload("res://scripts/rare_data.gd")
const Potions := preload("res://scripts/potions.gd")
const SlideHandle := preload("res://scripts/slide_handle.gd")
const Skills := preload("res://scripts/skills.gd")
const SkillData := preload("res://scripts/skill_data.gd")
const SkillBook := preload("res://scripts/skill_book.gd")
const Bosses := preload("res://scripts/bosses.gd")
const RespawnClock := preload("res://scripts/respawn_clock.gd")
const BattleStatus := preload("res://scripts/battle_status.gd")
const NEAR := 40.0  # metro: ang mga mob na nakapaligid at kalaban ng Auto Battle
const SIGHT := 300.0  # metro: abot ng mga mob sa mapa at minimap
const NEAR_MOBS := 20  # ilan ang laging nakapaligid (dating 8)
const FAR_MOBS := 80  # dagdag na mob sa pagitan ng NEAR at SIGHT
const DRAWN := 100.0  # metro: lampas dito, hindi na iginuguhit sa 3D
const RADII := [50, 100, 200, 300]  # pagpipiliang View Radius sa Settings
const PET_RANGES := [100, 200, 300]  # metro: pagpipiliang aggro ng pet; una ang default
const QUALITY_NAMES := ["Low", "Medium", "High"]
const RENDER_SCALE := [0.5, 0.75, 1.0]  # resolution ng 3D lang; malinaw pa rin ang UI
const SAVE_EVERY := 5.0  # segundo ng auto save; may sariling save pa rin ang bawat kilos
const MOB_RESPAWN := [15.0, 28.0]  # segundo bago bumalik ang karaniwang mob (random sa pagitan)
const MINI_RESPAWN := 10.0  # mini boss ng zone 9; hiwalay sa karaniwang mob

# range = abot ng atake, splash = radius ng AoE
const STYLES := {
	"squire": {"stat": "STR", "range": 1.3, "splash": 0.0},
	"apprentice": {"stat": "INT", "range": 3.5, "splash": 1.8},
	"scout": {"stat": "DEX", "range": 4.5, "splash": 0.0},
	"acolyte": {"stat": "INT", "range": 3.0, "splash": 0.0},
	"thief": {"stat": "DEX", "range": 1.3, "splash": 0.0},
	"fighter": {"stat": "STR", "range": 1.3, "splash": 0.0},
	"summoner": {"stat": "INT", "range": 4.0, "splash": 0.0},
}

var save := ConfigFile.new()
var id := ""
var hero_name := ""
var level := 1
var world := 0
var continent := 0  # sa Earth lang
var half := Vector2(22, 16)  # kalahati ng laki ng nalalakaran
var castle := Rect2()  # x,z na hindi madadaanan; walang laman kung walang kastilyo
var chunks := {}  # Vector2i -> Node3D, palamuti na malapit lang sa hero
var chunk_at := Vector2i.MAX
const CHUNKS_PER_FRAME := 2  # dami ng piraso na binubuo bawat frame (iwas-lag)
var chunk_queue: Array[Vector2i] = []  # mga pirasong bubuuin pa, pinakamalapit muna
var chunk_total := 1  # para sa loading bar
var decor: RefCounted  # puno, bato, campsite, atbp. ng bawat piraso
var floor_nodes: Array[Node3D] = []  # lupa, daan pahalang, daan pababa
var road_span := Vector2.ZERO  # kalahating haba ng iginuguhit na daan
var equip := {}  # slot -> pangalan ng gamit
const WEAR_HITS := 50
const DEATH_WEAR := 10  # bawas sa lahat ng suot kapag natumba
var wear_count := [0, 0]  # [tama, atake]
var passes := {}  # binili sa Diamond Shop: pangalan -> unix na tapos; 0 = permanent
var blocked_note := 0.0  # para hindi sunod-sunod ang paalala ng Auto Hunt
var worn := {}  # slot -> {"lv", "ref"} ng suot na gear; wala = Lv 1 +0
var bag := []
var loot := {}  # potions at materials mula sa chest: pangalan -> bilang
var bags := {}  # uri ng bag -> capacity ng bawat slot
var pending_loot: Array = []  # drop na hindi pa nakukuha
var xp := 0
var added := {}  # stat points na nailagay: "STR" -> bilang
var auto_stats := false  # Auto Add ng points
var derived := {}  # pen, def, bilis, CDR (stat_data.gd)
var gold := 0
var bag_stock := {}  # laki -> ilang bag ang hindi nakakabit
var diamonds := 0  # palabas lang muna: sa server ito manggagaling, hindi sa save file
var gold_text: Label
var diamond_text: Label
var hero: Unit
var player_attack := PlayerAttack.new(self)
var hunt := Hunt.new(self)  # piniling uri ng mob
var bosses := Bosses.new(self)  # mini, medium, big boss ng kontinente
var pet := Pet.new()
var target: Unit
var mobs: Array[Unit] = []
var respawns: Array = []  # napatay na mob na hinihintay: {clock, left, script, data, level}
var auto := true
var pet_auto := false  # OFF = tumutulong lang sa target ng hero
var defend := true  # kusang lalabanan ang umaatake
var spawn_timer := 0.0
var down_timer := 0.0
var grave := Vector3.INF  # graveyard ng kontinente; Earth lang
var tp_spot := Vector3.INF  # location para sa Teleport Scroll; itinatakda sa tactical map
var cinema: Node  # cinematic ng pagbangon; null kung wala
var focus := Vector3.INF  # puntong tinututukan ng camera sa ritwal; INF kung wala
var save_timer := 0.0
var last_saved := ""  # laman ng huling isinulat na save
var clock := 0.0
var camera: Camera3D
var zoom := 100
var pet_follow := false  # Pet Follow: sumunod lang, huwag umatake
var food := {}  # uri ("Basic"/"PVE"/"PVP") -> {name, key, value, until}
var pet_skill_auto := [false, false, false]  # AUTO ng active skill sa slot 7, 8, at ultimate
var player_skill_auto := []  # AUTO ng 30 player slot (3 tab x 10), naka-ON sa simula
var view_radius := 300  # metro: abot ng mob sa laban, minimap, listahan, at map
var quality := 2  # index sa QUALITY_NAMES
var sun: DirectionalLight3D
var pan := Vector3.ZERO  # layo ng camera sa hero dahil sa drag
var press_at := Vector2.INF  # simula ng pindot sa mapa
var dragging := false
var enemy_frame: TargetFrame  # target ng player
var pet_target_frame: TargetFrame  # target ng pet
var bled_at := Vector3.ZERO  # para malaman kung gumagalaw habang may bleed
var tonics := {}  # aktibong PVE potion: slot ("immune"/"attack"/"guard"/"regen"/"shield"/"focus") -> {name, until}
var hero_status := StatusRow.new()  # buff at debuff ng character
var pet_status := StatusRow.new()  # buff at debuff ng pet
var tame := Tame.new()
var mining := Mining.new()
var indoors := false  # nasa loob ng castle
var hall: CastleHall
var gate_goal := false  # papunta sa pinto ng castle
var ui := CanvasLayer.new()
var status := BattleStatus.new()  # icon sa itaas ng hero: nasa laban o nakalaya na
var controls := Controls.new()
var portrait: HudPortrait
var points_mark := Control.new()  # "!" sa character kapag may stat points pa
var sp := 100.0
var sp_bar: ProgressBar
var tapped: Unit
var locked: Unit  # target lock ng player
var at_grave := false  # nasa loob ng safe zone noong huling frame
var pet_protect := true  # ipagtanggol ng pet ang player
var skills := Skills.new(self)  # natutunang skill at mga slot
var panel_hidden := {}  # "pet", "needs", "skills" -> true kapag naka-slide patago
var pet_range := 100  # metro: aggro ng Auto Attack ng pet
var potion_presets := []  # 3 preset ng Necessities; "" = walang laman
var potion_auto_presets := []
var potion_preset := 0
var potion_slots := []  # ang aktibong preset (iisang array, hindi kopya)
var potion_auto := []
var potion_at := {"HP Potion": 30, "SP Potion": 30}  # porsiyento: AUTO kapag ganito na o mas mababa
var lock_rings: Array[MeshInstance3D] = []  # [player, pet]
var move_to := Vector3.INF
var new_area := false  # pumili ng ibang area: huwag i-save ang lumang puwesto
var marker: MeshInstance3D
var title: Label
var stamina_bar: ProgressBar
var stamina_text: Label
var job_bars := {}  # job -> {"bar", "text"}: level at XP %, sa ilalim ng mga bar
var hp_bar: ProgressBar
var xp_bar: ProgressBar


func _ready() -> void:
	save.load(HeroSelect.save_path())
	id = save.get_value("player", "hero", "squire")
	hero_name = save.get_value("player", "name", "Hero")
	level = save.get_value(id, "level", 1)
	xp = save.get_value(id, "xp", 0)
	gold = save.get_value("player", "gold", 0)
	passes = save.get_value("player", "passes", {}).duplicate()
	world = clampi(save.get_value("player", "world", 0), 0, WorldData.WORLDS.size() - 1)
	continent = clampi(save.get_value("player", "continent", 0), 0, WorldData.CONTINENTS - 1)
	level = mini(level, WorldData.MAX_LEVEL)
	if level == WorldData.MAX_LEVEL:
		xp = 0
	xp = mini(xp, _need_xp() - 1)  # XP mula sa dating curve: hindi biglang tatalon ang level
	added = save.get_value(id, "added", {}).duplicate()
	auto_stats = save.get_value(id, "auto_stats", false)
	if auto_stats:
		StatData.auto_add(id, level, added)
	derived = StatData.derive(id, added)
	if not WorldData.is_open(world):  # tapos na ang event habang wala ang player
		world = 0
		save.set_value("player", "world", world)
	var place := WorldData.place(world, continent)
	auto = save.get_value("settings", "auto", true)
	pet_auto = save.get_value("settings", "pet_auto", false)
	pet_protect = save.get_value("settings", "pet_protect", true)
	pet_follow = save.get_value("settings", "pet_follow", false)
	pet_skill_auto = save.get_value("settings", "pet_skill_auto", [false, false]).duplicate()
	food = save.get_value(id, "foods", {}).duplicate(true)
	tonics = save.get_value(id, "tonics", {}).duplicate(true)
	pet_skill_auto.resize(3)
	pet_skill_auto = pet_skill_auto.map(func(on): return on is bool and on)
	var all_on := []
	all_on.resize(PlayerSkills.SLOTS * PlayerSkills.TABS)
	all_on.fill(true)
	player_skill_auto = save.get_value("settings", "player_skill_auto", all_on).duplicate()
	defend = save.get_value("settings", "defend", true)
	panel_hidden = save.get_value("settings", "panel_hidden", {}).duplicate()
	pet_range = save.get_value("settings", "pet_range", PET_RANGES[0])
	if not pet_range in PET_RANGES:
		pet_range = PET_RANGES[0]
	_load_presets(save)
	potion_at.merge(save.get_value("settings", "potion_at", {}), true)
	skills.load_data(save.get_value(id, "skills", {}))
	skills.check(level)
	zoom = clampi(save.get_value("settings", "zoom", 100), ZOOM_MIN, ZOOM_MAX)
	hunt.kind = save.get_value("player", "hunt", "")
	pet.load_data(save.get_value(id, "pet", {}))
	equip = save.get_value(id, "equip", ItemData.STARTING[id]).duplicate()
	worn = save.get_value(id, "worn", {}).duplicate(true)
	bag = save.get_value(id, "bag", []).duplicate(true)
	_one_elemental()
	loot = save.get_value(id, "loot", {}).duplicate()
	bags = save.get_value(id, "bag_slots", ItemData.starting_bags()).duplicate(true)
	if not save.has_section_key(id, "bag_stock"):
		bags.other[0] = maxi(bags.other[0], ItemData.OTHER_BAG)  # lumang save: palakihin
	bag_stock = save.get_value(id, "bag_stock", {}).duplicate()
	for size: int in pet.spare.values():  # tinanggal na bag ng pet: sa imbakan na
		bag_stock[size] = bag_stock.get(size, 0) + 1
	pet.spare = {}
	# Tinanggal na ang Golden Aura; nililinis ito sa mga lumang save.
	# Golden Aura lang ang burahin; nananatili ang mga Aura na galing sa boss.
	if equip.get("aura", "") == "Golden Aura":
		equip.erase("aura")
	bag = bag.filter(func(entry): return entry.name != "Golden Aura")
	mining.battle = self
	mining.load_state()  # maaga para hindi ma-overwrite ng unang _store

	camera = Camera3D.new()
	camera.fov = 45
	add_child(camera)
	camera.look_at_from_position(Vector3(0, 13.65, 22.05), Vector3(0, 0.63, 0))
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	view_radius = save.get_value("settings", "view_radius", int(SIGHT))
	if not view_radius in RADII:
		view_radius = int(SIGHT)
	_apply_quality(save.get_value("settings", "quality", 2))
	sun.light_energy = 0.7
	add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(place.sky)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.25
	add_child(env)
	indoors = world == 0 and WorldData.has_castle(continent) and save.get_value("player", "indoors", false)
	if indoors:  # loob ng castle: walang mob, boss, o job site
		half = CastleHall.HALF
		hall = CastleHall.new()
		hall.battle = self
		add_child(hall)
	elif world == 0:  # mas malaki ang 33 kontinente ng Earth
		half = BIG_HALF
		castle = _castle_of(continent)
	if not indoors:
		var ground := PlaneMesh.new()
		# Sa 5 km, maliit na piraso lang ang iginuguhit at sumusunod sa hero (nasisira ang daan kapag sobrang laki).
		var span := half.min(Vector2(GROUND_VIEW, GROUND_VIEW))
		ground.size = (span + Vector2(10, 8)) * 2
		floor_nodes.append(Unit.Models.part(self, ground, Color(place.ground), Vector3.ZERO))
		if world == 0:
			Decor.tile(floor_nodes[0], continent)
		if world == 0 and half == BIG_HALF:
			exits = WorldMap.neighbours(continent)
		road_span = span
		for size in [Vector3(span.x * 2, 0.02, 2.5), Vector3(2.5, 0.03, span.y * 2)]:
			floor_nodes.append(Unit.Models.part(self, Unit.Models.box(size), Color(place.path), Vector3.ZERO))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7  # pareho ang map tuwing bubuksan
		var flowers := [[], [], []]
		for i in (0 if half == BIG_HALF else 380 if world == 0 else 170):  # ang malaking mapa ay naka-chunk
			var spot := Vector3(rng.randf_range(-half.x - 6, half.x + 6), 0, rng.randf_range(-half.y - 6, half.y + 6))
			if castle.has_point(Vector2(spot.x, spot.z)):
				continue
			if absf(spot.x) < half.x + 1 and absf(spot.z) < half.y + 1:
				flowers[i % 3].append(spot + Vector3(0, 0.08, 0))
			else:
				_prop(place.prop, Color(place.leaf), spot)
		_flowers(self, flowers)
	if castle.has_area():
		_build_castle()
	if world == 0 and not indoors and half == BIG_HALF:
		portals = Portals.new()
		portals.battle = self
		add_child(portals)
	if world == 0 and not indoors and half == BIG_HALF:
		var lens := Lens.new()
		lens.battle = self
		add_child(lens)
	if world == 0 and not indoors:
		grave = Graveyard.spot(self)
		Graveyard.build(self, grave)
		tp_spot = save.get_value("tp", str(continent), Vector3.INF)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.3
	ring.outer_radius = 0.42
	marker = Unit.Models.part(self, ring, Color("ffd84a"), Vector3.ZERO)
	marker.visible = false
	for spec in [[0.7, Color("ffd84a")], [0.95, Color("4fe0d0")]]:  # magkaibang laki para kita pareho
		var lock_ring := TorusMesh.new()
		lock_ring.inner_radius = spec[0]
		lock_ring.outer_radius = spec[0] + 0.12
		var shown := Unit.Models.part(self, lock_ring, spec[1], Vector3.ZERO)
		shown.visible = false
		lock_rings.append(shown)
	add_child(ui)

	hero = Unit.new()
	hero.setup(id, 1, 1, _look())
	hero.position = CastleHall.START if indoors else _saved_position()
	var walked := 0 if indoors else _resume_walk()
	camera.position = _camera_goal()  # walang habol ng camera mula sa gitna
	_add_unit(hero)
	_tag(hero, hero_name, Color("8fe0ff"))
	_apply_stats()
	pet.spawn(self, hero.position)

	_build_ui()
	tame.battle = self
	add_child(tame)
	add_child(mining)
	if indoors:
		return
	OfflineGain.apply(self, walked)
	bosses.load_state()
	for i in NEAR_MOBS:
		_spawn()
	_fill_far(FAR_MOBS)
	hunt.arrive()


const JOB_NAMES := {"miner": "Mine", "fisher": "Fish", "farmer": "Farm"}
const BAR_WIDTH := 250.0  # haba ng HP, SP, XP, at Stamina bar
const AUTO_ON := Color("2f8a4a")
const AUTO_OFF := Color("5a6072")


func _build_ui() -> void:
	# Walang kahon: buong katawan sa kaliwa, pangalan at bar sa tabi.
	var row := HBoxContainer.new()
	row.position = Vector2(12, 8)
	row.theme = HudStyle.theme()
	# Pindutin ang character frame: bubukas ang Items.
	row.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_open_items())
	row.add_theme_constant_override("separation", 6)
	ui.add_child(row)
	portrait = HudPortrait.new()
	row.add_child(portrait)
	portrait.show_hero(id, _look())
	points_mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	points_mark.position = Vector2(78, 18)
	points_mark.draw.connect(func():
		points_mark.draw_circle(Vector2.ZERO, 15, Color.WHITE)
		points_mark.draw_circle(Vector2.ZERO, 13, Color("e0352b"))
		points_mark.draw_string(HudStyle.theme().default_font, Vector2(-13, 8), "!", HORIZONTAL_ALIGNMENT_CENTER, 26, 24, Color.WHITE))
	portrait.add_child(points_mark)
	var box := VBoxContainer.new()
	box.custom_minimum_size.x = 250
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	row.add_child(box)
	title = Label.new()
	title.add_theme_font_size_override("font_size", 22)
	_outline(title)
	box.add_child(title)
	hp_bar = _bar(box, Color("c0504d"), 18)
	sp_bar = _bar(box, Color("4f81bd"), 18)
	xp_bar = _bar(box, Color("e0b341"), 18)
	stamina_bar = _bar(box, Color("3fae6a"), 18)
	for bar: ProgressBar in [hp_bar, sp_bar, xp_bar, stamina_bar]:  # hindi humahaba kasabay ng pangalan
		bar.custom_minimum_size.x = BAR_WIDTH
		bar.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_bar_text(hp_bar, func(): return "%d / %d" % [ceili(hp_bar.value), int(hp_bar.max_value)])
	_bar_text(sp_bar, func(): return "%d / %d" % [int(sp_bar.value), int(sp_bar.max_value)])
	_bar_text(xp_bar, func(): return "XP %d%%" % int(xp_bar.ratio * 100))
	stamina_text = Label.new()
	stamina_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stamina_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	stamina_text.add_theme_font_size_override("font_size", 13)
	_outline(stamina_text)
	stamina_bar.add_child(stamina_text)
	stamina_text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var jobs := HBoxContainer.new()  # sariling linya: sa ilalim ng mga bar, itaas ng gold at diamonds
	jobs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	jobs.add_theme_constant_override("separation", 4)
	box.add_child(jobs)
	for spec in [["miner", Color("a8743a")], ["fisher", Color("2f7fb0")], ["farmer", Color("4a8a3a")]]:
		var job_bar := _bar(jobs, spec[1], 24)
		job_bar.custom_minimum_size.x = (BAR_WIDTH - 8) / 3
		var text := Label.new()
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		text.add_theme_font_size_override("font_size", 13)
		_outline(text)
		job_bar.add_child(text)
		text.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		job_bars[spec[0]] = {"bar": job_bar, "text": text}
	var wallet := HBoxContainer.new()
	wallet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wallet.add_theme_constant_override("separation", 6)
	box.add_child(wallet)
	var pet_frame := PetFrame.new()
	pet_frame.battle = self
	ui.add_child(pet_frame)
	pet_frame.position = Vector2(384, 10)
	# Laging nasa kanan ng character frame kahit mahaba ang pangalan,
	# at kapantay ng pangalan at mga bar nito.
	var align := func():
		pet_frame.title.custom_minimum_size.y = title.size.y
		pet_frame.position = Vector2(row.position.x + row.size.x + 10, row.position.y + box.position.y + title.position.y - pet_frame.PAD + 12)
	row.resized.connect(align)
	title.item_rect_changed.connect(align)
	pet_frame.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			var screen := PetBag.new()
			screen.battle = self
			ui.add_child(screen))
	gold_text = _money(wallet, "gold", Color("ffd84a"))
	diamond_text = _money(wallet, "diamond", Color("8fe0ff"))

	var settings := _button(ui, "Settings", Vector2.ZERO)
	_pin(settings, 224)
	HudStyle.button(settings, "settings", Color("5a6072"))
	# Maliit lang: nasa loob na nito ang Auto Battle at Leave.
	settings.add_theme_font_size_override("font_size", 14)
	settings.offset_left = settings.offset_right - 80
	settings.offset_bottom = settings.offset_top + 72
	settings.pressed.connect(func():
		var screen := Settings.new()
		screen.battle = self
		ui.add_child(screen))
	var shop := _button(ui, "Shop", Vector2.ZERO)
	_pin(shop, 312)
	HudStyle.button(shop, "diamond", Color("3f6fa8"))
	shop.add_theme_font_size_override("font_size", 14)
	shop.offset_left = shop.offset_right - 80
	shop.offset_bottom = shop.offset_top + 72
	shop.pressed.connect(func():
		var screen := Shop.new()
		screen.battle = self
		ui.add_child(screen))
	var minimap := Minimap.new()
	minimap.battle = self
	ui.add_child(minimap)
	# Pindutin ang minimap: mapa ng kontinente (sa Earth) o pagpili ng mundo.
	minimap.mouse_filter = Control.MOUSE_FILTER_STOP
	minimap.gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_map_menu())
	_pin(minimap, 24)
	var pet_skills := PetSkills.new()
	pet_skills.battle = self
	ui.add_child(pet_skills)
	var player_skills := PlayerSkills.new()
	player_skills.battle = self
	ui.add_child(player_skills)
	var potions := Potions.new()  # pagkatapos ng player skills para nasa ibabaw ang listahan
	potions.battle = self
	ui.add_child(potions)
	var mob_list := MobList.new()
	mob_list.battle = self
	ui.add_child(mob_list)  # pati sa loob ng castle, para hindi nag-iiba ng puwesto
	enemy_frame = TargetFrame.new()
	enemy_frame.battle = self
	enemy_frame.apply(save.get_value("settings", "enemy_frame", 0))
	ui.add_child(enemy_frame)
	pet_target_frame = TargetFrame.new()
	pet_target_frame.battle = self
	pet_target_frame.of_pet = true
	pet_target_frame.apply(enemy_frame.style)
	ui.add_child(pet_target_frame)
	# Pet skills sa kanan ng pet frame, at target ng pet sa ilalim nito; sumusunod kahit lumapad.
	var beside := func():
		pet_skills.home = Vector2(pet_frame.position.x + pet_frame.size.x + 36, pet_frame.position.y + 22)
		pet_target_frame.place(pet_frame.position.x + 94)
	pet_frame.item_rect_changed.connect(beside)
	beside.call()
	# Status icons sa ilalim ng character frame at ng pet frame.
	hero_status.source = func():
		hero_status.position = row.position + Vector2(8, row.size.y + 2)
		return _hero_effects()
	ui.add_child(hero_status)
	hero_status.side = 40.0
	pet_status.side = 32.0
	pet_status.width = 200.0
	pet_status.source = func():
		pet_status.position = pet_frame.position + Vector2(8, pet_frame.size.y + 4)
		return StatusRow.from_fx(pet.fx) if pet_frame.visible and pet.node != null and pet.down <= 0 else []
	ui.add_child(pet_status)
	_build_slides(pet_frame, pet_skills, player_skills)
	_build_down_slide("list", mob_list)
	_build_down_slide("needs", potions)
	status.battle = self
	ui.add_child(status)
	ui.add_child(controls)
	hunt.build(ui)
	_refresh()


# Slide hide: pet skills pakaliwa (sa likod ng pet frame); player skills pakanan.
func _build_slides(pet_frame: Control, pet_skills: Control, skill_panel: Control) -> void:
	var pet_handle := _slide_handle("pet", pet_skills, "<", ">")
	pet_handle.place = func(t: float):
		pet_skills.slide = t
		pet_handle.position = Vector2(pet_frame.position.x + pet_frame.size.x + 4, pet_frame.position.y + 30)
	for spec in [["skills", skill_panel, 60.0]]:
		var panel: Control = spec[1]
		var handle := _slide_handle(spec[0], panel, ">", "<")
		var width := panel.offset_right - panel.offset_left
		var shown := width * panel.scale.x  # lapad sa screen
		var right := panel.offset_right
		var drop: float = spec[2]
		if spec[0] == "skills":
			handle.alert = func(): return not skills.fresh.is_empty()
		handle.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		handle.place = func(t: float):
			var move := (1.0 - t) * (shown + 20.0)
			panel.offset_left = right - width + move
			panel.offset_right = right + move
			# Nakadikit sa kaliwang gilid ng panel; kapag nakatago, nasa gilid ng screen.
			var edge := minf(right - shown - 8.0 + move, -2.0)
			handle.offset_left = edge - SlideHandle.SIZE.x
			handle.offset_right = edge
			handle.offset_top = panel.offset_top + drop
			handle.offset_bottom = handle.offset_top + SlideHandle.SIZE.y


# View List at Necessities: pababa para itago, pataas para ilabas.
func _build_down_slide(key: String, list: Control) -> void:
	var handle := _slide_handle(key, list, "v", "^")
	handle.dims = Vector2(SlideHandle.SIZE.y, 26)  # pahiga
	handle.size = handle.dims
	handle.grow_vertical = Control.GROW_DIRECTION_BEGIN  # kung lumaki, pataas; hindi sa View List
	handle.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	handle.place = func(t: float):
		list.drop = (1.0 - t) * (list.height + 20.0)
		list.place()
		var edge := minf(list.offset_bottom - list.height - 6.0, -2.0)
		handle.offset_left = list.offset_left + (list.size.x - handle.dims.x) / 2
		handle.offset_right = handle.offset_left + handle.dims.x
		handle.offset_top = edge - handle.dims.y
		handle.offset_bottom = edge


func _slide_handle(key: String, panel: Control, shown_mark: String, hidden_mark: String) -> SlideHandle:
	var handle := SlideHandle.new()
	handle.battle = self
	handle.key = key
	handle.panel = panel
	handle.shown_mark = shown_mark
	handle.hidden_mark = hidden_mark
	ui.add_child(handle)
	return handle


func set_panel_hidden(key: String, on: bool) -> void:
	panel_hidden[key] = on
	_store()


# Icon at bilang ng isang currency.
func _money(parent: Control, icon: String, tint: Color) -> Label:
	var picture := TextureRect.new()
	picture.texture = HudStyle.icon(icon)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.custom_minimum_size = Vector2(20, 20)
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(picture)
	var label := Label.new()
	label.custom_minimum_size.x = 90
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", tint)
	_outline(label)
	parent.add_child(label)
	return label


# Nakadikit sa kanang itaas; "right" = layo ng kanang gilid ng control.
func _pin(control: Control, right: float) -> void:
	var box_size := control.size if control is Minimap else Vector2(136, 96)
	control.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	control.offset_left = -right - box_size.x
	control.offset_right = -right
	control.offset_top = 16
	control.offset_bottom = 16 + box_size.y


# Gumagawa ng palamuti sa paligid ng hero at binubura ang malayo, para magaan kahit 5 km ang mapa.
func _update_chunks() -> void:
	var here := Vector2i((Vector2(hero.position.x, hero.position.z) / CHUNK).floor())
	if here == chunk_at:
		return
	chunk_at = here
	var wanted := {}
	for x in range(here.x - 3, here.x + 4):
		for z in range(here.y - 3, here.y + 2):  # mas malayo ang tanaw sa unahan
			wanted[Vector2i(x, z)] = true
	for key in chunks.keys():
		if not wanted.has(key):
			chunks[key].queue_free()
			chunks.erase(key)
			obstacles.clear(key)
	# Paunti-unti ang pagbuo para hindi mag-freeze; pinakamalapit sa hero ang una.
	chunk_queue.assign(wanted.keys().filter(func(key): return not chunks.has(key)))
	chunk_queue.sort_custom(func(a: Vector2i, c: Vector2i): return (a - here).length_squared() < (c - here).length_squared())
	chunk_total = maxi(chunk_queue.size(), 1)


func _build_queued() -> void:
	for i in mini(CHUNKS_PER_FRAME, chunk_queue.size()):
		var key: Vector2i = chunk_queue.pop_front()
		chunks[key] = _build_chunk(key)


# Ilang piraso pa ang hindi nabubuo (binabasa ng loading screen).
func chunks_left() -> int:
	if half != BIG_HALF:
		return 0
	return chunk_total if chunk_at == Vector2i.MAX else chunk_queue.size()


func _build_chunk(key: Vector2i) -> Node3D:
	var chunk := Node3D.new()
	add_child(chunk)
	var place := WorldData.place(world, continent)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key)  # pareho ang itsura tuwing babalikan
	var flowers := [[], [], []]
	var trees := 0
	for i in 80:
		var spot := Vector3((key.x + rng.randf()) * CHUNK, 0, (key.y + rng.randf()) * CHUNK)
		if absf(spot.x) < half.x and absf(spot.z) < half.y:
			if not castle.has_point(Vector2(spot.x, spot.z)) and spot.distance_to(grave) > Graveyard.CLEAR:
				flowers[i % 3].append(spot + Vector3(0, 0.08, 0))
		elif absf(spot.x) < half.x + 8 and absf(spot.z) < half.y + 6 and trees < 20:
			trees += 1
			_prop(place.prop, Color(place.leaf), spot, chunk)
	_flowers(chunk, flowers)
	if world == 0:
		if decor == null:
			decor = Decor.new(self)
		decor.fill(chunk, key, CHUNK)
	return chunk


# Lugar ng kastilyo ng isang kontinente; walang laman kung wala.
func _castle_of(to_continent: int) -> Rect2:
	if not WorldData.has_castle(to_continent):
		return Rect2()
	# Malapit sa simula para hindi na lalakarin ang 2.5 km papunta sa kastilyo.
	var north := minf(16 + 9 * CASTLE_SCALE, BIG_HALF.y - 4)
	return Rect2(-5, -north + 9 * CASTLE_SCALE - 7, 10, 7)  # sukat ng portal; pareho pa rin ang harap


# MultiMesh: isang draw lang bawat kulay ng bulaklak, at kaunti ang triangle ng bawat isa.
func _flowers(parent: Node3D, groups: Array) -> void:
	for c in 3:
		var mesh := Unit.Models.ball(0.09)
		mesh.radial_segments = 6
		mesh.rings = 2
		var mat := StandardMaterial3D.new()
		mat.albedo_color = [Color("ffe066"), Color("ff9ecb"), Color.WHITE][c]
		mesh.material = mat
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh
		multi.instance_count = groups[c].size()
		for n in groups[c].size():
			multi.set_instance_transform(n, Transform3D(Basis.IDENTITY, groups[c][n]))
		var node := MultiMeshInstance3D.new()
		node.multimesh = multi
		parent.add_child(node)


# Susunod na pupuntahan para makaikot sa kastilyo imbes na bumangga.
func _around(from: Vector3, to: Vector3) -> Vector3:
	var a := Vector2(from.x, from.z)
	var b := Vector2(to.x, to.z)
	if not castle.has_area() or not _crosses(a, b):
		return to
	var box := castle.grow(0.8)
	var best := b
	var cost := INF
	for corner in [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]:
		if a.distance_to(corner) < 0.2 or _crosses(a, corner):
			continue
		# Kapag hindi pa kita ang pupuntahan mula sa kantong ito, may isa pang liko.
		var total: float = a.distance_to(corner) + corner.distance_to(b) + (box.size.x if _crosses(corner, b) else 0.0)
		if total < cost:
			cost = total
			best = corner
	return Vector3(best.x, 0, best.y)


# Dumadaan ba sa loob ng kastilyo ang tuwid na linya?
func _crosses(a: Vector2, b: Vector2) -> bool:
	var box := castle.grow(-0.05)
	var corners := [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]
	for i in 4:
		if Geometry2D.segment_intersects_segment(a, b, corners[i], corners[(i + 1) % 4]) != null:
			return true
	return false


# Ibinabalik sa loob ng mapa at sa labas ng kastilyo.
func _bounded(at: Vector3) -> Vector3:
	at.x = clampf(at.x, -half.x, half.x)
	at.z = clampf(at.z, -half.y, half.y)
	if castle.has_point(Vector2(at.x, at.z)):
		var left := at.x - castle.position.x
		var right := castle.end.x - at.x
		var front := castle.end.y - at.z
		var back := at.z - castle.position.y
		if minf(front, back) <= minf(left, right):
			at.z = castle.end.y if front < back else castle.position.y
		else:
			at.x = castle.position.x if left < right else castle.end.x
	return at


# Wala nang castle sa labas: malaking portal na lang ang papasok dito.
func _build_castle() -> void:
	var path: String = Portals.THEMED.get(continent % WorldData.THEMES.size(), Portals.PATH)
	if not ResourceLoader.exists(path):
		path = Portals.PATH
	var middle := Vector3(0, 0, castle.end.y - 3.0)
	if ResourceLoader.exists(path):
		var door := Portals.fit(path, CASTLE_PORTAL)
		door.position += middle
		add_child(door)
	obstacles.fixed.append([Vector2(middle.x, middle.z), 0.0, 4.0, CASTLE_PORTAL])
	var sign_text := Label3D.new()
	sign_text.text = "CASTLE PORTAL\nTap to enter"
	sign_text.font_size = 56
	sign_text.outline_size = 14
	sign_text.modulate = Color("ffd84a")
	sign_text.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign_text.no_depth_test = true
	sign_text.position = _gate() + Vector3(0, CASTLE_PORTAL + 0.5, -1.0)
	add_child(sign_text)


# Palamuti sa gilid ng map, depende sa mundo.
func _prop(kind: String, color: Color, spot: Vector3, parent: Node3D = self) -> void:
	var models := Unit.Models
	if kind == "cactus":
		models.part(parent, models.tube(0.2, 0.22, 1.8), color, spot + Vector3(0, 0.9, 0))
		for x in [-0.4, 0.4]:
			models.part(parent, models.tube(0.12, 0.12, 0.6), color, spot + Vector3(x, 1.2 + x * 0.4, 0))
	elif kind == "dead":
		models.part(parent, models.tube(0.08, 0.22, 2.0), color, spot + Vector3(0, 1.0, 0))
		models.part(parent, models.tube(0.04, 0.08, 0.9), color, spot + Vector3(0.3, 1.5, 0), Vector3(0, 0, -50))
	elif kind == "rock":
		models.part(parent, models.ball(0.8, 1.1), color, spot + Vector3(0, 0.3, 0))
	elif kind == "cloud":
		for x in [-0.6, 0.0, 0.6]:
			models.part(parent, models.ball(0.6 if x == 0.0 else 0.4), color, spot + Vector3(x, 0.5, 0))
	else:
		models.part(parent, models.tube(0.15, 0.2, 1.0), Color("7a4a21"), spot + Vector3(0, 0.5, 0))
		models.part(parent, models.tube(0.0, 0.9, 1.8), color, spot + Vector3(0, 1.8, 0))


# Itinatakda o binubura (INF) ang location ng Teleport Scroll; naka-save bawat kontinente.
func set_tp(at: Vector3) -> void:
	tp_spot = at if at == Vector3.INF else _bounded(at)
	save.set_value("tp", str(continent), null if tp_spot == Vector3.INF else tp_spot)
	_store()


# Sa harap ng pinto ng castle.
func _gate() -> Vector3:
	return Vector3(0, 0, castle.end.y + 1.2)


# Tinamaan ba ang pinto o ang karatulang "CASTLE" sa screen?
func _on_gate(at: Vector2) -> bool:
	if not castle.has_area():
		return false
	var front := castle.end.y
	if camera.is_position_behind(Vector3(0, 0, front)):
		return false
	var area := Rect2(camera.unproject_position(Vector3(-4, 0, front)), Vector2.ZERO)
	for corner in [Vector3(4, 0, front), Vector3(-4, CASTLE_PORTAL, front), Vector3(4, CASTLE_PORTAL, front)]:
		area = area.expand(camera.unproject_position(corner))
	return area.grow(16).has_point(at)


# Nakarating na ba sa pinto? Papasok sa loob.
func _check_gate() -> bool:
	# Pinindot ang gate, o itinulak ang joystick papasok dito.
	var pushing := castle.has_area() and controls.direction.y < -0.7 and hero.position.distance_to(_gate()) <= 1.5
	if not (gate_goal or pushing) or hero.hp <= 0:
		return false
	if hero.position.distance_to(_gate()) <= 1.5:
		gate_goal = false
		move_to = Vector3.INF
		hero.position = _gate()  # dito lalabas
		_flush_loot()
		if hunt.kind != "":
			hunt.cancel()
		_store()
		save.set_value("player", "indoors", true)
		_store()
		Loading.go(get_tree())
		return true
	elif gate_goal and move_to != _bounded(_gate()):  # gumalaw sa iba
		gate_goal = false
	return false


func leave_castle() -> void:
	save.set_value("player", "indoors", false)
	# Ilang hakbang sa harap ng pinto, para hindi agad makapasok ulit sa isang pindot.
	save.set_value("player", "pos", [world, continent, Vector3(0, 0, _castle_of(continent).end.y + 5.0)])
	_store()
	Loading.go(get_tree())


# Teleport Scroll: hero at pet papunta sa tp_spot. False kung hindi puwede.
func teleport() -> bool:
	if hero.hp <= 0 or cinema:
		return false
	if indoors:
		_popup(hero.position, "Leave the castle first", Color("ff9a3a"))
		return false
	if tp_spot == Vector3.INF:
		_popup(hero.position, "Set a target location on the map first!", Color("ff9a3a"))
		return false
	if hero.position.distance_to(tp_spot) < 5.0:
		_popup(hero.position, "You are already there", Color("9fb0c8"))
		return false
	if hunt.kind != "" and hunt.zone_named(continent, hunt.kind) != _zone_of(tp_spot):
		hunt.cancel()  # para hindi agad maglakad pabalik
	for mob in mobs:
		if mob.angry:
			mob.give_up(self)
	target = null
	tapped = null
	locked = null
	move_to = Vector3.INF
	hero.position = tp_spot
	pet.node.position = hero.position + Vector3(-2, 0, 0)
	_popup(hero.position, "Teleport!", Color("8fe0ff"))
	return true


func _open_skill_book() -> void:
	var screen := SkillBook.new()
	screen.battle = self
	ui.add_child(screen)


func _open_items() -> void:
	var screen := Equipment.new()
	screen.battle = self
	ui.add_child(screen)


# Diretso sa mapa ng kinalalagyan; sa ibang mundo ay walang mapa ng kontinente.
func _map_menu() -> void:
	if indoors:
		_open_screen(CastleMap.new())
	elif world == 0:
		_area_menu(continent)
	else:
		_world_menu()


# Screen ng 7 mundo.
func _world_menu() -> void:
	_open_screen(WorldSelect.new())


# Mapa ng Earth.
func _continent_menu() -> void:
	_open_screen(WorldMap.new())


# Sariling layer para nasa ibabaw ng HUD at HP bar ng mobs.
func _open_screen(screen: Control) -> void:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	screen.battle = self
	screen.tree_exited.connect(layer.queue_free)
	layer.add_child(screen)


# Buong tanaw ng isang kontinente.
func _area_menu(to_continent: int) -> void:
	var screen := TacticalMap.new()
	screen.continent = to_continent
	_open_screen(screen)


func _enter(to_continent: int, area: int) -> void:
	new_area = true
	save.set_value("player", "area", area)
	_travel(0, to_continent)


# Huling puwesto sa mundo at kontinenteng ito; kung wala, simula ng napiling area.
func _saved_position() -> Vector3:
	var last: Array = save.get_value("player", "pos", [])
	if last.size() == 3 and last[0] == world and last[1] == continent:
		return _bounded(last[2])
	return _start()


# Simulang puwesto sa napiling area.
func _start() -> Vector3:
	return _area_spot(save.get_value("player", "area", 0) if world == 0 else 0)


func _area_spot(area: int) -> Vector3:
	return Vector3([-2.0, -half.x * 0.6, half.x * 0.6][area], 0, 0)


# Lalakad papunta sa puntong pinili sa mapa (walang talon).
func _walk_to(at: Vector3) -> void:
	move_to = _bounded(at)
	target = null
	tapped = null


# Tinutuloy ang lakad na naiwan noong sarado o naka-minimize ang app. Ibinabalik ang segundong nilakad.
func _resume_walk() -> int:
	var walk: Array = save.get_value("player", "walk", [])
	if walk.size() != 4 or walk[0] != world or walk[1] != continent:
		return 0
	var now := int(Time.get_unix_time_from_system())
	var away := maxi(now - int(walk[3]), 0)
	move_to = _bounded(walk[2])
	var left := away * float(derived.walk)  # metro na kayang lakarin
	for turn in 16:  # bawat liko sa kastilyo
		if left <= 0 or hero.position.distance_to(move_to) < 0.1:
			break
		var next := _around(hero.position, move_to)
		var step := minf(left, hero.position.distance_to(next))
		if step < 0.001:
			break
		hero.position = _bounded(hero.position.move_toward(next, step))
		left -= step
	var used := away - int(left / float(derived.walk))
	if hero.position.distance_to(move_to) < 0.1:
		move_to = Vector3.INF  # nakarating na: hinto
	# Para hindi mabilang ulit ang parehong oras.
	save.set_value("player", "pos", [world, continent, hero.position])
	save.set_value("player", "walk", null if move_to == Vector3.INF else [world, continent, move_to, now])
	return used


func _area_of(at: Vector3) -> int:
	return MobData.area_of(Vector2(at.x, at.z) / half)


func _zone_of(at: Vector3) -> int:
	return MobData.zone_of(Vector2(at.x, at.z) / half)


# Puno na ang mobs: alisin ang isang tahimik na mob mula sa ibang zone para lumabas ang mob ng zone na ito.
func _free_slot() -> void:
	var zone := _zone_of(hero.position)
	for mob in mobs:
		if not mob.has_meta("tier") and not mob.angry and mob != target and mob != tapped and mob != locked and mob != pet.locked and not is_same(mob, pet.prey) and _near(mob.position) and _zone_of(mob.position) != zone:
			mobs.erase(mob)
			mob.bar.queue_free()
			mob.queue_free()
			return


# May daan ba sa direksiyong ito? (may katabing kontinente)
func road_open(way: String) -> bool:
	return exits.is_empty() or exits[way] >= 0


# Daan lang papunta sa may katabi; ang pahilaga ay hanggang pinto ng castle kapag wala.
func _place_roads(x: float, z: float) -> void:
	var west := -half.x if road_open("W") else -1.25
	var east := half.x if road_open("E") else 1.25
	var north := -half.y if road_open("N") else (castle.end.y if castle.has_area() else -1.25)
	var south := half.y if road_open("S") else 1.25
	_strip(floor_nodes[1], 0, x, road_span.x, west, east)
	_strip(floor_nodes[2], 2, z, road_span.y, north, south)


func _strip(road: Node3D, axis: int, middle: float, span: float, low: float, high: float) -> void:
	var a := maxf(middle - span, low)
	var c := minf(middle + span, high)
	road.visible = c > a
	if road.visible:
		road.position[axis] = (a + c) / 2.0
		road.scale[axis] = (c - a) / (span * 2.0)


# Lumipat gamit ang portal: lalabas sa katabi ng portal na pabalik.
func use_portal(to_continent: int) -> void:
	var at: Vector3 = Portals.arrival(continent, to_continent, _castle_of(to_continent))
	if at != Vector3.INF:
		arrive_pos = [world, to_continent, at]  # isusulat ng _store
	_travel(0, to_continent)


func _travel(to_world: int, to_continent: int) -> void:
	_flush_loot()
	hunt.leaving(to_world, to_continent)
	save.set_value("player", "world", to_world)
	save.set_value("player", "continent", to_continent)
	save.set_value("player", "indoors", false)  # sa labas ng castle ang dating
	_store()
	Loading.go(get_tree())


func _look() -> Dictionary:
	var look: Dictionary = save.get_value("player", "look", {}).duplicate()
	look.equip = equip
	return look


# Palitan ang model pagkatapos magsuot o maghubad, tapos i-save.
func refresh_gear() -> void:
	var angle := hero.model.rotation.y
	hero.model.free()
	hero.model = Unit.Models.make(id, _look())
	hero.model.rotation.y = angle
	hero.add_child(hero.model)
	hero.anim = hero.model.get_meta("anim", null)
	hero.last = Vector3.INF
	portrait.show_hero(id, _look())
	var hp: float = hero.hp
	_apply_stats()
	hero.hp = minf(hp, hero.max_hp)  # ang pagpapalit ng suot ay hindi gamot
	hero.bar.value = hero.hp
	_refresh()
	_store()


func _bar(parent: Control, color: Color, height: float) -> ProgressBar:
	var bar := ProgressBar.new()
	bar.show_percentage = false
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE  # para umabot sa frame ang pindot
	bar.custom_minimum_size.y = height
	for part in [["background", Color(0, 0, 0, 0.5)], ["fill", color]]:
		var style := StyleBoxFlat.new()
		style.bg_color = part[1]
		style.set_corner_radius_all(int(height / 2))
		bar.add_theme_stylebox_override(part[0], style)
	parent.add_child(bar)
	return bar


# Lahat ng buff at debuff ng character: status, food, at espiritu.
func _hero_effects() -> Array:
	var found := StatusRow.from_fx(hero.fx)
	var now := Time.get_unix_time_from_system()
	for kind: String in food:
		var left: float = food[kind].until - now
		if left > 0:
			found.append(["food_" + kind.to_lower(), "Food" if kind == "Basic" else kind, left, false])
	for slot: String in tonics:
		var left: float = tonics[slot].until - now
		if left > 0:
			var item: String = tonics[slot].name
			found.append([Potions.ITEMS[item].get("status", item.to_snake_case()), Potions.ITEMS[item].short, left, false])
	if player_attack.spirit:
		found.append(["spirit", "Spirit", player_attack.spirit_time, false])
	return found


# Ininom na PVE potion: cleanse, at bagong epekto sa slot nito.
func drink(item: String, info: Dictionary) -> void:
	if info.has("purify"):
		MobSkills.cleanse(hero.fx)
	for kind: String in info.get("immune", []):
		hero.fx.erase(kind)
	if info.has("slot"):
		tonics[info.slot] = {"name": item, "until": Time.get_unix_time_from_system() + info.time}
		if info.has("shield"):
			tonics[info.slot].left = hero.max_hp * info.shield
	_popup(hero.position, item, Color("7dff8a"))
	_food_changed()  # stats at save


func immune(kind: String) -> bool:
	if not tonics.has("immune"):
		return false
	var active: Dictionary = tonics.immune
	return Time.get_unix_time_from_system() < active.until and kind in Potions.ITEMS[active.name].immune


# Gaano iikli ang debuff (0 hanggang 0.7): armor enchant at food.
func resist(kind: String) -> float:
	var total := bonus("res_all")
	for key: String in MobSkills.RESIST:
		if kind in MobSkills.RESIST[key]:
			total += bonus(key)
	return minf(total, 0.7)


# Numero sa gitna ng bar; kusang nagbabago kasama ng bar.
func _bar_text(bar: ProgressBar, text: Callable) -> void:
	var label := Label.new()
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 13)
	_outline(label)
	bar.add_child(label)
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var update := func(): label.text = text.call()
	bar.changed.connect(update)
	bar.value_changed.connect(func(_value): update.call())


func _outline(label: Label) -> void:
	label.add_theme_constant_override("outline_size", 5)  # mabasa kahit walang kahon
	label.add_theme_color_override("font_outline_color", Color.BLACK)


func _button(parent: Node, text: String, pos: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = pos
	button.size = Vector2(224, 84)
	button.add_theme_font_size_override("font_size", 30)
	parent.add_child(button)
	return button


# Pang-balance ng level: ilang karaniwang mob ang katumbas ng isang level. Mas mataas = mas mahirap.
func _need_xp() -> int:
	var kills := 200 + (level - 1) * 60  # Lv 1 = 200 mob, +60 kada level
	return kills * roundi((40 + (level - 1) * 30) / 20.0)  # x XP ng karaniwang mob na kasing-level


# Kabuuang bonus ng isang enchant sa mga suot (0 kung wala).
func bonus(key: String) -> float:
	return derived.get("ench", {}).get(key, 0.0)


func pass_active(title: String) -> bool:
	var until: int = passes.get(title, -1)
	return until == 0 or until > Time.get_unix_time_from_system()


# Ilang level na mas mataas sa hero ang puwedeng i-Auto Hunt (0 = walang pass).
func auto_reach() -> int:
	var ranks := ["I", "II", "III", "IV", "V"]
	for i in range(ranks.size(), 0, -1):
		if pass_active("AUTO HUNT " + ranks[i - 1]):
			return i
	return 0


func add_pass(title: String, days: int) -> void:
	var from := maxi(passes.get(title, 0), int(Time.get_unix_time_from_system()))
	passes[title] = 0 if days == 0 else from + days * 86400
	_store()
	_refresh()


func pass_text(title: String) -> String:
	if not pass_active(title):
		return ""
	var until: int = passes[title]
	return "Owned: permanent" if until == 0 else "Owned: %d days left" % ceili((until - Time.get_unix_time_from_system()) / 86400.0)


# Bawat WEAR_HITS na atake (sandata) o tama (ibang gear), bawas 1 durability.
func wear_gear(weapon: bool) -> void:
	var side := int(weapon)
	wear_count[side] += 1
	if wear_count[side] < WEAR_HITS:
		return
	wear_count[side] = 0
	_wear_down(1, func(slot: String) -> bool: return Gear.is_weapon(slot, equip[slot]) == weapon)


func _wear_down(points: int, hit: Callable) -> void:
	var broke := false
	for slot: String in equip:
		if not slot in Gear.SLOTS or not hit.call(slot):
			continue
		var info: Dictionary = worn.get(slot, {})
		var before := Gear.durability(info)
		if before <= 0:
			continue
		info["dur"] = maxi(before - points, 0)
		worn[slot] = info
		broke = broke or info.dur == 0
	if broke:
		_popup(hero.position, "Gear broken! Repair it at the Forge", Color("ff6b5e"))
		_stats_changed()


func _apply_stats() -> void:
	var stats := StatData.totals(id, added)
	derived = StatData.derive(id, added)
	var extra := Gear.totals(equip, worn)  # dagdag ng mga suot
	derived.pdef += extra.def
	derived.mdef += extra.def
	derived.ench = Enchant.totals(equip, worn)
	var sets := GearSets.totals(id, equip, worn)
	for key: String in sets:
		derived.ench[key] = derived.ench.get(key, 0.0) + sets[key]
	for buff: Dictionary in food.values():  # luto ng Cook
		if int(Time.get_unix_time_from_system()) < buff.until:
			derived.ench[buff.key] = derived.ench.get(buff.key, 0.0) + buff.value
			if buff.has("extra_key"):  # resist ng PVE food
				derived.ench[buff.extra_key] = derived.ench.get(buff.extra_key, 0.0) + buff.extra_value
	for slot: String in tonics:  # PVE tonic
		var info: Dictionary = Potions.ITEMS[tonics[slot].name]
		if info.has("key") and Time.get_unix_time_from_system() < tonics[slot].until:
			derived.ench[info.key] = derived.ench.get(info.key, 0.0) + info.value
	for slot: String in CharmData.SLOTS:  # level ng Tattoo at Elemental
		if equip.has(slot):
			for key: String in CharmData.SLOTS[slot][0]:
				derived.ench[key] = derived.ench.get(key, 0.0) + worn.get(slot, {}).get("lv", 1) * CharmData.PER_LEVEL
	var all := 1.0 + bonus("celestial")  # Attack, HP, at Defense
	derived.pdef *= all + bonus("guard")
	derived.mdef *= all + bonus("ward")
	derived.pcrit += bonus("critical")
	derived.mcrit += bonus("critical")
	derived.ppen += bonus("pierce")
	derived.mpen += bonus("pierce")
	derived.interval = maxf(derived.interval / (1.0 + bonus("haste")), StatData.MIN_INTERVAL)
	derived.cdr = minf(derived.cdr + bonus("focus"), 0.7)
	derived.hp_regen *= 1.0 + bonus("recovery")
	derived.sp_regen *= 1.0 + bonus("spirit")
	hero.max_hp = 80 + stats.VIT * 12 + level * 15 + extra.hp
	hero.max_hp = roundf(hero.max_hp * (1.0 + skills.bonus("hp")) * (all + bonus("vitality")))  # mga passive skill
	hero.hp = hero.max_hp
	hero.atk = (6 + stats[STYLES[id].stat] * 1.5 + level * 2 + extra.atk) * (1.0 + skills.bonus("atk")) * (all + bonus("power"))
	hero.bar.max_value = hero.max_hp
	hero.bar.value = hero.hp


# Kumain: papalitan ang dating food buff. Hindi ito gamot, kaya nananatili ang HP.
func eat(recipe: Dictionary, kind: String) -> void:
	food[kind] = {"name": recipe.name, "key": recipe.key, "value": recipe.value, "extra_key": recipe.get("extra_key", ""), "extra_value": recipe.get("extra_value", 0.0), "until": int(Time.get_unix_time_from_system()) + FoodData.MINUTES * 60}
	_food_changed()
	_popup(hero.position, recipe.buff, Color("ffd07a"))


func _food_changed() -> void:
	var hp: float = hero.hp
	_apply_stats()
	hero.hp = minf(hp, hero.max_hp)
	hero.bar.value = hero.hp
	_refresh()
	_store()


# Isang point sa isang stat, galing sa Stats tab.
func add_point(stat: String) -> void:
	if StatData.points_left(level, added) <= 0:
		return
	added[stat] = added.get(stat, 0) + 1
	_stats_changed()


# Bawas ng isang nailagay na point. Pinapatay ang Auto Add para hindi agad ibalik.
func remove_point(stat: String) -> void:
	if added.get(stat, 0) <= 0:
		return
	added[stat] -= 1
	if added[stat] == 0:
		added.erase(stat)
	auto_stats = false
	_stats_changed()


func set_auto_stats(on: bool) -> void:
	auto_stats = on
	if on:
		StatData.auto_add(id, level, added)
	_stats_changed()


# Bagong kuwenta nang hindi ginagamot ang hero.
func _stats_changed() -> void:
	var lost := hero.max_hp - hero.hp
	var fallen := hero.hp <= 0
	_apply_stats()
	hero.hp = 0.0 if fallen else maxf(hero.max_hp - lost, 1.0)
	hero.bar.value = hero.hp
	_store()
	_refresh()


func _refresh() -> void:
	points_mark.visible = StatData.points_left(level, added) > 0
	title.text = "%s   Lv %d %s" % [hero_name, level, HeroData.HEROES[id].name]
	gold_text.text = str(gold)
	diamond_text.text = str(diamonds)
	hp_bar.max_value = hero.max_hp
	hp_bar.value = hero.hp
	var maxed := level >= WorldData.MAX_LEVEL  # puno ang bar sa max level
	xp_bar.max_value = 1 if maxed else _need_xp()
	xp_bar.value = 1 if maxed else xp


# Mga mob na malayo, para may makita sa mapa hanggang SIGHT metro.
func _fill_far(limit: int) -> void:
	if half != BIG_HALF:
		return
	var far := mobs.filter(func(mob): return not mob.has_meta("tier") and not _near(mob.position)).size()
	# Mas maliit na View Radius = mas kaunting malayong mob (80 sa 300 m, wala sa 50 m).
	var most := int(FAR_MOBS * view_radius / SIGHT) if view_radius > NEAR + 10 else 0
	for i in mini(most - far, limit):
		var at := _bounded(hero.position + Vector3(randf_range(NEAR + 10, view_radius - 5), 0, 0).rotated(Vector3.UP, randf() * TAU))
		if not _near(at) and not Graveyard.inside(self, at):
			_spawn(at)


func _near(at: Vector3) -> bool:
	return world != 0 or at.distance_to(hero.position) <= NEAR


# Bilang ng karaniwang mob sa paligid, kasama ang may orasan pa.
func _common() -> int:
	return mobs.filter(func(mob): return not mob.has_meta("tier") and _near(mob.position)).size() \
		+ respawns.filter(func(entry): return _near(entry.clock.position) or _in_my_zone(entry.clock.position)).size()


# Parehong zone ng hero (Earth lang ang may zone).
func _in_my_zone(at: Vector3) -> bool:
	return world == 0 and _zone_of(at) == _zone_of(hero.position)


func _spawn(at := Vector3.INF) -> void:
	if at == Vector3.INF:
		at = Mob.spawn_point(self)
	var area := _area_of(at) if world == 0 else 0
	var picked: Mob
	var mob_level := level
	if world == 0:  # 9 mobs sa Earth; may sariling zone at level ang bawat isa
		var slot := _zone_of(at) % 3
		var info: Dictionary = MobRoster.area(continent, area)[slot]
		if info.boss and (mobs.any(func(mob): return mob.get_meta("boss")) or respawns.any(func(entry): return entry.data.boss)):  # isang mini boss lang sabay
			return
		mob_level = WorldData.area_levels(continent, area)[slot]
		picked = MobRoster.script_of(continent, area, slot).new()  # sariling script ng mob
	else:  # ibang mundo: tatlong dating mob, kasing-level ng hero
		var allowed: Array = MobData.SCRIPTS.filter(func(script): return Mob.can_spawn(script.DATA, world, area, level))
		picked = allowed.pick_random().new()
		picked.data = Mob.other_world(picked.data)
	picked.spawn(self, at, mob_level, WorldData.place(world, continent).power)


# Count-down ng mga napatay; pag zero, babalik ang parehong mob sa parehong puwesto.
func _update_respawns(delta: float) -> void:
	for entry in respawns.duplicate():
		entry.left -= delta
		entry.clock.show_time(entry.left)
		var far: bool = world == 0 and entry.clock.position.distance_to(hero.position) > view_radius
		if not far and entry.left > 0:
			continue
		respawns.erase(entry)
		entry.clock.queue_free()
		if not far:
			var mob: Mob = entry.script.new()
			mob.data = entry.data
			mob.spawn(self, entry.clock.position, entry.level, WorldData.place(world, continent).power)


func _add_unit(unit: Unit) -> void:
	add_child(unit)
	ui.add_child(unit.bar)
	ui.move_child(unit.bar, 0)  # nasa likod ng mga button ang HP bar


func _tag(unit: Unit, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 48
	label.outline_size = 16
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position.y = -0.15
	label.no_depth_test = true
	unit.add_child(label)


# Tap sa mob = atakihin. Tap sa lupa = lakad papunta doon. Drag = igalaw ang camera.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = false
			press_at = Vector2.INF if controls.covers(event.position) else event.position
		elif press_at != Vector2.INF:
			if not dragging:  # sa pagbitaw ang tap para hindi mapagkamalang lakad ang drag
				_tap(press_at)
			press_at = Vector2.INF
	elif event is InputEventMouseMotion and press_at != Vector2.INF:
		if not event.button_mask & MOUSE_BUTTON_MASK_LEFT:
			press_at = Vector2.INF
		elif dragging:
			_drag_camera(event.position - event.relative, event.position)
		elif event.position.distance_to(press_at) > DRAG_START:
			dragging = true
			_drag_camera(press_at, event.position)


func _tap(at: Vector2) -> void:
	gate_goal = false
	if indoors:
		if not hall.tap(at):
			var floor_at: Variant = _ground(at)
			if floor_at != null:
				_walk_to(floor_at)
				pan = Vector3.ZERO
		return
	if portals:
		portals.goal = ""
		if portals.tap(at):
			return
	if _on_gate(at):  # mauna sa mob para hindi naaagaw ang pindot
		_walk_to(_gate())
		gate_goal = true
		pan = Vector3.ZERO
		return
	var picked: Unit  # pinakamalapit sa daliri kapag dikit-dikit
	var best := 60.0
	for mob in mobs:
		var gap := at.distance_to(camera.unproject_position(mob.position + Vector3(0, 0.5, 0)))
		if gap < best:
			best = gap
			picked = mob
	if picked:
		hunt.pick(picked)
		pan = Vector3.ZERO
		return
	if mining.tap(at):
		return
	var point: Variant = _ground(at)
	if point != null:
		move_to = _bounded(point)
		target = null
		pan = Vector3.ZERO  # babalik ang camera sa hero habang naglalakad


# Puntong nasa lupa sa ilalim ng daliri; null kung sa langit nakaturo.
func _ground(at: Vector2) -> Variant:
	return Plane(Vector3.UP, 0).intersects_ray(camera.project_ray_origin(at), camera.project_ray_normal(at))


# Sumusunod ang lupa sa daliri.
func _drag_camera(from: Vector2, to: Vector2) -> void:
	var a: Variant = _ground(from)
	var b: Variant = _ground(to)
	if a == null or b == null:
		return
	var moved: Vector3 = pan + a - b
	moved.x = clampf(moved.x, -PAN_LIMIT, PAN_LIMIT)
	moved.z = clampf(moved.z, -PAN_LIMIT, PAN_LIMIT)
	camera.position += moved - pan
	pan = moved


func _camera_goal() -> Vector3:
	if focus != Vector3.INF:
		return focus + FOCUS_CAM
	return hero.position + CAM * (100.0 / zoom) + pan


# Mula sa Settings; agad na inililipat ang camera kahit naka-pause.
func set_zoom(value: int) -> void:
	zoom = clampi(value, ZOOM_MIN, ZOOM_MAX)
	camera.position = _camera_goal()
	for unit in mobs + [hero]:
		_place_bar(unit)
	_store()


# Mula sa Settings (Graphics tab).
func set_quality(value: int) -> void:
	_apply_quality(value)
	_store()


func _apply_quality(value: int) -> void:
	quality = clampi(value, 0, QUALITY_NAMES.size() - 1)
	get_viewport().scaling_3d_scale = RENDER_SCALE[quality]
	sun.shadow_enabled = quality == 2  # pinakamabigat sa phone ang anino


func set_view_radius(value: int) -> void:
	view_radius = value
	for unit in mobs:
		_place_bar(unit)
	_store()


func set_enemy_frame(value: int) -> void:
	enemy_frame.apply(value)
	pet_target_frame.apply(value)
	_store()


func set_pet_range(value: int) -> void:
	pet_range = value
	_store()


# Lumang save (iisang set ng slot) = magiging Preset 1.
func _load_presets(save: ConfigFile) -> void:
	potion_presets = save.get_value("settings", "potion_presets", [save.get_value("settings", "potion_slots", ["HP Potion", "SP Potion"])]).duplicate(true)
	potion_auto_presets = save.get_value("settings", "potion_auto_presets", [save.get_value("settings", "potion_auto", [])]).duplicate(true)
	for n in Potions.PRESETS:
		if potion_presets.size() <= n:
			potion_presets.append(["HP Potion", "SP Potion", "Teleport Scroll"])
		if potion_auto_presets.size() <= n:
			potion_auto_presets.append([])
		if potion_presets[n].size() < Potions.SLOTS:  # lumang save: fixed ang Teleport sa ikatlo
			while potion_presets[n].size() < 2:
				potion_presets[n].append("")
			potion_presets[n].insert(2, "Teleport Scroll")
			if potion_auto_presets[n].size() >= 2:
				potion_auto_presets[n].insert(2, false)
		while potion_presets[n].size() < Potions.SLOTS:
			potion_presets[n].append("")
		while potion_auto_presets[n].size() < Potions.SLOTS:
			potion_auto_presets[n].append(false)
	_use_preset(save.get_value("settings", "potion_preset", 0))


func _use_preset(n: int) -> void:
	potion_preset = clampi(n, 0, Potions.PRESETS - 1)
	potion_slots = potion_presets[potion_preset]
	potion_auto = potion_auto_presets[potion_preset]


func set_potion_preset(n: int) -> void:
	_use_preset(n)
	_store()


func set_potion_slot(slot: int, item: String) -> void:
	potion_slots[slot] = item
	_store()


func set_potion_at(item: String, value: int) -> void:
	potion_at[item] = clampi(value, 10, 90)
	_store()


# Nakatago ang HP bar kapag nasa likod ng camera ang unit (puwede na dahil sa zoom at drag).
func _place_bar(unit: Unit) -> void:
	var head := unit.position + Vector3(0, 2.3, 0)
	if unit != hero and not cinema:  # ang cinematic ang may hawak habang bumabangon
		unit.visible = unit.position.distance_to(hero.position) <= minf(view_radius, DRAWN)
		if unit.anim:  # huwag i-animate ang hindi naman nakikita sa screen (iwas lag)
			unit.anim.active = unit.visible and camera.is_position_in_frustum(unit.position + Vector3(0, 1, 0))
	unit.bar.visible = unit.visible and not camera.is_position_behind(head)
	if unit.bar.visible:  # huwag kuwentahin ang hindi nakikita
		unit.bar.position = camera.unproject_position(head) - Vector2(45, 0)


# Auto save din kapag na-minimize, sinara, o pinindot ang back ng phone.
func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_EXIT_TREE]:
		if id:
			if what != NOTIFICATION_EXIT_TREE:
				_flush_loot()
			_store()
	elif what == NOTIFICATION_APPLICATION_RESUMED and hero and not indoors:  # bumalik mula sa background
		var walked := _resume_walk()
		camera.position = _camera_goal()
		OfflineGain.apply(self, walked)


# Hindi tumatagos ang hero at mga mob sa puno at bato.
func _solid() -> void:
	hero.position = obstacles.push_out(hero.position, 0.35)
	if move_to != Vector3.INF:  # huwag pumuntirya sa loob ng bato
		move_to = obstacles.push_out(move_to, 0.4)
	for mob in mobs:
		if mob.position.distance_squared_to(hero.position) < 900.0:
			mob.position = obstacles.push_out(mob.position, 0.3)


func _process(delta: float) -> void:
	camera.position = camera.position.lerp(_camera_goal(), minf(delta * 6.0, 1.0))
	marker.visible = move_to != Vector3.INF
	if marker.visible:
		marker.position = move_to + Vector3(0, 0.1, 0)
	sp = minf(sp + delta * derived.sp_regen, 100.0)
	sp_bar.value = sp
	hero.sp_bar.value = sp
	if hero.hp > 0 and hero.hp < hero.max_hp:  # walang regen kapag patay
		hero.hp = minf(hero.hp + hero.max_hp * derived.hp_regen * MobSkills.healing(hero.fx) * delta, hero.max_hp)
		hero.bar.value = hero.hp
		hp_bar.value = hero.hp
	if hero.hp > 0 and hero.hp < hero.max_hp and tonics.has("regen"):  # Regen Potion
		var rate: float = Potions.ITEMS[tonics.regen.name].regen * MobSkills.healing(hero.fx)
		hero.hp = minf(hero.hp + hero.max_hp * rate * delta, hero.max_hp)
		hero.bar.value = hero.hp
		hp_bar.value = hero.hp
	pet.follow(hero, delta)
	for unit in mobs + [hero]:
		_place_bar(unit)
	_update_locks()
	if not cinema and not indoors:
		var inside := Graveyard.inside(self, hero.position)
		if inside and not at_grave:
			pet.visit_graveyard(self)
		at_grave = inside
	save_timer += delta
	if save_timer >= SAVE_EVERY:  # iwas lag: mabigat ang pagsulat ng save
		_store()
		if not WorldData.is_open(world):  # natapos ang event habang naglalaro
			_travel(0, continent)
			return
	if half == BIG_HALF:
		_update_chunks()
		_build_queued()
		var limit := half - Vector2(GROUND_VIEW, GROUND_VIEW)
		var x := clampf(hero.position.x, -limit.x, limit.x)
		var z := clampf(hero.position.z, -limit.y, limit.y)
		floor_nodes[0].position = Vector3(x, 0, z)
		_place_roads(x, z)
		for mob in mobs.duplicate():
			if not mob.has_meta("tier") and mob.position.distance_to(hero.position) > view_radius and not mob.angry and mob != target and mob != tapped and mob != locked and mob != pet.locked and not is_same(mob, pet.prey):
				mobs.erase(mob)
				mob.bar.queue_free()
				mob.queue_free()

	if cinema:
		return
	if indoors:
		_hero_turn(delta)
		hall.update()
		return
	_solid()
	if portals and portals.check():
		return
	if _check_gate():  # papasok na: tigil na ang frame na ito
		return
	if down_timer > 0:
		down_timer -= delta
		if down_timer <= 0:
			if world == 0:  # sa graveyard babangon, may cinematic
				cinema = Graveyard.new()
				cinema.battle = self
				add_child(cinema)
			else:
				_apply_stats()
				hero.revive()  # babangon kung saan bumagsak
				_refresh()
		return
	for kind: String in food.keys():
		if int(Time.get_unix_time_from_system()) >= food[kind].until:
			_popup(hero.position, "%s wore off" % food[kind].name, Color("9fb0c8"))
			food.erase(kind)
			_food_changed()
	for slot: String in tonics.keys():
		if Time.get_unix_time_from_system() >= tonics[slot].until or tonics[slot].get("left", 1.0) <= 0:  # ubos ang shield
			_popup(hero.position, "%s wore off" % tonics[slot].name, Color("9fb0c8"))
			tonics.erase(slot)
			_food_changed()
	hero.shield = tonics.get("shield", {})
	var dot := MobSkills.tick(hero.fx, delta, hero.position.distance_to(bled_at) > 0.01)  # lason o sunog galing sa mob
	bled_at = hero.position
	if dot > 0 and hero.hp > 0:
		hero.hurt(dot * (1.0 - bonus("pve_guard")))
		_popup(hero.position, str(int(dot)), Color("b07aff"))
		_refresh()
		if hero.hp <= 0:
			_fall()
			return
	spawn_timer += delta
	bosses.update(delta)
	_update_respawns(delta)
	# Hindi kasama sa 8 ang boss; kasama ang may orasan pa.
	if spawn_timer > 2.0:
		var common := _common()
		# Habang may hinihintay na patay sa zone na ito, walang dagdag na lipat o bagong mob.
		if world == 0 and common >= NEAR_MOBS and not respawns.any(func(entry): return _in_my_zone(entry.clock.position)):
			_free_slot()
			common = _common()
		_fill_far(4)
		spawn_timer = 0.0
		for i in mini(NEAR_MOBS - common, 3):
			_spawn()

	_hero_turn(delta)
	player_attack.spirit_turn(delta)
	pet.turn(self, delta)
	for mob in mobs.duplicate():
		if is_instance_valid(mob) and mobs.has(mob) and mob.take_turn(self, delta):
			return


# Clear state: buhay ang hero at walang mob na humahabol.
func is_clear() -> bool:
	return hero.hp > 0 and not mobs.any(func(mob): return mob.angry and mob.hp > 0)


# Lock: hindi lilipat ng target hangga't hindi namamatay, lumalayo, o inaalis.
func _toggle_lock() -> void:
	if is_instance_valid(locked):
		locked = null
		return
	var pick: Unit = target if _lockable(target) else null
	if not pick:
		for mob in mobs:
			if _lockable(mob) and hunt.allows(mob) and (not pick or hero.position.distance_to(mob.position) < hero.position.distance_to(pick.position)):
				pick = mob
	if not pick:
		_popup(hero.position, "No target", Color("9fb0c8"))
		return
	locked = pick
	target = pick


func _lockable(mob: Variant) -> bool:
	return is_instance_valid(mob) and mob.hp > 0 and mobs.has(mob) and _near(mob.position)


func _update_locks() -> void:
	if not _lockable(locked) or hero.hp <= 0:
		locked = null
	controls.locked = locked != null
	controls.pet_locked = is_instance_valid(pet.locked)
	if controls.auto_attack_pressed:
		controls.auto_attack_pressed = false
		auto = not auto
		_store()
	if controls.auto_defend_pressed:
		controls.auto_defend_pressed = false
		defend = not defend
		_store()
	controls.auto_attack = auto
	controls.auto_defend = defend
	controls.tame_offer = tame.found if tame.offered else {}
	controls.tame_chance = tame.chance() if tame.offered else tame.CHANCE + bonus("tamer")
	var found := [locked, pet.locked]
	for i in 2:
		lock_rings[i].visible = is_instance_valid(found[i])
		if lock_rings[i].visible:
			lock_rings[i].position = found[i].position + Vector3(0, 0.12, 0)


func _hero_turn(delta: float) -> void:
	if controls.lock_pressed:
		controls.lock_pressed = false
		_toggle_lock()
	if controls.pet_lock_pressed:
		controls.pet_lock_pressed = false
		pet.toggle_lock(self)
	hero.cooldown -= delta * MobSkills.pace(hero.fx)
	skills.tick(delta)
	if MobSkills.held(hero.fx):  # na-stun o pinatulog
		controls.cast = ""
		controls.skill_pressed = false
		controls.tamer_pressed = false
		return
	if hero.fx.has("fear"):  # tumatakbo palayo sa pinakamalapit na galit na mob
		controls.cast = ""
		controls.skill_pressed = false
		var from: Unit
		for mob in mobs:
			if mob.angry and mob.hp > 0 and (not from or hero.position.distance_to(mob.position) < hero.position.distance_to(from.position)):
				from = mob
		if from:
			move_to = Vector3.INF
			_walk(hero.position + (hero.position - from.position).normalized() * 3.0, delta)
		return
	if controls.cast != "":
		player_attack.cast_learned(controls.cast, true)
		controls.cast = ""
	if controls.tamer_pressed:
		controls.tamer_pressed = false
		if tame.offered:
			tame._ritual()
			return
		_popup(hero.position, "No mob to tame", Color("9fb0c8"))
	if controls.skill_pressed:
		controls.skill_pressed = false
		if controls.skill_wait <= 0 and sp >= 30:
			player_attack.skill()
	var stick := controls.direction
	if stick != Vector2.ZERO:
		pan = Vector3.ZERO
		var step := Vector3(stick.x, 0, stick.y)
		move_to = Vector3.INF
		hero.face(hero.position + step)
		_walk(hero.position + step, delta * stick.length())
		if not controls.attacking:
			return
	elif move_to != Vector3.INF and not controls.attacking:
		hero.face(move_to)
		var blocked := _walk(move_to, delta)
		# Kapag may nakatayo sa mismong pupuntahan, ituring nang nakarating.
		if hero.position.distance_to(move_to) < (1.0 if blocked else 0.1):
			move_to = Vector3.INF
		return
	if mining.busy() and stick == Vector2.ZERO and not controls.attacking:
		return  # nagmimina: huwag kusang umalis para umatake
	player_attack.turn(delta, stick)


func _walk(to: Vector3, delta: float) -> bool:
	if hero.fx.has("root"):
		return false
	var next := hero.position.move_toward(_around(hero.position, to), derived.walk * MobSkills.pace(hero.fx) * delta)
	var blocked: bool = hero.step_to(_bounded(next))
	clock += delta
	if not hero.anim:
		hero.model.position.y = absf(sin(clock * 12.0)) * 0.15  # hakbang
	return blocked


func _popup(at: Vector3, text: String, color: Color) -> void:
	var label := Label3D.new()
	label.text = text
	label.modulate = color
	label.font_size = 96
	label.outline_size = 24
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.position = at + Vector3(randf_range(-0.3, 0.3), 1.6, 0)
	add_child(label)
	var tween := label.create_tween()
	tween.tween_property(label, "position:y", label.position.y + 1.2, 0.7)
	tween.tween_callback(label.queue_free)


func _reward(mob: Unit) -> void:
	mobs.erase(mob)
	# Auto Battle OFF: patay na ang pinindot na target, hinto na.
	if not auto and is_same(mob, tapped):
		hunt.finish()
	mob.bar.queue_free()
	if mob.has_meta("tier"):
		bosses.defeated(mob)  # hindi nata-tame ang boss
	else:
		tame.offer(mob)
		var clock_node := RespawnClock.new(mob.position, false)
		add_child(clock_node)
		respawns.append({"clock": clock_node, "left": MINI_RESPAWN if mob.data.get("boss", false) else randf_range(MOB_RESPAWN[0], MOB_RESPAWN[1]), "script": mob.get_script(), "data": mob.data, "level": mob.get_meta("level")})
	var tween := mob.create_tween()
	if mob.has_meta("tier"):  # boss: ipakita muna ang pagkamatay
		tween.tween_interval(mob.die())
	tween.tween_property(mob, "scale", Vector3.ONE * 0.01, 0.25)
	tween.tween_callback(mob.queue_free)
	_drop_loot(mob)


# Lumang save: apat ang Elemental slot; isa na lang ngayon. Ang sobra ay sa bag.
func _one_elemental() -> void:
	for n in range(1, 5):
		var old := "elemental_%d" % n
		if equip.has(old):
			if equip.has("elemental"):
				bag.append({"slot": "elemental", "name": equip[old]})
			else:
				equip.elemental = equip[old]
			equip.erase(old)
	for entry: Dictionary in bag + pet.gear:
		if String(entry.slot).begins_with("elemental_"):
			entry.slot = "elemental"


# Nasa lupa muna ang XP, Gold, at chest; makukuha pagkalipas ng 2 segundo.
func _drop_loot(mob: Unit) -> void:
	var drop := Loot.new()
	drop.battle = self
	drop.xp = mob.exp_reward
	drop.set_meta("level", mob.get_meta("level"))
	drop.gold = mob.get_meta("gold")
	if mob.has_meta("tier"):
		bosses.fill_drop(drop, mob)
	else:
		drop.items = Loot.roll(mob.get_meta("boss"))
		MobDrops.add(drop, mob.data.name)
		var wing := RareData.wing_roll(world)  # Hells Gates at Heavens lang
		if not wing.is_empty():
			drop.set_meta("rares", [wing])
		if randf() < bonus("drops"):  # gear set
			MobDrops.add(drop, mob.data.name)
	drop.position = Vector3(mob.position.x, 0, mob.position.z)
	pending_loot.append(drop)
	add_child(drop)


func collect(drop: Loot) -> void:
	pending_loot.erase(drop)
	drop.gold = roundi(drop.gold * (1.0 + bonus("fortune")))
	gold += drop.gold
	drop.xp = _gain_xp(drop.xp, drop.get_meta("level"))  # aktuwal na nakuhang XP
	_popup(hero.position, "+%dg  +%d XP" % [drop.gold, drop.xp], Color("ffd84a"))
	var found := {}
	var full := {}  # uri ng bag na puno na
	for i in drop.items:
		var item: String = Loot.ITEMS[i][0]
		# Kasya kung may bakanteng puwesto pa sa stack nito o sa bag.
		var type := ItemData.bag_of(item)
		if not add_item(item, 1):
			full[type] = true
			continue
		found[item] = found.get(item, 0) + 1
	var line := 0
	# Rare na gamit: laging pumapasok sa bag kahit puno, para hindi masayang.
	for entry in drop.get_meta("rares", []):
		bag.append(entry)
		line += 1
		_popup(hero.position + Vector3(0, line * 0.5, 0), "RARE! %s" % entry.name, Color("ff7ae0"))
	if drop.has_meta("gear"):  # extra gear para sa upgrade
		var extra: Dictionary = drop.get_meta("gear")
		bag.append(extra)
		line += 1
		_popup(hero.position + Vector3(0, line * 0.5, 0), "+1 %s" % Gear.full_name(extra.name, extra), Color("d9c08a"))
	if drop.has_meta("tame"):  # super rare: ang boss mismo ang bagong pet
		var form: Dictionary = drop.get_meta("tame")
		pet.resting.append({"form": pet.boss_form(form), "level": form.level, "xp": 0, "ready_at": 0})  # hindi napapalitan ang kasalukuyang pet
		line += 1
		_popup(hero.position + Vector3(0, line * 0.5, 0), "SUPER RARE! %s joined your Pet Bag!" % form.name, Color("ff7ae0"))
	for item in found:
		line += 1
		_popup(hero.position + Vector3(0, line * 0.5, 0), "+%d %s" % [found[item], item], Color("8fe0ff"))
	for type in full:
		line += 1
		_popup(hero.position + Vector3(0, line * 0.5, 0), "%s bag full!" % ItemData.BAG_TYPES[type].label, Color("ff6b5e"))
	_store()
	_refresh()


func bag_capacity(type: String) -> int:
	return bags[type].reduce(func(total, size): return total + size, 0)


func bag_used(type: String) -> int:
	return ItemData.used(type, bag, loot)


# Ilagay sa bag hangga't kasya; ibinabalik kung ilan ang nailagay.
func add_item(item: String, count: int) -> int:
	var added := mini(count, room_for(item))
	if added > 0:
		loot[item] = loot.get(item, 0) + added
	if added < count:  # puno na ang character: sa pet ang sobra
		added += pet.take(item, count - added)
	return added


# Ilan pa ng item na ito ang kasya sa bag ng character.
func room_for(item: String) -> int:
	var type := ItemData.bag_of(item)
	var have: int = loot.get(item, 0)
	return maxi(bag_capacity(type) - bag_used(type), 0) * ItemData.STACK + posmod(-have, ItemData.STACK)


# Magkabit o magpalit ng bag sa isang slot (0 = alisin). Ibinabalik ang dahilan kapag hindi puwede.
func equip_bag(type: String, slot: int, size: int) -> String:
	var old: int = bags[type][slot]
	if size == old:
		return "Already equipped"
	if size and bag_stock.get(size, 0) <= 0:
		return "No spare bag"
	if size == ItemData.DIMENSIONAL and bags[type].has(size):
		return "Only one Dimensional Bag per bag type"
	if bag_capacity(type) - old + size < bag_used(type):
		return "Items will not fit. Free some slots first."
	bags[type][slot] = size
	_swap_stock(old, size)
	return ""


func equip_pet_bag(type: String, size: int) -> String:
	var old: int = pet.bags[type]
	if size == old:
		return "Already equipped"
	if size == ItemData.DIMENSIONAL or (size and bag_stock.get(size, 0) <= 0):
		return "Not allowed"
	if size < pet.used(type):
		return "Items will not fit. Free some slots first."
	pet.bags[type] = size
	_swap_stock(old, size)
	return ""


# Ang hinubad ay babalik sa imbakan; ang ikinabit ay aalis doon.
func _swap_stock(old: int, size: int) -> void:
	if old:
		bag_stock[old] = bag_stock.get(old, 0) + 1
	if size:
		bag_stock[size] -= 1
	_store()


# Kunin agad ang mga drop bago umalis o ma-minimize, para walang mawala.
func _flush_loot() -> void:
	for drop in pending_loot.duplicate():
		drop.collect()


# Walang XP kapag ganito na kalaki ang lamang ng level ng character sa mob.
const NO_XP_GAP := 10
# Lamang ng level ng mob sa character:
const MISS_GAP := 4  # ganito pataas: laging miss ang atake at skill
const XP_BONUS := 0.05  # +5% XP kada level na mas mataas ang mob (+1 hanggang +3)
const XP_CUT := 0.1  # -10% XP kada level na mas mababa ang mob


# Ibinabalik ang XP na talagang nakuha.
func _gain_xp(amount: int, mob_level: int) -> int:
	var used := 0
	if level < WorldData.MAX_LEVEL and level - mob_level < NO_XP_GAP:
		var gap := mob_level - level
		var value := amount * (1.0 + gap * (XP_BONUS if gap > 0 else XP_CUT)) * (1.0 + bonus("wisdom"))
		used = int(value) + int(randf() < fmod(value, 1.0))  # ang butal ay nagiging tsansa ng +1
		xp += used
		var enhanced: PackedStringArray = pet.gain_xp(used)  # kasabay na lumalakas ang pet
		if enhanced and hero:
			_popup(hero.position + Vector3(0, 1.0, 0), ", ".join(enhanced), Color("ffd84a"))
	while level < WorldData.MAX_LEVEL and xp >= _need_xp():
		xp -= _need_xp()
		level += 1
		if auto_stats:
			StatData.auto_add(id, level, added)
		var line := 1
		for skill in skills.check(level):
			line += 1
			_popup(hero.position + Vector3(0, line * 0.5, 0), "NEW SKILL: %s" % SkillData.title(skill, id), Color("8fe0ff"))
		_apply_stats()
		_popup(hero.position + Vector3(0, 0.5, 0), "LEVEL UP!  +%d stat points" % StatData.POINTS_PER_LEVEL, Color("ffd84a"))
		if level == WorldData.MAX_LEVEL or level - mob_level >= NO_XP_GAP:
			used -= xp  # sobrang XP, hindi na binibilang
			xp = 0
	return used


func _fall() -> void:
	hero.fx.clear()
	_wear_down(DEATH_WEAR, func(_slot: String) -> bool: return true)
	down_timer = 3.0
	hero.fall()
	move_to = Vector3.INF
	tapped = null
	hunt.finish()
	sp = 100.0
	controls.skill_wait = 0.0
	skills.wait.clear()
	target = null
	for mob in mobs:
		mob.calm()
	pet.revive(hero)


func _store() -> void:
	if not indoors:  # sa loob ng castle, ang pinto pa rin ang puwesto sa labas
		save.set_value("player", "pos", null if new_area or not hero else [world, continent, hero.position])
		if not hunt.jump.is_empty():  # teleport: sa tabi ng piniling mob lalabas
			save.set_value("player", "pos", [0, hunt.jump[0], hunt.jump[1]])
	if not arrive_pos.is_empty():  # lumipat gamit ang portal
		save.set_value("player", "pos", arrive_pos)
	save.set_value("player", "hunt", hunt.kind)
	bosses.store(save)
	save.set_value(id, "level", level)
	save.set_value(id, "xp", xp)
	save.set_value(id, "added", added)
	save.set_value(id, "auto_stats", auto_stats)
	save.set_value("player", "gold", gold)
	save.set_value("player", "passes", passes)
	save.set_value(id, "equip", equip)
	save.set_value(id, "worn", worn)
	save.set_value(id, "bag", bag)
	save.set_value(id, "loot", loot)
	save.set_value(id, "bag_slots", bags)
	save.set_value(id, "bag_stock", bag_stock)
	save.set_value(id, "pet", pet.data())
	save.set_value(id, "skills", skills.data())
	mining.store(save)
	# Kung naglalakad pa, itala ang pupuntahan at oras para matuloy kahit isara ang app.
	var walking := hero != null and not new_area and move_to != Vector3.INF
	save.set_value("player", "walk", [world, continent, move_to, int(Time.get_unix_time_from_system())] if walking and not indoors else null)
	# Huling oras na naglaro, para sa offline reward. Kada 30 s lang nagbabago para hindi laging sumusulat.
	save.set_value(id, "seen", int(Time.get_unix_time_from_system()) / 30 * 30)
	save.set_value("settings", "quality", quality)
	save.set_value("settings", "view_radius", view_radius)
	save.set_value("settings", "auto", auto)
	save.set_value("settings", "pet_auto", pet_auto)
	save.set_value("settings", "pet_protect", pet_protect)
	save.set_value("settings", "pet_follow", pet_follow)
	save.set_value("settings", "pet_skill_auto", pet_skill_auto.duplicate())
	save.set_value(id, "foods", food)
	save.set_value(id, "tonics", tonics)
	save.set_value("settings", "player_skill_auto", player_skill_auto.duplicate())
	save.set_value("settings", "defend", defend)
	save.set_value("settings", "pet_range", pet_range)
	save.set_value("settings", "panel_hidden", panel_hidden.duplicate())
	save.set_value("settings", "potion_presets", potion_presets.duplicate(true))
	save.set_value("settings", "potion_auto_presets", potion_auto_presets.duplicate(true))
	save.set_value("settings", "potion_preset", potion_preset)
	save.set_value("settings", "potion_at", potion_at.duplicate())
	save.set_value("settings", "zoom", zoom)
	save.set_value("settings", "enemy_frame", enemy_frame.style if enemy_frame else save.get_value("settings", "enemy_frame", 0))
	save_timer = 0.0
	# Sa .tmp muna isinusulat para hindi masira ang save kapag namatay ang app habang nagsusulat.
	var path := HeroSelect.save_path()
	var data := save.encode_to_text()
	if data == last_saved:  # walang nagbago, hindi na kailangang sumulat
		return
	if save.save(path + ".tmp") != OK or DirAccess.rename_absolute(path + ".tmp", path) != OK:
		return
	last_saved = data
