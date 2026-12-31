extends Control

# LIVE 3D Home Screen + Modern Full-Screen 3D Car Showroom!
# - Home Screen: Sheru Bhai & his equipped supercar on the live Indian boulevard,
#   clean floating title typography, frosted glass pill HUD, and modern rounded nav buttons.
# - Car Showroom (GARAGE): Full-screen turntable showcase letting players preview ALL vehicles
#   (including locked ones with a sleek padlock badge & unlock price!), swipe/rotate in 360°,
#   inspect live stat bars, paint cars live with glossy color orbs, and upgrade ENG/N2O/GRIP!

const UPGRADE_MAX: int = 5
const UPGRADE_COSTS: Array[int] = [0, 200, 420, 750, 1200]
const LION_HOME_POS := Vector3(-1.82, 0.0, -3.35)
const CAR_HOME_POS := Vector3(1.56, 0.0, -4.95)
const CAR_HOME_YAW: float = -40.0

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _stage: Node3D
var _hero_data: Dictionary = {}
var _hero_car: Node3D
var _shadow_lion: MeshInstance3D
var _shadow_car: MeshInstance3D
var _turntable: Node3D
var _turntable_ring_mat: StandardMaterial3D
var _showcase_t: float = 0.0
var _car_spin_deg: float = -32.0
var _drag_active: bool = false
var _drag_last_x: float = 0.0

# Home HUD elements
var _home_hud: Control
var _coins_lbl: Label
var _best_lbl: Label
var _play_btn: Button
var _play_sub_lbl: Label
var _drawer_panel: PanelContainer
var _drawer_list: VBoxContainer
var _drawer_kind: String = ""
var _sound_btn: GameIconButton
var _settings_panel: SettingsPanel
var _hero_pop: float = 0.0
var _home_next_btn: Button
var _home_next_bar: ProgressBar
var _home_next_lbl: Label
var _home_next_sub_lbl: Label
var _home_next_idx: int = -1

# Modern Lobby Profile, Quick Chips & Unified Dock state
var _prof_lvl_lbl: Label
var _prof_rank_lbl: Label
var _prof_xp_bar: ProgressBar
var _world_chip_lbl: Label
var _mode_chip_lbl: Label
var _car_chip_lbl: Label
var _dock_sub_labels: Dictionary = {}
var _dock_badges: Dictionary = {}
var _modal_dim: ColorRect
var _missions_modal: PanelContainer
var _missions_list: VBoxContainer
var _daily_modal: PanelContainer
var _daily_grid: HBoxContainer
var _daily_claim_btn: Button
var _daily_status_lbl: Label
var _profile_modal: PanelContainer
var _profile_body: VBoxContainer
var _daily_pulse_dot: Control

# Full-Screen 3D Car Showroom elements
var _showroom_open: bool = false
var _preview_idx: int = 0
var _showroom_hud: Control
var _sr_coins_lbl: Label
var _sr_counter_lbl: Label
var _sr_name_lbl: Label
var _sr_cat_lbl: Label
var _sr_speed_lbl: Label
var _sr_lock_badge: PanelContainer
var _sr_lock_lbl: Label
var _sr_unlock_bar: ProgressBar
var _sr_unlock_bar_lbl: Label
var _sr_unlock_wrap: VBoxContainer
var _sr_stat_bars: Array[ProgressBar] = []
var _sr_stat_vals: Array[Label] = []
var _sr_paint_row: HBoxContainer
var _sr_upgrade_row: HBoxContainer
var _sr_dots_row: HBoxContainer
var _sr_action_btn: Button
var _sr_hint_lbl: Label

# Full-Screen 3D Character Dress Studio (STYLE) elements
var _style_open: bool = false
var _style_tab: String = "suits"
var _style_idx: int = 0
var _lion_spin_deg: float = 162.0
var _style_hud: Control
var _st_coins_lbl: Label
var _st_cat_lbl: Label
var _st_counter_lbl: Label
var _st_name_lbl: Label
var _st_lock_badge: PanelContainer
var _st_lock_lbl: Label
var _st_unlock_wrap: VBoxContainer
var _st_unlock_bar: ProgressBar
var _st_unlock_bar_lbl: Label
var _st_tabs_row: HBoxContainer
var _st_swatch_row: HBoxContainer
var _st_dots_row: HBoxContainer
var _st_action_btn: Button
var _st_hint_lbl: Label
var _st_preview_swatch: Color = Color.WHITE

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
	_setup_style_hud()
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

	# Warm golden hero fill/rim light so Sheru Bhai & supercar pop with sculptural depth
	var hero_fill := OmniLight3D.new()
	hero_fill.position = Vector3(-0.2, 3.6, -1.0)
	hero_fill.light_color = Color("#ffe7c2")
	hero_fill.light_energy = 1.75
	hero_fill.omni_range = 16.0
	_stage.add_child(hero_fill)

	_world = WorldStreamer.new()
	_stage.add_child(_world)
	_world.setup(_sun_light, _world_env)
	_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)

	_build_turntable(_stage)
	# Soft grounded contact shadows directly under Sheru Bhai & Hero Supercar (off dashed lane lines!)
	_shadow_lion = _make_contact_shadow(LION_HOME_POS + Vector3(0.0, 0.015, 0.0), Vector2(1.55, 1.25), 0.62)
	_shadow_car = _make_contact_shadow(CAR_HOME_POS + Vector3(0.0, 0.015, 0.0), Vector2(3.30, 5.40), 0.68, CAR_HOME_YAW)
	_stage.add_child(_shadow_lion)
	_stage.add_child(_shadow_car)
	_spawn_hero_lion(_stage)
	_spawn_car_by_id(str(SaveManager.data["selected_vehicle"]))

	_camera = Camera3D.new()
	_camera.fov = 50.0
	_camera.position = Vector3(0.18, 2.08, 2.52)
	_camera.look_at(Vector3(0.0, 1.32, -4.95), Vector3.UP)
	_stage.add_child(_camera)


