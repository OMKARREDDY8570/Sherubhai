import {
  ActivePowerUpState,
  BiomeId,
  CHAINS,
  ChainId,
  DAILY_REWARDS,
  GameModeId,
  LANE_POSITIONS,
  MISSIONS,
  PowerUpId,
  ROAD_HALF_WIDTH,
  SaveData,
  SHADES,
  ShadesId,
  SUITS,
  SuitId,
  VEHICLES,
  VehicleId,
  VehicleSpec,
  VehicleUpgrades,
} from './types';

export const SAVE_VERSION = 1;
export const STREET_RACE_DISTANCE = 1200;
export const TRAFFIC_CHALLENGE_TARGET = 12;
export const DRIFT_CHALLENGE_TARGET = 3500;
export const TIMED_CHALLENGE_DURATION = 60;

export const BIOME_SEQUENCE: BiomeId[] = [
  'mumbai_marine',
  'goa_beach',
  'jaipur_bazaar',
  'himalayan_pass',
  'thar_desert',
];

export function createDefaultSave(): SaveData {
  const paints: Record<VehicleId, string> = {
    sheru_gtr: '#f5f2ea',
    maharaja_v12: '#e5b23a',
    imperial_suv: '#181a1f',
    bombay_roadster: '#c92a2a',
    royal_superbike: '#e5b23a',
  };
  const upgrades: Record<VehicleId, VehicleUpgrades> = {
    sheru_gtr: { engine: 1, nitro: 1, handling: 1 },
    maharaja_v12: { engine: 1, nitro: 1, handling: 1 },
    imperial_suv: { engine: 1, nitro: 1, handling: 1 },
    bombay_roadster: { engine: 1, nitro: 1, handling: 1 },
    royal_superbike: { engine: 1, nitro: 1, handling: 1 },
  };
  return {
    version: SAVE_VERSION,
    coins: 750,
    bestScore: 0,
    bestDistance: 0,
    bestDriftScore: 0,
    racesWon: 0,
    totalCoinsEarned: 0,
    totalDistance: 0,
    totalNearMisses: 0,
    totalVehiclesEntered: 0,
    selectedVehicle: 'sheru_gtr',
    unlockedVehicles: ['sheru_gtr'],
    vehiclePaints: paints,
    vehicleUpgrades: upgrades,
    selectedSuit: 'white_billionaire',
    unlockedSuits: ['white_billionaire'],
    selectedShades: 'classic_noir',
    unlockedShades: ['classic_noir'],
    selectedChain: 'cuban_gold',
    unlockedChains: ['cuban_gold'],
    claimedMissions: [],
    dailyRewardDay: 0,
    lastDailyClaimDate: null,
    settings: {
      graphics: 'medium',
      gearbox: 'auto',
      steeringSensitivity: 1.0,
      musicVolume: 0.5,
      sfxVolume: 0.75,
      voiceVolume: 0.7,
      showTouchControls: false,
      muted: false,
    },
  };
}

