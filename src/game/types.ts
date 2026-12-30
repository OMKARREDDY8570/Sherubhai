export type GameScreenState = 'title' | 'playing' | 'paused' | 'gameover';

export type PlayPhase = 'running' | 'driving';

export type GameModeId =
  | 'endless_rush'
  | 'street_race'
  | 'traffic_challenge'
  | 'drift_challenge'
  | 'free_roam';

export type BiomeId =
  | 'mumbai_marine'
  | 'goa_beach'
  | 'jaipur_bazaar'
  | 'himalayan_pass'
  | 'thar_desert';

export type WeatherId = 'sunset' | 'day' | 'night' | 'monsoon';

export type CameraMode = 'chase' | 'hood' | 'cockpit' | 'cinematic';

export type GraphicsQuality = 'low' | 'medium' | 'high';

export type GearboxMode = 'auto' | 'manual';

export type PowerUpId =
  | 'magnet'
  | 'shield'
  | 'super_nitro'
  | 'bodyguard'
  | 'jetpack'
  | 'golden_aura'
  | 'royal_escape';

export type VehicleId =
  | 'sheru_gtr'
  | 'maharaja_v12'
  | 'imperial_suv'
  | 'bombay_roadster'
  | 'royal_superbike';

export type SuitId = 'white_billionaire' | 'royal_sherwani' | 'midnight_tux' | 'desert_maharaja';
export type ShadesId = 'classic_noir' | 'gold_aviator' | 'ruby_vip';
export type ChainId = 'cuban_gold' | 'diamond_lion' | 'emerald_crown';

export interface VehicleSpec {
  id: VehicleId;
  name: string;
  category: 'Sports Coupe' | 'Supercar' | 'Luxury SUV' | 'Convertible' | 'Superbike';
  price: number;
  topSpeedKmh: number;
  acceleration: number; // 0-100 rating
  handling: number; // 0-100 rating
  driftControl: number; // 0-100 rating
  nitroCapacity: number; // 0-100 rating
  defaultPaint: string;
  openTop?: boolean;
  isBike?: boolean;
}

export interface CosmeticItem<T extends string = string> {
  id: T;
  name: string;
  price: number;
  primaryColor: string;
  accentColor: string;
}

export interface PaintSwatch {
  id: string;
  name: string;
  hex: string;
  metalness: number;
  clearcoat: number;
}

export interface MissionDef {
  id: string;
  title: string;
  description: string;
  metric: 'coins' | 'distance' | 'driftScore' | 'nearMisses' | 'vehiclesEntered' | 'racesWon';
  target: number;
  reward: number;
}

export interface GameSettings {
  graphics: GraphicsQuality;
  gearbox: GearboxMode;
  steeringSensitivity: number; // 0.5 - 1.5
  musicVolume: number; // 0 - 1
  sfxVolume: number; // 0 - 1
  voiceVolume: number; // 0 - 1
  showTouchControls: boolean;
  muted: boolean;
}

export interface VehicleUpgrades {
  engine: number; // 1-5
  nitro: number; // 1-5
  handling: number; // 1-5
}

export interface SaveData {
  version: number;
  coins: number;
  bestScore: number;
  bestDistance: number;
  bestDriftScore: number;
  racesWon: number;
  totalCoinsEarned: number;
  totalDistance: number;
  totalNearMisses: number;
  totalVehiclesEntered: number;
  selectedVehicle: VehicleId;
  unlockedVehicles: VehicleId[];
  vehiclePaints: Record<VehicleId, string>;
  vehicleUpgrades: Record<VehicleId, VehicleUpgrades>;
  selectedSuit: SuitId;
  unlockedSuits: SuitId[];
  selectedShades: ShadesId;
  unlockedShades: ShadesId[];
  selectedChain: ChainId;
  unlockedChains: ChainId[];
  claimedMissions: string[];
  dailyRewardDay: number; // 0-6
  lastDailyClaimDate: string | null; // YYYY-MM-DD
  settings: GameSettings;
}

export interface ActivePowerUpState {
  id: PowerUpId;
  remaining: number;
  duration: number;
}

