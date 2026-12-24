// La box internet (un personnage : yeux en LED, antennes qui servent de bras), le ballon « PROMO », le calendrier, l'étiquette et les pièces.
import * as S from './studio.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
const { THREE, rnd, ombre, toile, rr, lerp, clamp, seg, back, out3 } = S;
const phys = o => new THREE.MeshPhysicalMaterial(o), Y = new THREE.Vector3(0, 1, 0), v1 = new THREE.Vector3();

/** Étire un cylindre (hauteur 1) entre deux points. */
export function segment(m, a, b) { v1.subVectors(b, a); const l = v1.length(); m.position.addVectors(a, b).multiplyScalar(.5); m.scale.set(1, Math.max(l, 1e-4), 1); m.quaternion.setFromUnitVectors(Y, v1.divideScalar(l || 1)); }
const gFil = new THREE.CylinderGeometry(.018, .018, 1, 6);
export function fil(n, coul = '#f4f1e8') { const m = phys({ color: coul, roughness: .7 }), G = new THREE.Group(); for (let i = 0; i < n; i++) G.add(new THREE.Mesh(gFil, m)); G.userData.suit = pts => G.children.forEach((c, i) => { const f = u => { const x = u * (pts.length - 1), k = Math.min(pts.length - 2, Math.floor(x)), q = x - k, P = j => pts[clamp(j, 0, pts.length - 1)]; const a = P(k - 1), b = P(k), d = P(k + 1), e = P(k + 2), h = (p0, p1, p2, p3) => .5 * (2 * p1 + (p2 - p0) * q + (2 * p0 - 5 * p1 + 4 * p2 - p3) * q * q + (3 * p1 - p0 - 3 * p2 + p3) * q ** 3); return new THREE.Vector3(h(a.x, b.x, d.x, e.x), h(a.y, b.y, d.y, e.y), h(a.z, b.z, d.z, e.z)); }; segment(c, f(i / n), f((i + 1) / n)); }); return ombre(G); }
function plaque(w, h, r, ep, b = .03) { const s = new THREE.Shape(), x = w / 2 - b, y = h / 2 - b, q = r - b; s.moveTo(-x + q, -y); s.lineTo(x - q, -y); s.absarc(x - q, -y + q, q, -Math.PI / 2, 0); s.lineTo(x, y - q); s.absarc(x - q, y - q, q, 0, Math.PI / 2); s.lineTo(-x + q, y); s.absarc(-x + q, y - q, q, Math.PI / 2, Math.PI); s.lineTo(-x, -y + q); s.absarc(-x + q, -y + q, q, Math.PI, Math.PI * 1.5); const g = new THREE.ExtrudeGeometry(s, { depth: ep, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 4, curveSegments: 14 }); const p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / w + .5, p.getY(i) / h + .5); return g; }

