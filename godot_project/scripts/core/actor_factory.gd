class_name ActorFactory
extends RefCounted

# Shared Subway Surfers-inspired vibrant stylized 3D actor & road obstacle factory.
# Used by BOTH the LIVE 3D Home Screen (main_menu.gd) and active gameplay (game_manager.gd)
# so visuals stay crisp, unified, and low-draw-call. Auto-loads .glb overrides from res://assets/models/.


static func try_load_glb(res_path: String) -> Node3D:
	if ResourceLoader.exists(res_path):
		var packed: PackedScene = load(res_path) as PackedScene
		if packed:
			return packed.instantiate() as Node3D
	return null


static func find_animation_player(node: Node) -> AnimationPlayer:
	if node is AnimationPlayer:
		return node as AnimationPlayer
	for child in node.get_children():
		var found: AnimationPlayer = find_animation_player(child)
		if found:
			return found
	return null


static func find_anim_name(ap: AnimationPlayer, target: String) -> String:
	if not ap:
		return ""
	var low_target: String = target.to_lower()
	var list: PackedStringArray = ap.get_animation_list()
	for name_v in list:
		if str(name_v).to_lower() == low_target:
			return str(name_v)
	for name_v in list:
		if str(name_v).to_lower().contains(low_target):
			return str(name_v)
	return ""


static func configure_loop_modes(ap: AnimationPlayer, loop_names: Array[String], once_names: Array[String]) -> void:
	if not ap:
		return
	for n in loop_names:
		var exact: String = find_anim_name(ap, n)
		if exact != "":
			var anim: Animation = ap.get_animation(exact)
			if anim:
				anim.loop_mode = Animation.LOOP_LINEAR
	for n in once_names:
		var exact: String = find_anim_name(ap, n)
		if exact != "":
			var anim: Animation = ap.get_animation(exact)
			if anim:
				anim.loop_mode = Animation.LOOP_NONE


static func setup_lion_animations(root: Node3D) -> AnimationPlayer:
	var ap: AnimationPlayer = find_animation_player(root)
	if not ap:
		return null
	var loops: Array[String] = ["idle", "run", "victory"]
	var onces: Array[String] = ["jump", "slide", "stumble"]
	configure_loop_modes(ap, loops, onces)
	return ap


static func setup_vehicle_drive_anim(root: Node3D, start_playing: bool) -> AnimationPlayer:
	var ap: AnimationPlayer = find_animation_player(root)
	if not ap:
		return null
	var loops: Array[String] = ["drive"]
	var onces: Array[String] = []
	configure_loop_modes(ap, loops, onces)
	var drive_name: String = find_anim_name(ap, "drive")
	if drive_name != "":
		if start_playing:
			ap.play(drive_name)
		else:
			ap.stop()
	return ap


static func _find_catalog(items: Array[Dictionary], target_id: String) -> Dictionary:
	for item in items:
		if str(item.get("id", "")) == target_id:
			return item
	return items[0]


static func try_load_traffic_glb(is_taxi: bool) -> Node3D:
	if is_taxi:
		var taxi_node: Node3D = try_load_glb("res://assets/models/traffic_taxi.glb")
		if taxi_node:
			setup_vehicle_drive_anim(taxi_node, true)
			return taxi_node
	var car_node: Node3D = try_load_glb("res://assets/models/traffic_car.glb")
	if car_node:
		setup_vehicle_drive_anim(car_node, true)
	return car_node


static func tint_glb_body(root: Node3D, paint_color: Color) -> void:
	if not root:
		return
	var skip_words: Array[String] = [
		"wheel", "tire", "tyre", "rim", "glass", "window", "windshield",
		"light", "lamp", "brake", "exhaust", "seat", "interior", "mirror",
		"grille", "grill", "handle", "plate", "spoke", "disc", "caliper", "dash", "screen",
	]
	_tint_glb_recursive(root, paint_color, skip_words)


static func _tint_glb_recursive(node: Node, paint_color: Color, skip_words: Array[String]) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var lname: String = mi.name.to_lower()
		var skip_node: bool = false
		for w in skip_words:
			if lname.contains(w):
				skip_node = true
				break
		if not skip_node and mi.mesh:
			var sc: int = mi.mesh.get_surface_count()
			for si in range(sc):
				var base_mat: Material = mi.get_active_material(si)
				if base_mat is StandardMaterial3D:
					var sm: StandardMaterial3D = base_mat as StandardMaterial3D
					var mname: String = sm.resource_name.to_lower()
					var skip_mat: bool = false
					for w in skip_words:
						if mname.contains(w):
							skip_mat = true
							break
					var col: Color = sm.albedo_color
					var max_c: float = maxf(col.r, maxf(col.g, col.b))
					# Skip transparent glass, glowing lights, and dark rubber/black trim
					if not skip_mat and col.a > 0.90 and not sm.emission_enabled and max_c > 0.24:
						var dup: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
						dup.albedo_color = paint_color
						dup.metallic = maxf(dup.metallic, 0.58)
						dup.roughness = minf(dup.roughness, 0.26)
						dup.clearcoat_enabled = true
						dup.clearcoat = 0.85
						mi.set_surface_override_material(si, dup)
	for child in node.get_children():
		_tint_glb_recursive(child, paint_color, skip_words)