export interface HudSnapshot {
  screen: GameScreenState;
  mode: GameModeId;
  phase: PlayPhase;
  biome: BiomeId;
  weather: WeatherId;
  cameraMode: CameraMode;
  score: number;
  coinsRun: number;
  distance: number;
  speedKmh: number;
  rpmRatio: number; // 0..1
  gear: number; // 1..6
  engineTemp: number; // 70..125 C
  nitro: number; // 0..100
  fuel: number; // 0..100
  vehicleCharge: number; // 0..100 (runner mode meter to summon car)
  health: number; // 0..3
  maxHealth: number;
  multiplier: number;
  comboCount: number;
  driftScore: number;
  currentDrift: number;
  nearMisses: number;
  racePosition: number; // 1..4
  raceProgress: number; // 0..1
  challengeTimer: number; // seconds left in timed modes
  activePowerUps: ActivePowerUpState[];
  dialogueLine: string | null;
  minimapBlips: Array<{ x: number; z: number; kind: 'traffic' | 'rival' | 'pickup' }>;
  isDrifting: boolean;
  isNitroActive: boolean;
  hasShield: boolean;
  surface: 'asphalt' | 'wet' | 'sand';
  victory: boolean;
  endReason: string;
}

export interface RunOutcome {
  victory: boolean;
  mode: GameModeId;
  score: number;
  bestScore: number;
  isNewBest: boolean;
  coinsCollected: number;
  bonusCoins: number;
  distance: number;
  driftScore: number;
  nearMisses: number;
  racePosition: number;
  reason: string;
}

export const LANE_POSITIONS = [-3.6, 0, 3.6] as const;
export const ROAD_HALF_WIDTH = 6.2;

export const VEHICLES: VehicleSpec[] = [
  {
    id: 'sheru_gtr',
    name: 'Sheru GT-R Coupe',
    category: 'Sports Coupe',
    price: 0,
    topSpeedKmh: 265,
    acceleration: 78,
    handling: 82,
    driftControl: 84,
    nitroCapacity: 75,
    defaultPaint: '#f5f2ea',
  },
  {
    id: 'imperial_suv',
    name: 'Imperial G-Wagon SUV',
    category: 'Luxury SUV',
    price: 600,
    topSpeedKmh: 245,
    acceleration: 74,
    handling: 76,
    driftControl: 72,
    nitroCapacity: 88,
    defaultPaint: '#1b1d22',
  },
  {
    id: 'bombay_roadster',
    name: 'Bombay Viper Roadster',
    category: 'Convertible',
    price: 1200,
    topSpeedKmh: 295,
    acceleration: 88,
    handling: 90,
    driftControl: 92,
    nitroCapacity: 84,
    defaultPaint: '#c92a2a',
    openTop: true,
  },
  {
    id: 'royal_superbike',
    name: 'Royal Phantom Superbike',
    category: 'Superbike',
    price: 1800,
    topSpeedKmh: 315,
    acceleration: 96,
    handling: 94,
    driftControl: 80,
    nitroCapacity: 82,
    defaultPaint: '#d99b26',
    isBike: true,
  },
  {
    id: 'maharaja_v12',
    name: 'Maharaja V12 Hypercar',
    category: 'Supercar',
    price: 2800,
    topSpeedKmh: 345,
    acceleration: 98,
    handling: 95,
    driftControl: 95,
    nitroCapacity: 100,
    defaultPaint: '#e5b23a',
  },
];

export const PAINT_SWATCHES: PaintSwatch[] = [
  { id: 'pearl_white', name: 'Pearl White', hex: '#f5f2ea', metalness: 0.45, clearcoat: 1.0 },
  { id: 'sovereign_gold', name: 'Sovereign Gold', hex: '#e5b23a', metalness: 0.88, clearcoat: 1.0 },
  { id: 'ruby_royal', name: 'Ruby Royal', hex: '#c92a2a', metalness: 0.72, clearcoat: 1.0 },
  { id: 'obsidian', name: 'Obsidian Black', hex: '#181a1f', metalness: 0.65, clearcoat: 1.0 },
  { id: 'emerald_maharaja', name: 'Emerald Crown', hex: '#136f4f', metalness: 0.75, clearcoat: 1.0 },
  { id: 'cobalt_mumbai', name: 'Marine Cobalt', hex: '#1e4ea8', metalness: 0.78, clearcoat: 1.0 },
];

export const SUITS: CosmeticItem<SuitId>[] = [
  { id: 'white_billionaire', name: 'Billionaire White Suit', price: 0, primaryColor: '#f7f4ec', accentColor: '#d4a337' },
  { id: 'royal_sherwani', name: 'Royal Gold Sherwani', price: 500, primaryColor: '#e7c165', accentColor: '#8f1d24' },
  { id: 'midnight_tux', name: 'Obsidian VIP Tuxedo', price: 900, primaryColor: '#191b22', accentColor: '#f2c14e' },
  { id: 'desert_maharaja', name: 'Saffron Maharaja Coat', price: 1400, primaryColor: '#d96b27', accentColor: '#f8e3a1' },
];

