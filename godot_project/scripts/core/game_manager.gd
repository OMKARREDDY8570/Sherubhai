extends Node3D

# Master 60 FPS Hybrid Endless Runner + Luxury Third-Person Driving Controller
# Automatically loads custom rigged `.glb` models from res://assets/models/ if present!

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment

var _runner_node: Node3D
var _vehicle_node: Node3D
var _obstacles: Array[Dictionary] = []
var _pickups: Array[Dictionary] = []
var _rivals: Array[Dictionary] = []
var _bodyguards: Array[Node3D] = []

# Runtime state
var _mode: String = "endless_rush"
var _phase: String = "running" # "running" or "driving"
var _biome: String = "mumbai_marine"
var _weather: String = "sunset"
var _camera_mode: int = 0 # 0=chase, 1=hood, 2=cockpit, 3=cinematic

var _lane: int = 1
var _player_x: float = 0.0
var _player_y: float = 0.0
var _player_vy: float = 0.0
var _player_vx: float = 0.0
var _is_grounded: bool = true
var _slide_timer: float = 0.0
var _coyote_timer: float = 0.1
var _jump_buffer: float = 0.0

var _speed_ms: float = 20.0
var _vehicle_yaw: float = 0.0
var _vehicle_roll: float = 0.0
var _nitro: float = 70.0
var _fuel: float = 100.0
var _vehicle_charge: float = 55.0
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

var _invuln_timer: float = 1.2
var _hitstop_timer: float = 0.0
var _camera_trauma: float = 0.0
var _spawn_cursor: float = 0.0
var _elapsed: float = 0.0
var _paused: bool = false
var _finished: bool = false

# Input flags
var _touch_start: Vector2 = Vector2.ZERO
var _touch_left: bool = false
var _touch_right: bool = false
var _touch_drift: bool = false
var _touch_nitro: bool = false

# HUD Controls
var _score_lbl: Label
var _coins_lbl: Label
var _info_lbl: Label
var _speed_lbl: Label
var _nitro_bar: ProgressBar
var _fuel_bar: ProgressBar
var _dialogue_lbl: Label
var _dialogue_timer: float = 0.0
var _powerup_lbl: Label
var _hybrid_btn: Button
var _pause_panel: PanelContainer
var _result_panel: PanelContainer
var _result_title: Label
var _result_stats: Label
var _touch_overlay: Control


func _ready() -> void:
	_mode = GameData.selected_mode
	_biome = GameData.selected_biome
	_weather = GameData.selected_weather
	_phase = "running" if _mode == "endless_rush" else "driving"
	if _phase == "driving":
		_speed_ms = 36.0
		_vehicles_entered = 1

	_setup_environment()
	_setup_actors()
	_setup_hud()
	_world.apply_biome_and_weather(_biome, _weather)

	_spawn_coin_line(1, -18.0, 6, 0.9)
	_spawn_obstacle_row(-64.0)
	_spawn_obstacle_row(-100.0)
	_spawn_obstacle_row(-136.0)
	if _mode == "street_race":
		_spawn_rivals()

	_show_dialogue(GameData.pick_dialogue("start"))


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.fog_enabled = true
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#9fb0d4")
	env.ambient_light_energy = 0.55
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-42.0, -32.0, 0.0)
	_sun_light.shadow_enabled = (str(SaveManager.data["settings"]["graphics"]) == "high")
	add_child(_sun_light)

	_camera = Camera3D.new()
	_camera.fov = 60.0
	_camera.position = Vector3(0.0, 3.6, 7.6)
	add_child(_camera)

	_world = WorldStreamer.new()
	add_child(_world)
	_world.setup(_sun_light, _world_env)


