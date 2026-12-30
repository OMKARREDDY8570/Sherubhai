extends Node3D

# Master 60 FPS Hybrid Endless Runner + Luxury Third-Person Driving Controller
# Includes:
#  - Sculpted animated Sheru Bhai white lion (auto-replaced if res://assets/models/sheru_bhai.glb exists)
#  - Sculpted luxury supercar & Mumbai/Indian traffic variety (auto-replaced if <vehicle_id>.glb exists)
#  - Vector-drawn circular mobile arcade buttons (zero plain grey Godot boxes!)
#  - Object pooling + shared materials/meshes (low draw calls & zero runtime GC churn)
#  - Thermal Performance Management listener (PerfManager)

var _world: WorldStreamer
var _camera: Camera3D
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment

# Shared cached materials & meshes (Efficient Asset Loading / zero duplicate GPU resources)
var _mat_coin: StandardMaterial3D
var _mat_tire: StandardMaterial3D
var _mat_rim: StandardMaterial3D
var _mat_glass: StandardMaterial3D
var _mat_tail: StandardMaterial3D
var _mat_head: StandardMaterial3D
var _mat_flame: StandardMaterial3D
var _mat_dark_trim: StandardMaterial3D
var _mesh_coin: CylinderMesh
var _mesh_powerup: SphereMesh
var _mesh_wheel: CylinderMesh
var _mesh_rim: CylinderMesh

# Object pools (eliminates runtime instantiate/queue_free hitches on mobile!)
var _coin_pool: Array[MeshInstance3D] = []
var _powerup_pool: Array[MeshInstance3D] = []
var _obstacle_pool: Array[Node3D] = []

var _runner_node: Node3D
var _runner_arm_l: Node3D
var _runner_arm_r: Node3D
var _runner_leg_l: Node3D
var _runner_leg_r: Node3D
var _runner_tail: Node3D
var _runner_is_custom: bool = false

var _vehicle_node: Node3D
var _vehicle_wheels: Array[MeshInstance3D] = []
var _vehicle_flames: Array[MeshInstance3D] = []
var _vehicle_is_custom: bool = false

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
var _run_cycle: float = 0.0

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
var _health_lbl: Label
var _speed_lbl: Label
var _nitro_bar: ProgressBar
var _fuel_bar: ProgressBar
var _dialogue_lbl: Label
var _dialogue_panel: PanelContainer
var _dialogue_timer: float = 0.0
var _powerup_lbl: Label
var _hybrid_btn: GameIconButton
var _jump_btn: GameIconButton
var _slide_btn: GameIconButton
var _drift_btn: GameIconButton
var _nitro_btn: GameIconButton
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

	_init_shared_assets()
	_setup_environment()
	_setup_actors()
	_prewarm_pools()
	_setup_hud()
	_world.apply_biome_and_weather(_biome, _weather)
	PerfManager.thermal_tier_changed.connect(_on_thermal_tier_changed)

	_spawn_coin_line(1, -20.0, 6, 0.95)
	_spawn_obstacle_row(-64.0)
	_spawn_obstacle_row(-100.0)
	_spawn_obstacle_row(-136.0)
	if _mode == "street_race":
		_spawn_rivals()

	_show_dialogue(GameData.pick_dialogue("start"))


func _on_thermal_tier_changed(tier: int, _scale_val: float, _label: String) -> void:
	# Drop real-time directional shadows if GPU warms up / dips under target FPS
	if _sun_light:
		_sun_light.shadow_enabled = (tier == 0 and str(SaveManager.data["settings"]["graphics"]) == "high")


func _init_shared_assets() -> void:
	_mat_coin = StandardMaterial3D.new()
	_mat_coin.albedo_color = Color("#ffcf40")
	_mat_coin.metallic = 0.92
	_mat_coin.roughness = 0.16
	_mat_coin.emission_enabled = true
	_mat_coin.emission = Color("#a86d00")
	_mat_coin.emission_energy_multiplier = 0.85

	_mat_tire = StandardMaterial3D.new()
	_mat_tire.albedo_color = Color("#16171d")
	_mat_tire.roughness = 0.88

	_mat_rim = StandardMaterial3D.new()
	_mat_rim.albedo_color = Color("#e8edf5")
	_mat_rim.metallic = 0.92
	_mat_rim.roughness = 0.2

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

	_mat_dark_trim = StandardMaterial3D.new()
	_mat_dark_trim.albedo_color = Color("#151821")
	_mat_dark_trim.roughness = 0.45
	_mat_dark_trim.metallic = 0.4

	_mesh_coin = CylinderMesh.new()
	_mesh_coin.top_radius = 0.44
	_mesh_coin.bottom_radius = 0.44
	_mesh_coin.height = 0.14
	_mesh_coin.radial_segments = 14

	_mesh_powerup = SphereMesh.new()
	_mesh_powerup.radius = 0.56
	_mesh_powerup.radial_segments = 12
	_mesh_powerup.rings = 8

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


