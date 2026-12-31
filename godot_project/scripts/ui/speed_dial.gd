class_name SpeedDial
extends Control

# Minimalist motorsport curved-arc speedometer & tachometer dial (GRID Legends / Real Racing style).
# Shows sweeping tick marks, redline arc, crisp digital KM/H + Gear when driving,
# and morphs cleanly into a radial Car-XP charging gauge when on foot.

var is_driving: bool = true
var speed_kmh: float = 0.0
var max_kmh: float = 340.0
var nitro_pct: float = 0.0
var nitro_active: bool = false
var xp_pct: float = 0.0
var car_ready: bool = false


func _draw() -> void:
	var s: Vector2 = size
	if s.x < 40.0 or s.y < 40.0:
		return
	var c := Vector2(s.x * 0.5, s.y * 0.52)
	var r: float = minf(s.x, s.y) * 0.43

	# Soft translucent frosted dial backing (no clunky heavy square box!)
	draw_circle(c, r + 6.0, Color(0.02, 0.05, 0.11, 0.52))
	draw_arc(c, r + 6.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.14), 1.5, true)

	var a_start: float = deg_to_rad(140.0)
	var a_span: float = deg_to_rad(260.0)

	# Base track arc
	draw_arc(c, r, a_start, a_start + a_span, 44, Color(1.0, 1.0, 1.0, 0.16), 7.0, true)

	var fnt: Font = get_theme_default_font()

	if is_driving:
		var t: float = clampf(speed_kmh / maxf(1.0, max_kmh), 0.0, 1.0)
		# Redline tip zone
		var red_start: float = a_start + a_span * 0.78
		draw_arc(c, r, red_start, a_start + a_span, 18, Color(0.96, 0.25, 0.37, 0.42), 7.0, true)

		# Live speed fill arc (shifts electric cyan -> blazing orange/red on nitro or redline!)
		if t > 0.01:
			var fill_col: Color = Color("#38bdf8")
			if nitro_active:
				fill_col = Color("#818cf8")
			elif t > 0.78:
				fill_col = Color("#f43f5e")
			elif t > 0.55:
				fill_col = Color("#fb923c")
			draw_arc(c, r, a_start, a_start + a_span * t, 40, fill_col, 7.5, true)

		# Precision tick marks
		var ticks: int = 12
		for i in range(ticks + 1):
			var frac: float = float(i) / float(ticks)
			var ang: float = a_start + a_span * frac
			var major: bool = (i % 2 == 0)
			var p_in := c + Vector2(cos(ang), sin(ang)) * (r - (12.0 if major else 8.0))
			var p_out := c + Vector2(cos(ang), sin(ang)) * (r - 4.0)
			var tcol: Color = Color("#fb7185") if frac >= 0.78 else Color(1.0, 1.0, 1.0, 0.85 if major else 0.45)
			draw_line(p_in, p_out, tcol, 2.2 if major else 1.3, true)

		# Inner curved Nitro bar
		var r_nit: float = r - 18.0
		var n_start: float = deg_to_rad(158.0)
		var n_span: float = deg_to_rad(224.0)
		draw_arc(c, r_nit, n_start, n_start + n_span, 30, Color(1.0, 1.0, 1.0, 0.12), 4.0, true)
		var nt: float = clampf(nitro_pct / 100.0, 0.0, 1.0)
		if nt > 0.01:
			var ncol: Color = Color("#38bdf8") if not nitro_active else Color("#a78bfa")
			draw_arc(c, r_nit, n_start, n_start + n_span * nt, 30, ncol, 4.5, true)

		# Digital readout + unit + gear
		if fnt:
			var spd_str: String = "%d" % int(roundf(speed_kmh))
			var w_spd: float = fnt.get_string_size(spd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
			draw_string(fnt, Vector2(c.x - w_spd * 0.5, c.y + 8.0), spd_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Color.WHITE)
			var unit_str: String = "KM/H"
			var w_u: float = fnt.get_string_size(unit_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(fnt, Vector2(c.x - w_u * 0.5, c.y + 23.0), unit_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.80, 0.88, 0.96, 0.82))
			var gear_n: int = clampi(1 + int(floor(t * 5.99)), 1, 6)
			var g_str: String = "G%d" % gear_n
			var w_g: float = fnt.get_string_size(g_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string(fnt, Vector2(c.x - w_g * 0.5, c.y + r * 0.72), g_str, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("#fde047") if nitro_active else Color("#38bdf8"))
	else:
		# Running mode: clean radial Car-XP dial
		var xt: float = 1.0 if car_ready else clampf(xp_pct / 100.0, 0.0, 1.0)
		var xcol: Color = Color("#fbbf24") if car_ready else Color("#38bdf8")
		if xt > 0.01:
			draw_arc(c, r, a_start, a_start + a_span * xt, 40, xcol, 8.0, true)
		if fnt:
			var main_s: String = "GO" if car_ready else "%d%%" % int(roundf(xp_pct))
			var w_m: float = fnt.get_string_size(main_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30).x
			draw_string(fnt, Vector2(c.x - w_m * 0.5, c.y + 7.0), main_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("#fde047") if car_ready else Color.WHITE)
			var sub_s: String = "DRIVE READY" if car_ready else "CAR XP"
			var w_s: float = fnt.get_string_size(sub_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			draw_string(fnt, Vector2(c.x - w_s * 0.5, c.y + 23.0), sub_s, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, xcol)
