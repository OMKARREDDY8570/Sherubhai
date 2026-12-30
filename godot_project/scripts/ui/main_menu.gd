extends Control

# Main Menu using the generated Mumbai Marine Drive key art and Sheru Bhai icon,
# with built-in Garage, Modes, Daily Rewards, and Settings tabs.

var _coins_lbl: Label
var _mode_btn: Button
var _biome_btn: Button
var _weather_btn: Button
var _daily_btn: Button
var _garage_panel: PanelContainer
var _garage_list: VBoxContainer


func _ready() -> void:
	# Background key art (zero blurry voids)
	var bg := TextureRect.new()
	bg.texture = load("res://assets/title_backdrop.jpg") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Dark gradient scrim on left side for crisp readability
	var scrim := ColorRect.new()
	scrim.color = Color(0.05, 0.04, 0.03, 0.68)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_top", 32)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_bottom", 32)
	add_child(margin)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 32)
	margin.add_child(layout)

	# LEFT COLUMN: Sheru Bhai Icon + Title + Play & Mode Selectors
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 14)
	layout.add_child(left)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	left.add_child(header)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/icon.png") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(96, 96)
	header.add_child(icon)

	var titles := VBoxContainer.new()
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	header.add_child(titles)

	var h1 := Label.new()
	h1.text = "SHERU BHAI"
	h1.add_theme_font_size_override("font_size", 46)
	h1.add_theme_color_override("font_color", Color("#faf5eb"))
	titles.add_child(h1)

	var sub := Label.new()
	sub.text = "THE BILLIONAIRE RUSH"
	sub.add_theme_font_size_override("font_size", 20)
	sub.add_theme_color_override("font_color", Color("#f5c64c"))
	titles.add_child(sub)

	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 18)
	_coins_lbl.add_theme_color_override("font_color", Color("#f7c957"))
	left.add_child(_coins_lbl)

	var play_btn := Button.new()
	play_btn.text = "PLAY NOW"
	play_btn.custom_minimum_size = Vector2(280, 56)
	play_btn.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/game.tscn"))
	left.add_child(play_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	left.add_child(row)

	_mode_btn = Button.new()
	_mode_btn.custom_minimum_size = Vector2(180, 44)
	_mode_btn.pressed.connect(_cycle_mode)
	row.add_child(_mode_btn)

	_biome_btn = Button.new()
	_biome_btn.custom_minimum_size = Vector2(180, 44)
	_biome_btn.pressed.connect(_cycle_biome)
	row.add_child(_biome_btn)

	_weather_btn = Button.new()
	_weather_btn.custom_minimum_size = Vector2(120, 44)
	_weather_btn.pressed.connect(_cycle_weather)
	row.add_child(_weather_btn)

	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 10)
	left.add_child(actions)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(140, 44)
	garage_btn.pressed.connect(func():
		_garage_panel.visible = not _garage_panel.visible
		_refresh_garage()
	)
	actions.add_child(garage_btn)

	_daily_btn = Button.new()
	_daily_btn.custom_minimum_size = Vector2(160, 44)
	_daily_btn.pressed.connect(func():
		SaveManager.claim_daily()
		_refresh_labels()
	)
	actions.add_child(_daily_btn)

	# RIGHT COLUMN: Toggleable Garage Panel
	_garage_panel = PanelContainer.new()
	_garage_panel.visible = false
	_garage_panel.custom_minimum_size = Vector2(360, 420)
	layout.add_child(_garage_panel)

	var g_scroll := ScrollContainer.new()
	_garage_panel.add_child(g_scroll)
	_garage_list = VBoxContainer.new()
	_garage_list.add_theme_constant_override("separation", 8)
	_garage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_scroll.add_child(_garage_list)

	_refresh_labels()


func _cycle_mode() -> void:
	var ids: Array[String] = []
	for m in GameData.GAME_MODES:
		ids.append(str(m["id"]))
	var idx: int = (ids.find(GameData.selected_mode) + 1) % ids.size()
	GameData.selected_mode = ids[idx]
	_refresh_labels()


func _cycle_biome() -> void:
	var idx: int = (GameData.BIOME_ORDER.find(GameData.selected_biome) + 1) % GameData.BIOME_ORDER.size()
	GameData.selected_biome = GameData.BIOME_ORDER[idx]
	_refresh_labels()


func _cycle_weather() -> void:
	var ws: Array[String] = ["sunset", "day", "night", "monsoon"]
	var idx: int = (ws.find(GameData.selected_weather) + 1) % ws.size()
	GameData.selected_weather = ws[idx]
	_refresh_labels()


func _refresh_labels() -> void:
	_coins_lbl.text = "Coins: %d   ·   Best Score: %d" % [int(SaveManager.data["coins"]), int(SaveManager.data["best_score"])]
	var mode_name: String = GameData.selected_mode
	for m in GameData.GAME_MODES:
		if str(m["id"]) == GameData.selected_mode:
			mode_name = str(m["name"])
	_mode_btn.text = "Mode: %s" % mode_name
	_biome_btn.text = "World: %s" % str(GameData.BIOMES[GameData.selected_biome]["name"])
	_weather_btn.text = GameData.selected_weather.capitalize()
	if SaveManager.can_claim_daily():
		var amt: int = GameData.DAILY_REWARDS[int(SaveManager.data["daily_day"])]
		_daily_btn.text = "CLAIM +%d" % amt
		_daily_btn.disabled = false
	else:
		_daily_btn.text = "CLAIMED TODAY"
		_daily_btn.disabled = true


func _refresh_garage() -> void:
	for child in _garage_list.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "BILLIONAIRE GARAGE"
	title.add_theme_font_size_override("font_size", 20)
	_garage_list.add_child(title)

	for v in GameData.VEHICLES:
		var vid: String = str(v["id"])
		var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
		var equipped: bool = (str(SaveManager.data["selected_vehicle"]) == vid)
		var btn: Button = Button.new()
		if equipped:
			btn.text = "%s (EQUIPPED)" % v["name"]
		elif owned:
			btn.text = "SELECT %s" % v["name"]
		else:
			btn.text = "BUY %s · %d Coins" % [v["name"], int(v["price"])]
		btn.pressed.connect(func():
			if owned:
				SaveManager.data["selected_vehicle"] = vid
				SaveManager.persist()
			elif int(SaveManager.data["coins"]) >= int(v["price"]):
				SaveManager.data["coins"] = int(SaveManager.data["coins"]) - int(v["price"])
				SaveManager.data["unlocked_vehicles"].append(vid)
				SaveManager.data["selected_vehicle"] = vid
				SaveManager.persist()
			_refresh_labels()
			_refresh_garage()
		)
		_garage_list.add_child(btn)