func _prewarm_pools() -> void:
	for i in range(28):
		var cm := MeshInstance3D.new()
		cm.mesh = _mesh_coin
		cm.material_override = _mat_coin
		cm.rotation_degrees.x = 90.0
		cm.visible = false
		add_child(cm)
		_coin_pool.append(cm)

	for i in range(6):
		var pm := MeshInstance3D.new()
		pm.mesh = _mesh_powerup
		pm.visible = false
		add_child(pm)
		_powerup_pool.append(pm)

	var traffic_colors: Array[Color] = [
		Color("#e5b23a"), # Mumbai Kaali-Peeli style taxi gold
		Color("#c92a2a"), # Ruby sports sedan
		Color("#1e4ea8"), # Marine Cobalt
		Color("#f5f2ea"), # Pearl SUV
		Color("#136f4f"), # Emerald coupe
	]
	for i in range(12):
		var is_taxi: bool = (i % 4 == 0)
		var car_col: Color = Color("#18191e") if is_taxi else traffic_colors[i % traffic_colors.size()]
		var roof_col: Color = Color("#f5c242") if is_taxi else car_col
		var obs: Node3D = _build_stylized_car(car_col, roof_col, false, false)
		obs.visible = false
		add_child(obs)
		_obstacle_pool.append(obs)


func _setup_environment() -> void:
	_world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.fog_enabled = true
	env.fog_density = 0.0032
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.72
	_world_env.environment = env
	add_child(_world_env)

	_sun_light = DirectionalLight3D.new()
	_sun_light.rotation_degrees = Vector3(-36.0, -34.0, 0.0)
	_sun_light.shadow_enabled = (str(SaveManager.data["settings"]["graphics"]) == "high")
	add_child(_sun_light)

	_camera = Camera3D.new()
	_camera.fov = 62.0
	_camera.position = Vector3(0.0, 3.2, 6.8)
	add_child(_camera)

	_world = WorldStreamer.new()
	add_child(_world)
	_world.setup(_sun_light, _world_env)


