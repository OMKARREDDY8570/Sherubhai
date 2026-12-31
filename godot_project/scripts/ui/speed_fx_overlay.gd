class_name SpeedFxOverlay
extends Control

# Lightweight 60 FPS Android overlay drawing diagonal rain streaks (monsoon weather)
# and radial speed lines (during Nitro / high-speed rush) like GRID Legends / Asphalt.

var speed_intensity: float = 0.0 # 0..1
var rain_intensity: float = 0.0  # 0..1
var _phase: float = 0.0


func tick(dt: float, spd_i: float, rain_i: float) -> void:
	speed_intensity = clampf(spd_i, 0.0, 1.0)
	rain_intensity = clampf(rain_i, 0.0, 1.0)
	if speed_intensity > 0.02 or rain_intensity > 0.02:
		_phase += dt * 3.8
		visible = true
		queue_redraw()
	else:
		visible = false


func _draw() -> void:
	var s: Vector2 = size
	if s.x < 10.0 or s.y < 10.0:
		return
	var c := s * 0.5

	# Radial edge speed lines during Nitro / high velocity
	if speed_intensity > 0.03:
		var line_count: int = 24
		for i in range(line_count):
			var ang: float = (float(i) / float(line_count)) * TAU + fmod(_phase * 0.17 + float(i) * 0.73, 0.25)
			var pulse: float = fmod(_phase * 1.9 + float(i) * 0.37, 1.0)
			var r_in: float = lerpf(minf(s.x, s.y) * 0.42, minf(s.x, s.y) * 0.56, pulse)
			var r_out: float = r_in + lerpf(36.0, 110.0, speed_intensity)
			var p1 := c + Vector2(cos(ang), sin(ang)) * r_in
			var p2 := c + Vector2(cos(ang), sin(ang)) * r_out
			var col := Color(0.85, 0.95, 1.0, 0.32 * speed_intensity * (1.0 - pulse))
			draw_line(p1, p2, col, 1.8, true)

	# Crisp diagonal rain streaks (GRID Legends monsoon feel)
	if rain_intensity > 0.03:
		var drop_count: int = 38
		for i in range(drop_count):
			var seed_x: float = fmod(float(i) * 97.31, s.x)
			var fall: float = fmod(_phase * 520.0 + float(i) * 143.7, s.y + 120.0) - 60.0
			var drift: float = fall * 0.28
			var p1 := Vector2(fmod(seed_x + drift, s.x), fall)
			var p2 := p1 + Vector2(18.0, 56.0)
			var rcol := Color(0.88, 0.95, 1.0, 0.26 * rain_intensity)
			draw_line(p1, p2, rcol, 1.3, true)