static func build_sheru_bhai() -> Dictionary:
	# Returns {root, arm_l, arm_r, leg_l, leg_r, tail, anim_player, is_custom}
	var suit_id: String = str(SaveManager.data.get("selected_suit", "suit_white"))
	var shade_id: String = str(SaveManager.data.get("selected_shades", "shade_aviator"))
	var shoe_id: String = str(SaveManager.data.get("selected_sneakers", "shoe_gold"))
	var suit_cfg: Dictionary = _find_catalog(GameData.SUITS, suit_id)
	var shade_cfg: Dictionary = _find_catalog(GameData.SHADES, shade_id)
	var shoe_cfg: Dictionary = _find_catalog(GameData.SNEAKERS, shoe_id)

	var custom: Node3D = try_load_glb("res://assets/models/sheru_bhai.glb")
	if custom:
		var ap: AnimationPlayer = setup_lion_animations(custom)
		if suit_id != "suit_white" or shade_id != "shade_aviator" or shoe_id != "shoe_gold":
			tint_lion_style(
				custom,
				Color(str(suit_cfg.get("hex", "#ffffff"))),
				Color(str(shade_cfg.get("hex", "#0c1018"))),
				Color(str(shoe_cfg.get("hex", "#f5c242")))
			)
		return {"root": custom, "arm_l": null, "arm_r": null, "leg_l": null, "leg_r": null, "tail": null, "anim_player": ap, "is_custom": true}

	var grp := Node3D.new()
	var fur := StandardMaterial3D.new()
	fur.albedo_color = Color("#fbf6ec")
	fur.roughness = 0.72
	var mane := StandardMaterial3D.new()
	mane.albedo_color = Color("#f0dec0")
	mane.roughness = 0.88
	var suit := StandardMaterial3D.new()
	suit.albedo_color = Color(str(suit_cfg.get("hex", "#ffffff")))
	suit.roughness = 0.34
	suit.metallic = 0.14 if suit_id != "suit_gold" else 0.55
	var tie_red := StandardMaterial3D.new()
	tie_red.albedo_color = Color(str(suit_cfg.get("tie", "#e02424")))
	tie_red.roughness = 0.35
	var shirt := StandardMaterial3D.new()
	shirt.albedo_color = Color("#161d2e")
	shirt.roughness = 0.5
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#ffc928")
	gold.metallic = 0.92
	gold.roughness = 0.16
	gold.emission_enabled = true
	gold.emission = Color("#8f5e00")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#0c1018")
	dark.roughness = 0.12
	dark.metallic = 0.65
	var lens_mat := StandardMaterial3D.new()
	var lens_col := Color(str(shade_cfg.get("hex", "#0c1018")))
	lens_mat.albedo_color = lens_col
	lens_mat.roughness = 0.08
	lens_mat.metallic = 0.88
	if shade_id != "shade_aviator":
		lens_mat.emission_enabled = true
		lens_mat.emission = lens_col
		lens_mat.emission_energy_multiplier = 0.55
	var sole_mat := StandardMaterial3D.new()
	var sole_col := Color(str(shoe_cfg.get("hex", "#f5c242")))
	sole_mat.albedo_color = sole_col
	sole_mat.roughness = 0.25
	sole_mat.metallic = 0.45
	sole_mat.emission_enabled = true
	sole_mat.emission = sole_col
	sole_mat.emission_energy_multiplier = 0.9 if shoe_id != "shoe_gold" else 0.35

	# Tailored White Suit Torso
	var torso := MeshInstance3D.new()
	var tm := CapsuleMesh.new()
	tm.radius = 0.34
	tm.height = 0.92
	torso.mesh = tm
	torso.material_override = suit
	torso.scale = Vector3(1.12, 1.0, 0.72)
	torso.position = Vector3(0.0, 1.18, 0.0)
	grp.add_child(torso)

	# Front dark shirt V + red billionaire pocket square / tie (faces -Z)
	var vest := MeshInstance3D.new()
	var vm := BoxMesh.new()
	vm.size = Vector3(0.28, 0.50, 0.10)
	vest.mesh = vm
	vest.material_override = shirt
	vest.position = Vector3(0.0, 1.24, -0.22)
	grp.add_child(vest)

	var tie := MeshInstance3D.new()
	var tim := BoxMesh.new()
	tim.size = Vector3(0.09, 0.36, 0.05)
	tie.mesh = tim
	tie.material_override = tie_red
	tie.position = Vector3(0.0, 1.22, -0.26)
	grp.add_child(tie)

	var belt := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.68, 0.10, 0.42)
	belt.mesh = bm
	belt.material_override = dark
	belt.position = Vector3(0.0, 0.80, 0.0)
	grp.add_child(belt)

	var buckle := MeshInstance3D.new()
	var bkm := BoxMesh.new()
	bkm.size = Vector3(0.18, 0.10, 0.08)
	buckle.mesh = bkm
	buckle.material_override = gold
	buckle.position = Vector3(0.0, 0.80, -0.20)
	grp.add_child(buckle)

	# Heavy Gold Chain Collar (visible from front AND behind!)
	var chain := MeshInstance3D.new()
	var chm := TorusMesh.new()
	chm.inner_radius = 0.20
	chm.outer_radius = 0.26
	chain.mesh = chm
	chain.material_override = gold
	chain.position = Vector3(0.0, 1.54, 0.0)
	chain.rotation_degrees.x = 18.0
	grp.add_child(chain)

	# Sculpted Fluffy Lion Mane Ring (reads boldly as a LION from 360°)
	var mane_core := MeshInstance3D.new()
	var mcm := SphereMesh.new()
	mcm.radius = 0.42
	mane_core.mesh = mcm
	mane_core.material_override = mane
	mane_core.scale = Vector3(1.16, 1.08, 0.96)
	mane_core.position = Vector3(0.0, 1.90, 0.06)
	grp.add_child(mane_core)
	for k in range(10):
		var ang: float = float(k) * TAU / 10.0
		var tuft := MeshInstance3D.new()
		var tfm := SphereMesh.new()
		tfm.radius = 0.17
		tuft.mesh = tfm
		tuft.material_override = mane if k % 2 == 0 else fur
		tuft.position = Vector3(cos(ang) * 0.34, 1.90 + sin(ang) * 0.30, 0.12)
		grp.add_child(tuft)

	# Lion Face + Expressive Muzzle + Nose + Gold-Rimmed Aviators
	var head := MeshInstance3D.new()
	var hm := SphereMesh.new()
	hm.radius = 0.27
	head.mesh = hm
	head.material_override = fur
	head.position = Vector3(0.0, 1.90, -0.09)
	grp.add_child(head)

	var muzzle := MeshInstance3D.new()
	var mzm := SphereMesh.new()
	mzm.radius = 0.14
	muzzle.mesh = mzm
	muzzle.material_override = fur
	muzzle.scale = Vector3(1.22, 0.85, 1.15)
	muzzle.position = Vector3(0.0, 1.81, -0.31)
	grp.add_child(muzzle)

	var nose := MeshInstance3D.new()
	var nsm := SphereMesh.new()
	nsm.radius = 0.05
	nose.mesh = nsm
	nose.material_override = dark
	nose.position = Vector3(0.0, 1.85, -0.45)
	grp.add_child(nose)

	# Rounded Lion Ears
	for ex in [-0.24, 0.24]:
		var ear := MeshInstance3D.new()
		var em := SphereMesh.new()
		em.radius = 0.105
		ear.mesh = em
		ear.material_override = fur
		ear.position = Vector3(float(ex), 2.18, -0.02)
		grp.add_child(ear)

	# Bold Aviator Sunglasses (gold bridge + customizable reflective lenses)
	for lx in [-0.11, 0.11]:
		var lens := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.16, 0.11, 0.06)
		lens.mesh = lm
		lens.material_override = lens_mat
		lens.position = Vector3(float(lx), 1.95, -0.34)
		grp.add_child(lens)
	var bridge := MeshInstance3D.new()
	var brm := BoxMesh.new()
	brm.size = Vector3(0.42, 0.03, 0.05)
	bridge.mesh = brm
	bridge.material_override = gold
	bridge.position = Vector3(0.0, 1.98, -0.34)
	grp.add_child(bridge)

	# Animated Arms (white jacket + chunky gold watch + paws)
	var arm_mesh := CapsuleMesh.new()
	arm_mesh.radius = 0.11
	arm_mesh.height = 0.56
	var paw_mesh := SphereMesh.new()
	paw_mesh.radius = 0.10

	var arm_l := Node3D.new()
	arm_l.position = Vector3(-0.46, 1.46, 0.0)
	var al_m := MeshInstance3D.new()
	al_m.mesh = arm_mesh
	al_m.material_override = suit
	al_m.position = Vector3(0.0, -0.25, 0.0)
	arm_l.add_child(al_m)
	var watch := MeshInstance3D.new()
	var wm := CylinderMesh.new()
	wm.top_radius = 0.12
	wm.bottom_radius = 0.12
	wm.height = 0.08
	watch.mesh = wm
	watch.material_override = gold
	watch.position = Vector3(0.0, -0.44, 0.0)
	arm_l.add_child(watch)
	var pl := MeshInstance3D.new()
	pl.mesh = paw_mesh
	pl.material_override = fur
	pl.position = Vector3(0.0, -0.56, 0.0)
	arm_l.add_child(pl)
	grp.add_child(arm_l)

	var arm_r := Node3D.new()
	arm_r.position = Vector3(0.46, 1.46, 0.0)
	var ar_m := MeshInstance3D.new()
	ar_m.mesh = arm_mesh
	ar_m.material_override = suit
	ar_m.position = Vector3(0.0, -0.25, 0.0)
	arm_r.add_child(ar_m)
	var pr := MeshInstance3D.new()
	pr.mesh = paw_mesh
	pr.material_override = fur
	pr.position = Vector3(0.0, -0.56, 0.0)
	arm_r.add_child(pr)
	grp.add_child(arm_r)

	# Animated Legs & White/Gold Luxury Sneakers
	var leg_mesh := CapsuleMesh.new()
	leg_mesh.radius = 0.12
	leg_mesh.height = 0.62
	var shoe_mesh := BoxMesh.new()
	shoe_mesh.size = Vector3(0.24, 0.13, 0.38)
	var sole_mesh := BoxMesh.new()
	sole_mesh.size = Vector3(0.26, 0.05, 0.40)

	var leg_l := Node3D.new()
	leg_l.position = Vector3(-0.20, 0.76, 0.0)
	var ll := MeshInstance3D.new()
	ll.mesh = leg_mesh
	ll.material_override = suit
	ll.position = Vector3(0.0, -0.32, 0.0)
	leg_l.add_child(ll)
	var sl := MeshInstance3D.new()
	sl.mesh = shoe_mesh
	sl.material_override = dark
	sl.position = Vector3(0.0, -0.66, -0.05)
	leg_l.add_child(sl)
	var sol_l := MeshInstance3D.new()
	sol_l.mesh = sole_mesh
	sol_l.material_override = sole_mat
	sol_l.position = Vector3(0.0, -0.73, -0.05)
	leg_l.add_child(sol_l)
	grp.add_child(leg_l)

	var leg_r := Node3D.new()
	leg_r.position = Vector3(0.20, 0.76, 0.0)
	var lr := MeshInstance3D.new()
	lr.mesh = leg_mesh
	lr.material_override = suit
	lr.position = Vector3(0.0, -0.32, 0.0)
	leg_r.add_child(lr)
	var sr := MeshInstance3D.new()
	sr.mesh = shoe_mesh
	sr.material_override = dark
	sr.position = Vector3(0.0, -0.66, -0.05)
	leg_r.add_child(sr)
	var sol_r := MeshInstance3D.new()
	sol_r.mesh = sole_mesh
	sol_r.material_override = sole_mat
	sol_r.position = Vector3(0.0, -0.73, -0.05)
	leg_r.add_child(sol_r)
	grp.add_child(leg_r)

	# Swaying Tail
	var tail := Node3D.new()
	tail.position = Vector3(0.0, 0.86, 0.22)
	var rod := MeshInstance3D.new()
	var rm := CylinderMesh.new()
	rm.top_radius = 0.04
	rm.bottom_radius = 0.05
	rm.height = 0.62
	rod.mesh = rm
	rod.material_override = fur
	rod.position = Vector3(0.0, -0.18, 0.22)
	rod.rotation_degrees.x = 58.0
	tail.add_child(rod)
	var t_end := MeshInstance3D.new()
	var tem := SphereMesh.new()
	tem.radius = 0.10
	t_end.mesh = tem
	t_end.material_override = mane
	t_end.position = Vector3(0.0, -0.33, 0.48)
	tail.add_child(t_end)
	grp.add_child(tail)

	return {"root": grp, "arm_l": arm_l, "arm_r": arm_r, "leg_l": leg_l, "leg_r": leg_r, "tail": tail, "is_custom": false}


