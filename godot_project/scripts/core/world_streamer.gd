class_name WorldStreamer
extends Node3D

# Streams modular Indian highway chunks using our generated seamless PBR textures
# (asphalt_road.jpg, jaipur_sandstone.jpg, goa_sand.jpg) for rock-solid 60 FPS on Android.

const CHUNK_LEN := 40.0
const CHUNK_COUNT := 7

var _road_mat: StandardMaterial3D
var _ground_mat: StandardMaterial3D
var _ocean: MeshInstance3D
var _chunks: Array[Dictionary] = []
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _finish_arch: Node3D
var _uv_scroll: float = 0.0


func setup(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun_light = sun
	_world_env = env

	var asphalt_tex := load("res://assets/textures/asphalt_road.jpg") as Texture2D
	var sandstone_tex := load("res://assets/textures/jaipur_sandstone.jpg") as Texture2D
	var sand_tex := load("res://assets/textures/goa_sand.jpg") as Texture2D

	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_texture = asphalt_tex
	_road_mat.roughness = 0.72
	_road_mat.metallic = 0.08
	_road_mat.uv1_scale = Vector3(2.0, 26.0, 1.0)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(GameData.ROAD_HALF_WIDTH * 2.0, 320.0)
	road.mesh = road_mesh
	road.material_override = _road_mat
	road.position = Vector3(0.0, 0.0, -110.0)
	add_child(road)

	# Painted lane lines elevated slightly (+0.02m) so zero Z-fighting
	var line_mat := StandardMaterial3D.new()
	line_mat.albedo_color = Color("#f2e9d5")
	line_mat.roughness = 0.65
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#e8b338")
	for side_x in [-GameData.ROAD_HALF_WIDTH + 0.35, GameData.ROAD_HALF_WIDTH - 0.35]:
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.22, 0.03, 320.0)
		edge.mesh = em
		edge.material_override = edge_mat
		edge.position = Vector3(side_x, 0.02, -110.0)
		add_child(edge)

	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_texture = sand_tex
	_ground_mat.roughness = 0.92
	_ground_mat.uv1_scale = Vector3(16.0, 28.0, 1.0)

	for sx in [-126.0, 126.0]:
		var g := MeshInstance3D.new()
		var gm := PlaneMesh.new()
		gm.size = Vector2(240.0, 340.0)
		g.mesh = gm
		g.material_override = _ground_mat
		g.position = Vector3(sx, -0.05, -110.0)
		add_child(g)

	# Arabian Sea ocean surface on left side for Mumbai & Goa
	var ocean_mat := StandardMaterial3D.new()
	ocean_mat.albedo_color = Color("#0e5d7a")
	ocean_mat.roughness = 0.16
	ocean_mat.metallic = 0.35
	_ocean = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(180.0, 340.0)
	_ocean.mesh = om
	_ocean.material_override = ocean_mat
	_ocean.position = Vector3(-102.0, -0.25, -110.0)
	add_child(_ocean)

	# Shared chunk materials
	var bld_mat := StandardMaterial3D.new()
	bld_mat.albedo_color = Color("#2b303e")
	bld_mat.roughness = 0.42
	bld_mat.metallic = 0.28

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#e8b63f")
	gold_mat.metallic = 0.85
	gold_mat.roughness = 0.22

	var sandstone_mat := StandardMaterial3D.new()
	sandstone_mat.albedo_texture = sandstone_tex
	sandstone_mat.roughness = 0.85
	sandstone_mat.uv1_scale = Vector3(2.0, 2.0, 1.0)

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#545e66")
	rock_mat.roughness = 0.92

	var palm_trunk := StandardMaterial3D.new()
	palm_trunk.albedo_color = Color("#6b4a2e")
	palm_trunk.roughness = 0.9

	var palm_leaf := StandardMaterial3D.new()
	palm_leaf.albedo_color = Color("#266b36")
	palm_leaf.roughness = 0.72

	var lamp_bulb := StandardMaterial3D.new()
	lamp_bulb.albedo_color = Color("#ffe7a3")
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color("#ffc452")
	lamp_bulb.emission_energy_multiplier = 2.0

	for i in range(CHUNK_COUNT):
		var root := Node3D.new()
		var base_z: float = 28.0 - float(i) * CHUNK_LEN
		root.position.z = base_z
		add_child(root)

		# Streetlamps
		for side in [-1.0, 1.0]:
			var pole := MeshInstance3D.new()
			var pm := CylinderMesh.new()
			pm.top_radius = 0.08
			pm.bottom_radius = 0.12
			pm.height = 6.8
			pole.mesh = pm
			pole.position = Vector3(side * (GameData.ROAD_HALF_WIDTH + 1.1), 3.4, -10.0 * (1.0 if side < 0 else 2.5))
			root.add_child(pole)

			var bulb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.55, 0.18, 0.3)
			bulb.mesh = bm
			bulb.material_override = lamp_bulb
			bulb.position = Vector3(-side * 0.9, 3.3, 0.0)
			pole.add_child(bulb)

		# Mumbai City Towers
		var city_grp := Node3D.new()
		var h1: float = 20.0 + float(i % 4) * 9.0
		var tower := MeshInstance3D.new()
		var tm := BoxMesh.new()
		tm.size = Vector3(11.0, h1, 14.0)
		tower.mesh = tm
		tower.material_override = bld_mat
		tower.position = Vector3(GameData.ROAD_HALF_WIDTH + 14.0, h1 * 0.5, -18.0)
		city_grp.add_child(tower)
		var crown := MeshInstance3D.new()
		var cm := BoxMesh.new()
		cm.size = Vector3(11.5, 0.9, 14.5)
		crown.mesh = cm
		crown.material_override = gold_mat
		crown.position = Vector3(0.0, h1 * 0.5 + 0.45, 0.0)
		tower.add_child(crown)
		root.add_child(city_grp)

		# Palms
		var palm_grp := Node3D.new()
		for pz in [-8.0, -28.0]:
			var palm := Node3D.new()
			palm.position = Vector3(-GameData.ROAD_HALF_WIDTH - 3.2, 0.0, pz)
			var trunk := MeshInstance3D.new()
			var trm := CylinderMesh.new()
			trm.top_radius = 0.15
			trm.bottom_radius = 0.28
			trm.height = 6.2
			trunk.mesh = trm
			trunk.material_override = palm_trunk
			trunk.position.y = 3.1
			palm.add_child(trunk)
			for f in range(5):
				var leaf := MeshInstance3D.new()
				var lm := BoxMesh.new()
				lm.size = Vector3(0.45, 0.08, 2.8)
				leaf.mesh = lm
				leaf.material_override = palm_leaf
				leaf.position = Vector3(0.0, 6.1, 0.0)
				leaf.rotation = Vector3(0.35, float(f) * TAU / 5.0, 0.0)
				palm.add_child(leaf)
			palm_grp.add_child(palm)
		root.add_child(palm_grp)

		# Jaipur Sandstone Bazaar
		var bazaar_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var shop := MeshInstance3D.new()
			var sm := BoxMesh.new()
			sm.size = Vector3(8.5, 8.2, 12.0)
			shop.mesh = sm
			shop.material_override = sandstone_mat
			shop.position = Vector3(side * (GameData.ROAD_HALF_WIDTH + 9.5), 4.1, -20.0)
			bazaar_grp.add_child(shop)
		bazaar_grp.visible = false
		root.add_child(bazaar_grp)

		# Himalayan Mountains
		var mountain_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var peak := MeshInstance3D.new()
			var pkm := CylinderMesh.new()
			pkm.top_radius = 0.2
			pkm.bottom_radius = 12.0
			pkm.height = 28.0
			peak.mesh = pkm
			peak.material_override = rock_mat
			peak.position = Vector3(side * (GameData.ROAD_HALF_WIDTH + 18.0), 14.0, -20.0)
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
	_ground_mat.albedo_color = b["ground"]
	_ocean.visible = bool(b["has_ocean"])

	for c in _chunks:
		c["city"].visible = (biome_id == "mumbai_marine")
		c["palm"].visible = (biome_id == "mumbai_marine" or biome_id == "goa_beach")
		c["bazaar"].visible = (biome_id == "jaipur_bazaar")
		c["mountain"].visible = (biome_id == "himalayan_pass")

	if _world_env and _world_env.environment:
		var env := _world_env.environment
		if weather_id == "night":
			env.background_color = Color("#0c1022")
			env.fog_light_color = Color("#11172d")
			env.fog_density = 0.011
			_sun_light.light_color = Color("#88b4ff")
			_sun_light.light_energy = 0.85
			_road_mat.roughness = 0.36
			_road_mat.metallic = 0.28
		elif weather_id == "monsoon":
			env.background_color = Color("#2e3b47")
			env.fog_light_color = Color("#3a4956")
			env.fog_density = 0.0125
			_sun_light.light_color = Color("#c4d8eb")
			_sun_light.light_energy = 1.05
			_road_mat.roughness = 0.16
			_road_mat.metallic = 0.45
		elif weather_id == "day":
			env.background_color = Color("#6ab4e8")
			env.fog_light_color = Color("#8ec9ed")
			env.fog_density = 0.006
			_sun_light.light_color = Color("#fff4d8")
			_sun_light.light_energy = 1.8
			_road_mat.roughness = 0.75
			_road_mat.metallic = 0.05
		else:
			env.background_color = b["fog"]
			env.fog_light_color = b["fog"]
			env.fog_density = 0.0075
			_sun_light.light_color = Color("#ffb463")
			_sun_light.light_energy = 1.65
			_road_mat.roughness = 0.65
			_road_mat.metallic = 0.1


func update_stream(distance_m: float) -> void:
	_uv_scroll = distance_m * 0.08
	_road_mat.uv1_offset.y = _uv_scroll

	var total_span: float = float(CHUNK_COUNT) * CHUNK_LEN
	for c in _chunks:
		var node: Node3D = c["node"] as Node3D
		var wrapped: float = fmod(float(c["base_z"]) + distance_m + total_span, total_span) - (total_span - 40.0)
		node.position.z = wrapped


func set_finish_arch_remaining(remaining_m: float) -> void:
	if remaining_m < 0.0 or remaining_m > 220.0:
		_finish_arch.visible = false
	else:
		_finish_arch.visible = true
		_finish_arch.position.z = -remaining_m
