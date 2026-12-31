extends Node

# Modern esports / Asphalt-style UI theme with sharp beveled racing chamfers,
# asymmetric diagonal action pills, frosted dark glass panels, glowing rims,
# soft ambient shadows, and snappy spring click feedback + mobile haptics.

const COLOR_GOLD := Color("#f7c948")
const COLOR_GOLD_DARK := Color("#b88208")
const COLOR_GOLD_LIGHT := Color("#fff0a8")
const COLOR_PLAY_GREEN := Color("#10b981")
const COLOR_PLAY_GREEN_DARK := Color("#047857")
const COLOR_PLAY_GREEN_LIGHT := Color("#34d399")
const COLOR_CYAN := Color("#22d3ee")
const COLOR_ORANGE := Color("#fb923c")
const COLOR_PURPLE := Color("#a78bfa")
const COLOR_RED := Color("#f43f5e")
const COLOR_GREEN := Color("#22c55e")
const COLOR_OUTLINE := Color(0.03, 0.06, 0.12, 0.92)
const COLOR_BG_GLASS := Color(0.04, 0.08, 0.16, 0.74)
const COLOR_BG_DARK := Color(0.03, 0.06, 0.13, 0.90)
const COLOR_TEXT := Color("#f8fafc")
const COLOR_TEXT_MUTED := Color("#cbd5e1")
const COLOR_TEXT_DARK := Color("#09111f")


func make_chamfer_box(
	bg: Color,
	border: Color,
	cut: int = 16,
	small_cut: int = 4,
	border_w: int = 2,
	pad_x: int = 20,
	pad_y: int = 10,
	shadow_col: Color = Color(0.0, 0.0, 0.0, 0.40),
	shadow_sz: int = 16
) -> StyleBoxFlat:
	# Modern angled racing button shape using diagonal 45-degree beveled corners (corner_detail = 1)
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = border_w + 1
	sb.corner_detail = 1
	sb.corner_radius_top_left = cut
	sb.corner_radius_bottom_right = cut
	sb.corner_radius_top_right = small_cut
	sb.corner_radius_bottom_left = small_cut
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.shadow_color = shadow_col
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0.0, 6.0)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


func make_sleek_box(
	bg: Color,
	border: Color,
	radius: int = 14,
	border_w: int = 1,
	pad_x: int = 18,
	pad_y: int = 10,
	shadow_sz: int = 14,
	shadow_alpha: float = 0.36
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0.0, 6.0)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


func make_arcade_box(
	bg: Color,
	border: Color,
	bottom_lip: int = 2,
	radius: int = 14,
	border_w: int = 1,
	pad_x: int = 18,
	pad_y: int = 10
) -> StyleBoxFlat:
	return make_chamfer_box(bg, border, maxi(8, mini(radius, 18)), 4, maxi(1, mini(border_w, 2)), pad_x, pad_y, Color(0.0, 0.0, 0.0, 0.36), 12 + maxi(0, bottom_lip))


func attach_juice(btn: Button, haptic_ms: int = 14) -> void:
	if btn.has_meta("juiced"):
		return
	btn.set_meta("juiced", true)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.93, 0.93), 0.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		AudioManager.play_click()
		if OS.has_feature("mobile") and haptic_ms > 0:
			Input.vibrate_handheld(haptic_ms)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.04, 1.04), 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			btn.pivot_offset = btn.size * 0.5
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.08)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	)


func style_play_button(btn: Button, font_size: int = 28) -> void:
	var rim_norm := Color(0.68, 1.0, 0.86, 0.90)
	var rim_hover := Color.WHITE
	var n := make_chamfer_box(COLOR_PLAY_GREEN, rim_norm, 22, 6, 2, 34, 14, Color(0.06, 0.78, 0.54, 0.52), 20)
	var h := make_chamfer_box(COLOR_PLAY_GREEN_LIGHT, rim_hover, 22, 6, 2, 34, 14, Color(0.20, 0.94, 0.68, 0.60), 24)
	var p := make_chamfer_box(COLOR_PLAY_GREEN_DARK, rim_norm, 22, 6, 2, 34, 15, Color(0.04, 0.55, 0.38, 0.38), 10)
	var d := make_chamfer_box(Color(0.14, 0.20, 0.26, 0.70), Color(1.0, 1.0, 1.0, 0.14), 22, 6, 1, 34, 14, Color(0.0, 0.0, 0.0, 0.2), 6)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT)
	btn.add_theme_color_override("font_pressed_color", Color("#ecfdf5"))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.18, 0.13, 0.65))
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 22)