static func build_stylized_car(body_color: Color, roof_color: Color, has_wing: bool, mat_glass: StandardMaterial3D, mat_tire: StandardMaterial3D, mat_rim: StandardMaterial3D, mat_tail: StandardMaterial3D, mat_head: StandardMaterial3D, mat_trim: StandardMaterial3D, mesh_wheel: CylinderMesh, mesh_rim: CylinderMesh) -> Dictionary:
	var grp := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = body_color
	paint.metallic = 0.72
	paint.roughness = 0.18
	paint.clearcoat_enabled = true
	paint.clearcoat = 1.0

	var roof_paint := paint if roof_color == body_color else StandardMaterial3D.new()
	if roof_color != body_color:
		roof_paint.albedo_color = roof_color
		roof_paint.roughness = 0.28

	# Lower aero body + sloped front bumper & rear diffuser
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.12, 0.48, 4.62)
	body.mesh = bm
	body.material_override = paint
	body.position = Vector3(0.0, 0.54, 0.0)
	grp.add_child(body)

	var splitter := MeshInstance3D.new()
	var spm := BoxMesh.new()
	spm.size = Vector3(2.20, 0.12, 0.52)
	splitter.mesh = spm
	splitter.material_override = mat_trim
	splitter.position = Vector3(0.0, 0.28, -2.18)
	grp.add_child(splitter)

	var diffuser := MeshInstance3D.new()
	var dfm := BoxMesh.new()
	dfm.size = Vector3(2.16, 0.16, 0.36)
	diffuser.mesh = dfm
	diffuser.material_override = mat_trim
	diffuser.position = Vector3(0.0, 0.30, 2.22)
	grp.add_child(diffuser)

	# Side skirts & sculpted wheel-arch flares
	for sx in [-1.07, 1.07]:
		var skirt := MeshInstance3D.new()
		var skm := BoxMesh.new()
		skm.size = Vector3(0.14, 0.16, 2.40)
		skirt.mesh = skm
		skirt.material_override = mat_trim
		skirt.position = Vector3(float(sx), 0.30, 0.0)
		grp.add_child(skirt)
		var mirror := MeshInstance3D.new()
		var mrm := BoxMesh.new()
		mrm.size = Vector3(0.24, 0.12, 0.16)
		mirror.mesh = mrm
		mirror.material_override = paint
		mirror.position = Vector3(float(sx) * 0.96, 1.00, -0.62)
		grp.add_child(mirror)
		for fz in [-1.42, 1.42]:
			var arch := MeshInstance3D.new()
			var arm := BoxMesh.new()
			arm.size = Vector3(0.18, 0.30, 0.96)
			arch.mesh = arm
			arch.material_override = paint
			arch.position = Vector3(float(sx) * 0.98, 0.72, float(fz))
			grp.add_child(arch)

	# Glowing neon underglow trim strip on player/supercars
	if has_wing:
		var glow := MeshInstance3D.new()
		var gm := BoxMesh.new()
		gm.size = Vector3(2.14, 0.05, 4.20)
		glow.mesh = gm
		var gmat := StandardMaterial3D.new()
		gmat.albedo_color = Color("#38bdf8")
		gmat.emission_enabled = true
		gmat.emission = Color("#0ea5e9")
		gmat.emission_energy_multiplier = 2.1
		glow.material_override = gmat
		glow.position = Vector3(0.0, 0.21, 0.0)
		grp.add_child(glow)

	# Sloped hood & fastback rear deck
	var hood := MeshInstance3D.new()
	var hm := BoxMesh.new()
	hm.size = Vector3(1.94, 0.22, 1.56)
	hood.mesh = hm
	hood.material_override = paint
	hood.position = Vector3(0.0, 0.80, -1.32)
	hood.rotation_degrees.x = 10.5
	grp.add_child(hood)

	var rear_deck := MeshInstance3D.new()
	var rdm := BoxMesh.new()
	rdm.size = Vector3(1.92, 0.20, 1.15)
	rear_deck.mesh = rdm
	rear_deck.material_override = paint
	rear_deck.position = Vector3(0.0, 0.84, 1.55)
	rear_deck.rotation_degrees.x = -7.0
	grp.add_child(rear_deck)

	# Sloped greenhouse glass canopy + angled windshield & rear window
	var windshield := MeshInstance3D.new()
	var wsm := BoxMesh.new()
	wsm.size = Vector3(1.62, 0.48, 0.72)
	windshield.mesh = wsm
	windshield.material_override = mat_glass
	windshield.position = Vector3(0.0, 1.04, -0.58)
	windshield.rotation_degrees.x = -38.0
	grp.add_child(windshield)

	var rear_win := MeshInstance3D.new()
	var rwm := BoxMesh.new()
	rwm.size = Vector3(1.58, 0.44, 0.74)
	rear_win.mesh = rwm
	rear_win.material_override = mat_glass
	rear_win.position = Vector3(0.0, 1.06, 0.88)
	rear_win.rotation_degrees.x = 34.0
	grp.add_child(rear_win)

	var cab := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(1.64, 0.42, 1.48)
	cab.mesh = cm
	cab.material_override = mat_glass
	cab.position = Vector3(0.0, 1.06, 0.14)
	grp.add_child(cab)

	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(1.54, 0.09, 1.38)
	roof.mesh = rm
	roof.material_override = roof_paint
	roof.position = Vector3(0.0, 1.29, 0.16)
	grp.add_child(roof)

	# Twin taillights & exhaust tips
	var tail := MeshInstance3D.new()
	var tlm := BoxMesh.new()
	tlm.size = Vector3(1.94, 0.11, 0.08)
	tail.mesh = tlm
	tail.material_override = mat_tail
	tail.position = Vector3(0.0, 0.72, 2.33)
	grp.add_child(tail)

	for ex in [-0.46, 0.46]:
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.085
		pm.bottom_radius = 0.085
		pm.height = 0.18
		pipe.mesh = pm
		pipe.material_override = mat_rim
		pipe.rotation_degrees.x = 90.0
		pipe.position = Vector3(float(ex), 0.36, 2.34)
		grp.add_child(pipe)

	for hx in [-0.72, 0.72]:
		var hl := MeshInstance3D.new()
		var hlm := BoxMesh.new()
		hlm.size = Vector3(0.48, 0.12, 0.08)
		hl.mesh = hlm
		hl.material_override = mat_head
		hl.position = Vector3(float(hx), 0.62, -2.33)
		grp.add_child(hl)

	if has_wing:
		var wing := MeshInstance3D.new()
		var wm_b := BoxMesh.new()
		wm_b.size = Vector3(2.14, 0.07, 0.44)
		wing.mesh = wm_b
		wing.material_override = mat_trim
		wing.position = Vector3(0.0, 1.24, 2.08)
		grp.add_child(wing)
		for sx in [-1.07, 1.07]:
			var ep := MeshInstance3D.new()
			var epm := BoxMesh.new()
			epm.size = Vector3(0.06, 0.24, 0.52)
			ep.mesh = epm
			ep.material_override = paint
			ep.position = Vector3(float(sx), 1.25, 2.08)
			grp.add_child(ep)
		for sx in [-0.66, 0.66]:
			var strut := MeshInstance3D.new()
			var stm := BoxMesh.new()
			stm.size = Vector3(0.08, 0.40, 0.24)
			strut.mesh = stm
			strut.material_override = mat_trim
			strut.position = Vector3(float(sx), 1.02, 2.08)
			grp.add_child(strut)

	var wheels: Array[MeshInstance3D] = []
	for wx in [-1.06, 1.06]:
		for wz in [-1.42, 1.42]:
			var w := MeshInstance3D.new()
			w.mesh = mesh_wheel
			w.material_override = mat_tire
			w.rotation_degrees.z = 90.0
			w.position = Vector3(float(wx), 0.38, float(wz))
			grp.add_child(w)
			var rim := MeshInstance3D.new()
			rim.mesh = mesh_rim
			rim.material_override = mat_rim
			w.add_child(rim)
			wheels.append(w)

	return {"root": grp, "wheels": wheels}


