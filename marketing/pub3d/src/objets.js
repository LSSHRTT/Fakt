// Objets réalistes : iPhone, vaisselle, sapin, cadeaux, et chargement des modèles et photos libres de droits (objets/, voir telecharge.py).
import * as S from './studio.js';
import { GLTFLoader } from 'three/examples/jsm/loaders/GLTFLoader.js';
import { RGBELoader } from 'three/examples/jsm/loaders/RGBELoader.js';
import { mergeGeometries } from 'three/examples/jsm/utils/BufferGeometryUtils.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
const { THREE, rnd, mat, ombre, toile, rr, lerp } = S;
const B = '/objets/', phys = (o) => new THREE.MeshPhysicalMaterial(o);

// ---------- chargements ----------
export const image = src => new Promise((ok, ko) => { const i = new Image(); i.onload = () => ok(i); i.onerror = () => ko(new Error('image ' + src)); i.src = src; });
const tl = new THREE.TextureLoader();
export async function matiere(n, rx, ry, o = {}) {
  const [c, nm, r] = await Promise.all(['couleur', 'normale', 'rugosite'].map(k => tl.loadAsync(`${B}${n}/${k}.jpg`))); c.colorSpace = THREE.SRGBColorSpace;
  for (const t of [c, nm, r]) { t.wrapS = t.wrapT = THREE.RepeatWrapping; t.repeat.set(rx, ry); t.anisotropy = 8; }
  return phys({ map: c, normalMap: nm, roughnessMap: r, ...o });
}
/** Modèle scanné, remis à la hauteur voulue et posé à y = 0. */
export async function modele(n, hauteur, noeuds) {
  const g = await new GLTFLoader().loadAsync(`${B}${n}/${n}.gltf`), out = {};
  for (const o of [...g.scene.children]) if (!noeuds || noeuds.includes(o.name)) {
    o.position.set(0, 0, 0); o.updateMatrixWorld(true); const b = new THREE.Box3().setFromObject(o), G = new THREE.Group(), k = (typeof hauteur === 'object' ? hauteur[o.name] ?? 1 : hauteur) / (b.max.y - b.min.y);
    o.position.set(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2); G.add(o); G.scale.setScalar(k); out[o.name] = ombre(G);
  }
  return out;
}
/** Décor photo : une sphère floue (fond) + l'éclairage tiré de la même photo. u0 = partie de la photo placée au fond. */
export async function decorPhoto(R, n, u0, { fond = 1, plafond = 40 } = {}) {
  const l = new RGBELoader(), [f, e] = await Promise.all([l.loadAsync(`${B}${n}/fond.hdr`), l.loadAsync(`${B}${n}/1k.hdr`)]);
  const d = e.image.data, max = THREE.DataUtils.toHalfFloat(plafond); for (let i = 0; i < d.length; i++) if (d[i] > max && i % 4 < 3) d[i] = max;
  e.mapping = THREE.EquirectangularReflectionMapping; e.needsUpdate = true; const pm = new THREE.PMREMGenerator(R), env = pm.fromEquirectangular(e).texture; f.minFilter = f.magFilter = THREE.LinearFilter;
  const m = new THREE.Mesh(new THREE.SphereGeometry(95, 64, 40), new THREE.MeshBasicMaterial({ map: f, side: THREE.DoubleSide, color: new THREE.Color(fond, fond, fond), fog: false, depthWrite: false })); m.scale.x = -1; m.renderOrder = -10; const a = 2 * Math.PI * (u0 - .5) + Math.PI / 2; m.rotation.y = a + Math.PI; m.position.y = 3.6;
  return { sphere: m, env, angle: a };
}

