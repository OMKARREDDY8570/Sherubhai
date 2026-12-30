extends Control

# Luxury Mobile Game Main Menu featuring compact beveled Gold Play button,
# glassmorphic gold-bordered action buttons, framed lion emblem, Garage drawer, and async scene loading.

var _coins_lbl: Label
var _best_lbl: Label
var _mode_btn: Button
var _biome_btn: Button
var _weather_btn: Button
var _quality_btn: Button
var _daily_btn: Button
var _play_btn: Button
var _garage_panel: PanelContainer
var _garage_list: VBoxContainer
var _loading_lbl: Label


func _ready() -> void:
	# Key art background
	var bg := TextureRect.new()
	bg.texture = load("res://assets/title_backdrop.jpg") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Rich left-weighted dark vignette scrim so key art shines brightly on the right
	var scrim := ColorRect.new()
	scrim.color = Color(0.04, 0.04, 0.07, 0.56)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(scrim)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 44)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_right", 44)
	margin.add_theme_constant_override("margin_bottom", 26)
	add_child(margin)

	var layout := HBoxContainer.new()
	layout.add_theme_constant_override("separation", 28)
	margin.add_child(layout)

	# LEFT COLUMN: Hero Brand + Stats Badges + Compact Gold Play Button + Sleek Selectors
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 14)
	layout.add_child(left)

	# Title Row with gold-framed icon badge
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 18)
	left.add_child(header)

	var icon_frame := PanelContainer.new()
	UiTheme.style_hud_panel(icon_frame, UiTheme.COLOR_GOLD, 18, 4, 4)
	header.add_child(icon_frame)

	var icon := TextureRect.new()
	icon.texture = load("res://assets/icon.png") as Texture2D
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(92, 92)
	icon_frame.add_child(icon)

	var titles := VBoxContainer.new()
	titles.alignment = BoxContainer.ALIGNMENT_CENTER
	titles.add_theme_constant_override("separation", 2)
	header.add_child(titles)

	var h1 := Label.new()
	h1.text = "SHERU BHAI"
	h1.add_theme_font_size_override("font_size", 48)
	h1.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	h1.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.7))
	h1.add_theme_constant_override("shadow_offset_y", 3)
	titles.add_child(h1)

	var sub := Label.new()
	sub.text = "THE BILLIONAIRE RUSH"
	sub.add_theme_font_size_override("font_size", 18)
	sub.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	titles.add_child(sub)

	# Sleek Currency & Best Score Badges
	var stats_row := HBoxContainer.new()
	stats_row.add_theme_constant_override("separation", 10)
	left.add_child(stats_row)

	var coin_badge := PanelContainer.new()
	UiTheme.style_hud_panel(coin_badge, UiTheme.COLOR_GOLD, 12, 14, 6)
	stats_row.add_child(coin_badge)
	_coins_lbl = Label.new()
	_coins_lbl.add_theme_font_size_override("font_size", 16)
	_coins_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	coin_badge.add_child(_coins_lbl)

	var best_badge := PanelContainer.new()
	UiTheme.style_hud_panel(best_badge, Color(0.96, 0.76, 0.26, 0.45), 12, 14, 6)
	stats_row.add_child(best_badge)
	_best_lbl = Label.new()
	_best_lbl.add_theme_font_size_override("font_size", 16)
	_best_lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	best_badge.add_child(_best_lbl)

	# COMPACT BOLD GOLD HERO PLAY BUTTON (no stretched grey box!)
	var play_row := HBoxContainer.new()
	play_row.add_theme_constant_override("separation", 12)
	left.add_child(play_row)

	_play_btn = Button.new()
	_play_btn.text = "PLAY NOW"
	_play_btn.custom_minimum_size = Vector2(240, 62)
	_play_btn.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UiTheme.style_gold_cta(_play_btn, 18, 24)
	_play_btn.pressed.connect(_on_play_pressed)
	play_row.add_child(_play_btn)

	var garage_btn := Button.new()
	garage_btn.text = "GARAGE"
	garage_btn.custom_minimum_size = Vector2(142, 62)
	UiTheme.style_glass_button(garage_btn, UiTheme.COLOR_GOLD, 18, 17, 20, 12)
	garage_btn.pressed.connect(func():
		_garage_panel.visible = not _garage_panel.visible
		_refresh_garage()
	)
	play_row.add_child(garage_btn)

	_daily_btn = Button.new()
	_daily_btn.custom_minimum_size = Vector2(156, 62)
	UiTheme.style_glass_button(_daily_btn, UiTheme.COLOR_ORANGE, 18, 15, 16, 12)
	_daily_btn.pressed.connect(func():
		SaveManager.claim_daily()
		_refresh_labels()
	)
	play_row.add_child(_daily_btn)

	_loading_lbl = Label.new()
	_loading_lbl.text = ""
	_loading_lbl.add_theme_font_size_override("font_size", 14)
	_loading_lbl.add_theme_color_override("font_color", UiTheme.COLOR_GOLD_LIGHT)
	left.add_child(_loading_lbl)

	# Styled Mode / World / Weather / Graphics Selector Strip
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	left.add_child(row)

	_mode_btn = Button.new()
	_mode_btn.custom_minimum_size = Vector2(170, 44)
	UiTheme.style_glass_button(_mode_btn, Color(0.96, 0.76, 0.26, 0.45), 12, 14, 14, 8)
	_mode_btn.pressed.connect(_cycle_mode)
	row.add_child(_mode_btn)

	_biome_btn = Button.new()
	_biome_btn.custom_minimum_size = Vector2(195, 44)
	UiTheme.style_glass_button(_biome_btn, Color(0.22, 0.74, 0.97, 0.55), 12, 14, 14, 8)
	_biome_btn.pressed.connect(_cycle_biome)
	row.add_child(_biome_btn)

	_weather_btn = Button.new()
	_weather_btn.custom_minimum_size = Vector2(118, 44)
	UiTheme.style_glass_button(_weather_btn, Color(0.98, 0.57, 0.24, 0.55), 12, 14, 14, 8)
	_weather_btn.pressed.connect(_cycle_weather)
	row.add_child(_weather_btn)

	_quality_btn = Button.new()
	_quality_btn.custom_minimum_size = Vector2(118, 44)
	UiTheme.style_glass_button(_quality_btn, Color(0.55, 0.85, 0.6, 0.55), 12, 14, 14, 8)
	_quality_btn.pressed.connect(_cycle_quality)
	row.add_child(_quality_btn)

	# RIGHT COLUMN: Toggleable Styled Garage Card
	_garage_panel = PanelContainer.new()
	_garage_panel.visible = false
	_garage_panel.custom_minimum_size = Vector2(360, 440)
	_garage_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_modal_panel(_garage_panel)
	layout.add_child(_garage_panel)

	var g_scroll := ScrollContainer.new()
	g_scroll.custom_minimum_size = Vector2(310, 390)
	_garage_panel.add_child(g_scroll)
	_garage_list = VBoxContainer.new()
	_garage_list.add_theme_constant_override("separation", 10)
	_garage_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_scroll.add_child(_garage_list)

	_refresh_labels()


