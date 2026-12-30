extends Control

# LIVE 3D Home Screen + Modern Full-Screen 3D Car Showroom!
# - Home Screen: Sheru Bhai & his equipped supercar on the live Indian boulevard,
#   clean floating title typography, frosted glass pill HUD, and modern rounded nav buttons.
# - Car Showroom (GARAGE): Full-screen turntable showcase letting players preview ALL vehicles
#   (including locked ones with a sleek padlock badge & unlock price!), swipe/rotate in 360°,
#   inspect live stat bars, paint cars live with glossy color orbs, and upgrade ENG/N2O/GRIP!

const UPGRADE_MAX: int = 5
const UPGRADE_COSTS: Array[int] = [0, 200, 420, 750, 1200]

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _stage: Node3D
var _hero_data: Dictionary = {}
var _hero_car: Node3D
var _turntable: Node3D
var _turntable_ring_mat: StandardMaterial3D
var _showcase_t: float = 0.0
var _car_spin_deg: float = -28.0
var _drag_active: bool = false
var _drag_last_x: float = 0.0

# Home HUD elements
var _home_hud: Control
var _coins_lbl: Label
var _best_lbl: Label
var _play_btn: Button
var _drawer_panel: PanelContainer
var _drawer_list: VBoxContainer
var _drawer_kind: String = ""
var _style_tab: String = "suits"
var _daily_btn: GameIconButton
var _sound_btn: GameIconButton
var _settings_panel: SettingsPanel
var _hero_pop: float = 0.0

# Full-Screen 3D Car Showroom elements
var _showroom_open: bool = false
var _preview_idx: int = 0
var _showroom_hud: Control
var _sr_coins_lbl: Label
var _sr_counter_lbl: Label
var _sr_name_lbl: Label
var _sr_cat_lbl: Label
var _sr_lock_badge: PanelContainer
var _sr_lock_lbl: Label
var _sr_stat_bars: Array[ProgressBar] = []
var _sr_stat_vals: Array[Label] = []
var _sr_paint_row: HBoxContainer
var _sr_upgrade_row: HBoxContainer
var _sr_dots_row: HBoxContainer
var _sr_action_btn: Button
var _sr_hint_lbl: Label

# Shared fallback car materials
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
	_setup_showroom_hud()
	_refresh_labels()
	AudioManager.set_bgm_mode("menu")


func _init_stage_materials() -> void:
	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color("#0d1726")
	_mat_glass.roughness = 0.08
	_mat_glass.metallic = 0.78
	_mat_tire = StandardMaterial3D.new()
	_mat_tire.albedo_color = Color("#14151a")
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
	env.fog_density = 0.0018
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.90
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

	_build_turntable(_stage)
	_spawn_hero_lion(_stage)
	_spawn_car_by_id(str(SaveManager.data["selected_vehicle"]))

	_camera = Camera3D.new()
	_camera.fov = 54.0
	_camera.position = Vector3(0.35, 2.35, 2.65)
	_camera.look_at(Vector3(0.0, 1.45, -5.5), Vector3.UP)
	_stage.add_child(_camera)


func _build_turntable(parent: Node) -> void:
	# Sleek glowing showroom pedestal visible when GARAGE is open
	_turntable = Node3D.new()
	_turntable.position = Vector3(1.65, 0.02, -5.1)
	_turntable.visible = false

	var deck := MeshInstance3D.new()
	var dm := CylinderMesh.new()
	dm.top_radius = 3.15
	dm.bottom_radius = 3.35
	dm.height = 0.16
	dm.radial_segments = 48
	deck.mesh = dm
	var dmat := StandardMaterial3D.new()
	dmat.albedo_color = Color("#0c1322")
	dmat.metallic = 0.72
	dmat.roughness = 0.24
	deck.material_override = dmat
	deck.position.y = 0.08
	_turntable.add_child(deck)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 3.06
	rm.outer_radius = 3.22
	rm.rings = 48
	rm.ring_segments = 12
	ring.mesh = rm
	_turntable_ring_mat = StandardMaterial3D.new()
	_turntable_ring_mat.albedo_color = UiTheme.COLOR_CYAN
	_turntable_ring_mat.emission_enabled = true
	_turntable_ring_mat.emission = UiTheme.COLOR_CYAN
	_turntable_ring_mat.emission_energy_multiplier = 2.6
	ring.material_override = _turntable_ring_mat
	ring.position.y = 0.15
	_turntable.add_child(ring)

	var inner_ring := MeshInstance3D.new()
	var irm := TorusMesh.new()
	irm.inner_radius = 2.15
	irm.outer_radius = 2.21
	irm.rings = 40
	irm.ring_segments = 8
	inner_ring.mesh = irm
	inner_ring.material_override = _turntable_ring_mat
	inner_ring.position.y = 0.165
	_turntable.add_child(inner_ring)

	parent.add_child(_turntable)


