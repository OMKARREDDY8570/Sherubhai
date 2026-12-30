import * as THREE from 'three';
import { BIOMES, BiomeId, ROAD_HALF_WIDTH, WeatherId } from '../types';
import { ProceduralTexturePack } from '../textures';

export interface WorldController {
  root: THREE.Group;
  roadMaterial: THREE.MeshStandardMaterial;
  applyBiomeAndWeather: (
    biome: BiomeId,
    weather: WeatherId,
    scene: THREE.Scene,
    sunLight: THREE.DirectionalLight,
    hemiLight: THREE.HemisphereLight,
  ) => void;
  update: (distanceTraveled: number, dt: number, time: number) => void;
  setFinishArchDistance: (remainingMeters: number | null) => void;
}

const CHUNK_LEN = 42;
const CHUNK_COUNT = 7;

export function createWorldEnvironment(textures: ProceduralTexturePack): WorldController {
  const root = new THREE.Group();

  // --- INFINITE SCROLLING ROAD SURFACE ---
  const roadMaterial = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.roadAlbedo,
    roughnessMap: textures.roadRoughness,
    bumpMap: textures.roadBump,
    bumpScale: 0.03,
    roughness: 0.72,
    metalness: 0.08,
  });

  const roadMesh = new THREE.Mesh(new THREE.PlaneGeometry(ROAD_HALF_WIDTH * 2, 340), roadMaterial);
  roadMesh.rotation.x = -Math.PI / 2;
  roadMesh.position.set(0, 0, -110);
  roadMesh.receiveShadow = true;
  root.add(roadMesh);

  // Extended coastal/desert/mountain terrain flanking the highway (no empty void)
  const groundMat = new THREE.MeshStandardMaterial({
    color: 0x6b5f50,
    roughness: 0.92,
    metalness: 0.02,
  });
  const groundRight = new THREE.Mesh(new THREE.PlaneGeometry(240, 380), groundMat);
  groundRight.rotation.x = -Math.PI / 2;
  groundRight.position.set(ROAD_HALF_WIDTH + 120, -0.04, -110);
  groundRight.receiveShadow = true;
  root.add(groundRight);

  const groundLeft = new THREE.Mesh(new THREE.PlaneGeometry(240, 380), groundMat);
  groundLeft.rotation.x = -Math.PI / 2;
  groundLeft.position.set(-ROAD_HALF_WIDTH - 120, -0.04, -110);
  groundLeft.receiveShadow = true;
  root.add(groundLeft);

  // --- ANIMATED ARABIAN SEA / COASTAL OCEAN (Left side in Mumbai & Goa) ---
  const oceanGeo = new THREE.PlaneGeometry(180, 360, 14, 24);
  const oceanMat = new THREE.MeshPhysicalMaterial({
    color: 0x0f5c78,
    roughness: 0.16,
    metalness: 0.28,
    clearcoat: 0.8,
  });
  const oceanMesh = new THREE.Mesh(oceanGeo, oceanMat);
  oceanMesh.rotation.x = -Math.PI / 2;
  oceanMesh.position.set(-ROAD_HALF_WIDTH - 96, -0.35, -110);
  root.add(oceanMesh);

  // Seawall / Marine Drive Promenade Curb on the left
  const promenadeMat = new THREE.MeshStandardMaterial({ color: 0xd8cfc2, roughness: 0.78 });
  const promenade = new THREE.Mesh(new THREE.BoxGeometry(4.4, 0.36, 340), promenadeMat);
  promenade.position.set(-ROAD_HALF_WIDTH - 2.2, 0.14, -110);
  promenade.receiveShadow = true;
  root.add(promenade);

  const sidewalkR = new THREE.Mesh(new THREE.BoxGeometry(3.6, 0.26, 340), promenadeMat);
  sidewalkR.position.set(ROAD_HALF_WIDTH + 1.8, 0.1, -110);
  sidewalkR.receiveShadow = true;
  root.add(sidewalkR);

  // --- PROCEDURAL SUN / MOON GLOWING ORB & CLOUDS IN SKY ---
  const sunMat = new THREE.MeshBasicMaterial({ color: 0xffd27d, fog: false });
  const sunOrb = new THREE.Mesh(new THREE.SphereGeometry(14, 18, 16), sunMat);
  sunOrb.position.set(-48, 38, -220);
  root.add(sunOrb);

  const cloudGroup = new THREE.Group();
  const cloudMat = new THREE.MeshStandardMaterial({
    color: 0xffdfc2,
    roughness: 0.95,
    metalness: 0.0,
    emissive: 0x4a2f22,
    emissiveIntensity: 0.22,
  });
  for (let i = 0; i < 10; i++) {
    const cg = new THREE.Group();
    const p1 = new THREE.Mesh(new THREE.SphereGeometry(5.5, 10, 8), cloudMat);
    const p2 = new THREE.Mesh(new THREE.SphereGeometry(4.2, 10, 8), cloudMat);
    p2.position.set(4.5, -0.6, 0.5);
    const p3 = new THREE.Mesh(new THREE.SphereGeometry(3.8, 10, 8), cloudMat);
    p3.position.set(-4.2, -0.8, -0.4);
    cg.add(p1, p2, p3);
    cg.scale.set(1.5, 0.55, 1.0);
    cg.position.set(-110 + i * 26, 46 + (i % 3) * 9, -155 - (i % 4) * 28);
    cloudGroup.add(cg);
  }
  root.add(cloudGroup);

  // --- SHARED MATERIALS FOR STREAMING MODULAR CHUNKS ---
  const trunkMat = new THREE.MeshStandardMaterial({ color: 0x6b4b32, roughness: 0.9 });
  const frondMat = new THREE.MeshStandardMaterial({
    color: 0x2a6e38,
    roughness: 0.72,
    side: THREE.DoubleSide,
  });
  const lampPoleMat = new THREE.MeshStandardMaterial({
    color: 0x2c303a,
    metalness: 0.8,
    roughness: 0.3,
  });
  const lampBulbMat = new THREE.MeshStandardMaterial({
    color: 0xffefc2,
    emissive: 0xffc864,
    emissiveIntensity: 2.2,
  });
  const towerMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.buildingFacade,
    roughness: 0.42,
    metalness: 0.25,
  });
  const sandstoneMat = new THREE.MeshStandardMaterial({ color: 0xd47c62, roughness: 0.82 });
  const rockMat = new THREE.MeshStandardMaterial({ color: 0x5c646b, roughness: 0.92 });
  const duneMat = new THREE.MeshStandardMaterial({ color: 0xd9a056, roughness: 0.94 });
  const signMat = new THREE.MeshStandardMaterial({
    color: 0xffffff,
    map: textures.bazaarSign,
    emissive: 0x522014,
    emissiveIntensity: 0.45,
    roughness: 0.35,
  });
  const goldTrimMat = new THREE.MeshStandardMaterial({
    color: 0xe6b842,
    metalness: 0.88,
    roughness: 0.22,
  });

  // Helper: Composite Multi-Part Palm Tree (Curved trunk + 6 arched fronds + coconuts)
  const createPalmTree = (scale = 1) => {
    const g = new THREE.Group();
    const trunk = new THREE.Mesh(new THREE.CylinderGeometry(0.16, 0.28, 6.2, 7), trunkMat);
    trunk.position.y = 3.1;
    trunk.rotation.z = 0.08;
    trunk.castShadow = true;
    g.add(trunk);

    const crown = new THREE.Group();
    crown.position.set(-0.24, 6.1, 0);
    g.add(crown);

    for (let f = 0; f < 6; f++) {
      const a = (f / 6) * Math.PI * 2;
      const frondPivot = new THREE.Group();
      frondPivot.rotation.y = a;
      const leaf = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.06, 2.7), frondMat);
      leaf.position.set(0, 0.15, 1.3);
      leaf.rotation.x = 0.38;
      frondPivot.add(leaf);
      const tip = new THREE.Mesh(new THREE.ConeGeometry(0.24, 1.1, 4), frondMat);
      tip.position.set(0, -0.58, 2.8);
      tip.rotation.x = 1.95;
      frondPivot.add(tip);
      crown.add(frondPivot);
    }
    g.scale.setScalar(scale);
    return g;
  };

  // Helper: Streetlamp with Warm Glowing Golden Head
  const createStreetLamp = (side: -1 | 1) => {
    const g = new THREE.Group();
    const pole = new THREE.Mesh(new THREE.CylinderGeometry(0.08, 0.12, 6.8, 8), lampPoleMat);
    pole.position.y = 3.4;
    g.add(pole);
    const arm = new THREE.Mesh(new THREE.BoxGeometry(1.7, 0.1, 0.1), lampPoleMat);
    arm.position.set(-side * 0.8, 6.75, 0);
    g.add(arm);
    const bulb = new THREE.Mesh(new THREE.BoxGeometry(0.52, 0.16, 0.28), lampBulbMat);
    bulb.position.set(-side * 1.45, 6.65, 0);
    g.add(bulb);
    return g;
  };

  // Helper: Luxury Mumbai Skyscraper / Art Deco Waterfront Building
  const createLuxuryBuilding = (height: number, width: number, depth: number) => {
    const g = new THREE.Group();
    const base = new THREE.Mesh(new THREE.BoxGeometry(width, height, depth), towerMat);
    base.position.y = height * 0.5;
    base.castShadow = true;
    g.add(base);
    // Illuminated gold penthouse crown
    const crown = new THREE.Mesh(new THREE.BoxGeometry(width + 0.4, 0.9, depth + 0.4), goldTrimMat);
    crown.position.y = height + 0.45;
    g.add(crown);
    const spire = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.35, 4.5, 6), goldTrimMat);
    spire.position.y = height + 3.0;
    g.add(spire);
    return g;
  };

  // Helper: Rajasthani Jaipur Heritage Arch Building + Shop Signboard
  const createBazaarShop = () => {
    const g = new THREE.Group();
    const wall = new THREE.Mesh(new THREE.BoxGeometry(8.5, 8.2, 11), sandstoneMat);
    wall.position.y = 4.1;
    g.add(wall);
    const dome = new THREE.Mesh(new THREE.SphereGeometry(2.4, 12, 10, 0, Math.PI * 2, 0, Math.PI / 2), goldTrimMat);
    dome.position.y = 8.2;
    g.add(dome);
    const sign = new THREE.Mesh(new THREE.BoxGeometry(0.3, 1.8, 5.2), signMat);
    sign.position.set(-4.4, 3.8, 0);
    g.add(sign);
    return g;
  };

  // Helper: Mountain Cliff & Pine Cluster
  const createMountainRidge = (scale = 1) => {
    const g = new THREE.Group();
    const cliff = new THREE.Mesh(new THREE.ConeGeometry(11 * scale, 26 * scale, 6), rockMat);
    cliff.position.y = 12 * scale;
    g.add(cliff);
    const pine = new THREE.Mesh(new THREE.ConeGeometry(2.2, 7.5, 7), frondMat);
    pine.position.set(-4.5, 3.8, 3);
    g.add(pine);
    return g;
  };

  // Helper: Thar Desert Sand Dune
  const createSandDune = () => {
    const g = new THREE.Group();
    const mound = new THREE.Mesh(new THREE.SphereGeometry(14, 12, 8, 0, Math.PI * 2, 0, Math.PI / 2), duneMat);
    mound.scale.set(1.4, 0.45, 1.2);
    g.add(mound);
    return g;
  };

  // --- MODULAR STREAMING CHUNKS ---
  interface ChunkSlot {
    group: THREE.Group;
    baseZ: number;
    cityProps: THREE.Group;
    bazaarProps: THREE.Group;
    mountainProps: THREE.Group;
    desertProps: THREE.Group;
    palmGroup: THREE.Group;
  }

  const chunks: ChunkSlot[] = [];
  for (let i = 0; i < CHUNK_COUNT; i++) {
    const cg = new THREE.Group();
    const baseZ = 30 - i * CHUNK_LEN;
    cg.position.z = baseZ;

    // Streetlamps on both sides (persistent across all biomes)
    const lampL = createStreetLamp(-1);
    lampL.position.set(-ROAD_HALF_WIDTH - 1.1, 0, 0);
    const lampR = createStreetLamp(1);
    lampR.position.set(ROAD_HALF_WIDTH + 1.1, 0, -CHUNK_LEN * 0.5);
    cg.add(lampL, lampR);

    // Palm Trees (Mumbai + Goa)
    const palmGroup = new THREE.Group();
    const p1 = createPalmTree(1.0 + (i % 3) * 0.12);
    p1.position.set(-ROAD_HALF_WIDTH - 3.3, 0.15, -8);
    const p2 = createPalmTree(0.95 + ((i + 1) % 3) * 0.1);
    p2.position.set(-ROAD_HALF_WIDTH - 3.4, 0.15, -28);
    const p3 = createPalmTree(1.05);
    p3.position.set(ROAD_HALF_WIDTH + 3.2, 0.15, -16);
    palmGroup.add(p1, p2, p3);
    cg.add(palmGroup);

    // City Towers (Mumbai Marine Drive)
    const cityProps = new THREE.Group();
    const h1 = 18 + (i % 4) * 9;
    const b1 = createLuxuryBuilding(h1, 11, 14);
    b1.position.set(ROAD_HALF_WIDTH + 13, 0, -10);
    const h2 = 24 + ((i + 2) % 3) * 10;
    const b2 = createLuxuryBuilding(h2, 12, 15);
    b2.position.set(ROAD_HALF_WIDTH + 15, 0, -30);
    cityProps.add(b1, b2);
    cg.add(cityProps);

    // Jaipur Bazaar Props
    const bazaarProps = new THREE.Group();
    const sh1 = createBazaarShop();
    sh1.position.set(ROAD_HALF_WIDTH + 9.5, 0, -14);
    const sh2 = createBazaarShop();
    sh2.position.set(-ROAD_HALF_WIDTH - 9.5, 0, -28);
    sh2.rotation.y = Math.PI;
    // Festive overhead golden archway every other chunk
    if (i % 2 === 0) {
      const archTop = new THREE.Mesh(new THREE.BoxGeometry(ROAD_HALF_WIDTH * 2 + 5, 1.2, 1.2), goldTrimMat);
      archTop.position.set(0, 7.8, -20);
      const archL = new THREE.Mesh(new THREE.BoxGeometry(1.1, 8.2, 1.1), sandstoneMat);
      archL.position.set(-ROAD_HALF_WIDTH - 2.0, 4.1, -20);
      const archR = archL.clone();
      archR.position.x = ROAD_HALF_WIDTH + 2.0;
      bazaarProps.add(archTop, archL, archR);
    }
    bazaarProps.visible = false;
    cg.add(bazaarProps);

    // Himalayan Mountain Pass Props
    const mountainProps = new THREE.Group();
    const m1 = createMountainRidge(1.15);
    m1.position.set(ROAD_HALF_WIDTH + 16, 0, -15);
    const m2 = createMountainRidge(0.95);
    m2.position.set(-ROAD_HALF_WIDTH - 18, 0, -26);
    mountainProps.add(m1, m2);
    mountainProps.visible = false;
    cg.add(mountainProps);

    // Thar Desert Props
    const desertProps = new THREE.Group();
    const d1 = createSandDune();
    d1.position.set(ROAD_HALF_WIDTH + 22, 0, -18);
    const d2 = createSandDune();
    d2.position.set(-ROAD_HALF_WIDTH - 24, 0, -28);
    desertProps.add(d1, d2);
    desertProps.visible = false;
    cg.add(desertProps);

    root.add(cg);
    chunks.push({
      group: cg,
      baseZ,
      cityProps,
      bazaarProps,
      mountainProps,
      desertProps,
      palmGroup,
    });
  }

  // --- STREET RACE GRAND FINISH ARCH ---
  const finishArch = new THREE.Group();
  const fPillarL = new THREE.Mesh(new THREE.BoxGeometry(1.1, 8.5, 1.1), goldTrimMat);
  fPillarL.position.set(-ROAD_HALF_WIDTH - 1, 4.25, 0);
  const fPillarR = fPillarL.clone();
  fPillarR.position.x = ROAD_HALF_WIDTH + 1;
  const fBanner = new THREE.Mesh(
    new THREE.BoxGeometry(ROAD_HALF_WIDTH * 2 + 3.2, 1.8, 0.8),
    new THREE.MeshStandardMaterial({
      color: 0xf5b942,
      emissive: 0xd98a18,
      emissiveIntensity: 0.7,
      metalness: 0.65,
      roughness: 0.25,
    }),
  );
  fBanner.position.set(0, 7.6, 0);
  finishArch.add(fPillarL, fPillarR, fBanner);
  finishArch.visible = false;
  root.add(finishArch);

  const oceanPosAttr = oceanGeo.attributes.position as THREE.BufferAttribute;
  const oceanBaseZ = new Float32Array(oceanPosAttr.count);
  for (let i = 0; i < oceanPosAttr.count; i++) {
    oceanBaseZ[i] = oceanPosAttr.getZ(i);
  }

  const applyBiomeAndWeather = (
    biome: BiomeId,
    weather: WeatherId,
    scene: THREE.Scene,
    sunLight: THREE.DirectionalLight,
    hemiLight: THREE.HemisphereLight,
  ) => {
    const b = BIOMES[biome];
    groundMat.color.setHex(b.groundColor);
    oceanMesh.visible = b.hasOcean;

    for (const c of chunks) {
      c.cityProps.visible = biome === 'mumbai_marine';
      c.palmGroup.visible = biome === 'mumbai_marine' || biome === 'goa_beach';
      c.bazaarProps.visible = biome === 'jaipur_bazaar';
      c.mountainProps.visible = biome === 'himalayan_pass';
      c.desertProps.visible = biome === 'thar_desert' || biome === 'goa_beach';
    }

    // Weather lighting, sky & wet road roughness calibration
    if (weather === 'night') {
      scene.background = new THREE.Color(0x0c1022);
      scene.fog = new THREE.FogExp2(0x11172d, 0.0095);
      sunLight.color.setHex(0x88b4ff);
      sunLight.intensity = 1.05;
      hemiLight.color.setHex(0x283e75);
      hemiLight.groundColor.setHex(0x1a1510);
      hemiLight.intensity = 0.85;
      sunMat.color.setHex(0xdce8ff);
      sunOrb.position.set(-42, 46, -210);
      lampBulbMat.emissiveIntensity = 4.2;
      roadMaterial.roughness = 0.42;
      roadMaterial.metalness = 0.24;
    } else if (weather === 'monsoon') {
      scene.background = new THREE.Color(0x2e3b47);
      scene.fog = new THREE.FogExp2(0x3a4956, 0.0115);
      sunLight.color.setHex(0xc4d8eb);
      sunLight.intensity = 1.25;
      hemiLight.color.setHex(0x6e8599);
      hemiLight.groundColor.setHex(0x2c3338);
      hemiLight.intensity = 0.95;
      sunMat.color.setHex(0xa8bccf);
      sunOrb.position.set(-30, 52, -210);
      lampBulbMat.emissiveIntensity = 3.2;
      // Wet glossy reflective asphalt puddles feel
      roadMaterial.roughness = 0.18;
      roadMaterial.metalness = 0.42;
    } else if (weather === 'day') {
      scene.background = new THREE.Color(0x6ab4e8);
      scene.fog = new THREE.FogExp2(0x8ec9ed, 0.0062);
      sunLight.color.setHex(0xfff5dc);
      sunLight.intensity = 2.3;
      hemiLight.color.setHex(0x8fd3ff);
      hemiLight.groundColor.setHex(0x7c6850);
      hemiLight.intensity = 0.95;
      sunMat.color.setHex(0xfff6d1);
      sunOrb.position.set(35, 68, -210);
      lampBulbMat.emissiveIntensity = 0.6;
      roadMaterial.roughness = 0.74;
      roadMaterial.metalness = 0.06;
    } else {
      // Iconic Mumbai Golden-Hour Sunset (default)
      scene.background = new THREE.Color(b.fogColor);
      scene.fog = new THREE.FogExp2(b.fogColor, 0.0074);
      sunLight.color.setHex(0xffb463);
      sunLight.intensity = 2.15;
      hemiLight.color.setHex(0x7d8ec4);
      hemiLight.groundColor.setHex(0x6b4a36);
      hemiLight.intensity = 0.92;
      sunMat.color.setHex(0xffd078);
      sunOrb.position.set(-48, 34, -215);
      lampBulbMat.emissiveIntensity = 2.3;
      roadMaterial.roughness = 0.65;
      roadMaterial.metalness = 0.1;
    }
  };

  const update = (distanceTraveled: number, _dt: number, time: number) => {
    // Scroll road textures seamlessly with exact distance traveled
    const uvScroll = distanceTraveled * 0.042;
    textures.roadAlbedo.offset.y = -uvScroll;
    textures.roadRoughness.offset.y = -uvScroll;
    textures.roadBump.offset.y = -uvScroll * 1.7;

    // Recycle modular environment chunks smoothly ahead of camera
    const totalSpan = CHUNK_COUNT * CHUNK_LEN;
    for (let i = 0; i < chunks.length; i++) {
      const slot = chunks[i];
      const wrapped = ((slot.baseZ + distanceTraveled + totalSpan) % totalSpan) - (totalSpan - 42);
      slot.group.position.z = wrapped;
    }

    // Gentle cloud drift
    cloudGroup.position.x = Math.sin(time * 0.06) * 14;

    // Animated Arabian Sea waves
    if (oceanMesh.visible) {
      for (let i = 0; i < oceanPosAttr.count; i++) {
        const x = oceanPosAttr.getX(i);
        const y = oceanPosAttr.getY(i);
        const wave = Math.sin(x * 0.14 + time * 2.2) * 0.32 + Math.cos(y * 0.09 + time * 1.6) * 0.24;
        oceanPosAttr.setZ(i, oceanBaseZ[i] + wave);
      }
      oceanPosAttr.needsUpdate = true;
    }
  };

  const setFinishArchDistance = (remainingMeters: number | null) => {
    if (remainingMeters === null || remainingMeters > 210 || remainingMeters < -25) {
      finishArch.visible = false;
      return;
    }
    finishArch.visible = true;
    finishArch.position.z = -remainingMeters;
  };

  return {
    root,
    roadMaterial,
    applyBiomeAndWeather,
    update,
    setFinishArchDistance,
  };
}