func _on_play_pressed() -> void:
	_play_btn.disabled = true
	_play_btn.text = "LOADING..."
	_loading_lbl.text = "Streaming Indian highway assets..."
	PerfManager.load_scene_async("res://scenes/game.tscn")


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


func _cycle_quality() -> void:
	var qs: Array[String] = ["medium", "low", "high"]
	var cur: String = str(SaveManager.data["settings"].get("graphics", "medium"))
	var idx: int = (qs.find(cur) + 1) % qs.size()
	SaveManager.data["settings"]["graphics"] = qs[idx]
	SaveManager.persist()
	PerfManager.apply_graphics_preset(qs[idx])
	_refresh_labels()


func _refresh_labels() -> void:
	_coins_lbl.text = "COINS  %d" % int(SaveManager.data["coins"])
	_best_lbl.text = "BEST  %d" % int(SaveManager.data["best_score"])
	var mode_name: String = GameData.selected_mode
	for m in GameData.GAME_MODES:
		if str(m["id"]) == GameData.selected_mode:
			mode_name = str(m["name"])
	_mode_btn.text = mode_name
	_biome_btn.text = str(GameData.BIOMES[GameData.selected_biome]["name"])
	_weather_btn.text = GameData.selected_weather.capitalize()
	var gfx: String = str(SaveManager.data["settings"].get("graphics", "medium"))
	_quality_btn.text = "GFX: %s" % gfx.to_upper()
	if SaveManager.can_claim_daily():
		var amt: int = GameData.DAILY_REWARDS[int(SaveManager.data["daily_day"])]
		_daily_btn.text = "CLAIM +%d" % amt
		_daily_btn.disabled = false
	else:
		_daily_btn.text = "DAILY CLAIMED"
		_daily_btn.disabled = true


func _refresh_garage() -> void:
	for child in _garage_list.get_children():
		child.queue_free()
	var title := Label.new()
	title.text = "BILLIONAIRE GARAGE"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	_garage_list.add_child(title)

	for v in GameData.VEHICLES:
		var vid: String = str(v["id"])
		var owned: bool = SaveManager.data["unlocked_vehicles"].has(vid)
		var equipped: bool = (str(SaveManager.data["selected_vehicle"]) == vid)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(280, 52)
		if equipped:
			btn.text = "%s  ·  EQUIPPED" % str(v["name"])
			UiTheme.style_gold_cta(btn, 12, 14)
		elif owned:
			btn.text = "SELECT  %s" % str(v["name"])
			UiTheme.style_glass_button(btn, UiTheme.COLOR_CYAN, 12, 14, 14, 10)
		else:
			btn.text = "BUY %s  (%d)" % [str(v["name"]), int(v["price"])]
			UiTheme.style_glass_button(btn, UiTheme.COLOR_GOLD, 12, 14, 14, 10)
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