func _spawn_hero_lion(parent: Node) -> void:
	if _hero_data.has("root"):
		var old_root: Node3D = _hero_data["root"] as Node3D
		if old_root:
			old_root.queue_free()
	_hero_data = ActorFactory.build_sheru_bhai()
	var hero_root: Node3D = _hero_data["root"] as Node3D
	hero_root.position = Vector3(-1.35, 0.0, -3.2)
	hero_root.rotation_degrees = Vector3(0.0, 162.0, 0.0)
	hero_root.visible = not _showroom_open
	parent.add_child(hero_root)
	if bool(_hero_data.get("is_custom", false)):
		var ap: AnimationPlayer = _hero_data.get("anim_player", null) as AnimationPlayer
		if ap:
			var idle_n: String = ActorFactory.find_anim_name(ap, "idle")
			if idle_n != "":
				ap.play(idle_n)
	_hero_pop = 1.0


func _spawn_car_by_id(vid: String) -> void:
	if _hero_car:
		_hero_car.queue_free()
	var spec: Dictionary = GameData.get_vehicle_spec(vid)
	var default_hex: String = str(spec.get("paint", "#f5f2ea"))
	var paint_hex: String = str(SaveManager.data["vehicle_paints"].get(vid, default_hex))
	var custom: Node3D = ActorFactory.try_load_glb("res://assets/models/%s.glb" % vid)
	if custom:
		ActorFactory.setup_vehicle_drive_anim(custom, false)
		if paint_hex.to_lower() != default_hex.to_lower():
			ActorFactory.tint_glb_body(custom, Color(paint_hex))
		_hero_car = custom
	else:
		var built: Dictionary = ActorFactory.build_stylized_car(
			Color(paint_hex),
			Color(paint_hex),
			true,
			_mat_glass,
			_mat_tire,
			_mat_rim,
			_mat_tail,
			_mat_head,
			_mat_trim,
			_mesh_wheel,
			_mesh_rim
		)
		_hero_car = built["root"] as Node3D
	var car_y: float = 0.17 if _showroom_open else 0.0
	_hero_car.position = Vector3(1.65, car_y, -5.1)
	_hero_car.rotation_degrees = Vector3(0.0, _car_spin_deg if _showroom_open else -28.0, 0.0)
	_stage.add_child(_hero_car)
	if _turntable_ring_mat:
		var is_owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
		var ring_col: Color = Color(paint_hex) if is_owned else UiTheme.COLOR_GOLD
		if not is_owned:
			ring_col = UiTheme.COLOR_RED
		_turntable_ring_mat.albedo_color = ring_col
		_turntable_ring_mat.emission = ring_col