static func build_bus_obstacle(bus_color: Color, mat_glass: StandardMaterial3D, mat_tire: StandardMaterial3D, mat_head: StandardMaterial3D, mat_tail: StandardMaterial3D) -> Node3D:
	# Auto-loads uploaded bus_city.glb if present, else builds a crisp Mumbai BEST Express bus
	var custom_bus: Node3D = try_load_glb("res://assets/models/bus_city.glb")
	if custom_bus:
		setup_vehicle_drive_anim(custom_bus, true)
		return custom_bus

	var grp := Node3D.new()
	var paint := StandardMaterial3D.new()
	paint.albedo_color = bus_color
	paint.roughness = 0.32
	var stripe := StandardMaterial3D.new()
	stripe.albedo_color = Color("#ffd54f")
	stripe.roughness = 0.30
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#1b2029")
	dark.roughness = 0.45
	var led_mat := StandardMaterial3D.new()
	led_mat.albedo_color = Color("#ffb703")
	led_mat.emission_enabled = true
	led_mat.emission = Color("#ff9e00")
	led_mat.emission_energy_multiplier = 2.0

	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.46, 2.75, 8.6)
	body.mesh = bm
	body.material_override = paint
	body.position = Vector3(0.0, 1.72, 0.0)
	grp.add_child(body)

	var roof_cap := MeshInstance3D.new()
	var rcm := BoxMesh.new()
	rcm.size = Vector3(2.28, 0.22, 8.2)
	roof_cap.mesh = rcm
	roof_cap.material_override = paint
	roof_cap.position = Vector3(0.0, 3.16, 0.0)
	grp.add_child(roof_cap)

	var ac_unit := MeshInstance3D.new()
	var acm := BoxMesh.new()
	acm.size = Vector3(1.52, 0.28, 2.8)
	ac_unit.mesh = acm
	ac_unit.material_override = dark
	ac_unit.position = Vector3(0.0, 3.36, -0.4)
	grp.add_child(ac_unit)

	var band := MeshInstance3D.new()
	var bndm := BoxMesh.new()
	bndm.size = Vector3(2.50, 0.34, 8.64)
	band.mesh = bndm
	band.material_override = stripe
	band.position = Vector3(0.0, 1.32, 0.0)
	grp.add_child(band)

	# Side & rear panoramic windows + front route LED sign
	var win := MeshInstance3D.new()
	var wm := BoxMesh.new()
	wm.size = Vector3(2.49, 0.90, 7.7)
	win.mesh = wm
	win.material_override = mat_glass
	win.position = Vector3(0.0, 2.34, -0.05)
	grp.add_child(win)

	var f_win := MeshInstance3D.new()
	var fwm := BoxMesh.new()
	fwm.size = Vector3(2.22, 1.10, 0.12)
	f_win.mesh = fwm
	f_win.material_override = mat_glass
	f_win.position = Vector3(0.0, 2.22, -4.30)
	grp.add_child(f_win)

	var led_sign := MeshInstance3D.new()
	var lsm := BoxMesh.new()
	lsm.size = Vector3(1.48, 0.26, 0.10)
	led_sign.mesh = lsm
	led_sign.material_override = led_mat
	led_sign.position = Vector3(0.0, 2.88, -4.31)
	grp.add_child(led_sign)

	# Taillights (+Z), Headlights (-Z) & side bumpers
	for lx in [-0.82, 0.82]:
		var tl := MeshInstance3D.new()
		var tlm := BoxMesh.new()
		tlm.size = Vector3(0.46, 0.22, 0.08)
		tl.mesh = tlm
		tl.material_override = mat_tail
		tl.position = Vector3(float(lx), 0.80, 4.32)
		grp.add_child(tl)
		var hl := MeshInstance3D.new()
		hl.mesh = tlm
		hl.material_override = mat_head
		hl.position = Vector3(float(lx), 0.80, -4.32)
		grp.add_child(hl)

	for wx in [-1.18, 1.18]:
		for wz in [-2.8, 2.8]:
			var w := MeshInstance3D.new()
			var wcm := CylinderMesh.new()
			wcm.top_radius = 0.48
			wcm.bottom_radius = 0.48
			wcm.height = 0.32
			w.mesh = wcm
			w.material_override = mat_tire
			w.rotation_degrees.z = 90.0
			w.position = Vector3(float(wx), 0.48, float(wz))
			grp.add_child(w)
	return grp


