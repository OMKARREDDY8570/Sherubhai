extends Control

# LIVE 3D Subway Surfers-style Home Screen!
# Sheru Bhai stands front-and-center facing the camera next to his gleaming supercar
# on the live animated Indian boulevard, with floating outlined title typography,
# top-bar coin/crown badges, compact bottom icon tabs, and a chunky green PLAY button.

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _hero_data: Dictionary = {}
var _hero_car: Node3D
var _showcase_t: float = 0.0

var _coins_lbl: Label
var _best_lbl: Label
var _play_btn: Button
var _drawer_panel: PanelContainer
var _drawer_list: VBoxContainer
var _drawer_kind: String = ""
var _daily_btn: GameIconButton
var _mat_glass: StandardMaterial3D
var _mat_tire: StandardMaterial3D
var _mat_rim: StandardMaterial3D
var _mat_tail: StandardMaterial3D
var _mat_head: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mesh_wheel: CylinderMesh
var _mesh_rim: CylinderMesh


func _ready() -> void:
	_init_stage_materials()
	_setup_live_3d_stage()
	_setup_arcade_hud()
	_refresh_labels()


func _init_stage_materials() -> void:
	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color("#0f1a29")
	_mat_glass.roughness = 0.08
	_mat_glass.metallic = 0.72
	_mat_tire = StandardMaterial3D.new()
	_mat_tire.albedo_color = Color("#16171d")
	_mat_rim = StandardMaterial3D.new()
	_mat_rim.albedo_color = Color("#eef2f8")
	_mat_rim.metallic = 0.92
	_mat_tail = StandardMaterial3D.new()
	_mat_tail.albedo_color = Color("#ff2424")
	_mat_tail.emission_enabled = true
	_mat_tail.emission = Color("#ff1e1e")
	_mat_tail.emission_energy_multiplier = 2.6
	_mat_head = StandardMaterial3D.new()
	_mat_head.albedo_color = Color("#fff6d4")
	_mat_head.emission_enabled = true
	_mat_head.emission = Color("#ffe59e")
	_mat_head.emission_energy_multiplier = 2.2
	_mat_trim = StandardMaterial3D.new()
	_mat_trim.albedo_color = Color("#151821")
	_mesh_wheel = CylinderMesh.new()
	_mesh_wheel.top_radius = 0.38
	_mesh_wheel.bottom_radius = 0.38
	_mesh_wheel.height = 0.30
	_mesh_wheel.radial_segments = 14
	_mesh_rim = CylinderMesh.new()
	_mesh_rim.top_radius = 0.24
	_mesh_rim.bottom_radius = 0.24
	_mesh_rim.height = 0.33
	_mesh_rim.radial_segments = 10


func _setup_live_3d_stage() -> void:
	var stage := Node3D.new()
	add_child(stage)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_density = 0.0020
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	_world_env.environment = env
	stage.add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	_sun_light.shadow_enabled = false
	stage.add_child(_sun_light)

	_world = WorldStreamer.new()
	stage.add_child(_world)
	_world.setup(_sun_light, _world_env)
	_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)

	# Sheru Bhai hero pose facing the camera!
	_hero_data = ActorFactory.build_sheru_bhai()
	var hero_root: Node3D = _hero_data["root"] as Node3D
	hero_root.position = Vector3(-1.35, 0.0, -3.2)
	hero_root.rotation_degrees = Vector3(0.0, 162.0, 0.0)
	stage.add_child(hero_root)

	_spawn_hero_car(stage)

	_camera = Camera3D.new()
	_camera.fov = 54.0
	_camera.position = Vector3(0.35, 2.35, 2.65)
	_camera.look_at(Vector3(0.0, 1.45, -5.5), Vector3.UP)
	stage.add_child(_camera)


func _spawn_hero_car(parent: Node) -> void:
	if _hero_car:
		_hero_car.queue_free()
	var vid: String = str(SaveManager.data["selected_vehicle"])
	var custom: Node3D = ActorFactory.try_load_glb("res://assets/models/%s.glb" % vid)
	if custom:
		_hero_car = custom
	else:
		var paint_hex: String = str(SaveManager.data["vehicle_paints"].get(vid, "#f5f2ea"))
		var built: Dictionary = ActorFactory.build_stylized_car(Color(paint_hex), Color(paint_hex), true, _mat_glass, _mat_tire, _mat_rim, _mat_tail, _mat_head, _mat_trim, _mesh_wheel, _mesh_rim)
		_hero_car = built["root"] as Node3D
	_hero_car.position = Vector3(1.65, 0.0, -5.1)
	_hero_car.rotation_degrees = Vector3(0.0, -28.0, 0.0)
	parent.add_child(_hero_car)