func _make_contact_shadow(pos: Vector3, sz: Vector2, alpha: float = 0.58, yaw_deg: float = 0.0) -> MeshInstance3D:
	var grad := Gradient.new()
	grad.set_color(0, Color(0.0, 0.0, 0.0, alpha))
	grad.set_color(1, Color(0.0, 0.0, 0.0, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 128
	gt.height = 128
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = gt
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var pm := PlaneMesh.new()
	pm.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees.y = yaw_deg
	return mi


func _make_scrim_rect(top_to_bottom: bool, max_alpha: float) -> TextureRect:
	var grad := Gradient.new()
	if top_to_bottom:
		grad.set_color(0, Color(0.02, 0.05, 0.11, max_alpha))
		grad.set_color(1, Color(0.02, 0.05, 0.11, 0.0))
	else:
		grad.set_color(0, Color(0.02, 0.05, 0.11, 0.0))
		grad.set_color(1, Color(0.02, 0.05, 0.11, max_alpha))
	var gt := GradientTexture2D.new()
	gt.gradient = grad
	gt.fill_from = Vector2(0.0, 0.0)
	gt.fill_to = Vector2(0.0, 1.0)
	gt.width = 16
	gt.height = 128
	var tr := TextureRect.new()
	tr.texture = gt
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return tr


func _make_mini_icon(kind: String, col: Color, sz: float = 20.0) -> GameIconButton:
	var ic := GameIconButton.new()
	ic.icon_kind = kind
	ic.accent_color = col
	ic.custom_minimum_size = Vector2(sz, sz)
	ic.size = Vector2(sz, sz)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	ic.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	ic.add_theme_stylebox_override("pressed", StyleBoxEmpty.new())
	ic.add_theme_stylebox_override("disabled", StyleBoxEmpty.new())
	return ic


func _build_turntable(parent: Node) -> void:
	# Sleek glowing showroom pedestal visible when GARAGE or STYLE is open
	_turntable = Node3D.new()
	_turntable.position = CAR_HOME_POS + Vector3(0.0, 0.02, 0.0)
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
	hero_root.position = LION_HOME_POS
	hero_root.rotation_degrees = Vector3(0.0, _lion_spin_deg if _style_open else 156.0, 0.0)
	hero_root.visible = not _showroom_open
	parent.add_child(hero_root)
	if bool(_hero_data.get("is_custom", false)):
		var ap: AnimationPlayer = _hero_data.get("anim_player", null) as AnimationPlayer
		if ap:
			var idle_n: String = ActorFactory.find_anim_name(ap, "idle")
			if idle_n != "":
				ap.play(idle_n)
	_hero_pop = 1.0


func _spawn_hero_lion_preview(suit_hex: String, shade_hex: String, shoe_hex: String, suit_id: String, shade_id: String, shoe_id: String) -> void:
	if _hero_data.has("root"):
		var old_root: Node3D = _hero_data["root"] as Node3D
		if old_root:
			old_root.queue_free()
	var prev_suit: String = str(SaveManager.data.get("selected_suit", "suit_white"))
	var prev_shade: String = str(SaveManager.data.get("selected_shades", "shade_aviator"))
	var prev_shoe: String = str(SaveManager.data.get("selected_sneakers", "shoe_gold"))
	# Temporarily swap in memory only (no persist!) so ActorFactory builds the exact preview look
	SaveManager.data["selected_suit"] = suit_id
	SaveManager.data["selected_shades"] = shade_id
	SaveManager.data["selected_sneakers"] = shoe_id
	_hero_data = ActorFactory.build_sheru_bhai()
	SaveManager.data["selected_suit"] = prev_suit
	SaveManager.data["selected_shades"] = prev_shade
	SaveManager.data["selected_sneakers"] = prev_shoe

	var hero_root: Node3D = _hero_data["root"] as Node3D
	hero_root.position = LION_HOME_POS + Vector3(0.0, 0.17 if _style_open else 0.0, 0.0)
	hero_root.rotation_degrees = Vector3(0.0, _lion_spin_deg if _style_open else 156.0, 0.0)
	hero_root.visible = not _showroom_open
	_stage.add_child(hero_root)
	if bool(_hero_data.get("is_custom", false)):
		ActorFactory.tint_lion_style(hero_root, Color(suit_hex), Color(shade_hex), Color(shoe_hex))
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
		ActorFactory.attach_hypercar_rear_detail(custom, false)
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
	_hero_car.position = CAR_HOME_POS + Vector3(0.0, car_y, 0.0)
	_hero_car.rotation_degrees = Vector3(0.0, _car_spin_deg if _showroom_open else CAR_HOME_YAW, 0.0)
	_stage.add_child(_hero_car)
	if _turntable_ring_mat:
		var is_owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
		var ring_col: Color = Color(paint_hex) if is_owned else UiTheme.COLOR_RED
		_turntable_ring_mat.albedo_color = ring_col
		_turntable_ring_mat.emission = ring_col


func _setup_arcade_hud() -> void:
	_home_hud = Control.new()
	_home_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_home_hud)

	# Atmospheric gradient scrims for crisp AAA readability without dimming the 3D scene
	var top_scrim: TextureRect = _make_scrim_rect(true, 0.62)
	top_scrim.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_scrim.offset_bottom = 148.0
	_home_hud.add_child(top_scrim)

	var bot_scrim: TextureRect = _make_scrim_rect(false, 0.72)
	bot_scrim.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	bot_scrim.offset_top = -156.0
	_home_hud.add_child(bot_scrim)

	# =========================================================================
	# TOP-LEFT: Clickable Player Profile Card (Avatar + Name + Level/XP Bar)
	# =========================================================================
	var prof_panel := PanelContainer.new()
	prof_panel.position = Vector2(20, 14)
	UiTheme.style_hud_panel(prof_panel, UiTheme.COLOR_GOLD, 20, 10, 8)
	_home_hud.add_child(prof_panel)

	var prof_row := HBoxContainer.new()
	prof_row.add_theme_constant_override("separation", 12)
	prof_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_panel.add_child(prof_row)

	var icon_tex: Texture2D = load("res://assets/ui/icon_512.png") as Texture2D
	if icon_tex:
		var ava_frame := PanelContainer.new()
		var ava_sb := StyleBoxFlat.new()
		ava_sb.bg_color = Color("#0f172a")
		ava_sb.border_color = UiTheme.COLOR_GOLD
		ava_sb.set_border_width_all(2)
		ava_sb.corner_detail = 10
		ava_sb.set_corner_radius_all(14)
		ava_sb.content_margin_left = 2.0
		ava_sb.content_margin_right = 2.0
		ava_sb.content_margin_top = 2.0
		ava_sb.content_margin_bottom = 2.0
		ava_frame.add_theme_stylebox_override("panel", ava_sb)
		ava_frame.custom_minimum_size = Vector2(54, 54)
		ava_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ava_img := TextureRect.new()
		ava_img.texture = icon_tex
		ava_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ava_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ava_img.custom_minimum_size = Vector2(50, 50)
		ava_img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ava_frame.add_child(ava_img)
		prof_row.add_child(ava_frame)

	var title_v := VBoxContainer.new()
	title_v.alignment = BoxContainer.ALIGNMENT_CENTER
	title_v.add_theme_constant_override("separation", 3)
	title_v.custom_minimum_size = Vector2(184, 0)
	title_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_row.add_child(title_v)

	var h1 := Label.new()
	h1.text = "SHERU BHAI"
	h1.add_theme_font_size_override("font_size", 22)
	h1.add_theme_color_override("font_color", Color.WHITE)
	h1.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.65))
	h1.add_theme_constant_override("shadow_offset_y", 2)
	title_v.add_child(h1)

	var lvl_row := HBoxContainer.new()
	lvl_row.add_theme_constant_override("separation", 6)
	lvl_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_v.add_child(lvl_row)

	var lvl_badge := PanelContainer.new()
	UiTheme.style_pill_badge(lvl_badge, UiTheme.COLOR_GOLD, 7, 1)
	lvl_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lvl_row.add_child(lvl_badge)
	_prof_lvl_lbl = Label.new()
	_prof_lvl_lbl.add_theme_font_size_override("font_size", 10)
	_prof_lvl_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	lvl_badge.add_child(_prof_lvl_lbl)

	_prof_rank_lbl = Label.new()
	_prof_rank_lbl.add_theme_font_size_override("font_size", 10)
	_prof_rank_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	lvl_row.add_child(_prof_rank_lbl)

	_prof_xp_bar = ProgressBar.new()
	_prof_xp_bar.max_value = 100.0
	_prof_xp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_progress_bar(_prof_xp_bar, UiTheme.COLOR_GOLD, 5.0)
	title_v.add_child(_prof_xp_bar)

	var prof_btn := Button.new()
	prof_btn.flat = true
	prof_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	prof_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	prof_btn.pressed.connect(_open_profile_modal)
	prof_panel.add_child(prof_btn)

	# Quick Live Status Chips directly under Profile (World/Lighting + Mode!)
	var chips_l := HBoxContainer.new()
	chips_l.position = Vector2(20, 92)
	chips_l.add_theme_constant_override("separation", 8)
	_home_hud.add_child(chips_l)

	var world_chip := _make_lobby_chip("globe", UiTheme.COLOR_CYAN, func(): _toggle_drawer("worlds"))
	_world_chip_lbl = world_chip.get_meta("label_node") as Label
	chips_l.add_child(world_chip)

	var mode_chip := _make_lobby_chip("flag", UiTheme.COLOR_ORANGE, func(): _toggle_drawer("modes"))
	_mode_chip_lbl = mode_chip.get_meta("label_node") as Label
	chips_l.add_child(mode_chip)

	# =========================================================================
	# TOP-RIGHT: Sleek Economy & Utility Bar + Next Car Unlock Goal
	# =========================================================================
	var top_r := HBoxContainer.new()
	top_r.anchor_left = 1.0
	top_r.anchor_right = 1.0
	top_r.anchor_top = 0.0
	top_r.anchor_bottom = 0.0
	top_r.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top_r.offset_right = -20.0
	top_r.offset_top = 16.0
	top_r.add_theme_constant_override("separation", 8)
	_home_hud.add_child(top_r)

	var coin_p := PanelContainer.new()
	UiTheme.style_hud_panel(coin_p, UiTheme.COLOR_GOLD, 999, 14, 7)
	top_r.add_child(coin_p)
	var coin_row := HBoxContainer.new()
	coin_row.add_theme_constant_override("separation", 7)
	coin_row.alignment = BoxContainer.ALIGNMENT_CENTER
	coin_p.add_child(coin_row)
	coin_row.add_child(_make_mini_icon("coin", UiTheme.COLOR_GOLD, 20.0))
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 16)
	_coins_lbl.add_theme_color_override("font_color", Color("#fef08a"))
	coin_row.add_child(_coins_lbl)

	var best_p := PanelContainer.new()
	UiTheme.style_hud_panel(best_p, UiTheme.COLOR_CYAN, 999, 14, 7)
	top_r.add_child(best_p)
	var best_row := HBoxContainer.new()
	best_row.add_theme_constant_override("separation", 7)
	best_row.alignment = BoxContainer.ALIGNMENT_CENTER
	best_p.add_child(best_row)
	best_row.add_child(_make_mini_icon("trophy", UiTheme.COLOR_CYAN, 19.0))
	_best_lbl = Label.new()
	_best_lbl.add_theme_font_size_override("font_size", 16)
	_best_lbl.add_theme_color_override("font_color", Color.WHITE)
	best_row.add_child(_best_lbl)

	var is_muted: bool = bool(SaveManager.data["settings"]["muted"])
	_sound_btn = UiTheme.make_icon_button("sound_off" if is_muted else "sound_on", Vector2(44, 44), UiTheme.COLOR_GOLD, "", Color(0.05, 0.09, 0.18, 0.78), true)
	_sound_btn.pressed.connect(_toggle_mute)
	top_r.add_child(_sound_btn)

	var gear_btn: GameIconButton = UiTheme.make_icon_button("gear", Vector2(44, 44), Color.WHITE, "", Color(0.05, 0.09, 0.18, 0.78), true)
	gear_btn.pressed.connect(_open_settings)
	top_r.add_child(gear_btn)

	# Compact Next Car Goal Card under Top-Right (tappable -> Garage directly on that car!)
	var next_card := PanelContainer.new()
	next_card.anchor_left = 1.0
	next_card.anchor_right = 1.0
	next_card.anchor_top = 0.0
	next_card.anchor_bottom = 0.0
	next_card.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	next_card.offset_right = -20.0
	next_card.offset_top = 68.0
	next_card.custom_minimum_size = Vector2(262, 48)
	UiTheme.style_hud_panel(next_card, UiTheme.COLOR_GOLD, 16, 12, 7)
	_home_hud.add_child(next_card)
	var next_h := HBoxContainer.new()
	next_h.add_theme_constant_override("separation", 10)
	next_h.alignment = BoxContainer.ALIGNMENT_CENTER
	next_h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_card.add_child(next_h)
	next_h.add_child(_make_mini_icon("garage", UiTheme.COLOR_GOLD, 22.0))
	var next_v := VBoxContainer.new()
	next_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	next_v.add_theme_constant_override("separation", 3)
	next_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_h.add_child(next_v)
	var next_top := HBoxContainer.new()
	next_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	next_v.add_child(next_top)
	_home_next_lbl = Label.new()
	_home_next_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_next_lbl.add_theme_font_size_override("font_size", 11)
	_home_next_lbl.add_theme_color_override("font_color", Color.WHITE)
	next_top.add_child(_home_next_lbl)
	_home_next_sub_lbl = Label.new()
	_home_next_sub_lbl.add_theme_font_size_override("font_size", 10)
	_home_next_sub_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	next_top.add_child(_home_next_sub_lbl)
	_home_next_bar = ProgressBar.new()
	_home_next_bar.max_value = 100.0
	_home_next_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiTheme.style_progress_bar(_home_next_bar, UiTheme.COLOR_GOLD, 5.0)
	next_v.add_child(_home_next_bar)
	_home_next_btn = Button.new()
	_home_next_btn.flat = true
	_home_next_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_home_next_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_home_next_btn.pressed.connect(func():
		if _home_next_idx >= 0:
			_open_showroom_at(_home_next_idx)
		else:
			_open_showroom()
	)
	next_card.add_child(_home_next_btn)

	# =========================================================================
	# QUICK IN-LOBBY VEHICLE SWITCHER (Cycle owned cars live right on Home!)
	# =========================================================================
	var car_chip := PanelContainer.new()
	car_chip.anchor_left = 0.5
	car_chip.anchor_right = 0.5
	car_chip.anchor_top = 1.0
	car_chip.anchor_bottom = 1.0
	car_chip.grow_horizontal = Control.GROW_DIRECTION_BOTH
	car_chip.offset_top = -132.0
	car_chip.offset_bottom = -96.0
	UiTheme.style_hud_panel(car_chip, Color.WHITE, 999, 8, 4)
	_home_hud.add_child(car_chip)
	var car_row := HBoxContainer.new()
	car_row.add_theme_constant_override("separation", 8)
	car_row.alignment = BoxContainer.ALIGNMENT_CENTER
	car_chip.add_child(car_row)
	var c_prev: GameIconButton = UiTheme.make_icon_button("left", Vector2(28, 28), Color.WHITE, "", Color(1.0, 1.0, 1.0, 0.12), true)
	c_prev.pressed.connect(func(): _cycle_owned_car(-1))
	car_row.add_child(c_prev)
	_car_chip_lbl = Label.new()
	_car_chip_lbl.add_theme_font_size_override("font_size", 11)
	_car_chip_lbl.add_theme_color_override("font_color", Color.WHITE)
	_car_chip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_car_chip_lbl.custom_minimum_size = Vector2(204, 0)
	car_row.add_child(_car_chip_lbl)
	var c_next: GameIconButton = UiTheme.make_icon_button("right", Vector2(28, 28), Color.WHITE, "", Color(1.0, 1.0, 1.0, 0.12), true)
	c_next.pressed.connect(func(): _cycle_owned_car(1))
	car_row.add_child(c_next)

	# =========================================================================
	# BOTTOM-LEFT: Single Unified Frosted Glass Lobby Dock Bar (5 Sleek Tabs)
	# =========================================================================
	var dock_panel := PanelContainer.new()
	dock_panel.anchor_left = 0.0
	dock_panel.anchor_right = 0.0
	dock_panel.anchor_top = 1.0
	dock_panel.anchor_bottom = 1.0
	dock_panel.offset_left = 20.0
	dock_panel.offset_bottom = -16.0
	dock_panel.offset_top = -88.0
	var dock_sb := UiTheme.make_sleek_box(Color(0.03, 0.06, 0.13, 0.80), Color(1.0, 1.0, 1.0, 0.18), 24, 1, 8, 6, 22, 0.48)
	dock_panel.add_theme_stylebox_override("panel", dock_sb)
	_home_hud.add_child(dock_panel)

	var dock_row := HBoxContainer.new()
	dock_row.add_theme_constant_override("separation", 4)
	dock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dock_panel.add_child(dock_row)

	var tab_defs: Array = [
		["garage", "GARAGE", "garage", UiTheme.COLOR_GOLD, _open_showroom],
		["style", "STYLE", "style", UiTheme.COLOR_PURPLE, _open_style_studio],
		["missions", "QUESTS", "missions", UiTheme.COLOR_CYAN, _open_missions_modal],
		["daily", "DAILY", "calendar", UiTheme.COLOR_PLAY_GREEN_LIGHT, _open_daily_modal],
		["worlds", "MAPS", "globe", UiTheme.COLOR_ORANGE, func(): _toggle_drawer("worlds")],
	]
	for ti in range(tab_defs.size()):
		var td: Array = tab_defs[ti]
		var tid: String = str(td[0])
		var tlabel: String = str(td[1])
		var ticon: String = str(td[2])
		var tcol: Color = td[3] as Color
		var tcb: Callable = td[4] as Callable
		if ti > 0:
			var sep := ColorRect.new()
			sep.color = Color(1.0, 1.0, 1.0, 0.11)
			sep.custom_minimum_size = Vector2(1, 38)
			sep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			dock_row.add_child(sep)
		var tab_ctrl: Control = _make_dock_tab(tid, tlabel, ticon, tcol, tcb)
		dock_row.add_child(tab_ctrl)

	# =========================================================================
	# BOTTOM-RIGHT: Balanced Glossy Emerald PLAY Capsule (Centered Icon + Label)
	# =========================================================================
	_play_btn = Button.new()
	_play_btn.text = ""
	_play_btn.custom_minimum_size = Vector2(236, 72)
	_play_btn.anchor_left = 1.0
	_play_btn.anchor_right = 1.0
	_play_btn.anchor_top = 1.0
	_play_btn.anchor_bottom = 1.0
	_play_btn.offset_left = -256.0
	_play_btn.offset_right = -20.0
	_play_btn.offset_top = -88.0
	_play_btn.offset_bottom = -16.0
	UiTheme.style_play_button(_play_btn, 26)
	_play_btn.pressed.connect(_on_play_pressed)
	_home_hud.add_child(_play_btn)

	var play_inner := HBoxContainer.new()
	play_inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	play_inner.alignment = BoxContainer.ALIGNMENT_CENTER
	play_inner.add_theme_constant_override("separation", 10)
	play_inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play_btn.add_child(play_inner)
	play_inner.add_child(_make_mini_icon("play", Color.WHITE, 28.0))
	var play_txt_v := VBoxContainer.new()
	play_txt_v.alignment = BoxContainer.ALIGNMENT_CENTER
	play_txt_v.add_theme_constant_override("separation", -3)
	play_txt_v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	play_inner.add_child(play_txt_v)
	var play_main := Label.new()
	play_main.text = "PLAY"
	play_main.add_theme_font_size_override("font_size", 25)
	play_main.add_theme_color_override("font_color", Color.WHITE)
	play_main.add_theme_color_override("font_shadow_color", Color(0.02, 0.24, 0.17, 0.55))
	play_main.add_theme_constant_override("shadow_offset_y", 2)
	play_txt_v.add_child(play_main)
	_play_sub_lbl = Label.new()
	_play_sub_lbl.text = "ENDLESS RUSH"
	_play_sub_lbl.add_theme_font_size_override("font_size", 9)
	_play_sub_lbl.add_theme_color_override("font_color", Color("#d1fae5"))
	play_txt_v.add_child(_play_sub_lbl)

	# Right Slide-In Glass Drawer for Worlds / Lighting / Modes
	_drawer_panel = PanelContainer.new()
	_drawer_panel.visible = false
	_drawer_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_drawer_panel.position = Vector2(-364, -182)
	_drawer_panel.custom_minimum_size = Vector2(342, 368)
	_drawer_panel.size = Vector2(342, 368)
	UiTheme.style_modal_panel(_drawer_panel)
	_home_hud.add_child(_drawer_panel)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(296, 326)
	_drawer_panel.add_child(scroll)
	_drawer_list = VBoxContainer.new()
	_drawer_list.add_theme_constant_override("separation", 9)
	_drawer_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_drawer_list)

	# Shared modal dim backdrop (closes Missions / Daily / Profile on tap outside)
	_modal_dim = ColorRect.new()
	_modal_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_dim.color = Color(0.01, 0.03, 0.07, 0.62)
	_modal_dim.visible = false
	_modal_dim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				_close_lobby_modals()
		elif ev is InputEventScreenTouch:
			var st: InputEventScreenTouch = ev as InputEventScreenTouch
			if st.pressed:
				_close_lobby_modals()
	)
	add_child(_modal_dim)

	_setup_missions_modal()
	_setup_daily_modal()
	_setup_profile_modal()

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