// ---------- la box ----------
const NX = 46, NY = 22;
export function boxInternet() {
  const G = new THREE.Group(), L = 3.5, H = 2.05, P = 1.35, blanc = phys({ color: '#f1efe9', roughness: .32, clearcoat: .7, clearcoatRoughness: .18 }), gris = phys({ color: '#b9b7b0', roughness: .5 }), noir = phys({ color: '#0b0c0e', roughness: .35, clearcoat: .4 });
  const corps = new THREE.Mesh(new RoundedBoxGeometry(L, H, P, 8, .3), blanc); corps.position.y = H / 2 + .14; G.add(corps);
  const socle = new THREE.Mesh(new RoundedBoxGeometry(L * .86, .16, P * .8, 4, .07), gris); socle.position.y = .1; G.add(socle);
  for (const x of [-1.2, 1.2]) for (const z of [-.35, .35]) { const p = new THREE.Mesh(new THREE.CylinderGeometry(.13, .15, .08, 20), noir); p.position.set(x, .04, z); G.add(p); }
  const fente = new RoundedBoxGeometry(.075, .03, .8, 2, .012); for (let i = 0; i < 17; i++) { const f = new THREE.Mesh(fente, noir); f.position.set(-1.2 + i * .15, H + .137, -.05); G.add(f); }
  for (const s of [-1, 1]) for (let i = 0; i < 6; i++) { const f = new THREE.Mesh(new RoundedBoxGeometry(.03, .07, .62, 2, .012), noir); f.position.set(s * (L / 2 - .006), .75 + i * .17, 0); G.add(f); }
  // façade noire : visage en LED
  const cT = toile(NX * 24, NY * 24, () => {}), petit = document.createElement('canvas'); petit.width = NX; petit.height = NY; const p = petit.getContext('2d', { willReadFrequently: true });
  const cadre = new THREE.Mesh(plaque(3.06, 1.5, .34, .03, .025), phys({ color: '#d8d5cd', roughness: .3, metalness: .6 })); cadre.position.set(0, 1.2, P / 2 - .03); G.add(cadre);
  const ecran = new THREE.Mesh(plaque(2.94, 1.38, .29, .04, .02), phys({ color: '#050607', roughness: .1, clearcoat: 1, clearcoatRoughness: .04, emissive: '#fff', emissiveMap: cT, emissiveIntensity: 1.9, envMapIntensity: .6 })); ecran.position.set(0, 1.2, P / 2 - .012); G.add(ecran);
  const led = new THREE.Mesh(new RoundedBoxGeometry(1.1, .035, .03, 2, .012), new THREE.MeshBasicMaterial({ color: '#7be8ff' })); led.position.set(0, .345, P / 2 + .004); G.add(led);
  // antennes = bras
  const bras = [-1, 1].map(s => { const A = new THREE.Group(), r = new THREE.Mesh(new THREE.CylinderGeometry(.15, .15, .24, 28), noir); r.rotation.x = Math.PI / 2; A.add(r); const t = new THREE.Mesh(new THREE.CylinderGeometry(.075, .115, 1.85, 24), noir); t.position.y = 1.0; A.add(t); const b = new THREE.Mesh(new THREE.SphereGeometry(.078, 20, 14), noir); b.position.y = 1.925; A.add(b); const bague = new THREE.Mesh(new THREE.CylinderGeometry(.118, .118, .06, 24), phys({ color: '#8d8f92', metalness: 1, roughness: .3 })); bague.position.y = .2; A.add(bague); A.position.set(s * 1.42, H + .02, -.62); G.add(A); return A; });
  const cable = new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3([[.9, .6, -P / 2], [1.1, .5, -1.1], [1.9, .1, -1.5], [3.2, .07, -1.2], [4.6, .07, -1.9], [6.2, .07, -2.3]].map(a => new THREE.Vector3(...a))), 60, .07, 10), phys({ color: '#e8b321', roughness: .45 })); G.add(cable);
  // chapeau de fête
  const rayures = toile(512, 256, (g, w, h) => { g.fillStyle = '#ffd23a'; g.fillRect(0, 0, w, h); g.fillStyle = '#ef3b4a'; for (let i = -4; i < 14; i++) { g.beginPath(); g.moveTo(i * 64, h); g.lineTo(i * 64 + 32, h); g.lineTo(i * 64 + 132, 0); g.lineTo(i * 64 + 100, 0); g.fill(); } g.fillStyle = '#fff'; for (let i = 0; i < 40; i++) { g.beginPath(); g.arc(rnd(i) * w, rnd(i + 60) * h, 5, 0, 7); g.fill(); } });
  const chapeau = new THREE.Group(), cone = new THREE.Mesh(new THREE.ConeGeometry(.52, 1.15, 48, 1, true), phys({ map: rayures, roughness: .4, clearcoat: .5, side: THREE.DoubleSide })); cone.position.y = .575; chapeau.add(cone); const gp = new THREE.IcosahedronGeometry(.17, 4), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const k = 1 + .28 * rnd(Math.round(pp.getX(i) * 900) + Math.round(pp.getY(i) * 700) * 3 + Math.round(pp.getZ(i) * 500) * 7); pp.setXYZ(i, pp.getX(i) * k, pp.getY(i) * k, pp.getZ(i) * k); } gp.computeVertexNormals(); const pom = new THREE.Mesh(gp, phys({ color: '#fff7ea', roughness: .95 })); pom.position.y = 1.17; chapeau.add(pom);
  const jonc = new THREE.Mesh(new THREE.TorusGeometry(.52, .035, 10, 48), phys({ color: '#fff7ea', roughness: .8 })); jonc.rotation.x = Math.PI / 2; chapeau.add(jonc); G.add(chapeau);
  ombre(G); ecran.castShadow = false; led.castShadow = false;
  let cle = '';
  /** visage(humeur, { dx, dy, oeil, coul }) : joie, rond, choc, triste ; oeil = ouverture 0…1. */
  const visage = (h, { dx = 0, dy = 0, oeil = 1, coul = '#86e9ff' } = {}) => {
    const k = [h, dx.toFixed(1), dy.toFixed(1), oeil.toFixed(1), coul].join(); if (k === cle) return; cle = k; p.clearRect(0, 0, NX, NY); p.fillStyle = p.strokeStyle = '#fff'; p.lineCap = 'round'; p.lineJoin = 'round';
    for (const s of [-1, 1]) { const x = NX / 2 + s * 10.5 + dx, y = 9 + dy; p.save(); p.translate(x, y); p.scale(1, Math.max(.12, oeil));
      if (h === 'joie') { p.lineWidth = 2.7; p.beginPath(); p.arc(0, 2.6, 4.6, Math.PI * 1.1, Math.PI * 1.9); p.stroke(); }
      else if (h === 'choc') { p.lineWidth = 2.2; p.beginPath(); p.arc(0, 0, 4.7, 0, 7); p.stroke(); p.beginPath(); p.arc(0, 0, 1.5, 0, 7); p.fill(); }
      else { p.beginPath(); p.roundRect(-3, -4.6, 6, 9.2, 2.8); p.fill(); if (h === 'triste') { p.globalCompositeOperation = 'destination-out'; p.beginPath(); p.moveTo(-6, s < 0 ? -.6 : -7.2); p.lineTo(6, s < 0 ? -7.2 : -.6); p.lineTo(6, -9); p.lineTo(-6, -9); p.fill(); p.globalCompositeOperation = 'source-over'; } }
      p.restore(); }
    p.lineWidth = 1.9; p.beginPath(); const mx = NX / 2 + dx * .6, my = 16.4 + dy * .5; if (h === 'joie') { p.arc(mx, my - 3.2, 4.4, Math.PI * .16, Math.PI * .84); p.stroke(); } else if (h === 'choc') { p.arc(mx, my, 1.8, 0, 7); p.stroke(); } else if (h === 'triste') { p.arc(mx, my + 4, 4, Math.PI * 1.24, Math.PI * 1.76); p.stroke(); } else { p.arc(mx, my - 4.2, 4.6, Math.PI * .3, Math.PI * .7); p.stroke(); }
    const d = p.getImageData(0, 0, NX, NY).data, g = cT.userData.g; g.fillStyle = '#000'; g.fillRect(0, 0, NX * 24, NY * 24); for (let y = 0; y < NY; y++) for (let x = 0; x < NX; x++) { const a = d[(y * NX + x) * 4 + 3] / 255; g.globalAlpha = .035 + .965 * a ** 1.3; g.fillStyle = coul; g.beginPath(); g.arc(x * 24 + 12, y * 24 + 12, 8.8, 0, 7); g.fill(); } g.globalAlpha = 1; cT.needsUpdate = true; led.material.color.set(coul).multiplyScalar(1.6);
  };
  G.userData = { bras, chapeau, visage, H: H + .14, bout: (i, out = new THREE.Vector3()) => { bras[i].updateWorldMatrix(true, false); return out.set(0, 1.95, 0).applyMatrix4(bras[i].matrixWorld); } }; return G;
}
/** Fanions tendus entre deux points, recalculés à chaque image. */
export function fanions(n = 8) {
  const G = new THREE.Group(), s = new THREE.Shape(); s.moveTo(-.2, 0); s.lineTo(.2, 0); s.lineTo(0, -.46); const g = new THREE.ShapeGeometry(s), C = ['#ef3b4a', '#ffd23a', '#2fb7e8', '#33c978', '#ff8a2a'], F = Array.from({ length: n }, (_, i) => { const m = new THREE.Mesh(g, phys({ color: C[i % 5], roughness: .7, side: THREE.DoubleSide, sheen: .5 })); G.add(m); return m; }), c = fil(n + 1); G.add(c);
  G.userData.tend = (a, b, creux, t) => { const P = u => new THREE.Vector3(lerp(a.x, b.x, u), lerp(a.y, b.y, u) - creux * 4 * u * (1 - u), lerp(a.z, b.z, u) + Math.sin(t * 3 + u * 9) * .03); c.children.forEach((m, i) => segment(m, P(i / (n + 1)), P((i + 1) / (n + 1)))); F.forEach((m, i) => { const u = (i + 1) / (n + 1), q = P(u), r = P(u + .02); m.position.copy(q); m.rotation.set(Math.sin(t * 4 + i) * .16, 0, Math.atan2(r.y - q.y, r.x - q.x)); }); }; return ombre(G);
}