static func build_jump_barrier() -> Node3D:
	# Bright Subway Surfers-style yellow/black low jump barricade
	var grp := Node3D.new()
	var yellow := StandardMaterial3D.new()
	yellow.albedo_color = Color("#ffc928")
	yellow.emission_enabled = true
	yellow.emission = Color("#7a5500")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#181b22")
	var board := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(2.8, 0.48, 0.28)
	board.mesh = bm
	board.material_override = yellow
	board.position = Vector3(0.0, 0.78, 0.0)
	grp.add_child(board)
	for sx in [-1.05, 0.0, 1.05]:
		var stripe := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(0.28, 0.50, 0.32)
		stripe.mesh = sm
		stripe.material_override = dark
		stripe.position = Vector3(float(sx), 0.78, 0.0)
		stripe.rotation_degrees.z = 22.0
		grp.add_child(stripe)
	for lx in [-1.15, 1.15]:
		var leg := MeshInstance3D.new()
		var lm := BoxMesh.new()
		lm.size = Vector3(0.18, 0.96, 0.34)
		leg.mesh = lm
		leg.material_override = dark
		leg.position = Vector3(float(lx), 0.48, 0.0)
		grp.add_child(leg)
	return grp


static func build_slide_gate() -> Node3D:
	# Bright red/yellow overhead slide gate — runner must SLIDE underneath!
	var grp := Node3D.new()
	var red := StandardMaterial3D.new()
	red.albedo_color = Color("#ef4444")
	red.emission_enabled = true
	red.emission = Color("#7f1d1d")
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#1e2430")
	var arrow := StandardMaterial3D.new()
	arrow.albedo_color = Color("#ffd54f")
	arrow.emission_enabled = true
	arrow.emission = Color("#a87900")
	for lx in [-1.45, 1.45]:
		var post := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.24, 3.2, 0.24)
		post.mesh = pm
		post.material_override = dark
		post.position = Vector3(float(lx), 1.6, 0.0)
		grp.add_child(post)
	var sign_b := MeshInstance3D.new()
	var sbm := BoxMesh.new()
	sbm.size = Vector3(3.15, 1.35, 0.28)
	sign_b.mesh = sbm
	sign_b.material_override = red
	sign_b.position = Vector3(0.0, 2.25, 0.0)
	grp.add_child(sign_b)
	var bar := MeshInstance3D.new()
	var barm := BoxMesh.new()
	barm.size = Vector3(2.85, 0.24, 0.34)
	bar.mesh = barm
	bar.material_override = arrow
	bar.position = Vector3(0.0, 1.68, 0.0)
	grp.add_child(bar)
	return grp