func _make_lobby_chip(icon_kind: String, accent: Color, on_press: Callable) -> PanelContainer:
	var pc := PanelContainer.new()
	UiTheme.style_hud_panel(pc, accent, 999, 11, 5)
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pc.add_child(hb)
	hb.add_child(_make_mini_icon(icon_kind, accent, 15.0))
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	hb.add_child(lbl)
	pc.set_meta("label_node", lbl)
	var btn := Button.new()
	btn.flat = true
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.pressed.connect(on_press)
	pc.add_child(btn)
	return pc


func _make_dock_tab(tid: String, title_txt: String, icon_kind: String, accent: Color, on_press: Callable) -> Control:
	var wrap := Control.new()
	wrap.custom_minimum_size = Vector2(96, 60)

	var btn := Button.new()
	btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.focus_mode = Control.FOCUS_NONE
	var norm_sb := UiTheme.make_sleek_box(Color(1.0, 1.0, 1.0, 0.0), Color(1.0, 1.0, 1.0, 0.0), 18, 0, 4, 4, 0, 0.0)
	var hov_sb := UiTheme.make_sleek_box(Color(accent.r, accent.g, accent.b, 0.16), Color(accent.r, accent.g, accent.b, 0.48), 18, 1, 4, 4, 10, 0.25)
	var prs_sb := UiTheme.make_sleek_box(Color(accent.r, accent.g, accent.b, 0.28), accent, 18, 1, 4, 4, 4, 0.20)
	btn.add_theme_stylebox_override("normal", norm_sb)
	btn.add_theme_stylebox_override("hover", hov_sb)
	btn.add_theme_stylebox_override("pressed", prs_sb)
	btn.add_theme_stylebox_override("focus", norm_sb)
	btn.pressed.connect(on_press)
	UiTheme.attach_juice(btn, 14)
	wrap.add_child(btn)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(vb)

	# Tinted circular icon disc for rich visual pop
	var disc_wrap := HBoxContainer.new()
	disc_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	disc_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(disc_wrap)
	var disc := PanelContainer.new()
	var disc_sb := StyleBoxFlat.new()
	disc_sb.bg_color = Color(accent.r, accent.g, accent.b, 0.22)
	disc_sb.border_color = Color(accent.r, accent.g, accent.b, 0.56)
	disc_sb.set_border_width_all(1)
	disc_sb.set_corner_radius_all(999)
	disc_sb.content_margin_left = 4.0
	disc_sb.content_margin_right = 4.0
	disc_sb.content_margin_top = 4.0
	disc_sb.content_margin_bottom = 4.0
	disc.add_theme_stylebox_override("panel", disc_sb)
	disc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disc_wrap.add_child(disc)
	disc.add_child(_make_mini_icon(icon_kind, accent.lightened(0.35), 18.0))

	var tl := Label.new()
	tl.text = title_txt
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tl.add_theme_font_size_override("font_size", 10)
	tl.add_theme_color_override("font_color", Color.WHITE)
	vb.add_child(tl)

	var sub_l := Label.new()
	sub_l.text = ""
	sub_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_l.add_theme_font_size_override("font_size", 8)
	sub_l.add_theme_color_override("font_color", accent.lightened(0.40))
	vb.add_child(sub_l)
	_dock_sub_labels[tid] = sub_l

	# Crisp red notification dot (hidden when nothing claimable)
	var badge := PanelContainer.new()
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color("#ef4444")
	bsb.border_color = Color.WHITE
	bsb.set_border_width_all(1)
	bsb.set_corner_radius_all(999)
	badge.add_theme_stylebox_override("panel", bsb)
	badge.custom_minimum_size = Vector2(12, 12)
	badge.position = Vector2(64, 4)
	badge.pivot_offset = Vector2(6, 6)
	badge.visible = false
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(badge)
	_dock_badges[tid] = badge
	if tid == "daily":
		_daily_pulse_dot = badge
	return wrap


