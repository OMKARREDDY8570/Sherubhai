extends Node

# Modern sleek translucent mobile-game UI theme (Asphalt 9 / luxury arcade aesthetic).
# Thin luminous rim borders, frosted deep-slate glass, wide soft shadows, smooth pill radii,
# and snappy tactile spring click feedback + mobile haptic response.

const COLOR_GOLD := Color("#f7c948")
const COLOR_GOLD_DARK := Color("#b88208")
const COLOR_GOLD_LIGHT := Color("#ffe999")
const COLOR_PLAY_GREEN := Color("#10b981")
const COLOR_PLAY_GREEN_DARK := Color("#047857")
const COLOR_PLAY_GREEN_LIGHT := Color("#34d399")
const COLOR_CYAN := Color("#22d3ee")
const COLOR_ORANGE := Color("#fb923c")
const COLOR_PURPLE := Color("#a78bfa")
const COLOR_RED := Color("#f43f5e")
const COLOR_GREEN := Color("#22c55e")
const COLOR_OUTLINE := Color(0.03, 0.06, 0.12, 0.92)
const COLOR_BG_GLASS := Color(0.05, 0.09, 0.17, 0.72)
const COLOR_BG_DARK := Color(0.04, 0.07, 0.14, 0.88)
const COLOR_TEXT := Color("#f8fafc")
const COLOR_TEXT_MUTED := Color("#cbd5e1")
const COLOR_TEXT_DARK := Color("#0b1220")


func make_sleek_box(
	bg: Color,
	border: Color,
	radius: int = 16,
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
	radius: int = 18,
	border_w: int = 1,
	pad_x: int = 18,
	pad_y: int = 10
) -> StyleBoxFlat:
	# Kept for backward compatibility; now renders sleek thin-rim modern glass instead of thick cartoon lips.
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	var bw: int = maxi(1, mini(border_w, 2))
	sb.border_width_left = bw
	sb.border_width_top = bw
	sb.border_width_right = bw
	sb.border_width_bottom = bw + maxi(0, mini(bottom_lip, 2))
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 14
	sb.shadow_offset = Vector2(0.0, 5.0)
	sb.anti_aliasing = true
	sb.anti_aliasing_size = 1.2
	return sb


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
		tw.tween_property(btn, "scale", Vector2(1.03, 1.03), 0.075).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	)
	btn.mouse_entered.connect(func():
		if not btn.disabled:
			btn.pivot_offset = btn.size * 0.5
			var tw: Tween = btn.create_tween()
			tw.tween_property(btn, "scale", Vector2(1.025, 1.025), 0.08)
	)
	btn.mouse_exited.connect(func():
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2(1.0, 1.0), 0.08)
	)


func style_play_button(btn: Button, font_size: int = 28) -> void:
	var rad: int = 26
	var rim_norm := Color(0.68, 1.0, 0.86, 0.78)
	var rim_hover := Color(0.90, 1.0, 0.96, 0.95)
	var n := make_sleek_box(COLOR_PLAY_GREEN, rim_norm, rad, 2, 34, 14, 18, 0.44)
	n.shadow_color = Color(0.06, 0.72, 0.50, 0.40)
	var h := make_sleek_box(COLOR_PLAY_GREEN_LIGHT, rim_hover, rad, 2, 34, 14, 22, 0.48)
	h.shadow_color = Color(0.16, 0.88, 0.62, 0.48)
	var p := make_sleek_box(COLOR_PLAY_GREEN_DARK, rim_norm, rad, 2, 34, 15, 8, 0.30)
	var d := make_sleek_box(Color(0.14, 0.20, 0.26, 0.70), Color(1.0, 1.0, 1.0, 0.14), rad, 1, 34, 14, 6, 0.20)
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


func style_gold_cta(btn: Button, radius: int = 20, font_size: int = 18) -> void:
	var rim := Color(1.0, 0.96, 0.78, 0.82)
	var n := make_sleek_box(COLOR_GOLD, rim, radius, 2, 24, 11, 16, 0.42)
	n.shadow_color = Color(0.95, 0.72, 0.14, 0.34)
	var h := make_sleek_box(COLOR_GOLD_LIGHT, Color.WHITE, radius, 2, 24, 11, 20, 0.45)
	h.shadow_color = Color(1.0, 0.82, 0.28, 0.42)
	var p := make_sleek_box(COLOR_GOLD_DARK, rim, radius, 1, 24, 12, 8, 0.28)
	var d := make_sleek_box(Color(0.22, 0.22, 0.26, 0.65), Color(1.0, 1.0, 1.0, 0.14), radius, 1, 24, 11, 6, 0.20)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.75, 0.78, 0.84, 0.65))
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
	var fill := Color(
		lerpf(0.06, border.r, 0.22),
		lerpf(0.10, border.g, 0.22),
		lerpf(0.18, border.b, 0.26),
		0.76
	)
	var rim := Color(border.r, border.g, border.b, 0.62)
	var rim_hi := Color(border.lightened(0.35).r, border.lightened(0.35).g, border.lightened(0.35).b, 0.92)
	var fill_hover := Color(
		lerpf(0.10, border.r, 0.34),
		lerpf(0.15, border.g, 0.34),
		lerpf(0.24, border.b, 0.38),
		0.88
	)
	var n := make_sleek_box(fill, rim, radius, 1, pad_x, pad_y, 10, 0.28)
	var h := make_sleek_box(fill_hover, rim_hi, radius, 2, pad_x, pad_y, 14, 0.36)
	var p := make_sleek_box(fill.darkened(0.18), border, radius, 2, pad_x, pad_y + 1, 6, 0.24)
	var d := make_sleek_box(Color(0.08, 0.11, 0.17, 0.50), Color(1.0, 1.0, 1.0, 0.10), radius, 1, pad_x, pad_y, 4, 0.16)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", border.lightened(0.3))
	btn.add_theme_color_override("font_disabled_color", Color(0.70, 0.76, 0.85, 0.50))
	btn.add_theme_color_override("font_outline_color", Color(0.02, 0.04, 0.08, 0.45))
	btn.add_theme_constant_override("outline_size", 1)
	btn.add_theme_font_size_override("font_size", font_size)
	attach_juice(btn, 14)