func _try_load_glb(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed: PackedScene = load(res_path) as PackedScene
		if packed:
			return packed.instantiate() as Node3D
	return null


func _setup_actors() -> void:
	# 1. Sheru Bhai (auto-loads res://assets/models/sheru_bhai.glb if dropped in!)
	var custom_lion: Node3D = _try_load_glb("res://assets/models/sheru_bhai.glb")
	if custom_lion:
		_runner_node = custom_lion
		_runner_is_custom = true
	else:
		_runner_node = _build_sculpted_sheru_bhai()
	add_child(_runner_node)

	# 2. Player Luxury Vehicle (auto-loads res://assets/models/<vehicle_id>.glb if dropped in!)
	var vid: String = str(SaveManager.data["selected_vehicle"])
	var custom_car: Node3D = _try_load_glb("res://assets/models/%s.glb" % vid)
	if custom_car:
		_vehicle_node = custom_car
		_vehicle_is_custom = true
	else:
		var paint_hex: String = str(SaveManager.data["vehicle_paints"].get(vid, "#f5f2ea"))
		_vehicle_node = _build_stylized_car(Color(paint_hex), Color(paint_hex), true, true)
	add_child(_vehicle_node)

	# 3. Bodyguard Squad Escort SUVs
	for i in range(2):
		var bg: Node3D = _build_stylized_car(Color("#12141a"), Color("#12141a"), false, false)
		bg.visible = false
		add_child(bg)
		_bodyguards.append(bg)

	_sync_actor_visibility()


func _build_sculpted_sheru_bhai() -> Node3D:
	# Stylized, unmistakable anthropomorphic WHITE LION in a tailored white billionaire suit
	# with layered fluffy mane, ears, tail, arms, gold watch, heavy gold chain, and animated limbs!
	var grp := Node3D.new()

	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color("#f7f2e8")
	fur.roughness = 0.82

	var mane := StandardMaterial3D.new()
	mane.albedo_color = Color("#efe1c6")
	mane.roughness = 0.9

	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color("#ffffff")
	suit.roughness = 0.42

	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#f5c242")
	gold.metallic = 0.94
	gold.roughness = 0.18
	gold.emission_enabled = true
	gold.emission = Color("#6b4a08")

	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color("#181c26")
	shirt.roughness = 0.5

	var shoe_mat := StandardMaterial3D.new()
	shoe_mat.albedo_color = Color("#16181f")
	shoe_mat.roughness = 0.25

	# Broad tailored torso / white blazer
	var torso := MeshInstance3D.new()
	var tm := BoxMesh.new()
	tm.size = Vector3(0.72, 0.78, 0.36)
	torso.mesh = tm
	torso.material_override = suit
	torso.position = Vector3(0.0, 1.18, 0.0)
	grp.add_child(torso)

	# Tailored shoulder pads
	for sx in [-0.36, 0.36]:
		var sh := MeshInstance3D.new()
		var shm := SphereMesh.new()
		shm.radius = 0.16
		sh.mesh = shm
		sh.material_override = suit
		sh.position = Vector3(float(sx), 1.48, 0.0)
		grp.add_child(sh)

	# Belt with gold buckle
	var belt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.68, 0.10, 0.38)
	belt.mesh = bm
	belt.material_override = shirt
	belt.position = Vector3(0.0, 0.80, 0.0)
	grp.add_child(belt)

	var buckle := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.18, 0.10, 0.06)
	buckle.mesh = bkm
	buckle.material_override = gold
	buckle.position = Vector3(0.0, 0.80, 0.19)
	grp.add_child(buckle)

	# Full sculpted LION MANE (reads unmistakably as a roaring lion from behind!)
	var mane_core := MeshInstance3D.new()
	var mcm := SphereMesh.new()
	mcm.radius = 0.38
	mane_core.mesh = mcm
	mane_core.material_override = mane
	mane_core.scale = Vector3(1.12, 1.08, 0.92)
	mane_core.position = Vector3(0.0, 1.88, 0.04)
	grp.add_child(mane_core)

	# Sculpted radial mane tufts
	for k in range(8):
		var ang: float = float(k) * TAU / 8.0
		var tuft := MeshInstance3D.new()
		var tfm := SphereMesh.new()
		tfm.radius = 0.17
		tuft.mesh = tfm
		tuft.material_override = mane if k % 2 == 0 else fur
		tuft.position = Vector3(cos(ang) * 0.28, 1.88 + sin(ang) * 0.27, 0.14)
		grp.add_child(tuft)

	# Lion Head
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.25
	head.mesh = hm
	head.material_override = fur
	head.position = Vector3(0.0, 1.89, -0.09)
	grp.add_child(head)

	# Rounded Lion Ears
	for ex in [-0.21, 0.21]:
		var ear := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.095
		ear.mesh = em
		ear.material_override = fur
		ear.position = Vector3(float(ex), 2.13, -0.02)
		grp.add_child(ear)

	# Heavy Gold Chain Collar (wraps around both front and back!)
	var chain := MeshInstance3D.new()
	var chm := TorusMesh.new()
	chm.inner_radius = 0.18
	chm.outer_radius = 0.23
	chain.mesh = chm
	chain.material_override = gold
	chain.position = Vector3(0.0, 1.56, 0.0)
	chain.rotation_degrees.x = 18.0
	grp.add_child(chain)

	# Aviator sunglasses (front side facing travel direction -Z)
	var shades := MeshInstance3D.new()
	var sgm := BoxMesh.new()
	sgm.size = Vector3(0.38, 0.11, 0.08)
	shades.mesh = sgm
	shades.material_override = _mat_dark_trim
	shades.position = Vector3(0.0, 1.92, -0.32)
	grp.add_child(shades)

	# Animated Arms (with gold watch on left wrist!)
	_runner_arm_l = Node3D.new()
	_runner_arm_l.position = Vector3(-0.44, 1.46, 0.0)
	var al := MeshInstance3D.new()
	var alm := CapsuleMesh.new()
	alm.radius = 0.10
	alm.height = 0.56
	al.mesh = alm
	al.material_override = suit
	al.position = Vector3(0.0, -0.25, 0.0)
	_runner_arm_l.add_child(al)
	var watch := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.11
	wm.bottom_radius = 0.11
	wm.height = 0.07
	watch.mesh = wm
	watch.material_override = gold
	watch.position = Vector3(0.0, -0.44, 0.0)
	_runner_arm_l.add_child(watch)
	var paw_l := MeshInstance3D.new()
	var plm := SphereMesh.new()
	plm.radius = 0.095
	paw_l.mesh = plm
	paw_l.material_override = fur
	paw_l.position = Vector3(0.0, -0.54, 0.0)
	_runner_arm_l.add_child(paw_l)
	grp.add_child(_runner_arm_l)

	_runner_arm_r = Node3D.new()
	_runner_arm_r.position = Vector3(0.44, 1.46, 0.0)
	var ar := MeshInstance3D.new()
	ar.mesh = alm
	ar.material_override = suit
	ar.position = Vector3(0.0, -0.25, 0.0)
	_runner_arm_r.add_child(ar)
	var paw_r := MeshInstance3D.new()
	paw_r.mesh = plm
	paw_r.material_override = fur
	paw_r.position = Vector3(0.0, -0.54, 0.0)
	_runner_arm_r.add_child(paw_r)
	grp.add_child(_runner_arm_r)

	# Animated Legs & Luxury Shoes
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.115
	leg_mesh.height = 0.62
	var shoe_mesh := BoxMesh.new()
	shoe_mesh.size = Vector3(0.22, 0.12, 0.36)

	_runner_leg_l = Node3D.new()
	_runner_leg_l.position = Vector3(-0.19, 0.76, 0.0)
	var ll := MeshInstance3D.new()
	ll.mesh = leg_mesh
	ll.material_override = suit
	ll.position = Vector3(0.0, -0.32, 0.0)
	_runner_leg_l.add_child(ll)
	var sl := MeshInstance3D.new()
	sl.mesh = shoe_mesh
	sl.material_override = shoe_mat
	sl.position = Vector3(0.0, -0.68, -0.06)
	_runner_leg_l.add_child(sl)
	grp.add_child(_runner_leg_l)

	_runner_leg_r = Node3D.new()
	_runner_leg_r.position = Vector3(0.19, 0.76, 0.0)
	var lr := MeshInstance3D.new()
	lr.mesh = leg_mesh
	lr.material_override = suit
	lr.position = Vector3(0.0, -0.32, 0.0)
	_runner_leg_r.add_child(lr)
	var sr := MeshInstance3D.new()
	sr.mesh = shoe_mesh
	sr.material_override = shoe_mat
	sr.position = Vector3(0.0, -0.68, -0.06)
	_runner_leg_r.add_child(sr)
	grp.add_child(_runner_leg_r)

	# Swaying Lion Tail with dark tuft
	_runner_tail = Node3D.new()
	_runner_tail.position = Vector3(0.0, 0.86, 0.22)
	var tail_rod := MeshInstance3D.new()
	var trm := CylinderMesh.new()
	trm.top_radius = 0.035
	trm.bottom_radius = 0.048
	trm.height = 0.62
	tail_rod.mesh = trm
	tail_rod.material_override = fur
	tail_rod.position = Vector3(0.0, -0.18, 0.22)
	tail_rod.rotation_degrees.x = 58.0
	_runner_tail.add_child(tail_rod)
	var tuft_end := MeshInstance3D.new()
	var tem := SphereMesh.new()
	tem.radius = 0.09
	tuft_end.mesh = tem
	tuft_end.material_override = mane
	tuft_end.position = Vector3(0.0, -0.33, 0.48)
	_runner_tail.add_child(tuft_end)
	grp.add_child(_runner_tail)

	return grp


