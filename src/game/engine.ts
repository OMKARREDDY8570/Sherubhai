import * as THREE from 'three';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';
import {
  BIOMES,
  BiomeId,
  CameraMode,
  GameModeId,
  GameScreenState,
  HudSnapshot,
  LANE_POSITIONS,
  PlayPhase,
  POWER_UP_META,
  PowerUpId,
  ROAD_HALF_WIDTH,
  RunOutcome,
  SaveData,
  SHERU_DIALOGUES,
  VehicleId,
  WeatherId,
} from './types';
import {
  activatePowerUp,
  checkBoxCollision,
  clampLaneIndex,
  computeCoinValue,
  evaluateModeCompletion,
  getBiomeForDistance,
  getEffectiveVehicleStats,
  getLaneX,
  getVehicleSpec,
  RunnerPhysicsState,
  stepRunnerPhysics,
  stepVehiclePhysics,
  STREET_RACE_DISTANCE,
  tickPowerUps,
  TIMED_CHALLENGE_DURATION,
  VehiclePhysicsState,
} from './rules';
import { createProceduralTextures, ProceduralTexturePack } from './textures';
import { createSheruBhaiCharacter, SheruAnimState, SheruCharacterRig } from './models/sheruBhai';
import {
  createPlayerVehicle,
  createTrafficOrObstacleMesh,
  PlayerVehicleRig,
  TrafficKind,
} from './models/vehicles';
import { createWorldEnvironment, WorldController } from './models/world';
import { createPooledParticleSystem, ParticleSystem } from './particles';
import { ProceduralAudioEngine } from './audio';

interface ActiveObstacle {
  id: number;
  kind: TrafficKind;
  group: THREE.Group;
  x: number;
  z: number;
  speedMs: number;
  halfW: number;
  halfL: number;
  minY: number;
  maxY: number;
  nearMissAwarded: boolean;
  knockedOut: boolean;
  knockVx: number;
  knockVy: number;
  knockSpin: number;
}

interface ActivePickup {
  id: number;
  kind: 'coin' | 'vehicle_key' | 'fuel' | PowerUpId;
  mesh: THREE.Object3D;
  x: number;
  y: number;
  z: number;
  collected: boolean;
}

interface RivalRacer {
  name: string;
  policy: 'blocker' | 'apex' | 'sprinter';
  group: THREE.Group;
  x: number;
  targetX: number;
  distance: number;
  speedMs: number;
  baseSpeedMs: number;
  nitroTimer: number;
}

export interface EngineCallbacks {
  onHudUpdate: (snapshot: HudSnapshot) => void;
  onRunFinished: (outcome: RunOutcome) => void;
}

const _camPosTarget = new THREE.Vector3();
const _camLookTarget = new THREE.Vector3();
const _camLookCurrent = new THREE.Vector3(0.6, 1.3, -1);

function detectSoftwareWebGL(): boolean {
  try {
    const canvas = document.createElement('canvas');
    const gl = canvas.getContext('webgl2') || canvas.getContext('webgl');
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param) || '');
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
  } catch {
    return true;
  }
}

export class SheruGameEngine {
  private container: HTMLElement;
  private callbacks: EngineCallbacks;
  private save: SaveData;

  private isSoftwareGl: boolean;
  private renderer: THREE.WebGLRenderer;
  private scene: THREE.Scene;
  private camera: THREE.PerspectiveCamera;
  private sunLight: THREE.DirectionalLight;
  private hemiLight: THREE.HemisphereLight;
  private textures: ProceduralTexturePack;
  private world: WorldController;
  private particles: ParticleSystem;
  private sheru: SheruCharacterRig;
  private playerVehicle: PlayerVehicleRig;
  private currentVehicleId: VehicleId;
  private audio: ProceduralAudioEngine;

  // Dynamic entities
  private obstacles: ActiveObstacle[] = [];
  private pickups: ActivePickup[] = [];
  private rivals: RivalRacer[] = [];
  private bodyguards: THREE.Group[] = [];
  private entityIdCounter = 1;

  // Shared pickup geometries & materials
  private coinGeo: THREE.CylinderGeometry;
  private coinMat: THREE.MeshStandardMaterial;
  private keyGeo: THREE.OctahedronGeometry;
  private keyMat: THREE.MeshStandardMaterial;
  private powerUpGeo: THREE.IcosahedronGeometry;

  // Game State
  private screen: GameScreenState = 'title';
  private showcaseFocus: 'title' | 'garage' = 'title';
  private mode: GameModeId = 'endless_rush';
  private phase: PlayPhase = 'running';
  private biome: BiomeId = 'mumbai_marine';
  private weather: WeatherId = 'sunset';
  private lockedBiome: BiomeId | null = null;
  private cameraMode: CameraMode = 'chase';

