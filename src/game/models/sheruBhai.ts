import * as THREE from 'three';
import { CHAINS, ChainId, SHADES, ShadesId, SUITS, SuitId } from '../types';

export type SheruAnimState =
  | 'idle'
  | 'run'
  | 'jump'
  | 'slide'
  | 'jetpack'
  | 'drive_car'
  | 'drive_bike'
  | 'victory'
  | 'stumble';

export interface SheruCharacterRig {
  root: THREE.Group;
  bodyPivot: THREE.Group;
  headGroup: THREE.Group;
  leftArm: THREE.Group;
  rightArm: THREE.Group;
  leftLeg: THREE.Group;
  rightLeg: THREE.Group;
  tail: THREE.Group;
  jetpackGroup: THREE.Group;
  shieldMesh: THREE.Mesh;
  auraRing: THREE.Mesh;
  contactShadow: THREE.Mesh;
  applyCustomization: (suit: SuitId, shades: ShadesId, chain: ChainId) => void;
  updateAnimation: (
    state: SheruAnimState,
    time: number,
    speedFactor: number,
    hitFlash: number,
  ) => void;
}

export function createSheruBhaiCharacter(
  furBump: THREE.CanvasTexture,
  contactShadowTex: THREE.CanvasTexture,
): SheruCharacterRig {
  const root = new THREE.Group();
  root.name = 'SheruBhaiRoot';

  // Materials with realistic PBR roughness/metalness contrast
  const whiteFurMat = new THREE.MeshStandardMaterial({
    color: 0xf4efe6,
    roughness: 0.84,
    metalness: 0.02,
    bumpMap: furBump,
    bumpScale: 0.025,
  });

  const maneMat = new THREE.MeshStandardMaterial({
    color: 0xeae1d0,
    roughness: 0.88,
    metalness: 0.02,
    bumpMap: furBump,
    bumpScale: 0.04,
  });

  const innerEarMat = new THREE.MeshStandardMaterial({
    color: 0xd9a79c,
    roughness: 0.82,
    metalness: 0.0,
  });

  const noseMat = new THREE.MeshStandardMaterial({
    color: 0x261c1a,
    roughness: 0.35,
    metalness: 0.08,
  });

  const suitMat = new THREE.MeshStandardMaterial({
    color: 0xf7f4ec,
    roughness: 0.56,
    metalness: 0.06,
  });

  const suitAccentMat = new THREE.MeshStandardMaterial({
    color: 0xd4a337,
    roughness: 0.28,
    metalness: 0.82,
  });

  const shirtMat = new THREE.MeshStandardMaterial({
    color: 0x16171d,
    roughness: 0.62,
    metalness: 0.05,
  });

  const shadesLensMat = new THREE.MeshPhysicalMaterial({
    color: 0x0d0e12,
    roughness: 0.08,
    metalness: 0.88,
    clearcoat: 1.0,
    clearcoatRoughness: 0.05,
  });

  const shadesFrameMat = new THREE.MeshStandardMaterial({
    color: 0xe5b842,
    roughness: 0.2,
    metalness: 0.94,
  });

  const chainMat = new THREE.MeshStandardMaterial({
    color: 0xf2bf42,
    roughness: 0.18,
    metalness: 0.96,
  });

  const shoeMat = new THREE.MeshStandardMaterial({
    color: 0x151518,
    roughness: 0.22,
    metalness: 0.3,
  });

  const bodyPivot = new THREE.Group();
  root.add(bodyPivot);

  // --- TORSO (Tailored Broad-Shouldered Billionaire Suit Jacket) ---
  const torsoGroup = new THREE.Group();
  torsoGroup.position.y = 1.05;
  bodyPivot.add(torsoGroup);

  const jacket = new THREE.Mesh(new THREE.BoxGeometry(0.62, 0.72, 0.36), suitMat);
  jacket.position.y = 0.26;
  jacket.castShadow = true;
  torsoGroup.add(jacket);

  // Tailored shoulder pads
  const shoulderGeo = new THREE.SphereGeometry(0.16, 12, 10);
  const leftPad = new THREE.Mesh(shoulderGeo, suitMat);
  leftPad.position.set(-0.32, 0.54, 0);
  leftPad.scale.set(1.1, 0.75, 1.0);
  torsoGroup.add(leftPad);
  const rightPad = leftPad.clone();
  rightPad.position.x = 0.32;
  torsoGroup.add(rightPad);

  // Dark inner silk shirt V-front
  const shirt = new THREE.Mesh(new THREE.BoxGeometry(0.24, 0.58, 0.375), shirtMat);
  shirt.position.set(0, 0.3, 0.005);
  torsoGroup.add(shirt);

  // Notched white lapels
  const lapelGeo = new THREE.BoxGeometry(0.11, 0.44, 0.05);
  const leftLapel = new THREE.Mesh(lapelGeo, suitMat);
  leftLapel.position.set(-0.14, 0.36, 0.185);
  leftLapel.rotation.z = -0.18;
  torsoGroup.add(leftLapel);
  const rightLapel = new THREE.Mesh(lapelGeo, suitMat);
  rightLapel.position.set(0.14, 0.36, 0.185);
  rightLapel.rotation.z = 0.18;
  torsoGroup.add(rightLapel);

  // Gold silk pocket square
  const pocketSq = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.06, 0.03), suitAccentMat);
  pocketSq.position.set(0.19, 0.45, 0.19);
  pocketSq.rotation.z = -0.2;
  torsoGroup.add(pocketSq);

  // Gold belt buckle & waist
  const waist = new THREE.Mesh(new THREE.BoxGeometry(0.54, 0.14, 0.34), suitMat);
  waist.position.y = -0.08;
  torsoGroup.add(waist);
  const buckle = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.09, 0.04), chainMat);
  buckle.position.set(0, -0.07, 0.175);
  torsoGroup.add(buckle);

  // Heavy Double Gold Chains + Lion Medallion
  const chain1 = new THREE.Mesh(new THREE.TorusGeometry(0.145, 0.022, 8, 20, Math.PI * 1.15), chainMat);
  chain1.position.set(0, 0.56, 0.195);
  chain1.rotation.z = Math.PI * 0.92;
  chain1.rotation.x = 0.16;
  torsoGroup.add(chain1);

  const chain2 = new THREE.Mesh(new THREE.TorusGeometry(0.19, 0.026, 8, 22, Math.PI * 1.12), chainMat);
  chain2.position.set(0, 0.52, 0.21);
  chain2.rotation.z = Math.PI * 0.94;
  chain2.rotation.x = 0.2;
  torsoGroup.add(chain2);

  const medallion = new THREE.Mesh(new THREE.CylinderGeometry(0.068, 0.068, 0.022, 16), chainMat);
  medallion.position.set(0, 0.31, 0.22);
  medallion.rotation.x = Math.PI / 2;
  torsoGroup.add(medallion);

  // --- WHITE LION HEAD & REGAL MANE ---
  const headGroup = new THREE.Group();
  headGroup.position.set(0, 0.82, 0.03);
  torsoGroup.add(headGroup);

  // Neck
  const neck = new THREE.Mesh(new THREE.CylinderGeometry(0.12, 0.14, 0.18, 12), whiteFurMat);
  neck.position.y = -0.14;
  headGroup.add(neck);

  // Lion Skull
  const skull = new THREE.Mesh(new THREE.SphereGeometry(0.24, 16, 14), whiteFurMat);
  skull.scale.set(0.98, 1.05, 1.04);
  skull.castShadow = true;
  headGroup.add(skull);

  // Sculpted Lion Muzzle / Snout
  const snout = new THREE.Mesh(new THREE.BoxGeometry(0.21, 0.14, 0.18), whiteFurMat);
  snout.position.set(0, -0.055, 0.21);
  headGroup.add(snout);

  // Cheek whisker pads
  const cheekGeo = new THREE.SphereGeometry(0.068, 10, 8);
  const leftCheek = new THREE.Mesh(cheekGeo, whiteFurMat);
  leftCheek.position.set(-0.07, -0.08, 0.25);
  headGroup.add(leftCheek);
  const rightCheek = leftCheek.clone();
  rightCheek.position.x = 0.07;
  headGroup.add(rightCheek);

  // Jaw & Chin beard tuft
  const jaw = new THREE.Mesh(new THREE.BoxGeometry(0.16, 0.07, 0.14), whiteFurMat);
  jaw.position.set(0, -0.14, 0.18);
  headGroup.add(jaw);

  // Triangular Lion Nose
  const nose = new THREE.Mesh(new THREE.ConeGeometry(0.055, 0.06, 4), noseMat);
  nose.position.set(0, -0.01, 0.305);
  nose.rotation.x = Math.PI / 2;
  nose.rotation.z = Math.PI / 4;
  headGroup.add(nose);

  // Subtle White Lion Whiskers & Gold Lapel Pin
  const whiskerGeo = new THREE.BoxGeometry(0.11, 0.008, 0.008);
  [-1, 1].forEach((side) => {
    for (let w = 0; w < 2; w++) {
      const whisk = new THREE.Mesh(whiskerGeo, whiteFurMat);
      whisk.position.set(side * 0.14, -0.065 - w * 0.028, 0.24);
      whisk.rotation.z = side * (0.08 - w * 0.16);
      headGroup.add(whisk);
    }
  });

  const lapelPin = new THREE.Mesh(new THREE.OctahedronGeometry(0.026, 0), chainMat);
  lapelPin.position.set(-0.14, 0.44, 0.22);
  torsoGroup.add(lapelPin);

  // Confident Brow Ridge
  const brow = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.055, 0.12), whiteFurMat);
  brow.position.set(0, 0.105, 0.18);
  headGroup.add(brow);

  // Rounded White Lion Ears
  const earGeo = new THREE.SphereGeometry(0.075, 10, 8);
  const leftEar = new THREE.Mesh(earGeo, whiteFurMat);
  leftEar.position.set(-0.19, 0.21, 0.01);
  leftEar.scale.set(0.85, 1.0, 0.5);
  headGroup.add(leftEar);
  const leftInnerEar = new THREE.Mesh(earGeo, innerEarMat);
  leftInnerEar.position.set(-0.19, 0.205, 0.035);
  leftInnerEar.scale.set(0.45, 0.6, 0.28);
  headGroup.add(leftInnerEar);

  const rightEar = leftEar.clone();
  rightEar.position.x = 0.19;
  headGroup.add(rightEar);
  const rightInnerEar = leftInnerEar.clone();
  rightInnerEar.position.x = 0.19;
  headGroup.add(rightInnerEar);

  // Dramatic Layered White Lion Mane (14 radial sculpted locks + crown ruff)
  const maneBack = new THREE.Mesh(new THREE.SphereGeometry(0.34, 14, 12), maneMat);
  maneBack.position.set(0, 0.02, -0.08);
  maneBack.scale.set(1.12, 1.15, 0.92);
  maneBack.castShadow = true;
  headGroup.add(maneBack);

  const lockGeo = new THREE.ConeGeometry(0.115, 0.28, 6);
  for (let i = 0; i < 12; i++) {
    const angle = (i / 12) * Math.PI * 2;
    const lock = new THREE.Mesh(lockGeo, i % 2 === 0 ? maneMat : whiteFurMat);
    const radius = 0.265;
    lock.position.set(Math.cos(angle) * radius, Math.sin(angle) * radius + 0.01, -0.01);
    lock.rotation.z = angle - Math.PI / 2;
    lock.rotation.x = -0.25;
    headGroup.add(lock);
  }
  // Chest mane ruff flowing down into the collar
  const chestRuff = new THREE.Mesh(new THREE.ConeGeometry(0.16, 0.24, 7), maneMat);
  chestRuff.position.set(0, -0.21, 0.07);
  chestRuff.rotation.x = Math.PI;
  headGroup.add(chestRuff);

  // Black Luxury Aviator Sunglasses
  const shadesGroup = new THREE.Group();
  shadesGroup.position.set(0, 0.055, 0.235);
  headGroup.add(shadesGroup);

  const lensGeo = new THREE.BoxGeometry(0.135, 0.088, 0.028);
  const leftLens = new THREE.Mesh(lensGeo, shadesLensMat);
  leftLens.position.set(-0.085, 0, 0);
  leftLens.rotation.y = -0.14;
  shadesGroup.add(leftLens);

  const rightLens = new THREE.Mesh(lensGeo, shadesLensMat);
  rightLens.position.set(0.085, 0, 0);
  rightLens.rotation.y = 0.14;
  shadesGroup.add(rightLens);

  const bridge = new THREE.Mesh(new THREE.BoxGeometry(0.32, 0.018, 0.026), shadesFrameMat);
  bridge.position.set(0, 0.038, 0.008);
  shadesGroup.add(bridge);

  const templeGeo = new THREE.BoxGeometry(0.018, 0.018, 0.22);
  const leftTemple = new THREE.Mesh(templeGeo, shadesFrameMat);
  leftTemple.position.set(-0.155, 0.028, -0.1);
  shadesGroup.add(leftTemple);
  const rightTemple = leftTemple.clone();
  rightTemple.position.x = 0.155;
  shadesGroup.add(rightTemple);

  // --- ARTICULATED ARMS (with Heavy Gold Wristwatch on Left Wrist) ---
  const createArm = (side: -1 | 1) => {
    const arm = new THREE.Group();
    arm.position.set(side * 0.38, 0.52, 0);
    const sleeve = new THREE.Mesh(new THREE.CylinderGeometry(0.095, 0.082, 0.56, 10), suitMat);
    sleeve.position.y = -0.26;
    sleeve.castShadow = true;
    arm.add(sleeve);

    const cuff = new THREE.Mesh(new THREE.CylinderGeometry(0.084, 0.084, 0.06, 10), shirtMat);
    cuff.position.y = -0.55;
    arm.add(cuff);

    const paw = new THREE.Mesh(new THREE.SphereGeometry(0.085, 10, 8), whiteFurMat);
    paw.position.y = -0.64;
    paw.scale.set(0.95, 1.15, 0.85);
    arm.add(paw);

    // Luxury 24K Gold Wristwatch on left wrist
    if (side === -1) {
      const strap = new THREE.Mesh(new THREE.TorusGeometry(0.086, 0.018, 8, 16), chainMat);
      strap.position.y = -0.56;
      strap.rotation.x = Math.PI / 2;
      arm.add(strap);
      const dial = new THREE.Mesh(new THREE.CylinderGeometry(0.044, 0.044, 0.022, 12), chainMat);
      dial.position.set(-0.085, -0.56, 0.02);
      dial.rotation.z = Math.PI / 2;
      arm.add(dial);
    }
    return arm;
  };

  const leftArm = createArm(-1);
  const rightArm = createArm(1);
  torsoGroup.add(leftArm, rightArm);

  // --- ARTICULATED LEGS & LUXURY SHOES ---
  const createLeg = (side: -1 | 1) => {
    const leg = new THREE.Group();
    leg.position.set(side * 0.16, 0.96, 0);

    const trouser = new THREE.Mesh(new THREE.CylinderGeometry(0.115, 0.095, 0.82, 10), suitMat);
    trouser.position.y = -0.41;
    trouser.castShadow = true;
    leg.add(trouser);

    const shoe = new THREE.Mesh(new THREE.BoxGeometry(0.17, 0.12, 0.32), shoeMat);
    shoe.position.set(0, -0.89, 0.06);
    shoe.castShadow = true;
    leg.add(shoe);

    const goldSole = new THREE.Mesh(new THREE.BoxGeometry(0.175, 0.03, 0.325), suitAccentMat);
    goldSole.position.set(0, -0.945, 0.06);
    leg.add(goldSole);

    return leg;
  };

  const leftLeg = createLeg(-1);
  const rightLeg = createLeg(1);
  bodyPivot.add(leftLeg, rightLeg);

  // --- WHITE LION TAIL ---
  const tail = new THREE.Group();
  tail.position.set(0, 0.95, -0.18);
  const tailStem = new THREE.Mesh(new THREE.CylinderGeometry(0.03, 0.024, 0.56, 8), whiteFurMat);
  tailStem.position.set(0, -0.18, -0.18);
  tailStem.rotation.x = 0.72;
  tail.add(tailStem);
  const tailTuft = new THREE.Mesh(new THREE.ConeGeometry(0.07, 0.16, 8), maneMat);
  tailTuft.position.set(0, -0.39, -0.38);
  tailTuft.rotation.x = 2.3;
  tail.add(tailTuft);
  bodyPivot.add(tail);

  // --- LUXURY GOLD JETPACK (Hidden until Jetpack Power-Up active) ---
  const jetpackGroup = new THREE.Group();
  jetpackGroup.position.set(0, 0.34, -0.26);
  jetpackGroup.visible = false;
  const tankGeo = new THREE.CylinderGeometry(0.095, 0.11, 0.52, 12);
  const leftTank = new THREE.Mesh(tankGeo, chainMat);
  leftTank.position.x = -0.14;
  const rightTank = new THREE.Mesh(tankGeo, chainMat);
  rightTank.position.x = 0.14;
  const flameMat = new THREE.MeshBasicMaterial({ color: 0xff9d2e });
  const flameGeo = new THREE.ConeGeometry(0.085, 0.38, 10);
  const leftFlame = new THREE.Mesh(flameGeo, flameMat);
  leftFlame.position.set(-0.14, -0.42, 0);
  leftFlame.rotation.x = Math.PI;
  const rightFlame = leftFlame.clone();
  rightFlame.position.x = 0.14;
  jetpackGroup.add(leftTank, rightTank, leftFlame, rightFlame);
  torsoGroup.add(jetpackGroup);

  // --- GOLDEN SHIELD DOME (Hidden until Shield active) ---
  const shieldMesh = new THREE.Mesh(
    new THREE.SphereGeometry(1.38, 20, 16),
    new THREE.MeshBasicMaterial({
      color: 0x38bdf8,
      transparent: true,
      opacity: 0.22,
      wireframe: true,
      depthWrite: false,
    }),
  );
  shieldMesh.position.y = 1.1;
  shieldMesh.visible = false;
  root.add(shieldMesh);

  // --- GOLDEN AURA RING ---
  const auraRing = new THREE.Mesh(
    new THREE.TorusGeometry(0.92, 0.045, 8, 28),
    new THREE.MeshBasicMaterial({
      color: 0xffcc33,
      transparent: true,
      opacity: 0.78,
      depthWrite: false,
    }),
  );
  auraRing.rotation.x = Math.PI / 2;
  auraRing.position.y = 0.16;
  auraRing.visible = false;
  root.add(auraRing);

  // --- SOFT RADIAL CONTACT SHADOW ---
  const contactShadow = new THREE.Mesh(
    new THREE.PlaneGeometry(1.4, 1.4),
    new THREE.MeshBasicMaterial({
      map: contactShadowTex,
      transparent: true,
      opacity: 0.55,
      depthWrite: false,
    }),
  );
  contactShadow.rotation.x = -Math.PI / 2;
  contactShadow.position.y = 0.02;
  root.add(contactShadow);

  // Ensure character faces -Z (down the road) when running, or configurable
  const applyCustomization = (suitId: SuitId, shadesId: ShadesId, chainId: ChainId) => {
    const suit = SUITS.find((s) => s.id === suitId) ?? SUITS[0];
    const shade = SHADES.find((s) => s.id === shadesId) ?? SHADES[0];
    const chain = CHAINS.find((c) => c.id === chainId) ?? CHAINS[0];

    suitMat.color.set(suit.primaryColor);
    suitAccentMat.color.set(suit.accentColor);
    shadesLensMat.color.set(shade.primaryColor);
    shadesFrameMat.color.set(shade.accentColor);
    chainMat.color.set(chain.primaryColor);
  };

  const updateAnimation = (
    state: SheruAnimState,
    time: number,
    speedFactor: number,
    hitFlash: number,
  ) => {
    const flashColor = hitFlash > 0 ? 0xffaa44 : 0x000000;
    suitMat.emissive.setHex(flashColor);
    suitMat.emissiveIntensity = hitFlash > 0 ? 0.55 : 0;
    whiteFurMat.emissive.setHex(flashColor);
    whiteFurMat.emissiveIntensity = hitFlash > 0 ? 0.45 : 0;

    // Reset default pivot transforms
    bodyPivot.position.set(0, 0, 0);
    bodyPivot.rotation.set(0, 0, 0);
    bodyPivot.scale.set(1, 1, 1);
    headGroup.rotation.set(0, 0, 0);
    leftArm.rotation.set(0, 0, 0);
    rightArm.rotation.set(0, 0, 0);
    leftLeg.rotation.set(0, 0, 0);
    rightLeg.rotation.set(0, 0, 0);

    tail.rotation.y = Math.sin(time * 4.5) * 0.35;

    if (state === 'idle') {
      // Confident billionaire swagger breathing & subtle head nod
      bodyPivot.position.y = Math.sin(time * 2.4) * 0.025;
      headGroup.rotation.y = Math.sin(time * 1.1) * 0.16;
      headGroup.rotation.x = Math.sin(time * 2.2) * 0.04;
      leftArm.rotation.z = 0.12 + Math.sin(time * 2.4) * 0.04;
      rightArm.rotation.z = -0.12 - Math.sin(time * 2.4) * 0.04;
      leftArm.rotation.x = -0.18;
      rightArm.rotation.x = 0.08;
    } else if (state === 'run') {
      const freq = 9.5 + speedFactor * 3.5;
      const stride = Math.sin(time * freq);
      bodyPivot.position.y = Math.abs(Math.cos(time * freq)) * 0.14;
      bodyPivot.rotation.x = 0.14; // Athletic forward lean
      leftLeg.rotation.x = stride * 0.92;
      rightLeg.rotation.x = -stride * 0.92;
      leftArm.rotation.x = -stride * 0.85;
      rightArm.rotation.x = stride * 0.85;
      leftArm.rotation.z = 0.16;
      rightArm.rotation.z = -0.16;
      headGroup.rotation.x = -0.12;
      headGroup.rotation.y = stride * 0.06;
    } else if (state === 'jump') {
      bodyPivot.rotation.x = 0.2;
      bodyPivot.scale.set(0.92, 1.1, 0.92);
      leftLeg.rotation.x = 0.65;
      rightLeg.rotation.x = -0.45;
      leftArm.rotation.x = -1.1;
      rightArm.rotation.x = -0.9;
      leftArm.rotation.z = 0.35;
      rightArm.rotation.z = -0.35;
    } else if (state === 'slide') {
      // Baseball low slide under overhead roadblocks
      bodyPivot.position.y = -0.42;
      bodyPivot.rotation.x = -1.08;
      leftLeg.rotation.x = 0.35;
      rightLeg.rotation.x = -0.15;
      leftArm.rotation.x = -0.5;
      rightArm.rotation.x = 0.7;
      headGroup.rotation.x = 0.78;
    } else if (state === 'jetpack') {
      bodyPivot.rotation.x = 0.38;
      bodyPivot.position.y = Math.sin(time * 8) * 0.08;
      leftArm.rotation.z = 0.32;
      rightArm.rotation.z = -0.32;
      leftLeg.rotation.x = -0.25;
      rightLeg.rotation.x = -0.12;
      leftFlame.scale.y = 0.8 + Math.sin(time * 32) * 0.3;
      rightFlame.scale.y = 0.8 + Math.cos(time * 32) * 0.3;
    } else if (state === 'drive_car') {
      bodyPivot.position.set(0, -0.38, 0);
      leftLeg.rotation.x = -1.35;
      rightLeg.rotation.x = -1.35;
      leftArm.rotation.x = -1.05;
      rightArm.rotation.x = -1.05;
      leftArm.rotation.z = -0.15;
      rightArm.rotation.z = 0.15;
    } else if (state === 'drive_bike') {
      bodyPivot.position.set(0, -0.2, 0.05);
      bodyPivot.rotation.x = 0.42;
      leftLeg.rotation.x = -0.7;
      rightLeg.rotation.x = -0.7;
      leftLeg.rotation.z = 0.25;
      rightLeg.rotation.z = -0.25;
      leftArm.rotation.x = -1.1;
      rightArm.rotation.x = -1.1;
    } else if (state === 'victory') {
      bodyPivot.position.y = Math.abs(Math.sin(time * 5)) * 0.16;
      leftArm.rotation.x = -2.45;
      rightArm.rotation.x = -2.45;
      leftArm.rotation.z = 0.35;
      rightArm.rotation.z = -0.35;
      headGroup.rotation.y = Math.sin(time * 3) * 0.2;
    } else if (state === 'stumble') {
      bodyPivot.rotation.x = -0.35;
      bodyPivot.rotation.z = Math.sin(time * 24) * 0.16;
      leftArm.rotation.z = 0.65;
      rightArm.rotation.z = -0.65;
    }

    if (shieldMesh.visible) {
      shieldMesh.rotation.y = time * 1.4;
      shieldMesh.rotation.x = time * 0.7;
    }
    if (auraRing.visible) {
      auraRing.rotation.z = time * 3.0;
      const s = 1 + Math.sin(time * 6) * 0.08;
      auraRing.scale.set(s, s, 1);
    }
  };

  return {
    root,
    bodyPivot,
    headGroup,
    leftArm,
    rightArm,
    leftLeg,
    rightLeg,
    tail,
    jetpackGroup,
    shieldMesh,
    auraRing,
    contactShadow,
    applyCustomization,
    updateAnimation,
  };
}
