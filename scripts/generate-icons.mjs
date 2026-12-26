#!/usr/bin/env node
/**
 * Zero-dependency PNG App Icon generator for Artix Mobile Launcher (iOS & Desktop).
 * Renders a crisp Obsidian + Artix Crimson/Gold Dragon Crest icon at 1024x1024
 * and downsamples cleanly with area averaging into every Apple iOS & AIR icon size.
 */
import fs from 'node:fs';
import path from 'node:path';
import zlib from 'node:zlib';

const SIZES = [
  16, 29, 32, 36, 40, 48, 50, 57, 58, 60,
  72, 76, 80, 87, 96, 100, 114, 120, 128,
  144, 152, 167, 180, 192, 1024
];

const outDir = path.resolve(process.argv[2] || 'assets/icons');
fs.mkdirSync(outDir, { recursive: true });

// CRC32 table for PNG chunks
const crcTable = new Uint32Array(256);
for (let n = 0; n < 256; n++) {
  let c = n;
  for (let k = 0; k < 8; k++) {
    c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
  }
  crcTable[n] = c >>> 0;
}

function crc32(buf) {
  let c = 0xffffffff;
  for (let i = 0; i < buf.length; i++) {
    c = crcTable[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  }
  return (c ^ 0xffffffff) >>> 0;
}

function pngChunk(type, data) {
  const typeBuf = Buffer.from(type, 'ascii');
  const lenBuf = Buffer.alloc(4);
  lenBuf.writeUInt32BE(data.length, 0);
  const crcBuf = Buffer.alloc(4);
  crcBuf.writeUInt32BE(crc32(Buffer.concat([typeBuf, data])), 0);
  return Buffer.concat([lenBuf, typeBuf, data, crcBuf]);
}

function encodePNG(width, height, rgba) {
  const sig = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(width, 0);
  ihdr.writeUInt32BE(height, 4);
  ihdr[8] = 8; // bit depth
  ihdr[9] = 6; // RGBA
  ihdr[10] = 0;
  ihdr[11] = 0;
  ihdr[12] = 0;

  const stride = width * 4;
  const raw = Buffer.alloc((stride + 1) * height);
  for (let y = 0; y < height; y++) {
    raw[y * (stride + 1)] = 0; // filter None
    rgba.copy(raw, y * (stride + 1) + 1, y * stride, (y + 1) * stride);
  }

  const idat = zlib.deflateSync(raw, { level: 9 });
  return Buffer.concat([
    sig,
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', idat),
    pngChunk('IEND', Buffer.alloc(0)),
  ]);
}

function pointInPoly(px, py, poly) {
  let inside = false;
  for (let i = 0, j = poly.length - 1; i < poly.length; j = i++) {
    const xi = poly[i][0], yi = poly[i][1];
    const xj = poly[j][0], yj = poly[j][1];
    const intersect = ((yi > py) !== (yj > py)) &&
      (px < ((xj - xi) * (py - yi)) / (yj - yi + 1e-12) + xi);
    if (intersect) inside = !inside;
  }
  return inside;
}

function distToSeg(px, py, ax, ay, bx, by) {
  const vx = bx - ax, vy = by - ay;
  const wx = px - ax, wy = py - ay;
  const c1 = vx * wx + vy * wy;
  if (c1 <= 0) return Math.hypot(px - ax, py - ay);
  const c2 = vx * vx + vy * vy;
  if (c2 <= c1) return Math.hypot(px - bx, py - by);
  const b = c1 / c2;
  return Math.hypot(px - (ax + b * vx), py - (ay + b * vy));
}

function distToPolyBorder(px, py, poly) {
  let minD = Infinity;
  for (let i = 0; i < poly.length; i++) {
    const a = poly[i];
    const b = poly[(i + 1) % poly.length];
    const d = distToSeg(px, py, a[0], a[1], b[0], b[1]);
    if (d < minD) minD = d;
  }
  return minD;
}

function clamp(v, lo = 0, hi = 255) {
  return v < lo ? lo : v > hi ? hi : v;
}

function lerp(a, b, t) {
  return a + (b - a) * t;
}

function smoothstep(edge0, edge1, x) {
  const t = Math.max(0, Math.min(1, (x - edge0) / (edge1 - edge0)));
  return t * t * (3 - 2 * t);
}

// Render master 1024x1024 icon (Apple requires opaque icons without alpha holes on 1024x1024)
const MASTER = 1024;
const masterBuf = Buffer.alloc(MASTER * MASTER * 4);

const shieldOuter = [
  [0.50, 0.12],
  [0.83, 0.24],
  [0.77, 0.67],
  [0.50, 0.89],
  [0.23, 0.67],
  [0.17, 0.24],
];

const shieldInner = [
  [0.50, 0.165],
  [0.785, 0.268],
  [0.732, 0.648],
  [0.50, 0.84],
  [0.268, 0.648],
  [0.215, 0.268],
];

const bladeA = [
  [0.50, 0.25],
  [0.69, 0.72],
  [0.585, 0.72],
  [0.542, 0.595],
  [0.458, 0.595],
  [0.415, 0.72],
  [0.31, 0.72],
];

const centerGem = [
  [0.50, 0.385],
  [0.552, 0.515],
  [0.50, 0.562],
  [0.448, 0.515],
];

const crossbar = [
  [0.38, 0.545],
  [0.62, 0.545],
  [0.60, 0.595],
  [0.40, 0.595],
];

console.log('Rendering 1024x1024 master icon...');

for (let y = 0; y < MASTER; y++) {
  const ny = (y + 0.5) / MASTER;
  for (let x = 0; x < MASTER; x++) {
    const nx = (x + 0.5) / MASTER;

    // Deep obsidian radial + vertical gradient with subtle crimson aura
    const dx = nx - 0.5;
    const dy = ny - 0.44;
    const dist = Math.hypot(dx, dy);
    const glow = Math.exp(-dist * dist * 5.2);

    let r = lerp(11, 28, 1 - ny) + glow * 88;
    let g = lerp(15, 22, 1 - ny) + glow * 16;
    let b = lerp(24, 38, 1 - ny) + glow * 18;

    // Subtle concentric energy rings in background
    const ring = Math.abs(dist - 0.39);
    if (ring < 0.004) {
      const a = (1 - ring / 0.004) * 0.28;
      r = lerp(r, 245, a);
      g = lerp(g, 176, a);
      b = lerp(b, 65, a);
    }

    // Gold shield outer rim
    const inOuter = pointInPoly(nx, ny, shieldOuter);
    const inInner = pointInPoly(nx, ny, shieldInner);
    if (inOuter) {
      const dEdge = distToPolyBorder(nx, ny, shieldOuter);
      const aa = smoothstep(0.0, 0.0025, dEdge);
      const goldGrad = 1 - (ny - 0.12) / 0.77;
      const gr = lerp(196, 252, goldGrad);
      const gg = lerp(124, 206, goldGrad);
      const gb = lerp(32, 92, goldGrad);
      r = lerp(r, gr, aa);
      g = lerp(g, gg, aa);
      b = lerp(b, gb, aa);
    }

    // Crimson faceted shield interior
    if (inInner) {
      const dEdge = distToPolyBorder(nx, ny, shieldInner);
      const aa = smoothstep(0.0, 0.0025, dEdge);
      const rightFacet = nx > 0.5 ? 0.84 : 1.0;
      const topSheen = Math.max(0, 1 - (ny - 0.16) * 2.2) * 34;
      const cr = (lerp(130, 226, 1 - ny) + topSheen) * rightFacet;
      const cg = (lerp(18, 54, 1 - ny) + topSheen * 0.4) * rightFacet;
      const cb = (lerp(20, 42, 1 - ny) + topSheen * 0.3) * rightFacet;
      r = lerp(r, cr, aa);
      g = lerp(g, cg, aa);
      b = lerp(b, cb, aa);
    }

    // Metallic silver-white 'A' crest
    if (pointInPoly(nx, ny, bladeA) || pointInPoly(nx, ny, crossbar)) {
      const rightShade = nx > 0.5 ? 0.88 : 1.0;
      const sheen = lerp(215, 255, 1 - Math.abs(ny - 0.42) * 1.4);
      r = sheen * rightShade;
      g = (sheen - 3) * rightShade;
      b = (sheen + 4) * rightShade;
    }

    // Inner blazing gold diamond gem
    if (pointInPoly(nx, ny, centerGem)) {
      const top = ny < 0.51 ? 1.0 : 0.78;
      r = 255 * top;
      g = 196 * top;
      b = 58 * top;
    }

    const idx = (y * MASTER + x) * 4;
    masterBuf[idx] = clamp(Math.round(r));
    masterBuf[idx + 1] = clamp(Math.round(g));
    masterBuf[idx + 2] = clamp(Math.round(b));
    masterBuf[idx + 3] = 255;
  }
}

function downsample(srcBuf, srcSize, dstSize) {
  if (dstSize === srcSize) return srcBuf;
  const dst = Buffer.alloc(dstSize * dstSize * 4);
  const ratio = srcSize / dstSize;
  for (let dy = 0; dy < dstSize; dy++) {
    const sy0 = Math.floor(dy * ratio);
    const sy1 = Math.min(srcSize, Math.ceil((dy + 1) * ratio));
    for (let dx = 0; dx < dstSize; dx++) {
      const sx0 = Math.floor(dx * ratio);
      const sx1 = Math.min(srcSize, Math.ceil((dx + 1) * ratio));
      let r = 0, g = 0, b = 0, a = 0, count = 0;
      for (let sy = sy0; sy < sy1; sy++) {
        for (let sx = sx0; sx < sx1; sx++) {
          const si = (sy * srcSize + sx) * 4;
          r += srcBuf[si];
          g += srcBuf[si + 1];
          b += srcBuf[si + 2];
          a += srcBuf[si + 3];
          count++;
        }
      }
      const di = (dy * dstSize + dx) * 4;
      dst[di] = Math.round(r / count);
      dst[di + 1] = Math.round(g / count);
      dst[di + 2] = Math.round(b / count);
      dst[di + 3] = Math.round(a / count);
    }
  }
  return dst;
}

for (const size of SIZES) {
  const rgba = downsample(masterBuf, MASTER, size);
  const png = encodePNG(size, size, rgba);
  fs.writeFileSync(path.join(outDir, `icon-${size}.png`), png);
}

console.log(`Generated ${SIZES.length} PNG icons in ${outDir}`);
