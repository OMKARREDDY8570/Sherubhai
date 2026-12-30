class_name WorldStreamer
extends Node3D

# Vibrant Subway Surfers-inspired Indian world streamer with dense colorful props on BOTH sides
# of every biome (no blank flat deserts!), overhead gantry arches, red/white racing curbs,
# and single-texture baked skyscraper windows to stay cool at 60 FPS on mobile GPUs.

const CHUNK_LEN: float = 40.0
const CHUNK_COUNT: int = 7

var _road_mat: StandardMaterial3D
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


func _build_tower_window_texture() -> ImageTexture:
	var w: int = 128
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	img.fill(Color("#1e3054"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	var rows: int = 16
	var cols: int = 8
	var cell_w: int = int(float(w) / float(cols))
	var cell_h: int = int(float(h) / float(rows))
	for ry in range(rows):
		for cx in range(cols):
			var roll: float = rng.randf()
			var pane_col: Color = Color("#2f4a73")
			if roll > 0.56:
				pane_col = Color("#ffdc6e") if rng.randf() < 0.70 else Color("#8ee6ff")
			elif roll > 0.42:
				pane_col = Color("#7392b8")
			for py in range(ry * cell_h + 3, (ry + 1) * cell_h - 3):
				for px in range(cx * cell_w + 3, (cx + 1) * cell_w - 3):
					img.set_pixel(px, py, pane_col)
	return ImageTexture.create_from_image(img)


func setup(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun_light = sun
	_world_env = env

	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color("#1e78d6")
	_sky_mat.sky_horizon_color = Color("#ffd07d")
	_sky_mat.ground_bottom_color = Color("#1c3352")
	_sky_mat.ground_horizon_color = Color("#e39362")
	_sky_mat.sun_angle_max = 22.0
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
	_road_mat.albedo_color = Color("#6f798c")
	_road_mat.roughness = 0.65
	_road_mat.metallic = 0.08
	_road_mat.uv1_scale = Vector3(2.0, 26.0, 1.0)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(GameData.ROAD_HALF_WIDTH * 2.0, 320.0)
	road.mesh = road_mesh
	road.material_override = _road_mat
	road.position = Vector3(0.0, 0.0, -110.0)
	add_child(road)

	# Bold gold edge lines + vibrant red/white racing curbs (Subway Surfers / arcade road pop!)
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#ffd43b")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#8f6200")
	var curb_red := StandardMaterial3D.new()
	curb_red.albedo_color = Color("#ef4444")
	var curb_white := StandardMaterial3D.new()
	curb_white.albedo_color = Color("#f8fafc")
	var sidewalk_mat := StandardMaterial3D.new()
	sidewalk_mat.albedo_color = Color("#c8c2b4")
	sidewalk_mat.roughness = 0.85

	for side_s in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.20, 0.03, 320.0)
		edge.mesh = em
		edge.material_override = edge_mat
		edge.position = Vector3(float(side_s) * (GameData.ROAD_HALF_WIDTH - 0.24), 0.02, -110.0)
		add_child(edge)

		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(3.2, 0.26, 320.0)
		sw.mesh = swm
		sw.material_override = sidewalk_mat
		sw.position = Vector3(float(side_s) * (GameData.ROAD_HALF_WIDTH + 1.8), 0.13, -110.0)
		add_child(sw)

	# Subtle crisp dashed lane markers
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color("#f2f4f8")
	dash_mat.roughness = 0.65
	var shared_dash := BoxMesh.new()
	shared_dash.size = Vector3(0.14, 0.02, 2.8)
	for lane_div in [-1.8, 1.8]:
		for k in range(22):
			var d := MeshInstance3D.new()
			d.mesh = shared_dash
			d.material_override = dash_mat
			d.position = Vector3(float(lane_div), 0.018, 20.0 - float(k) * 12.0)
			add_child(d)
			_dash_meshes.append(d)

	# Low promenade seawall parapet on left (visible when ocean is active)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#f0e8d6")
	wall_mat.roughness = 0.8
	_seawall = MeshInstance3D.new()
	var wlm := BoxMesh.new()
	wlm.size = Vector3(0.58, 0.92, 320.0)
	_seawall.mesh = wlm
	_seawall.material_override = wall_mat
	_seawall.position = Vector3(-GameData.ROAD_HALF_WIDTH - 3.3, 0.46, -110.0)
	add_child(_seawall)

	# Ground planes (left plane hidden when ocean is visible!)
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

	# Vibrant turquoise-blue ocean (Mumbai / Goa)
	_ocean_mat = StandardMaterial3D.new()
	_ocean_mat.albedo_color = Color("#0ea5e9")
	_ocean_mat.roughness = 0.16
	_ocean_mat.metallic = 0.35
	_ocean = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(220.0, 340.0)
	_ocean.mesh = om
	_ocean.material_override = _ocean_mat
	_ocean.position = Vector3(-GameData.ROAD_HALF_WIDTH - 113.0, -0.18, -110.0)
	add_child(_ocean)

	# Shared materials
	var bld_mat := StandardMaterial3D.new()
	bld_mat.albedo_texture = tower_tex
	bld_mat.emission_enabled = true
	bld_mat.emission_texture = tower_tex
	bld_mat.emission_energy_multiplier = 0.78
	bld_mat.roughness = 0.30
	bld_mat.metallic = 0.35

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#ffc928")
	gold_mat.metallic = 0.88
	gold_mat.roughness = 0.2
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#8f5e00")

	var sandstone_mat := StandardMaterial3D.new()
	sandstone_mat.albedo_texture = sandstone_tex
	sandstone_mat.roughness = 0.84

	var awning_colors: Array[Color] = [Color("#f97316"), Color("#ec4899"), Color("#0ea5e9"), Color("#eab308"), Color("#22c55e")]
	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#4c6478")
	rock_mat.roughness = 0.90
	var pine_mat := StandardMaterial3D.new()
	pine_mat.albedo_color = Color("#166534")
	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#8c5e35")
	var palm_trunk := StandardMaterial3D.new()
	palm_trunk.albedo_color = Color("#7c4f28")
	var palm_leaf := StandardMaterial3D.new()
	palm_leaf.albedo_color = Color("#16a34a")
	palm_leaf.roughness = 0.58
	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#1e293b")
	pole_mat.metallic = 0.65
	var lamp_bulb := StandardMaterial3D.new()
	lamp_bulb.albedo_color = Color("#fff5c4")
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color("#ffc107")
	lamp_bulb.emission_energy_multiplier = 2.6

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.08
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 6.6
	var palm_trunk_mesh := CylinderMesh.new()
	palm_trunk_mesh.top_radius = 0.14
	palm_trunk_mesh.bottom_radius = 0.27
	palm_trunk_mesh.height = 7.0
	var palm_frond_mesh := BoxMesh.new()
	palm_frond_mesh.size = Vector3(0.62, 0.08, 3.6)

	var curb_seg_mesh := BoxMesh.new()
	curb_seg_mesh.size = Vector3(0.45, 0.28, 4.0)

	for i in range(CHUNK_COUNT):
		var root := Node3D.new()
		var base_z: float = 28.0 - float(i) * CHUNK_LEN
		root.position.z = base_z
		add_child(root)

		# Alternating Red/White racing rumble curbs along BOTH road edges
		for k in range(10):
			var cm_mat: StandardMaterial3D = curb_red if k % 2 == 0 else curb_white
			for side_s in [-1.0, 1.0]:
				var cs := MeshInstance3D.new()
				cs.mesh = curb_seg_mesh
				cs.material_override = cm_mat
				cs.position = Vector3(float(side_s) * (GameData.ROAD_HALF_WIDTH + 0.18), 0.14, -2.0 - float(k) * 4.0)
				root.add_child(cs)

		# Streetlamps on both sides
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 1.55), 3.3, -10.0 if float(side) < 0.0 else -25.0)
			root.add_child(pole)
			var bulb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.95, 0.18, 0.30)
			bulb.mesh = bm
			bulb.material_override = lamp_bulb
			bulb.position = Vector3(-float(side) * 0.52, 3.25, 0.0)
			pole.add_child(bulb)

		# Overhead Subway Surfers-style Highway Gantry Arch every other chunk!
		if i % 2 == 0:
			var arch := Node3D.new()
			arch.position = Vector3(0.0, 0.0, -20.0)
			for side in [-1.0, 1.0]:
				var col := MeshInstance3D.new()
				var clm := BoxMesh.new()
				clm.size = Vector3(0.55, 7.6, 0.55)
				col.mesh = clm
				col.material_override = pole_mat
				col.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 1.6), 3.8, 0.0)
				arch.add_child(col)
			var beam := MeshInstance3D.new()
			var bmm := BoxMesh.new()
			bmm.size = Vector3(GameData.ROAD_HALF_WIDTH * 2.0 + 3.8, 1.05, 0.45)
			beam.mesh = bmm
			var bmat := StandardMaterial3D.new()
			bmat.albedo_color = awning_colors[i % awning_colors.size()]
			bmat.emission_enabled = true
			bmat.emission = awning_colors[i % awning_colors.size()] * 0.4
			beam.material_override = bmat
			beam.position = Vector3(0.0, 7.2, 0.0)
			arch.add_child(beam)
			root.add_child(arch)

		# 1. MUMBAI SKYLINE
		var city_grp := Node3D.new()
		var h1: float = 24.0 + float(i % 4) * 9.0
		var tower := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(11.0, h1, 14.0)
		tower.mesh = tm
		tower.material_override = bld_mat
		tower.position = Vector3(GameData.ROAD_HALF_WIDTH + 13.0, h1 * 0.5, -13.0)
		city_grp.add_child(tower)
		var crown := MeshInstance3D.new()
		var cr := BoxMesh.new()
		cr.size = Vector3(11.8, 0.9, 14.8)
		crown.mesh = cr
		crown.material_override = gold_mat
		crown.position = Vector3(0.0, h1 * 0.5 + 0.45, 0.0)
		tower.add_child(crown)
		var h2: float = 17.0 + float((i + 2) % 3) * 10.0
		var tower2 := MeshInstance3D.new()
		var tm2 := BoxMesh.new()
		tm2.size = Vector3(10.0, h2, 13.0)
		tower2.mesh = tm2
		tower2.material_override = bld_mat
		tower2.position = Vector3(GameData.ROAD_HALF_WIDTH + 14.5, h2 * 0.5, -31.0)
		city_grp.add_child(tower2)
		root.add_child(city_grp)

		# 2. LUSH PALM TREES (left for Mumbai/Goa, BOTH sides for Goa!)
		var palm_grp := Node3D.new()
		for pz in [-8.0, -28.0]:
			var palm := Node3D.new()
			palm.position = Vector3(-GameData.ROAD_HALF_WIDTH - 2.3, 0.0, float(pz))
			var trunk := MeshInstance3D.new()
			trunk.mesh = palm_trunk_mesh
			trunk.material_override = palm_trunk
			trunk.position.y = 3.5
			trunk.rotation_degrees.z = -5.0
			palm.add_child(trunk)
			for f in range(8):
				var leaf := MeshInstance3D.new()
				leaf.mesh = palm_frond_mesh
				leaf.material_override = palm_leaf
				leaf.position = Vector3(0.32, 6.8, 0.0)
				leaf.rotation = Vector3(0.45, float(f) * TAU / 8.0, 0.0)
				palm.add_child(leaf)
			palm_grp.add_child(palm)
		root.add_child(palm_grp)

		# 3. GOA COLORFUL BEACH SHACKS, STRIPED UMBRELLAS & RIGHT PALMS (NO EMPTY SAND!)
		var goa_grp := Node3D.new()
		for bz in [-10.0, -28.0]:
			var shack := Node3D.new()
			shack.position = Vector3(GameData.ROAD_HALF_WIDTH + 8.5, 0.0, float(bz))
			var walls := MeshInstance3D.new()
			var wbm := BoxMesh.new()
			wbm.size = Vector3(6.2, 4.4, 7.6)
			walls.mesh = wbm
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color("#fff3d6")
			walls.material_override = wmat
			walls.position.y = 2.2
			shack.add_child(walls)
			var roof_b := MeshInstance3D.new()
			var rbm := BoxMesh.new()
			rbm.size = Vector3(7.4, 1.4, 8.8)
			roof_b.mesh = rbm
			var rfmat := StandardMaterial3D.new()
			rfmat.albedo_color = awning_colors[(i + (0 if bz < -20.0 else 2)) % awning_colors.size()]
			roof_b.material_override = rfmat
			roof_b.position.y = 4.9
			shack.add_child(roof_b)
			goa_grp.add_child(shack)

			# Colorful beach umbrella right beside the sidewalk!
			var umb := Node3D.new()
			umb.position = Vector3(GameData.ROAD_HALF_WIDTH + 4.3, 0.0, float(bz) + 4.2)
			var upole := MeshInstance3D.new()
			var upm := CylinderMesh.new()
			upm.top_radius = 0.06
			upm.bottom_radius = 0.07
			upm.height = 3.2
			upole.mesh = upm
			upole.material_override = wood_mat
			upole.position.y = 1.6
			umb.add_child(upole)
			var canopy := MeshInstance3D.new()
			var cnm := CylinderMesh.new()
			cnm.top_radius = 0.15
			cnm.bottom_radius = 2.2
			cnm.height = 0.85
			cnm.radial_segments = 8
			canopy.mesh = cnm
			var ucol: Color = awning_colors[(i + 1) % awning_colors.size()]
			var umat := StandardMaterial3D.new()
			umat.albedo_color = ucol
			canopy.material_override = umat
			canopy.position.y = 3.2
			umb.add_child(canopy)
			goa_grp.add_child(umb)
		goa_grp.visible = false
		root.add_child(goa_grp)

		# 4. JAIPUR COLORFUL BAZAAR STREET (BOTH sides + fabric awnings!)
		var bazaar_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var shop := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(8.5, 9.8, 13.0)
			shop.mesh = sm
			shop.material_override = sandstone_mat
			shop.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 8.8), 4.9, -20.0)
			bazaar_grp.add_child(shop)
			var awning := MeshInstance3D.new()
			var awm := BoxMesh.new()
			awm.size = Vector3(3.4, 0.35, 11.8)
			awning.mesh = awm
			var amat := StandardMaterial3D.new()
			amat.albedo_color = awning_colors[(i + (1 if float(side) > 0.0 else 0)) % awning_colors.size()]
			awning.material_override = amat
			awning.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 3.6), 3.6, -20.0)
			awning.rotation_degrees.z = -18.0 if float(side) > 0.0 else 18.0
			bazaar_grp.add_child(awning)
		bazaar_grp.visible = false
		root.add_child(bazaar_grp)

		# 5. HIMALAYAN PEAKS + PINES
		var mountain_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var peak := MeshInstance3D.new()
			var pkm := CylinderMesh.new()
			pkm.top_radius = 0.25
			pkm.bottom_radius = 14.0
			pkm.height = 30.0
			peak.mesh = pkm
			peak.material_override = rock_mat
			peak.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 17.5), 15.0, -20.0)
			mountain_grp.add_child(peak)
			var pine := MeshInstance3D.new()
			var pim := CylinderMesh.new()
			pim.top_radius = 0.1
			pim.bottom_radius = 2.0
			pim.height = 6.5
			pine.mesh = pim
			pine.material_override = pine_mat
			pine.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 4.4), 3.6, -12.0)
			mountain_grp.add_child(pine)
		mountain_grp.visible = false
		root.add_child(mountain_grp)

		_chunks.append({
			"node": root,
			"base_z": base_z,
			"city": city_grp,
			"palm": palm_grp,
			"goa": goa_grp,
			"bazaar": bazaar_grp,
			"mountain": mountain_grp,
		})

	# Grand Finish Arch for Street Race
	_finish_arch = Node3D.new()
	var banner := MeshInstance3D.new()
	var bnm := BoxMesh.new()
	bnm.size = Vector3(GameData.ROAD_HALF_WIDTH * 2.0 + 3.6, 1.8, 0.8)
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
	_ground_left.visible = not has_ocean

	for c in _chunks:
		(c["city"] as Node3D).visible = (biome_id == "mumbai_marine")
		(c["palm"] as Node3D).visible = (biome_id == "mumbai_marine" or biome_id == "goa_beach")
		(c["goa"] as Node3D).visible = (biome_id == "goa_beach" or biome_id == "thar_desert")
		(c["bazaar"] as Node3D).visible = (biome_id == "jaipur_bazaar")
		(c["mountain"] as Node3D).visible = (biome_id == "himalayan_pass")

	if _world_env and _world_env.environment:
		var env: Environment = _world_env.environment
		if weather_id == "night":
			_sky_mat.sky_top_color = Color("#0c1438")
			_sky_mat.sky_horizon_color = Color("#2b4280")
			_sky_mat.ground_horizon_color = Color("#1d2f5e")
			env.fog_light_color = Color("#1e3161")
			env.fog_density = 0.0028
			_sun_light.light_color = Color("#9cc4ff")
			_sun_light.light_energy = 1.15
			_road_mat.roughness = 0.34
			_road_mat.metallic = 0.25
			_ocean_mat.albedo_color = Color("#0c3d6b")
		elif weather_id == "monsoon":
			_sky_mat.sky_top_color = Color("#2f688a")
			_sky_mat.sky_horizon_color = Color("#7db4d1")
			_sky_mat.ground_horizon_color = Color("#578ba6")
			env.fog_light_color = Color("#6ba3bf")
			env.fog_density = 0.0032
			_sun_light.light_color = Color("#e3f2ff")
			_sun_light.light_energy = 1.45
			_road_mat.roughness = 0.16
			_road_mat.metallic = 0.42
			_ocean_mat.albedo_color = Color("#10749c")
		elif weather_id == "day":
			_sky_mat.sky_top_color = Color("#0284c7")
			_sky_mat.sky_horizon_color = Color("#99e1ff")
			_sky_mat.ground_horizon_color = Color("#7dd3fc")
			env.fog_light_color = Color("#8fd8fa")
			env.fog_density = 0.0018
			_sun_light.light_color = Color("#fff8e1")
			_sun_light.light_energy = 1.95
			_road_mat.roughness = 0.68
			_road_mat.metallic = 0.08
			_ocean_mat.albedo_color = Color("#06b6d4")
		else:
			# Vibrant Subway Surfers Golden Sunset (blue zenith + sunny amber horizon!)
			_sky_mat.sky_top_color = Color("#1d4ed8")
			_sky_mat.sky_horizon_color = Color("#ffb35c")
			_sky_mat.ground_horizon_color = Color("#f58549")
			env.fog_light_color = Color("#f09a60")
			env.fog_density = 0.0020
			_sun_light.light_color = Color("#ffd085")
			_sun_light.light_energy = 1.85
			_road_mat.roughness = 0.56
			_road_mat.metallic = 0.12
			_ocean_mat.albedo_color = Color("#0284c7")


func update_stream(distance_m: float) -> void:
	_road_mat.uv1_offset.y = distance_m * 0.08
	_ocean_mat.uv1_offset.y = distance_m * 0.015

	var total_span: float = float(CHUNK_COUNT) * CHUNK_LEN
	for c in _chunks:
		var node: Node3D = c["node"] as Node3D
		var wrapped: float = fmod(float(c["base_z"]) + distance_m + total_span, total_span) - (total_span - 40.0)
		node.position.z = wrapped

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