func _setup_missions_modal() -> void:
	_missions_modal = PanelContainer.new()
	_missions_modal.visible = false
	_missions_modal.anchor_left = 0.5
	_missions_modal.anchor_right = 0.5
	_missions_modal.anchor_top = 0.5
	_missions_modal.anchor_bottom = 0.5
	_missions_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_missions_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_missions_modal.custom_minimum_size = Vector2(540, 386)
	UiTheme.style_modal_panel(_missions_modal)
	add_child(_missions_modal)

	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 12)
	_missions_modal.add_child(mv)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	mv.add_child(hdr)
	hdr.add_child(_make_mini_icon("missions", UiTheme.COLOR_CYAN, 24.0))
	var t := Label.new()
	t.text = "  MISSIONS & QUESTS"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color.WHITE)
	hdr.add_child(t)
	var close_b: GameIconButton = UiTheme.make_icon_button("close", Vector2(36, 36), UiTheme.COLOR_TEXT_MUTED, "", Color(1.0, 1.0, 1.0, 0.08), true)
	close_b.pressed.connect(_close_lobby_modals)
	hdr.add_child(close_b)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(490, 290)
	mv.add_child(scroll)
	_missions_list = VBoxContainer.new()
	_missions_list.add_theme_constant_override("separation", 10)
	_missions_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_missions_list)


func _setup_daily_modal() -> void:
	_daily_modal = PanelContainer.new()
	_daily_modal.visible = false
	_daily_modal.anchor_left = 0.5
	_daily_modal.anchor_right = 0.5
	_daily_modal.anchor_top = 0.5
	_daily_modal.anchor_bottom = 0.5
	_daily_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_daily_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_daily_modal.custom_minimum_size = Vector2(680, 310)
	UiTheme.style_modal_panel(_daily_modal)
	add_child(_daily_modal)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	_daily_modal.add_child(dv)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	dv.add_child(hdr)
	hdr.add_child(_make_mini_icon("calendar", UiTheme.COLOR_PLAY_GREEN_LIGHT, 24.0))
	var t := Label.new()
	t.text = "  7-DAY LOGIN REWARDS"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color.WHITE)
	hdr.add_child(t)
	var close_b: GameIconButton = UiTheme.make_icon_button("close", Vector2(36, 36), UiTheme.COLOR_TEXT_MUTED, "", Color(1.0, 1.0, 1.0, 0.08), true)
	close_b.pressed.connect(_close_lobby_modals)
	hdr.add_child(close_b)

	_daily_grid = HBoxContainer.new()
	_daily_grid.alignment = BoxContainer.ALIGNMENT_CENTER
	_daily_grid.add_theme_constant_override("separation", 8)
	_daily_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(_daily_grid)

	var foot := HBoxContainer.new()
	foot.alignment = BoxContainer.ALIGNMENT_CENTER
	foot.add_theme_constant_override("separation", 16)
	dv.add_child(foot)
	_daily_status_lbl = Label.new()
	_daily_status_lbl.add_theme_font_size_override("font_size", 13)
	_daily_status_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	foot.add_child(_daily_status_lbl)

	_daily_claim_btn = Button.new()
	_daily_claim_btn.custom_minimum_size = Vector2(220, 48)
	_daily_claim_btn.pressed.connect(func():
		var won_c: int = SaveManager.claim_daily()
		if won_c > 0:
			AudioManager.play_powerup()
		_refresh_daily_modal()
		_refresh_labels()
	)
	foot.add_child(_daily_claim_btn)


func _setup_profile_modal() -> void:
	_profile_modal = PanelContainer.new()
	_profile_modal.visible = false
	_profile_modal.anchor_left = 0.5
	_profile_modal.anchor_right = 0.5
	_profile_modal.anchor_top = 0.5
	_profile_modal.anchor_bottom = 0.5
	_profile_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_profile_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	_profile_modal.custom_minimum_size = Vector2(560, 360)
	UiTheme.style_modal_panel(_profile_modal)
	add_child(_profile_modal)

	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 14)
	_profile_modal.add_child(pv)

	var hdr := HBoxContainer.new()
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_child(hdr)
	hdr.add_child(_make_mini_icon("user", UiTheme.COLOR_GOLD, 24.0))
	var t := Label.new()
	t.text = "  PLAYER PROFILE & STATS"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 20)
	t.add_theme_color_override("font_color", Color.WHITE)
	hdr.add_child(t)
	var close_b: GameIconButton = UiTheme.make_icon_button("close", Vector2(36, 36), UiTheme.COLOR_TEXT_MUTED, "", Color(1.0, 1.0, 1.0, 0.08), true)
	close_b.pressed.connect(_close_lobby_modals)
	hdr.add_child(close_b)

	_profile_body = VBoxContainer.new()
	_profile_body.add_theme_constant_override("separation", 12)
	pv.add_child(_profile_body)


func _compute_player_progress() -> Dictionary:
	var xp: int = int(SaveManager.data.get("total_distance", 0)) + int(SaveManager.data.get("total_coins", 0)) * 2 + int(SaveManager.data.get("best_score", 0)) / 5
	var lvl: int = 1 + int(floor(sqrt(maxf(0.0, float(xp)) / 250.0)))
	var cur_base: int = (lvl - 1) * (lvl - 1) * 250
	var next_req: int = lvl * lvl * 250
	var pct: float = clampf(float(xp - cur_base) / maxf(1.0, float(next_req - cur_base)) * 100.0, 0.0, 100.0)
	var rank: String = "STREET ROOKIE"
	if lvl >= 12:
		rank = "BILLIONAIRE LEGEND"
	elif lvl >= 8:
		rank = "MUMBAI KINGPIN"
	elif lvl >= 5:
		rank = "ROYAL BOSS"
	elif lvl >= 3:
		rank = "HIGHWAY HUSTLER"
	return {"level": lvl, "xp": xp, "pct": pct, "next_req": next_req, "rank": rank}


func _count_claimable_missions() -> int:
	var claimed: Array = SaveManager.data.get("claimed_missions", [])
	var ready: int = 0
	for m in GameData.MISSIONS:
		var mid: String = str(m["id"])
		if claimed.has(mid):
			continue
		var metric: String = str(m["metric"])
		var cur_v: int = int(SaveManager.data.get(metric, 0))
		if cur_v >= int(m["target"]):
			ready += 1
	return ready


func _close_lobby_modals() -> void:
	if _modal_dim:
		_modal_dim.visible = false
	if _missions_modal:
		_missions_modal.visible = false
	if _daily_modal:
		_daily_modal.visible = false
	if _profile_modal:
		_profile_modal.visible = false


func _open_missions_modal() -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_close_lobby_modals()
	_refresh_missions_modal()
	_modal_dim.visible = true
	_missions_modal.visible = true


func _refresh_missions_modal() -> void:
	for ch in _missions_list.get_children():
		ch.queue_free()
	var claimed: Array = SaveManager.data.get("claimed_missions", [])
	for m in GameData.MISSIONS:
		var mid: String = str(m["id"])
		var title_s: String = str(m["title"])
		var metric: String = str(m["metric"])
		var target_v: int = int(m["target"])
		var reward_v: int = int(m["reward"])
		var cur_v: int = int(SaveManager.data.get(metric, 0))
		var is_claimed: bool = claimed.has(mid)
		var is_ready: bool = (not is_claimed) and (cur_v >= target_v)

		var row_card := PanelContainer.new()
		var accent: Color = UiTheme.COLOR_GOLD if is_ready else (UiTheme.COLOR_PLAY_GREEN if is_claimed else UiTheme.COLOR_CYAN)
		UiTheme.style_hud_panel(row_card, accent, 16, 14, 10)
		_missions_list.add_child(row_card)

		var rh := HBoxContainer.new()
		rh.add_theme_constant_override("separation", 12)
		rh.alignment = BoxContainer.ALIGNMENT_CENTER
		row_card.add_child(rh)

		var rv := VBoxContainer.new()
		rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rv.add_theme_constant_override("separation", 5)
		rh.add_child(rv)

		var top_l := HBoxContainer.new()
		rv.add_child(top_l)
		var name_l := Label.new()
		name_l.text = title_s
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.add_theme_font_size_override("font_size", 14)
		name_l.add_theme_color_override("font_color", Color.WHITE)
		top_l.add_child(name_l)
		var prog_l := Label.new()
		prog_l.text = "%d / %d" % [mini(cur_v, target_v), target_v]
		prog_l.add_theme_font_size_override("font_size", 12)
		prog_l.add_theme_color_override("font_color", accent.lightened(0.25))
		top_l.add_child(prog_l)

		var pb := ProgressBar.new()
		pb.max_value = 100.0
		pb.value = clampf(float(cur_v) / maxf(1.0, float(target_v)) * 100.0, 0.0, 100.0)
		UiTheme.style_progress_bar(pb, accent, 7.0)
		rv.add_child(pb)

		var act := Button.new()
		act.custom_minimum_size = Vector2(116, 42)
		if is_claimed:
			act.text = "CLAIMED"
			act.disabled = true
			UiTheme.style_glass_button(act, UiTheme.COLOR_PLAY_GREEN, 16, 12, 10, 6)
		elif is_ready:
			act.text = "CLAIM +%d" % reward_v
			UiTheme.style_gold_cta(act, 18, 12)
			act.pressed.connect(func():
				var cl_list: Array = SaveManager.data.get("claimed_missions", [])
				if not cl_list.has(mid):
					cl_list.append(mid)
					SaveManager.data["claimed_missions"] = cl_list
					SaveManager.data["coins"] = int(SaveManager.data["coins"]) + reward_v
					SaveManager.data["total_coins"] = int(SaveManager.data["total_coins"]) + reward_v
					SaveManager.persist()
					AudioManager.play_powerup()
					_refresh_missions_modal()
					_refresh_labels()
			)
		else:
			act.text = "+%d" % reward_v
			act.disabled = true
			UiTheme.style_glass_button(act, UiTheme.COLOR_TEXT_MUTED, 16, 12, 10, 6)
		rh.add_child(act)


func _open_daily_modal() -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_close_lobby_modals()
	_refresh_daily_modal()
	_modal_dim.visible = true
	_daily_modal.visible = true


