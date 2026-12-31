class_name SettingsPanel
extends PanelContainer

# Reusable glossy arcade Settings panel for BOTH Main Menu and in-game Pause Menu.
# Supports live BGM & SFX volume sliders, mute, steering sensitivity, graphics quality,
# touch button size/opacity/height/swap, reset, and launching live drag-and-drop Edit Controls mode.

signal closed
signal controls_changed
signal edit_controls_requested

var _show_edit_controls: bool = false
var _music_lbl: Label
var _sfx_lbl: Label
var _sens_lbl: Label
var _scale_lbl: Label
var _lift_lbl: Label
var _opacity_lbl: Label
var _mute_btn: Button
var _touch_btn: Button
var _swap_btn: Button
var _gfx_btn: Button
var _music_slider: HSlider
var _sfx_slider: HSlider
var _sens_slider: HSlider
var _scale_slider: HSlider
var _lift_slider: HSlider
var _opacity_slider: HSlider


func setup(include_edit_button: bool) -> void:
	_show_edit_controls = include_edit_button
	custom_minimum_size = Vector2(460, 440)
	size = Vector2(460, 440)
	UiTheme.style_modal_panel(self)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 10)
	add_child(outer)

	var header := HBoxContainer.new()
	outer.add_child(header)
	var title := Label.new()
	title.text = "SETTINGS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", UiTheme.COLOR_GOLD)
	title.add_theme_color_override("font_outline_color", UiTheme.COLOR_OUTLINE)
	title.add_theme_constant_override("outline_size", 4)
	header.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "DONE"
	close_btn.custom_minimum_size = Vector2(96, 40)
	UiTheme.style_play_button(close_btn, 16)
	close_btn.pressed.connect(func():
		SaveManager.persist()
		closed.emit()
	)
	header.add_child(close_btn)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(416, 330)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	outer.add_child(scroll)

	var body := VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 10)
	scroll.add_child(body)

	# --- AUDIO SECTION ---
	_add_section(body, "AUDIO", UiTheme.COLOR_GOLD)

	var music_row: Dictionary = _add_slider_row(body, "BGM", 0.0, 1.0, 0.05, UiTheme.COLOR_GOLD)
	_music_lbl = music_row["label"] as Label
	_music_slider = music_row["slider"] as HSlider
	_music_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["music_volume"] = v
		if v > 0.01 and bool(SaveManager.data["settings"]["muted"]):
			SaveManager.data["settings"]["muted"] = false
			_refresh_toggles()
		_music_lbl.text = "BGM  %d%%" % int(roundf(v * 100.0))
	)
	_music_slider.drag_ended.connect(func(_changed: bool): SaveManager.persist())

	var sfx_row: Dictionary = _add_slider_row(body, "SFX", 0.0, 1.0, 0.05, UiTheme.COLOR_CYAN)
	_sfx_lbl = sfx_row["label"] as Label
	_sfx_slider = sfx_row["slider"] as HSlider
	_sfx_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["sfx_volume"] = v
		if v > 0.01 and bool(SaveManager.data["settings"]["muted"]):
			SaveManager.data["settings"]["muted"] = false
			_refresh_toggles()
		_sfx_lbl.text = "SFX  %d%%" % int(roundf(v * 100.0))
	)
	_sfx_slider.drag_ended.connect(func(_changed: bool):
		AudioManager.play_coin(3)
		SaveManager.persist()
	)

	var audio_toggles := HBoxContainer.new()
	audio_toggles.add_theme_constant_override("separation", 8)
	body.add_child(audio_toggles)
	_mute_btn = Button.new()
	_mute_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mute_btn.custom_minimum_size = Vector2(140, 42)
	_mute_btn.pressed.connect(func():
		SaveManager.data["settings"]["muted"] = not bool(SaveManager.data["settings"]["muted"])
		SaveManager.persist()
		_refresh_toggles()
		controls_changed.emit()
	)
	audio_toggles.add_child(_mute_btn)

	_gfx_btn = Button.new()
	_gfx_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_gfx_btn.custom_minimum_size = Vector2(140, 42)
	_gfx_btn.pressed.connect(func():
		var qs: Array[String] = ["medium", "low", "high"]
		var cur: String = str(SaveManager.data["settings"].get("graphics", "medium"))
		var nxt: String = qs[(qs.find(cur) + 1) % qs.size()]
		SaveManager.data["settings"]["graphics"] = nxt
		SaveManager.persist()
		PerfManager.apply_graphics_preset(nxt)
		_refresh_toggles()
	)
	audio_toggles.add_child(_gfx_btn)

	# --- CONTROLS SECTION ---
	_add_section(body, "CONTROLS", UiTheme.COLOR_CYAN)

	var scale_row: Dictionary = _add_slider_row(body, "SIZE", 0.85, 1.65, 0.05, UiTheme.COLOR_PLAY_GREEN)
	_scale_lbl = scale_row["label"] as Label
	_scale_slider = scale_row["slider"] as HSlider
	_scale_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["control_scale"] = v
		_scale_lbl.text = "BUTTON SIZE  %d%%" % int(roundf(v * 100.0))
		controls_changed.emit()
	)
	_scale_slider.drag_ended.connect(func(_changed: bool): SaveManager.persist())

	var lift_row: Dictionary = _add_slider_row(body, "HEIGHT", 0.0, 96.0, 4.0, UiTheme.COLOR_GOLD)
	_lift_lbl = lift_row["label"] as Label
	_lift_slider = lift_row["slider"] as HSlider
	_lift_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["control_lift"] = v
		_lift_lbl.text = "BOTTOM LIFT  %dpx" % int(roundf(v))
		controls_changed.emit()
	)
	_lift_slider.drag_ended.connect(func(_changed: bool): SaveManager.persist())

	var op_row: Dictionary = _add_slider_row(body, "OPACITY", 0.40, 1.0, 0.05, UiTheme.COLOR_PURPLE)
	_opacity_lbl = op_row["label"] as Label
	_opacity_slider = op_row["slider"] as HSlider
	_opacity_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["control_opacity"] = v
		_opacity_lbl.text = "OPACITY  %d%%" % int(roundf(v * 100.0))
		controls_changed.emit()
	)
	_opacity_slider.drag_ended.connect(func(_changed: bool): SaveManager.persist())

	var sens_row: Dictionary = _add_slider_row(body, "STEER", 0.6, 1.8, 0.1, UiTheme.COLOR_ORANGE)
	_sens_lbl = sens_row["label"] as Label
	_sens_slider = sens_row["slider"] as HSlider
	_sens_slider.value_changed.connect(func(v: float):
		SaveManager.data["settings"]["steering_sensitivity"] = v
		_sens_lbl.text = "STEER SENS  %.1fx" % v
	)
	_sens_slider.drag_ended.connect(func(_changed: bool): SaveManager.persist())

	var ctrl_toggles := HBoxContainer.new()
	ctrl_toggles.add_theme_constant_override("separation", 8)
	body.add_child(ctrl_toggles)
	_touch_btn = Button.new()
	_touch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_touch_btn.custom_minimum_size = Vector2(140, 42)
	_touch_btn.pressed.connect(func():
		SaveManager.data["settings"]["touch_controls"] = not bool(SaveManager.data["settings"]["touch_controls"])
		SaveManager.persist()
		_refresh_toggles()
		controls_changed.emit()
	)
	ctrl_toggles.add_child(_touch_btn)

	_swap_btn = Button.new()
	_swap_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_swap_btn.custom_minimum_size = Vector2(140, 42)
	_swap_btn.pressed.connect(func():
		SaveManager.data["settings"]["swap_controls"] = not bool(SaveManager.data["settings"].get("swap_controls", false))
		SaveManager.data["settings"]["btn_offsets"] = {}
		SaveManager.persist()
		_refresh_toggles()
		controls_changed.emit()
	)
	ctrl_toggles.add_child(_swap_btn)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	body.add_child(action_row)

	if _show_edit_controls:
		var edit_btn := Button.new()
		edit_btn.text = "EDIT LAYOUT"
		edit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit_btn.custom_minimum_size = Vector2(160, 46)
		UiTheme.style_gold_cta(edit_btn, 14, 15)
		edit_btn.pressed.connect(func():
			SaveManager.persist()
			edit_controls_requested.emit()
		)
		action_row.add_child(edit_btn)

	var reset_btn := Button.new()
	reset_btn.text = "RESET CONTROLS"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reset_btn.custom_minimum_size = Vector2(150, 46)
	UiTheme.style_glass_button(reset_btn, UiTheme.COLOR_ORANGE, 14, 13)
	reset_btn.pressed.connect(func():
		SaveManager.data["settings"]["control_scale"] = 1.34
		SaveManager.data["settings"]["control_opacity"] = 0.94
		SaveManager.data["settings"]["control_lift"] = 34.0
		SaveManager.data["settings"]["swap_controls"] = false
		SaveManager.data["settings"]["steering_sensitivity"] = 1.0
		SaveManager.data["settings"]["btn_offsets"] = {}
		SaveManager.data["settings"]["touch_controls"] = true
		SaveManager.persist()
		refresh_values()
		controls_changed.emit()
	)
	action_row.add_child(reset_btn)

	refresh_values()


