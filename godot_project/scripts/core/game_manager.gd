extends Node3D

# Master 60 FPS Subway Surfers-style Hybrid Runner + Luxury Driving Controller
# Features:
#  - Shared ActorFactory Sheru Bhai white lion & neon-trimmed supercar (auto-loads .glb overrides!)
#  - Real road challenges: Mumbai BEST Buses, Jump Barriers (+ curved coin arcs), Slide Gates, Traffic & Speed Boost Pads
#  - Glowing spinning buff pickups (Magnet, Jetpack, 2x Aura, Shield, Super Nitro, Bodyguard Squad, Escape)
#  - Object pooling, shared GPU materials/meshes, Thermal Performance Management & 60 FPS frame pacing

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment

# Shared cached materials & meshes
var _mat_coin: StandardMaterial3D
var _mat_tire: StandardMaterial3D
var _mat_rim: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_tail: StandardMaterial3D
var _mat_head: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_trim: StandardMaterial3D
var _mesh_coin: CylinderMesh
var _mesh_powerup: SphereMesh
var _mesh_halo: TorusMesh
var _mesh_wheel: CylinderMesh
var _mesh_rim: CylinderMesh

# Object pools (zero runtime GC churn!)
var _coin_pool: Array[MeshInstance3D] = []
var _powerup_pools: Dictionary = {}
var _car_pool: Array[Node3D] = []
var _bus_pool: Array[Node3D] = []
var _barrier_pool: Array[Node3D] = []
var _gate_pool: Array[Node3D] = []
var _boost_pool: Array[Node3D] = []

var _runner_node: Node3D
var _runner_arm_l: Node3D
var _runner_arm_r: Node3D
var _runner_leg_l: Node3D
var _runner_leg_r: Node3D
var _runner_tail: Node3D
var _runner_anim: AnimationPlayer
var _runner_cur_anim: String = ""
var _runner_action_timer: float = 0.0
var _runner_is_custom: bool = false

var _vehicle_node: Node3D
var _vehicle_wheels: Array[MeshInstance3D] = []
var _vehicle_flames: Array[MeshInstance3D] = []
var _vehicle_anim: AnimationPlayer
var _vehicle_is_custom: bool = false

var _obstacles: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _rivals: Array[Dictionary] = []
var _bodyguards: Array[Node3D] = []

# Runtime state
var _mode: String = "endless_rush"
var _phase: String = "running"
var _biome: String = "mumbai_marine"
var _weather: String = "sunset"
var _camera_mode: int = 0

var _lane: int = 1
var _prev_lane: int = 1
var _player_x: float = 0.0
var _player_y: float = 0.0
var _player_vy: float = 0.0
var _player_vx: float = 0.0
var _is_grounded: bool = true
var _slide_timer: float = 0.0
var _coyote_timer: float = 0.1
var _jump_buffer: float = 0.0
var _run_cycle: float = 0.0
var _boost_timer: float = 0.0
var _stumble_timer: float = 0.0

var _speed_ms: float = 21.0
var _vehicle_yaw: float = 0.0
var _vehicle_roll: float = 0.0
var _nitro: float = 75.0
var _fuel: float = 100.0
var _vehicle_charge: float = 60.0
var _is_drifting: bool = false
var _is_nitro_active: bool = false
var _drift_score: float = 0.0
var _current_drift: float = 0.0

var _score: float = 0.0
var _coins_run: int = 0
var _distance: float = 0.0
var _health: int = 3
var _combo: int = 0
var _combo_timer: float = 0.0
var _near_misses: int = 0
var _challenge_timer: float = 60.0
var _vehicles_entered: int = 0
var _active_powerups: Dictionary = {}
var _zone_idx: int = 0
var _next_milestone: int = 250
var _announced_best: bool = false
var _car_ready_announced: bool = false
var _last_charge_pct: int = -1
var _last_hybrid_ready: bool = false
var _last_xp_hud_state: String = ""

var _invuln_timer: float = 0.9
var _hitstop_timer: float = 0.0
var _camera_trauma: float = 0.0
var _flash_alpha: float = 0.0
var _flash_color: Color = Color(1.0, 0.18, 0.18, 1.0)
var _spawn_cursor: float = 0.0
var _elapsed: float = 0.0
var _paused: bool = false
var _finished: bool = false

var _mesh_particle: BoxMesh
var _particle_pool: Array[MeshInstance3D] = []
var _active_particles: Array[Dictionary] = []

# Touch flags
var _touch_start: Vector2 = Vector2.ZERO
var _touch_left: bool = false
var _touch_right: bool = false
var _touch_drift: bool = false
var _touch_nitro: bool = false

# HUD
var _score_lbl: Label
var _coins_lbl: Label
var _health_lbl: Label
var _info_lbl: Label
var _speed_lbl: Label
var _nitro_bar: ProgressBar
var _fuel_bar: ProgressBar
var _dialogue_lbl: Label
var _dialogue_panel: PanelContainer
var _dialogue_timer: float = 0.0
var _pop_lbl: Label
var _pop_timer: float = 0.0
var _combo_panel: PanelContainer
var _combo_lbl: Label
var _zone_lbl: Label
var _powerup_lbl: Label
var _hybrid_btn: GameIconButton
var _xp_label: Label
var _xp_glow_panel: PanelContainer
var _speed_dial: SpeedDial
var _speed_fx: SpeedFxOverlay
var _sound_btn: GameIconButton
var _touch_layer: Control
var _left_btn: GameIconButton
var _right_btn: GameIconButton
var _jump_btn: GameIconButton
var _slide_btn: GameIconButton
var _drift_btn: GameIconButton
var _nitro_btn: GameIconButton
var _flash_rect: ColorRect
var _pause_panel: PanelContainer
var _settings_panel: SettingsPanel
var _edit_bar: PanelContainer
var _edit_phase_btn: Button
var _editing_controls: bool = false
var _edit_preview_phase: String = "running"
var _drag_key: String = ""
var _drag_btn: Control
var _drag_grab_offset: Vector2 = Vector2.ZERO
var _result_panel: PanelContainer
var _result_title: Label
var _result_stats: Label


func _ready() -> void:
	_mode = GameData.selected_mode
	_biome = GameData.selected_biome
	_weather = GameData.selected_weather
	_phase = "running" if _mode == "endless_rush" else "driving"
	if _phase == "driving":
		_speed_ms = 36.0
		_vehicles_entered = 1

	_init_shared_assets()
	_setup_environment()
	_setup_actors()
	_prewarm_pools()
	_setup_hud()
	_world.apply_biome_and_weather(_biome, _weather)
	PerfManager.thermal_tier_changed.connect(_on_thermal_tier_changed)

	_spawn_coin_arc(1, -22.0, 5, 0.95, 0.0)
	_spawn_challenge_row(-64.0)
	_spawn_challenge_row(-104.0)
	_spawn_challenge_row(-144.0)
	if _mode == "street_race":
		_spawn_rivals()

	_show_dialogue(GameData.pick_dialogue("start"))
	_show_pop("ZONE 1 · WARM-UP", UiTheme.COLOR_CYAN)
	AudioManager.set_bgm_mode("rush")


func _on_thermal_tier_changed(tier: int, _scale_val: float, _label: String) -> void:
	if _sun_light:
		_sun_light.shadow_enabled = (tier == 0 and str(SaveManager.data["settings"]["graphics"]) == "high")


func _init_shared_assets() -> void:
	_mat_coin = StandardMaterial3D.new()
	_mat_coin.albedo_color = Color("#ffd43b")
	_mat_coin.metallic = 0.92
	_mat_coin.roughness = 0.14
	_mat_coin.emission_enabled = true
	_mat_coin.emission = Color("#b87d00")
	_mat_coin.emission_energy_multiplier = 0.9

	_mat_tire = StandardMaterial3D.new()
	_mat_tire.albedo_color = Color("#16171d")
	_mat_rim = StandardMaterial3D.new()
	_mat_rim.albedo_color = Color("#eef2f8")
	_mat_rim.metallic = 0.92
	_mat_glass = StandardMaterial3D.new()
	_mat_glass.albedo_color = Color("#0f1a29")
	_mat_glass.roughness = 0.08
	_mat_glass.metallic = 0.72
	_mat_tail = StandardMaterial3D.new()
	_mat_tail.albedo_color = Color("#ff2424")
	_mat_tail.emission_enabled = true
	_mat_tail.emission = Color("#ff1e1e")
	_mat_tail.emission_energy_multiplier = 2.8
	_mat_head = StandardMaterial3D.new()
	_mat_head.albedo_color = Color("#fff6d4")
	_mat_head.emission_enabled = true
	_mat_head.emission = Color("#ffe59e")
	_mat_head.emission_energy_multiplier = 2.2
	_mat_flame = StandardMaterial3D.new()
	_mat_flame.albedo_color = Color("#38bdf8")
	_mat_flame.emission_enabled = true
	_mat_flame.emission = Color("#0ea5e9")
	_mat_flame.emission_energy_multiplier = 3.5
	_mat_trim = StandardMaterial3D.new()
	_mat_trim.albedo_color = Color("#151821")

	_mesh_coin = CylinderMesh.new()
	_mesh_coin.top_radius = 0.45
	_mesh_coin.bottom_radius = 0.45
	_mesh_coin.height = 0.14
	_mesh_coin.radial_segments = 14
	_mesh_powerup = SphereMesh.new()
	_mesh_powerup.radius = 0.56
	_mesh_halo = TorusMesh.new()
	_mesh_halo.inner_radius = 0.72
	_mesh_halo.outer_radius = 0.84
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
	_mesh_particle = BoxMesh.new()
	_mesh_particle.size = Vector3(0.24, 0.24, 0.24)