// ---------- ballon ----------
const profil = []; for (let i = 0; i <= 80; i++) { const a = Math.PI * (1 - i / 80), k = Math.cos(a); profil.push(new THREE.Vector2(Math.max(.0001, Math.sin(a) * (k < 0 ? 1 - .1 * k * k : 1)), k < 0 ? k * 1.2 : k * 1.02)); }
const gBal = new THREE.LatheGeometry(profil, 72), gNoeud = new THREE.ConeGeometry(.085, .13, 18);
export function ballon(R, coul, texte = '') {
  const G = new THREE.Group(), t = toile(2048, 1024, (g, w, h) => { g.fillStyle = coul; g.fillRect(0, 0, w, h); if (!texte) return; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '800 262px Barlow'; g.fillStyle = '#fff'; g.fillText(texte, w / 2, h * .48); g.fillStyle = '#ffd92e'; for (const x of [-1, 1]) { g.save(); g.translate(w / 2 + x * 210, h * .69); etoile2(g, 34); g.restore(); } g.save(); g.translate(w / 2, h * .715); etoile2(g, 48); g.restore(); });
  const c = new THREE.Color(coul), m = new THREE.Mesh(gBal, phys({ map: t, roughness: .16, clearcoat: 1, clearcoatRoughness: .03, emissive: coul, emissiveIntensity: .1, sheen: .6, sheenColor: c.clone().lerp(new THREE.Color('#fff'), .5) })); m.scale.setScalar(R); m.rotation.y = Math.PI; G.add(m);
  const n = new THREE.Mesh(gNoeud, phys({ color: c.clone().multiplyScalar(.8), roughness: .4 })); n.scale.setScalar(R * .9 + .2); n.position.y = -1.2 * R - .02; G.add(n); G.userData = { R, m }; return ombre(G);
}
function etoile2(g, r) { g.beginPath(); for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 - Math.PI / 2, q = i % 2 ? r * .45 : r; g.lineTo(Math.cos(a) * q, Math.sin(a) * q); } g.fill(); }
/** Morceaux d'un ballon qui éclate au point c, à l'instant t0. */
export function eclats(R, coul, n, graine) {
  const G = new THREE.Group(), m = phys({ color: coul, roughness: .22, clearcoat: 1, side: THREE.DoubleSide }), D = []; for (let i = 0; i < n; i++) { const a = rnd(i + graine) * 6.28, z = rnd(i + graine + 40) * 2 - 1, r = Math.sqrt(1 - z * z), l = .3 + rnd(i + graine + 80) * .75, g = new THREE.SphereGeometry(R * .95, 5, 4, 0, l * .75, 1.2, l), o = new THREE.Mesh(g, m); g.computeBoundingBox(); const b = g.boundingBox.getCenter(new THREE.Vector3()); g.translate(-b.x, -b.y, -b.z); D.push({ d: new THREE.Vector3(r * Math.cos(a), z * .8 + .15, r * Math.sin(a) + .35), v: 6 + rnd(i + graine + 9) * 11, r: [rnd(i + 1) * 14 - 7, rnd(i + 2) * 14 - 7, rnd(i + 3) * 14 - 7] }); G.add(o); }
  G.userData.vole = (c, s) => { G.visible = s > 0; G.children.forEach((o, i) => { const { d, v, r } = D[i], k = v * (1 - Math.exp(-3.4 * s)) / 3.4, ch = 2.6 * s - 2.6 * (1 - Math.exp(-1.6 * s)) / 1.6; o.position.set(c.x + d.x * (R * .8 + k), Math.max(.06, c.y + d.y * (R * .8 + k) - ch * 2.4), c.z + d.z * (R * .8 + k)); const f = o.position.y > .07 ? s : 1; o.rotation.set(r[0] * f, r[1] * f, r[2] * f); }); }; return ombre(G);
}