func _setup_arcade_hud() -> void:
	_home_hud = Control.new()
	_home_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_home_hud)

	# TOP-LEFT: Sleek Circular Settings & Audio Toggle
	var top_l := HBoxContainer.new()
	top_l.position = Vector2(22, 18)
	top_l.add_theme_constant_override("separation", 10)
	_home_hud.add_child(top_l)

	var gear_btn: GameIconButton = UiTheme.make_icon_button("gear", Vector2(54, 54), UiTheme.COLOR_TEXT, "", Color(0.08, 0.14, 0.28, 0.80), true)
	gear_btn.pressed.connect(_open_settings)
	top_l.add_child(gear_btn)

	var is_muted: bool = bool(SaveManager.data["settings"]["muted"])
	_sound_btn = UiTheme.make_icon_button("sound_off" if is_muted else "sound_on", Vector2(54, 54), UiTheme.COLOR_GOLD, "", Color(0.08, 0.14, 0.28, 0.80), true)
	_sound_btn.pressed.connect(_toggle_mute)
	top_l.add_child(_sound_btn)

	# TOP-RIGHT: Sleek Frosted Pill Counters
	var top_r := HBoxContainer.new()
	top_r.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top_r.position = Vector2(-318, 18)
	top_r.add_theme_constant_override("separation", 10)
	_home_hud.add_child(top_r)

	var coin_p := PanelContainer.new()
	UiTheme.style_hud_panel(coin_p, UiTheme.COLOR_GOLD, 22, 18, 8)
	top_r.add_child(coin_p)
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 17)
	_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	coin_p.add_child(_coins_lbl)

	var best_p := PanelContainer.new()
	UiTheme.style_hud_panel(best_p, UiTheme.COLOR_CYAN, 22, 18, 8)
	top_r.add_child(best_p)
	_best_lbl = Label.new()
	_best_lbl.add_theme_font_size_override("font_size", 17)
	_best_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	best_p.add_child(_best_lbl)

	# TOP-CENTER: Clean Modern Floating Title (soft drop shadow, no clunky cartoon outline!)
	var logo_box := VBoxContainer.new()
	logo_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	logo_box.position = Vector2(-240, 14)
	logo_box.custom_minimum_size = Vector2(480, 92)
	logo_box.alignment = BoxContainer.ALIGNMENT_CENTER
	logo_box.add_theme_constant_override("separation", -4)
	logo_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_home_hud.add_child(logo_box)

	var h1 := Label.new()
	h1.text = "SHERU BHAI"
	h1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h1.add_theme_font_size_override("font_size", 48)
	h1.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	h1.add_theme_color_override("font_outline_color", Color(0.05, 0.08, 0.16, 0.72))
	h1.add_theme_constant_override("outline_size", 3)
	h1.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	h1.add_theme_constant_override("shadow_offset_y", 5)
	logo_box.add_child(h1)

	var sub := Label.new()
	sub.text = "THE BILLIONAIRE RUSH"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 15)
	sub.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	sub.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	sub.add_theme_constant_override("shadow_offset_y", 2)
	logo_box.add_child(sub)

	# BOTTOM-LEFT: Sleek Modern Glass Icon Dock
	var tabs := HBoxContainer.new()
	tabs.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	tabs.position = Vector2(20, -94)
	tabs.add_theme_constant_override("separation", 10)
	_home_hud.add_child(tabs)

	var style_btn: GameIconButton = UiTheme.make_icon_button("style", Vector2(72, 72), UiTheme.COLOR_PURPLE, "STYLE", Color(0.18, 0.10, 0.34, 0.80), false)
	style_btn.pressed.connect(func(): _toggle_drawer("style"))
	tabs.add_child(style_btn)

	var garage_btn: GameIconButton = UiTheme.make_icon_button("garage", Vector2(72, 72), UiTheme.COLOR_GOLD, "GARAGE", Color(0.14, 0.18, 0.30, 0.80), false)
	garage_btn.pressed.connect(_open_showroom)
	tabs.add_child(garage_btn)

	var world_btn: GameIconButton = UiTheme.make_icon_button("globe", Vector2(72, 72), UiTheme.COLOR_CYAN, "WORLDS", Color(0.06, 0.18, 0.30, 0.80), false)
	world_btn.pressed.connect(func(): _toggle_drawer("worlds"))
	tabs.add_child(world_btn)

	var mode_btn: GameIconButton = UiTheme.make_icon_button("flag", Vector2(72, 72), UiTheme.COLOR_ORANGE, "MODES", Color(0.24, 0.12, 0.22, 0.80), false)
	mode_btn.pressed.connect(func(): _toggle_drawer("modes"))
	tabs.add_child(mode_btn)

	_daily_btn = UiTheme.make_icon_button("gift", Vector2(72, 72), UiTheme.COLOR_PLAY_GREEN_LIGHT, "DAILY", Color(0.06, 0.24, 0.18, 0.80), false)
	_daily_btn.pressed.connect(func():
		var won_c: int = SaveManager.claim_daily()
		if won_c > 0:
			AudioManager.play_powerup()
		_refresh_labels()
	)
	tabs.add_child(_daily_btn)

	# BOTTOM-RIGHT: Sleek Luminous Emerald PLAY CTA
	_play_btn = Button.new()
	_play_btn.text = "PLAY"
	_play_btn.custom_minimum_size = Vector2(216, 74)
	_play_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_play_btn.position = Vector2(-240, -98)
	UiTheme.style_play_button(_play_btn, 28)
	_play_btn.pressed.connect(_on_play_pressed)
	_home_hud.add_child(_play_btn)

	# Right Slide-In Glass Drawer for Style / Worlds / Modes
	_drawer_panel = PanelContainer.new()
	_drawer_panel.visible = false
	_drawer_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_drawer_panel.position = Vector2(-368, -195)
	_drawer_panel.custom_minimum_size = Vector2(342, 384)
	_drawer_panel.size = Vector2(342, 384)
	UiTheme.style_modal_panel(_drawer_panel)
	_home_hud.add_child(_drawer_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(296, 336)
	_drawer_panel.add_child(scroll)
	_drawer_list = VBoxContainer.new()
	_drawer_list.add_theme_constant_override("separation", 10)
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_drawer_list)

	# Full Settings Modal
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
		AudioManager.set_bgm_mode("off" if m else "menu")
		if _sound_btn:
			_sound_btn.icon_kind = "sound_off" if m else "sound_on"
			_sound_btn.queue_redraw()
	)
	add_child(_settings_panel)