export function sanitizeSaveData(raw: unknown): SaveData {
  const fallback = createDefaultSave();
  if (!raw || typeof raw !== 'object') return fallback;
  const src = raw as Partial<SaveData>;

  const validVehicles = new Set<VehicleId>(VEHICLES.map((v) => v.id));
  const validSuits = new Set<SuitId>(SUITS.map((s) => s.id));
  const validShades = new Set<ShadesId>(SHADES.map((s) => s.id));
  const validChains = new Set<ChainId>(CHAINS.map((c) => c.id));

  const unlockedVehicles: VehicleId[] = Array.isArray(src.unlockedVehicles)
    ? Array.from(
        new Set<VehicleId>([
          'sheru_gtr',
          ...src.unlockedVehicles.filter((id): id is VehicleId => validVehicles.has(id)),
        ]),
      )
    : fallback.unlockedVehicles;

  const selectedVehicle: VehicleId =
    src.selectedVehicle && unlockedVehicles.includes(src.selectedVehicle)
      ? src.selectedVehicle
      : 'sheru_gtr';

  const unlockedSuits: SuitId[] = Array.isArray(src.unlockedSuits)
    ? Array.from(
        new Set<SuitId>([
          'white_billionaire',
          ...src.unlockedSuits.filter((id): id is SuitId => validSuits.has(id)),
        ]),
      )
    : fallback.unlockedSuits;

  const unlockedShades: ShadesId[] = Array.isArray(src.unlockedShades)
    ? Array.from(
        new Set<ShadesId>([
          'classic_noir',
          ...src.unlockedShades.filter((id): id is ShadesId => validShades.has(id)),
        ]),
      )
    : fallback.unlockedShades;

  const unlockedChains: ChainId[] = Array.isArray(src.unlockedChains)
    ? Array.from(
        new Set<ChainId>([
          'cuban_gold',
          ...src.unlockedChains.filter((id): id is ChainId => validChains.has(id)),
        ]),
      )
    : fallback.unlockedChains;

  const vehiclePaints = { ...fallback.vehiclePaints };
  if (src.vehiclePaints && typeof src.vehiclePaints === 'object') {
    for (const id of validVehicles) {
      const hex = src.vehiclePaints[id];
      if (typeof hex === 'string' && /^#[0-9a-fA-F]{6}$/.test(hex)) {
        vehiclePaints[id] = hex;
      }
    }
  }

  const vehicleUpgrades = { ...fallback.vehicleUpgrades };
  if (src.vehicleUpgrades && typeof src.vehicleUpgrades === 'object') {
    for (const id of validVehicles) {
      const u = src.vehicleUpgrades[id];
      if (u && typeof u === 'object') {
        vehicleUpgrades[id] = {
          engine: clampInt(u.engine, 1, 5, 1),
          nitro: clampInt(u.nitro, 1, 5, 1),
          handling: clampInt(u.handling, 1, 5, 1),
        };
      }
    }
  }

  const s = src.settings && typeof src.settings === 'object' ? src.settings : fallback.settings;

  return {
    version: SAVE_VERSION,
    coins: nonNegInt(src.coins, fallback.coins),
    bestScore: nonNegInt(src.bestScore, 0),
    bestDistance: nonNegInt(src.bestDistance, 0),
    bestDriftScore: nonNegInt(src.bestDriftScore, 0),
    racesWon: nonNegInt(src.racesWon, 0),
    totalCoinsEarned: nonNegInt(src.totalCoinsEarned, 0),
    totalDistance: nonNegInt(src.totalDistance, 0),
    totalNearMisses: nonNegInt(src.totalNearMisses, 0),
    totalVehiclesEntered: nonNegInt(src.totalVehiclesEntered, 0),
    selectedVehicle,
    unlockedVehicles,
    vehiclePaints,
    vehicleUpgrades,
    selectedSuit: src.selectedSuit && unlockedSuits.includes(src.selectedSuit) ? src.selectedSuit : 'white_billionaire',
    unlockedSuits,
    selectedShades: src.selectedShades && unlockedShades.includes(src.selectedShades) ? src.selectedShades : 'classic_noir',
    unlockedShades,
    selectedChain: src.selectedChain && unlockedChains.includes(src.selectedChain) ? src.selectedChain : 'cuban_gold',
    unlockedChains,
    claimedMissions: Array.isArray(src.claimedMissions)
      ? src.claimedMissions.filter((id): id is string => typeof id === 'string')
      : [],
    dailyRewardDay: clampInt(src.dailyRewardDay, 0, DAILY_REWARDS.length - 1, 0),
    lastDailyClaimDate: typeof src.lastDailyClaimDate === 'string' ? src.lastDailyClaimDate : null,
    settings: {
      graphics: s.graphics === 'low' || s.graphics === 'medium' || s.graphics === 'high' ? s.graphics : 'medium',
      gearbox: s.gearbox === 'manual' ? 'manual' : 'auto',
      steeringSensitivity: clampNum(s.steeringSensitivity, 0.5, 1.5, 1.0),
      musicVolume: clampNum(s.musicVolume, 0, 1, 0.5),
      sfxVolume: clampNum(s.sfxVolume, 0, 1, 0.75),
      voiceVolume: clampNum(s.voiceVolume, 0, 1, 0.7),
      showTouchControls: Boolean(s.showTouchControls),
      muted: Boolean(s.muted),
    },
  };
}