func _build_stylized_car(body_color: Color, roof_color: Color, is_player: bool, has_wing: bool) -> Node3D:
	var grp := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.78
	paint.roughness = 0.18
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0

	var roof_paint := paint if roof_color == body_color else StandardMaterial3D.new()
	if roof_color != body_color:
		roof_paint.albedo_color = roof_color
		roof_paint.metallic = 0.45
		roof_paint.roughness = 0.28

	# Wide sculpted lower chassis
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.12, 0.56, 4.65)
	body.mesh = bm
	body.material_override = paint
	body.position = Vector3(0.0, 0.56, 0.0)
	grp.add_child(body)

	# Sleek sloped front hood
	var hood := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.94, 0.26, 1.45)
	hood.mesh = hm
	hood.material_override = paint
	hood.position = Vector3(0.0, 0.88, -1.25)
	hood.rotation_degrees.x = 7.0
	grp.add_child(hood)

	# Aerodynamic tinted glass cabin
	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.66, 0.48, 2.05)
	cab.mesh = cm
	cab.material_override = _mat_glass
	cab.position = Vector3(0.0, 1.08, 0.16)
	grp.add_child(cab)

	# Roof cap (lets Mumbai taxi show yellow roof!)
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(1.56, 0.10, 1.62)
	roof.mesh = rm
	roof.material_override = roof_paint
	roof.position = Vector3(0.0, 1.33, 0.20)
	grp.add_child(roof)

	# Glowing LED Taillight bar (rear faces camera +Z!)
	var tail := MeshInstance3D.new()
	var tlm := BoxMesh.new()
	tlm.size = Vector3(1.88, 0.12, 0.08)
	tail.mesh = tlm
	tail.material_override = _mat_tail
	tail.position = Vector3(0.0, 0.72, 2.33)
	grp.add_child(tail)

	# Dual headlights (-Z)
	for hx in [-0.72, 0.72]:
		var hl := MeshInstance3D.new()
		var hlm := BoxMesh.new()
		hlm.size = Vector3(0.42, 0.12, 0.08)
		hl.mesh = hlm
		hl.material_override = _mat_head
		hl.position = Vector3(float(hx), 0.66, -2.33)
		grp.add_child(hl)

	# Rear GT Spoiler Wing for Player Supercar
	if has_wing:
		var wing := MeshInstance3D.new()
		var wm_b := BoxMesh.new()
		wm_b.size = Vector3(2.04, 0.08, 0.42)
		wing.mesh = wm_b
		wing.material_override = _mat_dark_trim
		wing.position = Vector3(0.0, 1.24, 2.08)
		grp.add_child(wing)
		for sx in [-0.62, 0.62]:
			var strut := MeshInstance3D.new()
			var stm := BoxMesh.new()
			stm.size = Vector3(0.08, 0.42, 0.22)
			strut.mesh = stm
			strut.material_override = _mat_dark_trim
			strut.position = Vector3(float(sx), 1.02, 2.08)
			grp.add_child(strut)

	# Twin Exhaust Tips + Dynamic Nitro Flames on player car
	if is_player:
		_vehicle_flames.clear()
		for ex in [-0.46, 0.46]:
			var flame := MeshInstance3D.new()
			var fm := CylinderMesh.new()
			fm.top_radius = 0.02
			fm.bottom_radius = 0.13
			fm.height = 1.15
			fm.radial_segments = 10
			flame.mesh = fm
			flame.material_override = _mat_flame
			flame.rotation_degrees.x = 90.0
			flame.position = Vector3(float(ex), 0.40, 2.95)
			flame.visible = false
			grp.add_child(flame)
			_vehicle_flames.append(flame)

	# Rimmed Wheels (shared meshes & materials!)
	if is_player:
		_vehicle_wheels.clear()
	for wx in [-1.06, 1.06]:
		for wz in [-1.42, 1.42]:
			var w := MeshInstance3D.new()
			w.mesh = _mesh_wheel
			w.material_override = _mat_tire
			w.rotation_degrees.z = 90.0
			w.position = Vector3(float(wx), 0.38, float(wz))
			grp.add_child(w)
			var rim := MeshInstance3D.new()
			rim.mesh = _mesh_rim
			rim.material_override = _mat_rim
			w.add_child(rim)
			if is_player:
				_vehicle_wheels.append(w)
	return grp


