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
var _stage: Node3D
var _drawer_kind: String = ""
var _style_tab: String = "suits"
var _daily_btn: GameIconButton
var _sound_btn: GameIconButton
var _settings_panel: SettingsPanel
var _hero_pop: float = 0.0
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
	AudioManager.set_bgm_mode("menu")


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
	_stage = Node3D.new()
	add_child(_stage)

	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_density = 0.0020
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	_world_env.environment = env
	_stage.add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-34.0, 28.0, 0.0)
	_sun_light.shadow_enabled = false
	_stage.add_child(_sun_light)

	_world = WorldStreamer.new()
	_stage.add_child(_world)
	_world.setup(_sun_light, _world_env)
	_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)

	_spawn_hero_lion(_stage)
	_spawn_hero_car(_stage)

	_camera = Camera3D.new()
	_camera.fov = 54.0
	_camera.position = Vector3(0.35, 2.35, 2.65)
	_camera.look_at(Vector3(0.0, 1.45, -5.5), Vector3.UP)
	_stage.add_child(_camera)


func _spawn_hero_lion(parent: Node) -> void:
	if _hero_data.has("root"):
		var old_root: Node3D = _hero_data["root"] as Node3D
		if old_root:
			old_root.queue_free()
	_hero_data = ActorFactory.build_sheru_bhai()
	var hero_root: Node3D = _hero_data["root"] as Node3D
	hero_root.position = Vector3(-1.35, 0.0, -3.2)
	hero_root.rotation_degrees = Vector3(0.0, 162.0, 0.0)
	parent.add_child(hero_root)
	if bool(_hero_data.get("is_custom", false)):
		var ap: AnimationPlayer = _hero_data.get("anim_player", null) as AnimationPlayer
		if ap:
			var idle_n: String = ActorFactory.find_anim_name(ap, "idle")
			if idle_n != "":
				ap.play(idle_n)
	_hero_pop = 1.0