func _refresh_daily_modal() -> void:
	for ch in _daily_grid.get_children():
		ch.queue_free()
	var can_claim: bool = SaveManager.can_claim_daily()
	var next_idx: int = int(SaveManager.data.get("daily_day", 0)) % GameData.DAILY_REWARDS.size()
	for i in range(GameData.DAILY_REWARDS.size()):
		var amt: int = GameData.DAILY_REWARDS[i]
		var is_today: bool = (i == next_idx) and can_claim
		var is_past: bool = (i < next_idx) or ((not can_claim) and next_idx == 0)
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(82, 126)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var card_bg: Color = Color(0.24, 0.17, 0.04, 0.90) if is_today else (Color(0.05, 0.16, 0.12, 0.78) if is_past else Color(0.05, 0.09, 0.16, 0.72))
		var card_rim: Color = UiTheme.COLOR_GOLD if is_today else (UiTheme.COLOR_PLAY_GREEN if is_past else Color(1.0, 1.0, 1.0, 0.16))
		card.add_theme_stylebox_override("panel", UiTheme.make_sleek_box(card_bg, card_rim, 16, 2 if is_today else 1, 6, 10, 14 if is_today else 6, 0.35))
		_daily_grid.add_child(card)

		var cv := VBoxContainer.new()
		cv.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_theme_constant_override("separation", 8)
		card.add_child(cv)
		var dl := Label.new()
		dl.text = "DAY %d" % (i + 1)
		dl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		dl.add_theme_font_size_override("font_size", 11)
		dl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT if is_today else UiTheme.COLOR_TEXT_MUTED)
		cv.add_child(dl)
		var iw := HBoxContainer.new()
		iw.alignment = BoxContainer.ALIGNMENT_CENTER
		cv.add_child(iw)
		iw.add_child(_make_mini_icon("check" if is_past else "coin", UiTheme.COLOR_PLAY_GREEN_LIGHT if is_past else UiTheme.COLOR_GOLD, 28.0))
		var al := Label.new()
		al.text = "DONE" if is_past else "+%d" % amt
		al.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		al.add_theme_font_size_override("font_size", 13)
		al.add_theme_color_override("font_color", UiTheme.COLOR_PLAY_GREEN_LIGHT if is_past else Color.WHITE)
		cv.add_child(al)

	if can_claim:
		var today_amt: int = GameData.DAILY_REWARDS[next_idx]
		_daily_status_lbl.text = "Day %d bonus is ready to claim!" % (next_idx + 1)
		_daily_claim_btn.text = "CLAIM +%d COINS" % today_amt
		_daily_claim_btn.disabled = false
		UiTheme.style_gold_cta(_daily_claim_btn, 22, 15)
	else:
		_daily_status_lbl.text = "Next login bonus unlocks tomorrow!"
		_daily_claim_btn.text = "CLAIMED TODAY"
		_daily_claim_btn.disabled = true
		UiTheme.style_glass_button(_daily_claim_btn, UiTheme.COLOR_PLAY_GREEN, 22, 14)


func _open_profile_modal() -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_close_lobby_modals()
	for ch in _profile_body.get_children():
		ch.queue_free()

	var prog: Dictionary = _compute_player_progress()
	var top_card := PanelContainer.new()
	UiTheme.style_hud_panel(top_card, UiTheme.COLOR_GOLD, 18, 16, 12)
	_profile_body.add_child(top_card)
	var th := HBoxContainer.new()
	th.add_theme_constant_override("separation", 14)
	top_card.add_child(th)
	var icon_tex: Texture2D = load("res://assets/ui/icon_512.png") as Texture2D
	if icon_tex:
		var im := TextureRect.new()
		im.texture = icon_tex
		im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		im.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		im.custom_minimum_size = Vector2(64, 64)
		th.add_child(im)
	var tv := VBoxContainer.new()
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.alignment = BoxContainer.ALIGNMENT_CENTER
	tv.add_theme_constant_override("separation", 5)
	th.add_child(tv)
	var nl := Label.new()
	nl.text = "SHERU BHAI  ·  LV.%d" % int(prog["level"])
	nl.add_theme_font_size_override("font_size", 19)
	nl.add_theme_color_override("font_color", Color.WHITE)
	tv.add_child(nl)
	var rl := Label.new()
	rl.text = "%s  (%d / %d XP)" % [str(prog["rank"]), int(prog["xp"]), int(prog["next_req"])]
	rl.add_theme_font_size_override("font_size", 12)
	rl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	tv.add_child(rl)
	var xpb := ProgressBar.new()
	xpb.max_value = 100.0
	xpb.value = float(prog["pct"])
	UiTheme.style_progress_bar(xpb, UiTheme.COLOR_GOLD, 8.0)
	tv.add_child(xpb)

	var total_styles: int = GameData.SUITS.size() + GameData.SHADES.size() + GameData.SNEAKERS.size()
	var owned_styles: int = SaveManager.data.get("unlocked_suits", []).size() + SaveManager.data.get("unlocked_shades", []).size() + SaveManager.data.get("unlocked_sneakers", []).size()
	var owned_cars: int = SaveManager.data.get("unlocked_vehicles", []).size()

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	_profile_body.add_child(grid)
	var stats_list: Array = [
		["BEST SCORE", "%d" % int(SaveManager.data.get("best_score", 0)), UiTheme.COLOR_CYAN],
		["BEST RUN", "%dm" % int(SaveManager.data.get("best_distance", 0)), UiTheme.COLOR_PLAY_GREEN_LIGHT],
		["TOTAL COINS", "%d" % int(SaveManager.data.get("total_coins", 0)), UiTheme.COLOR_GOLD],
		["NEAR MISS", "%d" % int(SaveManager.data.get("near_misses", 0)), UiTheme.COLOR_ORANGE],
		["GARAGE", "%d / %d" % [owned_cars, GameData.VEHICLES.size()], UiTheme.COLOR_GOLD],
		["WARDROBE", "%d / %d" % [owned_styles, total_styles], UiTheme.COLOR_PURPLE],
		["BEST DRIFT", "%d" % int(SaveManager.data.get("best_drift", 0)), UiTheme.COLOR_CYAN],
		["RACES WON", "%d" % int(SaveManager.data.get("races_won", 0)), UiTheme.COLOR_PLAY_GREEN_LIGHT],
	]
	for st in stats_list:
		var sc := PanelContainer.new()
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.custom_minimum_size = Vector2(120, 68)
		UiTheme.style_hud_panel(sc, st[2] as Color, 14, 10, 8)
		grid.add_child(sc)
		var sv := VBoxContainer.new()
		sv.alignment = BoxContainer.ALIGNMENT_CENTER
		sv.add_theme_constant_override("separation", 3)
		sc.add_child(sv)
		var sl1 := Label.new()
		sl1.text = str(st[0])
		sl1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl1.add_theme_font_size_override("font_size", 9)
		sl1.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
		sv.add_child(sl1)
		var sl2 := Label.new()
		sl2.text = str(st[1])
		sl2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl2.add_theme_font_size_override("font_size", 16)
		sl2.add_theme_color_override("font_color", (st[2] as Color).lightened(0.28))
		sv.add_child(sl2)

	_modal_dim.visible = true
	_profile_modal.visible = true


func _cycle_owned_car(delta_i: int) -> void:
	var owned_arr: Array = SaveManager.data.get("unlocked_vehicles", ["sheru_gtr"])
	if owned_arr.size() <= 1:
		_open_showroom()
		return
	var cur_id: String = str(SaveManager.data.get("selected_vehicle", "sheru_gtr"))
	var idx: int = owned_arr.find(cur_id)
	if idx < 0:
		idx = 0
	idx = (idx + delta_i + owned_arr.size()) % owned_arr.size()
	var next_id: String = str(owned_arr[idx])
	SaveManager.data["selected_vehicle"] = next_id
	SaveManager.persist()
	_spawn_car_by_id(next_id)
	AudioManager.play_click()
	_refresh_labels()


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

	var spd_badge := PanelContainer.new()
	UiTheme.style_pill_badge(spd_badge, UiTheme.COLOR_GOLD, 12, 3)
	top_meta.add_child(spd_badge)
	_sr_speed_lbl = Label.new()
	_sr_speed_lbl.add_theme_font_size_override("font_size", 12)
	_sr_speed_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	spd_badge.add_child(_sr_speed_lbl)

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

	# Sleek Floating Lock Indicator Badge + Unlock Progress Bar (shown ONLY when previewing a locked car!)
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

	_sr_unlock_wrap = VBoxContainer.new()
	_sr_unlock_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	_sr_unlock_wrap.add_theme_constant_override("separation", 2)
	_sr_unlock_wrap.custom_minimum_size = Vector2(240, 20)
	_sr_unlock_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header.add_child(_sr_unlock_wrap)
	_sr_unlock_bar = ProgressBar.new()
	_sr_unlock_bar.max_value = 100.0
	UiTheme.style_progress_bar(_sr_unlock_bar, UiTheme.COLOR_GOLD, 8.0)
	_sr_unlock_wrap.add_child(_sr_unlock_bar)
	_sr_unlock_bar_lbl = Label.new()
	_sr_unlock_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sr_unlock_bar_lbl.add_theme_font_size_override("font_size", 11)
	_sr_unlock_bar_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	_sr_unlock_wrap.add_child(_sr_unlock_bar_lbl)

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
	var sel_id: String = str(SaveManager.data["selected_vehicle"])
	var idx: int = 0
	for i in range(GameData.VEHICLES.size()):
		if str(GameData.VEHICLES[i]["id"]) == sel_id:
			idx = i
			break
	_open_showroom_at(idx)


func _open_showroom_at(idx: int) -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_close_lobby_modals()
	if _style_open:
		_close_style_studio()
	_showroom_open = true
	_home_hud.visible = false
	_showroom_hud.visible = true
	_turntable.position = CAR_HOME_POS + Vector3(0.0, 0.02, 0.0)
	_turntable.scale = Vector3.ONE
	_turntable.visible = true
	if _shadow_lion:
		_shadow_lion.visible = false
	if _shadow_car:
		_shadow_car.visible = false
	if _hero_data.has("root"):
		var hr: Node3D = _hero_data["root"] as Node3D
		if hr:
			hr.visible = false
	_preview_idx = clampi(idx, 0, GameData.VEHICLES.size() - 1)
	_car_spin_deg = -32.0
	_refresh_showroom()


func _close_showroom() -> void:
	_showroom_open = false
	_showroom_hud.visible = false
	_home_hud.visible = true
	_turntable.visible = false
	if _shadow_lion:
		_shadow_lion.visible = true
	if _shadow_car:
		_shadow_car.visible = true
	if _hero_data.has("root"):
		var hr: Node3D = _hero_data["root"] as Node3D
		if hr:
			hr.visible = true
	# Restore equipped (unlocked) hero vehicle on Home Screen!
	_spawn_car_by_id(str(SaveManager.data["selected_vehicle"]))
	_refresh_labels()


