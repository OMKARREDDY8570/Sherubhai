class_name WorldStreamer
extends Node3D

# Rich, layered Indian boulevard & highway surroundings for all 5 biomes.
# Designed for crisp mobile visuals (60 FPS on gl_compatibility) with zero blank horizons,
# metallic guardrails, warm glowing streetlamp halos, ocean foam & shimmer bands,
# two-tier skyscrapers, curved coconut palms, Jaipur haveli domes & string lights,
# snow-capped Himalayan peaks, and sculpted Thar Desert dunes & oasis clusters.

const CHUNK_LEN: float = 40.0
const CHUNK_COUNT: int = 7

var _road_mat: StandardMaterial3D
var _ground_left: MeshInstance3D
var _ground_right: MeshInstance3D
var _ground_mat: StandardMaterial3D
var _ocean: MeshInstance3D
var _ocean_mat: StandardMaterial3D
var _ocean_foam: MeshInstance3D
var _ocean_waves: Array[MeshInstance3D] = []
var _seawall: MeshInstance3D
var _sky_mat: ProceduralSkyMaterial
var _chunks: Array[Dictionary] = []
var _dash_meshes: Array[MeshInstance3D] = []
var _sun_light: DirectionalLight3D
var _world_env: WorldEnvironment
var _finish_arch: Node3D
var _horizon_city: Node3D
var _horizon_peaks: Node3D
var _horizon_dunes: Node3D


func _build_tower_window_texture() -> ImageTexture:
	# Sleek high-res 256x512 modern glass-curtain skyscraper facade (no chunky 90s squares!)
	var w: int = 256
	var h: int = 512
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	var rows: int = 34
	var cols: int = 16
	var cell_w: int = int(floor(float(w) / float(cols)))
	var cell_h: int = int(floor(float(h) / float(rows)))

	# Vertical sky-reflection gradient across glass facade
	for py in range(h):
		var vt: float = float(py) / float(h)
		var base_c := Color(
			lerpf(0.06, 0.14, vt),
			lerpf(0.10, 0.21, vt),
			lerpf(0.19, 0.34, vt)
		)
		for px in range(w):
			img.set_pixel(px, py, base_c)

	for ry in range(rows):
		var floor_lit_prob: float = rng.randf()
		var strip_mode: bool = (rng.randf() < 0.28)
		var y0: int = ry * cell_h + 4
		var y1: int = mini(h, (ry + 1) * cell_h - 4)
		for cx in range(cols):
			var roll: float = rng.randf()
			var vt: float = float(ry) / float(rows)
			var pane_col := Color(
				lerpf(0.12, 0.28, vt),
				lerpf(0.20, 0.38, vt),
				lerpf(0.34, 0.54, vt)
			)
			var is_lit: bool = false
			if strip_mode and floor_lit_prob > 0.35 and roll > 0.25:
				is_lit = true
			elif floor_lit_prob > 0.45 and roll > 0.72:
				is_lit = true
			if is_lit:
				var tone: float = rng.randf()
				if tone < 0.52:
					pane_col = Color("#f6d28b")
				elif tone < 0.80:
					pane_col = Color("#9fd8f5")
				else:
					pane_col = Color("#ffd9b8")
			elif roll > 0.52:
				# Subtle diagonal sky sheen pane
				pane_col = pane_col.lightened(0.18)
			var x0: int = cx * cell_w + 2
			var x1: int = mini(w, (cx + 1) * cell_w - 2)
			for py in range(y0, y1):
				var grad_row: float = 0.88 + 0.16 * (1.0 - float(py - y0) / maxf(1.0, float(y1 - y0)))
				var c_draw := Color(
					clampf(pane_col.r * grad_row, 0.0, 1.0),
					clampf(pane_col.g * grad_row, 0.0, 1.0),
					clampf(pane_col.b * grad_row, 0.0, 1.0)
				)
				for px in range(x0, x1):
					img.set_pixel(px, py, c_draw)
	return ImageTexture.create_from_image(img)


func _build_palm(trunk_mat: StandardMaterial3D, leaf_mat: StandardMaterial3D, coconut_mat: StandardMaterial3D, scale_f: float, lean_deg: float) -> Node3D:
	var palm := Node3D.new()
	var seg_h: float = 2.0 * scale_f
	var seg_m := CylinderMesh.new()
	seg_m.top_radius = 0.17 * scale_f
	seg_m.bottom_radius = 0.27 * scale_f
	seg_m.height = seg_h
	seg_m.radial_segments = 10

	var cur_x: float = 0.0
	var cur_y: float = 0.0
	var cur_ang: float = lean_deg * 0.38
	for s in range(4):
		var seg := MeshInstance3D.new()
		seg.mesh = seg_m
		seg.material_override = trunk_mat
		var rad_ang: float = deg_to_rad(cur_ang)
		seg.position = Vector3(cur_x + sin(rad_ang) * seg_h * 0.5, cur_y + cos(rad_ang) * seg_h * 0.5, 0.0)
		seg.rotation_degrees.z = -cur_ang
		var t_sc: float = 1.0 - float(s) * 0.12
		seg.scale = Vector3(t_sc, 1.0, t_sc)
		palm.add_child(seg)
		cur_x += sin(rad_ang) * seg_h * 0.94
		cur_y += cos(rad_ang) * seg_h * 0.94
		cur_ang += lean_deg * 0.42

	# Crown coconuts
	var coco_m := SphereMesh.new()
	coco_m.radius = 0.22 * scale_f
	coco_m.radial_segments = 10
	coco_m.rings = 6
	for k in range(3):
		var ca: float = float(k) * TAU / 3.0
		var coco := MeshInstance3D.new()
		coco.mesh = coco_m
		coco.material_override = coconut_mat
		coco.position = Vector3(cur_x + cos(ca) * 0.24 * scale_f, cur_y - 0.16 * scale_f, sin(ca) * 0.24 * scale_f)
		palm.add_child(coco)

	# Lush wide curved 3-segment drooping palm canopy (10 fronds!)
	var f_base := SphereMesh.new()
	f_base.radius = 0.42 * scale_f
	f_base.height = 0.14 * scale_f
	f_base.radial_segments = 8
	f_base.rings = 4
	for f in range(10):
		var yaw: float = float(f) * TAU / 10.0 + (0.15 if f % 2 == 1 else 0.0)
		var arm := Node3D.new()
		arm.position = Vector3(cur_x, cur_y + 0.05 * scale_f, 0.0)
		arm.rotation.y = yaw
		var high_row: bool = (f % 2 == 0)

		var seg1 := MeshInstance3D.new()
		seg1.mesh = f_base
		seg1.material_override = leaf_mat
		seg1.scale = Vector3(1.15, 1.0, 2.55)
		seg1.position = Vector3(0.0, (0.34 if high_row else 0.10) * scale_f, 0.92 * scale_f)
		seg1.rotation_degrees.x = -24.0 if high_row else -6.0
		arm.add_child(seg1)

		var seg2 := MeshInstance3D.new()
		seg2.mesh = f_base
		seg2.material_override = leaf_mat
		seg2.scale = Vector3(1.32, 0.9, 2.85)
		seg2.position = Vector3(0.0, (0.36 if high_row else -0.14) * scale_f, 2.28 * scale_f)
		seg2.rotation_degrees.x = 12.0 if high_row else 28.0
		arm.add_child(seg2)

		var seg3 := MeshInstance3D.new()
		seg3.mesh = f_base
		seg3.material_override = leaf_mat
		seg3.scale = Vector3(0.75, 0.7, 2.35)
		seg3.position = Vector3(0.0, (-0.18 if high_row else -0.82) * scale_f, 3.45 * scale_f)
		seg3.rotation_degrees.x = 46.0 if high_row else 58.0
		arm.add_child(seg3)
		palm.add_child(arm)
	return palm


