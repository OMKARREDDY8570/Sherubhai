extends Node

# Mobile Thermal Performance Management, Frame Pacing & Non-Blocking Asset Loading.
# Keeps Android GPUs cool and responsive by scaling 3D resolution dynamically when frame times rise
# and avoiding hitching during scene transitions via threaded ResourceLoader requests.

const TARGET_FPS: int = 60
const SCALE_TIERS: Array[float] = [1.0, 0.85, 0.72]

var _tier_idx: int = 0
var _sample_time: float = 0.0
var _sample_frames: int = 0
var _pending_scene: String = ""
var _low_perf_streak: int = 0
var _high_perf_streak: int = 0
var _thermal_label: String = "OPTIMAL"

signal thermal_tier_changed(tier: int, scale_val: float, label: String)


func _ready() -> void:
	# Frame Pacing: lock to 60 FPS with vsync & keep screen awake during play
	Engine.max_fps = TARGET_FPS
	Engine.physics_ticks_per_second = 60
	if OS.has_feature("mobile"):
		DisplayServer.screen_set_keep_on(true)
	apply_graphics_preset(str(SaveManager.data["settings"].get("graphics", "medium")))


func apply_graphics_preset(preset: String) -> void:
	var vp: Viewport = get_viewport()
	if not vp:
		return
	if preset == "low":
		_tier_idx = 2
		vp.scaling_3d_scale = SCALE_TIERS[2]
		vp.msaa_3d = Viewport.MSAA_DISABLED
	elif preset == "high":
		_tier_idx = 0
		vp.scaling_3d_scale = SCALE_TIERS[0]
		vp.msaa_3d = Viewport.MSAA_2X
	else:
		_tier_idx = 0
		vp.scaling_3d_scale = SCALE_TIERS[0]
		vp.msaa_3d = Viewport.MSAA_DISABLED
	_thermal_label = "OPTIMAL"


func _process(delta: float) -> void:
	# Poll any background threaded scene load
	if _pending_scene != "":
		var status: int = ResourceLoader.load_threaded_get_status(_pending_scene)
		if status == ResourceLoader.THREAD_LOAD_LOADED:
			var packed: PackedScene = ResourceLoader.load_threaded_get(_pending_scene) as PackedScene
			_pending_scene = ""
			if packed:
				get_tree().change_scene_to_packed(packed)
		elif status == ResourceLoader.THREAD_LOAD_FAILED or status == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
			var fallback_path: String = _pending_scene
			_pending_scene = ""
			get_tree().change_scene_to_file(fallback_path)

	# Adaptive Thermal & Frame-Pacing Monitor (only runs inside active gameplay scene)
	_sample_time += delta
	_sample_frames += 1
	if _sample_time >= 2.5:
		var avg_fps: float = float(_sample_frames) / maxf(0.001, _sample_time)
		_sample_time = 0.0
		_sample_frames = 0
		var vp: Viewport = get_viewport()
		if not vp:
			return
		if avg_fps < 44.0 and _tier_idx < SCALE_TIERS.size() - 1:
			_low_perf_streak += 1
			_high_perf_streak = 0
			if _low_perf_streak >= 1:
				_tier_idx += 1
				_low_perf_streak = 0
				vp.scaling_3d_scale = SCALE_TIERS[_tier_idx]
				_thermal_label = "COOLING" if _tier_idx == 1 else "ECO"
				thermal_tier_changed.emit(_tier_idx, SCALE_TIERS[_tier_idx], _thermal_label)
		elif avg_fps > 56.5 and _tier_idx > 0 and str(SaveManager.data["settings"].get("graphics", "medium")) != "low":
			_high_perf_streak += 1
			_low_perf_streak = 0
			if _high_perf_streak >= 3:
				_tier_idx -= 1
				_high_perf_streak = 0
				vp.scaling_3d_scale = SCALE_TIERS[_tier_idx]
				_thermal_label = "OPTIMAL" if _tier_idx == 0 else "COOLING"
				thermal_tier_changed.emit(_tier_idx, SCALE_TIERS[_tier_idx], _thermal_label)
		else:
			_low_perf_streak = 0
			_high_perf_streak = 0


func load_scene_async(res_path: String) -> void:
	if _pending_scene == res_path:
		return
	var err: int = ResourceLoader.load_threaded_request(res_path, "PackedScene", true)
	if err == OK:
		_pending_scene = res_path
	else:
		get_tree().change_scene_to_file(res_path)


func get_thermal_scale() -> float:
	return SCALE_TIERS[_tier_idx]
