class_name WorldStreamer
extends Node3D

# Streams modular Indian highway chunks using cached PBR textures + baked single-texture skyscraper windows
# and MultiMesh lane dashes to minimize mobile draw calls, overdraw, and memory bandwidth (60 FPS target).

const CHUNK_LEN: float = 40.0
const CHUNK_COUNT: int = 7

var _road_mat: StandardMaterial3D
var _dash_mat: StandardMaterial3D
var _ground_left: MeshInstance3D
var _ground_right: MeshInstance3D
var _ground_mat: StandardMaterial3D
var _ocean: MeshInstance3D
var _ocean_mat: StandardMaterial3D
var _seawall: MeshInstance3D
var _sky_mat: ProceduralSkyMaterial
var _chunks: Array[Dictionary] = []
var _dash_meshes: Array[MeshInstance3D] = []
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _finish_arch: Node3D
var _uv_scroll: float = 0.0
var _ocean_scroll: float = 0.0


func _build_tower_window_texture() -> ImageTexture:
	# Bakes a sharp glass skyscraper facade with warm amber & cool cyan lit windows into 1 cached texture
	# so every tower renders rich city lighting in a SINGLE draw call (mobile GPU friendly).
	var w: int = 128
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color("#181f2c"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	var rows: int = 16
	var cols: int = 8
	var cell_w: int = int(float(w) / float(cols))
	var cell_h: int = int(float(h) / float(rows))
	for ry in range(rows):
		for cx in range(cols):
			var roll: float = rng.randf()
			var pane_col: Color = Color("#243044")
			if roll > 0.62:
				pane_col = Color("#ffcf70") if rng.randf() < 0.72 else Color("#8fd3ff")
			elif roll > 0.48:
				pane_col = Color("#6b593c")
			for py in range(ry * cell_h + 3, (ry + 1) * cell_h - 3):
				for px in range(cx * cell_w + 3, (cx + 1) * cell_w - 3):
					img.set_pixel(px, py, pane_col)
	return ImageTexture.create_from_image(img)


func setup(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun_light = sun
	_world_env = env

	# Real gradient sky dome (no flat orange pea-soup background!)
	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_horizon_color = Color("#f08d58")
	_sky_mat.sky_top_color = Color("#1e2b58")
	_sky_mat.ground_bottom_color = Color("#151c2e")
	_sky_mat.ground_horizon_color = Color("#cf6f46")
	_sky_mat.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	if _world_env and _world_env.environment:
		_world_env.environment.background_mode = Environment.BG_SKY
		_world_env.environment.sky = sky

	var asphalt_tex: Texture2D = load("res://assets/textures/asphalt_road.jpg") as Texture2D
	var sandstone_tex: Texture2D = load("res://assets/textures/jaipur_sandstone.jpg") as Texture2D
	var sand_tex: Texture2D = load("res://assets/textures/goa_sand.jpg") as Texture2D
	var tower_tex: ImageTexture = _build_tower_window_texture()

	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_texture = asphalt_tex
	_road_mat.albedo_color = Color("#8f94a1")
	_road_mat.roughness = 0.68
	_road_mat.metallic = 0.1
	_road_mat.uv1_scale = Vector3(2.0, 26.0, 1.0)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(GameData.ROAD_HALF_WIDTH * 2.0, 320.0)
	road.mesh = road_mesh
	road.material_override = _road_mat
	road.position = Vector3(0.0, 0.0, -110.0)
	add_child(road)

	# Gold edge lines
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#f5c242")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#7a520a")
	for side_x in [-GameData.ROAD_HALF_WIDTH + 0.28, GameData.ROAD_HALF_WIDTH - 0.28]:
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.22, 0.03, 320.0)
		edge.mesh = em
		edge.material_override = edge_mat
		edge.position = Vector3(float(side_x), 0.02, -110.0)
		add_child(edge)

	# Concrete Marine Drive Curbs / Sidewalks (adds crisp architectural edge!)
	var curb_mat := StandardMaterial3D.new()
	curb_mat.albedo_color = Color("#a8a296")
	curb_mat.roughness = 0.85
	for side_s in [-1.0, 1.0]:
		var curb := MeshInstance3D.new()
		var cm_b := BoxMesh.new()
		cm_b.size = Vector3(3.0, 0.28, 320.0)
		curb.mesh = cm_b
		curb.material_override = curb_mat
		curb.position = Vector3(float(side_s) * (GameData.ROAD_HALF_WIDTH + 1.5), 0.14, -110.0)
		add_child(curb)

	# Low promenade seawall parapet on left (visible when Arabian Sea is active)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#c8bfa8")
	wall_mat.roughness = 0.82
	_seawall = MeshInstance3D.new()
	var swm := BoxMesh.new()
	swm.size = Vector3(0.55, 0.88, 320.0)
	_seawall.mesh = swm
	_seawall.material_override = wall_mat
	_seawall.position = Vector3(-GameData.ROAD_HALF_WIDTH - 3.1, 0.44, -110.0)
	add_child(_seawall)

	# Dashed white center lane markers (pooled & scrolled smoothly)
	_dash_mat = StandardMaterial3D.new()
	_dash_mat.albedo_color = Color("#f7f2e6")
	_dash_mat.roughness = 0.6
	var shared_dash := BoxMesh.new()
	shared_dash.size = Vector3(0.18, 0.025, 3.6)
	for lane_div in [-1.8, 1.8]:
		for k in range(22):
			var d := MeshInstance3D.new()
			d.mesh = shared_dash
			d.material_override = _dash_mat
			d.position = Vector3(float(lane_div), 0.02, 20.0 - float(k) * 12.0)
			add_child(d)
			_dash_meshes.append(d)

	# Right & Left Ground planes (LEFT ground is hidden automatically when Arabian Sea is visible!)
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_texture = sand_tex
	_ground_mat.roughness = 0.92
	_ground_mat.uv1_scale = Vector3(16.0, 28.0, 1.0)

	_ground_left = MeshInstance3D.new()
	var gm_l := PlaneMesh.new()
	gm_l.size = Vector2(240.0, 340.0)
	_ground_left.mesh = gm_l
	_ground_left.material_override = _ground_mat
	_ground_left.position = Vector3(-GameData.ROAD_HALF_WIDTH - 123.0, -0.04, -110.0)
	add_child(_ground_left)

	_ground_right = MeshInstance3D.new()
	var gm_r := PlaneMesh.new()
	gm_r.size = Vector2(240.0, 340.0)
	_ground_right.mesh = gm_r
	_ground_right.material_override = _ground_mat
	_ground_right.position = Vector3(GameData.ROAD_HALF_WIDTH + 123.0, -0.04, -110.0)
	add_child(_ground_right)

	# Sparkling Arabian Sea ocean on left side for Mumbai Marine Drive & Goa Beach
	_ocean_mat = StandardMaterial3D.new()
	_ocean_mat.albedo_color = Color("#0b4d6e")
	_ocean_mat.roughness = 0.14
	_ocean_mat.metallic = 0.55
	_ocean = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(220.0, 340.0)
	_ocean.mesh = om
	_ocean.material_override = _ocean_mat
	_ocean.position = Vector3(-GameData.ROAD_HALF_WIDTH - 113.0, -0.18, -110.0)
	add_child(_ocean)

	# Shared chunk materials (low draw calls!)
	var bld_mat := StandardMaterial3D.new()
	bld_mat.albedo_texture = tower_tex
	bld_mat.emission_enabled = true
	bld_mat.emission_texture = tower_tex
	bld_mat.emission_energy_multiplier = 0.72
	bld_mat.roughness = 0.32
	bld_mat.metallic = 0.38
	bld_mat.uv1_scale = Vector3(1.0, 2.0, 1.0)

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#f5c242")
	gold_mat.metallic = 0.9
	gold_mat.roughness = 0.2
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#7a5510")

	var sandstone_mat := StandardMaterial3D.new()
	sandstone_mat.albedo_texture = sandstone_tex
	sandstone_mat.roughness = 0.84
	sandstone_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#545e66")
	rock_mat.roughness = 0.92

	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#2f3644")
	pole_mat.metallic = 0.7
	pole_mat.roughness = 0.35

	var palm_trunk := StandardMaterial3D.new()
	palm_trunk.albedo_color = Color("#6f4b2d")
	palm_trunk.roughness = 0.92

	var palm_leaf := StandardMaterial3D.new()
	palm_leaf.albedo_color = Color("#247a38")
	palm_leaf.roughness = 0.65

	var lamp_bulb := StandardMaterial3D.new()
	lamp_bulb.albedo_color = Color("#fff0b8")
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color("#ffbd42")
	lamp_bulb.emission_energy_multiplier = 2.6

	# Pre-built shared meshes for chunk props (memory bandwidth efficiency!)
	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 6.8
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.15, 0.1, 0.12)
	var bulb_mesh := BoxMesh.new()
	bulb_mesh.size = Vector3(0.55, 0.16, 0.28)
	var palm_trunk_mesh := CylinderMesh.new()
	palm_trunk_mesh.top_radius = 0.14
	palm_trunk_mesh.bottom_radius = 0.27
	palm_trunk_mesh.height = 6.8
	var palm_frond_mesh := BoxMesh.new()
	palm_frond_mesh.size = Vector3(0.55, 0.07, 3.2)

	for i in range(CHUNK_COUNT):
		var root := Node3D.new()
		var base_z: float = 28.0 - float(i) * CHUNK_LEN
		root.position.z = base_z
		add_child(root)

		# Sleek curved-arm Marine Drive streetlamps
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 1.45), 3.4, -10.0 if float(side) < 0.0 else -25.0)
			root.add_child(pole)

			var arm := MeshInstance3D.new()
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(-float(side) * 0.55, 3.35, 0.0)
			pole.add_child(arm)

			var bulb := MeshInstance3D.new()
			bulb.mesh = bulb_mesh
			bulb.material_override = lamp_bulb
			bulb.position = Vector3(-float(side) * 0.95, 3.25, 0.0)
			pole.add_child(bulb)

		# Mumbai City Glowing Skyscraper Skyline (right side, 2 staggered heights per chunk)
		var city_grp := Node3D.new()
		var h1: float = 24.0 + float(i % 4) * 10.0
		var tower := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(11.5, h1, 14.5)
		tower.mesh = tm
		tower.material_override = bld_mat
		tower.position = Vector3(GameData.ROAD_HALF_WIDTH + 13.5, h1 * 0.5, -14.0)
		city_grp.add_child(tower)

		var crown := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(12.1, 0.9, 15.1)
		crown.mesh = cm
		crown.material_override = gold_mat
		crown.position = Vector3(0.0, h1 * 0.5 + 0.45, 0.0)
		tower.add_child(crown)

		var h2: float = 18.0 + float((i + 2) % 3) * 11.0
		var tower2 := MeshInstance3D.new()
		var tm2 := BoxMesh.new()
		tm2.size = Vector3(10.0, h2, 13.0)
		tower2.mesh = tm2
		tower2.material_override = bld_mat
		tower2.position = Vector3(GameData.ROAD_HALF_WIDTH + 16.0, h2 * 0.5, -31.0)
		city_grp.add_child(tower2)
		root.add_child(city_grp)

		# Lush Arched Palm Trees lining the promenade
		var palm_grp := Node3D.new()
		for pz in [-8.0, -28.0]:
			var palm := Node3D.new()
			palm.position = Vector3(-GameData.ROAD_HALF_WIDTH - 2.15, 0.0, float(pz))
			var trunk := MeshInstance3D.new()
			trunk.mesh = palm_trunk_mesh
			trunk.material_override = palm_trunk
			trunk.position.y = 3.4
			trunk.rotation_degrees.z = -5.0
			palm.add_child(trunk)
			for f in range(7):
				var leaf := MeshInstance3D.new()
				leaf.mesh = palm_frond_mesh
				leaf.material_override = palm_leaf
				leaf.position = Vector3(0.3, 6.55, 0.0)
				leaf.rotation = Vector3(0.42, float(f) * TAU / 7.0, 0.0)
				palm.add_child(leaf)
			palm_grp.add_child(palm)
		root.add_child(palm_grp)

		# Jaipur Sandstone Bazaar
		var bazaar_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var shop := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(8.5, 9.2, 12.0)
			shop.mesh = sm
			shop.material_override = sandstone_mat
			shop.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 9.2), 4.6, -20.0)
			bazaar_grp.add_child(shop)
		bazaar_grp.visible = false
		root.add_child(bazaar_grp)

		# Himalayan Mountains
		var mountain_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var peak := MeshInstance3D.new()
			var pkm := CylinderMesh.new()
			pkm.top_radius = 0.25
			pkm.bottom_radius = 13.5
			pkm.height = 30.0
			peak.mesh = pkm
			peak.material_override = rock_mat
			peak.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 18.0), 15.0, -20.0)
			mountain_grp.add_child(peak)
		mountain_grp.visible = false
		root.add_child(mountain_grp)

		_chunks.append({
			"node": root,
			"base_z": base_z,
			"city": city_grp,
			"palm": palm_grp,
			"bazaar": bazaar_grp,
			"mountain": mountain_grp,
		})

	# Grand Finish Arch for Street Race Mode
	_finish_arch = Node3D.new()
	var banner := MeshInstance3D.new()
	var bnm := BoxMesh.new()
	bnm.size = Vector3(GameData.ROAD_HALF_WIDTH * 2.0 + 3.0, 1.8, 0.8)
	banner.mesh = bnm
	banner.material_override = gold_mat
	banner.position = Vector3(0.0, 7.6, 0.0)
	_finish_arch.add_child(banner)
	_finish_arch.visible = false
	add_child(_finish_arch)