func _setup_arcade_hud() -> void:
	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# TOP-LEFT: Compact Settings Gear Icon
	var gear_btn: GameIconButton = UiTheme.make_icon_button("gear", Vector2(56, 56), UiTheme.COLOR_TEXT, "", Color(0.10, 0.24, 0.45, 0.90), true)
	gear_btn.position = Vector2(22, 18)
	gear_btn.pressed.connect(_cycle_quality)
	root.add_child(gear_btn)

	# TOP-RIGHT: Compact Coin & Best Score Pill Counters (Subway Surfers style!)
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.position = Vector2(-310, 18)
	top_r.add_theme_constant_override("separation", 10)
	root.add_child(top_r)

	var coin_p := PanelContainer.new()
	UiTheme.style_hud_panel(coin_p, UiTheme.COLOR_GOLD, 18, 16, 7)
	top_r.add_child(coin_p)
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 18)
	_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	coin_p.add_child(_coins_lbl)

	var best_p := PanelContainer.new()
	UiTheme.style_hud_panel(best_p, UiTheme.COLOR_CYAN, 18, 16, 7)
	top_r.add_child(best_p)
	_best_lbl = Label.new()
	_best_lbl.add_theme_font_size_override("font_size", 18)
	_best_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	best_p.add_child(_best_lbl)

	# TOP-CENTER: Floating Bold Outlined Arcade Title (NO rectangle box!)
	var logo_box := VBoxContainer.new()
	logo_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo_box.position = Vector2(-240, 14)
	logo_box.custom_minimum_size = Vector2(480, 96)
	logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_box.add_theme_constant_override("separation", -6)
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(logo_box)

	var h1 := Label.new()
	h1.text = "SHERU BHAI"
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h1.add_theme_font_size_override("font_size", 52)
	h1.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	h1.add_theme_color_override("font_outline_color", UiTheme.COLOR_OUTLINE)
	h1.add_theme_constant_override("outline_size", 10)
	h1.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	h1.add_theme_constant_override("shadow_offset_y", 5)
	logo_box.add_child(h1)

	var sub := Label.new()
	sub.text = "BILLIONAIRE RUSH"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 19)
	sub.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	sub.add_theme_color_override("font_outline_color", UiTheme.COLOR_OUTLINE)
	sub.add_theme_constant_override("outline_size", 6)
	logo_box.add_child(sub)

	# BOTTOM-LEFT: Chunky Square Arcade Icon Tabs (GARAGE, WORLDS, MODES, DAILY)
	var tabs := HBoxContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tabs.position = Vector2(22, -98)
	tabs.add_theme_constant_override("separation", 12)
	root.add_child(tabs)

	var garage_btn: GameIconButton = UiTheme.make_icon_button("garage", Vector2(78, 76), UiTheme.COLOR_GOLD, "GARAGE", Color(0.11, 0.25, 0.48, 0.92), false)
	garage_btn.pressed.connect(func(): _toggle_drawer("garage"))
	tabs.add_child(garage_btn)

	var world_btn: GameIconButton = UiTheme.make_icon_button("globe", Vector2(78, 76), UiTheme.COLOR_CYAN, "WORLDS", Color(0.08, 0.28, 0.48, 0.92), false)
	world_btn.pressed.connect(func(): _toggle_drawer("worlds"))
	tabs.add_child(world_btn)

	var mode_btn: GameIconButton = UiTheme.make_icon_button("flag", Vector2(78, 76), Color("#ff8a3d"), "MODES", Color(0.32, 0.14, 0.28, 0.92), false)
	mode_btn.pressed.connect(func(): _toggle_drawer("modes"))
	tabs.add_child(mode_btn)

	_daily_btn = UiTheme.make_icon_button("gift", Vector2(78, 76), Color("#7cf29c"), "DAILY", Color(0.11, 0.34, 0.24, 0.92), false)
	_daily_btn.pressed.connect(func():
		SaveManager.claim_daily()
		_refresh_labels()
	)
	tabs.add_child(_daily_btn)

	# BOTTOM-RIGHT: Chunky Vibrant Green PLAY Button!
	_play_btn = Button.new()
	_play_btn.text = "PLAY"
	_play_btn.custom_minimum_size = Vector2(210, 82)
	_play_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_btn.position = Vector2(-236, -104)
	UiTheme.style_play_button(_play_btn, 32)
	_play_btn.pressed.connect(_on_play_pressed)
	root.add_child(_play_btn)

	# Right Slide-In Drawer for Garage / Worlds / Modes (updates LIVE 3D scene!)
	_drawer_panel = PanelContainer.new()
	_drawer_panel.visible = false
	_drawer_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_drawer_panel.position = Vector2(-366, -195)
	_drawer_panel.custom_minimum_size = Vector2(340, 390)
	_drawer_panel.size = Vector2(340, 390)
	UiTheme.style_modal_panel(_drawer_panel)
	root.add_child(_drawer_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(290, 340)
	_drawer_panel.add_child(scroll)
	_drawer_list = VBoxContainer.new()
	_drawer_list.add_theme_constant_override("separation", 10)
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_drawer_list)