func _spawn_hero_car(parent: Node) -> void:
	if _hero_car:
		_hero_car.queue_free()
	var vid: String = str(SaveManager.data["selected_vehicle"])
	var custom: Node3D = ActorFactory.try_load_glb("res://assets/models/%s.glb" % vid)
	if custom:
		ActorFactory.setup_vehicle_drive_anim(custom, false)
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

	# TOP-LEFT: Compact Settings Gear + Sound Mute Toggle
	var top_l := HBoxContainer.new()
	top_l.position = Vector2(22, 18)
	top_l.add_theme_constant_override("separation", 10)
	root.add_child(top_l)

	var gear_btn: GameIconButton = UiTheme.make_icon_button("gear", Vector2(56, 56), UiTheme.COLOR_TEXT, "", Color(0.10, 0.24, 0.45, 0.90), true)
	gear_btn.pressed.connect(_open_settings)
	top_l.add_child(gear_btn)

	var is_muted: bool = bool(SaveManager.data["settings"]["muted"])
	_sound_btn = UiTheme.make_icon_button("sound_off" if is_muted else "sound_on", Vector2(56, 56), UiTheme.COLOR_GOLD, "", Color(0.10, 0.24, 0.45, 0.90), true)
	_sound_btn.pressed.connect(_toggle_mute)
	top_l.add_child(_sound_btn)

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

	# BOTTOM-LEFT: Chunky Square Arcade Icon Tabs (STYLE, GARAGE, WORLDS, MODES, DAILY)
	var tabs := HBoxContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tabs.position = Vector2(18, -96)
	tabs.add_theme_constant_override("separation", 8)
	root.add_child(tabs)

	var style_btn: GameIconButton = UiTheme.make_icon_button("style", Vector2(70, 74), UiTheme.COLOR_GOLD_LIGHT, "STYLE", Color(0.32, 0.16, 0.44, 0.94), false)
	style_btn.pressed.connect(func(): _toggle_drawer("style"))
	tabs.add_child(style_btn)

	var garage_btn: GameIconButton = UiTheme.make_icon_button("garage", Vector2(70, 74), UiTheme.COLOR_GOLD, "GARAGE", Color(0.11, 0.25, 0.48, 0.92), false)
	garage_btn.pressed.connect(func(): _toggle_drawer("garage"))
	tabs.add_child(garage_btn)

	var world_btn: GameIconButton = UiTheme.make_icon_button("globe", Vector2(70, 74), UiTheme.COLOR_CYAN, "WORLDS", Color(0.08, 0.28, 0.48, 0.92), false)
	world_btn.pressed.connect(func(): _toggle_drawer("worlds"))
	tabs.add_child(world_btn)

	var mode_btn: GameIconButton = UiTheme.make_icon_button("flag", Vector2(70, 74), Color("#ff8a3d"), "MODES", Color(0.32, 0.14, 0.28, 0.92), false)
	mode_btn.pressed.connect(func(): _toggle_drawer("modes"))
	tabs.add_child(mode_btn)

	_daily_btn = UiTheme.make_icon_button("gift", Vector2(70, 74), Color("#7cf29c"), "DAILY", Color(0.11, 0.34, 0.24, 0.92), false)
	_daily_btn.pressed.connect(func():
		var won_c: int = SaveManager.claim_daily()
		if won_c > 0:
			AudioManager.play_powerup()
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

	# Right Slide-In Drawer for Style / Garage / Worlds / Modes (updates LIVE 3D scene!)
	_drawer_panel = PanelContainer.new()
	_drawer_panel.visible = false
	_drawer_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_drawer_panel.position = Vector2(-372, -205)
	_drawer_panel.custom_minimum_size = Vector2(348, 396)
	_drawer_panel.size = Vector2(348, 396)
	UiTheme.style_modal_panel(_drawer_panel)
	root.add_child(_drawer_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(298, 348)
	_drawer_panel.add_child(scroll)
	_drawer_list = VBoxContainer.new()
	_drawer_list.add_theme_constant_override("separation", 9)
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_drawer_list)

	# Full Settings Modal (BGM/SFX sliders, Graphics, Touch Control sizing & layout)
	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-230, -220)
	_settings_panel.setup(false)
	_settings_panel.closed.connect(func():
		_settings_panel.visible = false
	)
	_settings_panel.controls_changed.connect(func():
		var m: bool = bool(SaveManager.data["settings"]["muted"])
		if m:
			AudioManager.set_bgm_mode("off")
		else:
			AudioManager.set_bgm_mode("menu")
		if _sound_btn:
			_sound_btn.icon_kind = "sound_off" if m else "sound_on"
			_sound_btn.queue_redraw()
	)
	root.add_child(_settings_panel)


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_showcase_t += dt
	# Gentle alive camera breathing sway + Sheru Bhai idle wave & live equip pop!
	if _camera:
		var look_x: float = -0.75 if (_drawer_panel.visible and _drawer_kind == "style") else 0.0
		var cam_x: float = (-0.55 if (_drawer_panel.visible and _drawer_kind == "style") else 0.35) + sin(_showcase_t * 0.55) * 0.36
		_camera.position.x = lerpf(_camera.position.x, cam_x, 1.0 - exp(-5.0 * dt))
		_camera.position.y = 2.32 + sin(_showcase_t * 0.9) * 0.07
		_camera.look_at(Vector3(look_x, 1.48, -5.0), Vector3.UP)
	if _hero_data.has("root"):
		var hroot: Node3D = _hero_data["root"] as Node3D
		if hroot:
			if _hero_pop > 0.0:
				_hero_pop = maxf(0.0, _hero_pop - dt * 3.8)
				var s_pop: float = 1.0 + sin(_hero_pop * PI) * 0.14
				hroot.scale = Vector3(s_pop, s_pop, s_pop)
			else:
				hroot.scale = Vector3.ONE
			if _drawer_panel.visible and _drawer_kind == "style":
				hroot.rotation_degrees.y = 162.0 + sin(_showcase_t * 1.1) * 32.0
			else:
				hroot.rotation_degrees.y = lerpf(hroot.rotation_degrees.y, 162.0, 1.0 - exp(-5.0 * dt))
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
	if _play_btn and not _play_btn.disabled and not _play_btn.is_pressed():
		_play_btn.pivot_offset = _play_btn.size * 0.5
		var ps: float = 1.0 + sin(_showcase_t * 3.4) * 0.032
		_play_btn.scale = Vector2(ps, ps)