func _sync_actor_visibility() -> void:
	var running: bool = (_phase == "running")
	_runner_node.visible = running
	_vehicle_node.visible = not running
	if _jump_btn:
		_jump_btn.visible = running
	if _slide_btn:
		_slide_btn.visible = running
	if _drift_btn:
		_drift_btn.visible = not running
	if _nitro_btn:
		_nitro_btn.visible = not running
	if _hybrid_btn:
		_hybrid_btn.icon_kind = "car" if running else "runner"
		_hybrid_btn.sub_label = "DRIVE" if running else "RUN"
		_hybrid_btn.queue_redraw()


func _setup_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)

	var root := Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas.add_child(root)

	# Top-Left Sleek Gold-Glass Score & Health Card
	var tl_panel := PanelContainer.new()
	tl_panel.position = Vector2(22, 16)
	UiTheme.style_hud_panel(tl_panel, Color(0.96, 0.76, 0.26, 0.55), 14, 16, 10)
	root.add_child(tl_panel)

	var tl := VBoxContainer.new()
	tl.add_theme_constant_override("separation", 2)
	tl_panel.add_child(tl)

	_score_lbl = Label.new()
	_score_lbl.add_theme_font_size_override("font_size", 28)
	_score_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	tl.add_child(_score_lbl)

	var sub_row := HBoxContainer.new()
	sub_row.add_theme_constant_override("separation", 14)
	tl.add_child(sub_row)

	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 16)
	_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	sub_row.add_child(_coins_lbl)

	_health_lbl = Label.new()
	_health_lbl.add_theme_font_size_override("font_size", 16)
	_health_lbl.add_theme_color_override("font_color", UiTheme.COLOR_RED)
	sub_row.add_child(_health_lbl)

	_info_lbl = Label.new()
	_info_lbl.add_theme_font_size_override("font_size", 13)
	_info_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT_MUTED)
	tl.add_child(_info_lbl)

	# Top-Right Crisp Icon Buttons (Drive/Run, Camera, Pause)
	var tr := HBoxContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.position = Vector2(-228, 16)
	tr.add_theme_constant_override("separation", 10)
	root.add_child(tr)

	_hybrid_btn = UiTheme.make_icon_button("car" if _phase == "running" else "runner", Vector2(68, 60), UiTheme.COLOR_GOLD, "DRIVE" if _phase == "running" else "RUN", Color(0.06, 0.08, 0.13, 0.78), false)
	_hybrid_btn.pressed.connect(_toggle_hybrid)
	tr.add_child(_hybrid_btn)

	var cam_btn: GameIconButton = UiTheme.make_icon_button("cam", Vector2(56, 60), UiTheme.COLOR_CYAN, "CAM", Color(0.06, 0.08, 0.13, 0.78), false)
	cam_btn.pressed.connect(func(): _camera_mode = (_camera_mode + 1) % 4)
	tr.add_child(cam_btn)

	var pause_btn: GameIconButton = UiTheme.make_icon_button("pause", Vector2(56, 60), UiTheme.COLOR_TEXT, "", Color(0.06, 0.08, 0.13, 0.78), false)
	pause_btn.pressed.connect(_toggle_pause)
	tr.add_child(pause_btn)

	# Bottom-Center Dialogue Banner + Sleek Speedometer & Rounded Nitro/Fuel Bars
	var bc := VBoxContainer.new()
	bc.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bc.position = Vector2(-170, -138)
	bc.custom_minimum_size = Vector2(340, 120)
	bc.alignment = BoxContainer.ALIGNMENT_END
	bc.add_theme_constant_override("separation", 6)
	bc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bc)

	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.visible = false
	UiTheme.style_hud_panel(_dialogue_panel, Color(0.96, 0.76, 0.26, 0.65), 14, 14, 6)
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

	var gauge_panel := PanelContainer.new()
	UiTheme.style_hud_panel(gauge_panel, Color(0.96, 0.76, 0.26, 0.42), 14, 16, 8)
	bc.add_child(gauge_panel)
	var gv := VBoxContainer.new()
	gv.add_theme_constant_override("separation", 5)
	gauge_panel.add_child(gv)

	_speed_lbl = Label.new()
	_speed_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_speed_lbl.add_theme_font_size_override("font_size", 22)
	_speed_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	gv.add_child(_speed_lbl)

	_nitro_bar = ProgressBar.new()
	_nitro_bar.max_value = 100.0
	_nitro_bar.custom_minimum_size = Vector2(260, 12)
	UiTheme.style_progress_bar(_nitro_bar, UiTheme.COLOR_GOLD, 12.0)
	gv.add_child(_nitro_bar)

	_fuel_bar = ProgressBar.new()
	_fuel_bar.max_value = 100.0
	_fuel_bar.custom_minimum_size = Vector2(260, 9)
	UiTheme.style_progress_bar(_fuel_bar, UiTheme.COLOR_GREEN, 9.0)
	gv.add_child(_fuel_bar)

	# Mobile Circular Vector-Icon Touch Controls Overlay (NO ugly grey boxes!)
	_touch_overlay = Control.new()
	_touch_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_touch_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_overlay.visible = bool(SaveManager.data["settings"]["touch_controls"])
	root.add_child(_touch_overlay)

	var left_btn: GameIconButton = UiTheme.make_icon_button("left", Vector2(88, 88), UiTheme.COLOR_GOLD, "", Color(0.06, 0.08, 0.13, 0.68), true)
	left_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	left_btn.position = Vector2(26, -114)
	left_btn.button_down.connect(func():
		if _phase == "running":
			_lane = clampi(_lane - 1, 0, 2)
		else:
			_touch_left = true
	)
	left_btn.button_up.connect(func(): _touch_left = false)
	_touch_overlay.add_child(left_btn)

	var right_btn: GameIconButton = UiTheme.make_icon_button("right", Vector2(88, 88), UiTheme.COLOR_GOLD, "", Color(0.06, 0.08, 0.13, 0.68), true)
	right_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	right_btn.position = Vector2(130, -114)
	right_btn.button_down.connect(func():
		if _phase == "running":
			_lane = clampi(_lane + 1, 0, 2)
		else:
			_touch_right = true
	)
	right_btn.button_up.connect(func(): _touch_right = false)
	_touch_overlay.add_child(right_btn)

	# Runner-specific JUMP & SLIDE circular icon buttons
	_jump_btn = UiTheme.make_icon_button("up", Vector2(92, 92), UiTheme.COLOR_CYAN, "JUMP", Color(0.05, 0.10, 0.16, 0.72), true)
	_jump_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_jump_btn.position = Vector2(-120, -214)
	_jump_btn.button_down.connect(func():
		_jump_buffer = 0.14
		AudioManager.play_jump()
	)
	_touch_overlay.add_child(_jump_btn)

	_slide_btn = UiTheme.make_icon_button("down", Vector2(88, 88), UiTheme.COLOR_GOLD, "SLIDE", Color(0.09, 0.08, 0.06, 0.72), true)
	_slide_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_slide_btn.position = Vector2(-216, -114)
	_slide_btn.button_down.connect(func():
		_slide_timer = 0.65
		AudioManager.play_slide()
	)
	_touch_overlay.add_child(_slide_btn)

	# Driving-specific DRIFT & NITRO circular icon buttons
	_drift_btn = UiTheme.make_icon_button("drift", Vector2(90, 90), UiTheme.COLOR_CYAN, "DRIFT", Color(0.05, 0.10, 0.16, 0.72), true)
	_drift_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_drift_btn.position = Vector2(-224, -114)
	_drift_btn.button_down.connect(func(): _touch_drift = true)
	_drift_btn.button_up.connect(func(): _touch_drift = false)
	_touch_overlay.add_child(_drift_btn)

	_nitro_btn = UiTheme.make_icon_button("nitro", Vector2(98, 98), UiTheme.COLOR_ORANGE, "NITRO", Color(0.14, 0.07, 0.03, 0.78), true)
	_nitro_btn.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	_nitro_btn.position = Vector2(-120, -124)
	_nitro_btn.button_down.connect(func(): _touch_nitro = true)
	_nitro_btn.button_up.connect(func(): _touch_nitro = false)
	_touch_overlay.add_child(_nitro_btn)

	# Styled Pause Modal Card
	_pause_panel = PanelContainer.new()
	_pause_panel.visible = false
	_pause_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_pause_panel.custom_minimum_size = Vector2(340, 260)
	_pause_panel.position = Vector2(-170, -130)
	UiTheme.style_modal_panel(_pause_panel)
	root.add_child(_pause_panel)
	var pv := VBoxContainer.new()
	pv.alignment = BoxContainer.ALIGNMENT_CENTER
	pv.add_theme_constant_override("separation", 12)
	_pause_panel.add_child(pv)
	var pt := Label.new()
	pt.text = "PAUSED"
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pt.add_theme_font_size_override("font_size", 28)
	pt.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	pv.add_child(pt)
	var res_btn := Button.new()
	res_btn.text = "RESUME"
	UiTheme.style_gold_cta(res_btn, 14, 18)
	res_btn.pressed.connect(_toggle_pause)
	pv.add_child(res_btn)
	var restart_btn := Button.new()
	restart_btn.text = "RESTART"
	UiTheme.style_glass_button(restart_btn, UiTheme.COLOR_CYAN, 14, 16)
	restart_btn.pressed.connect(func(): get_tree().reload_current_scene())
	pv.add_child(restart_btn)
	var menu_btn := Button.new()
	menu_btn.text = "MAIN MENU"
	UiTheme.style_glass_button(menu_btn, Color(0.85, 0.85, 0.9, 0.45), 14, 16)
	menu_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		PerfManager.load_scene_async("res://scenes/main_menu.tscn")
	)
	pv.add_child(menu_btn)

	# Styled Results / Game Over Card
	_result_panel = PanelContainer.new()
	_result_panel.visible = false
	_result_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_result_panel.custom_minimum_size = Vector2(400, 270)
	_result_panel.position = Vector2(-200, -135)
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
	UiTheme.style_gold_cta(again_btn, 14, 18)
	again_btn.pressed.connect(func(): get_tree().reload_current_scene())
	rv.add_child(again_btn)
	var back_btn := Button.new()
	back_btn.text = "MAIN MENU"
	UiTheme.style_glass_button(back_btn, UiTheme.COLOR_CYAN, 14, 16)
	back_btn.pressed.connect(func():
		AudioManager.set_driving_audio(false, 0.0, false)
		PerfManager.load_scene_async("res://scenes/main_menu.tscn")
	)
	rv.add_child(back_btn)

	_sync_actor_visibility()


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
			if delta_v.length() > 42.0:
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
	_dialogue_lbl.text = "\"%s\"" % txt
	_dialogue_panel.visible = true
	_dialogue_timer = 2.8