func _prewarm_pools() -> void:
	for i in range(36):
		var cm := MeshInstance3D.new()
		cm.mesh = _mesh_coin
		cm.material_override = _mat_coin
		cm.rotation_degrees.x = 90.0
		cm.visible = false
		add_child(cm)
		_coin_pool.append(cm)

	# Prewarm distinct sculpted 3D power-up pools (Magnet, Shield, Jetpack, Nitro, Aura, Squad, Escape)
	for pk in GameData.POWER_UPS.keys():
		var pid: String = str(pk)
		var arr: Array[Node3D] = []
		for j in range(2):
			var pnode: Node3D = ActorFactory.build_powerup_mesh(pid)
			pnode.visible = false
			add_child(pnode)
			arr.append(pnode)
		_powerup_pools[pid] = arr

	var car_cols: Array[Color] = [Color("#f5c242"), Color("#e11d48"), Color("#2563eb"), Color("#f8fafc"), Color("#16a34a")]
	for i in range(10):
		var taxi: bool = (i % 3 == 0)
		var custom_tr: Node3D = ActorFactory.try_load_traffic_glb(taxi)
		var node: Node3D
		if custom_tr:
			node = custom_tr
		else:
			var col: Color = Color("#18191f") if taxi else car_cols[i % car_cols.size()]
			var roof: Color = Color("#ffd43b") if taxi else col
			var built: Dictionary = ActorFactory.build_stylized_car(col, roof, false, _mat_glass, _mat_tire, _mat_rim, _mat_tail, _mat_head, _mat_trim, _mesh_wheel, _mesh_rim)
			node = built["root"] as Node3D
		node.visible = false
		add_child(node)
		_car_pool.append(node)

	var bus_cols: Array[Color] = [Color("#dc2626"), Color("#0284c7"), Color("#16a34a")]
	for i in range(5):
		var bus: Node3D = ActorFactory.build_bus_obstacle(bus_cols[i % bus_cols.size()], _mat_glass, _mat_tire, _mat_head, _mat_tail)
		bus.visible = false
		add_child(bus)
		_bus_pool.append(bus)

	for i in range(5):
		var bar: Node3D = ActorFactory.build_jump_barrier()
		bar.visible = false
		add_child(bar)
		_barrier_pool.append(bar)

	for i in range(5):
		var gate: Node3D = ActorFactory.build_slide_gate()
		gate.visible = false
		add_child(gate)
		_gate_pool.append(gate)

	for i in range(4):
		var bp: Node3D = ActorFactory.build_boost_pad()
		bp.visible = false
		add_child(bp)
		_boost_pool.append(bp)

	for i in range(28):
		var pt := MeshInstance3D.new()
		pt.mesh = _mesh_particle
		pt.visible = false
		add_child(pt)
		_particle_pool.append(pt)


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_density = 0.0020
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-36.0, -34.0, 0.0)
	_sun_light.shadow_enabled = (str(SaveManager.data["settings"]["graphics"]) == "high")
	add_child(_sun_light)

	_camera = Camera3D.new()
	_camera.fov = 64.0
	_camera.position = Vector3(0.0, 3.2, 6.8)
	add_child(_camera)

	_world = WorldStreamer.new()
	add_child(_world)
	_world.setup(_sun_light, _world_env)


func _setup_actors() -> void:
	var hero: Dictionary = ActorFactory.build_sheru_bhai()
	_runner_node = hero["root"] as Node3D
	_runner_arm_l = hero["arm_l"] as Node3D
	_runner_arm_r = hero["arm_r"] as Node3D
	_runner_leg_l = hero["leg_l"] as Node3D
	_runner_leg_r = hero["leg_r"] as Node3D
	_runner_tail = hero["tail"] as Node3D
	_runner_anim = hero.get("anim_player", null) as AnimationPlayer
	_runner_is_custom = bool(hero["is_custom"])
	add_child(_runner_node)
	_play_runner_anim("run", 1.0)

	var vid: String = str(SaveManager.data["selected_vehicle"])
	var vspec: Dictionary = GameData.get_vehicle_spec(vid)
	var default_paint: String = str(vspec.get("paint", "#f5f2ea"))
	var paint_hex: String = str(SaveManager.data["vehicle_paints"].get(vid, default_paint))
	var custom_car: Node3D = ActorFactory.try_load_glb("res://assets/models/%s.glb" % vid)
	if custom_car:
		if paint_hex.to_lower() != default_paint.to_lower():
			ActorFactory.tint_glb_body(custom_car, Color(paint_hex))
		_vehicle_node = custom_car
		_vehicle_anim = ActorFactory.setup_vehicle_drive_anim(custom_car, true)
		var kit_flames: Array[MeshInstance3D] = ActorFactory.attach_hypercar_rear_detail(custom_car, true)
		for kf in kit_flames:
			_vehicle_flames.append(kf)
		_vehicle_is_custom = true
	else:
		var built: Dictionary = ActorFactory.build_stylized_car(Color(paint_hex), Color(paint_hex), true, _mat_glass, _mat_tire, _mat_rim, _mat_tail, _mat_head, _mat_trim, _mesh_wheel, _mesh_rim)
		_vehicle_node = built["root"] as Node3D
		_vehicle_wheels = built["wheels"]
		for ex in [-0.46, 0.46]:
			var flame := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.02
			fm.bottom_radius = 0.14
			fm.height = 1.25
			fm.radial_segments = 10
			flame.mesh = fm
			flame.material_override = _mat_flame
			flame.rotation_degrees.x = 90.0
			flame.position = Vector3(float(ex), 0.40, 3.0)
			flame.visible = false
			_vehicle_node.add_child(flame)
			_vehicle_flames.append(flame)
	add_child(_vehicle_node)

	for i in range(2):
		var bg_built: Dictionary = ActorFactory.build_stylized_car(Color("#12141a"), Color("#12141a"), false, _mat_glass, _mat_tire, _mat_rim, _mat_tail, _mat_head, _mat_trim, _mesh_wheel, _mesh_rim)
		var bg: Node3D = bg_built["root"] as Node3D
		bg.visible = false
		add_child(bg)
		_bodyguards.append(bg)

	_sync_actor_visibility()


func _sync_actor_visibility() -> void:
	var running: bool = (_phase == "running")
	var btn_running: bool = (_edit_preview_phase == "running") if _editing_controls else running
	_runner_node.visible = running
	_vehicle_node.visible = not running
	if _jump_btn:
		_jump_btn.visible = btn_running
	if _slide_btn:
		_slide_btn.visible = btn_running
	if _drift_btn:
		_drift_btn.visible = not btn_running
	if _nitro_btn:
		_nitro_btn.visible = not btn_running
	if _hybrid_btn:
		_hybrid_btn.icon_kind = "car" if running else "runner"
		if running:
			var rdy: bool = (_mode == "free_roam" or _vehicle_charge >= 100.0)
			_hybrid_btn.sub_label = "DRIVE!" if rdy else ("CAR %d%%" % int(_vehicle_charge))
			_hybrid_btn.ring_progress = 1.0 if rdy else clampf(_vehicle_charge / 100.0, 0.0, 1.0)
			UiTheme.style_car_ready_button(_hybrid_btn, rdy)
		else:
			_hybrid_btn.sub_label = "RUN"
			_hybrid_btn.ring_progress = -1.0
			UiTheme.style_car_ready_button(_hybrid_btn, false)
		_hybrid_btn.queue_redraw()