func _build_pine(trunk_mat: StandardMaterial3D, needle_mat: StandardMaterial3D, scale_f: float) -> Node3D:
	var p := Node3D.new()
	var tr := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.14 * scale_f
	tm.bottom_radius = 0.24 * scale_f
	tm.height = 2.6 * scale_f
	tr.mesh = tm
	tr.material_override = trunk_mat
	tr.position.y = 1.3 * scale_f
	p.add_child(tr)

	for tier in range(3):
		var foliage := MeshInstance3D.new()
		var fm := CylinderMesh.new()
		fm.top_radius = 0.08 * scale_f
		fm.bottom_radius = (2.3 - float(tier) * 0.55) * scale_f
		fm.height = (3.4 - float(tier) * 0.5) * scale_f
		fm.radial_segments = 7
		foliage.mesh = fm
		foliage.material_override = needle_mat
		foliage.position.y = (3.2 + float(tier) * 1.9) * scale_f
		p.add_child(foliage)
	return p


func setup(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun_light = sun
	_world_env = env

	_sky_mat = ProceduralSkyMaterial.new()
	_sky_mat.sky_top_color = Color("#1e40af")
	_sky_mat.sky_horizon_color = Color("#ffb35c")
	_sky_mat.ground_bottom_color = Color("#172554")
	_sky_mat.ground_horizon_color = Color("#f59e5b")
	_sky_mat.sun_angle_max = 26.0
	var sky := Sky.new()
	sky.sky_material = _sky_mat
	if _world_env and _world_env.environment:
		_world_env.environment.background_mode = Environment.BG_SKY
		_world_env.environment.sky = sky

	var sandstone_tex: Texture2D = load("res://assets/textures/jaipur_sandstone.jpg") as Texture2D
	var sand_tex: Texture2D = load("res://assets/textures/goa_sand.jpg") as Texture2D
	var tower_tex: ImageTexture = _build_tower_window_texture()
	var asphalt_tex: ImageTexture = _build_wet_asphalt_texture()

	_road_mat = StandardMaterial3D.new()
	_road_mat.albedo_texture = asphalt_tex
	_road_mat.albedo_color = Color("#b8c4d8")
	_road_mat.roughness = 0.24
	_road_mat.metallic = 0.36
	_road_mat.uv1_scale = Vector3(1.0, 14.0, 1.0)

	var road := MeshInstance3D.new()
	var road_mesh := PlaneMesh.new()
	road_mesh.size = Vector2(GameData.ROAD_HALF_WIDTH * 2.0, 320.0)
	road.mesh = road_mesh
	road.material_override = _road_mat
	road.position = Vector3(0.0, 0.0, -110.0)
	add_child(road)

	# Sleek highway edge lines + metallic guardrails + concrete promenade curbs
	var edge_mat := StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#facc15")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#926500")
	edge_mat.emission_energy_multiplier = 0.85

	var rail_mat := StandardMaterial3D.new()
	rail_mat.albedo_color = Color("#cbd5e1")
	rail_mat.metallic = 0.78
	rail_mat.roughness = 0.28

	var sidewalk_mat := StandardMaterial3D.new()
	sidewalk_mat.albedo_color = Color("#d1cbc0")
	sidewalk_mat.roughness = 0.82

	var curb_dark := StandardMaterial3D.new()
	curb_dark.albedo_color = Color("#dc2626")
	curb_dark.roughness = 0.42
	curb_dark.emission_enabled = true
	curb_dark.emission = Color("#7f1d1d")
	curb_dark.emission_energy_multiplier = 0.25
	var curb_light := StandardMaterial3D.new()
	curb_light.albedo_color = Color("#f8fafc")
	curb_light.roughness = 0.48

	var reflect_mat := StandardMaterial3D.new()
	reflect_mat.albedo_color = Color("#ffb703")
	reflect_mat.emission_enabled = true
	reflect_mat.emission = Color("#ff9f0a")
	reflect_mat.emission_energy_multiplier = 2.6

	for side_s in [-1.0, 1.0]:
		var sx: float = float(side_s)
		var edge := MeshInstance3D.new()
		var em := BoxMesh.new()
		em.size = Vector3(0.18, 0.03, 320.0)
		edge.mesh = em
		edge.material_override = edge_mat
		edge.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH - 0.26), 0.02, -110.0)
		add_child(edge)

		var sw := MeshInstance3D.new()
		var swm := BoxMesh.new()
		swm.size = Vector3(3.4, 0.26, 320.0)
		sw.mesh = swm
		sw.material_override = sidewalk_mat
		sw.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH + 1.9), 0.13, -110.0)
		add_child(sw)

		# Sleek continuous metallic highway guardrail beam
		var rail := MeshInstance3D.new()
		var rm := BoxMesh.new()
		rm.size = Vector3(0.14, 0.22, 320.0)
		rail.mesh = rm
		rail.material_override = rail_mat
		rail.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH + 0.52), 0.68, -110.0)
		add_child(rail)

	# Crisp dashed lane dividers
	var dash_mat := StandardMaterial3D.new()
	dash_mat.albedo_color = Color("#f8fafc")
	dash_mat.roughness = 0.58
	var shared_dash := BoxMesh.new()
	shared_dash.size = Vector3(0.12, 0.02, 2.9)
	for lane_div in [-1.8, 1.8]:
		for k in range(22):
			var d := MeshInstance3D.new()
			d.mesh = shared_dash
			d.material_override = dash_mat
			d.position = Vector3(float(lane_div), 0.018, 20.0 - float(k) * 12.0)
			add_child(d)
			_dash_meshes.append(d)

	# Art Deco promenade seawall parapet on left (visible when ocean is active)
	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = Color("#b2a99c")
	wall_mat.roughness = 0.84
	_seawall = MeshInstance3D.new()
	var wlm := BoxMesh.new()
	wlm.size = Vector3(0.66, 0.96, 320.0)
	_seawall.mesh = wlm
	_seawall.material_override = wall_mat
	_seawall.position = Vector3(-GameData.ROAD_HALF_WIDTH - 3.4, 0.48, -110.0)
	add_child(_seawall)

	# Ground planes (left plane hidden when ocean is visible!)
	_ground_mat = StandardMaterial3D.new()
	_ground_mat.albedo_texture = sand_tex
	_ground_mat.roughness = 0.92
	_ground_mat.uv1_scale = Vector3(16.0, 28.0, 1.0)

	_ground_left = MeshInstance3D.new()
	var gm_l := PlaneMesh.new()
	gm_l.size = Vector2(260.0, 360.0)
	_ground_left.mesh = gm_l
	_ground_left.material_override = _ground_mat
	_ground_left.position = Vector3(-GameData.ROAD_HALF_WIDTH - 133.0, -0.05, -110.0)
	add_child(_ground_left)

	_ground_right = MeshInstance3D.new()
	var gm_r := PlaneMesh.new()
	gm_r.size = Vector2(260.0, 360.0)
	_ground_right.mesh = gm_r
	_ground_right.material_override = _ground_mat
	_ground_right.position = Vector3(GameData.ROAD_HALF_WIDTH + 133.0, -0.05, -110.0)
	add_child(_ground_right)

	# Vibrant ocean + white shoreline foam strip + animated shimmering wave bands
	_ocean_mat = StandardMaterial3D.new()
	_ocean_mat.albedo_color = Color("#0284c7")
	_ocean_mat.roughness = 0.14
	_ocean_mat.metallic = 0.42
	_ocean = MeshInstance3D.new()
	var om := PlaneMesh.new()
	om.size = Vector2(240.0, 360.0)
	_ocean.mesh = om
	_ocean.material_override = _ocean_mat
	_ocean.position = Vector3(-GameData.ROAD_HALF_WIDTH - 123.0, -0.22, -110.0)
	add_child(_ocean)

	var foam_mat := StandardMaterial3D.new()
	foam_mat.albedo_color = Color(0.92, 0.98, 1.0, 0.72)
	foam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	foam_mat.roughness = 0.4
	_ocean_foam = MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(3.6, 340.0)
	_ocean_foam.mesh = fm
	_ocean_foam.material_override = foam_mat
	_ocean_foam.position = Vector3(-GameData.ROAD_HALF_WIDTH - 5.4, -0.18, -110.0)
	add_child(_ocean_foam)

	var wave_mat := StandardMaterial3D.new()
	wave_mat.albedo_color = Color(0.75, 0.95, 1.0, 0.28)
	wave_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var wave_m := BoxMesh.new()
	wave_m.size = Vector3(12.0, 0.04, 1.4)
	for wi in range(12):
		var wv := MeshInstance3D.new()
		wv.mesh = wave_m
		wv.material_override = wave_mat
		var wx: float = -GameData.ROAD_HALF_WIDTH - 16.0 - float(wi % 4) * 14.0
		var wz: float = 10.0 - float(wi) * 22.0
		wv.position = Vector3(wx, -0.16, wz)
		add_child(wv)
		_ocean_waves.append(wv)

	# Shared materials for rich props
	var bld_mat := StandardMaterial3D.new()
	bld_mat.albedo_texture = tower_tex
	bld_mat.emission_enabled = true
	bld_mat.emission_texture = tower_tex
	bld_mat.emission_energy_multiplier = 0.34
	bld_mat.roughness = 0.20
	bld_mat.metallic = 0.62

	var bld_glass := StandardMaterial3D.new()
	bld_glass.albedo_texture = tower_tex
	bld_glass.albedo_color = Color("#8ecae6")
	bld_glass.emission_enabled = true
	bld_glass.emission_texture = tower_tex
	bld_glass.emission_energy_multiplier = 0.26
	bld_glass.roughness = 0.14
	bld_glass.metallic = 0.68

	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color("#f7c948")
	gold_mat.metallic = 0.90
	gold_mat.roughness = 0.18
	gold_mat.emission_enabled = true
	gold_mat.emission = Color("#946200")
	gold_mat.emission_energy_multiplier = 0.9

	var neon_cyan := StandardMaterial3D.new()
	neon_cyan.albedo_color = Color("#67e8f9")
	neon_cyan.emission_enabled = true
	neon_cyan.emission = Color("#06b6d4")
	neon_cyan.emission_energy_multiplier = 2.4

	var neon_amber := StandardMaterial3D.new()
	neon_amber.albedo_color = Color("#fde047")
	neon_amber.emission_enabled = true
	neon_amber.emission = Color("#f59e0b")
	neon_amber.emission_energy_multiplier = 2.6

	var halo_mat := StandardMaterial3D.new()
	halo_mat.albedo_color = Color(1.0, 0.86, 0.52, 0.20)
	halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	halo_mat.emission_enabled = true
	halo_mat.emission = Color("#ffcf6e")
	halo_mat.emission_energy_multiplier = 1.6

	var sandstone_mat := StandardMaterial3D.new()
	sandstone_mat.albedo_texture = sandstone_tex
	sandstone_mat.roughness = 0.84

	var dune_mat := StandardMaterial3D.new()
	dune_mat.albedo_color = Color("#e0a156")
	dune_mat.roughness = 0.94

	var mesa_mat := StandardMaterial3D.new()
	mesa_mat.albedo_color = Color("#b56a3b")
	mesa_mat.roughness = 0.92

	var rock_mat := StandardMaterial3D.new()
	rock_mat.albedo_color = Color("#4a6075")
	rock_mat.roughness = 0.90

	var snow_mat := StandardMaterial3D.new()
	snow_mat.albedo_color = Color("#f1f5f9")
	snow_mat.roughness = 0.65

	var pine_mat := StandardMaterial3D.new()
	pine_mat.albedo_color = Color("#14532d")
	pine_mat.roughness = 0.78

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color("#85552c")
	wood_mat.roughness = 0.88

	var palm_trunk := StandardMaterial3D.new()
	palm_trunk.albedo_color = Color("#7a4c26")
	palm_trunk.roughness = 0.86

	var palm_leaf := StandardMaterial3D.new()
	palm_leaf.albedo_color = Color("#15803d")
	palm_leaf.roughness = 0.54

	var coco_mat := StandardMaterial3D.new()
	coco_mat.albedo_color = Color("#4a2d13")
	coco_mat.roughness = 0.85

	var pole_mat := StandardMaterial3D.new()
	pole_mat.albedo_color = Color("#1e293b")
	pole_mat.metallic = 0.74
	pole_mat.roughness = 0.32

	var lamp_bulb := StandardMaterial3D.new()
	lamp_bulb.albedo_color = Color("#fffbeb")
	lamp_bulb.emission_enabled = true
	lamp_bulb.emission = Color("#fbbf24")
	lamp_bulb.emission_energy_multiplier = 3.2

	var awning_colors: Array[Color] = [
		Color("#f97316"),
		Color("#ec4899"),
		Color("#0ea5e9"),
		Color("#eab308"),
		Color("#10b981"),
	]
	var banner_colors: Array[Color] = [
		Color("#0ea5e9"),
		Color("#f59e0b"),
		Color("#ec4899"),
		Color("#10b981"),
	]

	var pole_mesh := CylinderMesh.new()
	pole_mesh.top_radius = 0.065
	pole_mesh.bottom_radius = 0.13
	pole_mesh.height = 7.0
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.5, 0.10, 0.12)
	var bulb_mesh := BoxMesh.new()
	bulb_mesh.size = Vector3(0.68, 0.12, 0.24)
	var halo_mesh := SphereMesh.new()
	halo_mesh.radius = 0.78
	halo_mesh.radial_segments = 10
	halo_mesh.rings = 6

	var curb_seg_mesh := BoxMesh.new()
	curb_seg_mesh.size = Vector3(0.36, 0.26, 4.0)
	var post_mesh := BoxMesh.new()
	post_mesh.size = Vector3(0.14, 0.72, 0.14)
	var ref_mesh := BoxMesh.new()
	ref_mesh.size = Vector3(0.18, 0.14, 0.18)

	# Build distant horizon silhouettes so the sky/ground seam always looks epic!
	_build_horizon_backdrops(bld_mat, rock_mat, snow_mat, dune_mat, mesa_mat)

	for i in range(CHUNK_COUNT):
		var root := Node3D.new()
		var base_z: float = 28.0 - float(i) * CHUNK_LEN
		root.position.z = base_z
		add_child(root)

		# Refined alternating slate/white curbs + reflective guardrail posts
		for k in range(10):
			var cm_mat: StandardMaterial3D = curb_dark if k % 2 == 0 else curb_light
			for side_s in [-1.0, 1.0]:
				var sx: float = float(side_s)
				var cs := MeshInstance3D.new()
				cs.mesh = curb_seg_mesh
				cs.material_override = cm_mat
				cs.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH + 0.16), 0.13, -2.0 - float(k) * 4.0)
				root.add_child(cs)
				if k % 2 == 0:
					var gpost := MeshInstance3D.new()
					gpost.mesh = post_mesh
					gpost.material_override = pole_mat
					gpost.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH + 0.56), 0.36, -2.0 - float(k) * 4.0)
					root.add_child(gpost)
					if k % 4 == 0:
						var rf := MeshInstance3D.new()
						rf.mesh = ref_mesh
						rf.material_override = reflect_mat
						rf.position = Vector3(sx * (GameData.ROAD_HALF_WIDTH + 0.44), 0.72, -2.0 - float(k) * 4.0)
						root.add_child(rf)

		# Modern arched streetlamps + GRID Legends tall racing banners + sponsor barrier boards
		var banner_mats: Array[StandardMaterial3D] = []
		for b_hex in ["#e11d48", "#2563eb", "#f59e0b", "#10b981"]:
			var bm := StandardMaterial3D.new()
			bm.albedo_color = Color(b_hex)
			bm.roughness = 0.36
			bm.emission_enabled = true
			bm.emission = Color(b_hex)
			bm.emission_energy_multiplier = 0.32
			banner_mats.append(bm)

		var sponsor_mesh := BoxMesh.new()
		sponsor_mesh.size = Vector3(0.18, 0.56, 7.6)
		var vflag_mesh := BoxMesh.new()
		vflag_mesh.size = Vector3(0.08, 4.4, 0.92)
		var flag_pole_m := CylinderMesh.new()
		flag_pole_m.top_radius = 0.055
		flag_pole_m.bottom_radius = 0.075
		flag_pole_m.height = 6.2

		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var lz: float = -10.0 if s_f < 0.0 else -28.0
			var pole := MeshInstance3D.new()
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 1.65), 3.5, lz)
			root.add_child(pole)
			var arm := MeshInstance3D.new()
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(-s_f * 0.68, 3.45, 0.0)
			arm.rotation_degrees.z = s_f * 12.0
			pole.add_child(arm)
			var bulb := MeshInstance3D.new()
			bulb.mesh = bulb_mesh
			bulb.material_override = lamp_bulb
			bulb.position = Vector3(-s_f * 1.25, 3.58, 0.0)
			pole.add_child(bulb)
			var halo := MeshInstance3D.new()
			halo.mesh = halo_mesh
			halo.material_override = halo_mat
			halo.position = Vector3(-s_f * 1.25, 3.45, 0.0)
			pole.add_child(halo)

			# Tall vertical motorsport festival flags on both sides
			for fi in range(2):
				var fz: float = -6.0 - float(fi) * 20.0
				var fp := MeshInstance3D.new()
				fp.mesh = flag_pole_m
				fp.material_override = pole_mat
				fp.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 1.15), 3.1, fz)
				root.add_child(fp)
				var vf := MeshInstance3D.new()
				vf.mesh = vflag_mesh
				vf.material_override = banner_mats[(i + fi + (0 if s_f < 0.0 else 2)) % banner_mats.size()]
				vf.position = Vector3(-s_f * 0.48, 0.95, 0.0)
				vf.rotation_degrees.y = s_f * 10.0
				fp.add_child(vf)

			# Vivid motorsport sponsor boards along trackside barriers
			for si in range(3):
				var sb_mi := MeshInstance3D.new()
				sb_mi.mesh = sponsor_mesh
				sb_mi.material_override = banner_mats[(i + si + (1 if s_f > 0.0 else 0)) % banner_mats.size()]
				sb_mi.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 0.62), 0.46, -6.0 - float(si) * 13.2)
				root.add_child(sb_mi)

		# Overhead festival pennant bunting suspended on two poles + sagging steel wire
		if i % 2 == 1:
			var span_x: float = GameData.ROAD_HALF_WIDTH + 1.4
			var wire_z: float = -18.0
			var anchor_y: float = 7.75
			for side_b in [-1.0, 1.0]:
				var b_pole := MeshInstance3D.new()
				var bpm := CylinderMesh.new()
				bpm.top_radius = 0.055
				bpm.bottom_radius = 0.085
				bpm.height = anchor_y + 0.1
				b_pole.mesh = bpm
				b_pole.material_override = pole_mat
				b_pole.position = Vector3(float(side_b) * span_x, anchor_y * 0.5, wire_z)
				root.add_child(b_pole)
			var count_p: int = 11
			var prev_pt := Vector3(-span_x, anchor_y, wire_z)
			for pi in range(count_p + 1):
				var t: float = float(pi) / float(count_p)
				var px: float = lerpf(-span_x, span_x, t)
				var sag: float = sin(t * PI) * 1.10
				var cur_pt := Vector3(px, anchor_y - sag, wire_z)
				if pi > 0:
					var seg_vec: Vector3 = cur_pt - prev_pt
					var seg_len: float = seg_vec.length()
					var wire := MeshInstance3D.new()
					var wm_c := BoxMesh.new()
					wm_c.size = Vector3(seg_len + 0.04, 0.045, 0.045)
					wire.mesh = wm_c
					wire.material_override = pole_mat
					wire.position = (prev_pt + cur_pt) * 0.5
					wire.rotation.z = atan2(seg_vec.y, seg_vec.x)
					root.add_child(wire)
				if pi > 0 and pi < count_p:
					var pm := MeshInstance3D.new()
					var tri_m := CylinderMesh.new()
					tri_m.top_radius = 0.28
					tri_m.bottom_radius = 0.015
					tri_m.height = 0.64
					tri_m.radial_segments = 4
					pm.mesh = tri_m
					pm.material_override = banner_mats[pi % banner_mats.size()]
					pm.scale = Vector3(1.0, 1.0, 0.14)
					pm.position = Vector3(px, cur_pt.y - 0.34, wire_z)
					root.add_child(pm)
				prev_pt = cur_pt

		# Sleek modern illuminated overhead highway gantry every other chunk
		var gantry_grp := Node3D.new()
		if i % 2 == 0:
			gantry_grp.position = Vector3(0.0, 0.0, -20.0)
			for side in [-1.0, 1.0]:
				var col := MeshInstance3D.new()
				var clm := CylinderMesh.new()
				clm.top_radius = 0.22
				clm.bottom_radius = 0.28
				clm.height = 7.8
				col.mesh = clm
				col.material_override = pole_mat
				col.position = Vector3(float(side) * (GameData.ROAD_HALF_WIDTH + 1.75), 3.9, 0.0)
				gantry_grp.add_child(col)
			var truss := MeshInstance3D.new()
			var trm := BoxMesh.new()
			trm.size = Vector3(GameData.ROAD_HALF_WIDTH * 2.0 + 3.9, 0.28, 0.36)
			truss.mesh = trm
			truss.material_override = pole_mat
			truss.position = Vector3(0.0, 7.65, 0.0)
			gantry_grp.add_child(truss)
			var sign_panel := MeshInstance3D.new()
			var spm := BoxMesh.new()
			spm.size = Vector3(8.6, 0.92, 0.24)
			sign_panel.mesh = spm
			var bcol: Color = banner_colors[i % banner_colors.size()]
			var spmat := StandardMaterial3D.new()
			spmat.albedo_color = bcol.darkened(0.45)
			spmat.metallic = 0.4
			spmat.emission_enabled = true
			spmat.emission = bcol
			spmat.emission_energy_multiplier = 0.72
			sign_panel.material_override = spmat
			sign_panel.position = Vector3(0.0, 7.65, 0.24)
			gantry_grp.add_child(sign_panel)
			var strip := MeshInstance3D.new()
			var stm := BoxMesh.new()
			stm.size = Vector3(8.6, 0.09, 0.28)
			strip.mesh = stm
			strip.material_override = neon_cyan if i % 4 == 0 else neon_amber
			strip.position = Vector3(0.0, 7.16, 0.24)
			gantry_grp.add_child(strip)
		root.add_child(gantry_grp)

		# 1. MUMBAI MARINE DRIVE: Layered two-tier skyscrapers + setbacks + spires + neon crowns
		var city_grp := Node3D.new()
		for t_idx in range(2):
			var tz: float = -10.0 if t_idx == 0 else -30.0
			var h1: float = 22.0 + float((i * 3 + t_idx) % 4) * 9.5
			var tw_w: float = 10.5 + float((i + t_idx) % 2) * 2.0
			var tower := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(tw_w, h1, 13.5)
			tower.mesh = tm
			tower.material_override = bld_mat if (i + t_idx) % 2 == 0 else bld_glass
			tower.position = Vector3(GameData.ROAD_HALF_WIDTH + 12.2, h1 * 0.5, tz)
			city_grp.add_child(tower)
			# Upper stepped setback + glowing crown trim
			var upper := MeshInstance3D.new()
			var um := BoxMesh.new()
			um.size = Vector3(tw_w * 0.70, 5.2, 9.6)
			upper.mesh = um
			upper.material_override = bld_glass
			upper.position = Vector3(0.0, h1 * 0.5 + 2.6, 0.0)
			tower.add_child(upper)
			var crown := MeshInstance3D.new()
			var crm := BoxMesh.new()
			crm.size = Vector3(tw_w + 0.5, 0.42, 14.0)
			crown.mesh = crm
			crown.material_override = neon_cyan if (i + t_idx) % 2 == 0 else neon_amber
			crown.position = Vector3(0.0, h1 * 0.5 + 0.15, 0.0)
			tower.add_child(crown)
			# Occasional skyscraper spire antenna
			if (i + t_idx) % 2 == 0:
				var spire := MeshInstance3D.new()
				var sp_m := CylinderMesh.new()
				sp_m.top_radius = 0.06
				sp_m.bottom_radius = 0.18
				sp_m.height = 8.5
				spire.mesh = sp_m
				spire.material_override = rail_mat
				spire.position = Vector3(0.0, h1 * 0.5 + 9.2, 0.0)
				tower.add_child(spire)
				var beacon := MeshInstance3D.new()
				var bc_m := SphereMesh.new()
				bc_m.radius = 0.28
				beacon.mesh = bc_m
				var red_b := StandardMaterial3D.new()
				red_b.albedo_color = Color("#ff4d6d")
				red_b.emission_enabled = true
				red_b.emission = Color("#ff1e42")
				red_b.emission_energy_multiplier = 3.2
				beacon.material_override = red_b
				beacon.position = Vector3(0.0, 4.3, 0.0)
				spire.add_child(beacon)
			# Rear taller parallax skyline row
			var h_bg: float = 34.0 + float((i + t_idx * 2) % 4) * 11.0
			var bg_t := MeshInstance3D.new()
			var bg_m := BoxMesh.new()
			bg_m.size = Vector3(14.0, h_bg, 16.0)
			bg_t.mesh = bg_m
			bg_t.material_override = bld_mat
			bg_t.position = Vector3(GameData.ROAD_HALF_WIDTH + 30.0, h_bg * 0.5, tz - 4.0)
			city_grp.add_child(bg_t)
		root.add_child(city_grp)

		# 2. LUSH CURVED COCONUT PALMS (coastal left promenade)
		var palm_grp := Node3D.new()
		for p_i in range(2):
			var pz: float = -7.0 if p_i == 0 else -26.0
			var lean: float = -8.5 if (i + p_i) % 2 == 0 else -5.5
			var palm: Node3D = _build_palm(palm_trunk, palm_leaf, coco_mat, 0.96 + float(p_i) * 0.14, lean)
			palm.position = Vector3(-GameData.ROAD_HALF_WIDTH - 2.35, 0.0, pz)
			palm.rotation_degrees.y = float((i * 53 + p_i * 117) % 360)
			palm_grp.add_child(palm)
		root.add_child(palm_grp)

		# 3. GOA BEACH HIGHWAY: Right-side palms + colorful beach cabanas + umbrellas + surfboards
		var goa_grp := Node3D.new()
		for g_i in range(2):
			var gz: float = -9.0 if g_i == 0 else -28.0
			var shack := Node3D.new()
			shack.position = Vector3(GameData.ROAD_HALF_WIDTH + 9.2, 0.0, gz)
			var walls := MeshInstance3D.new()
			var wbm := BoxMesh.new()
			wbm.size = Vector3(6.4, 4.2, 8.0)
			walls.mesh = wbm
			var wmat := StandardMaterial3D.new()
			wmat.albedo_color = Color("#fff8e7")
			walls.material_override = wmat
			walls.position.y = 2.1
			shack.add_child(walls)
			var r_col: Color = awning_colors[(i + g_i * 2) % awning_colors.size()]
			var rfmat := StandardMaterial3D.new()
			rfmat.albedo_color = r_col
			var roof_b := MeshInstance3D.new()
			var rbm := CylinderMesh.new()
			rbm.top_radius = 1.6
			rbm.bottom_radius = 5.6
			rbm.height = 1.9
			rbm.radial_segments = 4
			roof_b.mesh = rbm
			roof_b.material_override = rfmat
			roof_b.rotation_degrees.y = 45.0
			roof_b.position.y = 5.0
			shack.add_child(roof_b)
			var veranda_light := MeshInstance3D.new()
			var vlm := BoxMesh.new()
			vlm.size = Vector3(0.24, 0.24, 7.6)
			veranda_light.mesh = vlm
			veranda_light.material_override = neon_amber
			veranda_light.position = Vector3(-3.35, 3.85, 0.0)
			shack.add_child(veranda_light)
			goa_grp.add_child(shack)

			# Right-side swaying palm between cabanas
			var gp: Node3D = _build_palm(palm_trunk, palm_leaf, coco_mat, 1.05, 8.0)
			gp.position = Vector3(GameData.ROAD_HALF_WIDTH + 4.2, 0.0, gz + 8.5)
			goa_grp.add_child(gp)

			# Angled striped beach umbrella
			var umb := Node3D.new()
			umb.position = Vector3(GameData.ROAD_HALF_WIDTH + 4.3, 0.0, gz + 2.5)
			umb.rotation_degrees.z = -10.0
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
			cnm.top_radius = 0.12
			cnm.bottom_radius = 2.15
			cnm.height = 0.78
			cnm.radial_segments = 8
			canopy.mesh = cnm
			var ucol: Color = awning_colors[(i + g_i + 1) % awning_colors.size()]
			var umat := StandardMaterial3D.new()
			umat.albedo_color = ucol
			canopy.material_override = umat
			canopy.position.y = 3.2
			umb.add_child(canopy)
			goa_grp.add_child(umb)
		goa_grp.visible = false
		root.add_child(goa_grp)

		# 4. JAIPUR BAZAAR: Sandstone havelis with domes, cornices, colorful awnings & festoon garlands
		var bazaar_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			for bz in [-10.0, -29.0]:
				var shop := MeshInstance3D.new()
				var sm := BoxMesh.new()
				sm.size = Vector3(8.2, 9.6, 15.0)
				shop.mesh = sm
				shop.material_override = sandstone_mat
				shop.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 8.6), 4.8, bz)
				bazaar_grp.add_child(shop)
				var cornice := MeshInstance3D.new()
				var cm := BoxMesh.new()
				cm.size = Vector3(8.9, 0.55, 15.6)
				cornice.mesh = cm
				cornice.material_override = gold_mat
				cornice.position = Vector3(0.0, 4.95, 0.0)
				shop.add_child(cornice)
				# Rooftop chhatri dome
				var dome := MeshInstance3D.new()
				var dm := SphereMesh.new()
				dm.radius = 2.1
				dm.radial_segments = 12
				dm.rings = 8
				dome.mesh = dm
				dome.material_override = sandstone_mat
				dome.position = Vector3(-s_f * 1.4, 5.8, 0.0)
				shop.add_child(dome)
				var finial := MeshInstance3D.new()
				var fnm := CylinderMesh.new()
				fnm.top_radius = 0.04
				fnm.bottom_radius = 0.22
				fnm.height = 1.4
				finial.mesh = fnm
				finial.material_override = gold_mat
				finial.position = Vector3(-s_f * 1.4, 8.2, 0.0)
				shop.add_child(finial)
				# Colorful fabric awning + glowing shop strip
				var awning := MeshInstance3D.new()
				var awm := BoxMesh.new()
				awm.size = Vector3(3.4, 0.28, 12.6)
				awning.mesh = awm
				var amat := StandardMaterial3D.new()
				amat.albedo_color = awning_colors[(i + (1 if s_f > 0.0 else 0) + (1 if bz < -20.0 else 0)) % awning_colors.size()]
				awning.material_override = amat
				awning.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 3.6), 3.6, bz)
				awning.rotation_degrees.z = -18.0 if s_f > 0.0 else 18.0
				bazaar_grp.add_child(awning)
		# Warm overhead string-light festoon spanning the bazaar boulevard
		for f_k in range(7):
			var t_f: float = float(f_k) / 6.0 - 0.5
			var bulb_f := MeshInstance3D.new()
			var bfm := SphereMesh.new()
			bfm.radius = 0.22
			bulb_f.mesh = bfm
			bulb_f.material_override = neon_amber if f_k % 2 == 0 else neon_cyan
			bulb_f.position = Vector3(t_f * (GameData.ROAD_HALF_WIDTH * 2.0 + 3.0), 6.2 - (1.0 - absf(t_f) * 2.0) * 0.75, -20.0)
			bazaar_grp.add_child(bulb_f)
		bazaar_grp.visible = false
		root.add_child(bazaar_grp)

		# 5. HIMALAYAN PASS: Towering snow-capped peaks + tiered alpine pine groves
		var mountain_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var peak_h: float = 32.0 + float((i + (1 if s_f > 0.0 else 0)) % 3) * 8.0
			var peak := MeshInstance3D.new()
			var pkm := CylinderMesh.new()
			pkm.top_radius = 0.35
			pkm.bottom_radius = 16.5
			pkm.height = peak_h
			pkm.radial_segments = 7
			peak.mesh = pkm
			peak.material_override = rock_mat
			peak.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 19.5), peak_h * 0.5, -20.0)
			mountain_grp.add_child(peak)
			var snow_cap := MeshInstance3D.new()
			var scm := CylinderMesh.new()
			scm.top_radius = 0.32
			scm.bottom_radius = 6.2
			scm.height = peak_h * 0.36
			scm.radial_segments = 7
			snow_cap.mesh = scm
			snow_cap.material_override = snow_mat
			snow_cap.position = Vector3(0.0, peak_h * 0.33, 0.0)
			peak.add_child(snow_cap)
			for p_z in [-7.0, -21.0, -33.0]:
				var pine_n: Node3D = _build_pine(wood_mat, pine_mat, 0.92 + float(i % 2) * 0.22)
				pine_n.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 4.8 + float(int(absf(p_z)) % 3) * 1.4), 0.0, p_z)
				mountain_grp.add_child(pine_n)
		mountain_grp.visible = false
		root.add_child(mountain_grp)

		# 6. THAR DESERT: Rolling golden dunes + flat-top rock mesas + oasis palms + warm lanterns
		var desert_grp := Node3D.new()
		for side in [-1.0, 1.0]:
			var s_f: float = float(side)
			var dune := MeshInstance3D.new()
			var dm := SphereMesh.new()
			dm.radius = 14.0
			dm.radial_segments = 14
			dm.rings = 8
			dune.mesh = dm
			dune.material_override = dune_mat
			dune.scale = Vector3(1.4, 0.36, 1.8)
			dune.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 18.0), -1.4, -18.0 + float(i % 2) * 6.0)
			desert_grp.add_child(dune)
			if (i + (0 if s_f < 0.0 else 1)) % 2 == 0:
				var mesa := MeshInstance3D.new()
				var msm := CylinderMesh.new()
				msm.top_radius = 6.5
				msm.bottom_radius = 10.5
				msm.height = 14.0
				msm.radial_segments = 6
				mesa.mesh = msm
				mesa.material_override = mesa_mat
				mesa.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 28.0), 7.0, -28.0)
				desert_grp.add_child(mesa)
			# Oasis palm cluster right beside highway!
			var dp: Node3D = _build_palm(palm_trunk, palm_leaf, coco_mat, 0.92, s_f * 7.0)
			dp.position = Vector3(s_f * (GameData.ROAD_HALF_WIDTH + 4.4), 0.0, -12.0 if s_f < 0.0 else -26.0)
			desert_grp.add_child(dp)
		desert_grp.visible = false
		root.add_child(desert_grp)

		_chunks.append({
			"node": root,
			"base_z": base_z,
			"gantry": gantry_grp,
			"city": city_grp,
			"palm": palm_grp,
			"goa": goa_grp,
			"bazaar": bazaar_grp,
			"mountain": mountain_grp,
			"desert": desert_grp,
		})

	# Grand Finish Arch for Street Race
	_finish_arch = Node3D.new()
	var banner := MeshInstance3D.new()
	var bnm := BoxMesh.new()
	bnm.size = Vector3(GameData.ROAD_HALF_WIDTH * 2.0 + 3.8, 1.8, 0.7)
	banner.mesh = bnm
	banner.material_override = gold_mat
	banner.position = Vector3(0.0, 7.6, 0.0)
	_finish_arch.add_child(banner)
	_finish_arch.visible = false
	add_child(_finish_arch)