func _setup_showroom_hud() -> void:
	_showroom_hud = Control.new()
	_showroom_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_showroom_hud.visible = false
	_showroom_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_showroom_hud)

	# TOP-LEFT: Back Pill Button
	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.position = Vector2(22, 18)
	back_btn.custom_minimum_size = Vector2(108, 46)
	UiTheme.style_glass_button(back_btn, UiTheme.COLOR_TEXT_MUTED, 23, 14, 20, 8)
	back_btn.pressed.connect(_close_showroom)
	_showroom_hud.add_child(back_btn)

	# TOP-RIGHT: Live Coins Pill
	var sr_coin_p := PanelContainer.new()
	sr_coin_p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	sr_coin_p.position = Vector2(-176, 18)
	UiTheme.style_hud_panel(sr_coin_p, UiTheme.COLOR_GOLD, 22, 20, 9)
	_showroom_hud.add_child(sr_coin_p)
	_sr_coins_lbl = Label.new()
	_sr_coins_lbl.add_theme_font_size_override("font_size", 18)
	_sr_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	sr_coin_p.add_child(_sr_coins_lbl)

	# TOP-CENTER: Car Name, Category Badge & Lock Status Badge
	var header := VBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	header.position = Vector2(-260, 12)
	header.custom_minimum_size = Vector2(520, 110)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_showroom_hud.add_child(header)

	var top_meta := HBoxContainer.new()
	top_meta.alignment = BoxContainer.ALIGNMENT_CENTER
	top_meta.add_theme_constant_override("separation", 10)
	header.add_child(top_meta)

	var cat_badge := PanelContainer.new()
	UiTheme.style_pill_badge(cat_badge, UiTheme.COLOR_CYAN, 12, 3)
	top_meta.add_child(cat_badge)
	_sr_cat_lbl = Label.new()
	_sr_cat_lbl.add_theme_font_size_override("font_size", 12)
	_sr_cat_lbl.add_theme_color_override("font_color", UiTheme.COLOR_CYAN)
	cat_badge.add_child(_sr_cat_lbl)

	_sr_counter_lbl = Label.new()
	_sr_counter_lbl.add_theme_font_size_override("font_size", 13)
	_sr_counter_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	top_meta.add_child(_sr_counter_lbl)

	_sr_name_lbl = Label.new()
	_sr_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sr_name_lbl.add_theme_font_size_override("font_size", 32)
	_sr_name_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	_sr_name_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	_sr_name_constant_shadow(_sr_name_lbl, 3)
	header.add_child(_sr_name_lbl)

	# Sleek Floating Lock Indicator Badge (shown ONLY when previewing a locked car!)
	var lock_wrap := HBoxContainer.new()
	lock_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(lock_wrap)
	_sr_lock_badge = PanelContainer.new()
	UiTheme.style_pill_badge(_sr_lock_badge, UiTheme.COLOR_RED, 14, 5)
	lock_wrap.add_child(_sr_lock_badge)
	var lock_row := HBoxContainer.new()
	lock_row.add_theme_constant_override("separation", 6)
	lock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sr_lock_badge.add_child(lock_row)
	var lock_ico := GameIconButton.new()
	lock_ico.icon_kind = "lock"
	lock_ico.accent_color = Color("#fda4af")
	lock_ico.custom_minimum_size = Vector2(20, 20)
	lock_ico.size = Vector2(20, 20)
	lock_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lock_ico.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	lock_ico.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	lock_ico.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	lock_ico.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	lock_row.add_child(lock_ico)
	_sr_lock_lbl = Label.new()
	_sr_lock_lbl.add_theme_font_size_override("font_size", 13)
	_sr_lock_lbl.add_theme_color_override("font_color", Color("#ffe4e6"))
	lock_row.add_child(_sr_lock_lbl)

	# LEFT / RIGHT Circular Carousel Chevrons (preview ALL unlocked & locked cars!)
	var prev_btn: GameIconButton = UiTheme.make_icon_button("left", Vector2(60, 60), UiTheme.COLOR_TEXT, "", Color(0.06, 0.12, 0.22, 0.72), true)
	prev_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.position = Vector2(22, -48)
	prev_btn.pressed.connect(func(): _shift_preview(-1))
	_showroom_hud.add_child(prev_btn)

	var next_btn: GameIconButton = UiTheme.make_icon_button("right", Vector2(60, 60), UiTheme.COLOR_TEXT, "", Color(0.06, 0.12, 0.22, 0.72), true)
	next_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.position = Vector2(-82, -48)
	next_btn.pressed.connect(func(): _shift_preview(1))
	_showroom_hud.add_child(next_btn)

	# BOTTOM FROSTED SHOWROOM DOCK (Stats + Paint Orbs + Upgrades + Unlock/Equip CTA)
	var dock := PanelContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 18.0
	dock.offset_right = -18.0
	dock.offset_top = -170.0
	dock.offset_bottom = -14.0
	UiTheme.style_modal_panel(dock)
	_showroom_hud.add_child(dock)

	var dock_v := VBoxContainer.new()
	dock_v.add_theme_constant_override("separation", 8)
	dock.add_child(dock_v)

	# Carousel indicator dots strip
	_sr_dots_row = HBoxContainer.new()
	_sr_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_sr_dots_row.add_theme_constant_override("separation", 8)
	dock_v.add_child(_sr_dots_row)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 22)
	dock_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_v.add_child(dock_h)

	# Col 1: Visual Stat Bars (SPEED / ACCEL / GRIP / NITRO)
	var stats_col := VBoxContainer.new()
	stats_col.custom_minimum_size = Vector2(236, 0)
	stats_col.alignment = BoxContainer.ALIGNMENT_CENTER
	stats_col.add_theme_constant_override("separation", 6)
	dock_h.add_child(stats_col)

	var stat_defs: Array = [
		["SPEED", UiTheme.COLOR_CYAN],
		["ACCEL", UiTheme.COLOR_PLAY_GREEN_LIGHT],
		["GRIP", UiTheme.COLOR_PURPLE],
		["NITRO", UiTheme.COLOR_ORANGE],
	]
	for sd in stat_defs:
		var srow := HBoxContainer.new()
		srow.add_theme_constant_override("separation", 8)
		stats_col.add_child(srow)
		var slbl := Label.new()
		slbl.text = str(sd[0])
		slbl.custom_minimum_size = Vector2(54, 0)
		slbl.add_theme_font_size_override("font_size", 11)
		slbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
		srow.add_child(slbl)
		var bar := ProgressBar.new()
		bar.max_value = 100.0
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		UiTheme.style_stat_bar(bar, sd[1] as Color, 8.0)
		srow.add_child(bar)
		var val_lbl := Label.new()
		val_lbl.custom_minimum_size = Vector2(30, 0)
		val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		val_lbl.add_theme_font_size_override("font_size", 11)
		val_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
		srow.add_child(val_lbl)
		_sr_stat_bars.append(bar)
		_sr_stat_vals.append(val_lbl)

	# Col 2: Live Paint Orbs + Upgrade Chips
	var custom_col := VBoxContainer.new()
	custom_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	custom_col.alignment = BoxContainer.ALIGNMENT_CENTER
	custom_col.add_theme_constant_override("separation", 8)
	dock_h.add_child(custom_col)

	var paint_hdr := Label.new()
	paint_hdr.text = "PAINT  ·  DRAG CAR TO SPIN"
	paint_hdr.add_theme_font_size_override("font_size", 11)
	paint_hdr.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	custom_col.add_child(paint_hdr)

	_sr_paint_row = HBoxContainer.new()
	_sr_paint_row.add_theme_constant_override("separation", 10)
	custom_col.add_child(_sr_paint_row)

	_sr_upgrade_row = HBoxContainer.new()
	_sr_upgrade_row.add_theme_constant_override("separation", 8)
	custom_col.add_child(_sr_upgrade_row)

	# Col 3: Primary Action Pill (EQUIPPED / EQUIP / UNLOCK · PRICE)
	var cta_col := VBoxContainer.new()
	cta_col.custom_minimum_size = Vector2(210, 0)
	cta_col.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_col.add_theme_constant_override("separation", 5)
	dock_h.add_child(cta_col)

	_sr_action_btn = Button.new()
	_sr_action_btn.custom_minimum_size = Vector2(204, 58)
	_sr_action_btn.pressed.connect(_on_showroom_action)
	cta_col.add_child(_sr_action_btn)

	_sr_hint_lbl = Label.new()
	_sr_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sr_hint_lbl.add_theme_font_size_override("font_size", 11)
	_sr_hint_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	cta_col.add_child(_sr_hint_lbl)