static func build_boost_pad() -> Node3D:
	# Electric cyan glowing speed chevron pad flat on the road
	var grp := Node3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#38bdf8")
	mat.emission_enabled = true
	mat.emission = Color("#0ea5e9")
	mat.emission_energy_multiplier = 2.8
	var pad := MeshInstance3D.new()
	var pm := BoxMesh.new()
	pm.size = Vector3(2.2, 0.05, 4.2)
	pad.mesh = pm
	pad.material_override = mat
	pad.position = Vector3(0.0, 0.03, 0.0)
	grp.add_child(pad)
	return grp


static func tint_lion_style(root: Node3D, suit_col: Color, shade_col: Color, shoe_col: Color) -> void:
	# Safely tints Sheru Bhai's suit, sunglasses, and sneakers even on custom sheru_bhai.glb!
	if not root:
		return
	_tint_lion_recursive(root, suit_col, shade_col, shoe_col)


static func _tint_lion_recursive(node: Node, suit_col: Color, shade_col: Color, shoe_col: Color) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var lname: String = mi.name.to_lower()
		if mi.mesh:
			var sc: int = mi.mesh.get_surface_count()
			for si in range(sc):
				var base_mat: Material = mi.get_active_material(si)
				if base_mat is StandardMaterial3D:
					var sm: StandardMaterial3D = base_mat as StandardMaterial3D
					var mname: String = sm.resource_name.to_lower()
					var comb: String = lname + " " + mname
					if comb.contains("glass") or comb.contains("shade") or comb.contains("sunglass") or comb.contains("lens") or comb.contains("visor"):
						var dm_g: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
						dm_g.albedo_color = shade_col
						dm_g.metallic = 0.85
						dm_g.roughness = 0.10
						dm_g.emission_enabled = true
						dm_g.emission = shade_col
						dm_g.emission_energy_multiplier = 0.45
						mi.set_surface_override_material(si, dm_g)
					elif comb.contains("shoe") or comb.contains("sneaker") or comb.contains("sole") or comb.contains("boot"):
						var dm_s: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
						dm_s.albedo_color = shoe_col
						dm_s.emission_enabled = true
						dm_s.emission = shoe_col
						dm_s.emission_energy_multiplier = 0.55
						mi.set_surface_override_material(si, dm_s)
					elif comb.contains("suit") or comb.contains("jacket") or comb.contains("coat") or comb.contains("blazer") or comb.contains("pant") or comb.contains("trouser") or comb.contains("vest") or comb.contains("torso"):
						var dm_j: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
						dm_j.albedo_color = suit_col
						dm_j.roughness = 0.34
						mi.set_surface_override_material(si, dm_j)
	for child in node.get_children():
		_tint_lion_recursive(child, suit_col, shade_col, shoe_col)


static func _make_glow_mat(col: Color, energy: float = 2.2, metal: float = 0.35) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = col
	mat.metallic = metal
	mat.roughness = 0.22
	mat.emission_enabled = true
	mat.emission = col
	mat.emission_energy_multiplier = energy
	return mat