func _try_load_glb(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed := load(res_path) as PackedScene
		if packed:
			return packed.instantiate() as Node3D
	return null


func _setup_actors() -> void:
	# 1. Sheru Bhai (auto-loads res://assets/models/sheru_bhai.glb if dropped in!)
	var custom_lion := _try_load_glb("res://assets/models/sheru_bhai.glb")
	if custom_lion:
		_runner_node = custom_lion
	else:
		_runner_node = _build_fallback_lion()
	add_child(_runner_node)

	# 2. Player Luxury Vehicle (auto-loads res://assets/models/<vehicle_id>.glb if dropped in!)
	var vid: String = str(SaveManager.data["selected_vehicle"])
	var custom_car := _try_load_glb("res://assets/models/%s.glb" % vid)
	if custom_car:
		_vehicle_node = custom_car
	else:
		var paint_hex: String = str(SaveManager.data["vehicle_paints"].get(vid, "#e5b23a"))
		_vehicle_node = _build_fallback_car(Color(paint_hex))
	add_child(_vehicle_node)

	# 3. Bodyguard Squad Escort SUVs
	for i in range(2):
		var bg := _build_fallback_car(Color("#111318"))
		bg.visible = false
		add_child(bg)
		_bodyguards.append(bg)

	_sync_actor_visibility()


func _build_fallback_lion() -> Node3D:
	var grp := Node3D.new()
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color("#f4efe6")
	fur.roughness = 0.85
	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color("#faf7f0")
	suit.roughness = 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#f2be3f")
	gold.metallic = 0.92
	gold.roughness = 0.2
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#121318")
	dark.roughness = 0.15

	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.66, 0.88, 0.38)
	torso.mesh = tm
	torso.material_override = suit
	torso.position.y = 1.15
	grp.add_child(torso)

	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.28
	head.mesh = hm
	head.material_override = fur
	head.position.y = 1.85
	grp.add_child(head)

	var shades := MeshInstance3D.new()
	var sm := BoxMesh.new()
	sm.size = Vector3(0.42, 0.12, 0.1)
	shades.mesh = sm
	shades.material_override = dark
	shades.position = Vector3(0.0, 1.88, -0.24)
	grp.add_child(shades)

	var chain := MeshInstance3D.new()
	var cm := TorusMesh.new()
	cm.inner_radius = 0.14
	cm.outer_radius = 0.19
	chain.mesh = cm
	chain.material_override = gold
	chain.position = Vector3(0.0, 1.48, -0.2)
	chain.rotation_degrees.x = 75.0
	grp.add_child(chain)

	for lx in [-0.18, 0.18]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.2, 0.72, 0.22)
		leg.mesh = lm
		leg.material_override = suit
		leg.position = Vector3(lx, 0.36, 0.0)
		grp.add_child(leg)
	return grp


func _build_fallback_car(paint_color: Color) -> Node3D:
	var grp := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = paint_color
	paint.metallic = 0.75
	paint.roughness = 0.2
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0

	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color("#131d2b")
	glass.roughness = 0.1
	glass.metallic = 0.6

	var tire := StandardMaterial3D.new()
	tire.albedo_color = Color("#16171c")
	tire.roughness = 0.85

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.05, 0.62, 4.55)
	body.mesh = bm
	body.material_override = paint
	body.position.y = 0.62
	grp.add_child(body)

	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.68, 0.48, 2.0)
	cab.mesh = cm
	cab.material_override = glass
	cab.position = Vector3(0.0, 1.15, 0.15)
	grp.add_child(cab)

	for wx in [-1.04, 1.04]:
		for wz in [-1.42, 1.42]:
			var w := MeshInstance3D.new()
			var wm := CylinderMesh.new()
			wm.top_radius = 0.4
			wm.bottom_radius = 0.4
			wm.height = 0.3
			w.mesh = wm
			w.material_override = tire
			w.rotation_degrees.z = 90.0
			w.position = Vector3(wx, 0.4, wz)
			grp.add_child(w)
	return grp


func _sync_actor_visibility() -> void:
	_runner_node.visible = (_phase == "running")
	_vehicle_node.visible = (_phase == "driving")
	if _hybrid_btn:
		_hybrid_btn.text = "DRIVE [V]" if _phase == "running" else "RUN [E]"