// ---------- iPhone ----------
function contour(w, h, r, n = 2.45, seg = 16) { // rectangle aux coins « continus », comme ceux d'Apple
  const s = new THREE.Shape(), a = w / 2 - r, b = h / 2 - r; let first = true;
  for (const [sx, sy, d] of [[1, 1, 0], [-1, 1, 1], [-1, -1, 0], [1, -1, 1]]) for (let i = 0; i <= seg; i++) { const u = (d ? seg - i : i) / seg * Math.PI / 2, x = sx * (a + r * Math.cos(u) ** (2 / n)), y = sy * (b + r * Math.sin(u) ** (2 / n)); first ? s.moveTo(x, y) : s.lineTo(x, y); first = false; }
  s.closePath(); return s;
}
function planUV(g, w, h) { const p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, p.getX(i) / w + .5, p.getY(i) / h + .5); return g; }
export function iphone(tex, L = 1.72, { teinte = '#a89f93', dos = '#8f877c' } = {}) {
  const G = new THREE.Group(), H = L * 2.085, e = L * .116, r = L * .175, b = e * .3;
  const ti = phys({ color: teinte, metalness: 1, roughness: .3, envMapIntensity: 1.25, clearcoat: .15 }), verre = phys({ color: '#030303', roughness: .06, metalness: 0, clearcoat: 1, clearcoatRoughness: .03 });
  const corps = new THREE.ExtrudeGeometry(contour(L - 2 * b, H - 2 * b, r - b), { depth: e - 2 * b, bevelEnabled: true, bevelThickness: b, bevelSize: b, bevelSegments: 6, curveSegments: 6 }); corps.translate(0, 0, -(e - 2 * b) / 2); G.add(new THREE.Mesh(corps, ti));
  const plaque = (ins, z, m, sens = 1) => { const w = L - 2 * ins, h = H - 2 * ins, g = planUV(new THREE.ShapeGeometry(contour(w, h, r - ins)), w, h), o = new THREE.Mesh(g, m); o.position.z = z; if (sens < 0) o.rotation.y = Math.PI; G.add(o); return o; };
  plaque(b * .62, e / 2 + .002, verre);
  const ecran = plaque(b * .62 + L * .02, e / 2 + .006, phys({ color: '#000', emissive: '#fff', emissiveMap: tex, emissiveIntensity: 1.12, roughness: .08, specularIntensity: .6 })); ecran.name = 'ecran';
  plaque(b * .8, -e / 2 - .002, phys({ color: dos, roughness: .42, clearcoat: .6, clearcoatRoughness: .35, metalness: .25 }), -1);
  // boutons et traits d'antenne
  const btn = (x, y, h) => { const m = new THREE.Mesh(new RoundedBoxGeometry(L * .022, h, e * .34, 3, L * .009), ti); m.position.set(x, y, 0); G.add(m); };
  btn(-L / 2, H * .315, L * .1); btn(-L / 2, H * .235, L * .175); btn(-L / 2, H * .135, L * .175); btn(L / 2, H * .2, L * .27);
  const tr = mat('#6d675f', .6); for (const s of [1, -1]) { for (const y of [H / 2 - r * 1.25, -H / 2 + r * 1.25]) { const m = new THREE.Mesh(new THREE.BoxGeometry(.006, L * .014, e * .72), tr); m.position.set(s * (L / 2 - .0005), y, 0); G.add(m); } }
  // bloc photo au dos
  const cam = new THREE.Group(), c = L * .47, bl = new THREE.Mesh(new THREE.ExtrudeGeometry(contour(c, c, c * .27), { depth: L * .016, bevelEnabled: true, bevelThickness: L * .012, bevelSize: L * .012, bevelSegments: 4 }), phys({ color: dos, roughness: .2, clearcoat: 1, metalness: .3 })); cam.add(bl);
  const disque = (x, y, ra, ep, m, z = 0) => { const o = new THREE.Mesh(new THREE.CylinderGeometry(ra, ra, ep, 40), m); o.rotation.x = Math.PI / 2; o.position.set(x, y, z + ep / 2); cam.add(o); return o; };
  const noir = phys({ color: '#05060a', roughness: .04, clearcoat: 1 }), bleu = phys({ color: '#0b1330', roughness: .05, clearcoat: 1, metalness: .4 });
  for (const [x, y] of [[-c * .2, c * .21], [-c * .2, -c * .21], [c * .21, 0]]) { disque(x, y, c * .185, L * .05, ti); disque(x, y, c * .155, L * .053, noir); disque(x, y, c * .075, L * .0545, bleu); disque(x, y, c * .035, L * .0555, noir); }
  disque(c * .24, c * .3, c * .05, L * .034, mat('#fff3d6', .3, 0, { emissive: '#fff3d6', emissiveIntensity: .15 })); disque(c * .24, -c * .3, c * .05, L * .034, noir);
  cam.position.set(L / 2 - c / 2 - L * .055, H / 2 - c / 2 - L * .055, -e / 2 - .001); cam.rotation.y = Math.PI; G.add(cam);
  ombre(G); ecran.castShadow = false; ecran.receiveShadow = false; G.userData = { ecran, H, e }; return G;
}
/** Barre d'état iOS + Dynamic Island, dessinées sur une toile de 786 px de large (2x). */
export function barreIOS(g, heure = '20:47', coul = '#fff') {
  const w = 786; g.save(); g.fillStyle = '#000'; rr(g, w / 2 - 126, 22, 252, 74, 37); g.fill(); const d = g.createRadialGradient(w / 2 + 86, 57, 2, w / 2 + 88, 59, 15); d.addColorStop(0, '#26315c'); d.addColorStop(.5, '#0c1022'); d.addColorStop(1, '#050507'); g.fillStyle = d; g.beginPath(); g.arc(w / 2 + 88, 59, 14, 0, 7); g.fill();
  g.fillStyle = coul; g.font = '700 34px Inter'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText(heure, 118, 62);
  for (let i = 0; i < 4; i++) { rr(g, 600 + i * 11, 70 - (9 + i * 5), 7.5, 9 + i * 5, 2.5); g.fill(); }
  g.lineWidth = 5; g.strokeStyle = coul; g.lineCap = 'round'; for (const r of [21, 12.5]) { g.beginPath(); g.arc(669, 72, r, -Math.PI * .75, -Math.PI * .25); g.stroke(); } g.beginPath(); g.arc(669, 69, 4, 0, 7); g.fill();
  g.globalAlpha = .45; g.lineWidth = 2.5; rr(g, 700, 49, 46, 23, 7.5); g.stroke(); rr(g, 748.5, 56, 3.5, 9, 2); g.fill(); g.globalAlpha = 1; rr(g, 703.5, 52.5, 34, 16, 4.5); g.fill(); g.restore();
}
export function indicateur(g, c = 'rgba(255,255,255,.9)') { g.fillStyle = c; rr(g, 786 / 2 - 135, 1704 - 24, 270, 9.5, 5); g.fill(); }

