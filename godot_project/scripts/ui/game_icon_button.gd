class_name GameIconButton
extends Button

# Crisp custom vector-drawn mobile arcade icon button.
# Zero reliance on missing Android Unicode/emoji glyphs.

var icon_kind: String = ""
var accent_color: Color = Color("#f5c242")
var sub_label: String = ""
var pulse_amount: float = 0.0


func _draw() -> void:
	var s: Vector2 = size
	var c: Vector2 = Vector2(s.x * 0.5, s.y * (0.42 if sub_label != "" else 0.5))
	var r: float = minf(s.x, s.y) * (0.24 if sub_label != "" else 0.28)
	var col: Color = accent_color
	if disabled:
		col = Color(accent_color.r, accent_color.g, accent_color.b, 0.35)
	elif is_pressed():
		col = col.lightened(0.25)

	if pulse_amount > 0.01:
		draw_arc(c, r * (1.35 + pulse_amount * 0.25), 0.0, TAU, 28, Color(col.r, col.g, col.b, 0.45 * (1.0 - pulse_amount)), 3.0, true)

	var lw: float = maxf(3.0, r * 0.26)
	match icon_kind:
		"left":
			var pts := PackedVector2Array([
				Vector2(c.x + r * 0.45, c.y - r * 0.85),
				Vector2(c.x - r * 0.65, c.y),
				Vector2(c.x + r * 0.45, c.y + r * 0.85),
			])
			draw_polyline(pts, col, lw, true)
		"right":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.45, c.y - r * 0.85),
				Vector2(c.x + r * 0.65, c.y),
				Vector2(c.x - r * 0.45, c.y + r * 0.85),
			])
			draw_polyline(pts, col, lw, true)
		"up":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.85, c.y + r * 0.42),
				Vector2(c.x, c.y - r * 0.62),
				Vector2(c.x + r * 0.85, c.y + r * 0.42),
			])
			draw_polyline(pts, col, lw, true)
		"down":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.85, c.y - r * 0.42),
				Vector2(c.x, c.y + r * 0.62),
				Vector2(c.x + r * 0.85, c.y - r * 0.42),
			])
			draw_polyline(pts, col, lw, true)
		"nitro":
			var flame := PackedVector2Array([
				Vector2(c.x, c.y - r * 1.05),
				Vector2(c.x + r * 0.68, c.y + r * 0.1),
				Vector2(c.x + r * 0.3, c.y + r * 0.9),
				Vector2(c.x, c.y + r * 0.55),
				Vector2(c.x - r * 0.3, c.y + r * 0.9),
				Vector2(c.x - r * 0.68, c.y + r * 0.1),
			])
			draw_colored_polygon(flame, col)
			var inner := PackedVector2Array([
				Vector2(c.x, c.y - r * 0.35),
				Vector2(c.x + r * 0.28, c.y + r * 0.3),
				Vector2(c.x, c.y + r * 0.58),
				Vector2(c.x - r * 0.28, c.y + r * 0.3),
			])
			draw_colored_polygon(inner, Color("#fff3c4"))
		"drift":
			draw_arc(c, r * 0.72, -PI * 0.8, PI * 0.65, 20, col, lw, true)
			draw_circle(Vector2(c.x + r * 0.45, c.y - r * 0.5), r * 0.22, col)
			draw_line(Vector2(c.x - r * 0.95, c.y + r * 0.72), Vector2(c.x - r * 0.2, c.y + r * 0.72), Color(col.r, col.g, col.b, 0.75), lw * 0.7, true)
		"car":
			var body_pts := PackedVector2Array([
				Vector2(c.x - r * 0.95, c.y + r * 0.35),
				Vector2(c.x - r * 0.8, c.y - r * 0.15),
				Vector2(c.x - r * 0.38, c.y - r * 0.6),
				Vector2(c.x + r * 0.4, c.y - r * 0.6),
				Vector2(c.x + r * 0.82, c.y - r * 0.12),
				Vector2(c.x + r * 0.98, c.y + r * 0.35),
			])
			draw_colored_polygon(body_pts, col)
			draw_circle(Vector2(c.x - r * 0.52, c.y + r * 0.42), r * 0.26, Color("#14161c"))
			draw_circle(Vector2(c.x + r * 0.52, c.y + r * 0.42), r * 0.26, Color("#14161c"))
		"runner":
			draw_circle(Vector2(c.x + r * 0.15, c.y - r * 0.62), r * 0.25, col)
			draw_line(Vector2(c.x + r * 0.05, c.y - r * 0.35), Vector2(c.x - r * 0.18, c.y + r * 0.2), col, lw, true)
			draw_line(Vector2(c.x - r * 0.18, c.y + r * 0.2), Vector2(c.x + r * 0.42, c.y + r * 0.75), col, lw * 0.9, true)
			draw_line(Vector2(c.x - r * 0.18, c.y + r * 0.2), Vector2(c.x - r * 0.62, c.y + r * 0.62), col, lw * 0.9, true)
			draw_line(Vector2(c.x, c.y - r * 0.12), Vector2(c.x + r * 0.58, c.y + r * 0.05), col, lw * 0.85, true)
		"pause":
			var bw: float = r * 0.36
			var bh: float = r * 1.45
			draw_rect(Rect2(c.x - r * 0.56, c.y - bh * 0.5, bw, bh), col, true)
			draw_rect(Rect2(c.x + r * 0.20, c.y - bh * 0.5, bw, bh), col, true)
		"cam":
			draw_rect(Rect2(c.x - r * 0.82, c.y - r * 0.48, r * 1.64, r * 1.08), col, false, lw * 0.85)
			draw_circle(Vector2(c.x, c.y + r * 0.06), r * 0.32, col)
			draw_rect(Rect2(c.x - r * 0.32, c.y - r * 0.78, r * 0.64, r * 0.3), col, true)
		"play":
			var tri := PackedVector2Array([
				Vector2(c.x - r * 0.48, c.y - r * 0.78),
				Vector2(c.x + r * 0.72, c.y),
				Vector2(c.x - r * 0.48, c.y + r * 0.78),
			])
			draw_colored_polygon(tri, col)

	if sub_label != "":
		var fnt: Font = get_theme_default_font()
		if fnt:
			var fs: int = 12
			var tw: float = fnt.get_string_size(sub_label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			draw_string(fnt, Vector2((s.x - tw) * 0.5, s.y - 10.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