func style_locked_button(btn: Button, radius: int = 20, font_size: int = 16) -> void:
	var n := make_sleek_box(Color(0.14, 0.15, 0.22, 0.78), Color(0.95, 0.42, 0.48, 0.55), radius, 1, 22, 11, 10, 0.28)
	var h := make_sleek_box(Color(0.19, 0.17, 0.26, 0.86), Color(0.98, 0.52, 0.56, 0.78), radius, 2, 22, 11, 12, 0.34)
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
	bg: Color = Color(0.06, 0.11, 0.21, 0.74),
	circular: bool = true
) -> GameIconButton:
	var btn := GameIconButton.new()
	btn.icon_kind = kind
	btn.accent_color = accent
	btn.sub_label = sub
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var rad: int = int(minf(sz.x, sz.y) * 0.5) if circular else 18
	var glass_bg := Color(
		lerpf(0.05, bg.r, 0.55),
		lerpf(0.09, bg.g, 0.55),
		lerpf(0.17, bg.b, 0.55),
		0.76
	)
	var rim := Color(accent.r, accent.g, accent.b, 0.45)
	var rim_hi := Color(accent.lightened(0.3).r, accent.lightened(0.3).g, accent.lightened(0.3).b, 0.88)
	var n := make_sleek_box(glass_bg, rim, rad, 1, 4, 4, 12, 0.34)
	var h := make_sleek_box(glass_bg.lightened(0.12), rim_hi, rad, 2, 4, 4, 16, 0.40)
	var p := make_sleek_box(glass_bg.darkened(0.16), accent, rad, 2, 4, 4, 6, 0.25)
	var d := make_sleek_box(Color(0.08, 0.11, 0.16, 0.46), Color(1.0, 1.0, 1.0, 0.12), rad, 1, 4, 4, 4, 0.18)
	btn.add_theme_stylebox_override("normal", n)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", p)
	btn.add_theme_stylebox_override("disabled", d)
	btn.add_theme_stylebox_override("focus", n)
	attach_juice(btn, 18)
	return btn


func style_hud_panel(
	panel: PanelContainer,
	border: Color = Color("#38bdf8"),
	radius: int = 18,
	pad_x: int = 16,
	pad_y: int = 8
) -> void:
	var rim := Color(border.r, border.g, border.b, 0.46)
	panel.add_theme_stylebox_override("panel", make_sleek_box(COLOR_BG_GLASS, rim, radius, 1, pad_x, pad_y, 12, 0.30))


func style_pill_badge(panel: PanelContainer, accent: Color, pad_x: int = 14, pad_y: int = 6) -> void:
	var bg := Color(
		lerpf(0.05, accent.r, 0.22),
		lerpf(0.08, accent.g, 0.22),
		lerpf(0.16, accent.b, 0.22),
		0.80
	)
	var rim := Color(accent.r, accent.g, accent.b, 0.68)
	panel.add_theme_stylebox_override("panel", make_sleek_box(bg, rim, 16, 1, pad_x, pad_y, 10, 0.28))


func style_modal_panel(panel: PanelContainer) -> void:
	var rim := Color(1.0, 1.0, 1.0, 0.18)
	panel.add_theme_stylebox_override("panel", make_sleek_box(COLOR_BG_DARK, rim, 24, 1, 22, 18, 26, 0.52))


func style_progress_bar(bar: ProgressBar, fill_color: Color, height: float = 10.0) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(1.0, 1.0, 1.0, 0.12)
	bg.set_corner_radius_all(int(height * 0.5))
	bg.anti_aliasing = true
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(int(height * 0.5))
	fill.anti_aliasing = true
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)


func style_stat_bar(bar: ProgressBar, fill_color: Color, height: float = 8.0) -> void:
	style_progress_bar(bar, fill_color, height)
