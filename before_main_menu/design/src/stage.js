import * as L from './lib.js';
const { THREE, C, box, cyl, sph, grp } = L;

export const W = 1080, H = 1920;
export const CAM = { elev: 50, az: 22, fov: 30 };

function building(scene, { x, z, w, d, h, wall, wallPatch, tile, ry = 0, windows = true, signTex = null }) {
  const g = grp(scene, x, 0, z, ry);
  const b = box(w, h, d, wall); g.add(b);
  // textured wall faces via planes
  const wt = L.wallTexture({ base: wall, patch: wallPatch });
  const front = L.wallPlane(w, h, wt, [w / 3, h / 3]); front.position.set(0, h / 2, d / 2 + 0.005); g.add(front);
  const side = L.wallPlane(d, h, wt, [d / 3, h / 3]); side.rotation.y = Math.PI / 2; side.position.set(w / 2 + 0.005, h / 2, 0); g.add(side);
  const side2 = L.wallPlane(d, h, wt, [d / 3, h / 3]); side2.rotation.y = -Math.PI / 2; side2.position.set(-w / 2 - 0.005, h / 2, 0); g.add(side2);
  if (tile) {
    const tt = L.tileTexture(tile);
    const tf = L.wallPlane(w, 1.3, tt, [w / 1.6, 1]); tf.position.set(0, 0.65, d / 2 + 0.01); g.add(tf);
    const ts = L.wallPlane(d, 1.3, tt, [d / 1.6, 1]); ts.rotation.y = Math.PI / 2; ts.position.set(w / 2 + 0.01, 0.65, 0); g.add(ts);
    const ts2 = L.wallPlane(d, 1.3, tt, [d / 1.6, 1]); ts2.rotation.y = -Math.PI / 2; ts2.position.set(-w / 2 - 0.01, 0.65, 0); g.add(ts2);
    const ledge = box(w + 0.06, 0.06, d + 0.06, '#D8CBB0'); ledge.position.y = 1.3; g.add(ledge);
  }
  const roof = box(w + 0.2, 0.18, d + 0.2, '#B9A68A'); roof.position.y = h; g.add(roof);
  if (windows) {
    for (const [wx, wy] of [[-w * 0.25, h * 0.62], [w * 0.25, h * 0.62]]) {
      const fr = box(0.9, 1.3, 0.08, '#6B4A2E'); fr.position.set(wx, wy - 0.65, d / 2 + 0.02); g.add(fr);
      const pane = box(0.72, 1.1, 0.03, '#3E5560'); pane.position.set(wx, wy - 0.55, d / 2 + 0.07); g.add(pane);
      for (let k = 0; k < 5; k++) { const sl = box(0.74, 0.05, 0.04, '#8A6A48'); sl.position.set(wx, wy - 0.5 + k * 0.22, d / 2 + 0.1); sl.rotation.x = 0.4; g.add(sl); }
    }
  }
  if (signTex) { const s = L.texPlane(2.4, 0.75, signTex); s.position.set(0, h * 0.45, d / 2 + 0.05); g.add(s); }
  return g;
}

// Sign texts: one swappable place. Game name is TBD; the cart sign uses a placeholder.
export const SIGN_TEXT = { cart: 'عربية الفول', street: 'فول وطعمية', restaurant: 'مطعم الفول' };

export function streetBase(scene, { ground = '#9A8B78' } = {}) {
  const gp = L.planeTex(60, 60, L.pavingTexture({ base: ground }), [14, 14]); scene.add(gp);
}