func _process(delta: float) -> void:
	if _paused or _finished:
		return
	# Clamped dt for stable mobile frame pacing
	var dt: float = minf(delta, 0.05)
	_elapsed += dt

	if _dialogue_timer > 0.0:
		_dialogue_timer -= dt
		if _dialogue_timer <= 0.0:
			_dialogue_panel.visible = false

	if _hitstop_timer > 0.0:
		_hitstop_timer = maxf(0.0, _hitstop_timer - dt)
		return

	_invuln_timer = maxf(0.0, _invuln_timer - dt)
	_camera_trauma = maxf(0.0, _camera_trauma - 1.8 * dt)
	if _combo_timer > 0.0:
		_combo_timer -= dt
		if _combo_timer <= 0.0:
			_combo = 0

	# Pulse DRIVE button when Valet charge hits 100%
	if _hybrid_btn:
		if _phase == "running" and (_mode == "free_roam" or _vehicle_charge >= 100.0):
			_hybrid_btn.pulse_amount = fmod(_elapsed * 1.8, 1.0)
			_hybrid_btn.queue_redraw()
		elif _hybrid_btn.pulse_amount > 0.0:
			_hybrid_btn.pulse_amount = 0.0
			_hybrid_btn.queue_redraw()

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
	var prev_x: float = _player_x
	_player_x = lerpf(_player_x, target_x, 1.0 - exp(-16.0 * dt))
	var lean_z: float = clampf(-(target_x - prev_x) * 0.09, -0.26, 0.26)
	_runner_node.position = Vector3(_player_x, _player_y, 0.0)
	_runner_node.rotation = Vector3(-0.35 if _slide_timer > 0.0 else 0.08, 0.0, lean_z)
	_runner_node.scale.y = 0.56 if _slide_timer > 0.0 else 1.0

	# Expressive procedural run-cycle animation on Sheru Bhai's limbs & tail
	if not _runner_is_custom:
		_run_cycle += dt * (_speed_ms * 0.55)
		var swing: float = sin(_run_cycle) * 0.72
		if not _is_grounded:
			_runner_arm_l.rotation.x = -0.9
			_runner_arm_r.rotation.x = -0.9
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
		_runner_tail.rotation.y = sin(_run_cycle * 0.8) * 0.42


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

	# Spin player wheels & toggle nitro flame cones
	if not _vehicle_is_custom:
		for w in _vehicle_wheels:
			w.rotation.x -= _speed_ms * dt * 2.6
		for fl in _vehicle_flames:
			fl.visible = _is_nitro_active
			if _is_nitro_active:
				fl.scale.y = 0.85 + randf() * 0.45

	var rpm: float = clampf(_speed_ms / maxf(1.0, top_ms), 0.2, 1.0)
	AudioManager.set_driving_audio(true, rpm, _is_nitro_active)

	if _mode == "endless_rush":
		_fuel = maxf(0.0, _fuel - (5.0 if _is_nitro_active else 3.2) * dt)
		if _fuel <= 0.0:
			_exit_driving()


