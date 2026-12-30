class_name GameIconButton
extends Button

# Sleek modern translucent vector-drawn mobile icon button.
# Zero reliance on missing Android Unicode/emoji glyphs.

var icon_kind: String = ""
var accent_color: Color = Color("#ffffff")
var sub_label: String = ""
var pulse_amount: float = 0.0


func _draw() -> void:
	var s: Vector2 = size
	var is_round: bool = absf(s.x - s.y) < 4.0 and sub_label == ""
	var c: Vector2 = Vector2(s.x * 0.5, s.y * (0.40 if sub_label != "" else 0.50))
	var r: float = minf(s.x, s.y) * (0.24 if sub_label != "" else 0.27)
	var col: Color = accent_color
	if disabled:
		col = Color(accent_color.r, accent_color.g, accent_color.b, 0.36)
	elif is_pressed():
		col = col.lightened(0.28)
	elif is_hovered():
		col = col.lightened(0.12)

	# Subtle modern inner specular rim sheen (soft arc/pill, no chunky rectangle!)
	if is_round:
		var rad_outer: float = minf(s.x, s.y) * 0.5 - 3.0
		draw_arc(s * 0.5, rad_outer, -PI * 0.80, -PI * 0.20, 20, Color(1.0, 1.0, 1.0, 0.28), 2.0, true)
	else:
		draw_line(Vector2(18.0, 3.5), Vector2(s.x - 18.0, 3.5), Color(1.0, 1.0, 1.0, 0.26), 2.0, true)

	if pulse_amount > 0.01:
		draw_arc(c, r * (1.35 + pulse_amount * 0.34), 0.0, TAU, 32, Color(col.r, col.g, col.b, 0.65 * (1.0 - pulse_amount)), 2.5, true)

	var lw: float = maxf(2.4, r * 0.23)
	var soft_shadow := Color(0.0, 0.0, 0.0, 0.35)
	var off := Vector2(0.0, 1.5)

	match icon_kind:
		"left":
			var pts := PackedVector2Array([
				Vector2(c.x + r * 0.40, c.y - r * 0.80),
				Vector2(c.x - r * 0.56, c.y),
				Vector2(c.x + r * 0.40, c.y + r * 0.80),
			])
			var pts_s := PackedVector2Array([pts[0] + off, pts[1] + off, pts[2] + off])
			draw_polyline(pts_s, soft_shadow, lw + 1.5, true)
			draw_polyline(pts, col, lw, true)
		"right":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.40, c.y - r * 0.80),
				Vector2(c.x + r * 0.56, c.y),
				Vector2(c.x - r * 0.40, c.y + r * 0.80),
			])
			var pts_s := PackedVector2Array([pts[0] + off, pts[1] + off, pts[2] + off])
			draw_polyline(pts_s, soft_shadow, lw + 1.5, true)
			draw_polyline(pts, col, lw, true)
		"up":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.80, c.y + r * 0.38),
				Vector2(c.x, c.y - r * 0.56),
				Vector2(c.x + r * 0.80, c.y + r * 0.38),
			])
			var pts_s := PackedVector2Array([pts[0] + off, pts[1] + off, pts[2] + off])
			draw_polyline(pts_s, soft_shadow, lw + 1.5, true)
			draw_polyline(pts, col, lw, true)
		"down":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.80, c.y - r * 0.38),
				Vector2(c.x, c.y + r * 0.56),
				Vector2(c.x + r * 0.80, c.y - r * 0.38),
			])
			var pts_s := PackedVector2Array([pts[0] + off, pts[1] + off, pts[2] + off])
			draw_polyline(pts_s, soft_shadow, lw + 1.5, true)
			draw_polyline(pts, col, lw, true)
		"nitro":
			var flame := PackedVector2Array([
				Vector2(c.x, c.y - r * 1.02),
				Vector2(c.x + r * 0.64, c.y + r * 0.10),
				Vector2(c.x + r * 0.28, c.y + r * 0.88),
				Vector2(c.x, c.y + r * 0.52),
				Vector2(c.x - r * 0.28, c.y + r * 0.88),
				Vector2(c.x - r * 0.64, c.y + r * 0.10),
			])
			draw_colored_polygon(flame, col)
			var inner := PackedVector2Array([
				Vector2(c.x, c.y - r * 0.34),
				Vector2(c.x + r * 0.26, c.y + r * 0.28),
				Vector2(c.x, c.y + r * 0.56),
				Vector2(c.x - r * 0.26, c.y + r * 0.28),
			])
			draw_colored_polygon(inner, Color("#fff8d6"))
		"drift":
			draw_arc(c, r * 0.70, -PI * 0.82, PI * 0.65, 24, col, lw, true)
			draw_circle(Vector2(c.x + r * 0.44, c.y - r * 0.48), r * 0.20, col)
			draw_line(Vector2(c.x - r * 0.90, c.y + r * 0.70), Vector2(c.x - r * 0.22, c.y + r * 0.70), Color(col.r, col.g, col.b, 0.75), lw * 0.75, true)
		"car", "garage":
			var body_pts := PackedVector2Array([
				Vector2(c.x - r * 0.94, c.y + r * 0.34),
				Vector2(c.x - r * 0.78, c.y - r * 0.12),
				Vector2(c.x - r * 0.36, c.y - r * 0.56),
				Vector2(c.x + r * 0.38, c.y - r * 0.56),
				Vector2(c.x + r * 0.80, c.y - r * 0.10),
				Vector2(c.x + r * 0.96, c.y + r * 0.34),
			])
			draw_colored_polygon(body_pts, col)
			var win_pts := PackedVector2Array([
				Vector2(c.x - r * 0.46, c.y - r * 0.12),
				Vector2(c.x - r * 0.28, c.y - r * 0.42),
				Vector2(c.x + r * 0.28, c.y - r * 0.42),
				Vector2(c.x + r * 0.46, c.y - r * 0.12),
			])
			draw_colored_polygon(win_pts, Color(0.06, 0.10, 0.18, 0.85))
			draw_circle(Vector2(c.x - r * 0.52, c.y + r * 0.42), r * 0.24, Color("#0b1220"))
			draw_circle(Vector2(c.x + r * 0.52, c.y + r * 0.42), r * 0.24, Color("#0b1220"))
			draw_circle(Vector2(c.x - r * 0.52, c.y + r * 0.42), r * 0.10, col.lightened(0.35))
			draw_circle(Vector2(c.x + r * 0.52, c.y + r * 0.42), r * 0.10, col.lightened(0.35))
		"runner":
			draw_circle(Vector2(c.x + r * 0.15, c.y - r * 0.62), r * 0.23, col)
			draw_line(Vector2(c.x + r * 0.05, c.y - r * 0.34), Vector2(c.x - r * 0.18, c.y + r * 0.20), col, lw, true)
			draw_line(Vector2(c.x - r * 0.18, c.y + r * 0.20), Vector2(c.x + r * 0.42, c.y + r * 0.74), col, lw * 0.88, true)
			draw_line(Vector2(c.x - r * 0.18, c.y + r * 0.20), Vector2(c.x - r * 0.60, c.y + r * 0.60), col, lw * 0.88, true)
			draw_line(Vector2(c.x, c.y - r * 0.12), Vector2(c.x + r * 0.56, c.y + r * 0.05), col, lw * 0.82, true)
		"globe":
			draw_circle(c, r * 0.82, Color(col.r, col.g, col.b, 0.16))
			draw_arc(c, r * 0.82, 0.0, TAU, 28, col, lw * 0.78, true)
			draw_line(Vector2(c.x - r * 0.80, c.y), Vector2(c.x + r * 0.80, c.y), col, lw * 0.62, true)
			draw_arc(c, r * 0.42, -PI * 0.5, PI * 0.5, 16, col, lw * 0.58, true)
			draw_arc(c, r * 0.42, PI * 0.5, PI * 1.5, 16, col, lw * 0.58, true)
		"flag":
			draw_line(Vector2(c.x - r * 0.52, c.y - r * 0.82), Vector2(c.x - r * 0.52, c.y + r * 0.86), col, lw * 0.82, true)
			var fpts := PackedVector2Array([
				Vector2(c.x - r * 0.44, c.y - r * 0.76),
				Vector2(c.x + r * 0.72, c.y - r * 0.36),
				Vector2(c.x - r * 0.44, c.y + r * 0.06),
			])
			draw_colored_polygon(fpts, col)
		"gift":
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.24, r * 1.36, r * 0.98), col, true)
			draw_rect(Rect2(c.x - r * 0.78, c.y - r * 0.54, r * 1.56, r * 0.32), col.lightened(0.22), true)
			draw_rect(Rect2(c.x - r * 0.13, c.y - r * 0.54, r * 0.26, r * 1.28), Color(0.06, 0.10, 0.18, 0.85), true)
			draw_arc(Vector2(c.x - r * 0.22, c.y - r * 0.68), r * 0.18, 0.0, TAU, 14, col.lightened(0.28), lw * 0.65, true)
			draw_arc(Vector2(c.x + r * 0.22, c.y - r * 0.68), r * 0.18, 0.0, TAU, 14, col.lightened(0.28), lw * 0.65, true)
		"gear":
			draw_arc(c, r * 0.52, 0.0, TAU, 20, col, lw * 0.92, true)
			for i in range(6):
				var a: float = float(i) * TAU / 6.0
				draw_line(
					Vector2(c.x + cos(a) * r * 0.56, c.y + sin(a) * r * 0.56),
					Vector2(c.x + cos(a) * r * 0.88, c.y + sin(a) * r * 0.88),
					col,
					lw * 0.88,
					true
				)
		"pause":
			var bw: float = r * 0.34
			var bh: float = r * 1.38
			draw_rect(Rect2(c.x - r * 0.52, c.y - bh * 0.5, bw, bh), col, true)
			draw_rect(Rect2(c.x + r * 0.18, c.y - bh * 0.5, bw, bh), col, true)
		"cam":
			draw_rect(Rect2(c.x - r * 0.80, c.y - r * 0.44, r * 1.60, r * 1.02), col, false, lw * 0.82)
			draw_circle(Vector2(c.x, c.y + r * 0.08), r * 0.30, col)
			draw_rect(Rect2(c.x - r * 0.30, c.y - r * 0.72, r * 0.60, r * 0.26), col, true)
		"play":
			var tri := PackedVector2Array([
				Vector2(c.x - r * 0.44, c.y - r * 0.76),
				Vector2(c.x + r * 0.72, c.y),
				Vector2(c.x - r * 0.44, c.y + r * 0.76),
			])
			draw_colored_polygon(tri, col)
		"style":
			var crown := PackedVector2Array([
				Vector2(c.x - r * 0.84, c.y + r * 0.52),
				Vector2(c.x - r * 0.92, c.y - r * 0.30),
				Vector2(c.x - r * 0.40, c.y + r * 0.10),
				Vector2(c.x, c.y - r * 0.68),
				Vector2(c.x + r * 0.40, c.y + r * 0.10),
				Vector2(c.x + r * 0.92, c.y - r * 0.30),
				Vector2(c.x + r * 0.84, c.y + r * 0.52),
			])
			draw_colored_polygon(crown, col)
			draw_rect(Rect2(c.x - r * 0.84, c.y + r * 0.46, r * 1.68, r * 0.22), col.lightened(0.24), true)
			draw_circle(Vector2(c.x, c.y - r * 0.70), r * 0.13, Color("#fff6cc"))
		"sound_on":
			var spk := PackedVector2Array([
				Vector2(c.x - r * 0.74, c.y - r * 0.28),
				Vector2(c.x - r * 0.34, c.y - r * 0.28),
				Vector2(c.x + r * 0.06, c.y - r * 0.68),
				Vector2(c.x + r * 0.06, c.y + r * 0.68),
				Vector2(c.x - r * 0.34, c.y + r * 0.28),
				Vector2(c.x - r * 0.74, c.y + r * 0.28),
			])
			draw_colored_polygon(spk, col)
			draw_arc(Vector2(c.x + r * 0.12, c.y), r * 0.36, -PI * 0.35, PI * 0.35, 12, col, lw * 0.72, true)
			draw_arc(Vector2(c.x + r * 0.12, c.y), r * 0.66, -PI * 0.35, PI * 0.35, 14, col, lw * 0.72, true)
		"sound_off":
			var spk := PackedVector2Array([
				Vector2(c.x - r * 0.74, c.y - r * 0.28),
				Vector2(c.x - r * 0.34, c.y - r * 0.28),
				Vector2(c.x + r * 0.06, c.y - r * 0.68),
				Vector2(c.x + r * 0.06, c.y + r * 0.68),
				Vector2(c.x - r * 0.34, c.y + r * 0.28),
				Vector2(c.x - r * 0.74, c.y + r * 0.28),
			])
			draw_colored_polygon(spk, Color(col.r, col.g, col.b, 0.50))
			draw_line(Vector2(c.x + r * 0.26, c.y - r * 0.32), Vector2(c.x + r * 0.84, c.y + r * 0.32), Color("#f43f5e"), lw * 0.80, true)
			draw_line(Vector2(c.x + r * 0.84, c.y - r * 0.32), Vector2(c.x + r * 0.26, c.y + r * 0.32), Color("#f43f5e"), lw * 0.80, true)
		"lock":
			# Sleek padlock vector glyph (used for locked car previews)
			draw_arc(Vector2(c.x, c.y - r * 0.24), r * 0.44, PI, TAU, 18, col, lw * 0.88, true)
			draw_line(Vector2(c.x - r * 0.44, c.y - r * 0.24), Vector2(c.x - r * 0.44, c.y + r * 0.02), col, lw * 0.88, true)
			draw_line(Vector2(c.x + r * 0.44, c.y - r * 0.24), Vector2(c.x + r * 0.44, c.y + r * 0.02), col, lw * 0.88, true)
			draw_rect(Rect2(c.x - r * 0.64, c.y - r * 0.04, r * 1.28, r * 0.88), col, true)
			draw_circle(Vector2(c.x, c.y + r * 0.32), r * 0.14, Color("#0b1220"))
			draw_rect(Rect2(c.x - r * 0.06, c.y + r * 0.34, r * 0.12, r * 0.28), Color("#0b1220"), true)
		"check":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.64, c.y + r * 0.04),
				Vector2(c.x - r * 0.14, c.y + r * 0.56),
				Vector2(c.x + r * 0.72, c.y - r * 0.48),
			])
			draw_polyline(pts, col, lw * 1.05, true)

	if sub_label != "":
		var fnt: Font = get_theme_default_font()
		if fnt:
			var fs: int = 11
			var tw: float = fnt.get_string_size(sub_label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			var label_col: Color = Color(0.95, 0.97, 1.0, 0.94) if not disabled else Color(0.70, 0.76, 0.84, 0.50)
			draw_string(fnt, Vector2((s.x - tw) * 0.5, s.y - 10.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, label_col)
