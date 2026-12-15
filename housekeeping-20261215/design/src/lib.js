// Ful game — handmade low-poly scene library (three.js r170)
import * as THREE from './three.module.js';

export const C = {
  asphalt:'#8C7E70', asphaltDark:'#7A6D61', slab:'#A3947F', curb:'#C9B79A',
  ochre:'#C9A063', ochreLight:'#D8B67C', rose:'#B97A66', blue:'#7E9AA3', cream:'#E6D6B4',
  tileWhite:'#E9E2D0', tileGreen:'#3E7566', tileBlue:'#3C6C8C', tileRed:'#9E4A3A',
  cartTeal:'#2E7A74', cartTealDark:'#215C58', cartCream:'#EFE2C4', cartRed:'#B8402F', wood:'#8A5A34', woodDark:'#5E3C22',
  steel:'#9AA1A3', steelDark:'#5E676B', copper:'#B5703A', copperDark:'#8A4F26', copperLight:'#D08F55',
  iron:'#3A3633',
  stoolRed:'#C8402F', stoolBlue:'#2F6FA8', stoolGreen:'#3E8C55', stoolYellow:'#E0B23A',
  bulb:'#FFD98A', wire:'#2E2A27', sack:'#C7B08A', sackDark:'#A8916C',
  leaf:'#4F7F3E', leafLight:'#6E9C4E', potClay:'#A8593A',
  bread:'#D9A75E', breadTop:'#E8BF78', breadEdge:'#B7833F', ful:'#7A5230', tameya:'#6B7A2E', tameyaDark:'#4F5C22', chickpea:'#E9D29A',
  tomato:'#C8402F',
  note:'#C9B77A', noteBand:'#8E6A3C', noteGreen:'#6F8F5A',
  skin:'#B97E52', skinLight:'#C99066', skinDark:'#8E5A38', hair:'#241C18',
  galabeya:'#EFE8D8', apron:'#2C4A6E', apronDark:'#203754', taqeya:'#F4EFE2',
  shirt:'#DCE6EA', trouser:'#3B4350', tie:'#8E2F2A', shoe:'#3A2A22',
  schoolShirt:'#E8E2D0', schoolShorts:'#3A4A6A', backpack:'#C8402F',
};

const matCache = new Map();
export function mat(color, o = {}) {
  const key = color + JSON.stringify(o);
  if (!matCache.has(key)) matCache.set(key, new THREE.MeshStandardMaterial({ color, flatShading: true, roughness: o.rough ?? 0.88, metalness: o.metal ?? 0, ...(o.emissive ? { emissive: o.emissive, emissiveIntensity: o.ei ?? 1 } : {}), ...(o.transparent ? { transparent: true, opacity: o.opacity } : {}), ...(o.side ? { side: o.side } : {}) }));
  return matCache.get(key);
}
function fin(m) { m.castShadow = true; m.receiveShadow = true; return m; }
export function box(w, h, d, color, o = {}) { const m = fin(new THREE.Mesh(new THREE.BoxGeometry(w, h, d), mat(color, o))); m.position.y = h / 2; return m; }
export function cyl(rt, rb, h, seg, color, o = {}) { const m = fin(new THREE.Mesh(new THREE.CylinderGeometry(rt, rb, h, seg), mat(color, o))); m.position.y = h / 2; return m; }
export function sph(r, color, seg = 8, o = {}) { return fin(new THREE.Mesh(new THREE.SphereGeometry(r, seg, Math.max(4, Math.round(seg / 2))), mat(color, o))); }
export function grp(parent, x = 0, y = 0, z = 0, ry = 0) { const g = new THREE.Group(); g.position.set(x, y, z); g.rotation.y = ry; if (parent) parent.add(g); return g; }
export function lathe(points, seg, color, o = {}) {
  const pts = points.map(p => new THREE.Vector2(p[0], p[1]));
  return fin(new THREE.Mesh(new THREE.LatheGeometry(pts, seg), mat(color, o)));
}
export function mulberry(seed) { let a = seed >>> 0; return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; }; }