// ---------- table ----------
export const porcelaine = phys({ color: '#d9d3c6', roughness: .28, clearcoat: 1, clearcoatRoughness: .08 }), or = phys({ color: '#d9a545', roughness: .24, metalness: 1, envMapIntensity: 1.35 });
const profil = p => new THREE.CatmullRomCurve3(p.map(q => new THREE.Vector3(q[0], q[1], 0)), false, 'centripetal').getPoints(60).map(q => new THREE.Vector2(Math.max(0, q.x), q.y));
const gAss = new THREE.LatheGeometry(profil([[0, .09], [.9, .09], [1.14, .1], [1.24, .15], [1.42, .2], [1.72, .25], [1.9, .285], [1.925, .27], [1.88, .235], [1.6, .16], [1.2, .04], [1.05, 0], [0, 0]]), 110), gF1 = new THREE.TorusGeometry(1.9, .021, 8, 110), gF2 = new THREE.TorusGeometry(1.33, .008, 6, 90);
export function assiette(k = 1) { const G = new THREE.Group(), f = new THREE.Mesh(gF1, or), f2 = new THREE.Mesh(gF2, or); f.rotation.x = f2.rotation.x = Math.PI / 2; f.position.y = .283; f2.position.y = .183; G.add(new THREE.Mesh(gAss, porcelaine), f, f2); G.scale.setScalar(k); return ombre(G); }
const gSous = new THREE.LatheGeometry(profil([[0, .03], [1.9, .03], [2.1, .05], [2.35, .11], [2.52, .13], [2.54, .11], [2.4, .06], [2.1, 0], [0, 0]]), 110);
export function sousAssiette() { return ombre(new THREE.Group().add(new THREE.Mesh(gSous, phys({ color: '#b98a3a', roughness: .38, metalness: 1 })))); }
function couvert(points, trous, courbe) {
  const s = new THREE.Shape(); points.forEach(([x, z], i) => (i ? s.lineTo(x, z) : s.moveTo(x, z))); s.closePath(); for (const t of trous) { const h = new THREE.Path(); t.forEach(([x, z], i) => (i ? h.lineTo(x, z) : h.moveTo(x, z))); h.closePath(); s.holes.push(h); }
  const g = new THREE.ExtrudeGeometry(s, { depth: .022, bevelEnabled: true, bevelThickness: .014, bevelSize: .014, bevelSegments: 3, steps: 1 }), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), z = p.getY(i), y = p.getZ(i); p.setXYZ(i, x, y + courbe(z), -z); } g.computeVertexNormals(); return g;
}
const sym = d => [...d, ...d.map(([x, z]) => [-x, z]).reverse()], lisse = (d, n = 60) => new THREE.CatmullRomCurve3(d.map(q => new THREE.Vector3(q[0], q[1], 0))).getPoints(n).map(q => [Math.max(.001, q.x), q.y]);
const mancheZ = [[.02, -1.62], [.085, -1.55], [.1, -1.3], [.078, -.7], [.045, 0], [.042, .35]];
const gFour = couvert(sym([...lisse([...mancheZ, [.09, .52], [.165, .72], [.175, .95]], 70), [.172, 1.45], [.15, 1.5], [.122, 1.45], [.118, .98], [.088, .98], [.084, 1.45], [.056, 1.5], [.03, 1.45], [.028, .98]]), [], z => .1 + .05 * Math.cos(z * 1.7) + (z > .5 ? .07 * Math.sin((z - .5) * 3) : 0));
const gCout = couvert([[-.05, -1.62], [.05, -1.62], [.09, -1.5], [.085, -.7], [.06, -.1], [.075, 0], [.13, .25], [.14, .9], [.1, 1.45], [-.02, 1.72], [-.05, 1.65], [-.055, 0], [-.075, -.1], [-.085, -.7], [-.09, -1.5]], [], () => .06);
export const fourchette = () => ombre(new THREE.Group().add(new THREE.Mesh(gFour, or))), couteau = () => ombre(new THREE.Group().add(new THREE.Mesh(gCout, or)));
export function serviette(tissu) { const G = new THREE.Group(); [[.98, .06, 2.7, 0, .03, 0, 0], [.9, .06, 2.6, .02, .085, .02, .012]].forEach(([a, b, c, x, y, z, r]) => { const m = new THREE.Mesh(new RoundedBoxGeometry(a, b, c, 4, .028), tissu); m.position.set(x, y, z); m.rotation.y = r; G.add(m); }); return ombre(G); }
const verreM = new THREE.MeshPhysicalMaterial({ color: '#fff', roughness: .02, metalness: 0, transparent: true, opacity: .16, envMapIntensity: 2.6, clearcoat: 1, side: THREE.DoubleSide, depthWrite: false });
const gVerre = new THREE.LatheGeometry(profil([[0, .02], [.55, .03], [.6, .05], [.5, .075], [.12, .13], [.055, .3], [.05, 1.1], [.09, 1.28], [.4, 1.5], [.6, 1.85], [.62, 2.2], [.52, 2.75], [.505, 2.76], [.6, 2.2], [.575, 1.87], [.38, 1.56], [0, 1.4]]), 64), gVin = new THREE.LatheGeometry(profil([[0, 1.4], [.36, 1.56], [.55, 1.86], [.585, 2.05], [0, 2.05]]), 48);
export function verre(vin = '#4a0410') { const G = new THREE.Group(), v = new THREE.Mesh(gVin, phys({ color: vin, roughness: .12, clearcoat: .3, envMapIntensity: .35 })), g = new THREE.Mesh(gVerre, verreM); g.renderOrder = 3; G.add(v, g); ombre(G); g.castShadow = false; return G; }