func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	# Fullscreen lightweight Rain / Nitro Speed-Line Overlay (GRID Legends / Asphalt feel)
	_speed_fx = SpeedFxOverlay.new()
	_speed_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_speed_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_speed_fx)

	# Top-Left Compact Score + Zone + Live Combo Badge
	var tl_wrap := VBoxContainer.new()
	tl_wrap.position = Vector2(20, 16)
	tl_wrap.add_theme_constant_override("separation", 6)
	root.add_child(tl_wrap)

	var tl_panel := PanelContainer.new()
	UiTheme.style_hud_panel(tl_panel, UiTheme.COLOR_GOLD, 16, 16, 8)
	tl_wrap.add_child(tl_panel)
	var tl := VBoxContainer.new()
	tl.add_theme_constant_override("separation", 1)
	tl_panel.add_child(tl)
	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 28)
	_score_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	_score_lbl.add_theme_color_override("font_outline_color", UiTheme.COLOR_OUTLINE)
	_score_lbl.add_theme_constant_override("outline_size", 3)
	tl.add_child(_score_lbl)
	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 12)
	tl.add_child(sub_row)
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 15)
	_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	sub_row.add_child(_coins_lbl)
	_health_lbl = Label.new()
	_health_lbl.add_theme_font_size_override("font_size", 15)
	_health_lbl.add_theme_color_override("font_color", Color("#fb7185"))
	sub_row.add_child(_health_lbl)
	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 12)
	_info_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	tl.add_child(_info_lbl)
	_zone_lbl = Label.new()
	_zone_lbl.add_theme_font_size_override("font_size", 11)
	_zone_lbl.add_theme_color_override("font_color", UiTheme.COLOR_CYAN)
	tl.add_child(_zone_lbl)

	# Glowing Combo Multiplier Badge (appears when streaking!)
	_combo_panel = PanelContainer.new()
	_combo_panel.visible = false
	UiTheme.style_pill_badge(_combo_panel, UiTheme.COLOR_GOLD, 14, 5)
	tl_wrap.add_child(_combo_panel)
	_combo_lbl = Label.new()
	_combo_lbl.add_theme_font_size_override("font_size", 15)
	_combo_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	_combo_panel.add_child(_combo_lbl)

	# Center Floating Dopamine Popup (CLOSE CALL!, x3 COMBO!, JETPACK SKY!, CAR READY!)
	_pop_lbl = Label.new()
	_pop_lbl.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_pop_lbl.position = Vector2(-240, 88)
	_pop_lbl.custom_minimum_size = Vector2(480, 46)
	_pop_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_pop_lbl.add_theme_font_size_override("font_size", 28)
	_pop_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	_pop_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.12, 0.88))
	_pop_lbl.add_theme_constant_override("outline_size", 5)
	_pop_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pop_lbl.visible = false
	root.add_child(_pop_lbl)

	# Screen impact flash vignette overlay (red damage, cyan shield, gold boost)
	_flash_rect = ColorRect.new()
	_flash_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.color = Color(1.0, 0.15, 0.15, 0.0)
	root.add_child(_flash_rect)

	# Top-Right Sleek Angled Utility Buttons (CAR button moved to handy bottom-right thumb arc!)
	var tr := HBoxContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-206, 16)
	tr.add_theme_constant_override("separation", 10)
	root.add_child(tr)

	var is_muted: bool = bool(SaveManager.data["settings"]["muted"])
	_sound_btn = UiTheme.make_icon_button("sound_off" if is_muted else "sound_on", Vector2(56, 56), UiTheme.COLOR_GOLD, "", Color(0.08, 0.16, 0.32, 0.85), false)
	_sound_btn.pressed.connect(_toggle_mute)
	tr.add_child(_sound_btn)
	var cam_btn: GameIconButton = UiTheme.make_icon_button("cam", Vector2(56, 56), UiTheme.COLOR_CYAN, "CAM", Color(0.06, 0.22, 0.38, 0.85), false)
	cam_btn.pressed.connect(func(): _camera_mode = (_camera_mode + 1) % 4)
	tr.add_child(cam_btn)
	var pause_btn: GameIconButton = UiTheme.make_icon_button("pause", Vector2(56, 56), UiTheme.COLOR_TEXT, "", Color(0.18, 0.12, 0.28, 0.85), false)
	pause_btn.pressed.connect(_toggle_pause)
	tr.add_child(pause_btn)

	# Bottom-Center Dialogue, Active Power-Up Indicator & Glowing Car XP / Speedometer Gauge
	var bc := VBoxContainer.new()
	bc.anchor_left = 0.5
	bc.anchor_right = 0.5
	bc.anchor_top = 1.0
	bc.anchor_bottom = 1.0
	bc.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bc.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bc.offset_left = -180.0
	bc.offset_right = 180.0
	bc.offset_bottom = -12.0
	bc.alignment = BoxContainer.ALIGNMENT_END
	bc.add_theme_constant_override("separation", 6)
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bc)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.visible = false
	UiTheme.style_hud_panel(_dialogue_panel, UiTheme.COLOR_GOLD, 12, 14, 5)
	bc.add_child(_dialogue_panel)
	_dialogue_lbl = Label.new()
	_dialogue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogue_lbl.add_theme_font_size_override("font_size", 14)
	_dialogue_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	_dialogue_panel.add_child(_dialogue_lbl)

	_powerup_lbl = Label.new()
	_powerup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_powerup_lbl.add_theme_font_size_override("font_size", 14)
	_powerup_lbl.add_theme_color_override("font_color", UiTheme.COLOR_CYAN)
	bc.add_child(_powerup_lbl)

	# Iconic curved motorsport tachometer & Car-XP arc dial (GRID Legends / Real Racing style)
	_speed_dial = SpeedDial.new()
	_speed_dial.custom_minimum_size = Vector2(132, 132)
	_speed_dial.size = Vector2(132, 132)
	_speed_dial.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_speed_dial.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bc.add_child(_speed_dial)

	# Minimal hidden legacy bar container kept purely for endless_rush fuel strip
	_xp_glow_panel = PanelContainer.new()
	_xp_glow_panel.visible = false
	UiTheme.style_hud_panel(_xp_glow_panel, UiTheme.COLOR_CYAN, 14, 14, 6)
	bc.add_child(_xp_glow_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 3)
	_xp_glow_panel.add_child(gv)
	_speed_lbl = Label.new()
	_speed_lbl.visible = false
	gv.add_child(_speed_lbl)
	_xp_label = Label.new()
	_xp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xp_label.add_theme_font_size_override("font_size", 10)
	_xp_label.add_theme_color_override("font_color", UiTheme.COLOR_PLAY_GREEN_LIGHT)
	_xp_label.text = "FUEL"
	gv.add_child(_xp_label)
	_nitro_bar = ProgressBar.new()
	_nitro_bar.visible = false
	_nitro_bar.max_value = 100.0
	gv.add_child(_nitro_bar)
	_fuel_bar = ProgressBar.new()
	_fuel_bar.max_value = 100.0
	_fuel_bar.custom_minimum_size = Vector2(148, 7)
	UiTheme.style_progress_bar(_fuel_bar, UiTheme.COLOR_PLAY_GREEN_LIGHT, 7.0)
	gv.add_child(_fuel_bar)

	# Clean transparent crisp white motorsport chevrons (Asphalt / GRID Legends style!)
	_touch_layer = Control.new()
	_touch_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_layer.visible = bool(SaveManager.data["settings"]["touch_controls"])
	root.add_child(_touch_layer)

	_left_btn = UiTheme.make_icon_button("left", Vector2(102, 102), Color.WHITE, "", Color(0.02, 0.04, 0.09, 0.24), true)
	var left_sb: StyleBoxFlat = UiTheme.make_sleek_box(Color(1.0, 1.0, 1.0, 0.08), Color(1.0, 1.0, 1.0, 0.36), 51, 2, 4, 4, 8, 0.20)
	_left_btn.add_theme_stylebox_override("normal", left_sb)
	_left_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		if _phase == "running":
			_change_lane(-1)
		else:
			_touch_left = true
	)
	_left_btn.button_up.connect(func(): _touch_left = false)
	_left_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "left", _left_btn))
	_touch_layer.add_child(_left_btn)

	_right_btn = UiTheme.make_icon_button("right", Vector2(102, 102), Color.WHITE, "", Color(0.02, 0.04, 0.09, 0.24), true)
	var right_sb: StyleBoxFlat = UiTheme.make_sleek_box(Color(1.0, 1.0, 1.0, 0.08), Color(1.0, 1.0, 1.0, 0.36), 51, 2, 4, 4, 8, 0.20)
	_right_btn.add_theme_stylebox_override("normal", right_sb)
	_right_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		if _phase == "running":
			_change_lane(1)
		else:
			_touch_right = true
	)
	_right_btn.button_up.connect(func(): _touch_right = false)
	_right_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "right", _right_btn))
	_touch_layer.add_child(_right_btn)

	_jump_btn = UiTheme.make_icon_button("up", Vector2(104, 104), UiTheme.COLOR_CYAN, "JUMP", Color(0.08, 0.24, 0.38, 0.82), true)
	_jump_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		_jump_buffer = 0.14
		AudioManager.play_jump()
	)
	_jump_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "jump", _jump_btn))
	_touch_layer.add_child(_jump_btn)

	_slide_btn = UiTheme.make_icon_button("down", Vector2(98, 98), UiTheme.COLOR_GOLD, "SLIDE", Color(0.24, 0.18, 0.06, 0.82), true)
	_slide_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		_slide_timer = 0.68
		AudioManager.play_slide()
	)
	_slide_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "slide", _slide_btn))
	_touch_layer.add_child(_slide_btn)

	_drift_btn = UiTheme.make_icon_button("drift", Vector2(102, 102), UiTheme.COLOR_CYAN, "DRIFT", Color(0.08, 0.24, 0.38, 0.82), true)
	_drift_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		_touch_drift = true
	)
	_drift_btn.button_up.connect(func(): _touch_drift = false)
	_drift_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "drift", _drift_btn))
	_touch_layer.add_child(_drift_btn)

	_nitro_btn = UiTheme.make_icon_button("nitro", Vector2(112, 112), UiTheme.COLOR_ORANGE, "NITRO", Color(0.32, 0.12, 0.04, 0.88), true)
	_nitro_btn.button_down.connect(func():
		if _editing_controls or _paused or _finished:
			return
		_touch_nitro = true
	)
	_nitro_btn.button_up.connect(func(): _touch_nitro = false)
	_nitro_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "nitro", _nitro_btn))
	_touch_layer.add_child(_nitro_btn)

	# Prominent Radial-XP CAR / DRIVE Button right inside the bottom-right thumb cluster!
	_hybrid_btn = UiTheme.make_icon_button("car" if _phase == "running" else "runner", Vector2(102, 102), UiTheme.COLOR_CYAN, "CAR 60%", Color(0.05, 0.10, 0.22, 0.84), true)
	_hybrid_btn.ring_progress = clampf(_vehicle_charge / 100.0, 0.0, 1.0)
	_hybrid_btn.ring_color = UiTheme.COLOR_CYAN
	_hybrid_btn.pressed.connect(func():
		if _editing_controls:
			return
		_toggle_hybrid()
	)
	_hybrid_btn.gui_input.connect(func(ev: InputEvent): _on_ctrl_drag_input(ev, "hybrid", _hybrid_btn))
	_touch_layer.add_child(_hybrid_btn)

	get_viewport().size_changed.connect(_apply_control_layout)
	_apply_control_layout()

	# Pause Modal (now includes live SETTINGS button!)
	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.custom_minimum_size = Vector2(360, 310)
	_pause_panel.position = Vector2(-180, -155)
	UiTheme.style_modal_panel(_pause_panel)
	root.add_child(_pause_panel)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 10)
	_pause_panel.add_child(pv)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 28)
	pt.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	pv.add_child(pt)
	var res_btn := Button.new()
	res_btn.text = "RESUME"
	UiTheme.style_play_button(res_btn, 20)
	res_btn.pressed.connect(_toggle_pause)
	pv.add_child(res_btn)
	var set_btn := Button.new()
	set_btn.text = "SETTINGS & CONTROLS"
	UiTheme.style_gold_cta(set_btn, 14, 15)
	set_btn.pressed.connect(_open_in_game_settings)
	pv.add_child(set_btn)
	var restart_btn := Button.new()
	restart_btn.text = "RESTART"
	UiTheme.style_glass_button(restart_btn, UiTheme.COLOR_CYAN, 14, 15)
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	pv.add_child(restart_btn)
	var menu_btn := Button.new()
	menu_btn.text = "HOME"
	UiTheme.style_glass_button(menu_btn, UiTheme.COLOR_GOLD, 14, 15)
	menu_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		AudioManager.set_bgm_mode("menu")
		PerfManager.load_scene_async("res://scenes/main_menu.tscn")
	)
	pv.add_child(menu_btn)

	# In-Game Settings Modal (BGM/SFX live preview + Button size/lift/opacity/swap + EDIT LAYOUT!)
	_settings_panel = SettingsPanel.new()
	_settings_panel.visible = false
	_settings_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_settings_panel.position = Vector2(-230, -220)
	_settings_panel.setup(true)
	_settings_panel.closed.connect(_close_in_game_settings)
	_settings_panel.controls_changed.connect(func():
		_apply_control_layout()
		var m: bool = bool(SaveManager.data["settings"]["muted"])
		if m:
			AudioManager.set_bgm_mode("off")
		elif _settings_panel.visible or not _paused:
			AudioManager.set_bgm_mode("rush")
		if _sound_btn:
			_sound_btn.icon_kind = "sound_off" if m else "sound_on"
			_sound_btn.queue_redraw()
	)
	_settings_panel.edit_controls_requested.connect(_enter_edit_controls)
	root.add_child(_settings_panel)

	# Live Drag-to-Move Controls Editor Toolbar
	_edit_bar = PanelContainer.new()
	_edit_bar.visible = false
	_edit_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_edit_bar.position = Vector2(-290, 16)
	_edit_bar.custom_minimum_size = Vector2(580, 62)
	UiTheme.style_modal_panel(_edit_bar)
	root.add_child(_edit_bar)
	var eh := HBoxContainer.new()
	eh.alignment = BoxContainer.ALIGNMENT_CENTER
	eh.add_theme_constant_override("separation", 8)
	_edit_bar.add_child(eh)
	var hint_lbl := Label.new()
	hint_lbl.text = "DRAG BUTTONS"
	hint_lbl.add_theme_font_size_override("font_size", 14)
	hint_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	eh.add_child(hint_lbl)
	_edit_phase_btn = Button.new()
	_edit_phase_btn.text = "RUN"
	_edit_phase_btn.custom_minimum_size = Vector2(72, 38)
	UiTheme.style_glass_button(_edit_phase_btn, UiTheme.COLOR_CYAN, 10, 13, 10, 6)
	_edit_phase_btn.pressed.connect(func():
		_edit_preview_phase = "driving" if _edit_preview_phase == "running" else "running"
		_edit_phase_btn.text = "RUN" if _edit_preview_phase == "running" else "CAR"
		_sync_actor_visibility()
	)
	eh.add_child(_edit_phase_btn)
	var minus_btn := Button.new()
	minus_btn.text = "SIZE -"
	minus_btn.custom_minimum_size = Vector2(76, 38)
	UiTheme.style_glass_button(minus_btn, UiTheme.COLOR_PURPLE, 10, 12, 8, 6)
	minus_btn.pressed.connect(func():
		var cur_s: float = float(SaveManager.data["settings"].get("control_scale", 1.18))
		SaveManager.data["settings"]["control_scale"] = clampf(cur_s - 0.10, 0.85, 1.65)
		_apply_control_layout()
	)
	eh.add_child(minus_btn)
	var plus_btn := Button.new()
	plus_btn.text = "SIZE +"
	plus_btn.custom_minimum_size = Vector2(76, 38)
	UiTheme.style_glass_button(plus_btn, UiTheme.COLOR_PURPLE, 10, 12, 8, 6)
	plus_btn.pressed.connect(func():
		var cur_s: float = float(SaveManager.data["settings"].get("control_scale", 1.18))
		SaveManager.data["settings"]["control_scale"] = clampf(cur_s + 0.10, 0.85, 1.65)
		_apply_control_layout()
	)
	eh.add_child(plus_btn)
	var rst_btn := Button.new()
	rst_btn.text = "RESET"
	rst_btn.custom_minimum_size = Vector2(76, 38)
	UiTheme.style_glass_button(rst_btn, UiTheme.COLOR_ORANGE, 10, 12, 8, 6)
	rst_btn.pressed.connect(func():
		SaveManager.data["settings"]["btn_offsets"] = {}
		SaveManager.data["settings"]["control_scale"] = 1.34
		SaveManager.data["settings"]["control_lift"] = 34.0
		SaveManager.data["settings"]["control_opacity"] = 0.94
		SaveManager.data["settings"]["swap_controls"] = false
		_apply_control_layout()
	)
	eh.add_child(rst_btn)
	var save_btn := Button.new()
	save_btn.text = "SAVE"
	save_btn.custom_minimum_size = Vector2(82, 38)
	UiTheme.style_play_button(save_btn, 14)
	save_btn.pressed.connect(_exit_edit_controls)
	eh.add_child(save_btn)

	# Results Modal
	_result_panel = PanelContainer.new()
	_result_panel.visible = false
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result_panel.custom_minimum_size = Vector2(390, 270)
	_result_panel.position = Vector2(-195, -135)
	UiTheme.style_modal_panel(_result_panel)
	root.add_child(_result_panel)
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 12)
	_result_panel.add_child(rv)
	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 28)
	_result_title.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	rv.add_child(_result_title)
	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_stats.add_theme_font_size_override("font_size", 16)
	_result_stats.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	rv.add_child(_result_stats)
	var again_btn := Button.new()
	again_btn.text = "PLAY AGAIN"
	UiTheme.style_play_button(again_btn, 20)
	again_btn.pressed.connect(func(): get_tree().reload_current_scene())
	rv.add_child(again_btn)
	var back_btn := Button.new()
	back_btn.text = "HOME"
	UiTheme.style_glass_button(back_btn, UiTheme.COLOR_CYAN, 14, 16)
	back_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		AudioManager.set_bgm_mode("menu")
		PerfManager.load_scene_async("res://scenes/main_menu.tscn")
	)
	rv.add_child(back_btn)

	_sync_actor_visibility()


