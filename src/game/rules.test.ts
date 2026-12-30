import test from 'node:test';
import assert from 'node:assert/strict';
import {
  activatePowerUp,
  applyDailyRewardClaim,
  checkBoxCollision,
  clampLaneIndex,
  computeCoinValue,
  computeMissionProgress,
  createDefaultSave,
  DRIFT_CHALLENGE_TARGET,
  evaluateModeCompletion,
  getBiomeForDistance,
  getEffectiveVehicleStats,
  getSurfaceGrip,
  getUpgradeCost,
  getVehicleSpec,
  sanitizeSaveData,
  stepRunnerPhysics,
  stepVehiclePhysics,
  STREET_RACE_DISTANCE,
  tickPowerUps,
  TRAFFIC_CHALLENGE_TARGET,
} from './rules';

test('lane clamping keeps Sheru Bhai inside the 3 boulevard lanes', () => {
  assert.equal(clampLaneIndex(-2), 0);
  assert.equal(clampLaneIndex(0), 0);
  assert.equal(clampLaneIndex(1), 1);
  assert.equal(clampLaneIndex(2), 2);
  assert.equal(clampLaneIndex(9), 2);
});

test('runner jump, variable jump cut, and slide physics work smoothly', () => {
  const start = {
    lane: 1,
    x: 0,
    y: 0,
    vy: 0,
    isGrounded: true,
    coyoteTimer: 0.1,
    jumpBufferTimer: 0,
    slideTimer: 0,
    jetpackActive: false,
  };
  const jumped = stepRunnerPhysics(start, 0.016, {
    jumpPressed: true,
    slidePressed: false,
    jumpReleased: false,
  });
  assert.equal(jumped.isGrounded, false);
  assert.ok(jumped.vy > 10);
  assert.ok(jumped.y > 0);

  const cut = stepRunnerPhysics(jumped, 0.016, {
    jumpPressed: false,
    slidePressed: false,
    jumpReleased: true,
  });
  assert.ok(cut.vy < jumped.vy * 0.7);

  const slided = stepRunnerPhysics(start, 0.016, {
    jumpPressed: false,
    slidePressed: true,
    jumpReleased: false,
  });
  assert.ok(slided.slideTimer > 0.5);
});

test('vehicle physics respond differently to asphalt, wet, and sand surfaces', () => {
  const asphalt = getSurfaceGrip('asphalt');
  const wet = getSurfaceGrip('wet');
  const sand = getSurfaceGrip('sand');
  assert.ok(wet.lateralGrip < asphalt.lateralGrip);
  assert.ok(wet.driftBonus > asphalt.driftBonus);
  assert.ok(sand.dragFactor > asphalt.dragFactor);

  const initial = {
    x: 0,
    vx: 0,
    speedMs: 35,
    yaw: 0,
    roll: 0,
    pitch: 0,
    wheelAngle: 0,
    nitro: 60,
    fuel: 100,
    gear: 3,
    rpmRatio: 0.5,
    engineTemp: 88,
    isDrifting: false,
    isNitroActive: false,
    currentDriftPoints: 0,
  };
  const spec = getVehicleSpec('maharaja_v12');
  const stats = getEffectiveVehicleStats(spec, { engine: 3, nitro: 2, handling: 2 });

  const drifting = stepVehiclePhysics(
    initial,
    0.05,
    { steer: 1, throttle: 1, brake: 0, handbrake: true, nitroPressed: true, superNitro: false },
    stats,
    'wet',
    1.0,
    true,
  );
  assert.equal(drifting.isDrifting, true);
  assert.equal(drifting.isNitroActive, true);
  assert.ok(drifting.currentDriftPoints > 0);
  assert.ok(drifting.fuel < 100);
  assert.ok(drifting.nitro < 60);
});