export const SHADES: CosmeticItem<ShadesId>[] = [
  { id: 'classic_noir', name: 'Noir Aviators', price: 0, primaryColor: '#0e0f12', accentColor: '#d4a337' },
  { id: 'gold_aviator', name: '24K Mirror Shades', price: 350, primaryColor: '#c99728', accentColor: '#fff2c2' },
  { id: 'ruby_vip', name: 'Bombay Ruby Tint', price: 650, primaryColor: '#9e1922', accentColor: '#f0b840' },
];

export const CHAINS: CosmeticItem<ChainId>[] = [
  { id: 'cuban_gold', name: 'Heavy Cuban Gold', price: 0, primaryColor: '#f2bf42', accentColor: '#fff0b3' },
  { id: 'diamond_lion', name: 'Diamond Lion Crest', price: 450, primaryColor: '#e6f0ff', accentColor: '#f2bf42' },
  { id: 'emerald_crown', name: 'Nizam Emerald Links', price: 850, primaryColor: '#17a36b', accentColor: '#f2bf42' },
];

export const BIOMES: Record<
  BiomeId,
  {
    name: string;
    subtitle: string;
    skyTop: number;
    skyBottom: number;
    fogColor: number;
    groundColor: number;
    accentColor: number;
    hasOcean: boolean;
    surface: 'asphalt' | 'sand';
  }
> = {
  mumbai_marine: {
    name: 'Mumbai Marine Drive',
    subtitle: 'Luxury Coastal Boulevard',
    skyTop: 0x2a2548,
    skyBottom: 0xf49d56,
    fogColor: 0xe6955c,
    groundColor: 0x5c5347,
    accentColor: 0xf2b84b,
    hasOcean: true,
    surface: 'asphalt',
  },
  goa_beach: {
    name: 'Goa Beach Highway',
    subtitle: 'Palm-Lined Sunset Coast',
    skyTop: 0x1d4d73,
    skyBottom: 0xf9b86c,
    fogColor: 0xf0b575,
    groundColor: 0xd8ba82,
    accentColor: 0x2bb3a3,
    hasOcean: true,
    surface: 'sand',
  },
  jaipur_bazaar: {
    name: 'Jaipur Bazaar Street',
    subtitle: 'Pink City Market Archways',
    skyTop: 0x422248,
    skyBottom: 0xe8805a,
    fogColor: 0xde8261,
    groundColor: 0xc27b66,
    accentColor: 0xffc845,
    hasOcean: false,
    surface: 'asphalt',
  },
  himalayan_pass: {
    name: 'Himalayan Mountain Pass',
    subtitle: 'High-Altitude Scenic Highway',
    skyTop: 0x1f3a5c,
    skyBottom: 0x9ec0d8,
    fogColor: 0xa7c2d6,
    groundColor: 0x536358,
    accentColor: 0xd9e8f5,
    hasOcean: false,
    surface: 'asphalt',
  },
  thar_desert: {
    name: 'Thar Desert Highway',
    subtitle: 'Golden Dunes Express',
    skyTop: 0x5a3222,
    skyBottom: 0xf2a54b,
    fogColor: 0xe8a358,
    groundColor: 0xd99f57,
    accentColor: 0xf5d17a,
    hasOcean: false,
    surface: 'sand',
  },
};

export const GAME_MODES: Array<{
  id: GameModeId;
  name: string;
  tagline: string;
  startPhase: PlayPhase;
  goalSummary: string;
}> = [
  {
    id: 'endless_rush',
    name: 'Endless Rush',
    tagline: 'Hybrid Running & Supercar Driving',
    startPhase: 'running',
    goalSummary: 'Sprint 3 lanes, grab supercar keys, and survive escalating biomes.',
  },
  {
    id: 'street_race',
    name: 'Street Race',
    tagline: 'Beat 3 Rival Supercars over 1,200m',
    startPhase: 'driving',
    goalSummary: 'Outrun aggressive billionaire rivals to the Mumbai Finish Arch.',
  },
  {
    id: 'traffic_challenge',
    name: 'Traffic Challenge',
    tagline: 'High-Speed Weaving & Near-Miss Combos',
    startPhase: 'driving',
    goalSummary: 'Score 12 near-misses in 60 seconds through dense Indian highway traffic.',
  },
  {
    id: 'drift_challenge',
    name: 'Drift Challenge',
    tagline: '60-Second Coastal Drift Trial',
    startPhase: 'driving',
    goalSummary: 'Hold handbrake drifts (Space) to rack up 3,500+ drift points.',
  },
  {
    id: 'free_roam',
    name: 'Free Roam',
    tagline: 'Explore Biomes On Foot or Behind the Wheel',
    startPhase: 'driving',
    goalSummary: 'No fail state — switch freely between running and driving with [E].',
  },
];

