extends Node

const SAVE_PATH := "user://sheru_save.json"
const BACKUP_PATH := "user://sheru_save_backup.json"

var data: Dictionary = {}


func _ready() -> void:
	data = load_save()


func default_save() -> Dictionary:
	return {
		"version": 1,
		"coins": 750,
		"best_score": 0,
		"best_distance": 0,
		"best_drift": 0,
		"races_won": 0,
		"total_coins": 0,
		"total_distance": 0,
		"near_misses": 0,
		"vehicles_entered": 0,
		"selected_vehicle": "sheru_gtr",
		"unlocked_vehicles": ["sheru_gtr"],
		"selected_suit": "suit_white",
		"unlocked_suits": ["suit_white"],
		"selected_shades": "shade_aviator",
		"unlocked_shades": ["shade_aviator"],
		"selected_sneakers": "shoe_gold",
		"unlocked_sneakers": ["shoe_gold"],
		"vehicle_paints": {
			"sheru_gtr": "#f5f2ea",
			"imperial_suv": "#1b1d22",
			"bombay_roadster": "#c92a2a",
			"royal_superbike": "#e5b23a",
			"maharaja_v12": "#e5b23a",
		},
		"vehicle_upgrades": {
			"sheru_gtr": {"engine": 1, "nitro": 1, "handling": 1},
			"imperial_suv": {"engine": 1, "nitro": 1, "handling": 1},
			"bombay_roadster": {"engine": 1, "nitro": 1, "handling": 1},
			"royal_superbike": {"engine": 1, "nitro": 1, "handling": 1},
			"maharaja_v12": {"engine": 1, "nitro": 1, "handling": 1},
		},
		"claimed_missions": [],
		"daily_day": 0,
		"last_daily_date": "",
		"settings": {
			"muted": false,
			"music_volume": 0.65,
			"sfx_volume": 0.85,
			"steering_sensitivity": 1.0,
			"graphics": "medium",
			"touch_controls": true,
			"control_scale": 1.34,
			"control_opacity": 0.94,
			"control_lift": 34.0,
			"swap_controls": false,
			"btn_offsets": {},
		},
	}


func load_save() -> Dictionary:
	for path in [SAVE_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(path):
			var f := FileAccess.open(path, FileAccess.READ)
			if f:
				var parsed: Variant = JSON.parse_string(f.get_as_text())
				f.close()
				if typeof(parsed) == TYPE_DICTIONARY:
					return _merge_defaults(default_save(), parsed)
	return default_save()


func _merge_defaults(base: Dictionary, loaded: Dictionary) -> Dictionary:
	for key in loaded.keys():
		if base.has(key):
			if typeof(base[key]) == TYPE_DICTIONARY and typeof(loaded[key]) == TYPE_DICTIONARY:
				base[key] = _merge_defaults(base[key], loaded[key])
			else:
				base[key] = loaded[key]
	return base


func persist() -> void:
	# Atomic backup before overwrite for crash-safe persistence on Android
	if FileAccess.file_exists(SAVE_PATH):
		var old_f := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if old_f:
			var old_txt := old_f.get_as_text()
			old_f.close()
			var bak := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if bak:
				bak.store_string(old_txt)
				bak.close()
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(data))
		f.close()


func can_claim_daily() -> bool:
	var today := Time.get_date_string_from_system()
	return str(data.get("last_daily_date", "")) != today


func claim_daily() -> int:
	if not can_claim_daily():
		return 0
	var day_idx: int = int(data.get("daily_day", 0)) % GameData.DAILY_REWARDS.size()
	var reward: int = GameData.DAILY_REWARDS[day_idx]
	data["coins"] = int(data["coins"]) + reward
	data["total_coins"] = int(data["total_coins"]) + reward
	data["daily_day"] = (day_idx + 1) % GameData.DAILY_REWARDS.size()
	data["last_daily_date"] = Time.get_date_string_from_system()
	persist()
	return reward


func record_run(score: int, coins_earned: int, distance_m: int, drift_pts: int, near_miss: int, entered_cars: int, won_race: bool) -> void:
	data["coins"] = int(data["coins"]) + coins_earned
	data["total_coins"] = int(data["total_coins"]) + coins_earned
	data["best_score"] = maxi(int(data["best_score"]), score)
	data["best_distance"] = maxi(int(data["best_distance"]), distance_m)
	data["best_drift"] = maxi(int(data["best_drift"]), drift_pts)
	data["total_distance"] = int(data["total_distance"]) + distance_m
	data["near_misses"] = int(data["near_misses"]) + near_miss
	data["vehicles_entered"] = int(data["vehicles_entered"]) + entered_cars
	if won_race:
		data["races_won"] = int(data["races_won"]) + 1
	persist()