export async function loadFonts() {
  await Promise.all([
    document.fonts.load('80px Lalezar'), document.fonts.load('700 40px Cairo'),
    document.fonts.load('600 40px "IBM Plex Sans Arabic"'),
  ]).catch(() => {});
  await document.fonts.ready;
}
function canvasTex(w, h, draw) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); draw(g, w, h);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
}
export function signTexture({ text, sub = '', bg = '#1F4F4C', fg = '#F2D27A', border = '#E9D9B0', font = 'Lalezar', wear = true, size = 0.62 }) {
  return canvasTex(1024, 320, (g, w, h) => {
    g.fillStyle = bg; g.fillRect(0, 0, w, h);
    g.strokeStyle = border; g.lineWidth = 14; g.strokeRect(22, 22, w - 44, h - 44);
    g.lineWidth = 4; g.strokeRect(44, 44, w - 88, h - 88);
    g.direction = 'rtl'; g.textAlign = 'center'; g.textBaseline = 'middle';
    g.fillStyle = fg; g.font = Math.round(h * (sub ? size * 0.86 : size)) + 'px ' + font;
    g.fillText(text, w / 2, sub ? h * 0.42 : h * 0.52);
    if (sub) { g.font = '600 ' + Math.round(h * 0.17) + 'px "IBM Plex Sans Arabic"'; g.fillStyle = border; g.fillText(sub, w / 2, h * 0.78); }
    if (wear) {
      const rnd = mulberry(7);
      for (let i = 0; i < 90; i++) { g.fillStyle = 'rgba(40,30,20,0.18)'; const x = rnd() * w, y = rnd() * h, r = 1 + rnd() * 3; g.fillRect(x, y, r * 2.2, r); }
      for (let i = 0; i < 6; i++) { g.fillStyle = 'rgba(230,220,200,0.35)'; g.beginPath(); g.arc(30 + rnd() * (w - 60), rnd() < .5 ? 32 : h - 32, 5, 0, 7); g.fill(); }
    }
  });
}
export function tileTexture({ a = C.tileWhite, b = C.tileGreen, c = C.tileBlue, n = 8, grout = '#B9AE98' } = {}) {
  return canvasTex(512, 512, (g, w, h) => {
    g.fillStyle = grout; g.fillRect(0, 0, w, h);
    const s = w / n;
    for (let i = 0; i < n; i++) for (let j = 0; j < n; j++) {
      const k = (i + j) % 2; g.fillStyle = k ? a : ((i % 4 === 0 && j % 4 === 2) ? c : b);
      g.fillRect(i * s + 3, j * s + 3, s - 6, s - 6);
    }
  });
}
export function pavingTexture({ base = C.asphalt, line = '#6F6257', n = 6 } = {}) {
  return canvasTex(512, 512, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    g.strokeStyle = line; g.lineWidth = 4; const s = w / n;
    for (let j = 0; j <= n; j++) { g.beginPath(); g.moveTo(0, j * s); g.lineTo(w, j * s); g.stroke(); }
    for (let j = 0; j < n; j++) for (let i = 0; i <= n; i++) { const x = i * s + (j % 2) * s / 2; g.beginPath(); g.moveTo(x, j * s); g.lineTo(x, (j + 1) * s); g.stroke(); }
    const rnd = mulberry(3); g.fillStyle = 'rgba(255,240,210,0.06)';
    for (let k = 0; k < 300; k++) g.fillRect(rnd() * w, rnd() * h, 3 + rnd() * 8, 2 + rnd() * 4);
  });
}
export function wallTexture({ base = C.ochre, patch = C.ochreLight, seed = 11 } = {}) {
  return canvasTex(512, 512, (g, w, h) => {
    g.fillStyle = base; g.fillRect(0, 0, w, h);
    const rnd = mulberry(seed);
    for (let k = 0; k < 26; k++) { g.fillStyle = patch; g.globalAlpha = 0.18 + rnd() * 0.25; const x = rnd() * w, y = rnd() * h, ww = 30 + rnd() * 120, hh = 20 + rnd() * 80; g.beginPath(); g.moveTo(x, y); g.lineTo(x + ww, y + rnd() * 10); g.lineTo(x + ww - rnd() * 20, y + hh); g.lineTo(x + rnd() * 20, y + hh - rnd() * 8); g.closePath(); g.fill(); }
    g.globalAlpha = 1;
    g.fillStyle = 'rgba(60,40,25,0.07)'; for (let k = 0; k < 400; k++) g.fillRect(rnd() * w, rnd() * h, 2 + rnd() * 3, 2);
  });
}
export function planeTex(w, d, tex, repeat = [1, 1]) {
  tex = tex.clone(); tex.wrapS = tex.wrapT = THREE.RepeatWrapping; tex.repeat.set(repeat[0], repeat[1]); tex.needsUpdate = true;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, d), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.95 }));
  m.rotation.x = -Math.PI / 2; m.receiveShadow = true; return m;
}
export function wallPlane(w, h, tex, repeat = [1, 1]) {
  tex = tex.clone(); tex.wrapS = tex.wrapT = THREE.RepeatWrapping; tex.repeat.set(repeat[0], repeat[1]); tex.needsUpdate = true;
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.95 }));
  m.receiveShadow = true; return m;
}
export function texPlane(w, h, tex, o = {}) {
  tex = tex.clone(); tex.needsUpdate = true; // no flip: canvas text is already correct
  const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshStandardMaterial({ map: tex, roughness: 0.7, metalness: o.metal ?? 0.1, side: THREE.DoubleSide }));
  m.castShadow = true; m.receiveShadow = true; return m;
}

