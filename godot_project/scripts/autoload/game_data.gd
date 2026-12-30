extends Node

const LANE_POSITIONS: Array[float] = [-3.6, 0.0, 3.6]
const ROAD_HALF_WIDTH: float = 6.2
const STREET_RACE_DISTANCE: float = 1200.0
const TRAFFIC_CHALLENGE_TARGET: int = 12
const DRIFT_CHALLENGE_TARGET: int = 3500
const TIMED_CHALLENGE_DURATION: float = 60.0

const VEHICLES: Array[Dictionary] = [
	{
		"id": "sheru_gtr",
		"name": "Sheru GT-R Coupe",
		"category": "Sports Coupe",
		"price": 0,
		"top_speed_kmh": 265,
		"acceleration": 78,
		"handling": 82,
		"drift_control": 84,
		"nitro_capacity": 75,
		"paint": "#f5f2ea",
		"open_top": false,
		"is_bike": false,
	},
	{
		"id": "imperial_suv",
		"name": "Imperial G-Wagon SUV",
		"category": "Luxury SUV",
		"price": 600,
		"top_speed_kmh": 245,
		"acceleration": 74,
		"handling": 76,
		"drift_control": 72,
		"nitro_capacity": 88,
		"paint": "#1b1d22",
		"open_top": false,
		"is_bike": false,
	},
	{
		"id": "bombay_roadster",
		"name": "Bombay Viper Roadster",
		"category": "Convertible",
		"price": 1200,
		"top_speed_kmh": 295,
		"acceleration": 88,
		"handling": 90,
		"drift_control": 92,
		"nitro_capacity": 84,
		"paint": "#c92a2a",
		"open_top": true,
		"is_bike": false,
	},
	{
		"id": "royal_superbike",
		"name": "Royal Phantom Superbike",
		"category": "Superbike",
		"price": 1800,
		"top_speed_kmh": 315,
		"acceleration": 96,
		"handling": 94,
		"drift_control": 80,
		"nitro_capacity": 82,
		"paint": "#e5b23a",
		"open_top": true,
		"is_bike": true,
	},
	{
		"id": "maharaja_v12",
		"name": "Maharaja V12 Hypercar",
		"category": "Supercar",
		"price": 2800,
		"top_speed_kmh": 345,
		"acceleration": 98,
		"handling": 95,
		"drift_control": 95,
		"nitro_capacity": 100,
		"paint": "#e5b23a",
		"open_top": false,
		"is_bike": false,
	},
]

const BIOMES: Dictionary = {
	"mumbai_marine": {
		"name": "Mumbai Marine Drive",
		"fog": Color("#e6955c"),
		"ground": Color("#5c5347"),
		"has_ocean": true,
		"surface": "asphalt",
	},
	"goa_beach": {
		"name": "Goa Beach Highway",
		"fog": Color("#f0b575"),
		"ground": Color("#d8ba82"),
		"has_ocean": true,
		"surface": "sand",
	},
	"jaipur_bazaar": {
		"name": "Jaipur Bazaar Street",
		"fog": Color("#de8261"),
		"ground": Color("#c27b66"),
		"has_ocean": false,
		"surface": "asphalt",
	},
	"himalayan_pass": {
		"name": "Himalayan Mountain Pass",
		"fog": Color("#a7c2d6"),
		"ground": Color("#536358"),
		"has_ocean": false,
		"surface": "asphalt",
	},
	"thar_desert": {
		"name": "Thar Desert Highway",
		"fog": Color("#e8a358"),
		"ground": Color("#d99f57"),
		"has_ocean": false,
		"surface": "sand",
	},
}

const BIOME_ORDER: Array[String] = [
	"mumbai_marine",
	"goa_beach",
	"jaipur_bazaar",
	"himalayan_pass",
	"thar_desert",
]

const GAME_MODES: Array[Dictionary] = [
	{"id": "endless_rush", "name": "Endless Rush", "desc": "Hybrid 3-lane running + supercar driving"},
	{"id": "street_race", "name": "Street Race", "desc": "Beat 3 billionaire rivals over 1,200m"},
	{"id": "traffic_challenge", "name": "Traffic Challenge", "desc": "Score 12 near-misses in 60 seconds"},
	{"id": "drift_challenge", "name": "Drift Challenge", "desc": "Bank 3,500+ drift points in 60 seconds"},
	{"id": "free_roam", "name": "Free Roam", "desc": "Explore Indian highways with no fail state"},
]

const POWER_UPS: Dictionary = {
	"magnet": {"label": "MAGNET", "duration": 10.0, "color": Color("#f5b942")},
	"shield": {"label": "SHIELD", "duration": 14.0, "color": Color("#38bdf8")},
	"super_nitro": {"label": "NITRO", "duration": 6.0, "color": Color("#fb923c")},
	"bodyguard": {"label": "SQUAD", "duration": 9.0, "color": Color("#e2e8f0")},
	"jetpack": {"label": "JETPACK", "duration": 7.0, "color": Color("#facc15")},
	"golden_aura": {"label": "2X AURA", "duration": 12.0, "color": Color("#fbbf24")},
	"royal_escape": {"label": "ESCAPE", "duration": 8.0, "color": Color("#c084fc")},
}