func _setup_style_hud() -> void:
	_style_hud = Control.new()
	_style_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_style_hud.visible = false
	_style_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_style_hud)

	# TOP-LEFT: Back Button
	var back_btn := Button.new()
	back_btn.text = "BACK"
	back_btn.position = Vector2(22, 18)
	back_btn.custom_minimum_size = Vector2(108, 46)
	UiTheme.style_glass_button(back_btn, UiTheme.COLOR_TEXT_MUTED, 18, 14, 20, 8)
	back_btn.pressed.connect(_close_style_studio)
	_style_hud.add_child(back_btn)

	# TOP-RIGHT: Live Coins Pill
	var st_coin_p := PanelContainer.new()
	st_coin_p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	st_coin_p.position = Vector2(-176, 18)
	UiTheme.style_hud_panel(st_coin_p, UiTheme.COLOR_GOLD, 18, 20, 9)
	_style_hud.add_child(st_coin_p)
	_st_coins_lbl = Label.new()
	_st_coins_lbl.add_theme_font_size_override("font_size", 18)
	_st_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	st_coin_p.add_child(_st_coins_lbl)

	# TOP-CENTER: Outfit Name, Category Badge, Counter & Lock Badge + Progress Bar
	var header := VBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	header.position = Vector2(-260, 12)
	header.custom_minimum_size = Vector2(520, 120)
	header.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_theme_constant_override("separation", 4)
	header.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_style_hud.add_child(header)

	var top_meta := HBoxContainer.new()
	top_meta.alignment = BoxContainer.ALIGNMENT_CENTER
	top_meta.add_theme_constant_override("separation", 10)
	header.add_child(top_meta)

	var cat_badge := PanelContainer.new()
	UiTheme.style_pill_badge(cat_badge, UiTheme.COLOR_PURPLE, 12, 3)
	top_meta.add_child(cat_badge)
	_st_cat_lbl = Label.new()
	_st_cat_lbl.add_theme_font_size_override("font_size", 12)
	_st_cat_lbl.add_theme_color_override("font_color", UiTheme.COLOR_PURPLE)
	cat_badge.add_child(_st_cat_lbl)

	_st_counter_lbl = Label.new()
	_st_counter_lbl.add_theme_font_size_override("font_size", 13)
	_st_counter_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	top_meta.add_child(_st_counter_lbl)

	_st_name_lbl = Label.new()
	_st_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_st_name_lbl.add_theme_font_size_override("font_size", 32)
	_st_name_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	_st_name_lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.6))
	_sr_name_constant_shadow(_st_name_lbl, 3)
	header.add_child(_st_name_lbl)

	var lock_wrap := HBoxContainer.new()
	lock_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(lock_wrap)
	_st_lock_badge = PanelContainer.new()
	UiTheme.style_pill_badge(_st_lock_badge, UiTheme.COLOR_RED, 14, 5)
	lock_wrap.add_child(_st_lock_badge)
	var lock_row := HBoxContainer.new()
	lock_row.add_theme_constant_override("separation", 6)
	lock_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_st_lock_badge.add_child(lock_row)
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
	_st_lock_lbl = Label.new()
	_st_lock_lbl.add_theme_font_size_override("font_size", 13)
	_st_lock_lbl.add_theme_color_override("font_color", Color("#ffe4e6"))
	lock_row.add_child(_st_lock_lbl)

	_st_unlock_wrap = VBoxContainer.new()
	_st_unlock_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	_st_unlock_wrap.add_theme_constant_override("separation", 2)
	_st_unlock_wrap.custom_minimum_size = Vector2(240, 20)
	_st_unlock_wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	header.add_child(_st_unlock_wrap)
	_st_unlock_bar = ProgressBar.new()
	_st_unlock_bar.max_value = 100.0
	UiTheme.style_progress_bar(_st_unlock_bar, UiTheme.COLOR_GOLD, 8.0)
	_st_unlock_wrap.add_child(_st_unlock_bar)
	_st_unlock_bar_lbl = Label.new()
	_st_unlock_bar_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_st_unlock_bar_lbl.add_theme_font_size_override("font_size", 11)
	_st_unlock_bar_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	_st_unlock_wrap.add_child(_st_unlock_bar_lbl)

	# LEFT / RIGHT Circular Carousel Chevrons
	var prev_btn: GameIconButton = UiTheme.make_icon_button("left", Vector2(62, 62), UiTheme.COLOR_TEXT, "", Color(0.06, 0.12, 0.22, 0.78), true)
	prev_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	prev_btn.position = Vector2(22, -48)
	prev_btn.pressed.connect(func(): _shift_style_preview(-1))
	_style_hud.add_child(prev_btn)

	var next_btn: GameIconButton = UiTheme.make_icon_button("right", Vector2(62, 62), UiTheme.COLOR_TEXT, "", Color(0.06, 0.12, 0.22, 0.78), true)
	next_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	next_btn.position = Vector2(-84, -48)
	next_btn.pressed.connect(func(): _shift_style_preview(1))
	_style_hud.add_child(next_btn)

	# BOTTOM FULL-WIDTH STYLE STUDIO DOCK
	var dock := PanelContainer.new()
	dock.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	dock.offset_left = 18.0
	dock.offset_right = -18.0
	dock.offset_top = -156.0
	dock.offset_bottom = -14.0
	UiTheme.style_modal_panel(dock)
	_style_hud.add_child(dock)

	var dock_v := VBoxContainer.new()
	dock_v.add_theme_constant_override("separation", 10)
	dock.add_child(dock_v)

	_st_dots_row = HBoxContainer.new()
	_st_dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_st_dots_row.add_theme_constant_override("separation", 8)
	dock_v.add_child(_st_dots_row)

	var dock_h := HBoxContainer.new()
	dock_h.add_theme_constant_override("separation", 22)
	dock_h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dock_v.add_child(dock_h)

	# Col 1: Category Tabs (SUITS / SHADES / SHOES)
	_st_tabs_row = HBoxContainer.new()
	_st_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_st_tabs_row.add_theme_constant_override("separation", 8)
	_st_tabs_row.custom_minimum_size = Vector2(280, 0)
	dock_h.add_child(_st_tabs_row)

	# Col 2: Quick Swatch Picker + Drag hint
	var sw_col := VBoxContainer.new()
	sw_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sw_col.alignment = BoxContainer.ALIGNMENT_CENTER
	sw_col.add_theme_constant_override("separation", 8)
	dock_h.add_child(sw_col)

	var sw_hint := Label.new()
	sw_hint.text = "LIVE PREVIEW  ·  DRAG SHERU TO SPIN 360°"
	sw_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sw_hint.add_theme_font_size_override("font_size", 11)
	sw_hint.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	sw_col.add_child(sw_hint)

	_st_swatch_row = HBoxContainer.new()
	_st_swatch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_st_swatch_row.add_theme_constant_override("separation", 12)
	sw_col.add_child(_st_swatch_row)

	# Col 3: Primary Action CTA
	var cta_col := VBoxContainer.new()
	cta_col.custom_minimum_size = Vector2(210, 0)
	cta_col.alignment = BoxContainer.ALIGNMENT_CENTER
	cta_col.add_theme_constant_override("separation", 5)
	dock_h.add_child(cta_col)

	_st_action_btn = Button.new()
	_st_action_btn.custom_minimum_size = Vector2(204, 56)
	_st_action_btn.pressed.connect(_on_style_action)
	cta_col.add_child(_st_action_btn)

	_st_hint_lbl = Label.new()
	_st_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_st_hint_lbl.add_theme_font_size_override("font_size", 11)
	_st_hint_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	cta_col.add_child(_st_hint_lbl)


func _style_catalog(tab: String) -> Array[Dictionary]:
	if tab == "shades":
		return GameData.SHADES
	elif tab == "sneakers":
		return GameData.SNEAKERS
	return GameData.SUITS


func _style_catalog_info(tab: String) -> Dictionary:
	if tab == "shades":
		return {"sel_key": "selected_shades", "unl_key": "unlocked_shades", "fallback": "shade_aviator", "label": "SHADES"}
	elif tab == "sneakers":
		return {"sel_key": "selected_sneakers", "unl_key": "unlocked_sneakers", "fallback": "shoe_gold", "label": "SNEAKERS"}
	return {"sel_key": "selected_suit", "unl_key": "unlocked_suits", "fallback": "suit_white", "label": "SUITS"}


func _open_style_studio() -> void:
	_drawer_panel.visible = false
	_settings_panel.visible = false
	_close_lobby_modals()
	if _showroom_open:
		_close_showroom()
	_style_open = true
	_home_hud.visible = false
	_style_hud.visible = true
	if _hero_car:
		_hero_car.visible = false
	if _shadow_car:
		_shadow_car.visible = false
	if _shadow_lion:
		_shadow_lion.visible = false
	_turntable.position = LION_HOME_POS + Vector3(0.0, 0.02, 0.0)
	_turntable.scale = Vector3(0.62, 1.0, 0.62)
	_turntable.visible = true
	_lion_spin_deg = 180.0
	_select_style_tab(_style_tab)


func _close_style_studio() -> void:
	_style_open = false
	_style_hud.visible = false
	_home_hud.visible = true
	_turntable.visible = false
	_turntable.scale = Vector3.ONE
	if _shadow_car:
		_shadow_car.visible = true
	if _shadow_lion:
		_shadow_lion.visible = true
	if _hero_car:
		_hero_car.visible = true
	_spawn_hero_lion(_stage)
	_refresh_labels()


func _select_style_tab(tab: String) -> void:
	_style_tab = tab
	var info: Dictionary = _style_catalog_info(tab)
	var catalog: Array[Dictionary] = _style_catalog(tab)
	var sel_id: String = str(SaveManager.data.get(str(info["sel_key"]), str(info["fallback"])))
	_style_idx = 0
	for i in range(catalog.size()):
		if str(catalog[i]["id"]) == sel_id:
			_style_idx = i
			break
	_refresh_style_studio()


func _shift_style_preview(delta_i: int) -> void:
	var catalog: Array[Dictionary] = _style_catalog(_style_tab)
	var n: int = catalog.size()
	_style_idx = (_style_idx + delta_i + n) % n
	_refresh_style_studio()


