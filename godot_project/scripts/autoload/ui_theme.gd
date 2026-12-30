extends Node

# Reusable luxury arcade UI theme & stylebox helpers for buttons, badges, modals, and gauges.

const COLOR_GOLD := Color("#f5c242")
const COLOR_GOLD_DARK := Color("#b88212")
const COLOR_GOLD_LIGHT := Color("#ffe28a")
const COLOR_BG_GLASS := Color(0.07, 0.08, 0.12, 0.80)
const COLOR_BG_GLASS_HOVER := Color(0.13, 0.15, 0.22, 0.90)
const COLOR_BG_DARK := Color(0.05, 0.06, 0.09, 0.92)
const COLOR_TEXT := Color("#faf6ee")
const COLOR_TEXT_MUTED := Color("#d9ceb8")
const COLOR_TEXT_DARK := Color("#1c1304")
const COLOR_CYAN := Color("#38bdf8")
const COLOR_ORANGE := Color("#fb923c")
const COLOR_GREEN := Color("#22c55e")
const COLOR_RED := Color("#ef4444")


func make_box(bg: Color, border: Color, radius: int = 14, border_w: int = 2, shadow_size: int = 6, pad_x: int = 16, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	if shadow_size > 0:
		sb.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
		sb.shadow_size = shadow_size
		sb.shadow_offset = Vector2(0.0, 3.0)
	return sb


func style_gold_cta(btn: Button, radius: int = 16, font_size: int = 24) -> void:
	btn.add_theme_stylebox_override("normal", make_box(COLOR_GOLD, COLOR_GOLD_LIGHT, radius, 2, 10, 28, 12))
	btn.add_theme_stylebox_override("hover", make_box(COLOR_GOLD_LIGHT, Color.WHITE, radius, 2, 12, 28, 12))
	btn.add_theme_stylebox_override("pressed", make_box(COLOR_GOLD_DARK, COLOR_GOLD, radius, 2, 4, 28, 12))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.28, 0.25, 0.18, 0.7), Color(0.45, 0.4, 0.3, 0.5), radius, 1, 0, 28, 12))
	btn.add_theme_stylebox_override("focus", make_box(COLOR_GOLD, COLOR_GOLD_LIGHT, radius, 2, 10, 28, 12))
	btn.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_focus_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_disabled_color", Color(0.65, 0.62, 0.55, 0.8))
	btn.add_theme_font_size_override("font_size", font_size)


func style_glass_button(btn: Button, border: Color = Color(0.96, 0.76, 0.26, 0.55), radius: int = 14, font_size: int = 15, pad_x: int = 18, pad_y: int = 10) -> void:
	btn.add_theme_stylebox_override("normal", make_box(COLOR_BG_GLASS, border, radius, 2, 6, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", make_box(COLOR_BG_GLASS_HOVER, COLOR_GOLD_LIGHT, radius, 2, 8, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", make_box(Color(0.22, 0.18, 0.08, 0.92), COLOR_GOLD, radius, 2, 3, pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.08, 0.09, 0.12, 0.55), Color(0.4, 0.42, 0.48, 0.35), radius, 1, 0, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", make_box(COLOR_BG_GLASS, border, radius, 2, 6, pad_x, pad_y))
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_GOLD_LIGHT)
	btn.add_theme_color_override("font_pressed_color", COLOR_GOLD)
	btn.add_theme_color_override("font_disabled_color", Color(0.62, 0.62, 0.65, 0.7))
	btn.add_theme_font_size_override("font_size", font_size)


func make_icon_button(kind: String, sz: Vector2, accent: Color, sub: String = "", bg: Color = Color(0.06, 0.08, 0.13, 0.72), circular: bool = true) -> GameIconButton:
	var btn := GameIconButton.new()
	btn.icon_kind = kind
	btn.accent_color = accent
	btn.sub_label = sub
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var rad: int = int(minf(sz.x, sz.y) * 0.5) if circular else 16
	var border_col := Color(accent.r, accent.g, accent.b, 0.78)
	var bg_press := Color(accent.r * 0.32, accent.g * 0.32, accent.b * 0.32, 0.90)
	btn.add_theme_stylebox_override("normal", make_box(bg, border_col, rad, 2, 6, 4, 4))
	btn.add_theme_stylebox_override("hover", make_box(Color(bg.r + 0.05, bg.g + 0.05, bg.b + 0.08, 0.85), accent, rad, 3, 8, 4, 4))
	btn.add_theme_stylebox_override("pressed", make_box(bg_press, COLOR_GOLD_LIGHT, rad, 3, 2, 4, 4))
	btn.add_theme_stylebox_override("disabled", make_box(Color(0.06, 0.07, 0.1, 0.45), Color(0.45, 0.45, 0.5, 0.3), rad, 1, 0, 4, 4))
	return btn


func style_hud_panel(panel: PanelContainer, border: Color = Color(0.96, 0.76, 0.26, 0.45), radius: int = 14, pad_x: int = 14, pad_y: int = 8) -> void:
	panel.add_theme_stylebox_override("panel", make_box(COLOR_BG_GLASS, border, radius, 1, 6, pad_x, pad_y))


func style_modal_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_box(COLOR_BG_DARK, COLOR_GOLD, 20, 2, 16, 26, 22))


func style_progress_bar(bar: ProgressBar, fill_color: Color, height: float = 12.0) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.06, 0.1, 0.82)
	bg.border_color = Color(1.0, 1.0, 1.0, 0.22)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(int(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