// ---------- sapin, boules, cadeaux ----------
function brindille() {
  const P = [], C = [], c1 = new THREE.Color('#16361f'), c2 = new THREE.Color('#5d8f56'), c3 = new THREE.Color('#cfdfd8'), v = new THREE.Vector3(), q = new THREE.Quaternion(), Y = new THREE.Vector3(0, 1, 0), E = new THREE.Euler();
  const branche = (o, dir, L, n, k) => { for (let i = 0; i < n; i++) { const s = (i + .5) / n, base = o.clone().addScaledVector(dir, L * s); base.y -= .1 * L * s * s; const cote = i % 2 ? 1 : -1, a = (.55 + rnd(i + k) * .5), l = (.2 + rnd(i + k + 9) * .1) * (1 - s * .45), haut = (rnd(i + k + 4) - .3) * .9;
    const lat = new THREE.Vector3().crossVectors(dir, Y).normalize().multiplyScalar(cote); const d = dir.clone().multiplyScalar(Math.cos(a)).addScaledVector(lat, Math.sin(a)).addScaledVector(Y, haut * .6).normalize(), w = new THREE.Vector3().crossVectors(d, Y).normalize().multiplyScalar(.0105), t = base.clone().addScaledVector(d, l), h = new THREE.Vector3(0, .008, 0);
    const f = rnd(i + k + 21) > .78 ? c3 : c2; for (const tri of [[base.clone().add(w), t, base.clone().add(h)], [base.clone().add(h), t, base.clone().sub(w)], [base.clone().sub(w), t, base.clone().add(w)]]) tri.forEach((x, j) => { P.push(x.x, x.y, x.z); const c = j === 1 ? f : c1; C.push(c.r, c.g, c.b); }); } };
  const o = new THREE.Vector3(), X = new THREE.Vector3(1, .05, 0).normalize(); branche(o, X, 1.25, 84, 1);
  for (const [s, a, L] of [[.2, .8, .6], [.34, -.75, .62], [.5, .7, .5], [.64, -.68, .44], [.78, .6, .32]]) branche(new THREE.Vector3(1.25 * s, 0, 0), new THREE.Vector3(Math.cos(a), .06, Math.sin(a)).normalize(), L, 40, 50 + s * 90);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('color', new THREE.Float32BufferAttribute(C, 3)); g.computeVertexNormals();
  const n = g.attributes.normal; for (let i = 0; i < n.count; i++) { v.fromBufferAttribute(n, i); if (v.y < 0) v.negate(); v.y += .8; v.normalize(); n.setXYZ(i, v.x, v.y, v.z); } return g;
}
/** Guirlande de sapin : ligne(z) donne x. */
export function guirlande(z0, z1, ligne, n = 190) {
  const im = new THREE.InstancedMesh(brindille(), new THREE.MeshLambertMaterial({ vertexColors: true, side: THREE.DoubleSide }), n), M = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), c = new THREE.Color();
  for (let i = 0; i < n; i++) { const u = i / n, z = lerp(z0, z1, u), x = ligne(z), s = i % 2 ? 1 : -1; e.set((rnd(i) - .5) * .5, Math.PI / 2 + s * (.35 + rnd(i + 5) * .75) + (rnd(i + 2) > .85 ? Math.PI : 0), .06 + rnd(i + 8) * .42, 'YXZ'); q.setFromEuler(e); M.compose(new THREE.Vector3(x + (rnd(i + 4) - .5) * .28, .05 + rnd(i + 6) * .15, z), q, new THREE.Vector3().setScalar(.72 + rnd(i + 3) * .45)); im.setMatrixAt(i, M); im.setColorAt(i, c.setScalar(.75 + rnd(i + 12) * .6)); }
  im.castShadow = im.receiveShadow = true; im.frustumCulled = false; return im;
}
const paillette = toile(256, 256, g => { g.fillStyle = '#8080ff'; g.fillRect(0, 0, 256, 256); for (let i = 0; i < 9000; i++) { g.fillStyle = `rgb(${60 + rnd(i) * 136},${60 + rnd(i + 1.3) * 136},255)`; g.fillRect(rnd(i * 1.7) * 256, rnd(i * 2.9) * 256, 2, 2); } }); paillette.colorSpace = THREE.NoColorSpace; paillette.wrapS = paillette.wrapT = THREE.RepeatWrapping; paillette.repeat.set(4, 3);
const bMat = [phys({ color: '#a30d1e', roughness: .12, clearcoat: 1, metalness: .35, envMapIntensity: 1.5 }), phys({ color: '#d8a23c', roughness: .42, metalness: 1, normalMap: paillette, envMapIntensity: 1.6 }), phys({ color: '#e8e2d6', roughness: .5, clearcoat: .3 }), phys({ color: '#7a0a18', roughness: .55, metalness: .5, normalMap: paillette }), phys({ color: '#0f5a38', roughness: .1, clearcoat: 1, metalness: .4, envMapIntensity: 1.5 }), phys({ color: '#caa24e', roughness: .1, metalness: 1, envMapIntensity: 1.5 })];
const gBoule = new THREE.SphereGeometry(1, 40, 28), gCap = new THREE.CylinderGeometry(.2, .22, .2, 20, 1), gAnn = new THREE.TorusGeometry(.12, .022, 8, 20);
export function boule(r, k, incl = 0) { const G = new THREE.Group(), c = new THREE.Mesh(gCap, or), a = new THREE.Mesh(gAnn, or); c.position.y = 1.04; a.position.y = 1.24; G.add(new THREE.Mesh(gBoule, bMat[k % bMat.length]), c, a); G.scale.setScalar(r); G.rotation.set(incl, k, incl * .8); return ombre(G); }
export function etoile(r = .3) { const s = new THREE.Shape(); for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 + Math.PI / 2, q = i % 2 ? r * .45 : r; i ? s.lineTo(Math.cos(a) * q, Math.sin(a) * q) : s.moveTo(Math.cos(a) * q, Math.sin(a) * q); } s.closePath(); return ombre(new THREE.Mesh(new THREE.ExtrudeGeometry(s, { depth: .04, bevelEnabled: true, bevelThickness: .03, bevelSize: .03, bevelSegments: 2 }), or)); }
export const satin = c => phys({ color: c, roughness: .34, sheen: 1, sheenColor: new THREE.Color(c).lerp(new THREE.Color('#fff'), .4), side: THREE.DoubleSide, envMapIntensity: 1.2 });
export function noeud(m, k = 1) {
  const G = new THREE.Group(), boucle = (sens, ry, kk) => { const n = 48, pos = [], idx = [], uv = []; for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2, r = 1.02 * Math.abs(Math.sin(a / 2)) ** .7, X = sens * r * Math.sin(a / 2) * 1.05, Y = .62 * Math.sin(a) * r + .12 * r, w = .13 + .1 * r; for (const s of [-1, 0, 1]) { pos.push(X, Y + (s ? 0 : .02), s * w); uv.push(i / n, (s + 1) / 2); } if (i < n) for (const j of [0, 1]) { const q = i * 3 + j; idx.push(q, q + 1, q + 3, q + 1, q + 4, q + 3); } } const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(uv, 2)); g.setIndex(idx); g.computeVertexNormals(); const o = new THREE.Mesh(g, m); o.rotation.y = ry; o.scale.setScalar(kk); return o; };
  G.add(boucle(1, .5, 1), boucle(-1, .5, 1), boucle(1, -.6, .8), boucle(-1, -.6, .8)); const c = new THREE.Mesh(new THREE.SphereGeometry(.17, 24, 16), m); c.scale.set(1.2, .8, 1); c.position.y = .08; G.add(c);
  for (const s of [1, -1]) { const g = new THREE.PlaneGeometry(.3, 1.25, 2, 16), p = g.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, Math.sin(p.getY(i) * 4 + s) * .07); g.computeVertexNormals(); const o = new THREE.Mesh(g, m); o.position.set(s * .42, .02, .62); o.rotation.set(-Math.PI / 2 + .06, 0, s * .55); G.add(o); } G.scale.setScalar(k); return ombre(G);
}
export function cadeau(l, h, p, papier, ruban) { const G = new THREE.Group(), b = new THREE.Mesh(new RoundedBoxGeometry(l, h, p, 3, .035), papier), r = satin(ruban), w = Math.min(l, p) * .16; b.position.y = h / 2; const a = new THREE.Mesh(new THREE.BoxGeometry(w, h + .02, p + .02), r), c = new THREE.Mesh(new THREE.BoxGeometry(l + .02, h + .02, w), r); a.position.y = c.position.y = h / 2 + .002; const n = noeud(r, Math.min(l, p) * .42); n.position.y = h + .03; G.add(b, a, c, n); return ombre(G); }
export function papier(fond, motif, dessin = 'pois') { const t = toile(512, 512, g => { g.fillStyle = fond; g.fillRect(0, 0, 512, 512); g.fillStyle = g.strokeStyle = motif; for (let y = 0; y < 8; y++) for (let x = 0; x < 8; x++) { const X = x * 64 + (y % 2 ? 32 : 0) + 16, Y = y * 64 + 32; if (dessin === 'pois') { g.beginPath(); g.arc(X, Y, 7, 0, 7); g.fill(); } else { g.lineWidth = 3; for (let k = 0; k < 3; k++) { g.save(); g.translate(X, Y); g.rotate(k * Math.PI / 3); g.beginPath(); g.moveTo(-15, 0); g.lineTo(15, 0); g.moveTo(9, -5); g.lineTo(13, 0); g.lineTo(9, 5); g.moveTo(-9, -5); g.lineTo(-13, 0); g.lineTo(-9, 5); g.stroke(); g.restore(); } } } }); t.wrapS = t.wrapT = THREE.RepeatWrapping; return phys({ map: t, roughness: .45, clearcoat: .35, clearcoatRoughness: .3 }); }
export class Boite extends THREE.BufferGeometry { // boîte à bords arrondis, texture à plat vue du dessus
  constructor(l, h, p, r) { super(); this.copy(new RoundedBoxGeometry(l, h, p, 4, r)); const a = this.attributes.position, uv = this.attributes.uv; for (let i = 0; i < a.count; i++) uv.setXY(i, a.getX(i) / l + .5, a.getZ(i) / p + .5); }
}