static func build_powerup_mesh(pid: String) -> Node3D:
	# Builds unmistakable, distinct 3D power-up shapes so players recognize every buff immediately!
	var grp := Node3D.new()
	var meta: Dictionary = GameData.POWER_UPS.get(pid, GameData.POWER_UPS["magnet"])
	var main_col: Color = meta["color"] as Color
	var main_mat: StandardMaterial3D = _make_glow_mat(main_col, 2.1, 0.45)
	var white_mat: StandardMaterial3D = _make_glow_mat(Color("#f8fafc"), 1.6, 0.85)

	# Glowing horizontal base ring for instant lane readability
	var halo := MeshInstance3D.new()
	var hm := TorusMesh.new()
	hm.inner_radius = 0.72
	hm.outer_radius = 0.86
	halo.mesh = hm
	halo.material_override = _make_glow_mat(main_col, 2.4, 0.2)
	halo.rotation_degrees.x = 0.0
	halo.position.y = -0.35
	grp.add_child(halo)

	if pid == "magnet":
		# Classic U-Shaped Horseshoe Magnet (red body + silver poles!)
		var red_m: StandardMaterial3D = _make_glow_mat(Color("#ef4444"), 1.9, 0.4)
		var bar_b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(1.18, 0.28, 0.32)
		bar_b.mesh = bm
		bar_b.material_override = red_m
		bar_b.position = Vector3(0.0, -0.38, 0.0)
		grp.add_child(bar_b)
		for sx in [-0.46, 0.46]:
			var arm := MeshInstance3D.new()
			var am := BoxMesh.new()
			am.size = Vector3(0.28, 0.90, 0.32)
			arm.mesh = am
			arm.material_override = red_m
			arm.position = Vector3(float(sx), 0.14, 0.0)
			grp.add_child(arm)
			var tip := MeshInstance3D.new()
			var tm := BoxMesh.new()
			tm.size = Vector3(0.30, 0.26, 0.34)
			tip.mesh = tm
			tip.material_override = white_mat
			tip.position = Vector3(float(sx), 0.56, 0.0)
			grp.add_child(tip)
	elif pid == "shield":
		# Luminous Cyan Energy Dome Shield + Vertical Ring
		var shield_m: StandardMaterial3D = _make_glow_mat(Color("#38bdf8"), 2.4, 0.35)
		var ring_v := MeshInstance3D.new()
		var rv := TorusMesh.new()
		rv.inner_radius = 0.52
		rv.outer_radius = 0.68
		rv.rings = 6
		ring_v.mesh = rv
		ring_v.material_override = shield_m
		ring_v.rotation_degrees.x = 90.0
		grp.add_child(ring_v)
		var core := MeshInstance3D.new()
		var cm := SphereMesh.new()
		cm.radius = 0.38
		cm.radial_segments = 10
		cm.rings = 6
		core.mesh = cm
		core.material_override = white_mat
		core.scale = Vector3(0.95, 1.15, 0.35)
		grp.add_child(core)
	elif pid == "jetpack":
		# Twin-Thruster Golden Jetpack with glowing blue/orange flame nozzles!
		var gold_m: StandardMaterial3D = _make_glow_mat(Color("#facc15"), 1.9, 0.85)
		var flame_m: StandardMaterial3D = _make_glow_mat(Color("#38bdf8"), 3.2, 0.0)
		var brace := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(0.86, 0.24, 0.26)
		brace.mesh = brm
		brace.material_override = white_mat
		brace.position = Vector3(0.0, 0.16, 0.0)
		grp.add_child(brace)
		for sx in [-0.36, 0.36]:
			var tank := MeshInstance3D.new()
			var tkm := CylinderMesh.new()
			tkm.top_radius = 0.22
			tkm.bottom_radius = 0.24
			tkm.height = 0.96
			tank.mesh = tkm
			tank.material_override = gold_m
			tank.position = Vector3(float(sx), 0.12, 0.0)
			grp.add_child(tank)
			var nozzle := MeshInstance3D.new()
			var nm := CylinderMesh.new()
			nm.top_radius = 0.18
			nm.bottom_radius = 0.04
			nm.height = 0.52
			nozzle.mesh = nm
			nozzle.material_override = flame_m
			nozzle.position = Vector3(float(sx), -0.58, 0.0)
			grp.add_child(nozzle)
	elif pid == "super_nitro":
		# Angled Orange/Cyan Turbo Nitro Rocket Bottle
		var body := MeshInstance3D.new()
		var bcm := CylinderMesh.new()
		bcm.top_radius = 0.26
		bcm.bottom_radius = 0.30
		bcm.height = 1.05
		body.mesh = bcm
		body.material_override = main_mat
		body.rotation_degrees.z = -24.0
		grp.add_child(body)
		var cap := MeshInstance3D.new()
		var cpm := CylinderMesh.new()
		cpm.top_radius = 0.05
		cpm.bottom_radius = 0.27
		cpm.height = 0.42
		cap.mesh = cpm
		cap.material_override = white_mat
		cap.position = Vector3(0.28, 0.64, 0.0)
		cap.rotation_degrees.z = -24.0
		grp.add_child(cap)
		var jet := MeshInstance3D.new()
		var jm := CylinderMesh.new()
		jm.top_radius = 0.22
		jm.bottom_radius = 0.03
		jm.height = 0.56
		jet.mesh = jm
		jet.material_override = _make_glow_mat(Color("#38bdf8"), 3.2, 0.0)
		jet.position = Vector3(-0.30, -0.66, 0.0)
		jet.rotation_degrees.z = -24.0
		grp.add_child(jet)
	elif pid == "golden_aura":
		# Radiant 2X Golden Crown + Orbiting Star Ring
		var base := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.58
		bm.bottom_radius = 0.48
		bm.height = 0.32
		bm.radial_segments = 8
		base.mesh = bm
		base.material_override = main_mat
		base.position = Vector3(0.0, -0.05, 0.0)
		grp.add_child(base)
		for k in range(5):
			var a: float = float(k) * TAU / 5.0
			var spk := MeshInstance3D.new()
			var sm := CylinderMesh.new()
			sm.top_radius = 0.03
			sm.bottom_radius = 0.14
			sm.height = 0.52
			spk.mesh = sm
			spk.material_override = main_mat
			spk.position = Vector3(cos(a) * 0.42, 0.32, sin(a) * 0.42)
			grp.add_child(spk)
	elif pid == "bodyguard":
		# Sleek Silver/Gold Squad Badge Emblem
		var plate := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(0.86, 0.96, 0.24)
		plate.mesh = pm
		plate.material_override = white_mat
		plate.rotation_degrees.z = 45.0
		grp.add_child(plate)
		var bar_h := MeshInstance3D.new()
		var bhm := BoxMesh.new()
		bhm.size = Vector3(0.68, 0.22, 0.32)
		bar_h.mesh = bhm
		bar_h.material_override = _make_glow_mat(Color("#facc15"), 2.4, 0.8)
		grp.add_child(bar_h)
		var bar_v := MeshInstance3D.new()
		var bvm := BoxMesh.new()
		bvm.size = Vector3(0.22, 0.68, 0.32)
		bar_v.mesh = bvm
		bar_v.material_override = _make_glow_mat(Color("#facc15"), 2.4, 0.8)
		grp.add_child(bar_v)
	else:
		# Royal Escape: Electric Purple Twin Speed Wings + Orb
		var orb := MeshInstance3D.new()
		var om := SphereMesh.new()
		om.radius = 0.36
		orb.mesh = om
		orb.material_override = main_mat
		grp.add_child(orb)
		for sx in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			var wm := BoxMesh.new()
			wm.size = Vector3(0.68, 0.26, 0.14)
			wing.mesh = wm
			wing.material_override = white_mat
			wing.position = Vector3(float(sx) * 0.54, 0.14, 0.0)
			wing.rotation_degrees.z = float(sx) * 22.0
			grp.add_child(wing)
	return grp