// ---------- props ----------
export function qidra(scale = 1) {
  const g = new THREE.Group();
  const body = lathe([[0, 0], [0.34, 0], [0.46, 0.08], [0.52, 0.26], [0.50, 0.46], [0.40, 0.62], [0.33, 0.70], [0.35, 0.76], [0.30, 0.78]], 12, C.copper, { metal: 0.35, rough: 0.55 });
  g.add(body);
  const lid = lathe([[0, 0.98], [0.10, 0.96], [0.24, 0.90], [0.34, 0.82], [0.36, 0.78], [0.30, 0.78]], 12, C.copperLight, { metal: 0.35, rough: 0.5 });
  g.add(lid);
  const knob = sph(0.06, C.woodDark, 6); knob.position.y = 1.0; g.add(knob);
  for (const s of [-1, 1]) { const h = new THREE.Mesh(new THREE.TorusGeometry(0.09, 0.025, 5, 8, Math.PI), mat(C.copperDark, { metal: 0.4 })); h.position.set(s * 0.52, 0.42, 0); h.rotation.z = s > 0 ? -Math.PI / 2 : Math.PI / 2; h.castShadow = true; g.add(h); }
  g.scale.setScalar(scale); return g;
}
export function pan(scale = 1) {
  const g = new THREE.Group();
  const p = lathe([[0, 0], [0.42, 0], [0.50, 0.05], [0.54, 0.16], [0.50, 0.16], [0.46, 0.05], [0, 0.04]], 12, C.iron, { metal: 0.3, rough: 0.6 });
  g.add(p);
  const oil = cyl(0.45, 0.45, 0.02, 12, '#5A3A18', { rough: 0.3 }); oil.position.y = 0.05; g.add(oil);
  for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2 + 0.3; const t = cyl(0.09, 0.1, 0.05, 7, C.tameya); t.position.set(Math.cos(a) * 0.25, 0.06, Math.sin(a) * 0.25); g.add(t); }
  const h = box(0.06, 0.05, 0.55, C.woodDark); h.position.set(0, 0.12, -0.78); g.add(h);
  g.scale.setScalar(scale); return g;
}
export function sandwich(kind = 'ful', scale = 1) { // baladi bread, split, with filling peeking out
  const g = new THREE.Group();
  const b = cyl(0.29, 0.30, 0.07, 10, C.breadEdge); g.add(b);
  const fill = cyl(0.305, 0.305, 0.035, 10, kind === 'ful' ? C.ful : C.tameyaDark); fill.position.y = 0.06; g.add(fill);
  const top = cyl(0.25, 0.295, 0.06, 10, C.bread); top.position.y = 0.095; g.add(top);
  const dome = cyl(0.17, 0.25, 0.035, 10, C.breadTop); dome.position.y = 0.155; g.add(dome);
  if (kind === 'ful') { for (let i = 0; i < 3; i++) { const a = i * 2.1 + 0.5; const t = sph(0.025, C.tomato, 5); t.position.set(Math.cos(a) * 0.3, 0.078, Math.sin(a) * 0.3); g.add(t); } }
  else { for (let i = 0; i < 2; i++) { const a = i * 3.1 + 1.2; const t = sph(0.035, C.tameya, 6); t.scale.y = 0.5; t.position.set(Math.cos(a) * 0.3, 0.078, Math.sin(a) * 0.3); g.add(t); } }
  g.scale.setScalar(scale); return g;
}
export function sandwichTower(n, kinds = null) {
  const g = new THREE.Group();
  for (let i = 0; i < n; i++) { const s = sandwich(kinds ? kinds[i % kinds.length] : (i % 3 === 2 ? 'tameya' : 'ful')); s.position.y = i * 0.19; s.rotation.y = i * 0.55; s.position.x = Math.sin(i * 1.7) * 0.015; s.position.z = Math.cos(i * 1.3) * 0.015; g.add(s); }
  return g;
}
export function sack(color = C.sack, scale = 1) { // burlap sack of ful beans, tied at the neck
  const g = new THREE.Group();
  const body = sph(0.34, color, 8, { rough: 1 }); body.scale.set(1, 1.12, 0.92); body.position.y = 0.36; g.add(body);
  const neck = cyl(0.15, 0.1, 0.12, 8, color, { rough: 1 }); neck.position.y = 0.66; g.add(neck);
  const tie = cyl(0.12, 0.12, 0.04, 8, C.cartRed); tie.position.y = 0.64; g.add(tie);
  const lip = cyl(0.17, 0.12, 0.08, 8, color, { rough: 1 }); lip.position.y = 0.76; g.add(lip);
  g.scale.setScalar(scale); return g;
}
export function stool(color = C.stoolRed, scale = 1) {
  const g = new THREE.Group();
  const seat = cyl(0.22, 0.20, 0.06, 8, color, { rough: 0.6 }); seat.position.y = 0.40; g.add(seat);
  for (let i = 0; i < 4; i++) { const a = i / 4 * Math.PI * 2 + Math.PI / 4; const l = box(0.05, 0.40, 0.05, color, { rough: 0.6 }); l.position.set(Math.cos(a) * 0.17, 0, Math.sin(a) * 0.17); l.rotation.z = -Math.cos(a) * 0.12; l.rotation.x = Math.sin(a) * 0.12; g.add(l); }
  const ring = new THREE.Mesh(new THREE.TorusGeometry(0.17, 0.018, 4, 8), mat(color)); ring.rotation.x = Math.PI / 2; ring.position.y = 0.16; g.add(ring);
  g.scale.setScalar(scale); return g;
}
export function plasticTable(color = C.stoolBlue) {
  const g = new THREE.Group();
  const top = cyl(0.55, 0.55, 0.06, 8, color, { rough: 0.6 }); top.position.y = 0.72; g.add(top);
  const leg = cyl(0.06, 0.08, 0.72, 6, color); g.add(leg);
  const foot = cyl(0.3, 0.34, 0.05, 8, color); g.add(foot); return g;
}
export function crate() {
  const g = new THREE.Group(); g.add(box(0.6, 0.36, 0.42, C.wood));
  for (let i = 0; i < 3; i++) { const sl = box(0.62, 0.025, 0.44, C.woodDark); sl.position.y = 0.06 + i * 0.12; g.add(sl); }
  return g;
}
export function plant(scale = 1) {
  const g = new THREE.Group(); const p = cyl(0.22, 0.16, 0.3, 7, C.potClay); g.add(p);
  for (let i = 0; i < 5; i++) { const a = i / 5 * Math.PI * 2; const l = new THREE.Mesh(new THREE.ConeGeometry(0.14, 0.6, 5), mat(i % 2 ? C.leaf : C.leafLight)); l.position.set(Math.cos(a) * 0.12, 0.55, Math.sin(a) * 0.12); l.rotation.z = -Math.cos(a) * 0.35; l.rotation.x = Math.sin(a) * 0.35; l.castShadow = true; g.add(l); }
  g.scale.setScalar(scale); return g;
}
export function stringLights(p0, p1, sag = 0.6, n = 9, colors = [C.bulb, '#F2A65A', '#E86A5A', '#8FD0B0']) {
  const g = new THREE.Group();
  const curve = new THREE.QuadraticBezierCurve3(new THREE.Vector3(...p0), new THREE.Vector3((p0[0] + p1[0]) / 2, Math.min(p0[1], p1[1]) - sag, (p0[2] + p1[2]) / 2), new THREE.Vector3(...p1));
  const tube = new THREE.Mesh(new THREE.TubeGeometry(curve, 24, 0.015, 4), mat(C.wire)); g.add(tube);
  for (let i = 1; i < n; i++) { const t = i / n; const pt = curve.getPoint(t); const col = colors[i % colors.length];
    const b = sph(0.07, col, 6, { emissive: col, ei: 0.9 }); b.position.copy(pt).add(new THREE.Vector3(0, -0.09, 0)); b.castShadow = false; g.add(b); }
  return g;
}
export function noteStack(layers = 3, scale = 1) {
  const g = new THREE.Group();
  for (let i = 0; i < layers; i++) {
    const n = box(0.62, 0.07, 0.32, i % 2 ? C.note : '#D6C68C'); n.position.y = i * 0.075; n.rotation.y = (i % 2 ? 0.08 : -0.06); g.add(n);
    const band = box(0.14, 0.075, 0.335, C.noteBand); band.position.y = i * 0.075; band.rotation.y = n.rotation.y; g.add(band);
  }
  g.scale.setScalar(scale); return g;
}
export function coinStack(n = 4) { const g = new THREE.Group(); for (let i = 0; i < n; i++) { const c = cyl(0.13, 0.13, 0.035, 10, i % 2 ? '#D9B04A' : '#C89A38', { metal: 0.5, rough: 0.45 }); c.position.y = i * 0.037; g.add(c); } return g; }