func _on_play_pressed() -> void:
	_play_btn.disabled = true
	_play_btn.text = "GO!"
	PerfManager.load_scene_async("res://scenes/game.tscn")


func _toggle_mute() -> void:
	var muted: bool = not bool(SaveManager.data["settings"]["muted"])
	SaveManager.data["settings"]["muted"] = muted
	SaveManager.persist()
	if muted:
		AudioManager.set_bgm_mode("off")
	else:
		AudioManager.set_bgm_mode("menu")
	if _sound_btn:
		_sound_btn.icon_kind = "sound_off" if muted else "sound_on"
		_sound_btn.queue_redraw()


func _open_settings() -> void:
	_drawer_panel.visible = false
	if _settings_panel:
		_settings_panel.refresh_values()
		_settings_panel.visible = not _settings_panel.visible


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

	if _drawer_kind == "style":
		title.text = "SHERU STYLE"
		var cat_row := HBoxContainer.new()
		cat_row.add_theme_constant_override("separation", 6)
		_drawer_list.add_child(cat_row)
		for cat_pair in [["suits", "SUITS"], ["shades", "SHADES"], ["sneakers", "SHOES"]]:
			var cid: String = str(cat_pair[0])
			var clbl: String = str(cat_pair[1])
			var cbtn := Button.new()
			cbtn.text = clbl
			cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if _style_tab == cid:
				UiTheme.style_gold_cta(cbtn, 10, 12)
			else:
				UiTheme.style_glass_button(cbtn, UiTheme.COLOR_PURPLE, 10, 12, 6, 8)
			cbtn.pressed.connect(func():
				_style_tab = cid
				_rebuild_drawer()
			)
			cat_row.add_child(cbtn)

		var catalog: Array[Dictionary] = GameData.SUITS
		var sel_key: String = "selected_suit"
		var unl_key: String = "unlocked_suits"
		var fallback_id: String = "suit_white"
		if _style_tab == "shades":
			catalog = GameData.SHADES
			sel_key = "selected_shades"
			unl_key = "unlocked_shades"
			fallback_id = "shade_aviator"
		elif _style_tab == "sneakers":
			catalog = GameData.SNEAKERS
			sel_key = "selected_sneakers"
			unl_key = "unlocked_sneakers"
			fallback_id = "shoe_gold"

		var unlocked_list: Array = SaveManager.data.get(unl_key, [fallback_id])
		var active_id: String = str(SaveManager.data.get(sel_key, fallback_id))
		for item in catalog:
			var iid: String = str(item["id"])
			var owned: bool = unlocked_list.has(iid)
			var equipped: bool = (active_id == iid)
			var price: int = int(item["price"])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			_drawer_list.add_child(row)

			var swatch := ColorRect.new()
			swatch.color = Color(str(item["hex"]))
			swatch.custom_minimum_size = Vector2(28, 44)
			row.add_child(swatch)

			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(210, 46)
			if equipped:
				btn.text = "%s (ON)" % str(item["name"])
				UiTheme.style_gold_cta(btn, 12, 13)
			elif owned:
				btn.text = str(item["name"])
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 12, 13)
			else:
				btn.text = "%s  ·  %d" % [str(item["name"]), price]
				UiTheme.style_glass_button(btn, UiTheme.COLOR_ORANGE, 12, 13)
			btn.pressed.connect(func():
				var cur_unlocked: Array = SaveManager.data.get(unl_key, [fallback_id])
				if cur_unlocked.has(iid):
					SaveManager.data[sel_key] = iid
					SaveManager.persist()
					AudioManager.play_powerup()
					_spawn_hero_lion(_stage)
				elif int(SaveManager.data["coins"]) >= price:
					SaveManager.data["coins"] = int(SaveManager.data["coins"]) - price
					cur_unlocked.append(iid)
					SaveManager.data[unl_key] = cur_unlocked
					SaveManager.data[sel_key] = iid
					SaveManager.persist()
					AudioManager.play_powerup()
					_spawn_hero_lion(_stage)
				else:
					AudioManager.play_stumble()
				_refresh_labels()
				_rebuild_drawer()
			)
			row.add_child(btn)
	elif _drawer_kind == "garage":
		title.text = "GARAGE"
		for v in GameData.VEHICLES:
			var vid: String = str(v["id"])
			var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
			var equipped: bool = (str(SaveManager.data["selected_vehicle"]) == vid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 46)
			if equipped:
				btn.text = "%s (ON)" % str(v["name"])
				UiTheme.style_gold_cta(btn, 12, 13)
			elif owned:
				btn.text = str(v["name"])
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 12, 13)
			else:
				btn.text = "%s  ·  %d" % [str(v["name"]), int(v["price"])]
				UiTheme.style_glass_button(btn, UiTheme.COLOR_ORANGE, 12, 13)
			btn.pressed.connect(func():
				if owned:
					SaveManager.data["selected_vehicle"] = vid
					SaveManager.persist()
					AudioManager.play_powerup()
				elif int(SaveManager.data["coins"]) >= int(v["price"]):
					SaveManager.data["coins"] = int(SaveManager.data["coins"]) - int(v["price"])
					SaveManager.data["unlocked_vehicles"].append(vid)
					SaveManager.data["selected_vehicle"] = vid
					SaveManager.persist()
					AudioManager.play_powerup()
				else:
					AudioManager.play_stumble()
				_spawn_hero_car(_stage)
				_refresh_labels()
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)

		# Live Car Paint Swatches!
		var paint_lbl := Label.new()
		paint_lbl.text = "PAINT COLOR"
		paint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		paint_lbl.add_theme_font_size_override("font_size", 14)
		paint_lbl.add_theme_color_override("font_color", UiTheme.COLOR_CYAN)
		_drawer_list.add_child(paint_lbl)

		var swatch_row := HBoxContainer.new()
		swatch_row.alignment = BoxContainer.ALIGNMENT_CENTER
		swatch_row.add_theme_constant_override("separation", 6)
		_drawer_list.add_child(swatch_row)
		var sel_vid: String = str(SaveManager.data["selected_vehicle"])
		for sw in GameData.PAINT_SWATCHES:
			var shex: String = str(sw["hex"])
			var sbtn := Button.new()
			sbtn.custom_minimum_size = Vector2(36, 36)
			sbtn.text = ""
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(shex)
			sb.border_color = Color.WHITE if str(SaveManager.data["vehicle_paints"].get(sel_vid, "")) == shex else UiTheme.COLOR_OUTLINE
			sb.set_border_width_all(3)
			sb.set_corner_radius_all(18)
			sbtn.add_theme_stylebox_override("normal", sb)
			sbtn.add_theme_stylebox_override("hover", sb)
			sbtn.add_theme_stylebox_override("pressed", sb)
			UiTheme.attach_juice(sbtn, 16)
			sbtn.pressed.connect(func():
				SaveManager.data["vehicle_paints"][sel_vid] = shex
				SaveManager.persist()
				_spawn_hero_car(_stage)
				_rebuild_drawer()
			)
			swatch_row.add_child(sbtn)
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