// ---------- calendrier ----------
export const MOIS = ['JANV', 'FÉV', 'MARS', 'AVR', 'MAI', 'JUIN', 'JUIL', 'AOÛT', 'SEPT', 'OCT', 'NOV', 'DÉC', 'JANV'];
export function calendrier() {
  const G = new THREE.Group(), bois = phys({ color: '#b27a45', roughness: .5, clearcoat: .3 }), or = phys({ color: '#d9a545', metalness: 1, roughness: .25 }), l = 2.15, h = 2.3;
  const s = new THREE.Mesh(new RoundedBoxGeometry(l + .35, .2, 1.1, 4, .07), bois); s.position.y = .1; G.add(s); const dos = new THREE.Mesh(new RoundedBoxGeometry(l + .2, h + .3, .1, 4, .04), bois), I = new THREE.Group(); I.position.set(0, .22, -.12); I.rotation.x = -.13; G.add(I); dos.position.set(0, h / 2 + .1, -.09); I.add(dos);
  for (let i = 0; i < 9; i++) { const a = new THREE.Mesh(new THREE.TorusGeometry(.11, .02, 8, 22), or); a.position.set(-.9 + i * .225, h + .1, 0); a.rotation.y = Math.PI / 2; I.add(a); }
  const pages = MOIS.map((n, k) => { const fin = k === 12, t = toile(516, 552, (g, w, H) => { g.fillStyle = '#fdfcf8'; g.fillRect(0, 0, w, H); g.fillStyle = fin ? '#17181a' : '#df2b3a'; g.fillRect(0, 0, w, 138); g.fillStyle = '#fff'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '800 82px Barlow'; g.fillText(fin ? 'MOIS 13' : 'MOIS ' + (k + 1), w / 2, 84); g.fillStyle = '#1a1b1d'; g.font = '800 205px Barlow'; g.fillText(n, w / 2, 262); for (let i = 0; i < 31; i++) { g.fillStyle = i % 7 > 4 ? '#df2b3a' : '#c9c5bb'; rr(g, 52 + (i % 7) * 61, 366 + Math.floor(i / 7) * 34, 44, 20, 6); g.fill(); } for (let i = 0; i < 9; i++) { g.fillStyle = 'rgba(0,0,0,.55)'; g.beginPath(); g.arc(258 + (i - 4) * 54, 18, 7, 0, 7); g.fill(); } });
    const geo = new THREE.PlaneGeometry(l, h, 10, 14); geo.translate(0, -h / 2, 0); const m = new THREE.Mesh(geo, phys({ map: t, roughness: .8, side: THREE.DoubleSide })), base = geo.attributes.position.array.slice(); m.position.set(0, h + .08, .012 * (13 - k)); I.add(m); m.userData = { base, z: m.position.z }; return m; });
  /** plis = courbure de la page ; s = temps depuis qu'elle s'arrache. */
  G.userData.tourne = departs => pages.forEach((m, k) => { const s = departs[k]; m.visible = s < 1.25; const p = m.geometry.attributes.position, b = m.userData.base, u = clamp(s / .16), pli = s <= 0 ? .02 : .9 * Math.sin(clamp(s / .5) * Math.PI) + .35 * Math.sin(s * 9 + k); if (s > 0 || m.userData.a) { for (let i = 0; i < p.count; i++) { const y = -b[i * 3 + 1] / 2.3, x = b[i * 3]; p.setXYZ(i, x, b[i * 3 + 1], pli * y * y * .9 + Math.sin(x * 1.4 + s * 6) * .06 * clamp(s * 4)); } p.needsUpdate = true; m.geometry.computeVertexNormals(); m.userData.a = s > 0; }
    const f = Math.max(0, s - .1), q = 1 - Math.exp(-2.2 * f); m.position.set((-1.6 + rnd(k) * 1.7) * q * 1.6, 2.38 + q * (3.1 + rnd(k + 5) * 1.6) - f * f * .7, m.userData.z + q * (4.6 + rnd(k + 9) * 1.6)); m.rotation.set(-u * 1.15 - f * (3.4 + rnd(k + 2) * 2.2), f * (rnd(k + 3) - .5) * 4, f * (rnd(k + 4) - .5) * 5); });
  return ombre(G);
}