func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	# Top-Left Stats
	var tl := VBoxContainer.new()
	tl.position = Vector2(24, 18)
	root.add_child(tl)

	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 32)
	_score_lbl.add_theme_color_override("font_color", Color("#faf5eb"))
	tl.add_child(_score_lbl)

	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 20)
	_coins_lbl.add_theme_color_override("font_color", Color("#f7c957"))
	tl.add_child(_coins_lbl)

	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 14)
	_info_lbl.add_theme_color_override("font_color", Color("#e5d9c3"))
	tl.add_child(_info_lbl)

	# Top-Right Buttons
	var tr := HBoxContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-260, 18)
	tr.add_theme_constant_override("separation", 8)
	root.add_child(tr)

	var cam_btn := Button.new()
	cam_btn.text = "CAM"
	cam_btn.pressed.connect(func(): _camera_mode = (_camera_mode + 1) % 4)
	tr.add_child(cam_btn)

	_hybrid_btn = Button.new()
	_hybrid_btn.text = "DRIVE [V]" if _phase == "running" else "RUN [E]"
	_hybrid_btn.pressed.connect(_toggle_hybrid)
	tr.add_child(_hybrid_btn)

	var pause_btn := Button.new()
	pause_btn.text = "PAUSE"
	pause_btn.pressed.connect(_toggle_pause)
	tr.add_child(pause_btn)

	# Bottom Center Speedometer / Valet Bar
	var bc := VBoxContainer.new()
	bc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bc.position = Vector2(-150, -110)
	bc.custom_minimum_size = Vector2(300, 90)
	bc.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(bc)

	_dialogue_lbl = Label.new()
	_dialogue_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dialogue_lbl.add_theme_color_override("font_color", Color("#f7c957"))
	bc.add_child(_dialogue_lbl)

	_powerup_lbl = Label.new()
	_powerup_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_powerup_lbl.add_theme_color_override("font_color", Color("#7dd3fc"))
	bc.add_child(_powerup_lbl)

	_speed_lbl = Label.new()
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_lbl.add_theme_font_size_override("font_size", 26)
	bc.add_child(_speed_lbl)

	_nitro_bar = ProgressBar.new()
	_nitro_bar.max_value = 100.0
	_nitro_bar.show_percentage = false
	_nitro_bar.custom_minimum_size = Vector2(280, 12)
	bc.add_child(_nitro_bar)

	_fuel_bar = ProgressBar.new()
	_fuel_bar.max_value = 100.0
	_fuel_bar.show_percentage = false
	_fuel_bar.custom_minimum_size = Vector2(280, 10)
	bc.add_child(_fuel_bar)

	# Mobile Touch Controls Overlay
	_touch_overlay = Control.new()
	_touch_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_overlay.visible = bool(SaveManager.data["settings"]["touch_controls"])
	root.add_child(_touch_overlay)

	var left_btn := Button.new()
	left_btn.text = "◀"
	left_btn.custom_minimum_size = Vector2(88, 72)
	left_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left_btn.position = Vector2(20, -96)
	left_btn.button_down.connect(func():
		if _phase == "running":
			_lane = clampi(_lane - 1, 0, 2)
		else:
			_touch_left = true
	)
	left_btn.button_up.connect(func(): _touch_left = false)
	_touch_overlay.add_child(left_btn)

	var right_btn := Button.new()
	right_btn.text = "▶"
	right_btn.custom_minimum_size = Vector2(88, 72)
	right_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	right_btn.position = Vector2(118, -96)
	right_btn.button_down.connect(func():
		if _phase == "running":
			_lane = clampi(_lane + 1, 0, 2)
		else:
			_touch_right = true
	)
	right_btn.button_up.connect(func(): _touch_right = false)
	_touch_overlay.add_child(right_btn)

	var drift_btn := Button.new()
	drift_btn.text = "JUMP / DRIFT"
	drift_btn.custom_minimum_size = Vector2(124, 72)
	drift_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	drift_btn.position = Vector2(-264, -96)
	drift_btn.button_down.connect(func():
		if _phase == "running":
			_jump_buffer = 0.14
			AudioManager.play_jump()
		else:
			_touch_drift = true
	)
	drift_btn.button_up.connect(func(): _touch_drift = false)
	_touch_overlay.add_child(drift_btn)

	var nitro_btn := Button.new()
	nitro_btn.text = "SLIDE / NITRO"
	nitro_btn.custom_minimum_size = Vector2(120, 72)
	nitro_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	nitro_btn.position = Vector2(-130, -96)
	nitro_btn.button_down.connect(func():
		if _phase == "running":
			_slide_timer = 0.65
			AudioManager.play_slide()
		else:
			_touch_nitro = true
	)
	nitro_btn.button_up.connect(func(): _touch_nitro = false)
	_touch_overlay.add_child(nitro_btn)

	# Pause Panel
	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.custom_minimum_size = Vector2(320, 220)
	root.add_child(_pause_panel)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(pv)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 28)
	pv.add_child(pt)
	var res_btn := Button.new()
	res_btn.text = "RESUME"
	res_btn.pressed.connect(_toggle_pause)
	pv.add_child(res_btn)
	var restart_btn := Button.new()
	restart_btn.text = "RESTART"
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	pv.add_child(restart_btn)
	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	menu_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	pv.add_child(menu_btn)

	# Results / Game Over Panel
	_result_panel = PanelContainer.new()
	_result_panel.visible = false
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result_panel.custom_minimum_size = Vector2(380, 250)
	root.add_child(_result_panel)
	var rv := VBoxContainer.new()
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 12)
	_result_panel.add_child(rv)
	_result_title = Label.new()
	_result_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_result_title.add_theme_font_size_override("font_size", 28)
	rv.add_child(_result_title)
	_result_stats = Label.new()
	_result_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rv.add_child(_result_stats)
	var again_btn := Button.new()
	again_btn.text = "PLAY AGAIN"
	again_btn.pressed.connect(func(): get_tree().reload_current_scene())
	rv.add_child(again_btn)
	var back_btn := Button.new()
	back_btn.text = "MAIN MENU"
	back_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	)
	rv.add_child(back_btn)