func style_gold_cta(btn: Button, radius: int = 18, font_size: int = 18) -> void:
	var cut: int = maxi(10, mini(radius, 22))
	var rim := Color(1.0, 0.97, 0.80, 0.92)
	var n := make_chamfer_box(COLOR_GOLD, rim, cut, 5, 2, 24, 11, Color(0.96, 0.74, 0.16, 0.45), 18)
	var h := make_chamfer_box(COLOR_GOLD_LIGHT, Color.WHITE, cut, 5, 2, 24, 11, Color(1.0, 0.85, 0.30, 0.55), 22)
	var p := make_chamfer_box(COLOR_GOLD_DARK, rim, cut, 5, 2, 24, 12, Color(0.75, 0.50, 0.05, 0.30), 8)
	var d := make_chamfer_box(Color(0.20, 0.22, 0.28, 0.68), Color(1.0, 1.0, 1.0, 0.14), cut, 5, 1, 24, 11, Color(0.0, 0.0, 0.0, 0.2), 6)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.78, 0.82, 0.88, 0.65))
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 18)


func style_glass_button(
	btn: Button,
	border: Color = Color("#38bdf8"),
	radius: int = 16,
	font_size: int = 14,
	pad_x: int = 18,
	pad_y: int = 10
) -> void:
	var cut: int = maxi(8, mini(radius, 18))
	var fill := Color(
		lerpf(0.05, border.r, 0.20),
		lerpf(0.09, border.g, 0.20),
		lerpf(0.17, border.b, 0.26),
		0.78
	)
	var rim := Color(border.r, border.g, border.b, 0.72)
	var rim_hi := Color(border.lightened(0.35).r, border.lightened(0.35).g, border.lightened(0.35).b, 0.96)
	var fill_hover := Color(
		lerpf(0.09, border.r, 0.34),
		lerpf(0.14, border.g, 0.34),
		lerpf(0.24, border.b, 0.40),
		0.90
	)
	var n := make_chamfer_box(fill, rim, cut, 4, 1, pad_x, pad_y, Color(border.r, border.g, border.b, 0.22), 12)
	var h := make_chamfer_box(fill_hover, rim_hi, cut, 4, 2, pad_x, pad_y, Color(border.r, border.g, border.b, 0.34), 16)
	var p := make_chamfer_box(fill.darkened(0.18), border, cut, 4, 2, pad_x, pad_y + 1, Color(0.0, 0.0, 0.0, 0.24), 6)
	var d := make_chamfer_box(Color(0.08, 0.11, 0.17, 0.50), Color(1.0, 1.0, 1.0, 0.10), cut, 4, 1, pad_x, pad_y, Color(0.0, 0.0, 0.0, 0.14), 4)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", border.lightened(0.3))
	btn.add_theme_color_override("font_disabled_color", Color(0.70, 0.76, 0.85, 0.48))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.45))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 14)


func style_locked_button(btn: Button, radius: int = 18, font_size: int = 16) -> void:
	var cut: int = maxi(10, mini(radius, 20))
	var n := make_chamfer_box(Color(0.15, 0.12, 0.19, 0.82), Color(0.96, 0.36, 0.46, 0.72), cut, 4, 1, 22, 11, Color(0.96, 0.28, 0.40, 0.24), 12)
	var h := make_chamfer_box(Color(0.20, 0.14, 0.24, 0.90), Color(1.0, 0.50, 0.58, 0.88), cut, 4, 2, 22, 11, Color(0.96, 0.32, 0.44, 0.34), 16)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", n)
	btn.add_theme_stylebox_override("disabled", n)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", Color("#fecdd3"))
	btn.add_theme_color_override("font_hover_color", Color("#ffe4e6"))
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 12)


func make_icon_button(
	kind: String,
	sz: Vector2,
	accent: Color,
	sub: String = "",
	bg: Color = Color(0.05, 0.10, 0.20, 0.78),
	circular: bool = true
) -> GameIconButton:
	var btn := GameIconButton.new()
	btn.icon_kind = kind
	btn.accent_color = accent
	btn.sub_label = sub
	btn.is_chamfered = not circular
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var glass_bg := Color(
		lerpf(0.04, bg.r, 0.60),
		lerpf(0.08, bg.g, 0.60),
		lerpf(0.16, bg.b, 0.60),
		0.80
	)
	var rim := Color(accent.r, accent.g, accent.b, 0.58)
	var rim_hi := Color(accent.lightened(0.32).r, accent.lightened(0.32).g, accent.lightened(0.32).b, 0.94)
	if circular:
		var rad: int = int(minf(sz.x, sz.y) * 0.5)
		btn.add_theme_stylebox_override("normal", make_sleek_box(glass_bg, rim, rad, 2, 4, 4, 14, 0.36))
		btn.add_theme_stylebox_override("hover", make_sleek_box(glass_bg.lightened(0.14), rim_hi, rad, 2, 4, 4, 18, 0.44))
		btn.add_theme_stylebox_override("pressed", make_sleek_box(glass_bg.darkened(0.16), accent, rad, 2, 4, 4, 6, 0.25))
		btn.add_theme_stylebox_override("disabled", make_sleek_box(Color(0.07, 0.10, 0.16, 0.48), Color(1.0, 1.0, 1.0, 0.12), rad, 1, 4, 4, 4, 0.18))
		btn.add_theme_stylebox_override("focus", make_sleek_box(glass_bg, rim, rad, 2, 4, 4, 14, 0.36))
	else:
		btn.add_theme_stylebox_override("normal", make_chamfer_box(glass_bg, rim, 16, 4, 2, 4, 4, Color(accent.r, accent.g, accent.b, 0.24), 14))
		btn.add_theme_stylebox_override("hover", make_chamfer_box(glass_bg.lightened(0.14), rim_hi, 16, 4, 2, 4, 4, Color(accent.r, accent.g, accent.b, 0.38), 18))
		btn.add_theme_stylebox_override("pressed", make_chamfer_box(glass_bg.darkened(0.16), accent, 16, 4, 2, 4, 4, Color(0.0, 0.0, 0.0, 0.24), 6))
		btn.add_theme_stylebox_override("disabled", make_chamfer_box(Color(0.07, 0.10, 0.16, 0.48), Color(1.0, 1.0, 1.0, 0.12), 16, 4, 1, 4, 4, Color(0.0, 0.0, 0.0, 0.16), 4))
		btn.add_theme_stylebox_override("focus", make_chamfer_box(glass_bg, rim, 16, 4, 2, 4, 4, Color(accent.r, accent.g, accent.b, 0.24), 14))
	attach_juice(btn, 18)
	return btn