func _add_section(parent: VBoxContainer, txt: String, col: Color) -> void:
	var lbl := Label.new()
	lbl.text = txt
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_color_override("font_outline_color", UiTheme.COLOR_OUTLINE)
	lbl.add_theme_constant_override("outline_size", 3)
	parent.add_child(lbl)


func _add_slider_row(parent: VBoxContainer, title_txt: String, min_v: float, max_v: float, step_v: float, fill_col: Color) -> Dictionary:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	parent.add_child(box)

	var lbl := Label.new()
	lbl.text = title_txt
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", UiTheme.COLOR_TEXT)
	box.add_child(lbl)

	var slider := HSlider.new()
	slider.min_value = min_v
	slider.max_value = max_v
	slider.step = step_v
	slider.custom_minimum_size = Vector2(360, 32)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var track := StyleBoxFlat.new()
	track.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	track.border_color = Color(1.0, 1.0, 1.0, 0.20)
	track.set_border_width_all(1)
	track.set_corner_radius_all(6)
	track.content_margin_top = 5.0
	track.content_margin_bottom = 5.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(6)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	box.add_child(slider)
	return {"label": lbl, "slider": slider}


func refresh_values() -> void:
	var s: Dictionary = SaveManager.data["settings"]
	var mv: float = float(s.get("music_volume", 0.65))
	var sv: float = float(s.get("sfx_volume", 0.85))
	var sens: float = float(s.get("steering_sensitivity", 1.0))
	var sc: float = float(s.get("control_scale", 1.34))
	var lift: float = float(s.get("control_lift", 34.0))
	var op: float = float(s.get("control_opacity", 0.94))

	_music_slider.set_value_no_signal(mv)
	_music_lbl.text = "BGM  %d%%" % int(roundf(mv * 100.0))
	_sfx_slider.set_value_no_signal(sv)
	_sfx_lbl.text = "SFX  %d%%" % int(roundf(sv * 100.0))
	_sens_slider.set_value_no_signal(sens)
	_sens_lbl.text = "STEER SENS  %.1fx" % sens
	_scale_slider.set_value_no_signal(sc)
	_scale_lbl.text = "BUTTON SIZE  %d%%" % int(roundf(sc * 100.0))
	_lift_slider.set_value_no_signal(lift)
	_lift_lbl.text = "BOTTOM LIFT  %dpx" % int(roundf(lift))
	_opacity_slider.set_value_no_signal(op)
	_opacity_lbl.text = "OPACITY  %d%%" % int(roundf(op * 100.0))
	_refresh_toggles()


func _refresh_toggles() -> void:
	var s: Dictionary = SaveManager.data["settings"]
	var muted: bool = bool(s.get("muted", false))
	var touch_on: bool = bool(s.get("touch_controls", true))
	var swapped: bool = bool(s.get("swap_controls", false))
	var gfx: String = str(s.get("graphics", "medium")).to_upper()

	_mute_btn.text = "SOUND: MUTED" if muted else "SOUND: ON"
	UiTheme.style_glass_button(_mute_btn, UiTheme.COLOR_RED if muted else UiTheme.COLOR_GREEN, 12, 13)

	_gfx_btn.text = "GFX: %s" % gfx
	UiTheme.style_glass_button(_gfx_btn, UiTheme.COLOR_CYAN, 12, 13)

	_touch_btn.text = "TOUCH: ON" if touch_on else "TOUCH: OFF"
	UiTheme.style_glass_button(_touch_btn, UiTheme.COLOR_GREEN if touch_on else UiTheme.COLOR_RED, 12, 13)

	_swap_btn.text = "HANDS: SWAP" if swapped else "HANDS: STD"
	UiTheme.style_glass_button(_swap_btn, UiTheme.COLOR_PURPLE if swapped else UiTheme.COLOR_CYAN, 12, 13)