func _sr_name_constant_shadow(lbl: Label, off_y: int) -> void:
	lbl.add_theme_constant_override("shadow_offset_y", off_y)


func _open_showroom() -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_showroom_open = true
	_home_hud.visible = false
	_showroom_hud.visible = true
	_turntable.visible = true
	if _hero_data.has("root"):
		var hr: Node3D = _hero_data["root"] as Node3D
		if hr:
			hr.visible = false
	var sel_id: String = str(SaveManager.data["selected_vehicle"])
	_preview_idx = 0
	for i in range(GameData.VEHICLES.size()):
		if str(GameData.VEHICLES[i]["id"]) == sel_id:
			_preview_idx = i
			break
	_car_spin_deg = -32.0
	_refresh_showroom()


func _close_showroom() -> void:
	_showroom_open = false
	_showroom_hud.visible = false
	_home_hud.visible = true
	_turntable.visible = false
	if _hero_data.has("root"):
		var hr: Node3D = _hero_data["root"] as Node3D
		if hr:
			hr.visible = true
	# Restore equipped (unlocked) hero vehicle on Home Screen!
	_spawn_car_by_id(str(SaveManager.data["selected_vehicle"]))
	_refresh_labels()


func _shift_preview(delta_i: int) -> void:
	var n: int = GameData.VEHICLES.size()
	_preview_idx = (_preview_idx + delta_i + n) % n
	_refresh_showroom()


func _get_vehicle_upgrade(vid: String, key: String) -> int:
	var all_up: Dictionary = SaveManager.data.get("vehicle_upgrades", {})
	var v_up: Dictionary = all_up.get(vid, {})
	return clampi(int(v_up.get(key, 1)), 1, UPGRADE_MAX)


func _set_vehicle_upgrade(vid: String, key: String, lv: int) -> void:
	if not SaveManager.data.has("vehicle_upgrades"):
		SaveManager.data["vehicle_upgrades"] = {}
	var all_up: Dictionary = SaveManager.data["vehicle_upgrades"]
	var v_dict: Dictionary = all_up.get(vid, {"engine": 1, "nitro": 1, "handling": 1})
	v_dict[key] = lv
	all_up[vid] = v_dict
	SaveManager.data["vehicle_upgrades"] = all_up
	SaveManager.persist()