func _get_default_ctrl_pos(key: String, sz: Vector2, vp: Vector2, lift: float, swap: bool) -> Vector2:
	var pad_x: float = 22.0
	var pad_y: float = 16.0 + lift
	var gap: float = 14.0
	var left_group: bool = (key == "left" or key == "right")
	var on_right: bool = (not left_group) if not swap else left_group
	if key == "left":
		var bx: float = (vp.x - pad_x - sz.x * 2.0 - gap) if on_right else pad_x
		return Vector2(bx, vp.y - pad_y - sz.y)
	elif key == "right":
		var bx: float = (vp.x - pad_x - sz.x) if on_right else (pad_x + sz.x + gap)
		return Vector2(bx, vp.y - pad_y - sz.y)
	elif key == "slide":
		var bx: float = (vp.x - pad_x - sz.x * 2.0 - gap) if on_right else pad_x
		return Vector2(bx, vp.y - pad_y - sz.y)
	elif key == "jump":
		var bx: float = (vp.x - pad_x - sz.x) if on_right else (pad_x + sz.x + gap)
		return Vector2(bx, vp.y - pad_y - sz.y * 1.44)
	elif key == "drift":
		var bx: float = (vp.x - pad_x - sz.x * 2.0 - gap - 8.0) if on_right else pad_x
		return Vector2(bx, vp.y - pad_y - sz.y)
	elif key == "hybrid":
		# Handy right above SLIDE/DRIFT on the player's action thumb arc!
		var bx: float = (vp.x - pad_x - sz.x * 2.35 - gap) if on_right else (pad_x + sz.x * 1.35 + gap)
		return Vector2(bx, vp.y - pad_y - sz.y * 2.15)
	else: # nitro
		var bx: float = (vp.x - pad_x - sz.x) if on_right else (pad_x + sz.x + gap + 8.0)
		return Vector2(bx, vp.y - pad_y - sz.y)


func _apply_control_layout() -> void:
	if not _touch_layer or not _left_btn:
		return
	var s: Dictionary = SaveManager.data["settings"]
	_touch_layer.visible = _editing_controls or bool(s.get("touch_controls", true))
	var sc: float = clampf(float(s.get("control_scale", 1.34)), 0.85, 1.65)
	var op: float = clampf(float(s.get("control_opacity", 0.94)), 0.40, 1.0)
	var lift: float = clampf(float(s.get("control_lift", 34.0)), 0.0, 96.0)
	var swap: bool = bool(s.get("swap_controls", false))
	var offsets: Dictionary = s.get("btn_offsets", {})
	var vp: Vector2 = get_viewport().get_visible_rect().size
	if vp.x < 100.0 or vp.y < 100.0:
		vp = Vector2(1280.0, 720.0)

	var entries: Array[Dictionary] = [
		{"key": "left", "btn": _left_btn, "base": Vector2(96.0, 96.0)},
		{"key": "right", "btn": _right_btn, "base": Vector2(96.0, 96.0)},
		{"key": "jump", "btn": _jump_btn, "base": Vector2(102.0, 102.0)},
		{"key": "slide", "btn": _slide_btn, "base": Vector2(96.0, 96.0)},
		{"key": "drift", "btn": _drift_btn, "base": Vector2(100.0, 100.0)},
		{"key": "nitro", "btn": _nitro_btn, "base": Vector2(108.0, 108.0)},
		{"key": "hybrid", "btn": _hybrid_btn, "base": Vector2(96.0, 96.0)},
	]
	for entry in entries:
		var k: String = str(entry["key"])
		var btn: GameIconButton = entry["btn"] as GameIconButton
		var base_sz: Vector2 = entry["base"] as Vector2
		var sz: Vector2 = base_sz * minf(sc, 1.48 if vp.y < 800.0 else sc)
		var def_pos: Vector2 = _get_default_ctrl_pos(k, sz, vp, lift, swap)
		var off_arr: Array = offsets.get(k, [0.0, 0.0])
		var ox: float = float(off_arr[0]) if off_arr.size() >= 2 else 0.0
		var oy: float = float(off_arr[1]) if off_arr.size() >= 2 else 0.0
		var final_pos := Vector2(
			clampf(def_pos.x + ox, 8.0, maxf(8.0, vp.x - sz.x - 8.0)),
			clampf(def_pos.y + oy, 8.0, maxf(8.0, vp.y - sz.y - 8.0))
		)
		btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
		btn.custom_minimum_size = sz
		btn.size = sz
		btn.pivot_offset = sz * 0.5
		btn.position = final_pos
		btn.modulate.a = 1.0 if _editing_controls else op
		btn.queue_redraw()


func _on_ctrl_drag_input(event: InputEvent, key: String, btn: Control) -> void:
	if not _editing_controls:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_drag_key = key
			_drag_btn = btn
			_drag_grab_offset = event.position
		elif _drag_key == key:
			_commit_drag_offset(key, btn)
			_drag_key = ""
			_drag_btn = null
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_drag_key = key
			_drag_btn = btn
			_drag_grab_offset = event.position
		elif _drag_key == key:
			_commit_drag_offset(key, btn)
			_drag_key = ""
			_drag_btn = null
	elif (event is InputEventScreenDrag or event is InputEventMouseMotion) and _drag_key == key and _drag_btn == btn:
		var vp: Vector2 = get_viewport().get_visible_rect().size
		var new_pos: Vector2 = btn.position + (event.position - _drag_grab_offset)
		btn.position = Vector2(
			clampf(new_pos.x, 8.0, maxf(8.0, vp.x - btn.size.x - 8.0)),
			clampf(new_pos.y, 8.0, maxf(8.0, vp.y - btn.size.y - 8.0))
		)


func _commit_drag_offset(key: String, btn: Control) -> void:
	var s: Dictionary = SaveManager.data["settings"]
	var lift: float = clampf(float(s.get("control_lift", 24.0)), 0.0, 96.0)
	var swap: bool = bool(s.get("swap_controls", false))
	var vp: Vector2 = get_viewport().get_visible_rect().size
	var def_pos: Vector2 = _get_default_ctrl_pos(key, btn.size, vp, lift, swap)
	var delta_p: Vector2 = btn.position - def_pos
	var offs: Dictionary = s.get("btn_offsets", {})
	offs[key] = [delta_p.x, delta_p.y]
	SaveManager.data["settings"]["btn_offsets"] = offs
	SaveManager.persist()


func _open_in_game_settings() -> void:
	_pause_panel.visible = false
	if _settings_panel:
		_settings_panel.refresh_values()
		_settings_panel.visible = true
	if not bool(SaveManager.data["settings"]["muted"]):
		AudioManager.set_bgm_mode("rush")


func _close_in_game_settings() -> void:
	if _settings_panel:
		_settings_panel.visible = false
	_pause_panel.visible = true
	AudioManager.set_bgm_mode("off")


func _enter_edit_controls() -> void:
	_editing_controls = true
	_edit_preview_phase = _phase
	if _edit_phase_btn:
		_edit_phase_btn.text = "RUN" if _edit_preview_phase == "running" else "CAR"
	if _settings_panel:
		_settings_panel.visible = false
	_pause_panel.visible = false
	if _edit_bar:
		_edit_bar.visible = true
	_apply_control_layout()
	_sync_actor_visibility()


func _exit_edit_controls() -> void:
	_editing_controls = false
	_drag_key = ""
	_drag_btn = null
	if _edit_bar:
		_edit_bar.visible = false
	SaveManager.persist()
	_apply_control_layout()
	_sync_actor_visibility()
	_pause_panel.visible = true


func _change_lane(delta_lane: int) -> void:
	var nxt: int = clampi(_lane + delta_lane, 0, 2)
	if nxt != _lane:
		_prev_lane = _lane
		_lane = nxt


func _toggle_mute() -> void:
	var muted: bool = not bool(SaveManager.data["settings"]["muted"])
	SaveManager.data["settings"]["muted"] = muted
	SaveManager.persist()
	if muted:
		AudioManager.set_bgm_mode("off")
	elif not _paused and not _finished:
		AudioManager.set_bgm_mode("rush")
	if _sound_btn:
		_sound_btn.icon_kind = "sound_off" if muted else "sound_on"
		_sound_btn.queue_redraw()


func _spawn_burst(pos: Vector3, col: Color, count: int, speed: float) -> void:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = 2.4
	for i in range(count):
		if _particle_pool.is_empty():
			break
		var pt: MeshInstance3D = _particle_pool.pop_back()
		pt.material_override = mat
		pt.position = pos
		pt.scale = Vector3.ONE * (0.65 + randf() * 0.75)
		pt.visible = true
		var vel := Vector3((randf() - 0.5) * 2.0 * speed, (0.35 + randf() * 1.15) * speed, (randf() - 0.5) * 1.6 * speed)
		_active_particles.append({"node": pt, "vel": vel, "life": 0.45 + randf() * 0.25})