func _build_horizon_backdrops(bld_mat: StandardMaterial3D, rock_mat: StandardMaterial3D, snow_mat: StandardMaterial3D, dune_mat: StandardMaterial3D, mesa_mat: StandardMaterial3D) -> void:
	# Distant non-scrolling silhouettes framing the vanishing point so the world feels huge!
	_horizon_city = Node3D.new()
	for k in range(11):
		var offset_x: float = (float(k) - 5.0) * 16.0
		var hh: float = 38.0 + float((k * 17) % 5) * 14.0
		var tw := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(13.0, hh, 12.0)
		tw.mesh = bm
		tw.material_override = bld_mat
		tw.position = Vector3(offset_x + 18.0, hh * 0.5, -210.0)
		_horizon_city.add_child(tw)
	add_child(_horizon_city)

	_horizon_peaks = Node3D.new()
	for k in range(9):
		var offset_x: float = (float(k) - 4.0) * 32.0
		var ph: float = 55.0 + float((k * 13) % 4) * 16.0
		var pk := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.6
		pm.bottom_radius = 28.0
		pm.height = ph
		pm.radial_segments = 7
		pk.mesh = pm
		pk.material_override = rock_mat
		pk.position = Vector3(offset_x, ph * 0.5, -218.0)
		_horizon_peaks.add_child(pk)
		var sc := MeshInstance3D.new()
		var sm := CylinderMesh.new()
		sm.top_radius = 0.5
		sm.bottom_radius = 10.5
		sm.height = ph * 0.34
		sm.radial_segments = 7
		sc.mesh = sm
		sc.material_override = snow_mat
		sc.position = Vector3(0.0, ph * 0.34, 0.0)
		pk.add_child(sc)
	_horizon_peaks.visible = false
	add_child(_horizon_peaks)

	_horizon_dunes = Node3D.new()
	for k in range(7):
		var offset_x: float = (float(k) - 3.0) * 38.0
		var m := MeshInstance3D.new()
		var mm := CylinderMesh.new()
		mm.top_radius = 12.0
		mm.bottom_radius = 22.0
		mm.height = 28.0 + float((k * 7) % 3) * 10.0
		mm.radial_segments = 6
		m.mesh = mm
		m.material_override = mesa_mat if k % 2 == 0 else dune_mat
		m.position = Vector3(offset_x, 14.0, -216.0)
		_horizon_dunes.add_child(m)
	_horizon_dunes.visible = false
	add_child(_horizon_dunes)


