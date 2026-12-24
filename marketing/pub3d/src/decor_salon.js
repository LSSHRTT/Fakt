// Le salon de Noël : table en bois, chemin en lin, sapin, bougeoirs en laiton, verres, cadeaux, devant une vraie photo de salon.
import * as S from './studio.js';
import * as O from './objets.js';
const { THREE, rnd, mat, ombre, toile, lerp } = S;
export const ligne = z => Math.sin(z * .55) * .5 + .15;
function chemin(l, L, z, dessin) { // tissu avec de légers plis
  const g = new THREE.PlaneGeometry(l, L, 26, 260), p = g.attributes.position; g.rotateX(-Math.PI / 2);
  for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getZ(i); p.setY(i, .02 + .016 * Math.sin(x * 2.1 + y * .9) * Math.sin(y * 1.7 + 1) + .012 * Math.sin(y * 4.3 + x * 3) * Math.sin(y * .37) + (Math.abs(x) > l / 2 - .06 ? .012 : 0)); } g.computeVertexNormals();
  const t = toile(512, 1024, (c, w, h) => dessin(c, w, h)); t.wrapT = THREE.RepeatWrapping; t.repeat.set(1, L / (2 * l)); return { g, t, z };
}
export async function salon(R, scene, { z0 = 99 } = {}) { // z0 : où commence le sapin (pour laisser la place à un objet devant)
  const [photo, bois, lin, chand, bout] = await Promise.all([O.decorPhoto(R, 'christmas_photo_studio_01', .614, { fond: .85, plafond: 26 }), O.matiere('wood_table_001', 2.2, 5, { roughness: .8, clearcoat: .35, clearcoatRoughness: .25, envMapIntensity: .9 }), O.matiere('rough_linen', 5, 40, { roughness: 1, sheen: .5, sheenRoughness: .8 }), O.modele('brass_candleholders', { brass_candleholder_01: 3.3, brass_candleholder_02: 5.0, brass_candleholder_03: 8.6 }), O.modele('wine_bottles_01', 6.4)]);
  const soir = new THREE.Group(); scene.add(soir); soir.add(photo.sphere);
  const table = new THREE.Mesh(new O.Boite(17, .6, 31, .12), bois); table.position.set(0, -.3, -2.2); table.receiveShadow = true; scene.add(table);
  const c = chemin(4.3, 31.1, 0, (g, w, h) => { g.fillStyle = '#d8cdb8'; g.fillRect(0, 0, w, h); for (let i = 0; i < 26000; i++) { g.fillStyle = rnd(i) > .5 ? 'rgba(255,250,238,.13)' : 'rgba(96,78,52,.11)'; const v = rnd(i + 3) > .5; g.fillRect(rnd(i * 1.7) * w, rnd(i * 2.3) * h, v ? 34 : 1.6, v ? 1.6 : 34); } g.fillStyle = 'rgba(146,18,34,.92)'; for (const [x, e] of [[30, 16], [54, 5], [w - 46, 16], [w - 59, 5]]) g.fillRect(x, 0, e, h); });
  const mc = lin.clone(); mc.map = c.t; const tissu = new THREE.Mesh(c.g, mc); tissu.position.set(.15, .005, -2.2); tissu.receiveShadow = true; soir.add(tissu);
  const rouge = lin.clone(); rouge.map = null; rouge.color.set('#8e1524'); rouge.normalMap = lin.normalMap.clone(); rouge.normalMap.repeat.set(2, 5);
  // sapin, boules, étoiles, petites ampoules
  soir.add(O.guirlande(Math.min(8.2, z0), -17, ligne, z0 > 8 ? 210 : 160));
  for (let i = 0; i < 30; i++) { const z = 7.6 - i * .82; if (z > z0) continue; const r = .17 + rnd(i + 50) * .17, b = O.boule(r, i + (i % 3), 1.1 + rnd(i) * .6); b.position.set(ligne(z) + (rnd(i + 40) - .5) * 1.05, r + .1, z); soir.add(b); }
  for (let i = 0; i < 16; i++) { const z = 7.2 - i * 1.5; if (z > z0) continue; const e = O.etoile(.16 + rnd(i) * .1); e.position.set(ligne(z) + (i % 2 ? 1 : -1) * (.95 + rnd(i + 2) * .5), .06, z); e.rotation.set(-Math.PI / 2, 0, rnd(i) * 6); soir.add(e); }
  const amp = new THREE.MeshBasicMaterial({ color: new THREE.Color('#ffb84d').multiplyScalar(3.4) }), gA = new THREE.SphereGeometry(.045, 12, 8), halos = [];
  for (let i = 0; i < 46; i++) { const z = 7.9 - i * .54; if (z > z0) continue; const a = new THREE.Mesh(gA, amp), h = S.lueur('#ffa53c', .3, .5); a.position.set(ligne(z) + Math.sin(i * 2.1) * .42, .3 + rnd(i) * .12, z); a.scale.y = 1.5; h.position.copy(a.position); halos.push(h); soir.add(a, h); }
  // bougeoirs : flammes vives + halo + lumière
  const lum = [], flammes = [];
  const pose = (n, x, z, ry, forts) => { const G = chand[n].clone(true); G.position.set(x, 0, z); G.rotation.y = ry; soir.add(G); G.updateMatrixWorld(true);
    G.traverse(m => { if (m.isMesh && /flame/.test(m.material.name)) { m.castShadow = m.receiveShadow = false; m.material = new THREE.MeshBasicMaterial({ map: m.material.map, color: new THREE.Color(4.2, 3.0, 1.7), transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, side: THREE.DoubleSide }); m.renderOrder = 4;
      const p = m.geometry.attributes.position, pts = []; const v = new THREE.Vector3(); for (let i = 0; i < p.count; i += 1) { v.fromBufferAttribute(p, i).applyMatrix4(m.matrixWorld); const q = pts.find(a => Math.hypot(a.x - v.x, a.z - v.z) < .3); q ? (q.y += v.y, q.n++) : pts.push({ x: v.x, y: v.y, z: v.z, n: 1 }); }
      for (const q of pts) { const h = S.lueur('#ff9a3c', .62, .62); h.position.set(q.x, q.y / q.n, q.z); flammes.push(h); soir.add(h); } const s = pts.reduce((a, q) => ({ x: a.x + q.x / pts.length, y: a.y + q.y / q.n / pts.length, z: a.z + q.z / pts.length }), { x: 0, y: 0, z: 0 });
      if (forts) { const l = new THREE.PointLight('#ffb277', forts, 13, 1.8); l.position.set(s.x, s.y + .35, s.z); l.userData.i = forts; lum.push(l); soir.add(l); } } }); return G; };
  pose('brass_candleholder_01', 3.9, 1.4, .3, 0); pose('brass_candleholder_02', -3.9, -1.2, .5, 24); pose('brass_candleholder_01', 3.7, -6.2, 1, 0); pose('brass_candleholder_03', -4.4, -12.4, .4, 40); pose('brass_candleholder_02', 3.9, -11.4, -.3, 24);
  // bouteilles, verres, cadeaux
  const put = (o, x, z, ry = 0, y = 0) => { o.position.set(x, y, z); o.rotation.y = ry; soir.add(o); return o; };
  put(bout.wine_bottles_01_champagne, 5.4, -8.8, .4); put(bout.wine_bottles_01_bordeaux, -5.6, -7.4, 2.4);
  for (const [x, z] of [[-3.15, -5.2], [4.3, -5.0], [1.5, -10.4], [-4.7, 1.0]]) put(O.verre(), x, z);
  put(O.cadeau(2.3, 1.5, 1.9, O.papier('#8c1424', '#e7c987', 'neige'), '#d9b060'), 3.2, -14.2, .4); put(O.cadeau(1.5, 1.1, 1.5, O.papier('#f0e9da', '#b01a2c', 'pois'), '#a3142a'), 1.3, -15.0, -.3); put(O.cadeau(2.0, 2.3, 1.6, O.papier('#154a33', '#e7c987', 'neige'), '#c9a052'), 5.2, -13.0, -.2);
  return { soir, table, photo, rouge, put, lin, chemin, maj(t) { lum.forEach((l, i) => (l.intensity = l.userData.i * (.86 + .14 * Math.sin(t * 9 + i * 2) * Math.sin(t * 5.3 + i)))); flammes.forEach((h, i) => { const v = .92 + .1 * Math.sin(t * 11 + i * 1.7) * Math.sin(t * 6.1 + i); h.scale.set(1.1 * v, 1.7 * v, 1); }); } };
}
/** Trois lumières : projecteur à ombre douce, « ciel » qui creuse les contacts, contre-jour. Déplacées à chaque sous-image. */
export function lumieres(scene) {
  const proj = (l, d, far) => { l.castShadow = true; l.shadow.mapSize.set(2048, 2048); l.shadow.bias = -.0004; l.shadow.normalBias = .025; l.shadow.radius = 2; const c = l.shadow.camera; if (c.isOrthographicCamera) { c.left = c.bottom = -d; c.right = c.top = d; c.near = 1; c.far = far; } scene.add(l, l.target); return l; };
  const cle = proj(new THREE.SpotLight('#ffd0a0', 520, 60, .66, .8, 2)), ciel = proj(new THREE.DirectionalLight('#ffd9b4', .9), 11, 60), contre = new THREE.DirectionalLight('#ff9a55', .8); contre.position.set(5, 6, -16); scene.add(contre); const amb = new THREE.HemisphereLight('#ffe9d2', '#5a3a24', .7); scene.add(amb);
  const L = { cle, ciel, contre, amb, centre: new THREE.Vector3(0, 0, 0), pos: new THREE.Vector3(-7, 14, 8), sous(i, N) { const a = i * 2.39996, r = Math.sqrt((i + .5) / N); { const k = L.doux ?? 1; cle.position.set(L.pos.x + Math.cos(a) * r * 1.5 * k, L.pos.y + Math.sin(a) * r * 1.2 * k, L.pos.z + Math.sin(a) * r * 1.3 * k); }; cle.target.position.copy(L.centre); const b = i * 2.39996 + 1, q = Math.sqrt((i + .5) / N) * .93; ciel.position.set(L.centre.x + Math.cos(b) * q * 26, L.centre.y + Math.sqrt(1 - q * q) * 26, L.centre.z + Math.sin(b) * q * 26); ciel.target.position.copy(L.centre); } }; return L;
}