func _unhandled_input(event: InputEvent) -> void:
	if _finished:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE, KEY_P:
				_toggle_pause()
			KEY_C:
				_camera_mode = (_camera_mode + 1) % 4
			KEY_V, KEY_E:
				_toggle_hybrid()
			KEY_LEFT, KEY_A:
				if _phase == "running":
					_lane = clampi(_lane - 1, 0, 2)
			KEY_RIGHT, KEY_D:
				if _phase == "running":
					_lane = clampi(_lane + 1, 0, 2)
			KEY_UP, KEY_W, KEY_SPACE:
				if _phase == "running":
					_jump_buffer = 0.14
					AudioManager.play_jump()
			KEY_DOWN, KEY_S:
				if _phase == "running":
					_slide_timer = 0.65
					AudioManager.play_slide()
	elif event is InputEventScreenTouch and _phase == "running":
		if event.pressed:
			_touch_start = event.position
		else:
			var delta_v: Vector2 = event.position - _touch_start
			if delta_v.length() > 36.0:
				if absf(delta_v.x) > absf(delta_v.y):
					_lane = clampi(_lane + (1 if delta_v.x > 0 else -1), 0, 2)
				elif delta_v.y < 0:
					_jump_buffer = 0.14
					AudioManager.play_jump()
				else:
					_slide_timer = 0.65
					AudioManager.play_slide()


