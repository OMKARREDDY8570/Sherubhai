extends Node

# Modern polished mobile game UI theme:
# Smooth rounded glass cards & pills, hairline luminous borders, subtle top-edge sheen,
# deep ambient elevation shadows, vivid emerald/gold CTAs, and snappy spring haptics.

const COLOR_GOLD := Color("#fbbf24")
const COLOR_GOLD_DARK := Color("#b45309")
const COLOR_GOLD_LIGHT := Color("#fef08a")
const COLOR_PLAY_GREEN := Color("#10b981")
const COLOR_PLAY_GREEN_DARK := Color("#047857")
const COLOR_PLAY_GREEN_LIGHT := Color("#34d399")
const COLOR_CYAN := Color("#38bdf8")
const COLOR_ORANGE := Color("#fb923c")
const COLOR_PURPLE := Color("#c084fc")
const COLOR_RED := Color("#fb7185")
const COLOR_GREEN := Color("#22c55e")
const COLOR_OUTLINE := Color(0.02, 0.04, 0.09, 0.82)
const COLOR_BG_GLASS := Color(0.04, 0.07, 0.14, 0.68)
const COLOR_BG_DARK := Color(0.03, 0.06, 0.12, 0.88)
const COLOR_TEXT := Color("#ffffff")
const COLOR_TEXT_MUTED := Color("#cbd5e1")
const COLOR_TEXT_DARK := Color("#0a0f1d")


func make_sleek_box(
	bg: Color,
	border: Color,
	radius: int = 18,
	border_w: int = 1,
	pad_x: int = 18,
	pad_y: int = 10,
	shadow_sz: int = 18,
	shadow_alpha: float = 0.38,
	shadow_col_override: Color = Color(0.0, 0.0, 0.0, -1.0)
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.corner_detail = 10
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	if shadow_col_override.a >= 0.0:
		sb.shadow_color = shadow_col_override
	else:
		sb.shadow_color = Color(0.0, 0.0, 0.0, shadow_alpha)
	sb.shadow_size = shadow_sz
	sb.shadow_offset = Vector2(0.0, 7.0)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.4
	return sb


func make_chamfer_box(
	bg: Color,
	border: Color,
	cut: int = 16,
	_small_cut: int = 6,
	border_w: int = 1,
	pad_x: int = 20,
	pad_y: int = 10,
	shadow_col: Color = Color(0.0, 0.0, 0.0, 0.38),
	shadow_sz: int = 16
) -> StyleBoxFlat:
	# Kept for compatibility across all scenes, now renders crisp modern smooth-rounded glass
	return make_sleek_box(bg, border, maxi(12, mini(cut, 28)), maxi(1, border_w), pad_x, pad_y, shadow_sz, shadow_col.a, shadow_col)


func make_arcade_box(
	bg: Color,
	border: Color,
	bottom_lip: int = 2,
	radius: int = 16,
	border_w: int = 1,
	pad_x: int = 18,
	pad_y: int = 10
) -> StyleBoxFlat:
	return make_sleek_box(bg, border, maxi(12, mini(radius, 28)), maxi(1, mini(border_w, 2)), pad_x, pad_y, 14 + maxi(0, bottom_lip), 0.36)


func attach_juice(btn: Button, haptic_ms: int = 14) -> void:
	if btn.has_meta("juiced"):
		return
	btn.set_meta("juiced", true)
	btn.pivot_offset = btn.custom_minimum_size * 0.5
	btn.button_down.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(0.94, 0.94), 0.055).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		AudioManager.play_click()
		if OS.has_feature("mobile") and haptic_ms > 0:
			Input.vibrate_handheld(haptic_ms)
	)
	btn.button_up.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.035, 1.035), 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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
	var rim_norm := Color(0.76, 1.0, 0.89, 0.85)
	var rim_hover := Color.WHITE
	var rad: int = 38
	var n := make_sleek_box(Color("#05b87c"), rim_norm, rad, 2, 36, 14, 24, 0.52, Color(0.06, 0.82, 0.56, 0.46))
	var h := make_sleek_box(Color("#10d992"), rim_hover, rad, 2, 36, 14, 28, 0.58, Color(0.16, 0.94, 0.68, 0.55))
	var p := make_sleek_box(COLOR_PLAY_GREEN_DARK, rim_norm, rad, 2, 36, 15, 12, 0.36, Color(0.04, 0.55, 0.38, 0.38))
	var d := make_sleek_box(Color(0.14, 0.19, 0.27, 0.62), Color(1.0, 1.0, 1.0, 0.14), rad, 1, 36, 14, 8, 0.22)
	n.border_width_top = 3
	n.border_width_bottom = 4
	n.border_color = Color(0.78, 1.0, 0.90, 0.88)
	h.border_width_top = 3
	h.border_width_bottom = 4
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT)
	btn.add_theme_color_override("font_pressed_color", Color("#ecfdf5"))
	btn.add_theme_color_override("font_shadow_color", Color(0.02, 0.24, 0.17, 0.55))
	btn.add_theme_constant_override("shadow_offset_y", 2)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 22)