func _refresh_style_studio() -> void:
	var info: Dictionary = _style_catalog_info(_style_tab)
	var catalog: Array[Dictionary] = _style_catalog(_style_tab)
	var sel_key: String = str(info["sel_key"])
	var unl_key: String = str(info["unl_key"])
	var fallback_id: String = str(info["fallback"])
	var item: Dictionary = catalog[_style_idx]
	var iid: String = str(item["id"])
	var unlocked_list: Array = SaveManager.data.get(unl_key, [fallback_id])
	var owned: bool = unlocked_list.has(iid)
	var equipped: bool = (str(SaveManager.data.get(sel_key, fallback_id)) == iid)
	var price: int = int(item["price"])
	var coins: int = int(SaveManager.data["coins"])
	var item_hex: String = str(item["hex"])
	_st_preview_swatch = Color(item_hex)

	# Build live preview colors combining saved items with the previewed item!
	var suit_id: String = str(SaveManager.data.get("selected_suit", "suit_white"))
	var shade_id: String = str(SaveManager.data.get("selected_shades", "shade_aviator"))
	var shoe_id: String = str(SaveManager.data.get("selected_sneakers", "shoe_gold"))
	if _style_tab == "suits":
		suit_id = iid
	elif _style_tab == "shades":
		shade_id = iid
	else:
		shoe_id = iid

	var suit_hex: String = "#ffffff"
	for s_it in GameData.SUITS:
		if str(s_it["id"]) == suit_id:
			suit_hex = str(s_it["hex"])
			break
	var shade_hex: String = "#0c1018"
	for g_it in GameData.SHADES:
		if str(g_it["id"]) == shade_id:
			shade_hex = str(g_it["hex"])
			break
	var shoe_hex: String = "#f5c242"
	for k_it in GameData.SNEAKERS:
		if str(k_it["id"]) == shoe_id:
			shoe_hex = str(k_it["hex"])
			break
	_spawn_hero_lion_preview(suit_hex, shade_hex, shoe_hex, suit_id, shade_id, shoe_id)

	if _turntable_ring_mat:
		var ring_col: Color = _st_preview_swatch if owned else UiTheme.COLOR_RED
		_turntable_ring_mat.albedo_color = ring_col
		_turntable_ring_mat.emission = ring_col

	_st_coins_lbl.text = "%d" % coins
	_st_cat_lbl.text = str(info["label"])
	_st_counter_lbl.text = "%d / %d" % [_style_idx + 1, catalog.size()]
	_st_name_lbl.text = str(item["name"]).to_upper()
	_st_lock_badge.visible = not owned
	_st_unlock_wrap.visible = not owned
	if not owned:
		_st_lock_lbl.text = "LOCKED  ·  %d COINS" % price
		var pct: float = clampf((float(coins) / maxf(1.0, float(price))) * 100.0, 0.0, 100.0)
		_st_unlock_bar.value = pct
		_st_unlock_bar_lbl.text = "%d / %d COINS  (%d%%)" % [mini(coins, price), price, int(roundf(pct))]

	# Dots
	for ch in _st_dots_row.get_children():
		ch.queue_free()
	for i in range(catalog.size()):
		var d_owned: bool = unlocked_list.has(str(catalog[i]["id"]))
		var dot := Button.new()
		dot.text = ""
		dot.custom_minimum_size = Vector2(28 if i == _style_idx else 10, 8)
		var dsb := StyleBoxFlat.new()
		if i == _style_idx:
			dsb.bg_color = UiTheme.COLOR_PURPLE if d_owned else UiTheme.COLOR_RED
		else:
			dsb.bg_color = Color(1.0, 1.0, 1.0, 0.34) if d_owned else Color(0.95, 0.38, 0.45, 0.34)
		dsb.corner_detail = 1
		dsb.set_corner_radius_all(3)
		dot.add_theme_stylebox_override("normal", dsb)
		dot.add_theme_stylebox_override("hover", dsb)
		dot.add_theme_stylebox_override("pressed", dsb)
		var target_i: int = i
		dot.pressed.connect(func():
			_style_idx = target_i
			_refresh_style_studio()
		)
		_st_dots_row.add_child(dot)

	# Category tabs
	for ch in _st_tabs_row.get_children():
		ch.queue_free()
	for cat_pair in [["suits", "SUITS"], ["shades", "SHADES"], ["sneakers", "SHOES"]]:
		var cid: String = str(cat_pair[0])
		var clbl: String = str(cat_pair[1])
		var cbtn := Button.new()
		cbtn.text = clbl
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(84, 44)
		if _style_tab == cid:
			UiTheme.style_gold_cta(cbtn, 16, 13)
		else:
			UiTheme.style_glass_button(cbtn, UiTheme.COLOR_PURPLE, 14, 12, 10, 8)
		cbtn.pressed.connect(func(): _select_style_tab(cid))
		_st_tabs_row.add_child(cbtn)

	# Quick swatch orbs
	for ch in _st_swatch_row.get_children():
		ch.queue_free()
	for i in range(catalog.size()):
		var sw_item: Dictionary = catalog[i]
		var shex: String = str(sw_item["hex"])
		var is_sel: bool = (i == _style_idx)
		var sbtn := Button.new()
		sbtn.custom_minimum_size = Vector2(40 if is_sel else 34, 40 if is_sel else 34)
		sbtn.text = ""
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(shex)
		sb.border_color = Color.WHITE if is_sel else Color(1.0, 1.0, 1.0, 0.30)
		sb.set_border_width_all(3 if is_sel else 1)
		sb.set_corner_radius_all(20)
		sb.shadow_color = Color(Color(shex).r, Color(shex).g, Color(shex).b, 0.55 if is_sel else 0.16)
		sb.shadow_size = 10 if is_sel else 3
		sbtn.add_theme_stylebox_override("normal", sb)
		sbtn.add_theme_stylebox_override("hover", sb)
		sbtn.add_theme_stylebox_override("pressed", sb)
		sbtn.add_theme_stylebox_override("focus", sb)
		UiTheme.attach_juice(sbtn, 12)
		var target_idx: int = i
		sbtn.pressed.connect(func():
			_style_idx = target_idx
			_refresh_style_studio()
		)
		_st_swatch_row.add_child(sbtn)

	# Action button
	if equipped:
		_st_action_btn.text = "EQUIPPED"
		_st_action_btn.disabled = true
		UiTheme.style_gold_cta(_st_action_btn, 20, 16)
		_st_hint_lbl.text = "WEARING NOW"
	elif owned:
		_st_action_btn.text = "EQUIP"
		_st_action_btn.disabled = false
		UiTheme.style_play_button(_st_action_btn, 18)
		_st_hint_lbl.text = "OWNED · TAP TO WEAR"
	elif coins >= price:
		_st_action_btn.text = "UNLOCK · %d" % price
		_st_action_btn.disabled = false
		UiTheme.style_gold_cta(_st_action_btn, 20, 16)
		_st_hint_lbl.text = "READY TO UNLOCK"
	else:
		_st_action_btn.text = "LOCKED · %d" % price
		_st_action_btn.disabled = true
		UiTheme.style_locked_button(_st_action_btn, 20, 15)
		_st_hint_lbl.text = "NEED %d MORE COINS" % (price - coins)


func _on_style_action() -> void:
	var info: Dictionary = _style_catalog_info(_style_tab)
	var catalog: Array[Dictionary] = _style_catalog(_style_tab)
	var sel_key: String = str(info["sel_key"])
	var unl_key: String = str(info["unl_key"])
	var fallback_id: String = str(info["fallback"])
	var item: Dictionary = catalog[_style_idx]
	var iid: String = str(item["id"])
	var price: int = int(item["price"])
	var cur_unlocked: Array = SaveManager.data.get(unl_key, [fallback_id])
	if cur_unlocked.has(iid):
		SaveManager.data[sel_key] = iid
		SaveManager.persist()
		AudioManager.play_powerup()
	elif int(SaveManager.data["coins"]) >= price:
		SaveManager.data["coins"] = int(SaveManager.data["coins"]) - price
		cur_unlocked.append(iid)
		SaveManager.data[unl_key] = cur_unlocked
		SaveManager.data[sel_key] = iid
		SaveManager.persist()
		AudioManager.play_powerup()
	else:
		AudioManager.play_stumble()
	_refresh_style_studio()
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
	var eng_lv_hdr: int = _get_vehicle_upgrade(vid, "engine")
	_sr_speed_lbl.text = "%d KM/H" % int(int(v["top_speed_kmh"]) + (eng_lv_hdr - 1) * 10)
	_sr_lock_badge.visible = not owned
	_sr_unlock_wrap.visible = not owned
	if not owned:
		_sr_lock_lbl.text = "LOCKED  ·  %d COINS" % price
		var pct_car: float = clampf((float(coins) / maxf(1.0, float(price))) * 100.0, 0.0, 100.0)
		_sr_unlock_bar.value = pct_car
		_sr_unlock_bar_lbl.text = "%d / %d COINS  (%d%%)" % [mini(coins, price), price, int(roundf(pct_car))]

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
	if not _showroom_open and not _style_open:
		return
	var bot_cut: float = 180.0 if _showroom_open else 166.0
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event as InputEventScreenTouch
		var vh: float = get_viewport_rect().size.y
		if t.pressed and t.position.y > 90.0 and t.position.y < vh - bot_cut:
			_drag_active = true
			_drag_last_x = t.position.x
		elif not t.pressed:
			_drag_active = false
	elif event is InputEventScreenDrag and _drag_active:
		var d: InputEventScreenDrag = event as InputEventScreenDrag
		var dx: float = (d.position.x - _drag_last_x) * 0.50
		if _showroom_open:
			_car_spin_deg += dx
		else:
			_lion_spin_deg += dx
		_drag_last_x = d.position.x
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		var vh: float = get_viewport_rect().size.y
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed and mb.position.y > 90.0 and mb.position.y < vh - bot_cut:
				_drag_active = true
				_drag_last_x = mb.position.x
			elif not mb.pressed:
				_drag_active = false
	elif event is InputEventMouseMotion and _drag_active:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		var dx: float = (mm.position.x - _drag_last_x) * 0.50
		if _showroom_open:
			_car_spin_deg += dx
		else:
			_lion_spin_deg += dx
		_drag_last_x = mm.position.x


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	_showcase_t += dt
	var smooth: float = 1.0 - exp(-5.5 * dt)

	if _showroom_open:
		# Smooth zoom onto the rotating showroom turntable!
		if _camera:
			var target_pos := CAR_HOME_POS + Vector3(0.0, 1.92, 4.55)
			_camera.position = _camera.position.lerp(target_pos, smooth)
			_camera.look_at(CAR_HOME_POS + Vector3(0.0, 0.72, 0.0), Vector3.UP)
		if not _drag_active:
			_car_spin_deg += dt * 18.0
		if _hero_car:
			_hero_car.rotation_degrees.y = _car_spin_deg
		if _turntable:
			_turntable.rotation_degrees.y = _car_spin_deg * 0.35
	elif _style_open:
		# Dramatic full-screen spotlight camera focused right onto Sheru Bhai!
		if _camera:
			var target_st := LION_HOME_POS + Vector3(0.0, 1.62, 3.05)
			_camera.position = _camera.position.lerp(target_st, smooth)
			_camera.look_at(LION_HOME_POS + Vector3(0.0, 1.05, 0.0), Vector3.UP)
		if not _drag_active:
			_lion_spin_deg += dt * 16.0
		if _hero_data.has("root"):
			var sroot: Node3D = _hero_data["root"] as Node3D
			if sroot:
				if _hero_pop > 0.0:
					_hero_pop = maxf(0.0, _hero_pop - dt * 4.2)
					var sp: float = 1.0 + sin(_hero_pop * PI) * 0.12
					sroot.scale = Vector3(sp, sp, sp)
				else:
					sroot.scale = Vector3.ONE
				sroot.rotation_degrees.y = _lion_spin_deg
		if _turntable:
			_turntable.rotation_degrees.y = _lion_spin_deg * 0.45
	else:
		if _camera:
			var cam_x: float = 0.18 + sin(_showcase_t * 0.50) * 0.30
			_camera.position.x = lerpf(_camera.position.x, cam_x, smooth)
			_camera.position.y = lerpf(_camera.position.y, 2.08 + sin(_showcase_t * 0.85) * 0.05, smooth)
			_camera.position.z = lerpf(_camera.position.z, 2.52, smooth)
			_camera.look_at(Vector3(0.0, 1.32, -4.95), Vector3.UP)
		if _hero_car:
			_hero_car.rotation_degrees.y = lerpf(_hero_car.rotation_degrees.y, CAR_HOME_YAW, smooth)
		if _hero_data.has("root"):
			var hroot: Node3D = _hero_data["root"] as Node3D
			if hroot:
				if _hero_pop > 0.0:
					_hero_pop = maxf(0.0, _hero_pop - dt * 3.8)
					var s_pop: float = 1.0 + sin(_hero_pop * PI) * 0.14
					hroot.scale = Vector3(s_pop, s_pop, s_pop)
				else:
					hroot.scale = Vector3.ONE
				hroot.rotation_degrees.y = lerpf(hroot.rotation_degrees.y, 156.0, smooth)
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
		if _daily_pulse_dot and _daily_pulse_dot.visible:
			var dp: float = 0.88 + sin(_showcase_t * 5.0) * 0.16
			_daily_pulse_dot.scale = Vector2(dp, dp)
		if _play_btn and not _play_btn.disabled and not _play_btn.is_pressed():
			_play_btn.pivot_offset = _play_btn.size * 0.5
			var ps: float = 1.0 + sin(_showcase_t * 3.2) * 0.022
			_play_btn.scale = Vector2(ps, ps)