function nonNegInt(v: unknown, fallback: number): number {
  return typeof v === 'number' && Number.isFinite(v) && v >= 0 ? Math.floor(v) : fallback;
}

function clampInt(v: unknown, min: number, max: number, fallback: number): number {
  if (typeof v !== 'number' || !Number.isFinite(v)) return fallback;
  return Math.max(min, Math.min(max, Math.round(v)));
}

function clampNum(v: unknown, min: number, max: number, fallback: number): number {
  if (typeof v !== 'number' || !Number.isFinite(v)) return fallback;
  return Math.max(min, Math.min(max, v));
}

export function getVehicleSpec(id: VehicleId): VehicleSpec {
  return VEHICLES.find((v) => v.id === id) ?? VEHICLES[0];
}

export function getUpgradeCost(currentLevel: number): number {
  if (currentLevel >= 5) return 0;
  return 180 * currentLevel;
}

export function getEffectiveVehicleStats(spec: VehicleSpec, upgrades: VehicleUpgrades) {
  return {
    topSpeedKmh: Math.round(spec.topSpeedKmh + (upgrades.engine - 1) * 14),
    acceleration: Math.min(100, spec.acceleration + (upgrades.engine - 1) * 5),
    handling: Math.min(100, spec.handling + (upgrades.handling - 1) * 5),
    driftControl: Math.min(100, spec.driftControl + (upgrades.handling - 1) * 4),
    nitroCapacity: Math.min(125, spec.nitroCapacity + (upgrades.nitro - 1) * 8),
  };
}

export function clampLaneIndex(lane: number): number {
  return Math.max(0, Math.min(LANE_POSITIONS.length - 1, Math.round(lane)));
}

export function getLaneX(laneIndex: number): number {
  return LANE_POSITIONS[clampLaneIndex(laneIndex)];
}

export interface RunnerPhysicsState {
  lane: number;
  x: number;
  y: number;
  vy: number;
  isGrounded: boolean;
  coyoteTimer: number;
  jumpBufferTimer: number;
  slideTimer: number;
  jetpackActive: boolean;
}

export function stepRunnerPhysics(
  state: RunnerPhysicsState,
  dt: number,
  input: { jumpPressed: boolean; slidePressed: boolean; jumpReleased: boolean },
): RunnerPhysicsState {
  const clampedDt = Math.min(dt, 0.05);
  let { y, vy, isGrounded, coyoteTimer, jumpBufferTimer, slideTimer } = state;

  if (state.jetpackActive) {
    const targetY = 5.4;
    y += (targetY - y) * (1 - Math.exp(-8 * clampedDt));
    vy = 0;
    isGrounded = false;
    slideTimer = 0;
    return {
      ...state,
      y,
      vy,
      isGrounded,
      coyoteTimer: 0,
      jumpBufferTimer: 0,
      slideTimer,
    };
  }

  if (isGrounded) {
    coyoteTimer = 0.1;
  } else {
    coyoteTimer = Math.max(0, coyoteTimer - clampedDt);
  }

  if (input.jumpPressed) {
    jumpBufferTimer = 0.12;
  } else {
    jumpBufferTimer = Math.max(0, jumpBufferTimer - clampedDt);
  }

  if (input.slidePressed) {
    if (!isGrounded) {
      // Fast-fall slam into slide
      vy = Math.min(vy, -24);
    }
    slideTimer = 0.68;
  } else {
    slideTimer = Math.max(0, slideTimer - clampedDt);
  }

  if (jumpBufferTimer > 0 && coyoteTimer > 0) {
    vy = 13.8;
    isGrounded = false;
    coyoteTimer = 0;
    jumpBufferTimer = 0;
    slideTimer = 0;
  }

  if (input.jumpReleased && vy > 4.5) {
    vy *= 0.55;
  }

  vy -= 36 * clampedDt;
  y += vy * clampedDt;

  if (y <= 0) {
    y = 0;
    vy = 0;
    isGrounded = true;
  }

  const targetX = getLaneX(state.lane);
  const x = state.x + (targetX - state.x) * (1 - Math.exp(-16 * clampedDt));

  return {
    ...state,
    x,
    y,
    vy,
    isGrounded,
    coyoteTimer,
    jumpBufferTimer,
    slideTimer,
  };
}