// ---------- characters ----------
function limb(len, r, color) { const g = new THREE.Group(); const m = cyl(r, r * 0.9, len, 6, color); m.position.y = -len; g.add(m); return g; }

export function person(kind = 'seller', o = {}) {
  const g = new THREE.Group();
  const walk = o.walk ?? 0;
  const P = {
    seller: { skin: C.skin, top: C.galabeya, legs: C.galabeya, h: 1.0, w: 0.46 },
    helper: { skin: C.skinDark, top: C.galabeya, legs: C.galabeya, h: 1.0, w: 0.46 },
    effendi: { skin: C.skinLight, top: C.shirt, legs: C.trouser, h: 1.0, w: 0.44 },
    kid: { skin: C.skin, top: C.schoolShirt, legs: C.schoolShorts, h: 0.76, w: 0.36 },
    grandma: { skin: C.skinLight, top: '#3A3340', legs: '#3A3340', h: 0.92, w: 0.52 },
  }[kind];
  const s = P.h;
  const hipY = 0.62 * s;
  const robed = (kind === 'seller' || kind === 'helper' || kind === 'grandma');
  for (const side of [-1, 1]) {
    const L = grp(g, side * 0.12 * s, hipY, 0); L.rotation.x = side * walk;
    if (kind === 'kid') { const sh = cyl(0.1, 0.095, 0.2 * s, 6, P.legs); sh.position.y = -0.22 * s; L.add(sh); const calf = cyl(0.065, 0.06, 0.34 * s, 6, P.skin); calf.position.y = -0.56 * s; L.add(calf); }
    else if (kind === 'effendi') { const lg = cyl(0.1, 0.085, hipY - 0.06, 6, P.legs); lg.position.y = -(hipY - 0.06); L.add(lg); }
    const shoe = box(0.14, 0.07, 0.24, kind === 'kid' ? '#E8E2D0' : robed && kind !== 'grandma' ? '#6B4A2E' : C.shoe); shoe.position.set(0, 0, 0.04); L.add(shoe);
  }
  const bodyG = grp(g, 0, hipY, 0);
  if (robed) {
    const robe = cyl(P.w * 0.56, P.w * 0.78, hipY + 0.02, 8, P.top); robe.position.y += -hipY + 0.04; bodyG.add(robe);
    if (kind === 'grandma') { const hem = cyl(P.w * 0.765, P.w * 0.79, 0.1, 8, '#2A2530'); hem.position.y += -hipY + 0.04; bodyG.add(hem); }
  } else if (kind === 'effendi') { const hips = box(P.w * 0.95, 0.18, P.w * 0.6, P.legs); hips.position.y = -0.12; bodyG.add(hips); }
  else { const hips = box(P.w * 0.95, 0.16, P.w * 0.62, P.legs); hips.position.y = -0.1; bodyG.add(hips); }
  const torsoH = 0.62 * s;
  const torso = cyl(P.w * 0.5, P.w * 0.56, torsoH, 8, P.top); bodyG.add(torso);
  const shoulders = sph(P.w * 0.5, P.top, 8); shoulders.scale.set(1.05, 0.55, 0.85); shoulders.position.y = torsoH - 0.02; bodyG.add(shoulders);
  if (kind === 'seller' || kind === 'helper') {
    const ac = kind === 'helper' ? '#7A3B2A' : C.apron;
    const ap = box(P.w * 0.78, torsoH * 0.9, 0.04, ac); ap.position.set(0, 0.04, P.w * 0.5); bodyG.add(ap);
    const skirt = cyl(P.w * 0.6, P.w * 0.8, 0.5 * s, 8, ac); skirt.position.set(0, -0.46 * s, 0.012); skirt.scale.z = 1.02; bodyG.add(skirt);
    const pocket = box(P.w * 0.3, 0.12 * s, 0.02, kind === 'helper' ? '#5E2C1F' : C.apronDark); pocket.position.set(0, -0.2 * s, P.w * 0.72); bodyG.add(pocket);
    const col = box(0.08, 0.14 * s, 0.03, C.skin); col.position.set(0, torsoH - 0.14 * s, P.w * 0.5); bodyG.add(col);
  }
  if (kind === 'effendi') {
    const tie = box(0.07, 0.36, 0.03, C.tie); tie.position.set(0, torsoH - 0.4, P.w * 0.52); bodyG.add(tie);
    const knot = box(0.1, 0.08, 0.035, C.tie); knot.position.set(0, torsoH - 0.05, P.w * 0.52); bodyG.add(knot);
    const belt = cyl(P.w * 0.565, P.w * 0.57, 0.06, 8, '#2A221C'); belt.position.y = 0.0; bodyG.add(belt);
  }
  if (kind === 'kid') { const collar = cyl(P.w * 0.42, P.w * 0.5, 0.06, 8, '#3A6EA5'); collar.position.y = torsoH - 0.04; bodyG.add(collar);
    const tie = box(0.05, 0.18, 0.03, '#C8402F'); tie.position.set(0, torsoH - 0.2, P.w * 0.52); bodyG.add(tie); }
  const armLen = 0.5 * s;
  for (const side of [-1, 1]) {
    const A = grp(bodyG, side * (P.w * 0.56), torsoH - 0.08, 0);
    const sleeve = limb(armLen * 0.55, 0.085 * s + 0.01, kind === 'effendi' ? C.shirt : P.top); A.add(sleeve);
    const fore = limb(armLen * 0.5, 0.065 * s + 0.005, kind === 'kid' ? P.skin : (kind === 'effendi' ? C.shirt : P.top)); fore.position.y = -armLen * 0.52; A.add(fore);
    const hand = sph(0.075 * s + 0.005, P.skin, 6); hand.position.y = -armLen * 1.02; A.add(hand);
    A.rotation.x = o.armsForward ? -1.2 : -side * walk * 0.8;
    A.rotation.z = side * (o.armsForward ? -0.3 : 0.12);
  }
  const headY = torsoH + 0.2 * s;
  const hr = 0.21 * s + 0.02;
  const head = sph(hr, P.skin, 8); head.scale.set(1, 1.08, 0.98); head.position.y = headY; bodyG.add(head);
  const nose = box(0.05, 0.07, 0.06, '#A86E46'); nose.position.set(0, headY - 0.03, hr * 0.95); bodyG.add(nose);
  for (const sd of [-1, 1]) { const eye = box(0.045, 0.05, 0.02, '#1E1814'); eye.position.set(sd * 0.08 * s, headY + 0.03, hr * 0.93); bodyG.add(eye); }
  if (kind === 'seller' || kind === 'helper') {
    const hair = sph(hr * 1.04, C.hair, 8); hair.scale.set(1, 0.62, 1); hair.position.y = headY + hr * 0.55; bodyG.add(hair);
    const cap = cyl(hr * 0.92, hr * 1.0, 0.13, 8, kind === 'helper' ? '#E8D9B0' : C.taqeya); cap.position.y = headY + hr * 0.62; bodyG.add(cap);
    const mst = box(0.16, 0.035, 0.03, C.hair); mst.position.set(0, headY - 0.09, hr * 0.92); bodyG.add(mst);
  }
  if (kind === 'effendi') {
    const hair = sph(hr * 1.03, '#2A211C', 8); hair.scale.set(1, 0.7, 1.02); hair.position.set(0, headY + hr * 0.5, -0.02); bodyG.add(hair);
    for (const sd of [-1, 1]) { const gl = new THREE.Mesh(new THREE.TorusGeometry(0.055, 0.012, 4, 8), mat('#2A221C')); gl.position.set(sd * 0.085, headY + 0.035, hr * 0.95); bodyG.add(gl); }
    const br = box(0.06, 0.012, 0.012, '#2A221C'); br.position.set(0, headY + 0.04, hr * 0.97); bodyG.add(br);
  }
  if (kind === 'kid') {
    const hair = sph(hr * 1.06, '#1E1814', 8); hair.scale.set(1, 0.75, 1.02); hair.position.set(0, headY + hr * 0.45, -0.02); bodyG.add(hair);
    const bp = box(0.34, 0.36, 0.16, C.backpack); bp.position.set(0, torsoH * 0.35, -P.w * 0.55 - 0.06); bodyG.add(bp);
    const flap = box(0.35, 0.12, 0.17, '#9E3024'); flap.position.set(0, torsoH * 0.35 + 0.26, -P.w * 0.55 - 0.06); bodyG.add(flap);
  }
  if (kind === 'grandma') {
    const face = sph(hr * 0.98, P.skin, 8); face.scale.set(0.92, 1.0, 0.7); face.position.set(0, headY - 0.02, hr * 0.42); bodyG.add(face);
    const scarf = sph(hr * 1.16, '#1E1A22', 8); scarf.scale.set(1, 1.0, 1.0); scarf.position.set(0, headY + 0.06, -hr * 0.28); bodyG.add(scarf);
    const band = cyl(hr * 1.12, hr * 1.16, 0.07, 8, '#4A3A52'); band.position.set(0, headY + hr * 0.42, -hr * 0.2); bodyG.add(band);
    for (const sd of [-1, 1]) { const eye = box(0.04, 0.045, 0.02, '#1E1814'); eye.position.set(sd * 0.075, headY + 0.03, hr * 1.1); bodyG.add(eye); }
    for (const sd of [-1, 1]) { const gl = new THREE.Mesh(new THREE.TorusGeometry(0.052, 0.011, 4, 8), mat('#6B5A3A')); gl.position.set(sd * 0.08, headY + 0.035, hr * 1.12); bodyG.add(gl); }
    const tail = box(0.3, 0.42, 0.08, '#1E1A22'); tail.position.set(0.08, headY - 0.3, -hr * 0.9); bodyG.add(tail);
    const shawl = cyl(P.w * 0.6, P.w * 0.75, 0.2, 8, '#5A4A62'); shawl.position.y = torsoH - 0.2; bodyG.add(shawl);
  }
  g.userData.body = bodyG; g.userData.headTop = headY + hipY + hr * 1.1;
  return g;
}

