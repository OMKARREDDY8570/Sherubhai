import * as THREE from 'three';

export interface ProceduralTexturePack {
  roadAlbedo: THREE.CanvasTexture;
  roadRoughness: THREE.CanvasTexture;
  roadBump: THREE.CanvasTexture;
  furBump: THREE.CanvasTexture;
  contactShadow: THREE.CanvasTexture;
  buildingFacade: THREE.CanvasTexture;
  bazaarSign: THREE.CanvasTexture;
  dispose: () => void;
}

export function createProceduralTextures(maxAnisotropy: number): ProceduralTexturePack {
  const aniso = Math.max(1, Math.min(8, maxAnisotropy));

  // 1. Indian Highway Asphalt Albedo (3 lanes + yellow edge lines + dashed white lane dividers)
  const roadCanvas = document.createElement('canvas');
  roadCanvas.width = 512;
  roadCanvas.height = 512;
  const rctx = roadCanvas.getContext('2d')!;
  rctx.fillStyle = '#25262b';
  rctx.fillRect(0, 0, 512, 512);

  // Subtle asphalt aggregate grain
  for (let i = 0; i < 6500; i++) {
    const x = (i * 73) % 512;
    const y = (i * 197 + Math.floor(i / 7) * 13) % 512;
    const v = 30 + ((i * 29) % 24);
    rctx.fillStyle = `rgb(${v},${v},${v + 3})`;
    rctx.fillRect(x, y, 2, 2);
  }

  // Subtle tire wear tracks in the 3 lanes
  rctx.fillStyle = 'rgba(15, 16, 20, 0.34)';
  [92, 256, 420].forEach((cx) => {
    rctx.fillRect(cx - 28, 0, 14, 512);
    rctx.fillRect(cx + 14, 0, 14, 512);
  });

  // Outer golden-yellow Indian road shoulders
  rctx.fillStyle = '#e5b23a';
  rctx.fillRect(14, 0, 8, 512);
  rctx.fillRect(490, 0, 8, 512);

  // Red-and-white curb stripes on outer edges
  for (let y = 0; y < 512; y += 64) {
    rctx.fillStyle = (y / 64) % 2 === 0 ? '#d93829' : '#f2ede4';
    rctx.fillRect(0, y, 12, 64);
    rctx.fillRect(500, y, 12, 64);
  }

  // Dashed lane separators (dividing 3 lanes cleanly)
  rctx.fillStyle = '#efe9dc';
  for (let y = 16; y < 512; y += 96) {
    rctx.fillRect(174, y, 7, 52);
    rctx.fillRect(331, y, 7, 52);
  }

  const roadAlbedo = new THREE.CanvasTexture(roadCanvas);
  roadAlbedo.colorSpace = THREE.SRGBColorSpace;
  roadAlbedo.wrapS = THREE.RepeatWrapping;
  roadAlbedo.wrapT = THREE.RepeatWrapping;
  roadAlbedo.repeat.set(1, 14);
  roadAlbedo.anisotropy = aniso;

  // 2. Road Roughness Map (slightly smoother in wheel tracks, rougher on shoulders)
  const roughCanvas = document.createElement('canvas');
  roughCanvas.width = 256;
  roughCanvas.height = 256;
  const gctx = roughCanvas.getContext('2d')!;
  gctx.fillStyle = '#c8c8c8';
  gctx.fillRect(0, 0, 256, 256);
  gctx.fillStyle = '#8e8e8e';
  [46, 128, 210].forEach((cx) => {
    gctx.fillRect(cx - 16, 0, 32, 256);
  });
  for (let i = 0; i < 1800; i++) {
    const x = (i * 59) % 256;
    const y = (i * 113) % 256;
    const v = 140 + ((i * 31) % 70);
    gctx.fillStyle = `rgb(${v},${v},${v})`;
    gctx.fillRect(x, y, 2, 3);
  }
  const roadRoughness = new THREE.CanvasTexture(roughCanvas);
  roadRoughness.wrapS = THREE.RepeatWrapping;
  roadRoughness.wrapT = THREE.RepeatWrapping;
  roadRoughness.repeat.set(1, 14);

  // 3. Road Micro-Bump Map
  const bumpCanvas = document.createElement('canvas');
  bumpCanvas.width = 256;
  bumpCanvas.height = 256;
  const bctx = bumpCanvas.getContext('2d')!;
  bctx.fillStyle = '#808080';
  bctx.fillRect(0, 0, 256, 256);
  for (let i = 0; i < 3200; i++) {
    const x = (i * 41) % 256;
    const y = (i * 89) % 256;
    const v = 96 + ((i * 19) % 64);
    bctx.fillStyle = `rgb(${v},${v},${v})`;
    bctx.fillRect(x, y, 2, 2);
  }
  const roadBump = new THREE.CanvasTexture(bumpCanvas);
  roadBump.wrapS = THREE.RepeatWrapping;
  roadBump.wrapT = THREE.RepeatWrapping;
  roadBump.repeat.set(2, 24);

  // 4. Lion Fur Micro-Bump Texture
  const furCanvas = document.createElement('canvas');
  furCanvas.width = 128;
  furCanvas.height = 128;
  const fctx = furCanvas.getContext('2d')!;
  fctx.fillStyle = '#808080';
  fctx.fillRect(0, 0, 128, 128);
  for (let i = 0; i < 900; i++) {
    const x = (i * 37) % 128;
    const y = (i * 71) % 128;
    const v = 100 + ((i * 23) % 90);
    fctx.strokeStyle = `rgb(${v},${v},${v})`;
    fctx.lineWidth = 1;
    fctx.beginPath();
    fctx.moveTo(x, y);
    fctx.lineTo(x + ((i % 3) - 1), y + 6);
    fctx.stroke();
  }
  const furBump = new THREE.CanvasTexture(furCanvas);
  furBump.wrapS = THREE.RepeatWrapping;
  furBump.wrapT = THREE.RepeatWrapping;
  furBump.repeat.set(3, 3);

  // 5. Soft Radial Contact Shadow Disc
  const shadowCanvas = document.createElement('canvas');
  shadowCanvas.width = 128;
  shadowCanvas.height = 128;
  const sctx = shadowCanvas.getContext('2d')!;
  const grad = sctx.createRadialGradient(64, 64, 10, 64, 64, 62);
  grad.addColorStop(0, 'rgba(6, 5, 4, 0.72)');
  grad.addColorStop(0.55, 'rgba(6, 5, 4, 0.36)');
  grad.addColorStop(1, 'rgba(6, 5, 4, 0)');
  sctx.fillStyle = grad;
  sctx.fillRect(0, 0, 128, 128);
  const contactShadow = new THREE.CanvasTexture(shadowCanvas);

  // 6. Luxury Mumbai Tower / Building Window Facade
  const bldCanvas = document.createElement('canvas');
  bldCanvas.width = 256;
  bldCanvas.height = 512;
  const wctx = bldCanvas.getContext('2d')!;
  wctx.fillStyle = '#2d303c';
  wctx.fillRect(0, 0, 256, 512);
  // Vertical architectural mullions
  wctx.fillStyle = '#3b3e4c';
  for (let x = 0; x < 256; x += 32) {
    wctx.fillRect(x, 0, 4, 512);
  }
  // Lit luxury apartment / hotel windows
  for (let row = 0; row < 20; row++) {
    for (let col = 0; col < 8; col++) {
      const lit = (row * 17 + col * 31) % 5 !== 0;
      const warm = (row + col) % 3 !== 0;
      wctx.fillStyle = lit ? (warm ? '#f8d288' : '#b7dbf7') : '#1c202a';
      wctx.fillRect(col * 32 + 7, row * 25 + 6, 20, 14);
    }
  }
  const buildingFacade = new THREE.CanvasTexture(bldCanvas);
  buildingFacade.colorSpace = THREE.SRGBColorSpace;
  buildingFacade.wrapS = THREE.RepeatWrapping;
  buildingFacade.wrapT = THREE.RepeatWrapping;
  buildingFacade.anisotropy = aniso;

  // 7. Indian Bazaar Illuminated Shop Signboard
  const signCanvas = document.createElement('canvas');
  signCanvas.width = 256;
  signCanvas.height = 96;
  const snctx = signCanvas.getContext('2d')!;
  snctx.fillStyle = '#8f1d24';
  snctx.fillRect(0, 0, 256, 96);
  snctx.strokeStyle = '#f5c249';
  snctx.lineWidth = 6;
  snctx.strokeRect(6, 6, 244, 84);
  snctx.fillStyle = '#ffdf85';
  snctx.font = 'bold 28px sans-serif';
  snctx.textAlign = 'center';
  snctx.textBaseline = 'middle';
  snctx.fillText('ROYAL CHAI & GOLD', 128, 36);
  snctx.fillStyle = '#ffffff';
  snctx.font = 'bold 16px sans-serif';
  snctx.fillText('MUMBAI  •  JAIPUR  •  VIP', 128, 68);
  const bazaarSign = new THREE.CanvasTexture(signCanvas);
  bazaarSign.colorSpace = THREE.SRGBColorSpace;
  bazaarSign.anisotropy = aniso;

  return {
    roadAlbedo,
    roadRoughness,
    roadBump,
    furBump,
    contactShadow,
    buildingFacade,
    bazaarSign,
    dispose: () => {
      roadAlbedo.dispose();
      roadRoughness.dispose();
      roadBump.dispose();
      furBump.dispose();
      contactShadow.dispose();
      buildingFacade.dispose();
      bazaarSign.dispose();
    },
  };
}