export const POWER_UP_META: Record<
  PowerUpId,
  { name: string; shortLabel: string; duration: number; color: string; description: string }
> = {
  magnet: {
    name: 'Billionaire Magnet',
    shortLabel: 'MAGNET',
    duration: 10,
    color: '#f5b942',
    description: 'Pulls all nearby coins across lanes',
  },
  shield: {
    name: 'Golden Shield',
    shortLabel: 'SHIELD',
    duration: 14,
    color: '#38bdf8',
    description: 'Absorbs one heavy collision',
  },
  super_nitro: {
    name: 'Super Nitro',
    shortLabel: 'NITRO',
    duration: 6,
    color: '#fb923c',
    description: 'Extreme speed surge and shockwave',
  },
  bodyguard: {
    name: 'Bodyguard Squad',
    shortLabel: 'SQUAD',
    duration: 9,
    color: '#e2e8f0',
    description: 'Escort SUVs clear nearby traffic',
  },
  jetpack: {
    name: 'Luxury Jetpack',
    shortLabel: 'JETPACK',
    duration: 7,
    color: '#facc15',
    description: 'Fly above traffic with aerial coin trails',
  },
  golden_aura: {
    name: 'Golden Aura',
    shortLabel: '2X AURA',
    duration: 12,
    color: '#fbbf24',
    description: 'Doubles coins and score gain',
  },
  royal_escape: {
    name: 'Royal Escape',
    shortLabel: 'ESCAPE',
    duration: 8,
    color: '#c084fc',
    description: 'Invulnerability and calm traffic flow',
  },
};

export const MISSIONS: MissionDef[] = [
  {
    id: 'm_coins_150',
    title: 'Pocket Change',
    description: 'Collect 150 Billionaire Coins across runs.',
    metric: 'coins',
    target: 150,
    reward: 250,
  },
  {
    id: 'm_dist_1500',
    title: 'Marine Drive King',
    description: 'Cover 1,500 meters in total distance.',
    metric: 'distance',
    target: 1500,
    reward: 350,
  },
  {
    id: 'm_vehicles_3',
    title: 'VIP Valet',
    description: 'Enter a luxury vehicle 3 times during runs.',
    metric: 'vehiclesEntered',
    target: 3,
    reward: 400,
  },
  {
    id: 'm_nearmiss_15',
    title: 'Close Shave',
    description: 'Pull off 15 high-speed near-misses in traffic.',
    metric: 'nearMisses',
    target: 15,
    reward: 500,
  },
  {
    id: 'm_drift_3000',
    title: 'Mumbai Drift',
    description: 'Achieve 3,000 drift points in a single run.',
    metric: 'driftScore',
    target: 3000,
    reward: 650,
  },
  {
    id: 'm_race_win_1',
    title: 'Street Sovereign',
    description: 'Win a Street Race against the billionaire rivals.',
    metric: 'racesWon',
    target: 1,
    reward: 800,
  },
];

export const DAILY_REWARDS = [150, 250, 400, 550, 750, 1000, 1500] as const;

export const SHERU_DIALOGUES = {
  start: [
    'Sheru Bhai is on the road — clear the lane!',
    'Time to show Mumbai how a billionaire rushes.',
    'Fresh white suit, full tank, zero limits!',
  ],
  coinStreak: [
    'Cash flows where Sheru goes!',
    'Gold suits a white lion.',
    'Add that to the penthouse fund!',
  ],
  enterCar: [
    'Valet service? I drive my own V12!',
    'Watch the paint, boys — Billionaire Express!',
    'From runway sprint to supercar drift!',
  ],
  exitCar: [
    'Parking is optional. Keep running!',
    'Out of fuel, never out of style!',
  ],
  nitro: [
    'Full nitro! Hold onto your sunglasses!',
    'Royal turbo engaged — catch me if you can!',
  ],
  crash: [
    'Hey! That was a custom Italian bumper!',
    'Who gave that truck a license?!',
    'Watch the mane, watch the suit!',
  ],
  shieldSave: [
    'Golden Shield! Not even a scratch on the blazer.',
    'Billionaire armor holds strong!',
  ],
  victory: [
    'First place — as expected for Sheru Bhai!',
    'Trophy secured. Chai and gold for everyone!',
  ],
} as const;