func _process(delta: float) -> void:
	_showcase_t += minf(delta, 0.05)
	# Gentle alive camera breathing sway + Sheru Bhai idle wave!
	if _camera:
		_camera.position.x = 0.35 + sin(_showcase_t * 0.55) * 0.42
		_camera.position.y = 2.35 + sin(_showcase_t * 0.9) * 0.08
		_camera.look_at(Vector3(0.0, 1.48, -5.5), Vector3.UP)
	if not bool(_hero_data.get("is_custom", true)):
		var arm_r: Node3D = _hero_data["arm_r"] as Node3D
		var arm_l: Node3D = _hero_data["arm_l"] as Node3D
		var tail: Node3D = _hero_data["tail"] as Node3D
		if arm_r:
			arm_r.rotation.z = 0.25 + sin(_showcase_t * 2.4) * 0.14
			arm_r.rotation.x = -0.35 + sin(_showcase_t * 1.6) * 0.10
		if arm_l:
			arm_l.rotation.z = -0.15
		if tail:
			tail.rotation.y = sin(_showcase_t * 2.0) * 0.45
	if _daily_btn:
		_daily_btn.pulse_amount = fmod(_showcase_t * 1.5, 1.0) if SaveManager.can_claim_daily() else 0.0
		_daily_btn.queue_redraw()
	if _play_btn and not _play_btn.disabled:
		var ps: float = 1.0 + sin(_showcase_t * 3.4) * 0.03
		_play_btn.scale = Vector2(ps, ps)


func _on_play_pressed() -> void:
	_play_btn.disabled = true
	_play_btn.text = "GO!"
	PerfManager.load_scene_async("res://scenes/game.tscn")


func _cycle_quality() -> void:
	var qs: Array[String] = ["medium", "low", "high"]
	var cur: String = str(SaveManager.data["settings"].get("graphics", "medium"))
	var nxt: String = qs[(qs.find(cur) + 1) % qs.size()]
	SaveManager.data["settings"]["graphics"] = nxt
	SaveManager.persist()
	PerfManager.apply_graphics_preset(nxt)


func _refresh_labels() -> void:
	_coins_lbl.text = "%d" % int(SaveManager.data["coins"])
	_best_lbl.text = "BEST %d" % int(SaveManager.data["best_score"])
	_daily_btn.disabled = not SaveManager.can_claim_daily()
	_daily_btn.sub_label = "DAILY" if SaveManager.can_claim_daily() else "DONE"
	_daily_btn.queue_redraw()


func _toggle_drawer(kind: String) -> void:
	if _drawer_panel.visible and _drawer_kind == kind:
		_drawer_panel.visible = false
		return
	_drawer_kind = kind
	_drawer_panel.visible = true
	_rebuild_drawer()


func _rebuild_drawer() -> void:
	for child in _drawer_list.get_children():
		child.queue_free()

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	_drawer_list.add_child(title)

	if _drawer_kind == "garage":
		title.text = "GARAGE"
		for v in GameData.VEHICLES:
			var vid: String = str(v["id"])
			var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
			var equipped: bool = (str(SaveManager.data["selected_vehicle"]) == vid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 50)
			if equipped:
				btn.text = "%s (ON)" % str(v["name"])
				UiTheme.style_gold_cta(btn, 12, 14)
			elif owned:
				btn.text = str(v["name"])
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 12, 14)
			else:
				btn.text = "%s  ·  %d" % [str(v["name"]), int(v["price"])]
				UiTheme.style_glass_button(btn, UiTheme.COLOR_ORANGE, 12, 14)
			btn.pressed.connect(func():
				if owned:
					SaveManager.data["selected_vehicle"] = vid
					SaveManager.persist()
				elif int(SaveManager.data["coins"]) >= int(v["price"]):
					SaveManager.data["coins"] = int(SaveManager.data["coins"]) - int(v["price"])
					SaveManager.data["unlocked_vehicles"].append(vid)
					SaveManager.data["selected_vehicle"] = vid
					SaveManager.persist()
				_spawn_hero_car(_world.get_parent())
				_refresh_labels()
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
	elif _drawer_kind == "worlds":
		title.text = "WORLDS"
		for bid in GameData.BIOME_ORDER:
			var selected: bool = (GameData.selected_biome == bid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 48)
			btn.text = str(GameData.BIOMES[bid]["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 12, 14)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 12, 14)
			btn.pressed.connect(func():
				GameData.selected_biome = bid
				_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
		var w_btn := Button.new()
		w_btn.custom_minimum_size = Vector2(260, 46)
		w_btn.text = "TIME: %s" % GameData.selected_weather.to_upper()
		UiTheme.style_glass_button(w_btn, UiTheme.COLOR_ORANGE, 12, 14)
		w_btn.pressed.connect(func():
			var ws: Array[String] = ["sunset", "day", "night", "monsoon"]
			GameData.selected_weather = ws[(ws.find(GameData.selected_weather) + 1) % ws.size()]
			_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)
			_rebuild_drawer()
		)
		_drawer_list.add_child(w_btn)
	else:
		title.text = "MODES"
		for m in GameData.GAME_MODES:
			var mid: String = str(m["id"])
			var selected: bool = (GameData.selected_mode == mid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 48)
			btn.text = str(m["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 12, 14)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_PURPLE, 12, 14)
			btn.pressed.connect(func():
				GameData.selected_mode = mid
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