func _toggle_pause() -> void:
	if _finished:
		return
	_paused = not _paused
	_pause_panel.visible = _paused
	if _paused:
		AudioManager.set_driving_audio(false, 0.0, false)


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
	_fuel = 100.0
	_nitro = maxf(_nitro, 65.0)
	_speed_ms = maxf(38.0, _speed_ms * 1.6)
	_vehicles_entered += 1
	_invuln_timer = 1.3
	_sync_actor_visibility()
	AudioManager.play_powerup()
	_show_dialogue(GameData.pick_dialogue("enter_car"))


func _exit_driving() -> void:
	_phase = "running"
	_player_y = 1.6
	_player_vy = 6.0
	_is_grounded = false
	_invuln_timer = 1.5
	_sync_actor_visibility()
	AudioManager.play_jump()
	_show_dialogue(GameData.pick_dialogue("exit_car"))


func _show_dialogue(txt: String) -> void:
	_dialogue_lbl.text = "SHERU BHAI: \"%s\"" % txt
	_dialogue_timer = 3.0


func _process(delta: float) -> void:
	if _paused or _finished:
		return
	var dt := minf(delta, 0.05)
	_elapsed += dt

	if _dialogue_timer > 0.0:
		_dialogue_timer -= dt
		if _dialogue_timer <= 0.0:
			_dialogue_lbl.text = ""

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		return

	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_camera_trauma = maxf(0.0, _camera_trauma - 1.8 * dt)
	if _combo_timer > 0.0:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo = 0

	# Tick power-ups
	for key in _active_powerups.keys():
		_active_powerups[key] = float(_active_powerups[key]) - dt
		if float(_active_powerups[key]) <= 0.0:
			_active_powerups.erase(key)

	var has_magnet: bool = _active_powerups.has("magnet")
	var has_shield: bool = _active_powerups.has("shield")
	var has_super_nitro: bool = _active_powerups.has("super_nitro")
	var has_bodyguards: bool = _active_powerups.has("bodyguard")
	var has_jetpack: bool = _active_powerups.has("jetpack")
	var has_aura: bool = _active_powerups.has("golden_aura")

	# Simulation Step
	if _phase == "running":
		_step_runner(dt, has_jetpack, has_super_nitro)
		AudioManager.set_driving_audio(false, 0.0, false)
	else:
		_step_driving(dt, has_super_nitro)

	var dist_step: float = _speed_ms * dt
	_distance += dist_step
	var mult: int = (2 if has_aura else 1) * (1 + mini(4, int(floor(float(_combo) / 10.0))))
	_score += dist_step * 2.2 * float(mult)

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

	# Bodyguard SUV Escorts
	for i in range(_bodyguards.size()):
		_bodyguards[i].visible = has_bodyguards
		if has_bodyguards:
			var bx: float = clampf(_player_x + (-3.4 if i == 0 else 3.4), -GameData.ROAD_HALF_WIDTH + 1.2, GameData.ROAD_HALF_WIDTH - 1.2)
			_bodyguards[i].position = Vector3(bx, 0.0, -4.6)

	_spawn_cursor += dist_step
	var interval: float = 28.0 if _mode == "traffic_challenge" else 35.0
	if _spawn_cursor >= interval:
		_spawn_cursor = 0.0
		_spawn_obstacle_row(-145.0)

	_update_rivals(dt)
	_update_pickups(dt, has_magnet, has_aura)
	_update_obstacles(dt, has_bodyguards, has_shield, has_super_nitro)
	_update_camera(dt)
	_update_hud()
	_check_completion()