func _refresh_showroom() -> void:
	var v: Dictionary = GameData.VEHICLES[_preview_idx]
	var vid: String = str(v["id"])
	var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
	var equipped: bool = (str(SaveManager.data["selected_vehicle"]) == vid)
	var price: int = int(v["price"])
	var coins: int = int(SaveManager.data["coins"])

	_spawn_car_by_id(vid)

	_sr_coins_lbl.text = "%d" % coins
	_sr_counter_lbl.text = "%d / %d" % [_preview_idx + 1, GameData.VEHICLES.size()]
	_sr_name_lbl.text = str(v["name"]).to_upper()
	_sr_cat_lbl.text = str(v["category"]).to_upper()
	_sr_lock_badge.visible = not owned
	if not owned:
		_sr_lock_lbl.text = "LOCKED  ·  %d COINS" % price

	# Carousel Dots
	for ch in _sr_dots_row.get_children():
		ch.queue_free()
	for i in range(GameData.VEHICLES.size()):
		var dv: Dictionary = GameData.VEHICLES[i]
		var d_owned: bool = SaveManager.data["unlocked_vehicles"].has(str(dv["id"]))
		var dot := Button.new()
		dot.text = ""
		dot.custom_minimum_size = Vector2(26 if i == _preview_idx else 10, 8)
		var dsb := StyleBoxFlat.new()
		if i == _preview_idx:
			dsb.bg_color = UiTheme.COLOR_CYAN if d_owned else UiTheme.COLOR_RED
		else:
			dsb.bg_color = Color(1.0, 1.0, 1.0, 0.34) if d_owned else Color(0.95, 0.38, 0.45, 0.34)
		dsb.set_corner_radius_all(4)
		dot.add_theme_stylebox_override("normal", dsb)
		dot.add_theme_stylebox_override("hover", dsb)
		dot.add_theme_stylebox_override("pressed", dsb)
		var target_i: int = i
		dot.pressed.connect(func():
			_preview_idx = target_i
			_refresh_showroom()
		)
		_sr_dots_row.add_child(dot)

	# Stat bars boosted by upgrades!
	var eng_lv: int = _get_vehicle_upgrade(vid, "engine")
	var n2o_lv: int = _get_vehicle_upgrade(vid, "nitro")
	var grip_lv: int = _get_vehicle_upgrade(vid, "handling")
	var spd_v: float = clampf((float(v["top_speed_kmh"]) / 380.0) * 100.0 + float(eng_lv - 1) * 3.5, 0.0, 100.0)
	var acc_v: float = clampf(float(v["acceleration"]) + float(eng_lv - 1) * 3.0, 0.0, 100.0)
	var hnd_v: float = clampf(float(v["handling"]) + float(grip_lv - 1) * 3.2, 0.0, 100.0)
	var nit_v: float = clampf(float(v["nitro_capacity"]) + float(n2o_lv - 1) * 3.5, 0.0, 100.0)
	var vals: Array[float] = [spd_v, acc_v, hnd_v, nit_v]
	for k in range(4):
		_sr_stat_bars[k].value = vals[k]
		_sr_stat_vals[k].text = "%d" % int(roundf(vals[k]))

	# Glossy Circular Paint Orbs (works on BOTH unlocked & previewed cars!)
	for ch in _sr_paint_row.get_children():
		ch.queue_free()
	var active_paint: String = str(SaveManager.data["vehicle_paints"].get(vid, str(v["paint"]))).to_lower()
	for sw in GameData.PAINT_SWATCHES:
		var shex: String = str(sw["hex"])
		var is_sel: bool = (active_paint == shex.to_lower())
		var sbtn := Button.new()
		sbtn.custom_minimum_size = Vector2(36, 36)
		sbtn.text = ""
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(shex)
		sb.border_color = Color.WHITE if is_sel else Color(1.0, 1.0, 1.0, 0.25)
		sb.set_border_width_all(3 if is_sel else 1)
		sb.set_corner_radius_all(18)
		sb.shadow_color = Color(Color(shex).r, Color(shex).g, Color(shex).b, 0.45 if is_sel else 0.15)
		sb.shadow_size = 8 if is_sel else 3
		sbtn.add_theme_stylebox_override("normal", sb)
		sbtn.add_theme_stylebox_override("hover", sb)
		sbtn.add_theme_stylebox_override("pressed", sb)
		sbtn.add_theme_stylebox_override("focus", sb)
		UiTheme.attach_juice(sbtn, 12)
		sbtn.pressed.connect(func():
			SaveManager.data["vehicle_paints"][vid] = shex
			SaveManager.persist()
			_spawn_car_by_id(vid)
			_refresh_showroom()
		)
		_sr_paint_row.add_child(sbtn)

	# Sleek Upgrade Chips (ENG / N2O / GRIP)
	for ch in _sr_upgrade_row.get_children():
		ch.queue_free()
	var up_defs: Array = [
		["engine", "ENG", eng_lv, UiTheme.COLOR_CYAN],
		["nitro", "N2O", n2o_lv, UiTheme.COLOR_ORANGE],
		["handling", "GRIP", grip_lv, UiTheme.COLOR_PURPLE],
	]
	for ud in up_defs:
		var ukey: String = str(ud[0])
		var ulbl: String = str(ud[1])
		var ulv: int = int(ud[2])
		var ucol: Color = ud[3] as Color
		var ubtn := Button.new()
		ubtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ubtn.custom_minimum_size = Vector2(96, 36)
		if not owned:
			ubtn.text = "%s LV.%d" % [ulbl, ulv]
			ubtn.disabled = true
			UiTheme.style_glass_button(ubtn, UiTheme.COLOR_TEXT_MUTED, 14, 11, 8, 6)
		elif ulv >= UPGRADE_MAX:
			ubtn.text = "%s MAX" % ulbl
			ubtn.disabled = true
			UiTheme.style_gold_cta(ubtn, 14, 11)
		else:
			var cost: int = UPGRADE_COSTS[ulv]
			ubtn.text = "%s LV.%d · %d" % [ulbl, ulv, cost]
			if coins >= cost:
				UiTheme.style_glass_button(ubtn, ucol, 14, 11, 8, 6)
			else:
				ubtn.disabled = true
				UiTheme.style_glass_button(ubtn, UiTheme.COLOR_TEXT_MUTED, 14, 11, 8, 6)
			ubtn.pressed.connect(func():
				if int(SaveManager.data["coins"]) >= cost:
					SaveManager.data["coins"] = int(SaveManager.data["coins"]) - cost
					_set_vehicle_upgrade(vid, ukey, ulv + 1)
					AudioManager.play_powerup()
					_refresh_showroom()
					_refresh_labels()
				else:
					AudioManager.play_stumble()
			)
		_sr_upgrade_row.add_child(ubtn)

	# Primary Action CTA
	if equipped:
		_sr_action_btn.text = "EQUIPPED"
		_sr_action_btn.disabled = true
		UiTheme.style_gold_cta(_sr_action_btn, 24, 17)
		_sr_hint_lbl.text = "READY FOR THE RUSH"
	elif owned:
		_sr_action_btn.text = "EQUIP"
		_sr_action_btn.disabled = false
		UiTheme.style_play_button(_sr_action_btn, 18)
		_sr_hint_lbl.text = "OWNED · TAP TO DRIVE"
	elif coins >= price:
		_sr_action_btn.text = "UNLOCK · %d" % price
		_sr_action_btn.disabled = false
		UiTheme.style_gold_cta(_sr_action_btn, 24, 17)
		_sr_hint_lbl.text = "PREVIEWING LOCKED CAR"
	else:
		_sr_action_btn.text = "LOCKED · %d" % price
		_sr_action_btn.disabled = true
		UiTheme.style_locked_button(_sr_action_btn, 24, 15)
		_sr_hint_lbl.text = "NEED %d MORE COINS" % (price - coins)