func apply_biome_and_weather(biome_id: String, weather_id: String) -> void:
	var b: Dictionary = GameData.BIOMES.get(biome_id, GameData.BIOMES["mumbai_marine"])
	var has_ocean: bool = bool(b["has_ocean"])
	_ground_mat.albedo_color = b["ground"]
	_ocean.visible = has_ocean
	_ocean_foam.visible = has_ocean
	for wv in _ocean_waves:
		wv.visible = has_ocean
	_seawall.visible = has_ocean
	_ground_left.visible = not has_ocean

	_horizon_city.visible = (biome_id == "mumbai_marine")
	_horizon_peaks.visible = (biome_id == "himalayan_pass")
	_horizon_dunes.visible = (biome_id == "thar_desert" or biome_id == "jaipur_bazaar")

	for c in _chunks:
		(c["city"] as Node3D).visible = (biome_id == "mumbai_marine")
		(c["palm"] as Node3D).visible = (biome_id == "mumbai_marine" or biome_id == "goa_beach")
		(c["goa"] as Node3D).visible = (biome_id == "goa_beach")
		(c["bazaar"] as Node3D).visible = (biome_id == "jaipur_bazaar")
		(c["mountain"] as Node3D).visible = (biome_id == "himalayan_pass")
		(c["desert"] as Node3D).visible = (biome_id == "thar_desert")
		(c["gantry"] as Node3D).visible = (biome_id != "jaipur_bazaar")

	if _world_env and _world_env.environment:
		var env: Environment = _world_env.environment
		if weather_id == "night":
			_sky_mat.sky_top_color = Color("#080f2c")
			_sky_mat.sky_horizon_color = Color("#20376e")
			_sky_mat.ground_horizon_color = Color("#16254f")
			env.fog_light_color = Color("#192c5c")
			env.fog_density = 0.0024
			_sun_light.light_color = Color("#a8ccff")
			_sun_light.light_energy = 1.25
			_road_mat.roughness = 0.28
			_road_mat.metallic = 0.34
			_ocean_mat.albedo_color = Color("#0b3b66")
		elif weather_id == "monsoon":
			_sky_mat.sky_top_color = Color("#275978")
			_sky_mat.sky_horizon_color = Color("#7ab4d1")
			_sky_mat.ground_horizon_color = Color("#50839e")
			env.fog_light_color = Color("#639ab8")
			env.fog_density = 0.0028
			_sun_light.light_color = Color("#e3f2ff")
			_sun_light.light_energy = 1.50
			_road_mat.roughness = 0.14
			_road_mat.metallic = 0.48
			_ocean_mat.albedo_color = Color("#0f769e")
		elif weather_id == "day":
			_sky_mat.sky_top_color = Color("#0369a1")
			_sky_mat.sky_horizon_color = Color("#a5e4ff")
			_sky_mat.ground_horizon_color = Color("#7dd3fc")
			env.fog_light_color = Color("#91d9fa")
			env.fog_density = 0.0015
			_sun_light.light_color = Color("#fffbeb")
			_sun_light.light_energy = 2.05
			_road_mat.roughness = 0.62
			_road_mat.metallic = 0.10
			_ocean_mat.albedo_color = Color("#06b6d4")
		else:
			# Rich cinematic Golden Hour Sunset (deep twilight indigo -> warm coral amber haze)
			_sky_mat.sky_top_color = Color("#132357")
			_sky_mat.sky_horizon_color = Color("#ff9c54")
			_sky_mat.ground_horizon_color = Color("#c86b4a")
			env.fog_light_color = Color("#d88663")
			env.fog_density = 0.0022
			_sun_light.light_color = Color("#ffd99e")
			_sun_light.light_energy = 1.85
			_road_mat.roughness = 0.42
			_road_mat.metallic = 0.22
			_ocean_mat.albedo_color = Color("#0c4a6e")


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

	var w_span: float = 264.0
	for wi in range(_ocean_waves.size()):
		var base_wz: float = 10.0 - float(wi) * 22.0
		var wz: float = fmod(base_wz + distance_m * 0.8 + w_span, w_span) - (w_span - 24.0)
		_ocean_waves[wi].position.z = wz