func _step_runner(dt: float, jetpack: bool, super_nitro: bool) -> void:
	var target_spd: float = minf(36.0, 20.5 + _distance * 0.0065) * (1.45 if (super_nitro or jetpack) else 1.0)
	_speed_ms = lerpf(_speed_ms, target_spd, 1.0 - exp(-3.0 * dt))

	if jetpack:
		_player_y = lerpf(_player_y, 5.2, 1.0 - exp(-8.0 * dt))
		_player_vy = 0.0
		_is_grounded = false
		_slide_timer = 0.0
	else:
		_coyote_timer = 0.1 if _is_grounded else maxf(0.0, _coyote_timer - dt)
		_jump_buffer = maxf(0.0, _jump_buffer - dt)
		_slide_timer = maxf(0.0, _slide_timer - dt)

		if _jump_buffer > 0.0 and _coyote_timer > 0.0:
			_player_vy = 13.8
			_is_grounded = false
			_jump_buffer = 0.0
			_coyote_timer = 0.0
			_slide_timer = 0.0

		_player_vy -= 36.0 * dt
		_player_y += _player_vy * dt
		if _player_y <= 0.0:
			_player_y = 0.0
			_player_vy = 0.0
			_is_grounded = true

	var target_x: float = GameData.LANE_POSITIONS[_lane]
	_player_x = lerpf(_player_x, target_x, 1.0 - exp(-16.0 * dt))
	_runner_node.position = Vector3(_player_x, _player_y, 0.0)
	_runner_node.scale.y = 0.52 if _slide_timer > 0.0 else 1.0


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

	var surf_grip: float = 0.72 if _weather == "monsoon" else (0.78 if str(GameData.BIOMES[_biome]["surface"]) == "sand" else 1.0)
	_is_nitro_active = super_nitro or (nitro_key and _nitro > 2.0)

	if _is_nitro_active and not super_nitro:
		_nitro = maxf(0.0, _nitro - 25.0 * dt)
	else:
		_nitro = minf(100.0, _nitro + (14.0 if _is_drifting else 4.5) * dt)

	var accel: float = (16.0 + float(spec["acceleration"]) * 0.2) * (1.7 if _is_nitro_active else 1.0)
	if brake:
		_speed_ms -= 28.0 * dt
	else:
		_speed_ms += accel * 0.8 * dt
	_speed_ms = clampf(_speed_ms, 20.0, top_ms * (1.28 if _is_nitro_active else 1.0))

	_is_drifting = absf(steer) > 0.25 and handbrake
	var target_vx: float = steer * (10.5 + float(spec["handling"]) * 0.08) * sens * surf_grip * (1.22 if _is_drifting else 1.0)
	_player_vx = lerpf(_player_vx, target_vx, 1.0 - exp(-(4.2 if _is_drifting else 10.5) * dt))
	_player_x = clampf(_player_x + _player_vx * dt, -GameData.ROAD_HALF_WIDTH + 1.15, GameData.ROAD_HALF_WIDTH - 1.15)

	if _is_drifting:
		_current_drift += _speed_ms * 2.5 * (1.35 if _weather == "monsoon" else 1.0) * dt
	elif _current_drift > 25.0:
		_drift_score += _current_drift
		_score += _current_drift
		_current_drift = 0.0

	_vehicle_yaw = lerpf(_vehicle_yaw, -steer * (0.32 if _is_drifting else 0.13), 1.0 - exp(-9.0 * dt))
	_vehicle_roll = lerpf(_vehicle_roll, steer * (0.11 if _is_drifting else 0.055), 1.0 - exp(-10.0 * dt))
	_vehicle_node.position = Vector3(_player_x, 0.0, 0.0)
	_vehicle_node.rotation = Vector3(0.0, _vehicle_yaw, _vehicle_roll)

	var rpm: float = clampf(_speed_ms / maxf(1.0, top_ms), 0.2, 1.0)
	AudioManager.set_driving_audio(true, rpm, _is_nitro_active)

	if _mode == "endless_rush":
		_fuel = maxf(0.0, _fuel - (5.0 if _is_nitro_active else 3.2) * dt)
		if _fuel <= 0.0:
			_exit_driving()