func _on_play_pressed() -> void:
	_play_btn.disabled = true
	if _play_sub_lbl:
		_play_sub_lbl.text = "LOADING..."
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
	_close_lobby_modals()
	if _settings_panel:
		_settings_panel.refresh_values()
		_settings_panel.visible = not _settings_panel.visible


func _refresh_labels() -> void:
	var coins: int = int(SaveManager.data["coins"])
	_coins_lbl.text = "%d" % coins
	_best_lbl.text = "%d" % int(SaveManager.data["best_score"])
	if _sr_coins_lbl:
		_sr_coins_lbl.text = "%d" % coins
	if _st_coins_lbl:
		_st_coins_lbl.text = "%d" % coins

	# Update Player Profile Level & XP
	if _prof_lvl_lbl and _prof_rank_lbl and _prof_xp_bar:
		var prog: Dictionary = _compute_player_progress()
		_prof_lvl_lbl.text = "LV.%d" % int(prog["level"])
		_prof_rank_lbl.text = str(prog["rank"])
		_prof_xp_bar.value = float(prog["pct"])

	# Update Live World / Mode / Equipped Car Chips
	var b_info: Dictionary = GameData.BIOMES.get(GameData.selected_biome, GameData.BIOMES["mumbai_marine"])
	var b_full: String = str(b_info["name"])
	var b_short: String = b_full.split(" ")[0].to_upper()
	if _world_chip_lbl:
		_world_chip_lbl.text = "%s · %s" % [b_short, GameData.selected_weather.to_upper()]

	var m_name: String = "ENDLESS RUSH"
	for m in GameData.GAME_MODES:
		if str(m["id"]) == GameData.selected_mode:
			m_name = str(m["name"]).to_upper()
			break
	if _mode_chip_lbl:
		_mode_chip_lbl.text = m_name
	if _play_sub_lbl:
		_play_sub_lbl.text = m_name

	if _car_chip_lbl:
		var eq_id: String = str(SaveManager.data.get("selected_vehicle", "sheru_gtr"))
		var eq_spec: Dictionary = GameData.get_vehicle_spec(eq_id)
		var eng_lv: int = _get_vehicle_upgrade(eq_id, "engine")
		var spd: int = int(eq_spec["top_speed_kmh"]) + (eng_lv - 1) * 10
		_car_chip_lbl.text = "%s · %d KM/H" % [str(eq_spec["name"]).to_upper(), spd]

	# Update Unified Dock sub-labels & red claim notification badges
	var owned_cars: int = SaveManager.data.get("unlocked_vehicles", []).size()
	var total_styles: int = GameData.SUITS.size() + GameData.SHADES.size() + GameData.SNEAKERS.size()
	var owned_styles: int = SaveManager.data.get("unlocked_suits", []).size() + SaveManager.data.get("unlocked_shades", []).size() + SaveManager.data.get("unlocked_sneakers", []).size()
	var ready_m: int = _count_claimable_missions()
	var claimed_m: int = SaveManager.data.get("claimed_missions", []).size()
	var daily_ready: bool = SaveManager.can_claim_daily()
	var day_num: int = (int(SaveManager.data.get("daily_day", 0)) % GameData.DAILY_REWARDS.size()) + 1

	if _dock_sub_labels.has("garage"):
		(_dock_sub_labels["garage"] as Label).text = "%d/%d CARS" % [owned_cars, GameData.VEHICLES.size()]
	if _dock_sub_labels.has("style"):
		(_dock_sub_labels["style"] as Label).text = "%d/%d LOOKS" % [owned_styles, total_styles]
	if _dock_sub_labels.has("missions"):
		(_dock_sub_labels["missions"] as Label).text = ("%d READY!" % ready_m) if ready_m > 0 else ("%d/%d DONE" % [claimed_m, GameData.MISSIONS.size()])
	if _dock_sub_labels.has("daily"):
		(_dock_sub_labels["daily"] as Label).text = "CLAIM!" if daily_ready else ("DAY %d" % day_num)
	if _dock_sub_labels.has("worlds"):
		(_dock_sub_labels["worlds"] as Label).text = b_short

	if _dock_badges.has("missions"):
		(_dock_badges["missions"] as Control).visible = (ready_m > 0)
	if _dock_badges.has("daily"):
		(_dock_badges["daily"] as Control).visible = daily_ready

	# Update Home Screen Next Car Unlock Goal
	if _home_next_lbl and _home_next_bar:
		var best_idx: int = -1
		var best_price: int = 9999999
		for i in range(GameData.VEHICLES.size()):
			var vv: Dictionary = GameData.VEHICLES[i]
			if not SaveManager.data["unlocked_vehicles"].has(str(vv["id"])):
				var p: int = int(vv["price"])
				if p < best_price:
					best_price = p
					best_idx = i
		_home_next_idx = best_idx
		if best_idx >= 0:
			var next_v: Dictionary = GameData.VEHICLES[best_idx]
			var pct: float = clampf((float(coins) / maxf(1.0, float(best_price))) * 100.0, 0.0, 100.0)
			_home_next_bar.value = pct
			var v_short: String = str(next_v["name"]).to_upper()
			if coins >= best_price:
				_home_next_lbl.text = v_short
				if _home_next_sub_lbl:
					_home_next_sub_lbl.text = "READY!"
					_home_next_sub_lbl.add_theme_color_override("font_color", UiTheme.COLOR_PLAY_GREEN_LIGHT)
				UiTheme.style_progress_bar(_home_next_bar, UiTheme.COLOR_PLAY_GREEN_LIGHT, 5.0)
			else:
				_home_next_lbl.text = v_short
				if _home_next_sub_lbl:
					_home_next_sub_lbl.text = "%d/%d" % [coins, best_price]
					_home_next_sub_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
				UiTheme.style_progress_bar(_home_next_bar, UiTheme.COLOR_GOLD, 5.0)
		else:
			_home_next_bar.value = 100.0
			_home_next_lbl.text = "ALL CARS OWNED"
			if _home_next_sub_lbl:
				_home_next_sub_lbl.text = "MAX"
				_home_next_sub_lbl.add_theme_color_override("font_color", UiTheme.COLOR_CYAN)


func _toggle_drawer(kind: String) -> void:
	_close_lobby_modals()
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
		title.text = "WORLDS & LIGHTING"
		for bid in GameData.BIOME_ORDER:
			var selected: bool = (GameData.selected_biome == bid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 44)
			btn.text = str(GameData.BIOMES[bid]["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 16, 13)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 16, 13)
			btn.pressed.connect(func():
				GameData.selected_biome = bid
				_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)
				_refresh_labels()
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
		var w_btn := Button.new()
		w_btn.custom_minimum_size = Vector2(260, 42)
		w_btn.text = "LIGHTING  ·  %s" % GameData.selected_weather.to_upper()
		UiTheme.style_glass_button(w_btn, UiTheme.COLOR_ORANGE, 16, 13)
		w_btn.pressed.connect(func():
			var ws: Array[String] = ["sunset", "day", "night", "monsoon"]
			GameData.selected_weather = ws[(ws.find(GameData.selected_weather) + 1) % ws.size()]
			_world.apply_biome_and_weather(GameData.selected_biome, GameData.selected_weather)
			_refresh_labels()
			_rebuild_drawer()
		)
		_drawer_list.add_child(w_btn)
	else:
		title.text = "GAME MODES"
		for m in GameData.GAME_MODES:
			var mid: String = str(m["id"])
			var selected: bool = (GameData.selected_mode == mid)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 46)
			btn.text = str(m["name"])
			if selected:
				UiTheme.style_gold_cta(btn, 16, 14)
			else:
				UiTheme.style_glass_button(btn, UiTheme.COLOR_PURPLE, 16, 13)
			btn.pressed.connect(func():
				GameData.selected_mode = mid
				_refresh_labels()
				_rebuild_drawer()
			)
			_drawer_list.add_child(btn)
