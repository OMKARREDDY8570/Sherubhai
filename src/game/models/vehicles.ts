import * as THREE from 'three';
import { VehicleId } from '../types';

export interface PlayerVehicleRig {
  root: THREE.Group;
  chassis: THREE.Group;
  frontWheels: THREE.Group[];
  allWheels: THREE.Group[];
  paintMaterial: THREE.MeshPhysicalMaterial;
  brakeLightMaterial: THREE.MeshStandardMaterial;
  nitroFlames: THREE.Mesh[];
  seatAnchor: THREE.Object3D;
  isBike: boolean;
  openTop: boolean;
  setPaint: (hex: string) => void;
  updateVehicleVisuals: (
    wheelSpin: number,
    steerAngle: number,
    roll: number,
    pitch: number,
    isBraking: boolean,
    isNitro: boolean,
    time: number,
  ) => void;
}

export function createPlayerVehicle(
  vehicleId: VehicleId,
  paintHex: string,
  contactShadowTex: THREE.CanvasTexture,
  isSoftwareGl: boolean,
): PlayerVehicleRig {
  const root = new THREE.Group();
  const chassis = new THREE.Group();
  root.add(chassis);

  const isBike = vehicleId === 'royal_superbike';
  const openTop = vehicleId === 'bombay_roadster';
  const isSuv = vehicleId === 'imperial_suv';
  const isHypercar = vehicleId === 'maharaja_v12';

  const paintMaterial = new THREE.MeshPhysicalMaterial({
    color: new THREE.Color(paintHex),
    metalness: 0.72,
    roughness: 0.22,
    clearcoat: 1.0,
    clearcoatRoughness: 0.08,
  });

  const trimMat = new THREE.MeshStandardMaterial({
    color: 0xe6b843,
    metalness: 0.92,
    roughness: 0.2,
  });

  const carbonMat = new THREE.MeshStandardMaterial({
    color: 0x16181e,
    metalness: 0.35,
    roughness: 0.48,
  });

  const glassMat = new THREE.MeshPhysicalMaterial({
    color: 0x121b28,
    metalness: 0.15,
    roughness: 0.08,
    clearcoat: 1.0,
    transparent: true,
    opacity: isSoftwareGl ? 0.65 : 0.78,
  });

  const headlightMat = new THREE.MeshStandardMaterial({
    color: 0xfff8dc,
    emissive: 0xffeeb0,
    emissiveIntensity: 2.2,
    roughness: 0.1,
  });

  const brakeLightMaterial = new THREE.MeshStandardMaterial({
    color: 0xd92626,
    emissive: 0xff1e1e,
    emissiveIntensity: 0.9,
    roughness: 0.2,
  });

  const tireMat = new THREE.MeshStandardMaterial({
    color: 0x17181c,
    roughness: 0.85,
    metalness: 0.08,
  });

  const rimMat = new THREE.MeshStandardMaterial({
    color: 0xf0c95c,
    metalness: 0.95,
    roughness: 0.16,
  });

  const frontWheels: THREE.Group[] = [];
  const allWheels: THREE.Group[] = [];
  const nitroFlames: THREE.Mesh[] = [];
  const seatAnchor = new THREE.Object3D();

  const makeWheel = (radius: number, width: number) => {
    const pivot = new THREE.Group();
    const spinGroup = new THREE.Group();
    pivot.add(spinGroup);

    const tire = new THREE.Mesh(new THREE.CylinderGeometry(radius, radius, width, 16), tireMat);
    tire.rotation.z = Math.PI / 2;
    tire.castShadow = true;
    spinGroup.add(tire);

    const rim = new THREE.Mesh(
      new THREE.CylinderGeometry(radius * 0.64, radius * 0.64, width + 0.02, 12),
      rimMat,
    );
    rim.rotation.z = Math.PI / 2;
    spinGroup.add(rim);

    // Cross spokes so wheel spin reads clearly
    const spoke = new THREE.Mesh(new THREE.BoxGeometry(width + 0.04, radius * 1.1, 0.06), carbonMat);
    spinGroup.add(spoke);
    const spoke2 = spoke.clone();
    spoke2.rotation.x = Math.PI / 2;
    spinGroup.add(spoke2);

    allWheels.push(spinGroup);
    return pivot;
  };

  if (isBike) {
    // --- ROYAL PHANTOM SUPERBIKE (Composite 9-part sport motorcycle) ---
    const frame = new THREE.Mesh(new THREE.BoxGeometry(0.46, 0.42, 1.55), carbonMat);
    frame.position.set(0, 0.62, 0);
    frame.castShadow = true;
    chassis.add(frame);

    const fairing = new THREE.Mesh(new THREE.BoxGeometry(0.56, 0.48, 0.85), paintMaterial);
    fairing.position.set(0, 0.82, -0.58);
    fairing.rotation.x = 0.25;
    fairing.castShadow = true;
    chassis.add(fairing);

    const tank = new THREE.Mesh(new THREE.BoxGeometry(0.5, 0.28, 0.65), paintMaterial);
    tank.position.set(0, 0.92, -0.05);
    chassis.add(tank);

    const visor = new THREE.Mesh(new THREE.BoxGeometry(0.4, 0.28, 0.42), glassMat);
    visor.position.set(0, 1.1, -0.68);
    visor.rotation.x = -0.5;
    chassis.add(visor);

    const seat = new THREE.Mesh(new THREE.BoxGeometry(0.38, 0.12, 0.68), carbonMat);
    seat.position.set(0, 0.84, 0.48);
    chassis.add(seat);

    const handle = new THREE.Mesh(new THREE.CylinderGeometry(0.025, 0.025, 0.78, 8), trimMat);
    handle.rotation.z = Math.PI / 2;
    handle.position.set(0, 1.06, -0.45);
    chassis.add(handle);

    const headLight = new THREE.Mesh(new THREE.BoxGeometry(0.28, 0.12, 0.08), headlightMat);
    headLight.position.set(0, 0.85, -1.0);
    chassis.add(headLight);

    const tailLight = new THREE.Mesh(new THREE.BoxGeometry(0.26, 0.09, 0.08), brakeLightMaterial);
    tailLight.position.set(0, 0.88, 0.96);
    chassis.add(tailLight);

    const fw = makeWheel(0.38, 0.22);
    fw.position.set(0, 0.38, -0.92);
    frontWheels.push(fw);
    chassis.add(fw);

    const rw = makeWheel(0.4, 0.28);
    rw.position.set(0, 0.4, 0.86);
    chassis.add(rw);

    const flame = new THREE.Mesh(
      new THREE.ConeGeometry(0.12, 0.65, 8),
      new THREE.MeshBasicMaterial({ color: 0x38bdf8, transparent: true, opacity: 0.85 }),
    );
    flame.rotation.x = Math.PI / 2;
    flame.position.set(0.22, 0.52, 1.25);
    flame.visible = false;
    chassis.add(flame);
    nitroFlames.push(flame);

    seatAnchor.position.set(0, 0.96, 0.25);
    chassis.add(seatAnchor);
  } else {
    // --- 4-WHEEL LUXURY CARS (Coupe / Hypercar / SUV / Roadster) ---
    const bodyWidth = isSuv ? 2.12 : isHypercar ? 2.18 : 2.02;
    const bodyLen = isSuv ? 4.6 : isHypercar ? 4.72 : 4.45;
    const bodyHeight = isSuv ? 0.82 : isHypercar ? 0.54 : 0.62;
    const baseY = isSuv ? 0.78 : 0.58;

    // 1. Primary sculpted lower body hull
    const lowerBody = new THREE.Mesh(
      new THREE.BoxGeometry(bodyWidth, bodyHeight, bodyLen),
      paintMaterial,
    );
    lowerBody.position.set(0, baseY, 0);
    lowerBody.castShadow = true;
    lowerBody.receiveShadow = true;
    chassis.add(lowerBody);

    // 2. Aerodynamic front splitter & rear diffuser
    const splitter = new THREE.Mesh(
      new THREE.BoxGeometry(bodyWidth + 0.08, 0.12, 0.62),
      carbonMat,
    );
    splitter.position.set(0, baseY - bodyHeight * 0.44, -bodyLen * 0.46);
    chassis.add(splitter);

    const diffuser = new THREE.Mesh(
      new THREE.BoxGeometry(bodyWidth + 0.04, 0.18, 0.48),
      carbonMat,
    );
    diffuser.position.set(0, baseY - bodyHeight * 0.36, bodyLen * 0.47);
    chassis.add(diffuser);

    // 3. Gold billionaire side trim skirts
    const skirtGeo = new THREE.BoxGeometry(0.06, 0.1, bodyLen * 0.66);
    const leftSkirt = new THREE.Mesh(skirtGeo, trimMat);
    leftSkirt.position.set(-bodyWidth * 0.5 - 0.01, baseY - bodyHeight * 0.35, 0);
    const rightSkirt = leftSkirt.clone();
    rightSkirt.position.x = bodyWidth * 0.5 + 0.01;
    chassis.add(leftSkirt, rightSkirt);

    // 4. Hood bulge & intake
    const hood = new THREE.Mesh(
      new THREE.BoxGeometry(bodyWidth * 0.78, 0.14, bodyLen * 0.34),
      paintMaterial,
    );
    hood.position.set(0, baseY + bodyHeight * 0.5, -bodyLen * 0.25);
    hood.rotation.x = 0.08;
    chassis.add(hood);

    // 5. Cabin / Greenhouse (or Open-Top Cockpit for Roadster)
    if (openTop) {
      const windshield = new THREE.Mesh(
        new THREE.BoxGeometry(bodyWidth * 0.84, 0.42, 0.12),
        glassMat,
      );
      windshield.position.set(0, baseY + bodyHeight * 0.68, -0.58);
      windshield.rotation.x = -0.62;
      chassis.add(windshield);

      const interior = new THREE.Mesh(
        new THREE.BoxGeometry(bodyWidth * 0.78, 0.22, 1.45),
        carbonMat,
      );
      interior.position.set(0, baseY + bodyHeight * 0.42, 0.2);
      chassis.add(interior);

      const rollBar = new THREE.Mesh(
        new THREE.TorusGeometry(0.32, 0.045, 8, 16, Math.PI),
        trimMat,
      );
      rollBar.position.set(0, baseY + bodyHeight * 0.55, 0.92);
      chassis.add(rollBar);

      seatAnchor.position.set(0, baseY + 0.36, 0.2);
      chassis.add(seatAnchor);
    } else {
      const cabinHeight = isSuv ? 0.78 : isHypercar ? 0.44 : 0.54;
      const cabinLen = isSuv ? 2.6 : 1.95;
      const cabin = new THREE.Mesh(
        new THREE.BoxGeometry(bodyWidth * 0.82, cabinHeight, cabinLen),
        glassMat,
      );
      cabin.position.set(0, baseY + bodyHeight * 0.5 + cabinHeight * 0.44, isSuv ? 0.25 : 0.18);
      cabin.castShadow = true;
      chassis.add(cabin);

      const roof = new THREE.Mesh(
        new THREE.BoxGeometry(bodyWidth * 0.78, 0.08, cabinLen * 0.84),
        paintMaterial,
      );
      roof.position.set(0, baseY + bodyHeight * 0.5 + cabinHeight * 0.88, isSuv ? 0.25 : 0.22);
      chassis.add(roof);

      if (isSuv) {
        // Luxury Chrome Front Bullbar & Roof Rack
        const bullbar = new THREE.Mesh(new THREE.BoxGeometry(1.5, 0.44, 0.12), trimMat);
        bullbar.position.set(0, baseY, -bodyLen * 0.52);
        chassis.add(bullbar);
        const spareTire = new THREE.Mesh(new THREE.CylinderGeometry(0.42, 0.42, 0.22, 16), tireMat);
        spareTire.rotation.x = Math.PI / 2;
        spareTire.position.set(0, baseY + 0.35, bodyLen * 0.52);
        chassis.add(spareTire);
      }

      seatAnchor.position.set(0, baseY + 0.3, 0.15);
      chassis.add(seatAnchor);
    }

    // 6. Rear GT Spoiler Wing (Coupe / Hypercar / Roadster)
    if (!isSuv) {
      const wing = new THREE.Mesh(new THREE.BoxGeometry(bodyWidth * 0.96, 0.07, 0.34), carbonMat);
      wing.position.set(0, baseY + bodyHeight * 0.5 + (isHypercar ? 0.42 : 0.32), bodyLen * 0.44);
      chassis.add(wing);
      const strutGeo = new THREE.BoxGeometry(0.08, 0.32, 0.22);
      const sL = new THREE.Mesh(strutGeo, trimMat);
      sL.position.set(-0.62, baseY + bodyHeight * 0.5 + 0.16, bodyLen * 0.44);
      const sR = sL.clone();
      sR.position.x = 0.62;
      chassis.add(sL, sR);
    }

    // 7. LED Headlights & Tail Light Bar
    const hlGeo = new THREE.BoxGeometry(0.46, 0.14, 0.08);
    const hlL = new THREE.Mesh(hlGeo, headlightMat);
    hlL.position.set(-bodyWidth * 0.34, baseY + 0.08, -bodyLen * 0.5 - 0.01);
    const hlR = hlL.clone();
    hlR.position.x = bodyWidth * 0.34;
    chassis.add(hlL, hlR);

    const grill = new THREE.Mesh(new THREE.BoxGeometry(bodyWidth * 0.44, 0.22, 0.08), trimMat);
    grill.position.set(0, baseY - 0.04, -bodyLen * 0.5 - 0.01);
    chassis.add(grill);

    const tailBar = new THREE.Mesh(
      new THREE.BoxGeometry(bodyWidth * 0.88, 0.14, 0.08),
      brakeLightMaterial,
    );
    tailBar.position.set(0, baseY + 0.12, bodyLen * 0.5 + 0.01);
    chassis.add(tailBar);

    // 8. Twin Chrome Exhaust Pipes & Nitro Flames
    const exGeo = new THREE.CylinderGeometry(0.085, 0.085, 0.24, 10);
    const flameGeo = new THREE.ConeGeometry(0.14, 0.85, 8);
    const flameMat = new THREE.MeshBasicMaterial({
      color: 0x38bdf8,
      transparent: true,
      opacity: 0.9,
    });
    [-0.55, 0.55].forEach((exX) => {
      const pipe = new THREE.Mesh(exGeo, trimMat);
      pipe.rotation.x = Math.PI / 2;
      pipe.position.set(exX, baseY - bodyHeight * 0.34, bodyLen * 0.5 + 0.08);
      chassis.add(pipe);

      const flame = new THREE.Mesh(flameGeo, flameMat);
      flame.rotation.x = Math.PI / 2;
      flame.position.set(exX, baseY - bodyHeight * 0.34, bodyLen * 0.5 + 0.56);
      flame.visible = false;
      chassis.add(flame);
      nitroFlames.push(flame);
    });

    // 9. Four Alloy Wheels
    const wheelR = isSuv ? 0.48 : 0.4;
    const wheelW = isSuv ? 0.34 : 0.3;
    const wheelX = bodyWidth * 0.5 + 0.02;
    const frontZ = -bodyLen * 0.31;
    const rearZ = bodyLen * 0.31;

    const fl = makeWheel(wheelR, wheelW);
    fl.position.set(-wheelX, wheelR, frontZ);
    const fr = makeWheel(wheelR, wheelW);
    fr.position.set(wheelX, wheelR, frontZ);
    const rl = makeWheel(wheelR, wheelW);
    rl.position.set(-wheelX, wheelR, rearZ);
    const rr = makeWheel(wheelR, wheelW);
    rr.position.set(wheelX, wheelR, rearZ);

    frontWheels.push(fl, fr);
    chassis.add(fl, fr, rl, rr);
  }

  // Contact shadow disc under vehicle
  const shadow = new THREE.Mesh(
    new THREE.PlaneGeometry(isBike ? 1.5 : 3.1, isBike ? 2.8 : 5.4),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.65,
      depthWrite: false,
    }),
  );
  shadow.rotation.x = -Math.PI / 2;
  shadow.position.y = 0.025;
  root.add(shadow);

  return {
    root,
    chassis,
    frontWheels,
    allWheels,
    paintMaterial,
    brakeLightMaterial,
    nitroFlames,
    seatAnchor,
    isBike,
    openTop,
    setPaint: (hex: string) => {
      paintMaterial.color.set(hex);
    },
    updateVehicleVisuals: (wheelSpin, steerAngle, roll, pitch, isBraking, isNitro, time) => {
      chassis.rotation.z = isBike ? roll * 3.4 : roll;
      chassis.rotation.x = pitch;
      chassis.position.y = Math.sin(time * 22) * 0.012; // subtle engine/road vibration

      for (const fw of frontWheels) {
        fw.rotation.y = steerAngle;
      }
      for (const w of allWheels) {
        w.rotation.x = wheelSpin;
      }
      brakeLightMaterial.emissiveIntensity = isBraking ? 3.5 : 0.9;
      for (const fl of nitroFlames) {
        fl.visible = isNitro;
        if (isNitro) {
          const pulse = 0.8 + Math.sin(time * 48) * 0.35;
          fl.scale.set(1, pulse, 1);
        }
      }
    },
  };
}