func set_finish_arch_remaining(remaining_m: float) -> void:
	if remaining_m < 0.0 or remaining_m > 220.0:
		_finish_arch.visible = false
	else:
		_finish_arch.visible = true
		_finish_arch.position.z = -remaining_m


func _build_wet_asphalt_texture() -> ImageTexture:
	# Sleek 256x256 glossy wet racing tarmac with polished tire-track lanes,
	# dark shoulder edges, and subtle reflective damp puddle patches.
	var w: int = 256
	var h: int = 256
	var img: Image = Image.create(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9182
	for y in range(h):
		var vy: float = float(y) / float(h)
		var puddle_wave: float = sin(vy * TAU * 2.0) * 0.5 + 0.5
		for x in range(w):
			var u: float = float(x) / float(w)
			# Darker shoulders & glossy tire tracks down the 3 lanes
			var l1: float = exp(-pow((u - 0.19) * 14.0, 2.0)) + exp(-pow((u - 0.25) * 14.0, 2.0))
			var l2: float = exp(-pow((u - 0.47) * 14.0, 2.0)) + exp(-pow((u - 0.53) * 14.0, 2.0))
			var l3: float = exp(-pow((u - 0.75) * 14.0, 2.0)) + exp(-pow((u - 0.81) * 14.0, 2.0))
			var track_shine: float = clampf((l1 + l2 + l3) * 0.18, 0.0, 0.24)
			var grain: float = (rng.randf() - 0.5) * 0.045
			var streak: float = sin(u * TAU * 18.0 + puddle_wave * 2.0) * 0.015
			var damp: float = clampf(sin(u * 9.0 + vy * 12.56) * cos(u * 6.0 - vy * 6.28), 0.0, 1.0) * 0.12
			var base_v: float = clampf(0.14 + track_shine * 0.45 + damp + grain + streak, 0.06, 0.48)
			# Subtle cool sky tint inside wet streaks
			var col := Color(
				clampf(base_v * 0.90, 0.0, 1.0),
				clampf(base_v * 0.98, 0.0, 1.0),
				clampf(base_v * 1.16 + damp * 0.25, 0.0, 1.0)
			)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)