func style_gold_cta(btn: Button, radius: int = 24, font_size: int = 18) -> void:
	var r: int = maxi(14, mini(radius, 32))
	var rim := Color(1.0, 0.97, 0.82, 0.90)
	var n := make_sleek_box(COLOR_GOLD, rim, r, 2, 24, 11, 20, 0.44, Color(0.98, 0.74, 0.14, 0.40))
	var h := make_sleek_box(COLOR_GOLD_LIGHT, Color.WHITE, r, 2, 24, 11, 24, 0.50, Color(1.0, 0.85, 0.30, 0.48))
	var p := make_sleek_box(COLOR_GOLD_DARK, rim, r, 2, 24, 12, 10, 0.30)
	var d := make_sleek_box(Color(0.18, 0.21, 0.28, 0.60), Color(1.0, 1.0, 1.0, 0.12), r, 1, 24, 11, 6, 0.20)
	n.border_width_top = 3
	n.border_width_bottom = 4
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.80, 0.84, 0.90, 0.55))
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 18)


func style_glass_button(
	btn: Button,
	border: Color = Color("#38bdf8"),
	radius: int = 18,
	font_size: int = 14,
	pad_x: int = 18,
	pad_y: int = 10
) -> void:
	var r: int = maxi(12, mini(radius, 28))
	var fill := Color(
		lerpf(0.05, border.r, 0.14),
		lerpf(0.08, border.g, 0.14),
		lerpf(0.15, border.b, 0.20),
		0.72
	)
	var rim := Color(1.0, 1.0, 1.0, 0.22)
	var rim_hi := Color(border.lightened(0.30).r, border.lightened(0.30).g, border.lightened(0.30).b, 0.85)
	var fill_hover := Color(
		lerpf(0.09, border.r, 0.26),
		lerpf(0.13, border.g, 0.26),
		lerpf(0.22, border.b, 0.34),
		0.86
	)
	var n := make_sleek_box(fill, rim, r, 1, pad_x, pad_y, 14, 0.30)
	var h := make_sleek_box(fill_hover, rim_hi, r, 2, pad_x, pad_y, 18, 0.36, Color(border.r, border.g, border.b, 0.28))
	var p := make_sleek_box(fill.darkened(0.16), border, r, 1, pad_x, pad_y + 1, 6, 0.22)
	var d := make_sleek_box(Color(0.07, 0.10, 0.16, 0.45), Color(1.0, 1.0, 1.0, 0.08), r, 1, pad_x, pad_y, 4, 0.14)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", border.lightened(0.3))
	btn.add_theme_color_override("font_disabled_color", Color(0.70, 0.76, 0.85, 0.45))
	btn.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.40))
	btn.add_theme_constant_override("shadow_offset_y", 1)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 14)


func style_locked_button(btn: Button, radius: int = 24, font_size: int = 16) -> void:
	var r: int = maxi(14, mini(radius, 30))
	var n := make_sleek_box(Color(0.16, 0.10, 0.16, 0.82), Color(0.98, 0.44, 0.54, 0.65), r, 1, 22, 11, 14, 0.30, Color(0.95, 0.25, 0.40, 0.22))
	var h := make_sleek_box(Color(0.22, 0.13, 0.20, 0.90), Color(1.0, 0.55, 0.65, 0.85), r, 2, 22, 11, 18, 0.34)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", n)
	btn.add_theme_stylebox_override("disabled", n)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", Color("#ffe4e6"))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 12)