// ---------- étiquette de prix ----------
export function etiquettePrix() {
  const l = 1.5, h = 1.95, s = new THREE.Shape(); s.moveTo(-l / 2, 0); s.lineTo(l / 2, 0); s.lineTo(l / 2, h - .42); s.lineTo(l / 2 - .42, h); s.lineTo(-l / 2 + .42, h); s.lineTo(-l / 2, h - .42); s.closePath(); const o = new THREE.Path(); o.absarc(0, h - .24, .09, 0, 7); s.holes.push(o);
  const corps = new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: .05, bevelEnabled: true, bevelThickness: .012, bevelSize: .012, bevelSegments: 2, curveSegments: 20 }), phys({ color: '#fbf6e9', roughness: .75 })); corps.position.z = -.025;
  const face = d => { const g = new THREE.ShapeGeometry(s, 20), p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / l + .5, p.getY(i) / h); return new THREE.Mesh(g, phys({ map: toile(600, 780, d), roughness: .7 })); };
  const cadre = (g, c) => { g.fillStyle = '#fbf6e9'; g.fillRect(0, 0, 600, 780); g.strokeStyle = c; g.lineWidth = 9; g.beginPath(); g.moveTo(36, 744); g.lineTo(564, 744); g.lineTo(564, 182); g.lineTo(418, 36); g.lineTo(182, 36); g.lineTo(36, 182); g.closePath(); g.stroke(); g.textAlign = 'center'; g.textBaseline = 'middle'; };
  const av = face(g => { cadre(g, '#17804f'); g.fillStyle = '#17804f'; g.font = '800 170px Barlow'; g.fillText('PETIT', 300, 290); g.fillText('PRIX', 300, 440); g.fillStyle = '#ef3b4a'; rr(g, 96, 560, 408, 124, 26); g.fill(); g.fillStyle = '#fff'; g.font = '800 84px Barlow'; g.fillText('12 MOIS', 300, 626); }); av.position.z = .04;
  const ar = face(g => { cadre(g, '#c22d1b'); g.fillStyle = '#1a1b1d'; g.font = '800 170px Barlow'; g.fillText('PROMO', 300, 300); g.save(); g.translate(300, 500); g.rotate(-.13); g.strokeStyle = g.fillStyle = '#d3271a'; g.lineWidth = 13; rr(g, -240, -82, 480, 164, 18); g.stroke(); g.font = '800 132px Barlow'; g.fillText('TERMINÉE', 0, 7); g.restore(); }); ar.position.z = -.04; ar.rotation.y = Math.PI;
  const G = new THREE.Group(); G.add(corps, av, ar); G.userData = { h }; return ombre(G);
}

// ---------- pièces ----------
export function pieces(n, r = .86, e = .2) {
  const s = new THREE.Shape(); for (let i = 0; i < 144; i++) { const a = i / 144 * Math.PI * 2, q = r * (i % 4 < 2 ? 1 : .968); i ? s.lineTo(Math.cos(a) * q, Math.sin(a) * q) : s.moveTo(q, 0); } const g = new THREE.ExtrudeGeometry(s, { depth: e - .07, bevelEnabled: true, bevelThickness: .035, bevelSize: .035, bevelSegments: 3 }); g.rotateX(-Math.PI / 2); g.translate(0, .035, 0);
  const G = new THREE.Group(); for (let i = 0; i < n; i++) { const m = new THREE.Mesh(g, phys({ color: i % 5 === 2 ? '#d9b25a' : '#e9b83c', metalness: 1, roughness: .24 + rnd(i) * .1, envMapIntensity: 1.25 })); m.rotation.y = rnd(i) * 6; m.position.set((rnd(i + 5) - .5) * .13, i * e, (rnd(i + 8) - .5) * .13); G.add(m); } G.userData = { e, h: n * e }; return ombre(G);
}