func _spawn_coin_line(lane: int, start_z: float, count: int, y_pos: float) -> void:
	var coin_mat := StandardMaterial3D.new()
	coin_mat.albedo_color = Color("#ffca3a")
	coin_mat.metallic = 0.9
	coin_mat.roughness = 0.16
	coin_mat.emission_enabled = true
	coin_mat.emission = Color("#8f5e00")
	var x: float = GameData.LANE_POSITIONS[lane]
	for i in range(count):
		var m := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.42
		cm.bottom_radius = 0.42
		cm.height = 0.12
		m.mesh = cm
		m.material_override = coin_mat
		m.rotation_degrees.x = 90.0
		var z := start_z - float(i) * 3.5
		m.position = Vector3(x, y_pos, z)
		add_child(m)
		_pickups.append({"kind": "coin", "node": m, "x": x, "y": y_pos, "z": z})


func _spawn_obstacle_row(z_pos: float) -> void:
	var open_lane: int = randi() % 3
	for lane in range(3):
		if lane == open_lane:
			if randf() < 0.6:
				_spawn_coin_line(lane, z_pos + 4.0, 4, 0.9)
			else:
				_spawn_powerup(lane, z_pos)
			continue
		if randf() > (0.85 if _mode == "traffic_challenge" else 0.62):
			continue
		var color: Color = Color("#c92a2a") if randf() < 0.5 else Color("#1f4e8c")
		var obs: Node3D = _build_fallback_car(color)
		var x: float = GameData.LANE_POSITIONS[lane]
		obs.position = Vector3(x, 0.0, z_pos)
		add_child(obs)
		_obstacles.append({"node": obs, "x": x, "z": z_pos, "speed": 14.0 + randf() * 6.0, "near": false})


func _spawn_powerup(lane: int, z_pos: float) -> void:
	var keys: Array = GameData.POWER_UPS.keys()
	var pid: String = str(keys[randi() % keys.size()])
	var meta: Dictionary = GameData.POWER_UPS[pid]
	var m := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.55
	m.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = meta["color"]
	mat.emission_enabled = true
	mat.emission = meta["color"]
	m.material_override = mat
	var x: float = GameData.LANE_POSITIONS[lane]
	m.position = Vector3(x, 1.15, z_pos)
	add_child(m)
	_pickups.append({"kind": pid, "node": m, "x": x, "y": 1.15, "z": z_pos})


func _spawn_rivals() -> void:
	var defs: Array[Dictionary] = [
		{"color": "#dc2626", "lane": 0, "speed": 52.0, "policy": "blocker"},
		{"color": "#16a34a", "lane": 2, "speed": 56.0, "policy": "apex"},
		{"color": "#2563eb", "lane": 1, "speed": 59.0, "policy": "sprinter"},
	]
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var car: Node3D = _build_fallback_car(Color(str(d["color"])))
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
		p["z"] = float(p["z"]) + _speed_ms * dt
		var n: Node3D = p["node"] as Node3D
		n.rotation.y += dt * 3.0
		if str(p["kind"]) == "coin" and magnet and float(p["z"]) > -22.0 and float(p["z"]) < 4.0:
			p["x"] = lerpf(float(p["x"]), _player_x, 1.0 - exp(-12.0 * dt))
		n.position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))

		if absf(float(p["x"]) - _player_x) < 1.5 and absf(float(p["z"])) < 2.2:
			if str(p["kind"]) == "coin":
				var val: int = 2 if aura else 1
				_coins_run += val
				_score += float(val * 25)
				_combo += 1
				_combo_timer = 2.5
				if _phase == "running":
					_vehicle_charge = minf(100.0, _vehicle_charge + 6.0)
				AudioManager.play_coin(_combo)
			else:
				var pid: String = str(p["kind"])
				_active_powerups[pid] = float(GameData.POWER_UPS[pid]["duration"])
				AudioManager.play_powerup()
			n.queue_free()
			_pickups.remove_at(i)
		elif float(p["z"]) > 14.0:
			n.queue_free()
			_pickups.remove_at(i)