// étiquette de prix en carton, avec son œillet et sa ficelle
export function etiquette(txt, k = 1, l = txt.length > 3 ? 2.35 : txt.length > 1 ? 1.5 : 1.15) {
  const long = txt.length > 3, h = 1, G = new THREE.Group(), s = new THREE.Shape(), a = l / 2, b = h / 2, c = .3;
  s.moveTo(-a + c, -b); s.lineTo(a - .08, -b); s.quadraticCurveTo(a, -b, a, -b + .08); s.lineTo(a, b - .08); s.quadraticCurveTo(a, b, a - .08, b); s.lineTo(-a + c, b); s.lineTo(-a, b - c); s.lineTo(-a, -b + c); s.closePath(); const trou = new THREE.Path(); trou.absarc(-a + .24, 0, .075, 0, Math.PI * 2, true); s.holes.push(trou);
  const geo = new THREE.ExtrudeGeometry(s, { depth: .05, bevelEnabled: true, bevelSize: .012, bevelThickness: .012, bevelSegments: 3, curveSegments: 24 }), uv = geo.attributes.uv, p = geo.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, (p.getX(i) + a) / l, (p.getY(i) + b) / h);
  const tx = toile(Math.round(620 * l), 620, (g, w, hh) => { g.fillStyle = '#ffcf1f'; g.fillRect(0, 0, w, hh); for (let i = 0; i < 9000; i++) { g.fillStyle = rnd(i) > .5 ? 'rgba(255,240,170,.10)' : 'rgba(150,90,0,.07)'; g.fillRect(rnd(i * 1.7) * w, rnd(i * 2.3) * hh, 5 + rnd(i) * 9, 1.6); } g.strokeStyle = 'rgba(60,34,2,.75)'; g.lineWidth = 7; g.setLineDash([30, 20]); g.beginPath(); g.moveTo(270, 42); g.lineTo(w - 42, 42); g.lineTo(w - 42, hh - 42); g.lineTo(270, hh - 42); g.stroke(); g.fillStyle = '#231505'; g.textAlign = 'center'; g.textBaseline = 'middle'; let q = long ? 400 : 440; do g.font = `800 ${q}px Barlow`; while (g.measureText(txt).width > w - 370 && (q -= 10) > 80); g.fillText(txt, w / 2 + 88, hh / 2 + 20); });
  const m = new THREE.Mesh(geo, [new THREE.MeshPhysicalMaterial({ map: tx, roughness: .5, clearcoat: .25, clearcoatRoughness: .4, emissive: '#fff', emissiveMap: tx, emissiveIntensity: .1 }), mat('#c98f12', .7)]); G.add(m);
  const an = new THREE.Mesh(new THREE.TorusGeometry(.1, .024, 10, 30), or); an.position.set(-a + .24, 0, .066); G.add(an);
  const fil = new THREE.CatmullRomCurve3([[-a + .24, 0, .09], [-a + .02, .12, .2], [-a - .22, -.05, .16], [-a - .42, -.34, .1], [-a - .62, -.47, .2], [-a - .9, -.49, .05]].map(q => new THREE.Vector3(...q))); G.add(new THREE.Mesh(new THREE.TubeGeometry(fil, 50, .017, 8), mat('#a3142a', .7)));
  G.scale.setScalar(k); G.userData = { b: b * k }; return ombre(G);
}
/** Modèle entier (plusieurs morceaux qui restent à leur place), remis à la hauteur voulue, posé à y = 0. */
export async function entier(n, hauteur) {
  const g = await new GLTFLoader().loadAsync(`${B}${n}/${n}.gltf`), o = g.scene; o.updateMatrixWorld(true); const b = new THREE.Box3().setFromObject(o), G = new THREE.Group();
  o.position.set(-(b.min.x + b.max.x) / 2, -b.min.y, -(b.min.z + b.max.z) / 2); G.add(o); G.scale.setScalar(hauteur / (b.max.y - b.min.y)); return ombre(G);
}