export interface VehiclePhysicsState {
  x: number;
  vx: number;
  speedMs: number; // forward speed in m/s
  yaw: number;
  roll: number;
  pitch: number;
  wheelAngle: number;
  nitro: number; // 0..100
  fuel: number; // 0..100
  gear: number; // 1..6
  rpmRatio: number; // 0..1
  engineTemp: number; // Celsius
  isDrifting: boolean;
  isNitroActive: boolean;
  currentDriftPoints: number;
}

export function getSurfaceGrip(surface: 'asphalt' | 'wet' | 'sand'): {
  lateralGrip: number;
  dragFactor: number;
  driftBonus: number;
} {
  if (surface === 'wet') {
    return { lateralGrip: 0.72, dragFactor: 1.05, driftBonus: 1.35 };
  }
  if (surface === 'sand') {
    return { lateralGrip: 0.78, dragFactor: 1.18, driftBonus: 1.2 };
  }
  return { lateralGrip: 1.0, dragFactor: 1.0, driftBonus: 1.0 };
}

export function stepVehiclePhysics(
  state: VehiclePhysicsState,
  dt: number,
  input: {
    steer: number; // -1..1
    throttle: number; // 0..1
    brake: number; // 0..1
    handbrake: boolean;
    nitroPressed: boolean;
    superNitro: boolean;
  },
  stats: {
    topSpeedKmh: number;
    acceleration: number;
    handling: number;
    driftControl: number;
  },
  surface: 'asphalt' | 'wet' | 'sand',
  sensitivity: number,
  drainFuel: boolean,
): VehiclePhysicsState {
  const clampedDt = Math.min(dt, 0.05);
  const surf = getSurfaceGrip(surface);

  const maxMs = (stats.topSpeedKmh / 3.6) * (input.superNitro ? 1.35 : 1.0);
  const isNitroActive =
    input.superNitro || (input.nitroPressed && state.nitro > 1 && state.speedMs > 12);

  let nitro = state.nitro;
  if (isNitroActive && !input.superNitro) {
    nitro = Math.max(0, nitro - 26 * clampedDt);
  } else {
    nitro = Math.min(100, nitro + (state.isDrifting ? 14 : 4.5) * clampedDt);
  }

  const baseAccel = (14 + stats.acceleration * 0.22) * (isNitroActive ? 1.75 : 1.0);
  const brakeDecel = 28;
  const cruiseMin = 24; // minimum rolling highway velocity during driving mode

  let speedMs = state.speedMs;
  if (input.brake > 0) {
    speedMs -= brakeDecel * input.brake * clampedDt;
  } else {
    const accelPower = input.throttle > 0 ? input.throttle : 0.72; // auto-cruise assist on highway
    speedMs += baseAccel * accelPower * clampedDt;
  }

  // Aerodynamic + surface drag
  speedMs -= speedMs * 0.08 * surf.dragFactor * clampedDt;
  if (input.handbrake) {
    speedMs -= 6.5 * clampedDt;
  }
  speedMs = Math.max(cruiseMin * (input.brake > 0 ? 0.45 : 1), Math.min(maxMs * (isNitroActive ? 1.18 : 1), speedMs));

  const isDrifting =
    Math.abs(input.steer) > 0.25 && (input.handbrake || (surface === 'wet' && speedMs > 46));

  const steerSpeed =
    (9.5 + stats.handling * 0.08) *
    sensitivity *
    surf.lateralGrip *
    (isDrifting ? 1.24 : 1.0);

  const targetVx = input.steer * steerSpeed;
  const lateralDamp = isDrifting ? 4.2 : 10.5 * surf.lateralGrip;
  const vx = state.vx + (targetVx - state.vx) * (1 - Math.exp(-lateralDamp * clampedDt));

  let x = state.x + vx * clampedDt;
  const limit = ROAD_HALF_WIDTH - 1.15;
  let clampedVx = vx;
  if (x < -limit) {
    x = -limit;
    clampedVx = Math.max(0, vx);
  } else if (x > limit) {
    x = limit;
    clampedVx = Math.min(0, vx);
  }

  const targetYaw = -input.steer * (isDrifting ? 0.34 : 0.14);
  const yaw = state.yaw + (targetYaw - state.yaw) * (1 - Math.exp(-9 * clampedDt));

  const targetRoll = input.steer * (isDrifting ? 0.12 : 0.065);
  const roll = state.roll + (targetRoll - state.roll) * (1 - Math.exp(-10 * clampedDt));

  const targetPitch = input.brake > 0 ? 0.04 : isNitroActive ? -0.045 : -0.015;
  const pitch = state.pitch + (targetPitch - state.pitch) * (1 - Math.exp(-8 * clampedDt));

  const wheelAngle = -input.steer * 0.42;

  // Automatic 6-speed gearbox & RPM calculation
  const speedRatio = Math.min(1, speedMs / Math.max(1, maxMs));
  const gear = Math.max(1, Math.min(6, Math.floor(speedRatio * 5.99) + 1));
  const gearMin = (gear - 1) / 6;
  const gearMax = gear / 6;
  const rpmRatio = Math.max(
    0.22,
    Math.min(1, 0.25 + ((speedRatio - gearMin) / Math.max(0.01, gearMax - gearMin)) * 0.75),
  );

  // Engine temperature responds to nitro and high RPM
  const targetTemp = 86 + rpmRatio * 14 + (isNitroActive ? 20 : 0);
  const engineTemp = state.engineTemp + (targetTemp - state.engineTemp) * (1 - Math.exp(-1.5 * clampedDt));

  const fuel = drainFuel ? Math.max(0, state.fuel - (isNitroActive ? 5.2 : 3.2) * clampedDt) : 100;

  let currentDriftPoints = state.currentDriftPoints;
  if (isDrifting) {
    currentDriftPoints += speedMs * 2.4 * surf.driftBonus * clampedDt;
  }

  return {
    x,
    vx: clampedVx,
    speedMs,
    yaw,
    roll,
    pitch,
    wheelAngle,
    nitro,
    fuel,
    gear,
    rpmRatio,
    engineTemp,
    isDrifting,
    isNitroActive,
    currentDriftPoints,
  };
}