func _trigger_flash(col: Color, alpha: float) -> void:
	_flash_color = col
	_flash_alpha = alpha


func _update_particles(dt: float) -> void:
	for i in range(_active_particles.size() - 1, -1, -1):
		var p: Dictionary = _active_particles[i]
		var life: float = float(p["life"]) - dt
		var pt: MeshInstance3D = p["node"] as MeshInstance3D
		if life <= 0.0:
			pt.visible = false
			_particle_pool.append(pt)
			_active_particles.remove_at(i)
		else:
			var vel: Vector3 = p["vel"] as Vector3
			vel.y -= 18.0 * dt
			pt.position += vel * dt
			pt.rotation += Vector3(6.0, 5.0, 4.0) * dt
			pt.scale = Vector3.ONE * clampf(life * 1.8, 0.08, 1.2)
			p["vel"] = vel
			p["life"] = life


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.keycode == KEY_P:
			_toggle_pause()
			return
		if _paused or _editing_controls:
			return
		match event.keycode:
			KEY_C:
				_camera_mode = (_camera_mode + 1) % 4
			KEY_V, KEY_E:
				_toggle_hybrid()
			KEY_LEFT, KEY_A:
				if _phase == "running":
					_change_lane(-1)
			KEY_RIGHT, KEY_D:
				if _phase == "running":
					_change_lane(1)
			KEY_UP, KEY_W, KEY_SPACE:
				if _phase == "running":
					_jump_buffer = 0.14
					AudioManager.play_jump()
			KEY_DOWN, KEY_S:
				if _phase == "running":
					_slide_timer = 0.68
					AudioManager.play_slide()
	elif event is InputEventScreenTouch and _phase == "running" and not _paused and not _editing_controls:
		if event.pressed:
			_touch_start = event.position
		else:
			var delta_v: Vector2 = event.position - _touch_start
			if delta_v.length() > 42.0:
				if absf(delta_v.x) > absf(delta_v.y):
					_change_lane(1 if delta_v.x > 0 else -1)
				elif delta_v.y < 0:
					_jump_buffer = 0.14
					AudioManager.play_jump()
				else:
					_slide_timer = 0.68
					AudioManager.play_slide()


func _toggle_pause() -> void:
	if _finished:
		return
	if _editing_controls:
		_exit_edit_controls()
		return
	if _settings_panel and _settings_panel.visible:
		_close_in_game_settings()
		return
	_paused = not _paused
	_pause_panel.visible = _paused
	if _paused:
		AudioManager.set_driving_audio(false, 0.0, false)
		AudioManager.set_bgm_mode("off")
	else:
		AudioManager.set_bgm_mode("rush")


func _toggle_hybrid() -> void:
	if _finished or _paused:
		return
	if _phase == "running" and (_mode == "free_roam" or _vehicle_charge >= 100.0):
		_enter_driving()
	elif _phase == "driving" and (_mode == "endless_rush" or _mode == "free_roam"):
		_exit_driving()


func _enter_driving() -> void:
	_phase = "driving"
	_vehicle_charge = 0.0
	_car_ready_announced = false
	_last_hybrid_ready = false
	_last_xp_hud_state = ""
	_fuel = 100.0
	_nitro = maxf(_nitro, 75.0)
	_speed_ms = maxf(34.0, _speed_ms * 1.45)
	_vehicles_entered += 1
	_invuln_timer = 1.0
	_sync_actor_visibility()
	AudioManager.play_powerup()
	_show_pop("BILLIONAIRE DRIVE!", UiTheme.COLOR_GOLD)
	_show_dialogue(GameData.pick_dialogue("enter_car"))


func _exit_driving() -> void:
	_phase = "running"
	_player_y = 1.6
	_player_vy = 6.0
	_is_grounded = false
	_invuln_timer = 1.1
	_sync_actor_visibility()
	AudioManager.play_jump()
	_show_dialogue(GameData.pick_dialogue("exit_car"))


func _show_dialogue(txt: String) -> void:
	_dialogue_lbl.text = "\"%s\"" % txt
	_dialogue_panel.visible = true
	_dialogue_timer = 2.6


