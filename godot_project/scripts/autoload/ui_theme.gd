extends Node

# Chunky Subway Surfers-style arcade UI theme: saturated bevel buttons, thick dark outlines,
# vibrant green/gold hero PLAY button, and compact floating HUD counters.

const COLOR_GOLD := Color("#ffc928")
const COLOR_GOLD_DARK := Color("#c98a08")
const COLOR_GOLD_LIGHT := Color("#ffe985")
const COLOR_PLAY_GREEN := Color("#2dd447")
const COLOR_PLAY_GREEN_DARK := Color("#169b31")
const COLOR_PLAY_GREEN_LIGHT := Color("#6bf57f")
const COLOR_BLUE_BTN := Color("#1c7ed6")
const COLOR_BLUE_DARK := Color("#105194")
const COLOR_CYAN := Color("#38bdf8")
const COLOR_ORANGE := Color("#ff7b1c")
const COLOR_PURPLE := Color("#9333ea")
const COLOR_RED := Color("#ef4444")
const COLOR_GREEN := Color("#22c55e")
const COLOR_OUTLINE := Color("#0a1224")
const COLOR_BG_GLASS := Color(0.06, 0.11, 0.22, 0.84)
const COLOR_BG_DARK := Color(0.05, 0.09, 0.19, 0.94)
const COLOR_TEXT := Color("#ffffff")
const COLOR_TEXT_MUTED := Color("#d7e4f8")
const COLOR_TEXT_DARK := Color("#1a1102")


func make_arcade_box(bg: Color, border: Color, bottom_lip: int = 5, radius: int = 16, border_w: int = 3, pad_x: int = 16, pad_y: int = 10) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = border_w
	sb.border_width_top = border_w
	sb.border_width_right = border_w
	sb.border_width_bottom = border_w + bottom_lip
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = float(pad_x)
	sb.content_margin_right = float(pad_x)
	sb.content_margin_top = float(pad_y)
	sb.content_margin_bottom = float(pad_y)
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	sb.shadow_size = 8
	sb.shadow_offset = Vector2(0.0, 4.0)
	return sb


func make_box(bg: Color, border: Color, radius: int = 14, border_w: int = 2, shadow_size: int = 6, pad_x: int = 16, pad_y: int = 10) -> StyleBoxFlat:
	return make_arcade_box(bg, border, 3 if shadow_size > 0 else 0, radius, border_w, pad_x, pad_y)


func style_play_button(btn: Button, font_size: int = 30) -> void:
	btn.add_theme_stylebox_override("normal", make_arcade_box(COLOR_PLAY_GREEN, COLOR_OUTLINE, 7, 20, 4, 34, 14))
	btn.add_theme_stylebox_override("hover", make_arcade_box(COLOR_PLAY_GREEN_LIGHT, COLOR_OUTLINE, 7, 20, 4, 34, 14))
	btn.add_theme_stylebox_override("pressed", make_arcade_box(COLOR_PLAY_GREEN_DARK, COLOR_OUTLINE, 2, 20, 4, 34, 16))
	btn.add_theme_stylebox_override("disabled", make_arcade_box(Color(0.28, 0.34, 0.30, 0.8), COLOR_OUTLINE, 3, 20, 3, 34, 14))
	btn.add_theme_stylebox_override("focus", make_arcade_box(COLOR_PLAY_GREEN, COLOR_OUTLINE, 7, 20, 4, 34, 14))
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT)
	btn.add_theme_color_override("font_outline_color", COLOR_OUTLINE)
	btn.add_theme_constant_override("outline_size", 6)
	btn.add_theme_font_size_override("font_size", font_size)


func style_gold_cta(btn: Button, radius: int = 18, font_size: int = 22) -> void:
	btn.add_theme_stylebox_override("normal", make_arcade_box(COLOR_GOLD, COLOR_OUTLINE, 6, radius, 3, 26, 12))
	btn.add_theme_stylebox_override("hover", make_arcade_box(COLOR_GOLD_LIGHT, COLOR_OUTLINE, 6, radius, 3, 26, 12))
	btn.add_theme_stylebox_override("pressed", make_arcade_box(COLOR_GOLD_DARK, COLOR_OUTLINE, 2, radius, 3, 26, 14))
	btn.add_theme_stylebox_override("disabled", make_arcade_box(Color(0.32, 0.30, 0.24, 0.75), COLOR_OUTLINE, 2, radius, 2, 26, 12))
	btn.add_theme_stylebox_override("focus", make_arcade_box(COLOR_GOLD, COLOR_OUTLINE, 6, radius, 3, 26, 12))
	btn.add_theme_color_override("font_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_hover_color", COLOR_TEXT_DARK)
	btn.add_theme_color_override("font_pressed_color", COLOR_TEXT_DARK)
	btn.add_theme_font_size_override("font_size", font_size)