export interface Aabb2D {
  x: number;
  z: number;
  halfW: number;
  halfL: number;
  minY: number;
  maxY: number;
}

export function checkBoxCollision(a: Aabb2D, b: Aabb2D): boolean {
  if (Math.abs(a.x - b.x) >= a.halfW + b.halfW) return false;
  if (Math.abs(a.z - b.z) >= a.halfL + b.halfL) return false;
  if (a.maxY <= b.minY || a.minY >= b.maxY) return false;
  return true;
}

export function computeCoinValue(baseValue: number, activePowerUps: ActivePowerUpState[]): number {
  const hasAura = activePowerUps.some((p) => p.id === 'golden_aura' && p.remaining > 0);
  return hasAura ? baseValue * 2 : baseValue;
}

export function tickPowerUps(
  active: ActivePowerUpState[],
  dt: number,
): ActivePowerUpState[] {
  const clamped = Math.min(dt, 0.05);
  return active
    .map((p) => ({ ...p, remaining: Math.max(0, p.remaining - clamped) }))
    .filter((p) => p.remaining > 0);
}

export function activatePowerUp(
  active: ActivePowerUpState[],
  id: PowerUpId,
  duration: number,
): ActivePowerUpState[] {
  const existing = active.find((p) => p.id === id);
  if (existing) {
    return active.map((p) => (p.id === id ? { ...p, remaining: duration, duration } : p));
  }
  return [...active, { id, remaining: duration, duration }];
}

export function getBiomeForDistance(distance: number): BiomeId {
  const idx = Math.floor(Math.max(0, distance) / 350) % BIOME_SEQUENCE.length;
  return BIOME_SEQUENCE[idx];
}

