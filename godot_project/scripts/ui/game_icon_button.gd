class_name GameIconButton
extends Button

# Crisp, modern minimalist vector icon component (uniform stroke weight, rounded caps,
# glass sheen overlay, tinted halo badge for dock tiles, optional radial XP arc, and
# added coin / trophy icons for sleek HUD counters).

var icon_kind: String = ""
var accent_color: Color = Color("#ffffff")
var sub_label: String = ""
var pulse_amount: float = 0.0
var is_chamfered: bool = false
var is_dock_tile: bool = false
var ring_progress: float = -1.0
var ring_color: Color = Color("#38bdf8")


func _draw() -> void:
	var s: Vector2 = size
	if s.x <= 2.0 or s.y <= 2.0:
		return
	var is_pure_icon: bool = (sub_label == "")
	var is_round: bool = (not is_dock_tile) and absf(s.x - s.y) < 8.0
	var c: Vector2 = Vector2(s.x * 0.5, s.y * (0.40 if not is_pure_icon else 0.50))
	var r: float = minf(s.x, s.y) * (0.21 if not is_pure_icon else 0.28)
	var col: Color = accent_color
	if disabled:
		col = Color(accent_color.r, accent_color.g, accent_color.b, 0.34)
	elif is_pressed():
		col = col.lightened(0.22)
	elif is_hovered():
		col = col.lightened(0.12)

	# Modern frosted sheen & soft tinted halo inside buttons
	if is_round and ring_progress >= 0.0:
		var rad_outer: float = minf(s.x, s.y) * 0.5 - 4.0
		var pct: float = clampf(ring_progress, 0.0, 1.0)
		draw_arc(s * 0.5, rad_outer - 1.5, 0.0, TAU, 44, Color(1.0, 1.0, 1.0, 0.16), 4.5, true)
		if pct > 0.01:
			var arc_col: Color = Color("#fde047") if pct >= 0.999 else ring_color
			draw_arc(s * 0.5, rad_outer - 1.5, -PI * 0.5, -PI * 0.5 + TAU * pct, 44, arc_col, 5.2, true)
	elif is_round and mouse_filter != Control.MOUSE_FILTER_IGNORE:
		# Subtle top glass specular arc on round controls
		var rad_s: float = minf(s.x, s.y) * 0.5 - 5.0
		draw_arc(s * 0.5, rad_s, -PI * 0.78, -PI * 0.22, 20, Color(1.0, 1.0, 1.0, 0.26), 1.6, true)

	if is_dock_tile:
		# Soft rounded inner halo disc behind the icon + crisp bottom indicator pill
		var halo_a: float = 0.08 if disabled else 0.20
		draw_circle(c, r * 1.52, Color(accent_color.r, accent_color.g, accent_color.b, halo_a))
		draw_line(
			Vector2(s.x * 0.26, 2.0),
			Vector2(s.x * 0.74, 2.0),
			Color(1.0, 1.0, 1.0, 0.24 if not disabled else 0.08),
			1.5,
			true
		)
		if not disabled:
			draw_rect(
				Rect2(s.x * 0.5 - 10.0, s.y - 4.0, 20.0, 2.5),
				Color(accent_color.r, accent_color.g, accent_color.b, 0.85),
				true
			)

	if pulse_amount > 0.01:
		var p_rad: float = minf(s.x, s.y) * 0.5 + pulse_amount * 14.0
		var p_col: Color = Color(ring_color.r, ring_color.g, ring_color.b, 0.70 * (1.0 - pulse_amount))
		if is_round:
			draw_arc(s * 0.5, p_rad, 0.0, TAU, 36, p_col, 3.0, true)
		else:
			draw_arc(c, r * (1.40 + pulse_amount * 0.35), 0.0, TAU, 32, p_col, 2.2, true)

	var lw: float = maxf(2.2, r * 0.20)
	var icon_col: Color = Color.WHITE if (is_dock_tile and not disabled) else col
	if is_dock_tile and not disabled:
		icon_col = accent_color.lightened(0.58)

	match icon_kind:
		"coin":
			# Glossy layered gold coin icon
			var cg: Color = Color("#fbbf24")
			draw_circle(c, r * 0.94, Color("#d97706"))
			draw_circle(c, r * 0.82, cg)
			draw_arc(c, r * 0.62, 0.0, TAU, 24, Color("#fef08a"), maxf(1.4, lw * 0.55), true)
			draw_circle(Vector2(c.x - r * 0.24, c.y - r * 0.26), r * 0.20, Color(1.0, 0.98, 0.85, 0.70))
		"trophy":
			# Clean minimalist championship cup
			var tg: Color = col
			var cup := PackedVector2Array([
				Vector2(c.x - r * 0.58, c.y - r * 0.66),
				Vector2(c.x + r * 0.58, c.y - r * 0.66),
				Vector2(c.x + r * 0.40, c.y + r * 0.08),
				Vector2(c.x, c.y + r * 0.32),
				Vector2(c.x - r * 0.40, c.y + r * 0.08),
			])
			draw_colored_polygon(cup, tg)
			draw_arc(Vector2(c.x - r * 0.56, c.y - r * 0.30), r * 0.28, PI * 0.55, PI * 1.45, 14, tg, lw * 0.72, true)
			draw_arc(Vector2(c.x + r * 0.56, c.y - r * 0.30), r * 0.28, -PI * 0.45, PI * 0.45, 14, tg, lw * 0.72, true)
			draw_line(Vector2(c.x, c.y + r * 0.28), Vector2(c.x, c.y + r * 0.64), tg, lw * 0.88, true)
			draw_line(Vector2(c.x - r * 0.42, c.y + r * 0.68), Vector2(c.x + r * 0.42, c.y + r * 0.68), tg, lw * 0.95, true)
		"left":
			var pts := PackedVector2Array([
				Vector2(c.x + r * 0.34, c.y - r * 0.72),
				Vector2(c.x - r * 0.44, c.y),
				Vector2(c.x + r * 0.34, c.y + r * 0.72),
			])
			draw_polyline(pts, icon_col, lw * 1.15, true)
		"right":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.34, c.y - r * 0.72),
				Vector2(c.x + r * 0.44, c.y),
				Vector2(c.x - r * 0.34, c.y + r * 0.72),
			])
			draw_polyline(pts, icon_col, lw * 1.15, true)
		"up":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.72, c.y + r * 0.30),
				Vector2(c.x, c.y - r * 0.48),
				Vector2(c.x + r * 0.72, c.y + r * 0.30),
			])
			draw_polyline(pts, icon_col, lw * 1.15, true)
		"down":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.72, c.y - r * 0.30),
				Vector2(c.x, c.y + r * 0.48),
				Vector2(c.x + r * 0.72, c.y - r * 0.30),
			])
			draw_polyline(pts, icon_col, lw * 1.15, true)
		"nitro":
			# Sleek twin-chevron speed bolt
			var p1 := PackedVector2Array([
				Vector2(c.x - r * 0.56, c.y + r * 0.14),
				Vector2(c.x, c.y - r * 0.62),
				Vector2(c.x + r * 0.56, c.y + r * 0.14),
			])
			var p2 := PackedVector2Array([
				Vector2(c.x - r * 0.46, c.y + r * 0.62),
				Vector2(c.x, c.y - r * 0.04),
				Vector2(c.x + r * 0.46, c.y + r * 0.62),
			])
			draw_polyline(p1, icon_col, lw * 1.15, true)
			draw_polyline(p2, Color(icon_col.r, icon_col.g, icon_col.b, 0.72), lw * 0.95, true)
		"drift":
			draw_arc(c, r * 0.68, -PI * 0.85, PI * 0.55, 24, icon_col, lw * 0.95, true)
			draw_circle(Vector2(c.x + r * 0.42, c.y - r * 0.48), r * 0.18, icon_col)
			draw_line(Vector2(c.x - r * 0.78, c.y + r * 0.66), Vector2(c.x - r * 0.16, c.y + r * 0.66), Color(icon_col.r, icon_col.g, icon_col.b, 0.7), lw * 0.75, true)
		"car", "garage":
			# Clean line-art sports coupe silhouette (Lucide style)
			var roof := PackedVector2Array([
				Vector2(c.x - r * 0.72, c.y - r * 0.02),
				Vector2(c.x - r * 0.42, c.y - r * 0.52),
				Vector2(c.x + r * 0.40, c.y - r * 0.52),
				Vector2(c.x + r * 0.72, c.y - r * 0.02),
			])
			var body := PackedVector2Array([
				Vector2(c.x - r * 0.86, c.y + r * 0.36),
				Vector2(c.x - r * 0.82, c.y + r * 0.02),
				Vector2(c.x + r * 0.82, c.y + r * 0.02),
				Vector2(c.x + r * 0.86, c.y + r * 0.36),
				Vector2(c.x - r * 0.86, c.y + r * 0.36),
			])
			draw_polyline(roof, icon_col, lw * 0.88, true)
			draw_polyline(body, icon_col, lw * 0.88, true)
			draw_circle(Vector2(c.x - r * 0.48, c.y + r * 0.42), r * 0.22, Color("#0a101f"))
			draw_circle(Vector2(c.x + r * 0.48, c.y + r * 0.42), r * 0.22, Color("#0a101f"))
			draw_arc(Vector2(c.x - r * 0.48, c.y + r * 0.42), r * 0.20, 0.0, TAU, 16, icon_col, lw * 0.72, true)
			draw_arc(Vector2(c.x + r * 0.48, c.y + r * 0.42), r * 0.20, 0.0, TAU, 16, icon_col, lw * 0.72, true)
		"runner":
			draw_circle(Vector2(c.x + r * 0.16, c.y - r * 0.62), r * 0.20, icon_col)
			draw_line(Vector2(c.x + r * 0.06, c.y - r * 0.34), Vector2(c.x - r * 0.16, c.y + r * 0.20), icon_col, lw * 0.95, true)
			draw_line(Vector2(c.x - r * 0.16, c.y + r * 0.20), Vector2(c.x + r * 0.44, c.y + r * 0.72), icon_col, lw * 0.88, true)
			draw_line(Vector2(c.x - r * 0.16, c.y + r * 0.20), Vector2(c.x - r * 0.56, c.y + r * 0.58), icon_col, lw * 0.88, true)
			draw_line(Vector2(c.x + r * 0.02, c.y - r * 0.12), Vector2(c.x + r * 0.56, c.y + r * 0.06), icon_col, lw * 0.82, true)
		"globe":
			draw_arc(c, r * 0.78, 0.0, TAU, 32, icon_col, lw * 0.82, true)
			draw_line(Vector2(c.x - r * 0.76, c.y), Vector2(c.x + r * 0.76, c.y), icon_col, lw * 0.62, true)
			draw_arc(c, r * 0.38, -PI * 0.5, PI * 0.5, 20, icon_col, lw * 0.62, true)
			draw_arc(c, r * 0.38, PI * 0.5, PI * 1.5, 20, icon_col, lw * 0.62, true)
		"flag":
			draw_line(Vector2(c.x - r * 0.48, c.y - r * 0.78), Vector2(c.x - r * 0.48, c.y + r * 0.80), icon_col, lw * 0.82, true)
			var fpts := PackedVector2Array([
				Vector2(c.x - r * 0.46, c.y - r * 0.72),
				Vector2(c.x + r * 0.66, c.y - r * 0.34),
				Vector2(c.x - r * 0.46, c.y + r * 0.04),
			])
			draw_colored_polygon(fpts, Color(icon_col.r, icon_col.g, icon_col.b, 0.30))
			draw_polyline(PackedVector2Array([fpts[0], fpts[1], fpts[2], fpts[0]]), icon_col, lw * 0.80, true)
		"gift":
			draw_rect(Rect2(c.x - r * 0.64, c.y - r * 0.14, r * 1.28, r * 0.86), icon_col, false, lw * 0.78)
			draw_rect(Rect2(c.x - r * 0.74, c.y - r * 0.44, r * 1.48, r * 0.30), icon_col, false, lw * 0.78)
			draw_line(Vector2(c.x, c.y - r * 0.44), Vector2(c.x, c.y + r * 0.72), icon_col, lw * 0.75, true)
			draw_arc(Vector2(c.x - r * 0.22, c.y - r * 0.60), r * 0.17, 0.0, TAU, 16, icon_col, lw * 0.68, true)
			draw_arc(Vector2(c.x + r * 0.22, c.y - r * 0.60), r * 0.17, 0.0, TAU, 16, icon_col, lw * 0.68, true)
		"gear":
			# Minimalist precision ring gear
			draw_arc(c, r * 0.32, 0.0, TAU, 24, icon_col, lw * 0.82, true)
			draw_arc(c, r * 0.64, 0.0, TAU, 24, Color(icon_col.r, icon_col.g, icon_col.b, 0.38), lw * 0.45, true)
			for i in range(6):
				var a: float = float(i) * TAU / 6.0
				draw_line(
					Vector2(c.x + cos(a) * r * 0.48, c.y + sin(a) * r * 0.48),
					Vector2(c.x + cos(a) * r * 0.84, c.y + sin(a) * r * 0.84),
					icon_col,
					lw * 0.90,
					true
				)
		"pause":
			draw_line(Vector2(c.x - r * 0.32, c.y - r * 0.62), Vector2(c.x - r * 0.32, c.y + r * 0.62), icon_col, lw * 1.25, true)
			draw_line(Vector2(c.x + r * 0.32, c.y - r * 0.62), Vector2(c.x + r * 0.32, c.y + r * 0.62), icon_col, lw * 1.25, true)
		"cam":
			draw_rect(Rect2(c.x - r * 0.74, c.y - r * 0.38, r * 1.48, r * 0.94), icon_col, false, lw * 0.78)
			draw_arc(Vector2(c.x, c.y + r * 0.09), r * 0.28, 0.0, TAU, 20, icon_col, lw * 0.75, true)
			draw_line(Vector2(c.x - r * 0.24, c.y - r * 0.60), Vector2(c.x + r * 0.24, c.y - r * 0.60), icon_col, lw * 0.88, true)
		"play":
			var tri := PackedVector2Array([
				Vector2(c.x - r * 0.40, c.y - r * 0.70),
				Vector2(c.x + r * 0.68, c.y),
				Vector2(c.x - r * 0.40, c.y + r * 0.70),
			])
			draw_colored_polygon(tri, icon_col)
		"style":
			# Minimalist luxury crown line-art + jewel
			var cr := PackedVector2Array([
				Vector2(c.x - r * 0.76, c.y + r * 0.44),
				Vector2(c.x - r * 0.82, c.y - r * 0.30),
				Vector2(c.x - r * 0.34, c.y + r * 0.08),
				Vector2(c.x, c.y - r * 0.62),
				Vector2(c.x + r * 0.34, c.y + r * 0.08),
				Vector2(c.x + r * 0.82, c.y - r * 0.30),
				Vector2(c.x + r * 0.76, c.y + r * 0.44),
				Vector2(c.x - r * 0.76, c.y + r * 0.44),
			])
			draw_colored_polygon(cr, Color(icon_col.r, icon_col.g, icon_col.b, 0.28))
			draw_polyline(cr, icon_col, lw * 0.82, true)
			draw_circle(Vector2(c.x, c.y - r * 0.68), r * 0.11, Color("#fef08a"))
		"sound_on":
			var spk := PackedVector2Array([
				Vector2(c.x - r * 0.68, c.y - r * 0.26),
				Vector2(c.x - r * 0.30, c.y - r * 0.26),
				Vector2(c.x + r * 0.08, c.y - r * 0.60),
				Vector2(c.x + r * 0.08, c.y + r * 0.60),
				Vector2(c.x - r * 0.30, c.y + r * 0.26),
				Vector2(c.x - r * 0.68, c.y + r * 0.26),
			])
			draw_colored_polygon(spk, icon_col)
			draw_arc(Vector2(c.x + r * 0.14, c.y), r * 0.34, -PI * 0.36, PI * 0.36, 16, icon_col, lw * 0.72, true)
			draw_arc(Vector2(c.x + r * 0.14, c.y), r * 0.62, -PI * 0.36, PI * 0.36, 18, icon_col, lw * 0.72, true)
		"sound_off":
			var spk := PackedVector2Array([
				Vector2(c.x - r * 0.68, c.y - r * 0.26),
				Vector2(c.x - r * 0.30, c.y - r * 0.26),
				Vector2(c.x + r * 0.08, c.y - r * 0.60),
				Vector2(c.x + r * 0.08, c.y + r * 0.60),
				Vector2(c.x - r * 0.30, c.y + r * 0.26),
				Vector2(c.x - r * 0.68, c.y + r * 0.26),
			])
			draw_colored_polygon(spk, Color(icon_col.r, icon_col.g, icon_col.b, 0.44))
			draw_line(Vector2(c.x + r * 0.24, c.y - r * 0.28), Vector2(c.x + r * 0.78, c.y + r * 0.28), Color("#fb7185"), lw * 0.85, true)
			draw_line(Vector2(c.x + r * 0.78, c.y - r * 0.28), Vector2(c.x + r * 0.24, c.y + r * 0.28), Color("#fb7185"), lw * 0.85, true)
		"lock":
			draw_arc(Vector2(c.x, c.y - r * 0.22), r * 0.40, PI, TAU, 18, icon_col, lw * 0.82, true)
			draw_line(Vector2(c.x - r * 0.40, c.y - r * 0.22), Vector2(c.x - r * 0.40, c.y + r * 0.02), icon_col, lw * 0.82, true)
			draw_line(Vector2(c.x + r * 0.40, c.y - r * 0.22), Vector2(c.x + r * 0.40, c.y + r * 0.02), icon_col, lw * 0.82, true)
			draw_rect(Rect2(c.x - r * 0.60, c.y - r * 0.02, r * 1.20, r * 0.80), icon_col, true)
			draw_circle(Vector2(c.x, c.y + r * 0.34), r * 0.13, Color("#0b1220"))
		"check":
			var pts := PackedVector2Array([
				Vector2(c.x - r * 0.58, c.y + r * 0.04),
				Vector2(c.x - r * 0.12, c.y + r * 0.52),
				Vector2(c.x + r * 0.66, c.y - r * 0.44),
			])
			draw_polyline(pts, icon_col, lw * 1.05, true)
		"missions":
			# Sleek checklist / quest card icon
			draw_rect(Rect2(c.x - r * 0.62, c.y - r * 0.72, r * 1.24, r * 1.44), Color(icon_col.r, icon_col.g, icon_col.b, 0.18), true)
			draw_rect(Rect2(c.x - r * 0.62, c.y - r * 0.72, r * 1.24, r * 1.44), icon_col, false, lw * 0.74)
			for row_i in range(3):
				var ry: float = c.y - r * 0.34 + float(row_i) * r * 0.36
				draw_circle(Vector2(c.x - r * 0.32, ry), r * 0.10, icon_col)
				draw_line(Vector2(c.x - r * 0.08, ry), Vector2(c.x + r * 0.38, ry), icon_col, lw * 0.72, true)
		"calendar":
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.54, r * 1.36, r * 1.22), Color(icon_col.r, icon_col.g, icon_col.b, 0.16), true)
			draw_rect(Rect2(c.x - r * 0.68, c.y - r * 0.54, r * 1.36, r * 1.22), icon_col, false, lw * 0.74)
			draw_line(Vector2(c.x - r * 0.68, c.y - r * 0.12), Vector2(c.x + r * 0.68, c.y - r * 0.12), icon_col, lw * 0.72, true)
			draw_line(Vector2(c.x - r * 0.34, c.y - r * 0.78), Vector2(c.x - r * 0.34, c.y - r * 0.42), icon_col, lw * 0.85, true)
			draw_line(Vector2(c.x + r * 0.34, c.y - r * 0.78), Vector2(c.x + r * 0.34, c.y - r * 0.42), icon_col, lw * 0.85, true)
			for gi in range(2):
				for gj in range(3):
					draw_circle(Vector2(c.x - r * 0.34 + float(gj) * r * 0.34, c.y + r * 0.18 + float(gi) * r * 0.28), r * 0.09, icon_col)
		"user":
			draw_circle(Vector2(c.x, c.y - r * 0.34), r * 0.32, icon_col)
			draw_arc(Vector2(c.x, c.y + r * 0.62), r * 0.54, PI * 1.12, PI * 1.88, 20, icon_col, lw * 0.90, true)
		"close":
			draw_line(Vector2(c.x - r * 0.52, c.y - r * 0.52), Vector2(c.x + r * 0.52, c.y + r * 0.52), icon_col, lw * 1.0, true)
			draw_line(Vector2(c.x + r * 0.52, c.y - r * 0.52), Vector2(c.x - r * 0.52, c.y + r * 0.52), icon_col, lw * 1.0, true)
		"star":
			var spts := PackedVector2Array()
			for k in range(10):
				var sa: float = -PI * 0.5 + float(k) * PI / 5.0
				var sr: float = r * (0.82 if k % 2 == 0 else 0.36)
				spts.append(Vector2(c.x + cos(sa) * sr, c.y + sin(sa) * sr))
			draw_colored_polygon(spts, icon_col)

	if sub_label != "":
		var fnt: Font = get_theme_default_font()
		if fnt:
			var fs: int = 11
			var tw: float = fnt.get_string_size(sub_label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
			var label_col: Color = Color("#0b1220") if (ring_progress >= 0.999 and not is_dock_tile) else (Color(0.95, 0.97, 1.0, 0.96) if not disabled else Color(0.72, 0.78, 0.86, 0.42))
			draw_string(fnt, Vector2((s.x - tw) * 0.5, s.y - 11.0), sub_label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, label_col)