export function stage1(scene) {
  streetBase(scene);
  // sidewalk slabs along the back
  const sw = box(30, 0.12, 3.2, '#B3A48C'); sw.position.set(0, 0, -6.2); scene.add(sw);
  // buildings behind
  building(scene, { x: -4.2, z: -9.6, w: 6.5, d: 4, h: 7.5, wall: '#C9A063', wallPatch: '#D8B67C', tile: { a: C.tileWhite, b: C.tileGreen, c: C.tileBlue } });
  building(scene, { x: 3.0, z: -9.8, w: 7.5, d: 4, h: 6.4, wall: '#B97A66', wallPatch: '#C98E7A', tile: { a: C.tileWhite, b: C.tileBlue, c: C.tileGreen },
    signTex: L.signTexture({ text: SIGN_TEXT.street, sub: 'سخن طول اليوم', bg: '#1F4F4C', fg: '#F2D27A' }) });
  building(scene, { x: 9.2, z: -9.4, w: 5, d: 4, h: 8.2, wall: '#C8B48E', wallPatch: '#D8C8A4', tile: { a: C.tileWhite, b: C.tileRed, c: C.tileGreen } });
  // left side building (alley wall)
  building(scene, { x: -8.6, z: -1.5, w: 4, d: 12, h: 7, wall: '#7E9AA3', wallPatch: '#96AEB5', tile: { a: C.tileWhite, b: C.tileGreen, c: C.tileBlue }, windows: false });

  // cart on the sidewalk, facing +z
  const cart = L.fulCart(L.signTexture({ text: SIGN_TEXT.cart, bg: '#1F4F4C', fg: '#F2D27A' }));
  cart.position.set(-1.6, 0.12, -5.6); scene.add(cart);
  // sacks beside cart
  const s1 = L.sack(); s1.position.set(-3.6, 0.12, -5.0); scene.add(s1);
  const s2 = L.sack('#B8A078', 0.85); s2.position.set(-4.1, 0.12, -5.6); scene.add(s2);
  const cr = L.crate(); cr.position.set(-3.9, 0.12, -4.1); scene.add(cr);
  for (let i = 0; i < 5; i++) { const b = L.sandwich('ful', 0.8); b.position.set(-3.9 + (i % 2) * 0.05, 0.48 + i * 0.0, -4.1); }
  // pan station (طاسة) to the right of the cart: small steel stand with gas burner
  const stand = grp(scene, 1.6, 0.12, -5.2);
  stand.add(box(1.3, 0.85, 1.0, C.cartTealDark));
  const st = box(1.4, 0.08, 1.1, C.steel, { metal: 0.3, rough: 0.5 }); st.position.y = 0.85; stand.add(st);
  const pn = L.pan(1.0); pn.position.set(0, 0.93, 0.05); stand.add(pn);
  const bowl = L.lathe([[0, 0], [0.18, 0], [0.28, 0.16], [0.26, 0.18], [0, 0.05]], 10, '#D9D2C0'); bowl.position.set(-0.45, 0.93, -0.25); stand.add(bowl);
  for (let i = 0; i < 6; i++) { const t = sph(0.06, C.tameya, 6); t.scale.y = 0.5; t.position.set(-0.45 + Math.cos(i) * 0.12, 1.06, -0.25 + Math.sin(i) * 0.1); stand.add(t); }
  // stools & table (street seating)
  const tbl = L.plasticTable(C.stoolBlue); tbl.position.set(4.2, 0, -4.2); scene.add(tbl);
  [[3.6, -3.7, C.stoolRed], [4.9, -3.8, C.stoolYellow], [4.3, -5.0, C.stoolGreen]].forEach(([x, z, c]) => { const s = L.stool(c); s.position.set(x, 0, z); scene.add(s); });
  const pl = L.plant(1.1); pl.position.set(-6.0, 0.12, -6.6); scene.add(pl);
  // string lights across the alley
  scene.add(L.stringLights([-6.6, 5.2, -7.4], [6.5, 5.0, -7.6], 0.9, 12));
  scene.add(L.stringLights([-6.6, 5.6, -3.0], [-1.0, 5.6, -7.4], 0.7, 8));

  // player
  const player = L.person('seller', { walk: 0.35 }); player.position.set(-0.3, 0, -1.6); player.rotation.y = 0.55; scene.add(player);
  const tower = L.backTower(7); tower.position.set(0, 1.02, -0.36); player.add(tower);

  // customers queue on the right, facing the cart/player
  const cust = [];
  const q = [['effendi', 1.35, 0.25, -2.6], ['kid', 2.35, 0.65, -2.4], ['grandma', 3.3, 1.05, -2.2]];
  q.forEach(([k, x, z, ry]) => { const p = L.person(k, { walk: 0 }); p.position.set(x, 0, z); p.rotation.y = ry; scene.add(p); cust.push({ kind: k, obj: p, pos: [x, p.userData.headTop + 0.55, z] }); });

  // cash stacks
  const cash = [];
  [[0.9, 1.2, 4], [1.6, 1.7, 3], [0.3, 2.0, 2]].forEach(([x, z, n]) => { const m = L.noteStack(n); m.position.set(x, 0, z); m.rotation.y = 0.3; scene.add(m); cash.push([x, 0.3, z]); });
  const cs = L.coinStack(5); cs.position.set(2.3, 0, 1.9); scene.add(cs);

  // unlock pads
  const pads = [];
  const p1 = L.unlockPad(1.6, { state: 'filling', progress: 0.45 }); p1.position.set(-1.9, 0, 1.3); p1.rotation.y = 0.0; scene.add(p1); pads.push({ pos: [-1.9, 0.05, 1.3], state: 'filling' });
  const p2 = L.unlockPad(1.6, { state: 'locked' }); p2.position.set(1.3, 0, 3.3); scene.add(p2); pads.push({ pos: [1.3, 0.05, 3.3], state: 'locked' });

  const stackTop = new THREE.Vector3(0, 1.02 + 0.05 + 7 * 0.19 + 0.15, -0.36); player.localToWorld(stackTop);
  return { player, cust, cash, pads, stackTop: stackTop.toArray(),
    hud: { money: '1,250', stageNo: '1', stageName: 'عربية الفول', stack: 7, stackCap: 10, upgrade: 250, upgradeLvl: 2,
      bubbleOffsets: [[-30, -20], [0, -20], [-10, -20]], orders: [{ kind: 'ful', qty: 2, ring: 0.7 }, { kind: 'tameya', qty: 1, ring: 0.4 }, { kind: 'ful', qty: 3, ring: 0.9 }],
      pads: [{ cost: 150, label: 'مساعد' }, { cost: '1,200', label: 'سير متحرك', poor: true }],
      float: { pos: [1.0, 1.2, 1.2], v: 40 } } };
}
export function conveyor(len = 4, w = 0.7) { // belt along local +x, steel frame, rubber belt with rollers
  const g = new THREE.Group();
  const frame = box(len, 0.12, w + 0.12, C.steelDark, { metal: 0.3 }); frame.position.y = 0.72; g.add(frame);
  const belt = box(len - 0.1, 0.04, w, '#3A3633'); belt.position.y = 0.84; g.add(belt);
  for (let x = -len / 2 + 0.2; x < len / 2; x += 0.32) { const rl = cyl(0.03, 0.03, w, 6, '#5E676B'); rl.rotation.x = Math.PI / 2; rl.position.set(x, 0.885, w / 2); g.add(rl); }
  for (const sd of [-1, 1]) { const rail = box(len, 0.1, 0.05, C.steel, { metal: 0.3 }); rail.position.set(0, 0.86, sd * (w / 2 + 0.04)); g.add(rail); }
  for (const x of [-len / 2 + 0.3, 0, len / 2 - 0.3]) for (const sd of [-1, 1]) { const leg = box(0.08, 0.72, 0.08, C.steelDark); leg.position.set(x, 0, sd * (w / 2)); g.add(leg); }
  return g;
}
export function diningTable(top = '#E6D6B4') {
  const g = new THREE.Group();
  const t = box(1.3, 0.08, 0.9, top); t.position.y = 0.74; g.add(t);
  const rim = box(1.34, 0.05, 0.94, C.woodDark); rim.position.y = 0.7; g.add(rim);
  for (const [x, z] of [[-0.55, -0.35], [0.55, -0.35], [-0.55, 0.35], [0.55, 0.35]]) { const l = box(0.08, 0.72, 0.08, C.woodDark); l.position.set(x, 0, z); g.add(l); }
  // plate with ful bowl + bread
  const plate = cyl(0.2, 0.18, 0.03, 10, '#F1EBDD'); plate.position.set(-0.25, 0.82, 0.05); g.add(plate);
  const bowl = cyl(0.14, 0.1, 0.1, 10, '#C9B08A'); bowl.position.set(0.25, 0.82, -0.1); g.add(bowl);
  const ful = cyl(0.12, 0.12, 0.02, 10, C.ful); ful.position.set(0.25, 0.91, -0.1); g.add(ful);
  return g;
}
export function chair(color = C.wood) {
  const g = new THREE.Group();
  const seat = box(0.46, 0.06, 0.44, color); seat.position.y = 0.44; g.add(seat);
  const back = box(0.46, 0.5, 0.06, color); back.position.set(0, 0.48, -0.19); g.add(back);
  for (const [x, z] of [[-0.18, -0.17], [0.18, -0.17], [-0.18, 0.17], [0.18, 0.17]]) { const l = box(0.05, 0.44, 0.05, C.woodDark); l.position.set(x, 0, z); g.add(l); }
  return g;
}
export function seated(kind) { // simple seated customer: reuse person, sink legs
  const p = L.person(kind); p.scale.set(1, 0.78, 1); return p;
}