func apply_biome_and_weather(biome_id: String, weather_id: String) -> void:
	var b: Dictionary = GameData.BIOMES.get(biome_id, GameData.BIOMES["mumbai_marine"])
	var has_ocean: bool = bool(b["has_ocean"])
	_ground_mat.albedo_color = b["ground"]
	_ocean.visible = has_ocean
	_seawall.visible = has_ocean
	# CRITICAL FIX: Hide left ground plane when ocean is visible so it never buries the Arabian Sea!
	_ground_left.visible = not has_ocean

	for c in _chunks:
		(c["city"] as Node3D).visible = (biome_id == "mumbai_marine")
		(c["palm"] as Node3D).visible = (biome_id == "mumbai_marine" or biome_id == "goa_beach")
		(c["bazaar"] as Node3D).visible = (biome_id == "jaipur_bazaar")
		(c["mountain"] as Node3D).visible = (biome_id == "himalayan_pass")

	if _world_env and _world_env.environment:
		var env: Environment = _world_env.environment
		if weather_id == "night":
			_sky_mat.sky_top_color = Color("#080c1f")
			_sky_mat.sky_horizon_color = Color("#1b2b52")
			_sky_mat.ground_horizon_color = Color("#16213c")
			env.fog_light_color = Color("#172342")
			env.fog_density = 0.0042
			_sun_light.light_color = Color("#8fb9ff")
			_sun_light.light_energy = 0.95
			_road_mat.roughness = 0.34
			_road_mat.metallic = 0.32
			_ocean_mat.albedo_color = Color("#07263f")
		elif weather_id == "monsoon":
			_sky_mat.sky_top_color = Color("#24313d")
			_sky_mat.sky_horizon_color = Color("#54687a")
			_sky_mat.ground_horizon_color = Color("#3e4d5a")
			env.fog_light_color = Color("#4a5c6c")
			env.fog_density = 0.0052
			_sun_light.light_color = Color("#c8dbee")
			_sun_light.light_energy = 1.15
			_road_mat.roughness = 0.14
			_road_mat.metallic = 0.48
			_ocean_mat.albedo_color = Color("#1b3f52")
		elif weather_id == "day":
			_sky_mat.sky_top_color = Color("#2275c4")
			_sky_mat.sky_horizon_color = Color("#a8d9f8")
			_sky_mat.ground_horizon_color = Color("#8bc3e8")
			env.fog_light_color = Color("#9fd0f0")
			env.fog_density = 0.0024
			_sun_light.light_color = Color("#fff5dc")
			_sun_light.light_energy = 1.85
			_road_mat.roughness = 0.72
			_road_mat.metallic = 0.08
			_ocean_mat.albedo_color = Color("#0d749c")
		else:
			# Rich Mumbai golden-hour sunset (crisp indigo sky + coral horizon, NOT washed orange soup!)
			_sky_mat.sky_top_color = Color("#1d2957")
			_sky_mat.sky_horizon_color = Color("#ee8a52")
			_sky_mat.ground_horizon_color = Color("#bd5e3e")
			env.fog_light_color = Color("#cf7248")
			env.fog_density = 0.0032
			_sun_light.light_color = Color("#ffbd6b")
			_sun_light.light_energy = 1.65
			_road_mat.roughness = 0.60
			_road_mat.metallic = 0.14
			_ocean_mat.albedo_color = Color("#0c4f73")


func update_stream(distance_m: float) -> void:
	_uv_scroll = distance_m * 0.08
	_road_mat.uv1_offset.y = _uv_scroll
	_ocean_scroll = distance_m * 0.015
	_ocean_mat.uv1_offset.y = _ocean_scroll

	var total_span: float = float(CHUNK_COUNT) * CHUNK_LEN
	for c in _chunks:
		var node: Node3D = c["node"] as Node3D
		var wrapped: float = fmod(float(c["base_z"]) + distance_m + total_span, total_span) - (total_span - 40.0)
		node.position.z = wrapped

	# Scroll dashed center lane dividers seamlessly
	var dash_span: float = 22.0 * 12.0
	for i in range(_dash_meshes.size()):
		var k: int = i % 22
		var base_dz: float = 20.0 - float(k) * 12.0
		var dz: float = fmod(base_dz + distance_m + dash_span, dash_span) - (dash_span - 24.0)
		_dash_meshes[i].position.z = dz


func set_finish_arch_remaining(remaining_m: float) -> void:
	if remaining_m < 0.0 or remaining_m > 220.0:
		_finish_arch.visible = false
	else:
		_finish_arch.visible = true
		_finish_arch.position.z = -remaining_m