export type TrafficKind =
  | 'taxi'
  | 'bus'
  | 'truck'
  | 'rickshaw'
  | 'barrier'
  | 'overhead_gate'
  | 'rival'
  | 'bodyguard';

export interface ObstacleBlueprint {
  group: THREE.Group;
  halfW: number;
  halfL: number;
  minY: number;
  maxY: number;
}

export function createTrafficOrObstacleMesh(
  kind: TrafficKind,
  contactShadowTex: THREE.CanvasTexture,
  accentHex?: number,
): ObstacleBlueprint {
  const group = new THREE.Group();
  const darkMat = new THREE.MeshStandardMaterial({ color: 0x1a1c22, roughness: 0.78 });
  const glassMat = new THREE.MeshStandardMaterial({ color: 0x1e2c3a, roughness: 0.15, metalness: 0.5 });
  const tailMat = new THREE.MeshStandardMaterial({
    color: 0xcc2222,
    emissive: 0xff2222,
    emissiveIntensity: 1.3,
  });

  const addShadow = (w: number, l: number) => {
    const sh = new THREE.Mesh(
      new THREE.PlaneGeometry(w, l),
      new THREE.MeshBasicMaterial({
        map: contactShadowTex,
        transparent: true,
        opacity: 0.52,
        depthWrite: false,
      }),
    );
    sh.rotation.x = -Math.PI / 2;
    sh.position.y = 0.02;
    group.add(sh);
  };

  if (kind === 'bus') {
    // Classic Red Mumbai BEST-style City Bus
    const redMat = new THREE.MeshStandardMaterial({ color: 0xc92525, roughness: 0.38, metalness: 0.25 });
    const creamMat = new THREE.MeshStandardMaterial({ color: 0xf4ead5, roughness: 0.5 });
    const hull = new THREE.Mesh(new THREE.BoxGeometry(2.45, 2.35, 7.6), redMat);
    hull.position.y = 1.6;
    hull.castShadow = true;
    group.add(hull);
    const stripe = new THREE.Mesh(new THREE.BoxGeometry(2.48, 0.32, 7.62), creamMat);
    stripe.position.y = 1.4;
    group.add(stripe);
    const windows = new THREE.Mesh(new THREE.BoxGeometry(2.49, 0.78, 6.8), glassMat);
    windows.position.y = 2.1;
    group.add(windows);
    const tail = new THREE.Mesh(new THREE.BoxGeometry(2.2, 0.24, 0.1), tailMat);
    tail.position.set(0, 0.9, 3.82);
    group.add(tail);
    [-1.15, 1.15].forEach((x) => {
      [-2.3, 2.3].forEach((z) => {
        const w = new THREE.Mesh(new THREE.CylinderGeometry(0.46, 0.46, 0.3, 12), darkMat);
        w.rotation.z = Math.PI / 2;
        w.position.set(x, 0.46, z);
        group.add(w);
      });
    });
    addShadow(3.1, 8.2);
    return { group, halfW: 1.25, halfL: 3.8, minY: 0, maxY: 2.9 };
  }

  if (kind === 'truck') {
    // Colorful Painted Indian Highway Truck ("Horn OK Please" silhouette)
    const cabMat = new THREE.MeshStandardMaterial({ color: 0xe68a1e, roughness: 0.4, metalness: 0.2 });
    const cargoMat = new THREE.MeshStandardMaterial({ color: 0x226b5c, roughness: 0.58 });
    const goldMat = new THREE.MeshStandardMaterial({ color: 0xf5c842, roughness: 0.3, metalness: 0.5 });

    const cargo = new THREE.Mesh(new THREE.BoxGeometry(2.4, 2.2, 4.9), cargoMat);
    cargo.position.set(0, 1.75, 1.1);
    cargo.castShadow = true;
    group.add(cargo);
    const cab = new THREE.Mesh(new THREE.BoxGeometry(2.2, 1.75, 1.9), cabMat);
    cab.position.set(0, 1.48, -2.35);
    cab.castShadow = true;
    group.add(cab);
    const crown = new THREE.Mesh(new THREE.BoxGeometry(2.3, 0.32, 0.45), goldMat);
    crown.position.set(0, 2.52, -2.1);
    group.add(crown);
    const bumper = new THREE.Mesh(new THREE.BoxGeometry(2.44, 0.3, 0.14), goldMat);
    bumper.position.set(0, 0.72, 3.58);
    group.add(bumper);
    const tail = new THREE.Mesh(new THREE.BoxGeometry(2.0, 0.2, 0.12), tailMat);
    tail.position.set(0, 0.95, 3.59);
    group.add(tail);
    [-1.15, 1.15].forEach((x) => {
      [-2.2, 0.5, 2.4].forEach((z) => {
        const w = new THREE.Mesh(new THREE.CylinderGeometry(0.45, 0.45, 0.3, 12), darkMat);
        w.rotation.z = Math.PI / 2;
        w.position.set(x, 0.45, z);
        group.add(w);
      });
    });
    addShadow(3.0, 7.6);
    return { group, halfW: 1.24, halfL: 3.55, minY: 0, maxY: 2.95 };
  }

  if (kind === 'rickshaw') {
    // Iconic Black & Yellow Indian Auto-Rickshaw
    const yellowMat = new THREE.MeshStandardMaterial({ color: 0xf4c425, roughness: 0.42 });
    const canopyMat = new THREE.MeshStandardMaterial({ color: 0x1e1e20, roughness: 0.72 });
    const base = new THREE.Mesh(new THREE.BoxGeometry(1.38, 0.72, 2.2), yellowMat);
    base.position.y = 0.62;
    base.castShadow = true;
    group.add(base);
    const top = new THREE.Mesh(new THREE.BoxGeometry(1.34, 0.85, 1.85), canopyMat);
    top.position.set(0, 1.38, 0.1);
    top.castShadow = true;
    group.add(top);
    const windshield = new THREE.Mesh(new THREE.BoxGeometry(1.24, 0.56, 0.08), glassMat);
    windshield.position.set(0, 1.25, -0.84);
    group.add(windshield);
    const tail = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.16, 0.08), tailMat);
    tail.position.set(0, 0.65, 1.12);
    group.add(tail);
    addShadow(1.8, 2.6);
    return { group, halfW: 0.74, halfL: 1.15, minY: 0, maxY: 1.85 };
  }

  if (kind === 'barrier') {
    // Construction Roadblock Barrier (Jumpable in Runner Mode!)
    const orangeMat = new THREE.MeshStandardMaterial({ color: 0xeb5a1c, roughness: 0.48 });
    const whiteMat = new THREE.MeshStandardMaterial({ color: 0xf7f5ef, roughness: 0.48 });
    const legGeo = new THREE.BoxGeometry(0.18, 0.95, 0.45);
    const l1 = new THREE.Mesh(legGeo, darkMat);
    l1.position.set(-1.1, 0.48, 0);
    const l2 = l1.clone();
    l2.position.x = 1.1;
    const bar = new THREE.Mesh(new THREE.BoxGeometry(2.55, 0.42, 0.22), orangeMat);
    bar.position.y = 0.78;
    bar.castShadow = true;
    const stripe1 = new THREE.Mesh(new THREE.BoxGeometry(0.36, 0.44, 0.24), whiteMat);
    stripe1.position.set(-0.6, 0.78, 0);
    const stripe2 = stripe1.clone();
    stripe2.position.x = 0.6;
    group.add(l1, l2, bar, stripe1, stripe2);
    addShadow(2.7, 0.9);
    return { group, halfW: 1.25, halfL: 0.42, minY: 0, maxY: 1.02 };
  }

  if (kind === 'overhead_gate') {
    // Elevated Clearance Signboard (Slide under in Runner Mode!)
    const pillarMat = new THREE.MeshStandardMaterial({ color: 0x5c6370, roughness: 0.4, metalness: 0.65 });
    const signMat = new THREE.MeshStandardMaterial({ color: 0x16598f, roughness: 0.35 });
    const trimMat = new THREE.MeshStandardMaterial({ color: 0xf5c242, roughness: 0.35 });
    const pL = new THREE.Mesh(new THREE.BoxGeometry(0.24, 3.0, 0.24), pillarMat);
    pL.position.set(-1.42, 1.5, 0);
    const pR = pL.clone();
    pR.position.x = 1.42;
    const board = new THREE.Mesh(new THREE.BoxGeometry(3.0, 1.15, 0.28), signMat);
    board.position.set(0, 1.88, 0);
    board.castShadow = true;
    const strip = new THREE.Mesh(new THREE.BoxGeometry(3.02, 0.16, 0.3), trimMat);
    strip.position.set(0, 1.32, 0);
    group.add(pL, pR, board, strip);
    return { group, halfW: 1.35, halfL: 0.38, minY: 1.18, maxY: 2.9 };
  }

  if (kind === 'bodyguard') {
    // Black VIP Armored Escort SUV with Flashing Amber/Gold Roof Beacon
    const blackMat = new THREE.MeshPhysicalMaterial({
      color: 0x111216,
      metalness: 0.6,
      roughness: 0.2,
      clearcoat: 1.0,
    });
    const beaconMat = new THREE.MeshStandardMaterial({
      color: 0xf5b942,
      emissive: 0xffb703,
      emissiveIntensity: 3.0,
    });
    const body = new THREE.Mesh(new THREE.BoxGeometry(1.98, 0.78, 4.2), blackMat);
    body.position.y = 0.74;
    group.add(body);
    const cabin = new THREE.Mesh(new THREE.BoxGeometry(1.76, 0.68, 2.5), glassMat);
    cabin.position.set(0, 1.42, 0.18);
    group.add(cabin);
    const beacon = new THREE.Mesh(new THREE.BoxGeometry(0.75, 0.14, 0.24), beaconMat);
    beacon.position.set(0, 1.82, 0);
    group.add(beacon);
    addShadow(2.4, 4.6);
    return { group, halfW: 1.05, halfL: 2.1, minY: 0, maxY: 1.9 };
  }

  if (kind === 'rival') {
    // Rival Street Racer Supercar
    const rivalPaint = new THREE.MeshPhysicalMaterial({
      color: accentHex ?? 0xef4444,
      metalness: 0.8,
      roughness: 0.2,
      clearcoat: 1.0,
    });
    const hull = new THREE.Mesh(new THREE.BoxGeometry(2.04, 0.56, 4.45), rivalPaint);
    hull.position.y = 0.56;
    hull.castShadow = true;
    group.add(hull);
    const cab = new THREE.Mesh(new THREE.BoxGeometry(1.66, 0.44, 1.85), glassMat);
    cab.position.set(0, 1.04, 0.15);
    group.add(cab);
    const wing = new THREE.Mesh(new THREE.BoxGeometry(2.0, 0.08, 0.34), darkMat);
    wing.position.set(0, 1.18, 2.0);
    group.add(wing);
    const tail = new THREE.Mesh(new THREE.BoxGeometry(1.8, 0.14, 0.08), tailMat);
    tail.position.set(0, 0.66, 2.24);
    group.add(tail);
    [-1.02, 1.02].forEach((x) => {
      [-1.35, 1.35].forEach((z) => {
        const w = new THREE.Mesh(new THREE.CylinderGeometry(0.38, 0.38, 0.28, 12), darkMat);
        w.rotation.z = Math.PI / 2;
        w.position.set(x, 0.38, z);
        group.add(w);
      });
    });
    addShadow(2.6, 4.9);
    return { group, halfW: 1.05, halfL: 2.22, minY: 0, maxY: 1.35 };
  }

  // Default: Mumbai Kali-Peeli Black-and-Yellow Taxi / Sedan
  const bodyColor = accentHex ?? 0x1e222b;
  const bodyMat = new THREE.MeshStandardMaterial({ color: bodyColor, roughness: 0.32, metalness: 0.45 });
  const roofMat = new THREE.MeshStandardMaterial({ color: 0xf5c428, roughness: 0.4 });
  const hull = new THREE.Mesh(new THREE.BoxGeometry(1.86, 0.64, 4.05), bodyMat);
  hull.position.y = 0.62;
  hull.castShadow = true;
  group.add(hull);
  const cab = new THREE.Mesh(new THREE.BoxGeometry(1.58, 0.52, 1.95), glassMat);
  cab.position.set(0, 1.16, 0.1);
  group.add(cab);
  const roof = new THREE.Mesh(new THREE.BoxGeometry(1.52, 0.1, 1.65), roofMat);
  roof.position.set(0, 1.44, 0.1);
  group.add(roof);
  const tail = new THREE.Mesh(new THREE.BoxGeometry(1.62, 0.16, 0.08), tailMat);
  tail.position.set(0, 0.72, 2.04);
  group.add(tail);
  [-0.94, 0.94].forEach((x) => {
    [-1.25, 1.25].forEach((z) => {
      const w = new THREE.Mesh(new THREE.CylinderGeometry(0.36, 0.36, 0.25, 12), darkMat);
      w.rotation.z = Math.PI / 2;
      w.position.set(x, 0.36, z);
      group.add(w);
    });
  });
  addShadow(2.4, 4.5);
  return { group, halfW: 0.98, halfL: 2.02, minY: 0, maxY: 1.5 };
}