func _on_showroom_action() -> void:
	var v: Dictionary = GameData.VEHICLES[_preview_idx]
	var vid: String = str(v["id"])
	var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
	var price: int = int(v["price"])
	if owned:
		SaveManager.data["selected_vehicle"] = vid
		SaveManager.persist()
		AudioManager.play_powerup()
	elif int(SaveManager.data["coins"]) >= price:
		SaveManager.data["coins"] = int(SaveManager.data["coins"]) - price
		SaveManager.data["unlocked_vehicles"].append(vid)
		SaveManager.data["selected_vehicle"] = vid
		SaveManager.persist()
		AudioManager.play_powerup()
	else:
		AudioManager.play_stumble()
	_refresh_showroom()
	_refresh_labels()


func _input(event: InputEvent) -> void:
	if not _showroom_open:
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event as InputEventScreenTouch
		var vh: float = get_viewport_rect().size.y
		if t.pressed and t.position.y > 90.0 and t.position.y < vh - 180.0:
			_drag_active = true
			_drag_last_x = t.position.x
		elif not t.pressed:
			_drag_active = false
	elif event is InputEventScreenDrag and _drag_active:
		var d: InputEventScreenDrag = event as InputEventScreenDrag
		_car_spin_deg += (d.position.x - _drag_last_x) * 0.48
		_drag_last_x = d.position.x
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var vh: float = get_viewport_rect().size.y
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.position.y > 90.0 and mb.position.y < vh - 180.0:
				_drag_active = true
				_drag_last_x = mb.position.x
			elif not mb.pressed:
				_drag_active = false
	elif event is InputEventMouseMotion and _drag_active:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_car_spin_deg += (mm.position.x - _drag_last_x) * 0.48
		_drag_last_x = mm.position.x


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_showcase_t += dt
	var smooth: float = 1.0 - exp(-5.5 * dt)

	if _showroom_open:
		# Smooth zoom onto the rotating showroom turntable!
		if _camera:
			var target_pos := Vector3(1.65, 1.92, -0.55)
			_camera.position = _camera.position.lerp(target_pos, smooth)
			_camera.look_at(Vector3(1.65, 0.72, -5.1), Vector3.UP)
		if not _drag_active:
			_car_spin_deg += dt * 18.0
		if _hero_car:
			_hero_car.rotation_degrees.y = _car_spin_deg
		if _turntable:
			_turntable.rotation_degrees.y = _car_spin_deg * 0.35
	else:
		if _camera:
			var look_x: float = -0.75 if (_drawer_panel.visible and _drawer_kind == "style") else 0.0
			var cam_x: float = (-0.55 if (_drawer_panel.visible and _drawer_kind == "style") else 0.35) + sin(_showcase_t * 0.55) * 0.34
			_camera.position.x = lerpf(_camera.position.x, cam_x, smooth)
			_camera.position.y = lerpf(_camera.position.y, 2.32 + sin(_showcase_t * 0.9) * 0.06, smooth)
			_camera.position.z = lerpf(_camera.position.z, 2.65, smooth)
			_camera.look_at(Vector3(look_x, 1.48, -5.0), Vector3.UP)
		if _hero_car:
			_hero_car.rotation_degrees.y = lerpf(_hero_car.rotation_degrees.y, -28.0, smooth)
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
					hroot.rotation_degrees.y = lerpf(hroot.rotation_degrees.y, 162.0, smooth)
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
			_daily_btn.pulse_amount = fmod(_showcase_t * 1.4, 1.0) if SaveManager.can_claim_daily() else 0.0
			_daily_btn.queue_redraw()
		if _play_btn and not _play_btn.disabled and not _play_btn.is_pressed():
			_play_btn.pivot_offset = _play_btn.size * 0.5
			var ps: float = 1.0 + sin(_showcase_t * 3.2) * 0.024
			_play_btn.scale = Vector2(ps, ps)