export function backTower(n, kinds) {
  const g = new THREE.Group();
  const tray = cyl(0.36, 0.36, 0.05, 10, C.wood); g.add(tray);
  const t = sandwichTower(n, kinds); t.position.y = 0.05; g.add(t);
  return g;
}

export function fulCart(signTex, o = {}) { // painted street ful cart: teal steel body, cream band, copper qidras on top, striped awning
  const g = new THREE.Group();
  const body = box(2.6, 1.25, 1.2, C.cartTeal); g.add(body);
  const band = box(2.64, 0.18, 1.24, C.cartCream); band.position.y = 0.55; g.add(band);
  const stripe = box(2.66, 0.05, 1.26, C.cartRed); stripe.position.y = 0.5; g.add(stripe);
  const stripe2 = box(2.66, 0.05, 1.26, C.cartRed); stripe2.position.y = 0.73; g.add(stripe2);
  // side panel lining (painted ribs)
  for (let i = 0; i < 6; i++) { const rib = box(0.03, 0.45, 1.22, C.cartTealDark); rib.position.set(-1.1 + i * 0.44, 0.8, 0); g.add(rib); }
  const top = box(2.8, 0.1, 1.36, C.steel, { metal: 0.3, rough: 0.5 }); top.position.y = 1.25; g.add(top);
  const skirt = box(2.5, 0.25, 1.1, C.cartTealDark); g.add(skirt);
  for (const sd of [-1, 1]) { const w = cyl(0.36, 0.36, 0.12, 12, C.iron); w.rotation.z = Math.PI / 2; w.position.set(sd * 0.9, 0.36, 0.62); g.add(w);
    const hub = cyl(0.1, 0.1, 0.14, 8, C.cartCream); hub.rotation.z = Math.PI / 2; hub.position.set(sd * 0.9, 0.36, 0.62); g.add(hub);
    for (let k = 0; k < 3; k++) { const sp = box(0.04, 0.66, 0.13, C.steelDark); sp.position.set(sd * 0.9, 0.03, 0.62); sp.rotation.z = k * Math.PI / 3; g.add(sp); } }
  // front glass display with bread stacks
  const shelf = box(1.5, 0.04, 0.3, C.wood); shelf.position.set(-0.35, 0.8, 0.5); g.add(shelf);
  for (let i = 0; i < 4; i++) { for (let k = 0; k < 2 + (i % 2); k++) { const b = cyl(0.16, 0.16, 0.05, 8, k % 2 ? C.bread : C.breadTop); b.position.set(-0.95 + i * 0.38, 0.84 + k * 0.05, 0.5); g.add(b); } }
  const glass = box(1.5, 0.46, 0.03, '#CFE3E4', { transparent: true, opacity: 0.28 }); glass.position.set(-0.35, 0.8, 0.63); g.add(glass);
  const gf = box(1.56, 0.04, 0.05, C.steel); gf.position.set(-0.35, 1.24, 0.63); g.add(gf);
  if (signTex) { const s = texPlane(1.5, 0.42, signTex); s.position.set(-0.35, 0.3, 0.625); g.add(s); }
  // small painted menu board on the right of the front
  const mb = box(0.5, 0.42, 0.03, '#2A2520'); mb.position.set(0.85, 0.42, 0.615); g.add(mb);
  // pots on top
  const q = qidra(1.0); q.position.set(-0.7, 1.35, -0.15); g.add(q);
  const q2 = qidra(0.72); q2.position.set(0.15, 1.35, -0.3); g.add(q2);
  // stack of plates + pickle jar
  for (let i = 0; i < 4; i++) { const pl = cyl(0.2, 0.18, 0.03, 10, '#E9E2D0'); pl.position.set(0.95, 1.35 + i * 0.035, 0.25); g.add(pl); }
  const jar = cyl(0.13, 0.13, 0.3, 8, '#D8E4D0', { transparent: true, opacity: 0.7 }); jar.position.set(0.95, 1.35, -0.3); g.add(jar);
  const gas = cyl(0.22, 0.22, 0.6, 8, '#C9C2B0'); gas.position.set(1.65, 0, -0.3); g.add(gas);
  if (o.awning !== false) {
    for (const sd of [-1, 1]) { const p = cyl(0.035, 0.035, 1.35, 6, C.steelDark); p.position.set(sd * 1.3, 1.35, -0.58); g.add(p); }
    const awn = grp(g, 0, 2.72, -0.62);
    for (let i = 0; i < 8; i++) { const st = box(0.36, 0.05, 1.25, i % 2 ? C.cartCream : C.cartRed); st.position.set(-1.45 + 0.18 + i * 0.36, 0, 0.62); st.rotation.x = 0.2; awn.add(st);
      const sc = new THREE.Mesh(new THREE.CircleGeometry(0.18, 3, Math.PI), mat(i % 2 ? C.cartCream : C.cartRed, { side: THREE.DoubleSide })); sc.position.set(-1.45 + 0.18 + i * 0.36, -0.12, 1.24); awn.add(sc); }
    const val = box(2.9, 0.22, 0.04, C.cartTeal); val.position.set(0, 2.5, -0.62); g.add(val);
  }
  return g;
}
export function stationCounter(w = 1.6, color = C.steel) {
  const g = new THREE.Group(); g.add(box(w, 0.9, 0.9, C.cartTealDark)); const t = box(w + 0.1, 0.08, 1.0, color, { metal: 0.3, rough: 0.5 }); t.position.y = 0.9; g.add(t); return g;
}