static func attach_hypercar_rear_detail(car_root: Node3D, add_flames: bool = true) -> Array[MeshInstance3D]:
	# Bolts motorsport rear fascia details onto custom GLB cars (LED lightbar, diffuser fins,
	# chrome twin exhausts, rear plate, and animated electric blue-violet nitro flames).
	var flames: Array[MeshInstance3D] = []
	if not car_root or car_root.has_node("HyperRearKit"):
		return flames
	var kit := Node3D.new()
	kit.name = "HyperRearKit"
	# Measure car rear bounds roughly using node hierarchy AABBs
	var max_z: float = 2.08
	var width_x: float = 1.92
	var best_z: float = -999.0
	var max_x: float = 0.0
	var stack: Array[Node] = [car_root]
	while stack.size() > 0:
		var cur: Node = stack.pop_back()
		if cur is MeshInstance3D:
			var mi: MeshInstance3D = cur as MeshInstance3D
			if mi.mesh:
				var ab: AABB = mi.get_aabb()
				var end_z: float = ab.position.z + ab.size.z + mi.position.z
				if end_z > best_z and end_z < 3.6:
					best_z = end_z
				var half_w: float = maxf(absf(ab.position.x), absf(ab.position.x + ab.size.x))
				if half_w > max_x and half_w < 1.8:
					max_x = half_w
		for ch in cur.get_children():
			stack.append(ch)
	if best_z > 1.0:
		max_z = best_z
	if max_x > 0.6:
		width_x = clampf(max_x * 1.92, 1.50, 2.35)

	var carbon := StandardMaterial3D.new()
	carbon.albedo_color = Color("#0b0f19")
	carbon.roughness = 0.36
	carbon.metallic = 0.48

	var chrome := StandardMaterial3D.new()
	chrome.albedo_color = Color("#cbd5e1")
	chrome.metallic = 0.92
	chrome.roughness = 0.16

	var led_red := StandardMaterial3D.new()
	led_red.albedo_color = Color("#dc2626")
	led_red.emission_enabled = true
	led_red.emission = Color("#ef233c")
	led_red.emission_energy_multiplier = 1.75

	var led_inner := StandardMaterial3D.new()
	led_inner.albedo_color = Color("#fb7185")
	led_inner.emission_enabled = true
	led_inner.emission = Color("#e11d48")
	led_inner.emission_energy_multiplier = 1.55

	# Flush full-width rear LED taillight fascia tucked below the spoiler deck
	var bar_bg := MeshInstance3D.new()
	var bbm := BoxMesh.new()
	bbm.size = Vector3(width_x * 0.68, 0.12, 0.08)
	bar_bg.mesh = bbm
	bar_bg.material_override = carbon
	bar_bg.position = Vector3(0.0, 0.64, max_z - 0.05)
	kit.add_child(bar_bg)

	var bar_led := MeshInstance3D.new()
	var blm := BoxMesh.new()
	blm.size = Vector3(width_x * 0.62, 0.045, 0.05)
	bar_led.mesh = blm
	bar_led.material_override = led_red
	bar_led.position = Vector3(0.0, 0.64, max_z - 0.01)
	kit.add_child(bar_led)

	# Side sculpted crimson taillight pods
	for sx in [-1.0, 1.0]:
		var blade := MeshInstance3D.new()
		var bdm := BoxMesh.new()
		bdm.size = Vector3(0.20, 0.095, 0.06)
		blade.mesh = bdm
		blade.material_override = led_inner
		blade.position = Vector3(float(sx) * width_x * 0.28, 0.64, max_z - 0.01)
		kit.add_child(blade)

	# Aggressive lower rear diffuser + 4 aero strakes tucked flush
	var diff := MeshInstance3D.new()
	var dfm := BoxMesh.new()
	dfm.size = Vector3(width_x * 0.72, 0.20, 0.12)
	diff.mesh = dfm
	diff.material_override = carbon
	diff.position = Vector3(0.0, 0.28, max_z - 0.04)
	kit.add_child(diff)
	for fin_x in [-0.46, -0.17, 0.17, 0.46]:
		var fin := MeshInstance3D.new()
		var fnm := BoxMesh.new()
		fnm.size = Vector3(0.04, 0.21, 0.18)
		fin.mesh = fnm
		fin.material_override = carbon
		fin.position = Vector3(float(fin_x) * (width_x / 1.92), 0.27, max_z - 0.01)
		kit.add_child(fin)

	# Recessed rear license plate with crisp dark frame
	var plate_frame := MeshInstance3D.new()
	var pfm := BoxMesh.new()
	pfm.size = Vector3(0.58, 0.17, 0.045)
	plate_frame.mesh = pfm
	plate_frame.material_override = carbon
	plate_frame.position = Vector3(0.0, 0.46, max_z - 0.02)
	kit.add_child(plate_frame)

	var plate := MeshInstance3D.new()
	var plm := BoxMesh.new()
	plm.size = Vector3(0.50, 0.12, 0.04)
	plate.mesh = plm
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color("#e2e8f0")
	pmat.roughness = 0.42
	plate.material_override = pmat
	plate.position = Vector3(0.0, 0.46, max_z - 0.005)
	kit.add_child(plate)

	# Twin chrome exhaust pipes + glowing blue/cyan/violet nitro jet cones
	var flame_outer_mat := StandardMaterial3D.new()
	flame_outer_mat.albedo_color = Color(0.18, 0.65, 1.0, 0.85)
	flame_outer_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_outer_mat.emission_enabled = true
	flame_outer_mat.emission = Color("#38bdf8")
	flame_outer_mat.emission_energy_multiplier = 4.2
	flame_outer_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	var flame_core_mat := StandardMaterial3D.new()
	flame_core_mat.albedo_color = Color(0.76, 0.45, 1.0, 0.96)
	flame_core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame_core_mat.emission_enabled = true
	flame_core_mat.emission = Color("#c084fc")
	flame_core_mat.emission_energy_multiplier = 4.8
	flame_core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	for sx in [-1.0, 1.0]:
		var ex_x: float = float(sx) * 0.32
		var pipe := MeshInstance3D.new()
		var pm := CylinderMesh.new()
		pm.top_radius = 0.072
		pm.bottom_radius = 0.080
		pm.height = 0.14
		pm.radial_segments = 12
		pipe.mesh = pm
		pipe.material_override = chrome
		pipe.rotation_degrees.x = 90.0
		pipe.position = Vector3(ex_x, 0.29, max_z + 0.02)
		kit.add_child(pipe)

		if add_flames:
			var f_outer := MeshInstance3D.new()
			var fom := CylinderMesh.new()
			fom.top_radius = 0.015
			fom.bottom_radius = 0.115
			fom.height = 1.65
			fom.radial_segments = 12
			f_outer.mesh = fom
			f_outer.material_override = flame_outer_mat
			f_outer.rotation_degrees.x = 90.0
			f_outer.position = Vector3(ex_x, 0.31, max_z + 0.94)
			f_outer.visible = false
			kit.add_child(f_outer)
			flames.append(f_outer)

			var f_core := MeshInstance3D.new()
			var fcm := CylinderMesh.new()
			fcm.top_radius = 0.01
			fcm.bottom_radius = 0.065
			fcm.height = 1.15
			fcm.radial_segments = 10
			f_core.mesh = fcm
			f_core.material_override = flame_core_mat
			f_core.rotation_degrees.x = 90.0
			f_core.position = Vector3(ex_x, 0.31, max_z + 0.68)
			f_core.visible = false
			kit.add_child(f_core)
			flames.append(f_core)

	car_root.add_child(kit)
	return flames