func _show_pop(txt: String, col: Color) -> void:
	if not _pop_lbl:
		return
	_pop_lbl.text = txt
	_pop_lbl.add_theme_color_override("font_color", col)
	_pop_lbl.visible = true
	_pop_lbl.modulate.a = 1.0
	_pop_lbl.pivot_offset = _pop_lbl.size * 0.5
	_pop_lbl.scale = Vector2(0.75, 0.75)
	var tw: Tween = _pop_lbl.create_tween()
	tw.tween_property(_pop_lbl, "scale", Vector2(1.12, 1.12), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(_pop_lbl, "scale", Vector2(1.0, 1.0), 0.12)
	_pop_timer = 1.35


func _get_zone_index() -> int:
	if _distance < 180.0:
		return 0
	elif _distance < 450.0:
		return 1
	elif _distance < 850.0:
		return 2
	elif _distance < 1400.0:
		return 3
	return 4


func _get_zone_name(z_idx: int) -> String:
	var names: Array[String] = ["WARM-UP", "CRUISING", "RUSH HOUR", "HYPERWAY", "LEGENDARY"]
	return names[clampi(z_idx, 0, names.size() - 1)]


func _process(delta: float) -> void:
	if _paused or _finished:
		return
	var dt: float = minf(delta, 0.05)
	_elapsed += dt

	if _dialogue_timer > 0.0:
		_dialogue_timer -= dt
		if _dialogue_timer <= 0.0:
			_dialogue_panel.visible = false
	if _pop_timer > 0.0:
		_pop_timer -= dt
		if _pop_timer <= 0.35 and _pop_lbl:
			_pop_lbl.modulate.a = clampf(_pop_timer / 0.35, 0.0, 1.0)
		if _pop_timer <= 0.0 and _pop_lbl:
			_pop_lbl.visible = false
	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		return

	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_boost_timer = maxf(0.0, _boost_timer - dt)
	_stumble_timer = maxf(0.0, _stumble_timer - dt)
	_camera_trauma = maxf(0.0, _camera_trauma - 1.9 * dt)
	_update_particles(dt)
	if _flash_alpha > 0.001:
		_flash_alpha = maxf(0.0, _flash_alpha - dt * 2.4)
		if _flash_rect:
			_flash_rect.color = Color(_flash_color.r, _flash_color.g, _flash_color.b, _flash_alpha)
	if _combo_timer > 0.0:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo = 0

	# Blink active actor briefly during post-hit invulnerability for clear feedback
	var blink_on: bool = (_invuln_timer <= 0.0) or (int(_elapsed * 18.0) % 2 == 0)
	if _phase == "running":
		_runner_node.visible = blink_on
	else:
		_vehicle_node.visible = blink_on

	# Car XP & Glowing Ready Button update!
	if _hybrid_btn:
		if _phase == "running":
			var is_ready: bool = (_mode == "free_roam" or _vehicle_charge >= 100.0)
			_hybrid_btn.ring_progress = 1.0 if is_ready else clampf(_vehicle_charge / 100.0, 0.0, 1.0)
			_hybrid_btn.ring_color = UiTheme.COLOR_GOLD if is_ready else UiTheme.COLOR_CYAN
			if is_ready != _last_hybrid_ready:
				_last_hybrid_ready = is_ready
				UiTheme.style_car_ready_button(_hybrid_btn, is_ready)
			if is_ready:
				_hybrid_btn.pulse_amount = fmod(_elapsed * 2.0, 1.0)
				_hybrid_btn.pivot_offset = _hybrid_btn.size * 0.5
				var ps: float = 1.0 + sin(_elapsed * 7.0) * 0.06
				_hybrid_btn.scale = Vector2(ps, ps)
				if not _car_ready_announced and _mode != "free_roam":
					_car_ready_announced = true
					AudioManager.play_powerup()
					_trigger_flash(UiTheme.COLOR_GOLD, 0.24)
					_show_pop("CAR READY! TAP DRIVE", UiTheme.COLOR_GOLD)
			else:
				_hybrid_btn.pulse_amount = 0.0
				_hybrid_btn.scale = Vector2.ONE
				var pct_i: int = int(_vehicle_charge)
				if pct_i != _last_charge_pct:
					_last_charge_pct = pct_i
					_hybrid_btn.sub_label = "CAR %d%%" % pct_i
			_hybrid_btn.queue_redraw()
		else:
			_hybrid_btn.pulse_amount = 0.0
			_hybrid_btn.scale = Vector2.ONE

	for key in _active_powerups.keys():
		_active_powerups[key] = float(_active_powerups[key]) - dt
		if float(_active_powerups[key]) <= 0.0:
			_active_powerups.erase(key)

	var has_magnet: bool = _active_powerups.has("magnet")
	var has_shield: bool = _active_powerups.has("shield")
	var has_super_nitro: bool = _active_powerups.has("super_nitro") or _boost_timer > 0.0
	var has_bodyguards: bool = _active_powerups.has("bodyguard")
	var has_jetpack: bool = _active_powerups.has("jetpack")
	var has_aura: bool = _active_powerups.has("golden_aura")

	if _phase == "running":
		_step_runner(dt, has_jetpack, has_super_nitro)
		AudioManager.set_driving_audio(false, 0.0, false)
	else:
		_step_driving(dt, has_super_nitro)

	var dist_step: float = _speed_ms * dt
	_distance += dist_step
	var mult: int = (2 if has_aura else 1) * (1 + mini(4, int(floor(float(_combo) / 8.0))))
	_score += dist_step * 2.4 * float(mult)

	# Strategic Zone Progression + Milestones + New Best Celebration!
	var new_z: int = _get_zone_index()
	if new_z > _zone_idx:
		_zone_idx = new_z
		AudioManager.play_powerup()
		_trigger_flash(UiTheme.COLOR_CYAN, 0.18)
		_show_pop("ZONE %d · %s!" % [_zone_idx + 1, _get_zone_name(_zone_idx)], UiTheme.COLOR_CYAN)

	if int(_distance) >= _next_milestone:
		_show_pop("%dm MILESTONE! +200" % _next_milestone, UiTheme.COLOR_GOLD_LIGHT)
		_score += 200.0
		_coins_run += 10
		AudioManager.play_powerup()
		_next_milestone += 250

	var prev_best: int = int(SaveManager.data["best_score"])
	if prev_best > 0 and not _announced_best and int(_score) > prev_best:
		_announced_best = true
		_show_pop("NEW BEST SCORE!", UiTheme.COLOR_GOLD)
		_trigger_flash(UiTheme.COLOR_GOLD, 0.22)
		AudioManager.play_victory()

	if _mode == "endless_rush":
		var next_biome: String = GameData.get_biome_for_distance(_distance)
		if next_biome != _biome:
			_biome = next_biome
			_world.apply_biome_and_weather(_biome, _weather)

	_world.update_stream(_distance)
	if _mode == "street_race":
		_world.set_finish_arch_remaining(GameData.STREET_RACE_DISTANCE - _distance)
	else:
		_world.set_finish_arch_remaining(-1.0)

	if _mode == "traffic_challenge" or _mode == "drift_challenge":
		_challenge_timer = maxf(0.0, _challenge_timer - dt)

	for i in range(_bodyguards.size()):
		_bodyguards[i].visible = has_bodyguards
		if has_bodyguards:
			var bx: float = clampf(_player_x + (-3.4 if i == 0 else 3.4), -GameData.ROAD_HALF_WIDTH + 1.2, GameData.ROAD_HALF_WIDTH - 1.2)
			_bodyguards[i].position = Vector3(bx, 0.0, -4.6)

	_spawn_cursor += dist_step
	var interval: float = maxf(24.0, 38.0 - float(_zone_idx) * 2.8)
	if _mode == "traffic_challenge":
		interval = 26.0
	if _spawn_cursor >= interval:
		_spawn_cursor = 0.0
		_spawn_challenge_row(-148.0)

	_update_rivals(dt)
	_update_pickups(dt, has_magnet, has_aura)
	_update_obstacles(dt, has_bodyguards, has_shield, has_super_nitro, has_jetpack)
	_update_camera(dt, has_jetpack)
	_update_hud()
	_check_completion()


func _play_runner_anim(target: String, speed_scale: float = 1.0) -> void:
	if not _runner_anim:
		return
	var exact: String = ActorFactory.find_anim_name(_runner_anim, target)
	if exact == "":
		return
	_runner_anim.speed_scale = speed_scale
	if _runner_cur_anim != exact:
		_runner_cur_anim = exact
		_runner_anim.play(exact)


func _step_runner(dt: float, jetpack: bool, super_nitro: bool) -> void:
	# Slow, welcoming warm-up speed ramping smoothly through 5 toughness zones!
	var zone_speeds: Array[float] = [16.5, 21.0, 26.5, 32.0, 38.5]
	var base_spd: float = zone_speeds[_zone_idx]
	var target_spd: float = base_spd * (1.42 if (super_nitro or jetpack) else 1.0)
	_speed_ms = lerpf(_speed_ms, target_spd, 1.0 - exp(-2.8 * dt))
	_runner_action_timer = maxf(0.0, _runner_action_timer - dt)

	if jetpack:
		_player_y = lerpf(_player_y, 5.2, 1.0 - exp(-7.5 * dt))
		_player_vy = 0.0
		_is_grounded = false
		_slide_timer = 0.0
	else:
		_coyote_timer = 0.1 if _is_grounded else maxf(0.0, _coyote_timer - dt)
		_jump_buffer = maxf(0.0, _jump_buffer - dt)
		_slide_timer = maxf(0.0, _slide_timer - dt)
		if _jump_buffer > 0.0 and _coyote_timer > 0.0:
			_player_vy = 14.2
			_is_grounded = false
			_jump_buffer = 0.0
			_coyote_timer = 0.0
			_slide_timer = 0.0
			_runner_action_timer = 0.0
			if _runner_is_custom:
				_runner_cur_anim = ""
				_play_runner_anim("jump", 1.05)
		_player_vy -= 36.0 * dt
		_player_y += _player_vy * dt
		if _player_y <= 0.0:
			_player_y = 0.0
			_player_vy = 0.0
			_is_grounded = true

	var target_x: float = GameData.LANE_POSITIONS[_lane]
	var prev_x: float = _player_x
	_player_x = lerpf(_player_x, target_x, 1.0 - exp(-16.0 * dt))
	var lean_z: float = clampf(-(target_x - prev_x) * 0.09, -0.28, 0.28)
	# Note: v2 sheru_bhai.glb jump clip already moves the body upward, so avoid double vertical lift unless jetpack is active!
	var visual_y: float = _player_y if (jetpack or not _runner_is_custom) else (_player_y * 0.18)
	_runner_node.position = Vector3(_player_x, visual_y, 0.0)
	if _runner_is_custom:
		_runner_node.rotation = Vector3(0.0, 0.0, lean_z)
		_runner_node.scale.y = 1.0
		if _runner_action_timer > 0.0:
			pass
		elif not _is_grounded and not jetpack:
			_play_runner_anim("jump", 1.05)
		elif _slide_timer > 0.0:
			_play_runner_anim("slide", 1.15)
		else:
			_play_runner_anim("run", clampf(_speed_ms / 22.0, 0.9, 1.65))
	else:
		_runner_node.rotation = Vector3(-0.35 if _slide_timer > 0.0 else 0.08, 0.0, lean_z)
		_runner_node.scale.y = 0.54 if _slide_timer > 0.0 else 1.0
		_run_cycle += dt * (_speed_ms * 0.56)
		var swing: float = sin(_run_cycle) * 0.74
		if not _is_grounded:
			_runner_arm_l.rotation.x = -0.95
			_runner_arm_r.rotation.x = -0.95
			_runner_leg_l.rotation.x = 0.55
			_runner_leg_r.rotation.x = -0.45
		elif _slide_timer > 0.0:
			_runner_arm_l.rotation.x = -1.1
			_runner_arm_r.rotation.x = 0.4
			_runner_leg_l.rotation.x = -0.9
			_runner_leg_r.rotation.x = -0.9
		else:
			_runner_node.position.y = _player_y + absf(sin(_run_cycle)) * 0.14
			_runner_arm_l.rotation.x = swing
			_runner_arm_r.rotation.x = -swing
			_runner_leg_l.rotation.x = -swing
			_runner_leg_r.rotation.x = swing
		_runner_tail.rotation.y = sin(_run_cycle * 0.85) * 0.45


func _step_driving(dt: float, super_nitro: bool) -> void:
	var vid: String = str(SaveManager.data["selected_vehicle"])
	var spec: Dictionary = GameData.get_vehicle_spec(vid)
	var upg: Dictionary = SaveManager.data["vehicle_upgrades"].get(vid, {"engine": 1, "nitro": 1, "handling": 1})
	var top_ms: float = (float(spec["top_speed_kmh"]) + float(int(upg["engine"]) - 1) * 14.0) / 3.6
	var sens: float = float(SaveManager.data["settings"]["steering_sensitivity"])

	var steer: float = 0.0
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_A) or _touch_left:
		steer -= 1.0
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_D) or _touch_right:
		steer += 1.0
	var brake: bool = Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_S)
	var handbrake: bool = Input.is_key_pressed(KEY_SPACE) or _touch_drift
	var nitro_key: bool = Input.is_key_pressed(KEY_SHIFT) or _touch_nitro

	var surf_grip: float = 0.78 if _weather == "monsoon" else (0.82 if str(GameData.BIOMES[_biome]["surface"]) == "sand" else 1.0)
	_is_nitro_active = super_nitro or (nitro_key and _nitro > 2.0)

	if _is_nitro_active and not super_nitro:
		_nitro = maxf(0.0, _nitro - 24.0 * dt)
	else:
		_nitro = minf(100.0, _nitro + (16.0 if _is_drifting else 4.8) * dt)

	var accel: float = (17.0 + float(spec["acceleration"]) * 0.2) * (1.75 if _is_nitro_active else 1.0)
	if brake:
		_speed_ms -= 28.0 * dt
	else:
		_speed_ms += accel * 0.8 * dt
	_speed_ms = clampf(_speed_ms, 22.0, top_ms * (1.30 if _is_nitro_active else 1.0))

	_is_drifting = absf(steer) > 0.25 and handbrake
	var target_vx: float = steer * (10.8 + float(spec["handling"]) * 0.08) * sens * surf_grip * (1.22 if _is_drifting else 1.0)
	_player_vx = lerpf(_player_vx, target_vx, 1.0 - exp(-(4.5 if _is_drifting else 11.0) * dt))
	_player_x = clampf(_player_x + _player_vx * dt, -GameData.ROAD_HALF_WIDTH + 1.15, GameData.ROAD_HALF_WIDTH - 1.15)

	if _is_drifting:
		_current_drift += _speed_ms * 2.5 * dt
	elif _current_drift > 25.0:
		_drift_score += _current_drift
		_score += _current_drift
		_current_drift = 0.0

	_vehicle_yaw = lerpf(_vehicle_yaw, -steer * (0.32 if _is_drifting else 0.13), 1.0 - exp(-9.0 * dt))
	_vehicle_roll = lerpf(_vehicle_roll, steer * (0.11 if _is_drifting else 0.055), 1.0 - exp(-10.0 * dt))
	_vehicle_node.position = Vector3(_player_x, 0.0, 0.0)
	_vehicle_node.rotation = Vector3(0.0, _vehicle_yaw, _vehicle_roll)

	if _vehicle_is_custom:
		if _vehicle_anim:
			_vehicle_anim.speed_scale = clampf(_speed_ms / 28.0, 0.6, 2.6)
	else:
		for w in _vehicle_wheels:
			w.rotation.x -= _speed_ms * dt * 2.6
	# Animate electric blue-violet nitro flames on BOTH custom GLB and fallback supercars!
	for fl in _vehicle_flames:
		fl.visible = _is_nitro_active
		if _is_nitro_active:
			fl.scale.y = 0.85 + randf() * 0.55
			fl.scale.x = 0.90 + randf() * 0.25
			fl.scale.z = fl.scale.x

	if _speed_fx:
		var spd_fx_i: float = 0.95 if _is_nitro_active else clampf((_speed_ms - 30.0) / 36.0, 0.0, 0.55)
		var rain_fx_i: float = 1.0 if _weather == "monsoon" else 0.0
		_speed_fx.tick(dt, spd_fx_i, rain_fx_i)

	var rpm: float = clampf(_speed_ms / maxf(1.0, top_ms), 0.2, 1.0)
	AudioManager.set_driving_audio(true, rpm, _is_nitro_active)

	if _mode == "endless_rush":
		_fuel = maxf(0.0, _fuel - (5.0 if _is_nitro_active else 3.0) * dt)
		if _fuel <= 0.0:
			_exit_driving()


func _spawn_coin_arc(lane: int, start_z: float, count: int, base_y: float, arc_height: float) -> void:
	var x: float = GameData.LANE_POSITIONS[lane]
	for i in range(count):
		var m: MeshInstance3D
		if not _coin_pool.is_empty():
			m = _coin_pool.pop_back()
			m.visible = true
		else:
			m = MeshInstance3D.new()
			m.mesh = _mesh_coin
			m.material_override = _mat_coin
			m.rotation_degrees.x = 90.0
			add_child(m)
		var t: float = float(i) / maxf(1.0, float(count - 1))
		var y: float = base_y + sin(t * PI) * arc_height
		var z: float = start_z - float(i) * 3.4
		m.position = Vector3(x, y, z)
		_pickups.append({"kind": "coin", "node": m, "x": x, "y": y, "z": z})