// ---------- renderer / camera ----------
export function makeRenderer(canvas, w, h, o = {}) {
  const r = new THREE.WebGLRenderer({ canvas, antialias: true, alpha: !!o.alpha, preserveDrawingBuffer: true });
  r.setPixelRatio(1); r.setSize(w, h, false);
  r.shadowMap.enabled = true; r.shadowMap.type = THREE.PCFSoftShadowMap;
  r.outputColorSpace = THREE.SRGBColorSpace; r.toneMapping = THREE.NoToneMapping;
  if (o.alpha) r.setClearColor(0x000000, 0);
  return r;
}
export function lights(scene, o = {}) {
  const hemi = new THREE.HemisphereLight(o.sky ?? '#FFE9C8', o.ground ?? '#8A6A50', o.hemi ?? 1.15); scene.add(hemi);
  const sun = new THREE.DirectionalLight(o.sun ?? '#FFF1D6', o.sunI ?? 2.3); sun.position.set(...(o.sunPos ?? [-6, 12, 7]));
  sun.castShadow = true; sun.shadow.mapSize.set(4096, 4096);
  const d = o.shadowSpan ?? 14; Object.assign(sun.shadow.camera, { left: -d, right: d, top: d, bottom: -d, near: 1, far: 40 });
  sun.shadow.bias = -0.0006; sun.shadow.normalBias = 0.02; sun.shadow.radius = 4;
  scene.add(sun);
  const fill = new THREE.DirectionalLight('#CFE0F0', o.fill ?? 0.35); fill.position.set(6, 5, -6); scene.add(fill);
  return sun;
}
export function tiltCamera(target, dist, elevDeg, azDeg, fov, aspect) {
  const cam = new THREE.PerspectiveCamera(fov, aspect, 0.1, 200);
  const e = elevDeg * Math.PI / 180, a = azDeg * Math.PI / 180;
  const t = new THREE.Vector3(...target);
  cam.position.set(t.x + dist * Math.cos(e) * Math.sin(a), t.y + dist * Math.sin(e), t.z + dist * Math.cos(e) * Math.cos(a));
  cam.lookAt(t); cam.updateMatrixWorld(); return cam;
}
export function orthoTiltCamera(target, halfH, elevDeg, azDeg, aspect) {
  const cam = new THREE.OrthographicCamera(-halfH * aspect, halfH * aspect, halfH, -halfH, 0.1, 200);
  const e = elevDeg * Math.PI / 180, a = azDeg * Math.PI / 180;
  const t = new THREE.Vector3(...target); const dist = 40;
  cam.position.set(t.x + dist * Math.cos(e) * Math.sin(a), t.y + dist * Math.sin(e), t.z + dist * Math.cos(e) * Math.cos(a));
  cam.lookAt(t); cam.updateMatrixWorld(); return cam;
}
export function project(cam, v, w, h) { const p = new THREE.Vector3(...v).project(cam); return [(p.x + 1) / 2 * w, (1 - p.y) / 2 * h]; }
export { THREE };