func _acquire_coin() -> MeshInstance3D:
	if not _coin_pool.is_empty():
		var c: MeshInstance3D = _coin_pool.pop_back()
		c.visible = true
		return c
	var m := MeshInstance3D.new()
	m.mesh = _mesh_coin
	m.material_override = _mat_coin
	m.rotation_degrees.x = 90.0
	add_child(m)
	return m


func _release_coin(m: MeshInstance3D) -> void:
	m.visible = false
	_coin_pool.append(m)


func _acquire_obstacle() -> Node3D:
	if not _obstacle_pool.is_empty():
		var o: Node3D = _obstacle_pool.pop_back()
		o.visible = true
		return o
	var car: Node3D = _build_stylized_car(Color("#c92a2a"), Color("#c92a2a"), false, false)
	add_child(car)
	return car


func _release_obstacle(o: Node3D) -> void:
	o.visible = false
	_obstacle_pool.append(o)


func _spawn_coin_line(lane: int, start_z: float, count: int, y_pos: float) -> void:
	var x: float = GameData.LANE_POSITIONS[lane]
	for i in range(count):
		var m: MeshInstance3D = _acquire_coin()
		var z: float = start_z - float(i) * 3.5
		m.position = Vector3(x, y_pos, z)
		_pickups.append({"kind": "coin", "node": m, "x": x, "y": y_pos, "z": z})