func _release_obstacle(kind: String, n: Node3D) -> void:
	n.visible = false
	if kind == "bus":
		_bus_pool.append(n)
	elif kind == "barrier":
		_barrier_pool.append(n)
	elif kind == "gate":
		_gate_pool.append(n)
	elif kind == "boost":
		_boost_pool.append(n)
	else:
		_car_pool.append(n)


func _spawn_challenge_row(z_pos: float) -> void:
	# Strategic difficulty curve: Zone 1 blocks only 1 lane; later zones block 2 lanes + faster buses!
	var block_count: int = 1 if _zone_idx == 0 else (1 if (_zone_idx == 1 and randf() < 0.45) else 2)
	var lanes: Array[int] = [0, 1, 2]
	lanes.shuffle()
	var open_lanes: Array[int] = []
	for li in range(3 - block_count):
		open_lanes.append(lanes[li])

	for lane in range(3):
		var x: float = GameData.LANE_POSITIONS[lane]
		if open_lanes.has(lane):
			var roll: float = randf()
			if roll < 0.22:
				var bp: Node3D = _boost_pool.pop_back() if not _boost_pool.is_empty() else ActorFactory.build_boost_pad()
				if not bp.get_parent():
					add_child(bp)
				bp.visible = true
				bp.position = Vector3(x, 0.0, z_pos)
				_obstacles.append({"kind": "boost", "node": bp, "x": x, "z": z_pos, "speed": 0.0, "near": true})
			elif roll < 0.62:
				_spawn_coin_arc(lane, z_pos + 4.0, 5, 0.95, 0.0)
			else:
				_spawn_powerup(lane, z_pos)
			continue

		var type_roll: float = randf()
		if _phase == "running" and type_roll < 0.28 and not _barrier_pool.is_empty():
			var bar: Node3D = _barrier_pool.pop_back()
			bar.visible = true
			bar.position = Vector3(x, 0.0, z_pos)
			_obstacles.append({"kind": "barrier", "node": bar, "x": x, "z": z_pos, "speed": 0.0, "near": false})
			_spawn_coin_arc(lane, z_pos + 6.0, 5, 0.95, 2.2)
		elif _phase == "running" and type_roll < 0.50 and not _gate_pool.is_empty():
			var gate: Node3D = _gate_pool.pop_back()
			gate.visible = true
			gate.position = Vector3(x, 0.0, z_pos)
			_obstacles.append({"kind": "gate", "node": gate, "x": x, "z": z_pos, "speed": 0.0, "near": false})
		elif type_roll < (0.66 + float(_zone_idx) * 0.03) and not _bus_pool.is_empty():
			var bus: Node3D = _bus_pool.pop_back()
			bus.visible = true
			bus.position = Vector3(x, 0.0, z_pos)
			_obstacles.append({"kind": "bus", "node": bus, "x": x, "z": z_pos, "speed": 9.0 + float(_zone_idx) * 1.4 + randf() * 3.0, "near": false})
		elif not _car_pool.is_empty():
			var car: Node3D = _car_pool.pop_back()
			car.visible = true
			car.position = Vector3(x, 0.0, z_pos)
			_obstacles.append({"kind": "car", "node": car, "x": x, "z": z_pos, "speed": 12.0 + float(_zone_idx) * 1.8 + randf() * 5.0, "near": false})


func _spawn_powerup(lane: int, z_pos: float) -> void:
	var keys: Array = GameData.POWER_UPS.keys()
	var pid: String = str(keys[randi() % keys.size()])
	if not _powerup_pools.has(pid):
		_powerup_pools[pid] = []
	var pool: Array = _powerup_pools[pid] as Array
	var grp: Node3D
	if not pool.is_empty():
		grp = pool.pop_back() as Node3D
		grp.visible = true
	else:
		grp = ActorFactory.build_powerup_mesh(pid)
		add_child(grp)
	var x: float = GameData.LANE_POSITIONS[lane]
	grp.position = Vector3(x, 1.35, z_pos)
	_pickups.append({"kind": pid, "node": grp, "x": x, "y": 1.35, "z": z_pos})


func _release_powerup(pid: String, n: Node3D) -> void:
	n.visible = false
	if not _powerup_pools.has(pid):
		_powerup_pools[pid] = []
	(_powerup_pools[pid] as Array).append(n)


func _spawn_rivals() -> void:
	var defs: Array[Dictionary] = [
		{"color": "#dc2626", "lane": 0, "speed": 52.0, "policy": "blocker"},
		{"color": "#16a34a", "lane": 2, "speed": 56.0, "policy": "apex"},
		{"color": "#2563eb", "lane": 1, "speed": 59.0, "policy": "sprinter"},
	]
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var col: Color = Color(str(d["color"]))
		var built: Dictionary = ActorFactory.build_stylized_car(col, col, true, _mat_glass, _mat_tire, _mat_rim, _mat_tail, _mat_head, _mat_trim, _mesh_wheel, _mesh_rim)
		var car: Node3D = built["root"] as Node3D
		var rx: float = GameData.LANE_POSITIONS[int(d["lane"])]
		var dist: float = 18.0 + float(i) * 14.0
		car.position = Vector3(rx, 0.0, -dist)
		add_child(car)
		_rivals.append({"node": car, "x": rx, "dist": dist, "speed": float(d["speed"]), "policy": str(d["policy"])})


func _update_rivals(dt: float) -> void:
	for r in _rivals:
		var spd: float = float(r["speed"])
		var gap: float = _distance - float(r["dist"])
		if gap > 30.0:
			spd += 6.0
		elif gap < -40.0:
			spd -= 5.0
		r["dist"] = float(r["dist"]) + spd * dt
		if str(r["policy"]) == "apex":
			r["x"] = lerpf(float(r["x"]), sin(_elapsed * 0.9) * 3.6, dt * 3.0)
		var rel_z: float = -(float(r["dist"]) - _distance)
		(r["node"] as Node3D).position = Vector3(float(r["x"]), 0.0, rel_z)


func _update_pickups(dt: float, magnet: bool, aura: bool) -> void:
	for i in range(_pickups.size() - 1, -1, -1):
		var p: Dictionary = _pickups[i]
		var prev_z: float = float(p["z"])
		var new_z: float = prev_z + _speed_ms * dt
		p["z"] = new_z
		var n: Node3D = p["node"] as Node3D
		var is_coin: bool = (str(p["kind"]) == "coin")
		n.rotation.y += dt * (3.6 if is_coin else 2.4)
		var bob: float = 0.0 if is_coin else sin(_elapsed * 4.5 + float(i)) * 0.22
		if is_coin and magnet and new_z > -26.0 and new_z < 4.0:
			p["x"] = lerpf(float(p["x"]), _player_x, 1.0 - exp(-14.0 * dt))
			p["y"] = lerpf(float(p["y"]), _player_y + 1.0, 1.0 - exp(-10.0 * dt))
		n.position = Vector3(float(p["x"]), float(p["y"]) + bob, new_z)

		var x_hit: bool = absf(float(p["x"]) - _player_x) < 1.65
		var y_hit: bool = absf(float(p["y"]) - (_player_y + 0.9)) < 2.1 or not is_coin
		var z_hit: bool = (new_z >= -2.5 and prev_z <= 2.5)
		if x_hit and y_hit and z_hit:
			if is_coin:
				var val: int = 2 if aura else 1
				_coins_run += val
				_combo += 1
				_combo_timer = 2.8
				var mult: int = 1 + mini(4, int(floor(float(_combo) / 8.0)))
				_score += float(val * 25 * mult)
				if _combo == 8 or _combo == 16 or _combo == 24 or _combo == 32:
					_show_pop("x%d COMBO STREAK!" % mult, UiTheme.COLOR_GOLD_LIGHT)
				if _phase == "running":
					_vehicle_charge = minf(100.0, _vehicle_charge + 7.5)
				AudioManager.play_coin(_combo)
				_spawn_burst(Vector3(float(p["x"]), float(p["y"]), new_z), Color("#ffd43b"), 4, 5.2)
				n.visible = false
				_coin_pool.append(n as MeshInstance3D)
			else:
				var pid: String = str(p["kind"])
				var meta: Dictionary = GameData.POWER_UPS[pid]
				_active_powerups[pid] = float(meta["duration"])
				AudioManager.play_powerup()
				_spawn_burst(Vector3(float(p["x"]), float(p["y"]), new_z), meta["color"] as Color, 12, 8.2)
				_trigger_flash(meta["color"] as Color, 0.22)
				if pid == "jetpack":
					# Spawn rewarding high-altitude sky coin trails so flying feels epic!
					_spawn_coin_arc(0, -32.0, 6, 5.2, 0.0)
					_spawn_coin_arc(1, -56.0, 6, 5.2, 0.0)
					_spawn_coin_arc(2, -80.0, 6, 5.2, 0.0)
					_show_pop("JETPACK · FLYING HIGH!", UiTheme.COLOR_GOLD)
				elif pid == "magnet":
					_show_pop("MAGNET · COIN PULL!", Color("#f87171"))
				elif pid == "shield":
					_show_pop("SHIELD · PROTECTED!", UiTheme.COLOR_CYAN)
				elif pid == "golden_aura":
					_show_pop("2X GOLDEN AURA!", UiTheme.COLOR_GOLD_LIGHT)
				elif pid == "super_nitro":
					_show_pop("SUPER NITRO RUSH!", UiTheme.COLOR_ORANGE)
				else:
					_show_pop("%s ACTIVATED!" % str(meta["label"]), meta["color"] as Color)
				_release_powerup(pid, n)
			_pickups.remove_at(i)
		elif new_z > 14.0:
			if is_coin:
				n.visible = false
				_coin_pool.append(n as MeshInstance3D)
			else:
				_release_powerup(str(p["kind"]), n)
			_pickups.remove_at(i)