func style_glass_button(btn: Button, border: Color = Color("#1c7ed6"), radius: int = 14, font_size: int = 15, pad_x: int = 18, pad_y: int = 10) -> void:
	var fill := Color(border.r * 0.45, border.g * 0.45, border.b * 0.55, 0.90)
	btn.add_theme_stylebox_override("normal", make_arcade_box(fill, COLOR_OUTLINE, 4, radius, 3, pad_x, pad_y))
	btn.add_theme_stylebox_override("hover", make_arcade_box(fill.lightened(0.18), Color.WHITE, 4, radius, 3, pad_x, pad_y))
	btn.add_theme_stylebox_override("pressed", make_arcade_box(fill.darkened(0.18), COLOR_GOLD, 1, radius, 3, pad_x, pad_y))
	btn.add_theme_stylebox_override("disabled", make_arcade_box(Color(0.15, 0.18, 0.25, 0.65), COLOR_OUTLINE, 1, radius, 2, pad_x, pad_y))
	btn.add_theme_stylebox_override("focus", make_arcade_box(fill, COLOR_OUTLINE, 4, radius, 3, pad_x, pad_y))
	btn.add_theme_color_override("font_color", COLOR_TEXT)
	btn.add_theme_color_override("font_hover_color", COLOR_GOLD_LIGHT)
	btn.add_theme_color_override("font_pressed_color", COLOR_GOLD)
	btn.add_theme_color_override("font_outline_color", COLOR_OUTLINE)
	btn.add_theme_constant_override("outline_size", 4)
	btn.add_theme_font_size_override("font_size", font_size)


func make_icon_button(kind: String, sz: Vector2, accent: Color, sub: String = "", bg: Color = Color(0.11, 0.24, 0.44, 0.88), circular: bool = true) -> GameIconButton:
	var btn := GameIconButton.new()
	btn.icon_kind = kind
	btn.accent_color = accent
	btn.sub_label = sub
	btn.custom_minimum_size = sz
	btn.size = sz
	btn.focus_mode = Control.FOCUS_NONE
	var rad: int = int(minf(sz.x, sz.y) * 0.5) if circular else 18
	btn.add_theme_stylebox_override("normal", make_arcade_box(bg, COLOR_OUTLINE, 5, rad, 3, 4, 4))
	btn.add_theme_stylebox_override("hover", make_arcade_box(bg.lightened(0.16), COLOR_GOLD_LIGHT, 5, rad, 3, 4, 4))
	btn.add_theme_stylebox_override("pressed", make_arcade_box(bg.darkened(0.18), COLOR_GOLD, 2, rad, 3, 4, 4))
	btn.add_theme_stylebox_override("disabled", make_arcade_box(Color(0.15, 0.18, 0.24, 0.5), COLOR_OUTLINE, 2, rad, 2, 4, 4))
	return btn


func style_hud_panel(panel: PanelContainer, border: Color = Color("#0a1224"), radius: int = 16, pad_x: int = 14, pad_y: int = 8) -> void:
	panel.add_theme_stylebox_override("panel", make_arcade_box(COLOR_BG_GLASS, border, 3, radius, 2, pad_x, pad_y))


func style_modal_panel(panel: PanelContainer) -> void:
	panel.add_theme_stylebox_override("panel", make_arcade_box(COLOR_BG_DARK, COLOR_GOLD, 6, 22, 4, 24, 20))


func style_progress_bar(bar: ProgressBar, fill_color: Color, height: float = 14.0) -> void:
	bar.show_percentage = false
	bar.custom_minimum_size.y = height
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.05, 0.08, 0.16, 0.90)
	bg.border_color = COLOR_OUTLINE
	bg.set_border_width_all(2)
	bg.set_corner_radius_all(int(height * 0.5))
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(int(height * 0.5))
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