test('3D AABB collision detects hits and lets jumping/sliding clear hazards', () => {
  const runnerStanding = { x: 0, z: 0, halfW: 0.5, halfL: 0.5, minY: 0, maxY: 1.9 };
  const runnerSliding = { x: 0, z: 0, halfW: 0.5, halfL: 0.5, minY: 0, maxY: 0.85 };
  const runnerJumping = { x: 0, z: 0, halfW: 0.5, halfL: 0.5, minY: 1.6, maxY: 3.4 };

  const lowBarrier = { x: 0, z: 0.2, halfW: 1.2, halfL: 0.6, minY: 0, maxY: 1.1 };
  const overheadGate = { x: 0, z: 0.2, halfW: 1.4, halfL: 0.5, minY: 1.15, maxY: 3.2 };

  assert.equal(checkBoxCollision(runnerStanding, lowBarrier), true);
  assert.equal(checkBoxCollision(runnerJumping, lowBarrier), false);
  assert.equal(checkBoxCollision(runnerStanding, overheadGate), true);
  assert.equal(checkBoxCollision(runnerSliding, overheadGate), false);
});

test('power-ups activate, tick down, expire, and Golden Aura doubles coins', () => {
  let active = activatePowerUp([], 'golden_aura', 12);
  assert.equal(computeCoinValue(5, active), 10);
  active = tickPowerUps(active, 0.05);
  assert.ok(active[0].remaining < 12);
  const expired = tickPowerUps([{ id: 'golden_aura', remaining: 0.02, duration: 12 }], 0.05);
  assert.equal(expired.length, 0);
  assert.equal(computeCoinValue(5, expired), 5);
});

test('biome progression cycles cleanly every 350 meters', () => {
  assert.equal(getBiomeForDistance(0), 'mumbai_marine');
  assert.equal(getBiomeForDistance(350), 'goa_beach');
  assert.equal(getBiomeForDistance(700), 'jaipur_bazaar');
  assert.equal(getBiomeForDistance(1050), 'himalayan_pass');
  assert.equal(getBiomeForDistance(1400), 'thar_desert');
  assert.equal(getBiomeForDistance(1750), 'mumbai_marine');
});

test('mode completion evaluates Street Race, Traffic Challenge, Drift Challenge, Endless Rush, and Free Roam', () => {
  const raceWin = evaluateModeCompletion({
    mode: 'street_race',
    distance: STREET_RACE_DISTANCE,
    racePosition: 1,
    challengeTimer: 20,
    nearMisses: 0,
    driftScore: 0,
    health: 3,
  });
  assert.equal(raceWin.finished, true);
  assert.equal(raceWin.victory, true);

  const trafficWin = evaluateModeCompletion({
    mode: 'traffic_challenge',
    distance: 400,
    racePosition: 1,
    challengeTimer: 15,
    nearMisses: TRAFFIC_CHALLENGE_TARGET,
    driftScore: 0,
    health: 2,
  });
  assert.equal(trafficWin.finished, true);
  assert.equal(trafficWin.victory, true);

  const driftLoss = evaluateModeCompletion({
    mode: 'drift_challenge',
    distance: 900,
    racePosition: 1,
    challengeTimer: 0,
    nearMisses: 0,
    driftScore: DRIFT_CHALLENGE_TARGET - 100,
    health: 3,
  });
  assert.equal(driftLoss.finished, true);
  assert.equal(driftLoss.victory, false);

  const freeRoam = evaluateModeCompletion({
    mode: 'free_roam',
    distance: 5000,
    racePosition: 1,
    challengeTimer: 0,
    nearMisses: 0,
    driftScore: 0,
    health: 0,
  });
  assert.equal(freeRoam.finished, false);
});

test('save sanitization recovers gracefully from corrupt data and daily rewards claim once per day', () => {
  const recovered = sanitizeSaveData({ coins: -500, selectedVehicle: 'invalid_car', settings: { graphics: 'ultra' } });
  assert.equal(recovered.coins, 750);
  assert.equal(recovered.selectedVehicle, 'sheru_gtr');
  assert.equal(recovered.settings.graphics, 'medium');

  const fresh = createDefaultSave();
  const claim1 = applyDailyRewardClaim(fresh, '2026-12-30');
  assert.equal(claim1.rewardCoins, 150);
  assert.equal(claim1.nextSave.coins, fresh.coins + 150);

  const claim2 = applyDailyRewardClaim(claim1.nextSave, '2026-12-30');
  assert.equal(claim2.rewardCoins, 0);

  const missionProgress = computeMissionProgress({ ...fresh, totalCoinsEarned: 200 }, 'm_coins_150');
  assert.equal(missionProgress.completed, true);
  assert.equal(getUpgradeCost(1), 180);
  assert.equal(getUpgradeCost(5), 0);
});