const PAINT_SWATCHES: Array[Dictionary] = [
	{"name": "Pearl White", "hex": "#f5f2ea"},
	{"name": "Sovereign Gold", "hex": "#e5b23a"},
	{"name": "Ruby Royal", "hex": "#c92a2a"},
	{"name": "Obsidian Black", "hex": "#181a1f"},
	{"name": "Emerald Crown", "hex": "#136f4f"},
	{"name": "Marine Cobalt", "hex": "#1e4ea8"},
]

const SUITS: Array[Dictionary] = [
	{"id": "suit_white", "name": "Billionaire White", "hex": "#ffffff", "tie": "#e02424", "price": 0},
	{"id": "suit_gold", "name": "Maharaja Gold", "hex": "#f5c242", "tie": "#111827", "price": 450},
	{"id": "suit_black", "name": "Mumbai Mafia", "hex": "#1a1f2b", "tie": "#f5c242", "price": 600},
	{"id": "suit_crimson", "name": "Royal Crimson", "hex": "#b91c1c", "tie": "#ffd43b", "price": 800},
	{"id": "suit_emerald", "name": "Emerald King", "hex": "#047857", "tie": "#fde047", "price": 1000},
]

const SHADES: Array[Dictionary] = [
	{"id": "shade_aviator", "name": "Black Aviator", "hex": "#0c1018", "price": 0},
	{"id": "shade_gold", "name": "Gold Mirror", "hex": "#f5c242", "price": 250},
	{"id": "shade_cyan", "name": "Cyber Cyan", "hex": "#38bdf8", "price": 350},
	{"id": "shade_ruby", "name": "Ruby Star", "hex": "#ef4444", "price": 500},
]

const SNEAKERS: Array[Dictionary] = [
	{"id": "shoe_gold", "name": "Gold Soles", "hex": "#f5c242", "price": 0},
	{"id": "shoe_cyan", "name": "Neon Pulse", "hex": "#22d3ee", "price": 300},
	{"id": "shoe_fire", "name": "Blaze Red", "hex": "#ef4444", "price": 400},
	{"id": "shoe_ice", "name": "Diamond Ice", "hex": "#e2e8f0", "price": 600},
]

const DAILY_REWARDS: Array[int] = [150, 250, 400, 550, 750, 1000, 1500]

const MISSIONS: Array[Dictionary] = [
	{"id": "m_coins_150", "title": "Pocket Change", "metric": "total_coins", "target": 150, "reward": 250},
	{"id": "m_dist_1500", "title": "Marine Drive King", "metric": "total_distance", "target": 1500, "reward": 350},
	{"id": "m_valet_3", "title": "VIP Valet", "metric": "vehicles_entered", "target": 3, "reward": 400},
	{"id": "m_miss_15", "title": "Close Shave", "metric": "near_misses", "target": 15, "reward": 500},
	{"id": "m_drift_3000", "title": "Mumbai Drift", "metric": "best_drift", "target": 3000, "reward": 650},
	{"id": "m_race_1", "title": "Street Sovereign", "metric": "races_won", "target": 1, "reward": 800},
]

const DIALOGUES: Dictionary = {
	"start": [
		"Sheru Bhai is on the road — clear the lane!",
		"Time to show Mumbai how a billionaire rushes.",
		"Fresh white suit, full tank, zero limits!",
	],
	"enter_car": [
		"Valet service? I drive my own V12!",
		"Watch the paint, boys — Billionaire Express!",
	],
	"exit_car": [
		"Parking is optional. Keep running!",
		"Out of fuel, never out of style!",
	],
	"nitro": [
		"Full nitro! Hold onto your sunglasses!",
		"Royal turbo engaged — catch me if you can!",
	],
	"crash": [
		"Hey! That was a custom Italian bumper!",
		"Who gave that truck a license?!",
	],
	"shield": [
		"Golden Shield! Not even a scratch on the blazer.",
	],
	"victory": [
		"First place — as expected for Sheru Bhai!",
	],
}

# Active session selection shared between main_menu.tscn and game.tscn
var selected_mode: String = "endless_rush"
var selected_biome: String = "mumbai_marine"
var selected_weather: String = "sunset"


func get_vehicle_spec(vehicle_id: String) -> Dictionary:
	for v in VEHICLES:
		if v["id"] == vehicle_id:
			return v
	return VEHICLES[0]


func get_biome_for_distance(distance_m: float) -> String:
	var idx: int = int(floor(maxf(0.0, distance_m) / 350.0)) % BIOME_ORDER.size()
	return BIOME_ORDER[idx]


func pick_dialogue(key: String) -> String:
	var list: Array = DIALOGUES.get(key, [])
	if list.is_empty():
		return ""
	return str(list[randi() % list.size()])
