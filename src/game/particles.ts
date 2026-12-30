import * as THREE from 'three';

interface ParticleSlot {
  active: boolean;
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  life: number;
  maxLife: number;
  size: number;
  gravity: number;
  color: THREE.Color;
}

export interface ParticleSystem {
  mesh: THREE.InstancedMesh;
  emitBurst: (
    x: number,
    y: number,
    z: number,
    count: number,
    colorHex: number,
    speed: number,
    size: number,
    gravity?: number,
    maxLife?: number,
  ) => void;
  emitRain: (playerX: number, count: number) => void;
  update: (dt: number, forwardSpeed: number) => void;
  clear: () => void;
  dispose: () => void;
}

const MAX_PARTICLES = 240;

const _dummyPos = new THREE.Vector3();
const _dummyQuat = new THREE.Quaternion();
const _dummyScale = new THREE.Vector3();
const _dummyMat = new THREE.Matrix4();

export function createPooledParticleSystem(): ParticleSystem {
  const geo = new THREE.BoxGeometry(1, 1, 1);
  const mat = new THREE.MeshBasicMaterial({
    color: 0xffffff,
    transparent: true,
    opacity: 0.88,
  });

  const mesh = new THREE.InstancedMesh(geo, mat, MAX_PARTICLES);
  mesh.frustumCulled = false;

  const pool: ParticleSlot[] = [];
  for (let i = 0; i < MAX_PARTICLES; i++) {
    pool.push({
      active: false,
      x: 0,
      y: -999,
      z: 0,
      vx: 0,
      vy: 0,
      vz: 0,
      life: 0,
      maxLife: 1,
      size: 0.1,
      gravity: 9.8,
      color: new THREE.Color(0xffffff),
    });
    _dummyMat.makeScale(0, 0, 0);
    mesh.setMatrixAt(i, _dummyMat);
    mesh.setColorAt(i, pool[i].color);
  }
  mesh.instanceMatrix.needsUpdate = true;
  if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;

  let cursor = 0;

  const alloc = (): ParticleSlot => {
    const slot = pool[cursor];
    cursor = (cursor + 1) % MAX_PARTICLES;
    return slot;
  };

  const emitBurst = (
    x: number,
    y: number,
    z: number,
    count: number,
    colorHex: number,
    speed: number,
    size: number,
    gravity = 12,
    maxLife = 0.55,
  ) => {
    for (let i = 0; i < count; i++) {
      const p = alloc();
      const angle = Math.random() * Math.PI * 2;
      const spd = speed * (0.45 + Math.random() * 0.7);
      p.active = true;
      p.x = x + (Math.random() - 0.5) * 0.35;
      p.y = y + Math.random() * 0.25;
      p.z = z + (Math.random() - 0.5) * 0.35;
      p.vx = Math.cos(angle) * spd;
      p.vy = Math.abs(Math.sin(angle)) * spd + speed * 0.35;
      p.vz = (Math.random() - 0.3) * spd;
      p.life = maxLife * (0.65 + Math.random() * 0.5);
      p.maxLife = p.life;
      p.size = size * (0.75 + Math.random() * 0.5);
      p.gravity = gravity;
      p.color.setHex(colorHex);
    }
  };

  const emitRain = (playerX: number, count: number) => {
    for (let i = 0; i < count; i++) {
      const p = alloc();
      p.active = true;
      p.x = playerX + (Math.random() - 0.5) * 24;
      p.y = 10 + Math.random() * 8;
      p.z = -5 - Math.random() * 38;
      p.vx = -0.8;
      p.vy = -28;
      p.vz = 6;
      p.life = 0.55;
      p.maxLife = 0.55;
      p.size = 0.08;
      p.gravity = 0;
      p.color.setHex(0xb8dcf5);
    }
  };

  const update = (dt: number, forwardSpeed: number) => {
    const cdt = Math.min(dt, 0.05);
    let dirty = false;

    for (let i = 0; i < MAX_PARTICLES; i++) {
      const p = pool[i];
      if (!p.active) continue;
      dirty = true;
      p.life -= cdt;
      if (p.life <= 0 || p.y < -0.5) {
        p.active = false;
        _dummyMat.makeScale(0, 0, 0);
        mesh.setMatrixAt(i, _dummyMat);
        continue;
      }

      p.vy -= p.gravity * cdt;
      p.x += p.vx * cdt;
      p.y += p.vy * cdt;
      p.z += (p.vz + forwardSpeed * 0.45) * cdt;

      const t = Math.max(0.01, p.life / p.maxLife);
      _dummyPos.set(p.x, p.y, p.z);
      if (p.gravity === 0 && p.vy < -15) {
        // Rain streak elongated vertically
        _dummyScale.set(0.04, 0.95, 0.04);
      } else {
        const s = p.size * t;
        _dummyScale.set(s, s, s);
      }
      _dummyMat.compose(_dummyPos, _dummyQuat, _dummyScale);
      mesh.setMatrixAt(i, _dummyMat);
      mesh.setColorAt(i, p.color);
    }

    if (dirty) {
      mesh.instanceMatrix.needsUpdate = true;
      if (mesh.instanceColor) mesh.instanceColor.needsUpdate = true;
    }
  };

  const clear = () => {
    for (let i = 0; i < MAX_PARTICLES; i++) {
      pool[i].active = false;
      _dummyMat.makeScale(0, 0, 0);
      mesh.setMatrixAt(i, _dummyMat);
    }
    mesh.instanceMatrix.needsUpdate = true;
  };

  const dispose = () => {
    geo.dispose();
    mat.dispose();
  };

  return { mesh, emitBurst, emitRain, update, clear, dispose };
}