func _update_obstacles(dt: float, bodyguards: bool, shield: bool, super_nitro: bool) -> void:
	for i in range(_obstacles.size() - 1, -1, -1):
		var o: Dictionary = _obstacles[i]
		o["z"] = float(o["z"]) + maxf(4.0, _speed_ms - float(o["speed"])) * dt
		var n: Node3D = o["node"] as Node3D
		n.position = Vector3(float(o["x"]), 0.0, float(o["z"]))

		if bodyguards and float(o["z"]) > -11.0 and float(o["z"]) < 2.0:
			n.queue_free()
			_obstacles.remove_at(i)
			_score += 180.0
			continue

		if not bool(o["near"]) and float(o["z"]) > 2.0 and absf(float(o["x"]) - _player_x) < 3.6:
			o["near"] = true
			_near_misses += 1
			_score += 150.0
			_nitro = minf(100.0, _nitro + 10.0)

		if absf(float(o["x"]) - _player_x) < 1.35 and absf(float(o["z"])) < 2.4 and _player_y < 1.3:
			if super_nitro:
				_score += 120.0
			elif shield:
				_active_powerups.erase("shield")
				_invuln_timer = 1.4
				_camera_trauma = 0.5
				_show_dialogue(GameData.pick_dialogue("shield"))
			elif _invuln_timer <= 0.0:
				_hitstop_timer = 0.055
				_camera_trauma = 0.75
				_invuln_timer = 1.4
				AudioManager.play_crash()
				_show_dialogue(GameData.pick_dialogue("crash"))
				if _mode == "endless_rush" and _phase == "driving":
					_exit_driving()
				elif _mode == "endless_rush" or _mode == "traffic_challenge":
					_health -= 1
				else:
					_speed_ms = maxf(18.0, _speed_ms * 0.55)
			n.queue_free()
			_obstacles.remove_at(i)
		elif float(o["z"]) > 18.0:
			n.queue_free()
			_obstacles.remove_at(i)


func _update_camera(dt: float) -> void:
	var target_pos := Vector3(_player_x * 0.7, 3.4, 7.6)
	var look_pos := Vector3(_player_x * 0.5, 1.35, -16.0)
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
	_camera.position = _camera.position.lerp(target_pos, 1.0 - exp(-9.0 * dt))
	_camera.look_at(look_pos, Vector3.UP)


func _get_race_position() -> int:
	var pos: int = 1
	for r in _rivals:
		if float(r["dist"]) > _distance:
			pos += 1
	return pos


func _update_hud() -> void:
	_score_lbl.text = "SCORE  %d" % int(_score)
	_coins_lbl.text = "COINS  %d" % _coins_run
	_info_lbl.text = "%s  ·  %dm" % [GameData.BIOMES[_biome]["name"], int(_distance)]
	if _phase == "driving":
		_speed_lbl.text = "%d KM/H" % int(_speed_ms * 3.6)
		_nitro_bar.value = _nitro
		_fuel_bar.value = _fuel
		_fuel_bar.visible = (_mode == "endless_rush")
	else:
		_speed_lbl.text = "VALET %d%%" % int(_vehicle_charge)
		_nitro_bar.value = _vehicle_charge
		_fuel_bar.visible = false
	var pu_parts: Array[String] = []
	for k in _active_powerups.keys():
		pu_parts.append("%s %.1fs" % [GameData.POWER_UPS[k]["label"], float(_active_powerups[k])])
	_powerup_lbl.text = "  ·  ".join(pu_parts)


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
		var bonus: int = 250 if won else int(_distance / 80.0) * 5
		SaveManager.record_run(final_score, _coins_run + bonus, int(_distance), final_drift, _near_misses, _vehicles_entered, _mode == "street_race" and won)
		if won:
			AudioManager.play_victory()
		_result_title.text = "ROYAL VICTORY" if won else "RUN COMPLETE"
		_result_stats.text = "%s\nScore: %d  |  Distance: %dm\nCoins Earned: +%d" % [reason, final_score, int(_distance), _coins_run + bonus]
		_result_panel.visible = true