export function computeMissionProgress(save: SaveData, missionId: string): {
  current: number;
  target: number;
  completed: boolean;
  claimed: boolean;
} {
  const m = MISSIONS.find((item) => item.id === missionId);
  if (!m) return { current: 0, target: 1, completed: false, claimed: false };

  let current = 0;
  switch (m.metric) {
    case 'coins':
      current = save.totalCoinsEarned;
      break;
    case 'distance':
      current = save.totalDistance;
      break;
    case 'driftScore':
      current = save.bestDriftScore;
      break;
    case 'nearMisses':
      current = save.totalNearMisses;
      break;
    case 'vehiclesEntered':
      current = save.totalVehiclesEntered;
      break;
    case 'racesWon':
      current = save.racesWon;
      break;
  }

  return {
    current: Math.min(m.target, current),
    target: m.target,
    completed: current >= m.target,
    claimed: save.claimedMissions.includes(m.id),
  };
}

export function evaluateModeCompletion(params: {
  mode: GameModeId;
  distance: number;
  racePosition: number;
  challengeTimer: number;
  nearMisses: number;
  driftScore: number;
  health: number;
}): { finished: boolean; victory: boolean; reason: string } {
  const { mode, distance, racePosition, challengeTimer, nearMisses, driftScore, health } = params;

  if (mode === 'free_roam') {
    return { finished: false, victory: false, reason: '' };
  }

  if (mode === 'street_race') {
    if (distance >= STREET_RACE_DISTANCE) {
      const won = racePosition === 1;
      return {
        finished: true,
        victory: won,
        reason: won
          ? '1st Place! You dominated the Mumbai Street Race!'
          : `Finished #${racePosition} — upgrade your supercar and claim 1st!`,
      };
    }
    return { finished: false, victory: false, reason: '' };
  }

  if (mode === 'traffic_challenge') {
    if (nearMisses >= TRAFFIC_CHALLENGE_TARGET) {
      return {
        finished: true,
        victory: true,
        reason: `${nearMisses} Near-Misses cleared! Master of Indian Traffic!`,
      };
    }
    if (challengeTimer <= 0) {
      return {
        finished: true,
        victory: false,
        reason: `Time up! ${nearMisses}/${TRAFFIC_CHALLENGE_TARGET} near-misses completed.`,
      };
    }
    if (health <= 0) {
      return {
        finished: true,
        victory: false,
        reason: 'Heavy traffic collision ended the challenge.',
      };
    }
    return { finished: false, victory: false, reason: '' };
  }

  if (mode === 'drift_challenge') {
    if (challengeTimer <= 0) {
      const won = driftScore >= DRIFT_CHALLENGE_TARGET;
      return {
        finished: true,
        victory: won,
        reason: won
          ? `Drift Legend! ${Math.round(driftScore)} points banked!`
          : `Time up! Scored ${Math.round(driftScore)}/${DRIFT_CHALLENGE_TARGET} drift pts.`,
      };
    }
    return { finished: false, victory: false, reason: '' };
  }

  // endless_rush
  if (health <= 0) {
    return {
      finished: true,
      victory: false,
      reason: 'Traffic collision stopped the Billionaire Rush!',
    };
  }
  return { finished: false, victory: false, reason: '' };
}

export function canClaimDailyReward(save: SaveData, todayIsoDate: string): boolean {
  return save.lastDailyClaimDate !== todayIsoDate;
}

export function applyDailyRewardClaim(save: SaveData, todayIsoDate: string): {
  nextSave: SaveData;
  rewardCoins: number;
} {
  if (!canClaimDailyReward(save, todayIsoDate)) {
    return { nextSave: save, rewardCoins: 0 };
  }
  const dayIdx = save.dailyRewardDay % DAILY_REWARDS.length;
  const rewardCoins = DAILY_REWARDS[dayIdx];
  return {
    rewardCoins,
    nextSave: {
      ...save,
      coins: save.coins + rewardCoins,
      totalCoinsEarned: save.totalCoinsEarned + rewardCoins,
      dailyRewardDay: (dayIdx + 1) % DAILY_REWARDS.length,
      lastDailyClaimDate: todayIsoDate,
    },
  };
}