export function stage2(scene) {
  // restaurant floor: patterned cement tiles
  const floor = L.planeTex(60, 60, L.tileTexture({ a: '#E3D6BA', b: '#8E4A3A', c: '#3E7566', n: 4, grout: '#B9A98C' }), [30, 30]); scene.add(floor);
  // walls: back and left, tiled lower half, painted upper
  building(scene, { x: -1.0, z: -9.2, w: 16, d: 2.4, h: 3.9, wall: '#D8B67C', wallPatch: '#E4C690', tile: { a: C.tileWhite, b: C.tileGreen, c: C.tileBlue }, windows: false,
    signTex: L.signTexture({ text: SIGN_TEXT.restaurant, sub: 'منذ 1998', bg: '#7A2E24', fg: '#F2D27A' }) });
  building(scene, { x: -9.8, z: -1.0, w: 2.4, d: 16, h: 4.2, wall: '#B97A66', wallPatch: '#C98E7A', tile: { a: C.tileWhite, b: C.tileBlue, c: C.tileGreen }, windows: false });

  // ---- kitchen line along the back wall ----
  const counter = grp(scene, -3.2, 0, -6.6);
  counter.add(box(5.2, 1.0, 1.2, C.cartTeal));
  const ct = box(5.4, 0.1, 1.36, C.steel, { metal: 0.3, rough: 0.5 }); ct.position.y = 1.0; counter.add(ct);
  const cb = box(5.24, 0.16, 1.24, C.cartCream); cb.position.y = 0.5; counter.add(cb);
  [[-1.7, 1.0], [-0.4, 0.85], [0.8, 1.0]].forEach(([x, sc]) => { const q = L.qidra(sc); q.position.set(x, 1.1, -0.05); counter.add(q); });
  for (let i = 0; i < 3; i++) { const b = L.sandwich('ful', 0.9); b.position.set(1.8, 1.1 + i * 0.19, 0.1); counter.add(b); }

  // ta'meya frying station
  const fry = grp(scene, 1.6, 0, -6.6);
  fry.add(box(1.8, 1.0, 1.2, '#5E3C22'));
  const ft = box(1.9, 0.1, 1.3, C.steel, { metal: 0.3, rough: 0.5 }); ft.position.y = 1.0; fry.add(ft);
  const pn = L.pan(1.05); pn.position.set(-0.1, 1.1, 0.05); fry.add(pn);
  const hood = box(2.0, 0.5, 1.3, C.steel, { metal: 0.3 }); hood.position.y = 3.0; fry.add(hood);
  const hood2 = cyl(0.25, 0.6, 0.5, 8, C.steel); hood2.position.y = 3.5; fry.add(hood2);

  // serving counter (front line) where customers order
  const serve = grp(scene, 3.6, 0, -3.3, 0);
  serve.add(box(3.4, 1.0, 1.0, C.cartTealDark));
  const svt = box(3.6, 0.1, 1.16, '#E6D6B4'); svt.position.y = 1.0; serve.add(svt);
  const svb = box(3.44, 0.14, 1.04, C.cartRed); svb.position.y = 0.62; serve.add(svb);
  for (let i = 0; i < 6; i++) { const b = L.sandwich(i % 2 ? 'tameya' : 'ful', 0.85); b.position.set(-1.3 + (i % 3) * 0.55, 1.1 + Math.floor(i / 3) * 0.19, -0.1); serve.add(b); }

  // conveyor from kitchen to serving counter: runs along x at z=-5.0 then... simple straight belt
  const cv = conveyor(4.6, 0.7); cv.position.set(0.2, 0, -5.0); scene.add(cv);
  for (let i = 0; i < 6; i++) { const b = L.sandwich(i % 3 === 2 ? 'tameya' : 'ful', 0.9); b.position.set(-1.8 + i * 0.78, 0.88, -5.0); b.rotation.y = i * 0.5; scene.add(b); }
  // helper at the conveyor
  const helper = L.person('helper', { armsForward: true }); helper.position.set(0.4, 0, -5.9); helper.rotation.y = 0.1; scene.add(helper);

  // ---- dining area ----
  const tables = [[-2.3, -2.8], [-1.7, 0.2], [-0.2, 3.2], [0.9, 4.6]];
  tables.forEach(([x, z], i) => { const t = diningTable(i % 2 ? '#E6D6B4' : '#EFE2C4'); t.position.set(x, 0, z); scene.add(t);
    for (const [dx, dz, ry] of [[-0.95, 0, Math.PI / 2], [0.95, 0, -Math.PI / 2]]) { const ch = chair(i % 2 ? C.stoolRed : C.wood); ch.position.set(x + dx, 0, z + dz); ch.rotation.y = ry; scene.add(ch); } });
  // seated customers
  const se1 = seated('effendi'); se1.position.set(-3.25, 0, -2.8); se1.rotation.y = Math.PI / 2; scene.add(se1);
  const se2 = seated('grandma'); se2.position.set(-0.75, 0, 0.2); se2.rotation.y = -Math.PI / 2; scene.add(se2);
  const se3 = seated('kid'); se3.position.set(-1.15, 0, 3.2); se3.rotation.y = Math.PI / 2; scene.add(se3);

  // plants, lights
  const pl1 = L.plant(1.3); pl1.position.set(-7.6, 0, -7.2); scene.add(pl1);
  const pl2 = L.plant(1.2); pl2.position.set(6.6, 0, -7.0); scene.add(pl2);
  scene.add(L.stringLights([-8.4, 4.0, -7.8], [7.0, 4.0, -7.8], 0.7, 14));
  scene.add(L.stringLights([-8.4, 3.9, -7.8], [-8.4, 3.9, 5.0], 0.6, 11));

  // player
  const player = L.person('seller', { walk: 0.35 }); player.position.set(-0.2, 0, -1.0); player.rotation.y = 0.9; scene.add(player);
  const tower = L.backTower(9); tower.position.set(0, 1.02, -0.36); player.add(tower);

  // queue at serving counter
  const cust = [];
  const q = [['kid', 1.5, 0.1, -0.4], ['effendi', 2.7, 0.5, -0.3], ['grandma', 3.7, 0.85, -0.2]];
  q.forEach(([k, x, z, ry]) => { const p = L.person(k); p.position.set(x, 0, z); p.rotation.y = ry + Math.PI; scene.add(p); cust.push({ kind: k, obj: p, pos: [x, p.userData.headTop + 0.55, z] }); });

  // cash
  const cash = [];
  [[3.3, -2.8, 5], [3.7, -2.1, 4], [3.0, -1.7, 3]].forEach(([x, z, n]) => { const m = L.noteStack(n); m.position.set(x, 0, z); m.rotation.y = 0.3; scene.add(m); cash.push([x, 0.3, z]); });

  // pads
  const pads = [];
  const p1 = L.unlockPad(1.6, { state: 'filling', progress: 0.6 }); p1.position.set(-0.6, 0, 2.4); scene.add(p1); pads.push({ pos: [-0.6, 0.05, 2.4], state: 'filling' });
  const p2 = L.unlockPad(1.6, { state: 'locked' }); p2.position.set(2.2, 0, 4.6); scene.add(p2); pads.push({ pos: [2.2, 0.05, 4.6], state: 'locked' });

  const stackTop = new THREE.Vector3(0, 1.02 + 0.05 + 9 * 0.19 + 0.15, -0.36); player.localToWorld(stackTop);
  return { player, cust, cash, pads, stackTop: stackTop.toArray(),
    hud: { money: '18,400', stageNo: '6', stageName: 'المطعم الكبير', stack: 9, stackCap: 14, upgrade: '2,500', upgradeLvl: 5,
      bubbleOffsets: [[-20, -10], [-10, -150], [-40, -10]], orders: [{ kind: 'tameya', qty: 2, ring: 0.6 }, { kind: 'ful', qty: 4, ring: 0.35 }, { kind: 'tameya', qty: 1, ring: 0.85 }],
      pads: [{ cost: '3,000', label: 'قدرة أكبر' }, { cost: '6,500', label: 'فرع جديد', poor: true }],
      float: { pos: [4.2, 1.0, -1.4], v: 120 } } };
}