func _on_play_pressed() -> void:
	_play_btn.disabled = true
	_play_btn.text = "GO!"
	PerfManager.load_scene_async("res://scenes/game.tscn")


func _toggle_mute() -> void:
	var muted: bool = not bool(SaveManager.data["settings"]["muted"])
	SaveManager.data["settings"]["muted"] = muted
	SaveManager.persist()
	AudioManager.set_bgm_mode("off" if muted else "menu")
	if _sound_btn:
		_sound_btn.icon_kind = "sound_off" if muted else "sound_on"
		_sound_btn.queue_redraw()


func _open_settings() -> void:
	_drawer_panel.visible = false
	if _settings_panel:
		_settings_panel.refresh_values()
		_settings_panel.visible = not _settings_panel.visible


func _refresh_labels() -> void:
	_coins_lbl.text = "%d" % int(SaveManager.data["coins"])
	_best_lbl.text = "BEST %d" % int(SaveManager.data["best_score"])
	if _sr_coins_lbl:
		_sr_coins_lbl.text = "%d" % int(SaveManager.data["coins"])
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
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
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
				UiTheme.style_gold_cta(cbtn, 14, 12)
			else:
				UiTheme.style_glass_button(cbtn, UiTheme.COLOR_PURPLE, 14, 12, 8, 7)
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

			var sw_panel := PanelContainer.new()
			var sw_sb := StyleBoxFlat.new()
			sw_sb.bg_color = Color(str(item["hex"]))
			sw_sb.set_corner_radius_all(12)
			sw_sb.border_color = Color(1.0, 1.0, 1.0, 0.35)
			sw_sb.set_border_width_all(1)
			sw_panel.add_theme_stylebox_override("panel", sw_sb)
			sw_panel.custom_minimum_size = Vector2(36, 44)
			row.add_child(sw_panel)

			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(210, 44)
			if equipped:
				btn.text = "%s  ·  ON" % str(item["name"])
				UiTheme.style_gold_cta(btn, 16, 13)
			elif owned:
				btn.text = str(item["name"])
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 16, 13)
			else:
				btn.text = "%s  ·  %d" % [str(item["name"]), price]
				UiTheme.style_glass_button(btn, UiTheme.COLOR_ORANGE, 16, 13)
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
	elif _drawer_kind == "worlds":
		title.text = "WORLDS"
		for bid in GameData.BIOME_ORDER:
			var selected: bool = (GameData.selected_biome == bid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 46)
			btn.text = str(GameData.BIOMES[bid]["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 16, 14)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 16, 14)
			btn.pressed.connect(func():
				GameData.selected_biome = bid
				_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
		var w_btn := Button.new()
		w_btn.custom_minimum_size = Vector2(260, 44)
		w_btn.text = "LIGHTING  ·  %s" % GameData.selected_weather.to_upper()
		UiTheme.style_glass_button(w_btn, UiTheme.COLOR_ORANGE, 16, 13)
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
			btn.custom_minimum_size = Vector2(260, 46)
			btn.text = str(m["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 16, 14)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_PURPLE, 16, 14)
			btn.pressed.connect(func():
				GameData.selected_mode = mid
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