func style_car_ready_button(btn: GameIconButton, ready: bool) -> void:
	if ready:
		var gold_bg := Color(0.95, 0.72, 0.12, 0.94)
		var gold_hi := Color(1.0, 0.86, 0.32, 0.98)
		var rim := Color(1.0, 0.98, 0.86, 1.0)
		var rad: int = int(minf(btn.size.x, btn.size.y) * 0.5)
		btn.accent_color = Color("#0b1220")
		btn.sub_label = "DRIVE!"
		btn.add_theme_stylebox_override("normal", make_sleek_box(gold_bg, rim, maxi(24, rad), 3, 4, 4, 24, 0.55))
		btn.add_theme_stylebox_override("hover", make_sleek_box(gold_hi, Color.WHITE, maxi(24, rad), 3, 4, 4, 28, 0.60))
		btn.add_theme_stylebox_override("pressed", make_sleek_box(COLOR_GOLD_DARK, rim, maxi(24, rad), 2, 4, 4, 10, 0.35))
	else:
		var ch_bg := Color(0.05, 0.10, 0.20, 0.78)
		var rim := Color(0.14, 0.83, 0.93, 0.50)
		var rad: int = int(minf(btn.size.x, btn.size.y) * 0.5)
		btn.accent_color = COLOR_CYAN
		btn.add_theme_stylebox_override("normal", make_sleek_box(ch_bg, rim, maxi(24, rad), 2, 4, 4, 12, 0.32))
		btn.add_theme_stylebox_override("hover", make_sleek_box(ch_bg.lightened(0.10), rim.lightened(0.25), maxi(24, rad), 2, 4, 4, 14, 0.36))
		btn.add_theme_stylebox_override("pressed", make_sleek_box(ch_bg.darkened(0.12), COLOR_CYAN, maxi(24, rad), 2, 4, 4, 6, 0.22))
	btn.queue_redraw()


func style_hud_panel(
	panel: PanelContainer,
	border: Color = Color("#38bdf8"),
	radius: int = 14,
	pad_x: int = 16,
	pad_y: int = 8
) -> void:
	var rim := Color(border.r, border.g, border.b, 0.52)
	panel.add_theme_stylebox_override("panel", make_chamfer_box(COLOR_BG_GLASS, rim, maxi(8, mini(radius, 18)), 4, 1, pad_x, pad_y, Color(0.0, 0.0, 0.0, 0.32), 12))


func style_pill_badge(panel: PanelContainer, accent: Color, pad_x: int = 14, pad_y: int = 6) -> void:
	var bg := Color(
		lerpf(0.04, accent.r, 0.24),
		lerpf(0.08, accent.g, 0.24),
		lerpf(0.16, accent.b, 0.24),
		0.84
	)
	var rim := Color(accent.r, accent.g, accent.b, 0.78)
	panel.add_theme_stylebox_override("panel", make_chamfer_box(bg, rim, 12, 3, 1, pad_x, pad_y, Color(accent.r, accent.g, accent.b, 0.24), 10))


func style_modal_panel(panel: PanelContainer) -> void:
	var rim := Color(0.45, 0.75, 1.0, 0.28)
	panel.add_theme_stylebox_override("panel", make_chamfer_box(COLOR_BG_DARK, rim, 22, 6, 1, 22, 18, Color(0.0, 0.0, 0.0, 0.55), 28))


func style_progress_bar(bar: ProgressBar, fill_color: Color, height: float = 10.0) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.14)
	bg.corner_detail = 1
	bg.set_corner_radius_all(int(height * 0.45))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_detail = 1
	fill.set_corner_radius_all(int(height * 0.45))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func style_stat_bar(bar: ProgressBar, fill_color: Color, height: float = 8.0) -> void:
	style_progress_bar(bar, fill_color, height)