func _spawn_obstacle_row(z_pos: float) -> void:
	var open_lane: int = randi() % 3
	for lane in range(3):
		if lane == open_lane:
			if randf() < 0.62:
				_spawn_coin_line(lane, z_pos + 4.0, 4, 0.95)
			else:
				_spawn_powerup(lane, z_pos)
			continue
		if randf() > (0.85 if _mode == "traffic_challenge" else 0.62):
			continue
		var obs: Node3D = _acquire_obstacle()
		var x: float = GameData.LANE_POSITIONS[lane]
		obs.position = Vector3(x, 0.0, z_pos)
		_obstacles.append({"node": obs, "x": x, "z": z_pos, "speed": 14.0 + randf() * 6.0, "near": false})


func _spawn_powerup(lane: int, z_pos: float) -> void:
	var keys: Array = GameData.POWER_UPS.keys()
	var pid: String = str(keys[randi() % keys.size()])
	var meta: Dictionary = GameData.POWER_UPS[pid]
	var m: MeshInstance3D
	if not _powerup_pool.is_empty():
		m = _powerup_pool.pop_back()
		m.visible = true
	else:
		m = MeshInstance3D.new()
		m.mesh = _mesh_powerup
		add_child(m)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = meta["color"]
	mat.emission_enabled = true
	mat.emission = meta["color"]
	mat.emission_energy_multiplier = 1.6
	m.material_override = mat
	var x: float = GameData.LANE_POSITIONS[lane]
	m.position = Vector3(x, 1.15, z_pos)
	_pickups.append({"kind": pid, "node": m, "x": x, "y": 1.15, "z": z_pos})


func _spawn_rivals() -> void:
	var defs: Array[Dictionary] = [
		{"color": "#dc2626", "lane": 0, "speed": 52.0, "policy": "blocker"},
		{"color": "#16a34a", "lane": 2, "speed": 56.0, "policy": "apex"},
		{"color": "#2563eb", "lane": 1, "speed": 59.0, "policy": "sprinter"},
	]
	for i in range(defs.size()):
		var d: Dictionary = defs[i]
		var col: Color = Color(str(d["color"]))
		var car: Node3D = _build_stylized_car(col, col, false, true)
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
		var n: MeshInstance3D = p["node"] as MeshInstance3D
		n.rotation.y += dt * 3.0
		var is_coin: bool = (str(p["kind"]) == "coin")
		if is_coin and magnet and float(p["z"]) > -22.0 and float(p["z"]) < 4.0:
			p["x"] = lerpf(float(p["x"]), _player_x, 1.0 - exp(-12.0 * dt))
		n.position = Vector3(float(p["x"]), float(p["y"]), float(p["z"]))

		if absf(float(p["x"]) - _player_x) < 1.5 and absf(float(p["z"])) < 2.2:
			if is_coin:
				var val: int = 2 if aura else 1
				_coins_run += val
				_score += float(val * 25)
				_combo += 1
				_combo_timer = 2.5
				if _phase == "running":
					_vehicle_charge = minf(100.0, _vehicle_charge + 6.0)
				AudioManager.play_coin(_combo)
				_release_coin(n)
			else:
				var pid: String = str(p["kind"])
				_active_powerups[pid] = float(GameData.POWER_UPS[pid]["duration"])
				AudioManager.play_powerup()
				n.visible = false
				_powerup_pool.append(n)
			_pickups.remove_at(i)
		elif float(p["z"]) > 14.0:
			if is_coin:
				_release_coin(n)
			else:
				n.visible = false
				_powerup_pool.append(n)
			_pickups.remove_at(i)


func _update_obstacles(dt: float, bodyguards: bool, shield: bool, super_nitro: bool) -> void:
	for i in range(_obstacles.size() - 1, -1, -1):
		var o: Dictionary = _obstacles[i]
		o["z"] = float(o["z"]) + maxf(4.0, _speed_ms - float(o["speed"])) * dt
		var n: Node3D = o["node"] as Node3D
		n.position = Vector3(float(o["x"]), 0.0, float(o["z"]))

		if bodyguards and float(o["z"]) > -11.0 and float(o["z"]) < 2.0:
			_release_obstacle(n)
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
			_release_obstacle(n)
			_obstacles.remove_at(i)
		elif float(o["z"]) > 18.0:
			_release_obstacle(n)
			_obstacles.remove_at(i)


func _update_camera(dt: float) -> void:
	var target_pos := Vector3(_player_x * 0.68, 3.15, 6.9)
	var look_pos := Vector3(_player_x * 0.45, 1.38, -16.0)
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
	_camera.fov = lerpf(_camera.fov, 72.0 if _is_nitro_active else 62.0, 1.0 - exp(-6.0 * dt))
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
	if _phase == "driving":
		_speed_lbl.text = "%d KM/H" % int(_speed_ms * 3.6)
		_nitro_bar.value = _nitro
		_fuel_bar.value = _fuel
		_fuel_bar.visible = (_mode == "endless_rush")
	else:
		_speed_lbl.text = "DRIVE READY!" if _vehicle_charge >= 100.0 else "VALET %d%%" % int(_vehicle_charge)
		_nitro_bar.value = _vehicle_charge
		_fuel_bar.visible = false
	var pu_parts: Array[String] = []
	for k in _active_powerups.keys():
		pu_parts.append("%s %.1fs" % [str(GameData.POWER_UPS[k]["label"]), float(_active_powerups[k])])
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