func make_icon_button(
	kind: String,
	sz: Vector2,
	accent: Color,
	sub: String = "",
	bg: Color = Color(0.04, 0.08, 0.16, 0.72),
	circular: bool = true
) -> GameIconButton:
	var btn := GameIconButton.new()
	btn.icon_kind = kind
	btn.accent_color = accent
	btn.sub_label = sub
	btn.is_chamfered = false
	btn.is_dock_tile = not circular
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var glass_bg := Color(
		lerpf(0.04, bg.r, 0.48),
		lerpf(0.07, bg.g, 0.48),
		lerpf(0.14, bg.b, 0.52),
		0.72
	)
	var rim := Color(1.0, 1.0, 1.0, 0.22)
	var rim_hi := Color(accent.lightened(0.32).r, accent.lightened(0.32).g, accent.lightened(0.32).b, 0.88)
	var rad: int = int(minf(sz.x, sz.y) * 0.5) if circular else 20
	btn.add_theme_stylebox_override("normal", make_sleek_box(glass_bg, rim, rad, 1, 4, 4, 16, 0.36))
	btn.add_theme_stylebox_override("hover", make_sleek_box(glass_bg.lightened(0.14), rim_hi, rad, 2, 4, 4, 20, 0.42, Color(accent.r, accent.g, accent.b, 0.28)))
	btn.add_theme_stylebox_override("pressed", make_sleek_box(glass_bg.darkened(0.16), accent, rad, 2, 4, 4, 6, 0.26))
	btn.add_theme_stylebox_override("disabled", make_sleek_box(Color(0.06, 0.09, 0.14, 0.44), Color(1.0, 1.0, 1.0, 0.08), rad, 1, 4, 4, 4, 0.16))
	btn.add_theme_stylebox_override("focus", make_sleek_box(glass_bg, rim, rad, 1, 4, 4, 16, 0.36))
	attach_juice(btn, 18)
	return btn


func style_car_ready_button(btn: GameIconButton, ready: bool) -> void:
	var rad: int = maxi(24, int(minf(btn.size.x, btn.size.y) * 0.5))
	if ready:
		var gold_bg := Color("#f59e0b")
		var gold_hi := Color("#fbbf24")
		var rim := Color(1.0, 0.98, 0.86, 0.96)
		btn.accent_color = Color("#0b1220")
		btn.sub_label = "DRIVE!"
		btn.add_theme_stylebox_override("normal", make_sleek_box(gold_bg, rim, rad, 3, 4, 4, 26, 0.56, Color(0.98, 0.72, 0.10, 0.58)))
		btn.add_theme_stylebox_override("hover", make_sleek_box(gold_hi, Color.WHITE, rad, 3, 4, 4, 30, 0.62, Color(1.0, 0.80, 0.22, 0.66)))
		btn.add_theme_stylebox_override("pressed", make_sleek_box(COLOR_GOLD_DARK, rim, rad, 2, 4, 4, 10, 0.34))
	else:
		var ch_bg := Color(0.04, 0.08, 0.16, 0.72)
		var rim := Color(1.0, 1.0, 1.0, 0.22)
		btn.accent_color = COLOR_CYAN
		btn.add_theme_stylebox_override("normal", make_sleek_box(ch_bg, rim, rad, 1, 4, 4, 14, 0.34))
		btn.add_theme_stylebox_override("hover", make_sleek_box(ch_bg.lightened(0.12), COLOR_CYAN, rad, 2, 4, 4, 18, 0.38))
		btn.add_theme_stylebox_override("pressed", make_sleek_box(ch_bg.darkened(0.12), COLOR_CYAN, rad, 2, 4, 4, 6, 0.22))
	btn.queue_redraw()


func style_hud_panel(
	panel: PanelContainer,
	border: Color = Color("#ffffff"),
	radius: int = 20,
	pad_x: int = 16,
	pad_y: int = 8
) -> void:
	var rim := Color(border.r, border.g, border.b, 0.28 if border != Color.WHITE else 0.20)
	panel.add_theme_stylebox_override("panel", make_sleek_box(COLOR_BG_GLASS, rim, maxi(12, mini(radius, 28)), 1, pad_x, pad_y, 14, 0.32))


func style_pill_badge(panel: PanelContainer, accent: Color, pad_x: int = 14, pad_y: int = 5) -> void:
	var bg := Color(
		lerpf(0.04, accent.r, 0.20),
		lerpf(0.07, accent.g, 0.20),
		lerpf(0.14, accent.b, 0.20),
		0.82
	)
	var rim := Color(accent.r, accent.g, accent.b, 0.62)
	panel.add_theme_stylebox_override("panel", make_sleek_box(bg, rim, 999, 1, pad_x, pad_y, 12, 0.28, Color(accent.r, accent.g, accent.b, 0.22)))


func style_modal_panel(panel: PanelContainer) -> void:
	var rim := Color(1.0, 1.0, 1.0, 0.16)
	panel.add_theme_stylebox_override("panel", make_sleek_box(COLOR_BG_DARK, rim, 26, 1, 22, 18, 30, 0.56))


func style_progress_bar(bar: ProgressBar, fill_color: Color, height: float = 8.0) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.15)
	bg.corner_detail = 8
	bg.set_corner_radius_all(int(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.corner_detail = 8
	fill.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func style_stat_bar(bar: ProgressBar, fill_color: Color, height: float = 8.0) -> void:
	style_progress_bar(bar, fill_color, height)