  private runner: RunnerPhysicsState = {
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

  private vehicle: VehiclePhysicsState = {
    x: 0,
    vx: 0,
    speedMs: 36,
    yaw: 0,
    roll: 0,
    pitch: 0,
    wheelAngle: 0,
    nitro: 65,
    fuel: 100,
    gear: 3,
    rpmRatio: 0.45,
    engineTemp: 86,
    isDrifting: false,
    isNitroActive: false,
    currentDriftPoints: 0,
  };

  private score = 0;
  private coinsRun = 0;
  private distance = 0;
  private runnerSpeedMs = 19.5;
  private health = 3;
  private maxHealth = 3;
  private comboCount = 0;
  private comboTimer = 0;
  private driftScore = 0;
  private nearMisses = 0;
  private vehicleCharge = 50; // Starts half-charged so players experience hybrid driving quickly
  private challengeTimer = TIMED_CHALLENGE_DURATION;
  private vehiclesEnteredThisRun = 0;
  private activePowerUps: Array<{ id: PowerUpId; remaining: number; duration: number }> = [];

  private invulnTimer = 0;
  private hitstopTimer = 0;
  private hitFlashTimer = 0;
  private cameraTrauma = 0;
  private wheelSpinAngle = 0;
  private spawnZCursor = 0;
  private coinWaveCursor = 0;
  private dialogueLine: string | null = null;
  private dialogueTimer = 0;
  private endBeatTimer = 0;
  private pendingFinish: { victory: boolean; reason: string } | null = null;

  // Input state
  private keys = new Set<string>();
  private touchControls = {
    left: false,
    right: false,
    brake: false,
    handbrake: false,
    nitro: false,
  };
  private touchStartX = 0;
  private touchStartY = 0;
  private jumpEdge = false;
  private slideEdge = false;
  private jumpReleasedEdge = false;
  private manualGearOffset = 0;

  // Loop timing
  private frameId = 0;
  private disposed = false;
  private lastTimestamp = 0;
  private elapsedTime = 0;
  private lastHudEmit = 0;
  private resizeObserver: ResizeObserver | null = null;

  constructor(container: HTMLElement, initialSave: SaveData, callbacks: EngineCallbacks) {
    this.container = container;
    this.save = initialSave;
    this.callbacks = callbacks;
    this.currentVehicleId = initialSave.selectedVehicle;

    this.isSoftwareGl = detectSoftwareWebGL();

    this.renderer = new THREE.WebGLRenderer({
      antialias: !this.isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 1.12;
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.applyGraphicsSettings(initialSave.settings.graphics);

    const rect = container.getBoundingClientRect();
    const w = Math.max(320, rect.width || window.innerWidth);
    const h = Math.max(240, rect.height || window.innerHeight);
    this.renderer.setSize(w, h);
    container.appendChild(this.renderer.domElement);
    this.renderer.domElement.style.display = 'block';
    this.renderer.domElement.style.width = '100%';
    this.renderer.domElement.style.height = '100%';

    this.scene = new THREE.Scene();
    this.camera = new THREE.PerspectiveCamera(56, w / h, 0.15, 360);
    this.camera.position.set(-1.9, 2.35, 7.6);
    this.camera.lookAt(_camLookCurrent);

    // Studio Environment Map (RoomEnvironment + PMREMGenerator) for PBR metals & clearcoat paint
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
    pmrem.dispose();

    // Balanced 3-Point Warm/Cool Outdoor Lighting Rig
    this.hemiLight = new THREE.HemisphereLight(0x7d8ec4, 0x6b4a36, 0.92);
    this.scene.add(this.hemiLight);

    this.sunLight = new THREE.DirectionalLight(0xffb463, 2.15);
    this.sunLight.position.set(-22, 34, 18);
    this.sunLight.castShadow = !this.isSoftwareGl && initialSave.settings.graphics !== 'low';
    this.sunLight.shadow.mapSize.set(1024, 1024);
    this.sunLight.shadow.camera.near = 2;
    this.sunLight.shadow.camera.far = 95;
    const d = 22;
    this.sunLight.shadow.camera.left = -d;
    this.sunLight.shadow.camera.right = d;
    this.sunLight.shadow.camera.top = d;
    this.sunLight.shadow.camera.bottom = -d;
    this.sunLight.shadow.bias = -0.0005;
    this.sunLight.shadow.normalBias = 0.02;
    this.scene.add(this.sunLight);

    const rimLight = new THREE.DirectionalLight(0x6fa8ff, 0.55);
    rimLight.position.set(18, 12, -24);
    this.scene.add(rimLight);

    // Procedural Textures, World, Particles, Sheru Bhai, and Flagship Vehicle
    this.textures = createProceduralTextures(this.renderer.capabilities.getMaxAnisotropy());
    this.world = createWorldEnvironment(this.textures);
    this.scene.add(this.world.root);

    this.particles = createPooledParticleSystem();
    this.scene.add(this.particles.mesh);

    this.sheru = createSheruBhaiCharacter(this.textures.furBump, this.textures.contactShadow);
    this.sheru.applyCustomization(
      initialSave.selectedSuit,
      initialSave.selectedShades,
      initialSave.selectedChain,
    );
    this.scene.add(this.sheru.root);

    this.playerVehicle = createPlayerVehicle(
      initialSave.selectedVehicle,
      initialSave.vehiclePaints[initialSave.selectedVehicle] ?? getVehicleSpec(initialSave.selectedVehicle).defaultPaint,
      this.textures.contactShadow,
      this.isSoftwareGl,
    );
    this.scene.add(this.playerVehicle.root);

    // Shared geometries/materials for coins & pickups
    this.coinGeo = new THREE.CylinderGeometry(0.42, 0.42, 0.12, 14);
    this.coinGeo.rotateX(Math.PI / 2);
    this.coinMat = new THREE.MeshStandardMaterial({
      color: 0xffca3a,
      emissive: 0x9c6500,
      emissiveIntensity: 0.35,
      metalness: 0.92,
      roughness: 0.16,
    });
    this.keyGeo = new THREE.OctahedronGeometry(0.68, 0);
    this.keyMat = new THREE.MeshStandardMaterial({
      color: 0xffdf6b,
      emissive: 0xe69500,
      emissiveIntensity: 0.7,
      metalness: 0.95,
      roughness: 0.12,
    });
    this.powerUpGeo = new THREE.IcosahedronGeometry(0.56, 0);

    // Bodyguard SUV Escorts (2 armored black SUVs shown during Bodyguard Squad power-up)
    for (let i = 0; i < 2; i++) {
      const bg = createTrafficOrObstacleMesh('bodyguard', this.textures.contactShadow).group;
      bg.visible = false;
      this.scene.add(bg);
      this.bodyguards.push(bg);
    }

    this.audio = new ProceduralAudioEngine(initialSave.settings);

    this.world.applyBiomeAndWeather(this.biome, this.weather, this.scene, this.sunLight, this.hemiLight);
    this.stageTitleShowcase();

    if (!this.isSoftwareGl) {
      this.renderer.compile(this.scene, this.camera);
    }

    this.bindEvents();
    this.lastTimestamp = performance.now();
    this.emitHud(true);
    this.scheduleNextFrame();
  }

  private applyGraphicsSettings(quality: SaveData['settings']['graphics']) {
    if (this.isSoftwareGl) {
      this.renderer.setPixelRatio(1);
      this.renderer.shadowMap.enabled = false;
      return;
    }
    const maxPr = quality === 'high' ? 2 : quality === 'medium' ? 1.5 : 1;
    this.renderer.setPixelRatio(Math.min(window.devicePixelRatio || 1, maxPr));
    this.renderer.shadowMap.enabled = quality !== 'low';
    if (this.sunLight) {
      this.sunLight.castShadow = quality !== 'low';
    }
  }

  public updateSave(nextSave: SaveData) {
    const prevVehicle = this.currentVehicleId;
    this.save = nextSave;
    this.applyGraphicsSettings(nextSave.settings.graphics);
    this.audio.applySettings(nextSave.settings);

    this.sheru.applyCustomization(
      nextSave.selectedSuit,
      nextSave.selectedShades,
      nextSave.selectedChain,
    );

    const paint =
      nextSave.vehiclePaints[nextSave.selectedVehicle] ??
      getVehicleSpec(nextSave.selectedVehicle).defaultPaint;

    if (prevVehicle !== nextSave.selectedVehicle) {
      this.scene.remove(this.playerVehicle.root);
      this.currentVehicleId = nextSave.selectedVehicle;
      this.playerVehicle = createPlayerVehicle(
        nextSave.selectedVehicle,
        paint,
        this.textures.contactShadow,
        this.isSoftwareGl,
      );
      this.scene.add(this.playerVehicle.root);
      if (this.screen === 'title') {
        this.stageTitleShowcase();
      }
    } else {
      this.playerVehicle.setPaint(paint);
    }
  }

  public setShowcaseFocus(focus: 'title' | 'garage') {
    this.showcaseFocus = focus;
  }

  public setBiomeAndWeather(biome: BiomeId, weather: WeatherId, lockBiome = false) {
    this.biome = biome;
    this.weather = weather;
    this.lockedBiome = lockBiome ? biome : null;
    this.world.applyBiomeAndWeather(this.biome, this.weather, this.scene, this.sunLight, this.hemiLight);
    this.emitHud(true);
  }

  public cycleCameraMode() {
    const order: CameraMode[] = ['chase', 'hood', 'cockpit', 'cinematic'];
    const idx = order.indexOf(this.cameraMode);
    this.cameraMode = order[(idx + 1) % order.length];
    this.emitHud(true);
  }

  public setTouchControl(
    control: 'left' | 'right' | 'brake' | 'handbrake' | 'nitro',
    active: boolean,
  ) {
    this.touchControls[control] = active;
  }

  public triggerRunnerAction(action: 'left' | 'right' | 'jump' | 'slide') {
    if (this.screen !== 'playing' || this.phase !== 'running') return;
    if (action === 'left') {
      this.runner.lane = clampLaneIndex(this.runner.lane - 1);
    } else if (action === 'right') {
      this.runner.lane = clampLaneIndex(this.runner.lane + 1);
    } else if (action === 'jump') {
      this.jumpEdge = true;
      this.audio.playJump();
    } else if (action === 'slide') {
      this.slideEdge = true;
      this.audio.playSlide();
    }
  }

  public toggleVehicleHybrid() {
    if (this.screen !== 'playing') return;
    if (this.phase === 'running') {
      if (this.mode === 'free_roam' || this.vehicleCharge >= 100) {
        this.enterDrivingPhase();
      }
    } else if (this.mode === 'endless_rush' || this.mode === 'free_roam') {
      this.exitDrivingPhase();
    }
  }

  public startRun(mode: GameModeId, biome?: BiomeId, weather?: WeatherId) {
    this.audio.unlock();
    this.clearDynamicEntities();
    this.particles.clear();

    this.mode = mode;
    if (biome) {
      this.biome = biome;
      this.lockedBiome = mode === 'endless_rush' ? null : biome;
    } else {
      this.biome = 'mumbai_marine';
      this.lockedBiome = null;
    }
    if (weather) {
      this.weather = weather;
    }
    this.world.applyBiomeAndWeather(this.biome, this.weather, this.scene, this.sunLight, this.hemiLight);

    this.screen = 'playing';
    this.phase = mode === 'endless_rush' ? 'running' : 'driving';
    this.score = 0;
    this.coinsRun = 0;
    this.distance = 0;
    this.runnerSpeedMs = 20;
    this.health = this.maxHealth;
    this.comboCount = 0;
    this.comboTimer = 0;
    this.driftScore = 0;
    this.nearMisses = 0;
    this.vehicleCharge = 55;
    this.challengeTimer = TIMED_CHALLENGE_DURATION;
    this.vehiclesEnteredThisRun = this.phase === 'driving' ? 1 : 0;
    this.activePowerUps = [];
    this.invulnTimer = 1.2;
    this.hitstopTimer = 0;
    this.hitFlashTimer = 0;
    this.cameraTrauma = 0;
    this.endBeatTimer = 0;
    this.pendingFinish = null;
    this.spawnZCursor = 0;
    this.coinWaveCursor = 0;
    this.keys.clear();

    this.runner = {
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

    this.vehicle = {
      x: 0,
      vx: 0,
      speedMs: 36,
      yaw: 0,
      roll: 0,
      pitch: 0,
      wheelAngle: 0,
      nitro: 70,
      fuel: 100,
      gear: 3,
      rpmRatio: 0.48,
      engineTemp: 86,
      isDrifting: false,
      isNitroActive: false,
      currentDriftPoints: 0,
    };

    this.syncActorVisibilityForPhase();

    // Seed initial safe coin line directly ahead + first distant hazards (survivable opening!)
    this.spawnCoinLine(1, -18, 6, 0.8);
    this.spawnObstacleRow(-64);
    this.spawnObstacleRow(-98);
    this.spawnObstacleRow(-132);

    if (mode === 'street_race') {
      this.spawnStreetRaceRivals();
    }

    this.showDialogue(SHERU_DIALOGUES.start);
    this.audio.setPlayState(true, this.phase === 'driving');
    this.audio.playLionCue('roar');
    this.emitHud(true);
  }

  public pauseGame() {
    if (this.screen !== 'playing') return;
    this.screen = 'paused';
    this.keys.clear();
    this.audio.setPlayState(false, false);
    this.emitHud(true);
  }

  public resumeGame() {
    if (this.screen !== 'paused') return;
    this.screen = 'playing';
    this.keys.clear();
    this.lastTimestamp = performance.now();
    this.audio.setPlayState(true, this.phase === 'driving');
    this.emitHud(true);
  }

  public returnToTitle() {
    this.screen = 'title';
    this.showcaseFocus = 'title';
    this.keys.clear();
    this.clearDynamicEntities();
    this.particles.clear();
    this.world.setFinishArchDistance(null);
    this.audio.setPlayState(false, false);
    this.stageTitleShowcase();
    this.emitHud(true);
  }

  private stageTitleShowcase() {
    // Stage Sheru Bhai proudly beside his flagship luxury car on Marine Drive
    this.sheru.root.visible = true;
    this.sheru.root.position.set(0.85, 0, 1.35);
    this.sheru.root.rotation.set(0, -0.28, 0);
    this.sheru.jetpackGroup.visible = false;
    this.sheru.shieldMesh.visible = false;
    this.sheru.auraRing.visible = false;
    this.sheru.contactShadow.visible = true;

    this.playerVehicle.root.visible = true;
    this.playerVehicle.root.position.set(2.95, 0, -1.45);
    this.playerVehicle.root.rotation.set(0, -0.46, 0);
    this.playerVehicle.updateVehicleVisuals(0, 0.22, 0, 0, false, false, this.elapsedTime);

    for (const bg of this.bodyguards) {
      bg.visible = false;
    }
  }

  private syncActorVisibilityForPhase() {
    if (this.phase === 'running') {
      this.sheru.root.visible = true;
      this.sheru.root.rotation.set(0, Math.PI, 0); // Face down the -Z boulevard
      this.sheru.contactShadow.visible = true;
      this.playerVehicle.root.visible = false;
    } else {
      this.playerVehicle.root.visible = true;
      this.playerVehicle.root.rotation.set(0, 0, 0);
      // Show Sheru Bhai visibly seated when riding convertible roadster or superbike!
      const showRider = this.playerVehicle.openTop || this.playerVehicle.isBike;
      this.sheru.root.visible = showRider;
      this.sheru.contactShadow.visible = false;
    }
  }

  private enterDrivingPhase() {
    this.phase = 'driving';
    this.vehicleCharge = 0;
    this.vehiclesEnteredThisRun++;
    this.vehicle.x = this.runner.x;
    this.vehicle.vx = 0;
    this.vehicle.speedMs = Math.max(38, this.runnerSpeedMs * 1.65);
    this.vehicle.fuel = 100;
    this.vehicle.nitro = Math.max(60, this.vehicle.nitro);
    this.invulnTimer = Math.max(this.invulnTimer, 1.3);
    this.cameraTrauma = Math.min(1, this.cameraTrauma + 0.35);

    this.syncActorVisibilityForPhase();
    this.particles.emitBurst(this.vehicle.x, 1.0, 0, 18, 0xffd252, 8, 0.28, 8, 0.6);
    this.audio.setPlayState(true, true);
    this.audio.playEnterVehicle();
    this.showDialogue(SHERU_DIALOGUES.enterCar);
    this.emitHud(true);
  }

  private exitDrivingPhase() {
    this.phase = 'running';
    const nearestLane = this.findNearestLane(this.vehicle.x);
    this.runner.lane = nearestLane;
    this.runner.x = this.vehicle.x;
    this.runner.y = 1.6;
    this.runner.vy = 6.5;
    this.runner.isGrounded = false;
    this.invulnTimer = Math.max(this.invulnTimer, 1.5);
    this.cameraTrauma = Math.min(1, this.cameraTrauma + 0.25);

    this.syncActorVisibilityForPhase();
    this.particles.emitBurst(this.runner.x, 1.2, 0, 14, 0xf5f2ea, 6, 0.25, 10, 0.55);
    this.audio.setPlayState(true, false);
    this.audio.playJump();
    this.showDialogue(SHERU_DIALOGUES.exitCar);
    this.emitHud(true);
  }

  private findNearestLane(x: number): number {
    let best = 1;
    let bestDist = Infinity;
    LANE_POSITIONS.forEach((lx, idx) => {
      const d = Math.abs(x - lx);
      if (d < bestDist) {
        bestDist = d;
        best = idx;
      }
    });
    return best;
  }

  private spawnStreetRaceRivals() {
    const rivalDefs: Array<{ name: string; policy: RivalRacer['policy']; color: number; lane: number; speed: number }> = [
      { name: 'Vikram Blocker', policy: 'blocker', color: 0xd92626, lane: 0, speed: 54 },
      { name: 'Rohan Apex', policy: 'apex', color: 0x138a5a, lane: 2, speed: 57 },
      { name: 'Kabir Nitro', policy: 'sprinter', color: 0x2563eb, lane: 1, speed: 59 },
    ];
    rivalDefs.forEach((rd, idx) => {
      const bp = createTrafficOrObstacleMesh('rival', this.textures.contactShadow, rd.color);
      const x = getLaneX(rd.lane);
      const dist = 16 + idx * 14;
      bp.group.position.set(x, 0, -dist);
      this.scene.add(bp.group);
      this.rivals.push({
        name: rd.name,
        policy: rd.policy,
        group: bp.group,
        x,
        targetX: x,
        distance: dist,
        speedMs: rd.speed,
        baseSpeedMs: rd.speed,
        nitroTimer: 2 + idx * 2,
      });
    });
  }

  private spawnCoinLine(laneIdx: number, startZ: number, count: number, y = 0.85) {
    const x = getLaneX(laneIdx);
    for (let i = 0; i < count; i++) {
      const mesh = new THREE.Mesh(this.coinGeo, this.coinMat);
      mesh.position.set(x, y, startZ - i * 3.4);
      this.scene.add(mesh);
      this.pickups.push({
        id: this.entityIdCounter++,
        kind: 'coin',
        mesh,
        x,
        y,
        z: startZ - i * 3.4,
        collected: false,
      });
    }
  }

  private spawnSpecialPickup(laneIdx: number, z: number) {
    const x = getLaneX(laneIdx);
    let kind: ActivePickup['kind'];
    let mesh: THREE.Object3D;

    const roll = Math.random();
    if (this.phase === 'running' && this.mode === 'endless_rush' && roll < 0.28) {
      kind = 'vehicle_key';
      const g = new THREE.Group();
      const gem = new THREE.Mesh(this.keyGeo, this.keyMat);
      const ring = new THREE.Mesh(
        new THREE.TorusGeometry(0.9, 0.08, 8, 18),
        this.keyMat,
      );
      g.add(gem, ring);
      mesh = g;
    } else if (this.phase === 'driving' && this.mode === 'endless_rush' && roll < 0.34) {
      kind = 'fuel';
      const mat = new THREE.MeshStandardMaterial({
        color: 0x22c55e,
        emissive: 0x16a34a,
        emissiveIntensity: 0.7,
        metalness: 0.5,
        roughness: 0.25,
      });
      mesh = new THREE.Mesh(new THREE.BoxGeometry(0.7, 0.95, 0.45), mat);
    } else {
      const pool: PowerUpId[] =
        this.phase === 'running'
          ? ['magnet', 'shield', 'super_nitro', 'bodyguard', 'jetpack', 'golden_aura', 'royal_escape']
          : ['magnet', 'shield', 'super_nitro', 'bodyguard', 'golden_aura', 'royal_escape'];
      kind = pool[Math.floor(Math.random() * pool.length)];
      const meta = POWER_UP_META[kind];
      const mat = new THREE.MeshStandardMaterial({
        color: new THREE.Color(meta.color),
        emissive: new THREE.Color(meta.color),
        emissiveIntensity: 0.65,
        metalness: 0.75,
        roughness: 0.2,
      });
      mesh = new THREE.Mesh(this.powerUpGeo, mat);
    }

    mesh.position.set(x, 1.15, z);
    this.scene.add(mesh);
    this.pickups.push({
      id: this.entityIdCounter++,
      kind,
      mesh,
      x,
      y: 1.15,
      z,
      collected: false,
    });
  }

  private spawnObstacleRow(z: number) {
    // Always leave at least 1 lane completely open for fair navigation
    const openLane = Math.floor(Math.random() * 3);
    const difficulty = Math.min(1, this.distance / 1800);
    const denseTraffic = this.mode === 'traffic_challenge' ? 0.86 : 0.48 + difficulty * 0.34;

    const trafficColors = [0x1c202a, 0xc92a2a, 0x25589e, 0xe8e4db, 0x1e6b54];

    for (let lane = 0; lane < 3; lane++) {
      if (lane === openLane) {
        if (Math.random() < 0.55) {
          this.spawnCoinLine(lane, z + 4, 4, 0.85);
        } else if (Math.random() < 0.38) {
          this.spawnSpecialPickup(lane, z);
        }
        continue;
      }

      if (Math.random() > denseTraffic) continue;

      let kind: TrafficKind;
      const r = Math.random();
      if (this.phase === 'running') {
        if (r < 0.2) kind = 'barrier';
        else if (r < 0.36) kind = 'overhead_gate';
        else if (r < 0.54) kind = 'rickshaw';
        else if (r < 0.72) kind = 'taxi';
        else if (r < 0.86) kind = 'bus';
        else kind = 'truck';
      } else {
        // Driving mode features moving Indian traffic vehicles
        if (r < 0.36) kind = 'taxi';
        else if (r < 0.58) kind = 'rickshaw';
        else if (r < 0.78) kind = 'bus';
        else kind = 'truck';
      }

      const color = trafficColors[Math.floor(Math.random() * trafficColors.length)];
      const bp = createTrafficOrObstacleMesh(kind, this.textures.contactShadow, color);
      const x = getLaneX(lane);
      bp.group.position.set(x, 0, z);
      this.scene.add(bp.group);

      const isStatic = kind === 'barrier' || kind === 'overhead_gate';
      const trafficSpeed = isStatic
        ? 0
        : kind === 'bus' || kind === 'truck'
          ? 12 + Math.random() * 4
          : 16 + Math.random() * 7;

      this.obstacles.push({
        id: this.entityIdCounter++,
        kind,
        group: bp.group,
        x,
        z,
        speedMs: trafficSpeed,
        halfW: bp.halfW,
        halfL: bp.halfL,
        minY: bp.minY,
        maxY: bp.maxY,
        nearMissAwarded: false,
        knockedOut: false,
        knockVx: 0,
        knockVy: 0,
        knockSpin: 0,
      });
    }
  }

  private clearDynamicEntities() {
    for (const obs of this.obstacles) {
      this.scene.remove(obs.group);
    }
    this.obstacles = [];

    for (const p of this.pickups) {
      this.scene.remove(p.mesh);
    }
    this.pickups = [];

    for (const r of this.rivals) {
      this.scene.remove(r.group);
    }
    this.rivals = [];
  }

  private showDialogue(lines: readonly string[]) {
    this.dialogueLine = lines[Math.floor(Math.random() * lines.length)];
    this.dialogueTimer = 3.2;
  }

  private hasPowerUp(id: PowerUpId): boolean {
    return this.activePowerUps.some((p) => p.id === id && p.remaining > 0);
  }

  private bindEvents() {
    window.addEventListener('keydown', this.handleKeyDown);
    window.addEventListener('keyup', this.handleKeyUp);
    window.addEventListener('blur', this.handleWindowBlur);
    document.addEventListener('visibilitychange', this.handleVisibilityChange);

    const dom = this.renderer.domElement;
    dom.addEventListener('touchstart', this.handleTouchStart, { passive: true });
    dom.addEventListener('touchend', this.handleTouchEnd, { passive: true });
    dom.addEventListener('webglcontextlost', this.handleContextLost);

    this.resizeObserver = new ResizeObserver(() => this.handleResize());
    this.resizeObserver.observe(this.container);
    window.addEventListener('resize', this.handleResize);
  }

  private handleContextLost = (e: Event) => {
    e.preventDefault();
  };

  private handleWindowBlur = () => {
    this.keys.clear();
    this.touchControls = { left: false, right: false, brake: false, handbrake: false, nitro: false };
  };

  private handleVisibilityChange = () => {
    if (document.hidden) {
      this.keys.clear();
      this.audio.setPlayState(false, false);
    } else if (this.screen === 'playing') {
      this.lastTimestamp = performance.now();
      this.audio.setPlayState(true, this.phase === 'driving');
    }
  };

  private handleResize = () => {
    if (this.disposed) return;
    const rect = this.container.getBoundingClientRect();
    const w = Math.max(320, rect.width || window.innerWidth);
    const h = Math.max(240, rect.height || window.innerHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  };

  private handleKeyDown = (e: KeyboardEvent) => {
    const code = e.code;
    if (['ArrowUp', 'ArrowDown', 'ArrowLeft', 'ArrowRight', 'Space'].includes(code)) {
      if (this.screen === 'playing') {
        e.preventDefault();
      }
    }

    if (this.keys.has(code)) return;
    this.keys.add(code);

    if (this.screen === 'playing') {
      this.audio.unlock(true);

      if (code === 'Escape' || code === 'KeyP') {
        this.pauseGame();
        return;
      }
      if (code === 'KeyC') {
        this.cycleCameraMode();
        return;
      }
      if (code === 'KeyV' || code === 'KeyE') {
        this.toggleVehicleHybrid();
        return;
      }
      if (code === 'KeyQ' && this.save.settings.gearbox === 'manual') {
        this.manualGearOffset = Math.max(-2, this.manualGearOffset - 1);
      }
      if (code === 'KeyF' && this.save.settings.gearbox === 'manual') {
        this.manualGearOffset = Math.min(2, this.manualGearOffset + 1);
      }

      if (this.phase === 'running') {
        if (code === 'ArrowLeft' || code === 'KeyA') {
          this.runner.lane = clampLaneIndex(this.runner.lane - 1);
        } else if (code === 'ArrowRight' || code === 'KeyD') {
          this.runner.lane = clampLaneIndex(this.runner.lane + 1);
        } else if (code === 'ArrowUp' || code === 'KeyW' || code === 'Space') {
          this.jumpEdge = true;
          this.audio.playJump();
        } else if (code === 'ArrowDown' || code === 'KeyS') {
          this.slideEdge = true;
          this.audio.playSlide();
        }
      }
    } else if (this.screen === 'paused') {
      if (code === 'Escape' || code === 'KeyP') {
        this.resumeGame();
      }
    }
  };

  private handleKeyUp = (e: KeyboardEvent) => {
    const code = e.code;
    this.keys.delete(code);
    if (this.phase === 'running' && (code === 'ArrowUp' || code === 'KeyW' || code === 'Space')) {
      this.jumpReleasedEdge = true;
    }
  };

  private handleTouchStart = (e: TouchEvent) => {
    if (e.touches.length === 0) return;
    this.audio.unlock(true);
    this.touchStartX = e.touches[0].clientX;
    this.touchStartY = e.touches[0].clientY;
  };

  private handleTouchEnd = (e: TouchEvent) => {
    if (this.screen !== 'playing' || this.phase !== 'running' || e.changedTouches.length === 0) {
      return;
    }
    const dx = e.changedTouches[0].clientX - this.touchStartX;
    const dy = e.changedTouches[0].clientY - this.touchStartY;
    const minSwipe = 28;
    if (Math.abs(dx) > Math.abs(dy)) {
      if (dx > minSwipe) this.triggerRunnerAction('right');
      else if (dx < -minSwipe) this.triggerRunnerAction('left');
    } else {
      if (dy < -minSwipe) this.triggerRunnerAction('jump');
      else if (dy > minSwipe) this.triggerRunnerAction('slide');
    }
  };

  private scheduleNextFrame() {
    if (this.disposed) return;
    if (this.isSoftwareGl) {
      this.afterDraw(() => this.tick());
    } else {
      this.frameId = requestAnimationFrame(() => this.tick());
    }
  }

  private afterDraw(cb: () => void) {
    const gl = this.renderer.getContext() as WebGL2RenderingContext;
    if (!gl || typeof gl.fenceSync !== 'function') {
      this.frameId = window.setTimeout(cb, 85);
      return;
    }
    const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
    gl.flush();
    const poll = () => {
      if (this.disposed) return;
      const state = sync ? gl.getSyncParameter(sync, gl.SYNC_STATUS) : gl.SIGNALED;
      if (state === gl.UNSIGNALED) {
        this.frameId = window.setTimeout(poll, 8);
      } else {
        if (sync) gl.deleteSync(sync);
        this.frameId = window.setTimeout(cb, 75);
      }
    };
    this.frameId = window.setTimeout(poll, 8);
  }

  private tick() {
    if (this.disposed) return;
    const now = performance.now();
    const rawDt = (now - this.lastTimestamp) / 1000;
    this.lastTimestamp = now;
    const dt = Math.min(Math.max(rawDt, 0.001), 0.05);
    this.elapsedTime += dt;

    if (this.screen === 'title') {
      this.updateTitleShowcase(dt);
    } else if (this.screen === 'playing') {
      this.updateGameplay(dt);
    } else if (this.screen === 'gameover') {
      // Gentle cinematic victory/defeat camera orbit
      this.sheru.updateAnimation(
        this.pendingFinish?.victory ? 'victory' : 'stumble',
        this.elapsedTime,
        0,
        0,
      );
    }

    this.renderer.render(this.scene, this.camera);

    if (now - this.lastHudEmit > 95) {
      this.emitHud(false);
      this.lastHudEmit = now;
    }

    this.scheduleNextFrame();
  }

  private updateTitleShowcase(dt: number) {
    // Animate ocean waves, clouds, and Sheru Bhai's confident idle swagger
    this.world.update(this.elapsedTime * 2.2, dt, this.elapsedTime);
    this.sheru.updateAnimation('idle', this.elapsedTime, 0, 0);
    this.playerVehicle.updateVehicleVisuals(
      this.elapsedTime * 0.4,
      0.24,
      0,
      0,
      false,
      false,
      this.elapsedTime,
    );

    if (this.weather === 'monsoon') {
      this.particles.emitRain(2, 3);
      this.particles.update(dt, 4);
    }

    // Smooth Showcase Camera (responsive for both desktop widescreen & mobile portrait)
    const isPortrait = this.camera.aspect < 0.85;
    if (this.showcaseFocus === 'garage') {
      _camPosTarget.set(
        (isPortrait ? 1.8 : 0.6) + Math.sin(this.elapsedTime * 0.35) * 0.75,
        isPortrait ? 2.6 : 2.1,
        isPortrait ? 8.2 : 6.4,
      );
      _camLookTarget.set(1.85, 1.05, -0.15);
    } else if (isPortrait) {
      // On narrow portrait mobile, frame Sheru Bhai + car clearly in the upper half above the title CTA
      _camPosTarget.set(1.55 + Math.sin(this.elapsedTime * 0.25) * 0.4, 2.55, 9.6);
      _camLookTarget.set(1.75, 0.35, -0.35);
    } else {
      // Desktop widescreen: Sheru Bhai + complete uncropped supercar on right, calm ocean sunset on left
      _camPosTarget.set(-1.35 + Math.sin(this.elapsedTime * 0.25) * 0.4, 2.3, 8.35);
      _camLookTarget.set(0.65, 1.2, -0.45);
    }
    const damp = 1 - Math.exp(-4.5 * dt);
    this.camera.position.lerp(_camPosTarget, damp);
    _camLookCurrent.lerp(_camLookTarget, damp);
    this.camera.lookAt(_camLookCurrent);
    if (Math.abs(this.camera.fov - 52) > 0.1) {
      this.camera.fov += (52 - this.camera.fov) * damp;
      this.camera.updateProjectionMatrix();
    }
  }

  private updateGameplay(dt: number) {
    if (this.dialogueTimer > 0) {
      this.dialogueTimer -= dt;
      if (this.dialogueTimer <= 0) this.dialogueLine = null;
    }

    if (this.hitFlashTimer > 0) {
      this.hitFlashTimer = Math.max(0, this.hitFlashTimer - dt);
    }

    this.cameraTrauma = Math.max(0, this.cameraTrauma - 1.9 * dt);

    // End-of-run beat (0.45s dramatic slow-mo / crash settle before showing modal)
    if (this.pendingFinish) {
      this.endBeatTimer -= dt;
      this.particles.update(dt * 0.35, 0);
      this.sheru.updateAnimation(
        this.pendingFinish.victory ? 'victory' : 'stumble',
        this.elapsedTime,
        0,
        this.hitFlashTimer,
      );
      if (this.endBeatTimer <= 0) {
        this.finalizeRun(this.pendingFinish.victory, this.pendingFinish.reason);
      }
      return;
    }

    // Real simulation hitstop (renders hit flash & camera shake while pausing physics)
    if (this.hitstopTimer > 0) {
      this.hitstopTimer = Math.max(0, this.hitstopTimer - dt);
      this.updateCamera(dt, 0);
      return;
    }

    if (this.invulnTimer > 0) {
      this.invulnTimer = Math.max(0, this.invulnTimer - dt);
    }

    if (this.comboTimer > 0) {
      this.comboTimer -= dt;
      if (this.comboTimer <= 0) this.comboCount = 0;
    }

    // Power-up countdown
    this.activePowerUps = tickPowerUps(this.activePowerUps, dt);
    const hasJetpack = this.hasPowerUp('jetpack');
    const hasMagnet = this.hasPowerUp('magnet');
    const hasShield = this.hasPowerUp('shield');
    const hasSuperNitro = this.hasPowerUp('super_nitro');
    const hasBodyguards = this.hasPowerUp('bodyguard');
    const hasAura = this.hasPowerUp('golden_aura');
    const hasRoyalEscape = this.hasPowerUp('royal_escape');

    this.runner.jetpackActive = hasJetpack;
    this.sheru.jetpackGroup.visible = hasJetpack && this.phase === 'running';
    this.sheru.shieldMesh.visible = hasShield || hasRoyalEscape;
    this.sheru.auraRing.visible = hasAura && this.phase === 'running';

    // Determine active surface physics (wet monsoon vs sandy Goa/Thar vs Mumbai asphalt)
    const surface: 'asphalt' | 'wet' | 'sand' =
      this.weather === 'monsoon' ? 'wet' : BIOMES[this.biome].surface;

    let forwardSpeedMs = 0;
    let playerX = 0;
    let playerY = 0;

    if (this.phase === 'running') {
      // Escalating Endless Runner velocity
      const targetSpeed = Math.min(36, 20.5 + this.distance * 0.0065) * (hasSuperNitro ? 1.45 : hasJetpack ? 1.55 : 1.0);
      this.runnerSpeedMs += (targetSpeed - this.runnerSpeedMs) * (1 - Math.exp(-3 * dt));
      forwardSpeedMs = this.runnerSpeedMs;

      this.runner = stepRunnerPhysics(this.runner, dt, {
        jumpPressed: this.jumpEdge,
        slidePressed: this.slideEdge,
        jumpReleased: this.jumpReleasedEdge,
      });
      this.jumpEdge = false;
      this.slideEdge = false;
      this.jumpReleasedEdge = false;

      playerX = this.runner.x;
      playerY = this.runner.y;

      this.sheru.root.position.set(playerX, playerY, 0);
      this.sheru.contactShadow.position.y = Math.max(0.02, -playerY + 0.02);
      const shadowScale = Math.max(0.35, 1 - playerY * 0.14);
      this.sheru.contactShadow.scale.setScalar(shadowScale);

      const animState: SheruAnimState = hasJetpack
        ? 'jetpack'
        : this.runner.slideTimer > 0
          ? 'slide'
          : !this.runner.isGrounded
            ? 'jump'
            : 'run';
      this.sheru.updateAnimation(animState, this.elapsedTime, forwardSpeedMs / 25, this.hitFlashTimer);

      if (hasJetpack) {
        this.particles.emitBurst(playerX, playerY + 0.6, 0.35, 2, 0xffaa22, 2.5, 0.22, 2, 0.28);
      } else if (this.runner.slideTimer > 0) {
        this.particles.emitBurst(playerX, 0.1, 0.2, 1, surface === 'sand' ? 0xe0b56d : 0xd4d0c8, 2.2, 0.16, 4, 0.3);
      }
      this.audio.updateDrivingAudio(0, false, false);
    } else {
      // --- THIRD-PERSON LUXURY DRIVING MODE ---
      const steerLeft = this.keys.has('ArrowLeft') || this.keys.has('KeyA') || this.touchControls.left;
      const steerRight = this.keys.has('ArrowRight') || this.keys.has('KeyD') || this.touchControls.right;
      const steer = (steerRight ? 1 : 0) - (steerLeft ? 1 : 0);
      const throttle = this.keys.has('ArrowUp') || this.keys.has('KeyW') ? 1 : 0.78;
      const brake = this.keys.has('ArrowDown') || this.keys.has('KeyS') || this.touchControls.brake ? 1 : 0;
      const handbrake = this.keys.has('Space') || this.touchControls.handbrake;
      const nitroPressed =
        this.keys.has('ShiftLeft') ||
        this.keys.has('ShiftRight') ||
        this.keys.has('KeyN') ||
        this.touchControls.nitro;

      const spec = getVehicleSpec(this.save.selectedVehicle);
      const upgrades = this.save.vehicleUpgrades[this.save.selectedVehicle] ?? {
        engine: 1,
        nitro: 1,
        handling: 1,
      };
      const stats = getEffectiveVehicleStats(spec, upgrades);

      const wasNitro = this.vehicle.isNitroActive;
      const wasDrifting = this.vehicle.isDrifting;

      this.vehicle = stepVehiclePhysics(
        this.vehicle,
        dt,
        {
          steer,
          throttle,
          brake,
          handbrake,
          nitroPressed,
          superNitro: hasSuperNitro,
        },
        stats,
        surface,
        this.save.settings.steeringSensitivity,
        this.mode === 'endless_rush', // Hybrid mode drains fuel -> returns smoothly to running!
      );

      if (this.save.settings.gearbox === 'manual') {
        this.vehicle.gear = Math.max(1, Math.min(6, this.vehicle.gear + this.manualGearOffset));
      }

      if (!wasNitro && this.vehicle.isNitroActive) {
        this.showDialogue(SHERU_DIALOGUES.nitro);
      }

      // Bank drift points when finishing a drift slide
      if (wasDrifting && !this.vehicle.isDrifting && this.vehicle.currentDriftPoints > 25) {
        const gained = Math.round(this.vehicle.currentDriftPoints);
        this.driftScore += gained;
        this.score += gained * (hasAura ? 2 : 1);
        this.vehicle.currentDriftPoints = 0;
      }

      forwardSpeedMs = this.vehicle.speedMs;
      playerX = this.vehicle.x;
      playerY = 0;

      this.wheelSpinAngle -= forwardSpeedMs * dt * 2.4;
      this.playerVehicle.root.position.set(playerX, 0, 0);
      this.playerVehicle.root.rotation.y = this.vehicle.yaw;
      this.playerVehicle.updateVehicleVisuals(
        this.wheelSpinAngle,
        this.vehicle.wheelAngle,
        this.vehicle.roll,
        this.vehicle.pitch,
        brake > 0,
        this.vehicle.isNitroActive,
        this.elapsedTime,
      );

      // Keep Sheru Bhai seated inside convertible/superbike
      if (this.sheru.root.visible) {
        this.sheru.root.position.set(
          playerX,
          this.playerVehicle.seatAnchor.position.y,
          this.playerVehicle.seatAnchor.position.z,
        );
        this.sheru.root.rotation.set(0, Math.PI + this.vehicle.yaw, this.playerVehicle.isBike ? this.vehicle.roll * 2.6 : 0);
        this.sheru.updateAnimation(
          this.playerVehicle.isBike ? 'drive_bike' : 'drive_car',
          this.elapsedTime,
          1,
          this.hitFlashTimer,
        );
      }

      // Dynamic surface & vehicle particles (Tire Smoke, Sparks, Water Splash, Sand Dust, Nitro)
      if (this.vehicle.isDrifting) {
        this.particles.emitBurst(playerX - 0.85, 0.12, 1.5, 2, 0xe8e4dc, 3.2, 0.34, 2, 0.45);
        this.particles.emitBurst(playerX + 0.85, 0.12, 1.5, 2, 0xffaa22, 4.5, 0.15, 14, 0.32);
      }
      if (this.vehicle.isNitroActive) {
        this.particles.emitBurst(playerX, 0.4, 2.45, 3, 0x38bdf8, 4.2, 0.24, 1, 0.28);
      } else if (surface === 'wet' && Math.random() < 0.55) {
        this.particles.emitBurst(playerX, 0.12, 1.8, 2, 0xb8dcf5, 3.5, 0.22, 10, 0.35);
      } else if (surface === 'sand' && Math.random() < 0.55) {
        this.particles.emitBurst(playerX, 0.12, 1.9, 2, 0xe2b46b, 3.0, 0.3, 4, 0.42);
      }

      this.audio.updateDrivingAudio(
        this.vehicle.rpmRatio,
        this.vehicle.isDrifting,
        this.vehicle.isNitroActive,
      );

      // Seamless Hybrid Transition back to running when Fuel depletes in Endless Rush!
      if (this.mode === 'endless_rush' && this.vehicle.fuel <= 0) {
        this.exitDrivingPhase();
      }
    }

    // Advance World Distance & Seamless Biome Switching
    const deltaMeters = forwardSpeedMs * dt;
    this.distance += deltaMeters;
    const scoreMult = (hasAura ? 2 : 1) * (1 + Math.min(4, Math.floor(this.comboCount / 10)));
    this.score += deltaMeters * 2.2 * scoreMult;

    if (!this.lockedBiome) {
      const nextBiome = getBiomeForDistance(this.distance);
      if (nextBiome !== this.biome) {
        this.biome = nextBiome;
        this.world.applyBiomeAndWeather(this.biome, this.weather, this.scene, this.sunLight, this.hemiLight);
      }
    }

    this.world.update(this.distance, dt, this.elapsedTime);

    if (this.mode === 'street_race') {
      this.world.setFinishArchDistance(STREET_RACE_DISTANCE - this.distance);
    } else {
      this.world.setFinishArchDistance(null);
    }

    // Timed challenge countdown
    if (this.mode === 'traffic_challenge' || this.mode === 'drift_challenge') {
      this.challengeTimer = Math.max(0, this.challengeTimer - dt);
    }

    // Rain particle emitter during Monsoon weather
    if (this.weather === 'monsoon') {
      this.particles.emitRain(playerX, this.save.settings.graphics === 'high' ? 6 : 3);
    }

    // Update Bodyguard Escort SUVs (flanking Sheru Bhai and clearing traffic!)
    for (let i = 0; i < this.bodyguards.length; i++) {
      const bg = this.bodyguards[i];
      bg.visible = hasBodyguards;
      if (hasBodyguards) {
        const targetBgX = Math.max(-ROAD_HALF_WIDTH + 1.2, Math.min(ROAD_HALF_WIDTH - 1.2, playerX + (i === 0 ? -3.4 : 3.4)));
        bg.position.set(targetBgX, 0, -4.6);
      }
    }

    // Spawn ahead waves
    this.spawnZCursor += deltaMeters;
    const rowInterval = this.mode === 'traffic_challenge' ? 28 : this.phase === 'driving' ? 36 : 31;
    if (this.spawnZCursor >= rowInterval) {
      this.spawnZCursor = 0;
      this.spawnObstacleRow(-145);
    }

    this.coinWaveCursor += deltaMeters;
    if (hasJetpack && this.coinWaveCursor >= 22) {
      this.coinWaveCursor = 0;
      this.spawnCoinLine(Math.floor(Math.random() * 3), -95, 6, 5.4);
    }

    // Update Street Race AI Rivals (3 distinct movement policies!)
    this.updateRivals(dt, playerX);

    // Update Pickups (Coins + Power-Ups + Supercar Keys + Fuel)
    this.updatePickups(dt, forwardSpeedMs, playerX, playerY, hasMagnet);

    // Update Traffic & Obstacles + Collision + Near-Misses
    this.updateObstacles(dt, forwardSpeedMs, playerX, playerY, hasBodyguards, hasShield, hasRoyalEscape);

    this.particles.update(dt, forwardSpeedMs);
    this.updateCamera(dt, forwardSpeedMs);

    // Check Mode Victory / Defeat Completion
    const evalRes = evaluateModeCompletion({
      mode: this.mode,
      distance: this.distance,
      racePosition: this.getRacePosition(),
      challengeTimer: this.challengeTimer,
      nearMisses: this.nearMisses,
      driftScore: this.driftScore + this.vehicle.currentDriftPoints,
      health: this.health,
    });

    if (evalRes.finished) {
      this.pendingFinish = { victory: evalRes.victory, reason: evalRes.reason };
      this.endBeatTimer = 0.48;
      this.audio.setPlayState(false, false);
      if (evalRes.victory) {
        this.showDialogue(SHERU_DIALOGUES.victory);
        this.audio.playLionCue('victory');
      } else {
        this.audio.playCrash();
      }
    }
  }

  private updateRivals(dt: number, playerX: number) {
    for (const r of this.rivals) {
      // Policy-specific AI driving behavior
      if (r.policy === 'blocker') {
        // Actively defends line when slightly ahead of Sheru Bhai
        const relZ = r.distance - this.distance;
        if (relZ > 4 && relZ < 28) {
          r.targetX = getLaneX(this.findNearestLane(playerX));
        }
      } else if (r.policy === 'apex') {
        // Weaves smoothly across open lanes
        r.targetX = Math.sin(this.elapsedTime * 0.9 + r.baseSpeedMs) * 3.6;
      } else if (r.policy === 'sprinter') {
        // Periodic Nitro bursts
        r.nitroTimer -= dt;
        if (r.nitroTimer <= 0) {
          r.nitroTimer = 4.5;
          r.speedMs = r.baseSpeedMs * 1.22;
        } else if (r.nitroTimer < 3.0) {
          r.speedMs += (r.baseSpeedMs - r.speedMs) * (1 - Math.exp(-3 * dt));
        }
      }

      // Gentle rubber-banding to keep races exciting and competitive
      const gap = this.distance - r.distance;
      const paceAdjust = gap > 35 ? 6 : gap < -45 ? -5 : 0;
      r.distance += (r.speedMs + paceAdjust) * dt;
      r.x += (r.targetX - r.x) * (1 - Math.exp(-4.5 * dt));

      const relZ = -(r.distance - this.distance);
      r.group.position.set(r.x, 0, relZ);
      r.group.visible = relZ > -180 && relZ < 30;
    }
  }

  private getRacePosition(): number {
    if (this.mode !== 'street_race') return 1;
    let pos = 1;
    for (const r of this.rivals) {
      if (r.distance > this.distance) pos++;
    }
    return pos;
  }

  private updatePickups(
    dt: number,
    forwardSpeedMs: number,
    playerX: number,
    playerY: number,
    hasMagnet: boolean,
  ) {
    for (let i = this.pickups.length - 1; i >= 0; i--) {
      const p = this.pickups[i];
      p.z += forwardSpeedMs * dt;
      p.mesh.rotation.y += dt * 3.2;

      // Billionaire Magnet pulls coins smoothly toward Sheru Bhai across all 3 lanes
      if (p.kind === 'coin' && hasMagnet && p.z > -22 && p.z < 4) {
        const pull = 1 - Math.exp(-12 * dt);
        p.x += (playerX - p.x) * pull;
        p.y += (playerY + 1.0 - p.y) * pull;
        p.z += (0 - p.z) * (pull * 0.7);
      }

      p.mesh.position.set(p.x, p.y + Math.sin(this.elapsedTime * 5 + p.id) * 0.12, p.z);

      // Pickup collision test
      const dx = Math.abs(p.x - playerX);
      const dz = Math.abs(p.z);
      const dy = Math.abs(p.y - (playerY + 0.95));
      const radiusX = this.phase === 'driving' ? 1.55 : 1.05;
      const radiusZ = this.phase === 'driving' ? 2.6 : 1.4;

      if (!p.collected && dx < radiusX && dz < radiusZ && dy < 1.55) {
        p.collected = true;
        this.handlePickupCollected(p);
      }

      if (p.collected || p.z > 14) {
        this.scene.remove(p.mesh);
        this.pickups.splice(i, 1);
      }
    }
  }

  private handlePickupCollected(p: ActivePickup) {
    if (p.kind === 'coin') {
      const val = computeCoinValue(1, this.activePowerUps);
      this.coinsRun += val;
      this.score += val * 25;
      this.comboCount++;
      this.comboTimer = 2.6;
      if (this.phase === 'running') {
        this.vehicleCharge = Math.min(100, this.vehicleCharge + 5.5);
      }
      this.particles.emitBurst(p.x, p.y, p.z, 5, 0xffd24c, 4.5, 0.18, 8, 0.35);
      this.audio.playCoin(this.comboCount);
      if (this.comboCount === 15 || this.comboCount === 35) {
        this.showDialogue(SHERU_DIALOGUES.coinStreak);
      }
    } else if (p.kind === 'vehicle_key') {
      this.audio.playPowerUp();
      this.enterDrivingPhase();
    } else if (p.kind === 'fuel') {
      this.vehicle.fuel = Math.min(100, this.vehicle.fuel + 42);
      this.vehicle.nitro = Math.min(100, this.vehicle.nitro + 35);
      this.particles.emitBurst(p.x, p.y, p.z, 12, 0x22c55e, 6, 0.22, 8, 0.45);
      this.audio.playPowerUp();
    } else {
      const meta = POWER_UP_META[p.kind];
      this.activePowerUps = activatePowerUp(this.activePowerUps, p.kind, meta.duration);
      this.particles.emitBurst(p.x, p.y, p.z, 16, new THREE.Color(meta.color).getHex(), 7, 0.24, 6, 0.5);
      this.audio.playPowerUp();
      if (p.kind === 'super_nitro') {
        this.showDialogue(SHERU_DIALOGUES.nitro);
      }
    }
  }

  private updateObstacles(
    dt: number,
    forwardSpeedMs: number,
    playerX: number,
    playerY: number,
    hasBodyguards: boolean,
    hasShield: boolean,
    hasRoyalEscape: boolean,
  ) {
    const trafficTimeScale = hasRoyalEscape ? 0.55 : 1.0;

    const playerBox =
      this.phase === 'running'
        ? {
            x: playerX,
            z: 0,
            halfW: 0.45,
            halfL: 0.45,
            minY: playerY,
            maxY: playerY + (this.runner.slideTimer > 0 ? 0.88 : 1.85),
          }
        : {
            x: playerX,
            z: 0,
            halfW: this.playerVehicle.isBike ? 0.48 : 0.95,
            halfL: this.playerVehicle.isBike ? 1.15 : 2.15,
            minY: 0,
            maxY: 1.65,
          };

    for (let i = this.obstacles.length - 1; i >= 0; i--) {
      const obs = this.obstacles[i];

      if (obs.knockedOut) {
        obs.x += obs.knockVx * dt;
        obs.group.position.x = obs.x;
        obs.group.position.y += obs.knockVy * dt;
        obs.knockVy -= 24 * dt;
        obs.z += forwardSpeedMs * 0.5 * dt;
        obs.group.position.z = obs.z;
        obs.group.rotation.z += obs.knockSpin * dt;
        obs.group.rotation.x += obs.knockSpin * 0.5 * dt;
        if (obs.z > 20 || obs.group.position.y < -5) {
          this.scene.remove(obs.group);
          this.obstacles.splice(i, 1);
        }
        continue;
      }

      const relSpeed = Math.max(4, forwardSpeedMs - obs.speedMs * trafficTimeScale);
      obs.z += relSpeed * dt;
      obs.group.position.z = obs.z;

      // Bodyguard Squad slams nearby traffic out of the road!
      if (hasBodyguards && obs.z > -11 && obs.z < 2 && Math.abs(obs.x - playerX) < 5.6) {
        obs.knockedOut = true;
        obs.knockVx = obs.x >= playerX ? 18 : -18;
        obs.knockVy = 9;
        obs.knockSpin = 5.5;
        this.score += 180;
        this.particles.emitBurst(obs.x, 1.2, obs.z, 14, 0xffaa22, 9, 0.25, 14, 0.5);
        this.audio.playCrash();
        continue;
      }

      // Near-miss detection when weaving close to traffic at high speed
      if (
        !obs.nearMissAwarded &&
        obs.z > 1.5 &&
        obs.z < 6 &&
        Math.abs(obs.x - playerX) < obs.halfW + playerBox.halfW + 1.45
      ) {
        obs.nearMissAwarded = true;
        this.nearMisses++;
        this.score += 150;
        if (this.phase === 'driving') {
          this.vehicle.nitro = Math.min(100, this.vehicle.nitro + 12);
        }
        this.particles.emitBurst(playerX, 0.9, 0, 6, 0x38bdf8, 5, 0.16, 6, 0.3);
      }

      // Actual 3D AABB Collision Check
      const hit = checkBoxCollision(playerBox, {
        x: obs.x,
        z: obs.z,
        halfW: obs.halfW,
        halfL: obs.halfL,
        minY: obs.minY,
        maxY: obs.maxY,
      });

      if (hit) {
        if (hasRoyalEscape || this.hasPowerUp('super_nitro')) {
          // Smash straight through traffic invulnerably!
          obs.knockedOut = true;
          obs.knockVx = obs.x >= playerX ? 16 : -16;
          obs.knockVy = 11;
          obs.knockSpin = 7;
          this.cameraTrauma = Math.min(1, this.cameraTrauma + 0.32);
          this.particles.emitBurst(obs.x, 1.1, obs.z, 16, 0xffc845, 9, 0.24, 14, 0.5);
          this.audio.playCrash();
        } else if (hasShield) {
          // Consume Golden Shield & shatter obstacle cleanly
          this.activePowerUps = this.activePowerUps.filter((p) => p.id !== 'shield');
          this.invulnTimer = 1.4;
          this.hitstopTimer = 0.045;
          this.cameraTrauma = Math.min(1, this.cameraTrauma + 0.55);
          obs.knockedOut = true;
          obs.knockVx = obs.x >= playerX ? 15 : -15;
          obs.knockVy = 10;
          obs.knockSpin = 6;
          this.particles.emitBurst(playerX, 1.2, 0, 22, 0x38bdf8, 10, 0.26, 12, 0.55);
          this.showDialogue(SHERU_DIALOGUES.shieldSave);
          this.audio.playCrash();
        } else if (this.invulnTimer <= 0) {
          this.handlePlayerCollision(obs);
        }
      }

      if (obs.z > 18) {
        this.scene.remove(obs.group);
        this.obstacles.splice(i, 1);
      }
    }
  }

  private handlePlayerCollision(obs: ActiveObstacle) {
    this.hitstopTimer = 0.055;
    this.hitFlashTimer = 0.28;
    this.cameraTrauma = Math.min(1, this.cameraTrauma + 0.78);
    this.invulnTimer = 1.5;
    this.comboCount = 0;

    obs.knockedOut = true;
    obs.knockVx = obs.x >= (this.phase === 'running' ? this.runner.x : this.vehicle.x) ? 14 : -14;
    obs.knockVy = 8;
    obs.knockSpin = 5;

    this.particles.emitBurst(obs.x, 1.1, obs.z, 22, 0xff5a26, 10, 0.26, 14, 0.55);
    this.audio.playCrash();
    this.showDialogue(SHERU_DIALOGUES.crash);

    if (this.mode === 'free_roam' || this.mode === 'street_race' || this.mode === 'drift_challenge') {
      // Racing/Drift/Free Roam slow down & lose drift chain rather than instant crash-death
      this.vehicle.speedMs = Math.max(18, this.vehicle.speedMs * 0.52);
      this.vehicle.currentDriftPoints = 0;
      return;
    }

    if (this.mode === 'endless_rush' && this.phase === 'driving') {
      // Crashing a car in Hybrid Endless Rush ejects Sheru Bhai safely back to running!
      this.vehicle.fuel = 0;
      this.exitDrivingPhase();
      return;
    }

    this.health = Math.max(0, this.health - 1);
    this.runnerSpeedMs = Math.max(16, this.runnerSpeedMs * 0.78);
    this.emitHud(true);
  }

  private updateCamera(dt: number, forwardSpeedMs: number) {
    const px = this.phase === 'running' ? this.runner.x : this.vehicle.x;
    const py = this.phase === 'running' ? this.runner.y : 0;

    let targetFov = 58;
    if (this.phase === 'running') {
      _camPosTarget.set(px * 0.62, 3.6 + py * 0.55, 7.2);
      _camLookTarget.set(px * 0.45, 1.55 + py * 0.45, -14);
      targetFov = 58 + Math.min(14, (forwardSpeedMs - 18) * 0.6);
    } else if (this.cameraMode === 'hood') {
      _camPosTarget.set(px, 1.52, -0.55);
      _camLookTarget.set(px + this.vehicle.vx * 0.25, 1.28, -28);
      targetFov = 68 + Math.min(14, forwardSpeedMs * 0.16);
    } else if (this.cameraMode === 'cockpit') {
      _camPosTarget.set(px, 1.38, 0.25);
      _camLookTarget.set(px + this.vehicle.vx * 0.22, 1.25, -24);
      targetFov = 70 + Math.min(12, forwardSpeedMs * 0.14);
    } else if (this.cameraMode === 'cinematic') {
      _camPosTarget.set(px * 0.55 + Math.sin(this.elapsedTime * 0.7) * 2.4, 2.7, 7.8);
      _camLookTarget.set(px * 0.7, 1.15, -10);
      targetFov = 54 + Math.min(14, forwardSpeedMs * 0.18);
    } else {
      // Classic Dynamic Third-Person Chase Camera
      _camPosTarget.set(px * 0.78 - this.vehicle.vx * 0.08, 3.25, 7.6 + (this.vehicle.isNitroActive ? 1.1 : 0));
      _camLookTarget.set(px * 0.65, 1.35, -16);
      targetFov = 60 + Math.min(18, forwardSpeedMs * 0.22) + (this.vehicle.isNitroActive ? 8 : 0);
    }

    const damp = 1 - Math.exp(-9.5 * dt);
    this.camera.position.lerp(_camPosTarget, damp);
    _camLookCurrent.lerp(_camLookTarget, damp);

    // Decaying trauma-squared camera shake
    const shake = this.cameraTrauma * this.cameraTrauma;
    if (shake > 0.002) {
      this.camera.position.x += (Math.random() - 0.5) * shake * 0.9;
      this.camera.position.y += (Math.random() - 0.5) * shake * 0.75;
    }

    this.camera.lookAt(_camLookCurrent);
    if (Math.abs(this.camera.fov - targetFov) > 0.1) {
      this.camera.fov += (targetFov - this.camera.fov) * (1 - Math.exp(-6 * dt));
      this.camera.updateProjectionMatrix();
    }
  }

  private finalizeRun(victory: boolean, reason: string) {
    this.screen = 'gameover';
    const finalDrift = Math.round(this.driftScore + this.vehicle.currentDriftPoints);
    const finalScore = Math.round(this.score + finalDrift);
    const bonusCoins = victory ? 250 : Math.floor(this.distance / 80) * 5;
    const isNewBest = finalScore > this.save.bestScore;

    const outcome: RunOutcome = {
      victory,
      mode: this.mode,
      score: finalScore,
      bestScore: Math.max(this.save.bestScore, finalScore),
      isNewBest,
      coinsCollected: this.coinsRun,
      bonusCoins,
      distance: Math.round(this.distance),
      driftScore: finalDrift,
      nearMisses: this.nearMisses,
      racePosition: this.getRacePosition(),
      reason,
    };

    this.emitHud(true);
    this.callbacks.onRunFinished(outcome);
  }

  private emitHud(force: boolean) {
    if (!force && this.disposed) return;

    const blips: HudSnapshot['minimapBlips'] = [];
    for (let i = 0; i < this.obstacles.length && blips.length < 14; i++) {
      const o = this.obstacles[i];
      if (!o.knockedOut && o.z < 6 && o.z > -95) {
        blips.push({ x: o.x / ROAD_HALF_WIDTH, z: o.z / -95, kind: 'traffic' });
      }
    }
    for (const r of this.rivals) {
      const relZ = -(r.distance - this.distance);
      if (relZ < 20 && relZ > -95) {
        blips.push({ x: r.x / ROAD_HALF_WIDTH, z: Math.max(0, Math.min(1, relZ / -95)), kind: 'rival' });
      }
    }

    const speedKmh =
      this.phase === 'driving'
        ? Math.round(this.vehicle.speedMs * 3.6)
        : Math.round(this.runnerSpeedMs * 1.8);

    const surface: HudSnapshot['surface'] =
      this.weather === 'monsoon' ? 'wet' : BIOMES[this.biome].surface;

    const snap: HudSnapshot = {
      screen: this.screen,
      mode: this.mode,
      phase: this.phase,
      biome: this.biome,
      weather: this.weather,
      cameraMode: this.cameraMode,
      score: Math.round(this.score),
      coinsRun: this.coinsRun,
      distance: Math.round(this.distance),
      speedKmh,
      rpmRatio: this.vehicle.rpmRatio,
      gear: this.vehicle.gear,
      engineTemp: Math.round(this.vehicle.engineTemp),
      nitro: Math.round(this.vehicle.nitro),
      fuel: Math.round(this.vehicle.fuel),
      vehicleCharge: Math.round(this.vehicleCharge),
      health: this.health,
      maxHealth: this.maxHealth,
      multiplier: (this.hasPowerUp('golden_aura') ? 2 : 1) * (1 + Math.min(4, Math.floor(this.comboCount / 10))),
      comboCount: this.comboCount,
      driftScore: Math.round(this.driftScore),
      currentDrift: Math.round(this.vehicle.currentDriftPoints),
      nearMisses: this.nearMisses,
      racePosition: this.getRacePosition(),
      raceProgress: this.mode === 'street_race' ? Math.min(1, this.distance / STREET_RACE_DISTANCE) : 0,
      challengeTimer: Math.ceil(this.challengeTimer),
      activePowerUps: this.activePowerUps.map((p) => ({ ...p })),
      dialogueLine: this.dialogueLine,
      minimapBlips: blips,
      isDrifting: this.vehicle.isDrifting,
      isNitroActive: this.vehicle.isNitroActive,
      hasShield: this.hasPowerUp('shield'),
      surface,
      victory: this.pendingFinish?.victory ?? false,
      endReason: this.pendingFinish?.reason ?? '',
    };

    this.callbacks.onHudUpdate(snap);
  }

  public getVehiclesEnteredThisRun(): number {
    return this.vehiclesEnteredThisRun;
  }

  public dispose() {
    this.disposed = true;
    cancelAnimationFrame(this.frameId);
    clearTimeout(this.frameId);

    window.removeEventListener('keydown', this.handleKeyDown);
    window.removeEventListener('keyup', this.handleKeyUp);
    window.removeEventListener('blur', this.handleWindowBlur);
    document.removeEventListener('visibilitychange', this.handleVisibilityChange);
    window.removeEventListener('resize', this.handleResize);
    this.resizeObserver?.disconnect();

    const dom = this.renderer.domElement;
    dom.removeEventListener('touchstart', this.handleTouchStart);
    dom.removeEventListener('touchend', this.handleTouchEnd);
    dom.removeEventListener('webglcontextlost', this.handleContextLost);

    this.clearDynamicEntities();
    this.particles.dispose();
    this.textures.dispose();
    this.coinGeo.dispose();
    this.coinMat.dispose();
    this.keyGeo.dispose();
    this.keyMat.dispose();
    this.powerUpGeo.dispose();
    this.audio.dispose();
    this.renderer.dispose();
    if (dom.parentNode) dom.parentNode.removeChild(dom);
  }
}