// floor unlock pad: painted enamel plate on the ground (drawn on canvas -> texture)
export function padTexture({ state = 'locked', progress = 0, bg = '#EFE2C4', edge = '#2E7A74' }) {
  const c = document.createElement('canvas'); c.width = 512; c.height = 512; const g = c.getContext('2d');
  g.fillStyle = state === 'unlocked' ? '#D9C79A' : bg; g.fillRect(0, 0, 512, 512);
  if (state === 'filling') { g.fillStyle = '#E0B23A'; g.fillRect(0, 512 * (1 - progress), 512, 512 * progress); }
  g.strokeStyle = edge; g.lineWidth = 34; g.strokeRect(17, 17, 478, 478);
  g.strokeStyle = '#B8402F'; g.lineWidth = 8; g.strokeRect(52, 52, 408, 408);
  // corner studs
  g.fillStyle = edge; for (const [x, y] of [[70, 70], [442, 70], [70, 442], [442, 442]]) { g.beginPath(); g.arc(x, y, 12, 0, 7); g.fill(); }
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
}
export function unlockPad(size = 1.5, opt = {}) {
  const g = new THREE.Group();
  const m = new THREE.Mesh(new THREE.PlaneGeometry(size, size), new THREE.MeshStandardMaterial({ map: padTexture(opt), roughness: 0.8 }));
  m.rotation.x = -Math.PI / 2; m.position.y = 0.012; m.receiveShadow = true; g.add(m);
  return g;
}