func _update_obstacles(dt: float, bodyguards: bool, shield: bool, super_nitro: bool, jetpack: bool) -> void:
	for i in range(_obstacles.size() - 1, -1, -1):
		var o: Dictionary = _obstacles[i]
		var kind: String = str(o["kind"])
		var n: Node3D = o["node"] as Node3D
		var prev_z: float = float(o["z"])
		var spd_rel: float = _speed_ms if (kind == "barrier" or kind == "gate" or kind == "boost") else maxf(6.0, _speed_ms - float(o["speed"]))
		var new_z: float = prev_z + spd_rel * dt
		o["z"] = new_z
		n.position = Vector3(float(o["x"]), 0.0, new_z)

		if kind == "boost":
			if absf(float(o["x"]) - _player_x) < 1.85 and new_z >= -2.8 and prev_z <= 2.8 and _player_y < 1.8:
				_boost_timer = 2.4
				_nitro = minf(100.0, _nitro + 30.0)
				_score += 200.0
				_combo += 2
				_combo_timer = 2.8
				AudioManager.play_boost()
				_show_pop("TURBO BOOST! +200", UiTheme.COLOR_CYAN)
				_spawn_burst(Vector3(_player_x, _player_y + 0.6, 0.0), Color("#38bdf8"), 10, 9.0)
				_trigger_flash(Color("#38bdf8"), 0.22)
				if OS.has_feature("mobile"):
					Input.vibrate_handheld(35)
				_release_obstacle(kind, n)
				_obstacles.remove_at(i)
			elif new_z > 16.0:
				_release_obstacle(kind, n)
				_obstacles.remove_at(i)
			continue

		if bodyguards and new_z > -11.0 and new_z < 2.2:
			_spawn_burst(Vector3(float(o["x"]), 1.0, new_z), Color("#f5c242"), 8, 8.0)
			_release_obstacle(kind, n)
			_obstacles.remove_at(i)
			_score += 180.0
			continue

		if not bool(o["near"]) and new_z > 2.6 and absf(float(o["x"]) - _player_x) < 3.5 and not jetpack:
			o["near"] = true
			_near_misses += 1
			_score += 150.0
			_combo += 1
			_combo_timer = 2.8
			_nitro = minf(100.0, _nitro + 12.0)
			if _phase == "running":
				_vehicle_charge = minf(100.0, _vehicle_charge + 6.0)
			_show_pop("CLOSE CALL! +150", UiTheme.COLOR_PLAY_GREEN_LIGHT)

		# Swept Z-interval + accurate full-width hitboxes (eliminates tunneling/ghosting through cars!)
		var z_hit: float = 4.55 if kind == "bus" else (2.65 if kind == "car" else 1.05)
		var x_half: float = 1.82 if kind == "bus" else (1.68 if kind == "car" else 1.58)
		var z_overlap: bool = (new_z >= -z_hit and prev_z <= z_hit)
		var hit_lane: bool = absf(float(o["x"]) - _player_x) < x_half and z_overlap
		var cleared: bool = false
		if jetpack and _player_y > 3.2:
			cleared = true
		elif kind == "barrier" and _player_y > 0.90:
			cleared = true
		elif kind == "gate" and _slide_timer > 0.0:
			cleared = true

		if hit_lane and not cleared:
			if super_nitro:
				_score += 180.0
				_spawn_burst(Vector3(float(o["x"]), 1.0, new_z), Color("#38bdf8"), 10, 10.0)
				_release_obstacle(kind, n)
				_obstacles.remove_at(i)
			elif shield:
				_active_powerups.erase("shield")
				_invuln_timer = 1.0
				_camera_trauma = 0.55
				AudioManager.play_powerup()
				_show_pop("SHIELD SAVED YOU!", UiTheme.COLOR_CYAN)
				_spawn_burst(Vector3(_player_x, _player_y + 1.0, 0.0), Color("#38bdf8"), 12, 9.5)
				_trigger_flash(Color("#38bdf8"), 0.30)
				if OS.has_feature("mobile"):
					Input.vibrate_handheld(55)
				_release_obstacle(kind, n)
				_obstacles.remove_at(i)
			elif _invuln_timer <= 0.0:
				_hitstop_timer = 0.06
				_camera_trauma = 0.92
				_invuln_timer = 0.85
				_combo = 0
				_stumble_timer = 0.0
				AudioManager.play_crash()
				_spawn_burst(Vector3(_player_x, _player_y + 1.1, 0.0), Color("#ff4d4d"), 14, 11.0)
				_trigger_flash(Color("#ef4444"), 0.56)
				if OS.has_feature("mobile"):
					Input.vibrate_handheld(95)
				_show_dialogue(GameData.pick_dialogue("crash"))
				if _mode == "endless_rush" and _phase == "driving":
					_exit_driving()
				elif _mode == "endless_rush" or _mode == "traffic_challenge":
					_health -= 1
					_show_pop("CRASH! HP %d/3" % maxi(0, _health), UiTheme.COLOR_RED)
				else:
					_speed_ms = maxf(16.0, _speed_ms * 0.55)
				_release_obstacle(kind, n)
				_obstacles.remove_at(i)
			else:
				# Never smoothly ghost through an obstacle even during brief invuln — deflect out of lane!
				var push_dir: float = -1.0 if float(o["x"]) > _player_x else 1.0
				_player_x = clampf(_player_x + push_dir * 2.2, -GameData.ROAD_HALF_WIDTH + 1.2, GameData.ROAD_HALF_WIDTH - 1.2)
				_spawn_burst(Vector3(float(o["x"]), 0.9, new_z), UiTheme.COLOR_ORANGE, 6, 7.0)
		elif new_z > 20.0:
			_release_obstacle(kind, n)
			_obstacles.remove_at(i)


func _update_camera(dt: float, jetpack: bool) -> void:
	# Smooth altitude tracking so Sheru Bhai stays dead-center in view even when flying high on Jetpack!
	var y_follow: float = _player_y * (0.94 if jetpack else 0.45)
	var z_pull: float = 8.4 if jetpack else 6.9
	var target_pos := Vector3(_player_x * 0.68, 3.25 + y_follow, z_pull)
	var look_pos := Vector3(_player_x * 0.45, 1.42 + _player_y * (0.92 if jetpack else 0.42), -18.0 if jetpack else -16.0)
	if _phase == "driving" and _camera_mode == 1:
		target_pos = Vector3(_player_x, 1.5, -0.5)
		look_pos = Vector3(_player_x, 1.2, -26.0)
	elif _phase == "driving" and _camera_mode == 2:
		target_pos = Vector3(_player_x, 1.35, 0.25)
		look_pos = Vector3(_player_x, 1.2, -24.0)
	elif _phase == "driving" and _camera_mode == 3:
		target_pos = Vector3(_player_x * 0.5 + sin(_elapsed * 0.7) * 2.2, 2.7, 8.2)
	var shake: float = _camera_trauma * _camera_trauma
	if shake > 0.002:
		target_pos.x += (randf() - 0.5) * shake
		target_pos.y += (randf() - 0.5) * shake
	_camera.position = _camera.position.lerp(target_pos, 1.0 - exp(-9.5 * dt))
	var target_fov: float = 64.0 + clampf((_speed_ms - 18.0) * 0.42, 0.0, 12.0)
	if _is_nitro_active or _boost_timer > 0.0 or jetpack:
		target_fov = maxf(target_fov, 76.0)
	_camera.fov = lerpf(_camera.fov, target_fov, 1.0 - exp(-6.5 * dt))
	_camera.look_at(look_pos, Vector3.UP)


func _get_race_position() -> int:
	var pos: int = 1
	for r in _rivals:
		if float(r["dist"]) > _distance:
			pos += 1
	return pos


func _update_hud() -> void:
	_score_lbl.text = "%d" % int(_score)
	_coins_lbl.text = "COINS %d" % _coins_run
	_health_lbl.text = "HP %d/3" % maxi(0, _health)
	_info_lbl.text = "%s  ·  %dm" % [str(GameData.BIOMES[_biome]["name"]), int(_distance)]
	if _zone_lbl:
		_zone_lbl.text = "ZONE %d · %s" % [_zone_idx + 1, _get_zone_name(_zone_idx)]
	if _combo_panel and _combo_lbl:
		if _combo >= 3:
			var mult: int = 1 + mini(4, int(floor(float(_combo) / 8.0)))
			_combo_panel.visible = true
			_combo_lbl.text = "STREAK %d  ·  x%d" % [_combo, mult]
		else:
			_combo_panel.visible = false

	if _phase == "driving":
		_xp_glow_panel.visible = (_mode == "endless_rush")
		_fuel_bar.value = _fuel
		_fuel_bar.visible = (_mode == "endless_rush")
		if _speed_dial:
			_speed_dial.is_driving = true
			_speed_dial.speed_kmh = _speed_ms * 3.6
			_speed_dial.nitro_pct = _nitro
			_speed_dial.nitro_active = _is_nitro_active
			_speed_dial.queue_redraw()
	else:
		var rdy: bool = (_mode == "free_roam" or _vehicle_charge >= 100.0)
		_xp_glow_panel.visible = false
		_fuel_bar.visible = false
		if _speed_dial:
			_speed_dial.is_driving = false
			_speed_dial.xp_pct = _vehicle_charge
			_speed_dial.car_ready = rdy
			_speed_dial.queue_redraw()
		if _speed_fx:
			var rain_run: float = 0.85 if _weather == "monsoon" else 0.0
			_speed_fx.tick(0.016, 0.35 if _active_powerups.has("jetpack") else 0.0, rain_run)

	var pu_parts: Array[String] = []
	for k in _active_powerups.keys():
		pu_parts.append("%s %.1fs" % [str(GameData.POWER_UPS[k]["label"]), float(_active_powerups[k])])
	_powerup_lbl.text = "  ·  ".join(pu_parts)


func _get_next_car_hint() -> String:
	var coins_total: int = int(SaveManager.data["coins"])
	for v in GameData.VEHICLES:
		var vid: String = str(v["id"])
		if not SaveManager.data["unlocked_vehicles"].has(vid):
			var price: int = int(v["price"])
			if coins_total >= price:
				return "READY TO UNLOCK: %s!" % str(v["name"])
			return "NEXT CAR: %s (%d more coins)" % [str(v["name"]), price - coins_total]
	return "ALL SUPER CARS UNLOCKED!"


func _check_completion() -> void:
	if _mode == "free_roam":
		return
	var won: bool = false
	var done: bool = false
	var reason: String = ""
	if _mode == "street_race" and _distance >= GameData.STREET_RACE_DISTANCE:
		done = true
		won = (_get_race_position() == 1)
		reason = "1st Place Victory!" if won else "Finished #%d" % _get_race_position()
	elif _mode == "traffic_challenge":
		if _near_misses >= GameData.TRAFFIC_CHALLENGE_TARGET:
			done = true
			won = true
			reason = "Cleared %d Near-Misses!" % _near_misses
		elif _challenge_timer <= 0.0 or _health <= 0:
			done = true
			reason = "Challenge Ended (%d/%d)" % [_near_misses, GameData.TRAFFIC_CHALLENGE_TARGET]
	elif _mode == "drift_challenge" and _challenge_timer <= 0.0:
		done = true
		var total_d: int = int(_drift_score + _current_drift)
		won = total_d >= GameData.DRIFT_CHALLENGE_TARGET
		reason = "Drift Score: %d" % total_d
	elif _mode == "endless_rush" and _health <= 0:
		done = true
		reason = "Traffic collision ended the rush!"

	if done:
		_finished = true
		AudioManager.set_driving_audio(false, 0.0, false)
		var final_drift: int = int(_drift_score + _current_drift)
		var final_score: int = int(_score) + final_drift
		var bonus: int = 250 if won else int(_distance / 65.0) * 8
		SaveManager.record_run(final_score, _coins_run + bonus, int(_distance), final_drift, _near_misses, _vehicles_entered, _mode == "street_race" and won)
		if won:
			AudioManager.play_victory()
			_play_runner_anim("victory", 1.0)
		_result_title.text = "ROYAL VICTORY" if won else ("NEW BEST RUN!" if _announced_best else "RUN COMPLETE")
		_result_stats.text = "%s\nScore: %d  |  Zone %d  |  %dm\nCoins Earned: +%d  |  Close Calls: %d\n%s" % [reason, final_score, _zone_idx + 1, int(_distance), _coins_run + bonus, _near_misses, _get_next_car_hint()]
		_result_panel.visible = true
