// Le réveillon : le carton « 2026 », l'horloge à minuit moins une, les chapeaux pointus, les serpentins, les confettis, la flûte et la guirlande.
import * as S from './studio.js';
import { or } from './objets.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
const { THREE, rnd, ombre, toile, rr, lerp } = S;
const phys = o => new THREE.MeshPhysicalMaterial(o), V = (x, y, z) => new THREE.Vector3(x, y, z);
export const FETE = ['#ffd92e', '#19c37d', '#ef3f5f', '#2f8fff', '#ff8a2a', '#fff6e2'];

/** Horloge murale de rayon R, réglée à heure:minute. */
export function horloge(R, heure, minute) {
  const G = new THREE.Group(), cadran = toile(1600, 1600, g => {
    const d = g.createRadialGradient(800, 700, 100, 800, 800, 800); d.addColorStop(0, '#fffdf4'); d.addColorStop(.8, '#f8eed4'); d.addColorStop(1, '#dcc99c'); g.fillStyle = d; g.fillRect(0, 0, 1600, 1600); g.translate(800, 800);
    for (let i = 0; i < 60; i++) { g.save(); g.rotate(i * Math.PI / 30); g.fillStyle = '#1d2140'; const f = i % 5 === 0; rr(g, f ? -9 : -4, -738, f ? 18 : 8, f ? 74 : 44, 4); g.fill(); g.restore(); }
    g.fillStyle = '#1d2140'; g.textAlign = 'center'; g.textBaseline = 'middle'; for (let i = 1; i <= 12; i++) { const a = i * Math.PI / 6; g.font = `800 ${i % 3 ? 168 : 218}px Barlow`; g.fillText(i, Math.sin(a) * 572, -Math.cos(a) * 572 + 10); }
  });
  const disque = new THREE.Mesh(new THREE.CircleGeometry(R, 120), phys({ map: cadran, roughness: .55, clearcoat: .5, clearcoatRoughness: .12 })), profil = [[1.0, .1], [1.03, .2], [1.09, .25], [1.15, .2], [1.18, .06], [1.18, -.16]].map(([x, y]) => new THREE.Vector2(x * R, y * R * .8)), cercle = new THREE.Mesh(new THREE.LatheGeometry(profil, 140), or.clone()); cercle.material.side = THREE.DoubleSide; cercle.rotation.x = Math.PI / 2; G.add(disque, cercle);
  const aiguille = (l, e, a, z, coul) => { const m = new THREE.Mesh(new RoundedBoxGeometry(e, l * 1.18, .05, 4, Math.min(e * .45, .024)), phys({ color: coul, roughness: .3, clearcoat: .8 })), P = new THREE.Group(); m.position.y = l * .41; P.add(m); P.position.z = z; P.rotation.z = -a; G.add(P); };
  aiguille(R * .42, R * .085, (heure % 12 + minute / 60) * Math.PI / 6, .07, '#d5283f'); aiguille(R * .6, R * .042, minute * Math.PI / 30, .16, '#171a33'); const axe = new THREE.Mesh(new THREE.CylinderGeometry(R * .075, R * .075, .16, 40), or); axe.rotation.x = Math.PI / 2; axe.position.z = .16; G.add(axe); return ombre(G);
}

/** Carton ouvert (l × h × p), base en y = 0. devant(g, w, h) dessine sur la face avant. */
export function carton(l, h, p, devant) {
  const G = new THREE.Group(), e = .085, kraft = (w, H, f, graine = 1) => toile(w, H, g => { g.fillStyle = '#c4935a'; g.fillRect(0, 0, w, H); for (let i = 0; i < 5200; i++) { g.fillStyle = rnd(i + graine) > .5 ? 'rgba(96,58,22,.07)' : 'rgba(255,226,178,.08)'; g.fillRect(rnd(i * 1.7 + graine) * w, rnd(i * 2.9 + graine) * H, 6 + rnd(i) * 60, 1.6); } for (let x = 0; x < w; x += 13) { g.fillStyle = 'rgba(80,46,14,.045)'; g.fillRect(x, 0, 5, H); } const d = g.createLinearGradient(0, 0, 0, H); d.addColorStop(0, 'rgba(255,230,190,.16)'); d.addColorStop(.5, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(70,36,8,.28)'); g.fillStyle = d; g.fillRect(0, 0, w, H); f?.(g, w, H); });
  // la tranche ondulée du carton
  const onde = toile(1024, 32, (g, w, H) => { g.fillStyle = '#e0b47c'; g.fillRect(0, 0, w, H); g.strokeStyle = '#8a5a26'; g.lineWidth = 5; g.beginPath(); for (let x = 0; x <= w; x += 2) g.lineTo(x, H / 2 + Math.sin(x * .19) * 9); g.stroke(); g.fillStyle = '#b07f45'; g.fillRect(0, 0, w, 4); g.fillRect(0, H - 4, w, 4); }), mo = phys({ map: onde, roughness: .95 }), uni = t => phys({ map: t, roughness: .88, sheen: .2 });
  const planche = (a, b, t) => { const m = uni(t); return new THREE.Mesh(new THREE.BoxGeometry(a, b, e), [mo, mo, mo, mo, m, m]); }, vide = kraft(1024, 512, null, 5);
  const av = planche(l, h, kraft(2048, Math.round(2048 * h / l), devant)); av.position.set(0, h / 2, p / 2); const ar = planche(l, h, vide); ar.position.set(0, h / 2, -p / 2); G.add(av, ar);
  for (const s of [-1, 1]) { const c = planche(p, h, vide); c.rotation.y = Math.PI / 2; c.position.set(s * (l / 2 - e / 2), h / 2, 0); G.add(c); const v = planche(p - .1, .95, vide), P = new THREE.Group(); v.position.y = .475; P.add(v); P.rotation.order = 'YXZ'; P.rotation.set(0, Math.PI / 2, 0); const Q = new THREE.Group(); Q.add(P); Q.position.set(s * (l / 2 - e / 2), h, 0); Q.rotation.z = -s * 1.02; G.add(Q); }
  const v = planche(l - .1, 1.0, vide), P = new THREE.Group(); v.position.y = .5; P.add(v); P.position.set(0, h, -p / 2); P.rotation.x = -.5; G.add(P); return ombre(G);
}

/** Chapeau pointu en papier, base en y = 0. motif : 'spirale' | 'pois' | 'etoiles'. */
export function chapeauPointu(c1, c2, motif, R = .5, h = 1.05) {
  const G = new THREE.Group(), t = toile(1024, 768, (g, w, H) => { g.fillStyle = c1; g.fillRect(0, 0, w, H); g.fillStyle = c2;
    if (motif === 'spirale') for (let i = -2; i < 9; i++) { g.beginPath(); g.moveTo(-10, i * 150); g.lineTo(w + 10, i * 150 + 150); g.lineTo(w + 10, i * 150 + 222); g.lineTo(-10, i * 150 + 72); g.fill(); }
    else for (let y = 0; y < 7; y++) for (let x = 0; x < 9; x++) { const X = (x + (y % 2) / 2) * w / 8, Y = 50 + y * 112; g.beginPath(); if (motif === 'pois') g.arc(X, Y, 28, 0, 7); else for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 - Math.PI / 2, q = i % 2 ? 17 : 40; g.lineTo(X + Math.cos(a) * q, Y + Math.sin(a) * q); } g.fill(); } });
  const cone = new THREE.Mesh(new THREE.CylinderGeometry(.015, R, h, 72, 1, true), phys({ map: t, roughness: .32, clearcoat: .7, clearcoatRoughness: .2, side: THREE.DoubleSide })); cone.position.y = h / 2; G.add(cone);
  // frange en papier et pompon de rubans
  const frange = (n, r, l, coul, y, etale) => { const m = phys({ color: coul, roughness: .45, side: THREE.DoubleSide, sheen: .5 }); for (let i = 0; i < n; i++) { const a = i / n * Math.PI * 2, b = new THREE.Mesh(new THREE.PlaneGeometry(.05, l), m); b.position.set(Math.sin(a) * r, y, Math.cos(a) * r); b.rotation.set(etale * (.7 + rnd(i) * .6), a, 0, 'YXZ'); G.add(b); } };
  frange(46, R + .015, .15, c2, .02, .5); const pom = new THREE.Group(), mp = [c1, c2].map(c => phys({ color: c, roughness: .5, side: THREE.DoubleSide, sheen: .6 })); for (let i = 0; i < 90; i++) { const b = new THREE.Mesh(new THREE.PlaneGeometry(.028, .27), mp[i % 2]), a = rnd(i) * 6.28, u = rnd(i + 90) * 2 - .75, q = new THREE.Group(); b.position.y = .13; b.rotation.y = rnd(i + 5) * 3; q.add(b); q.rotation.set(Math.acos(Math.max(-1, Math.min(1, u))), a, 0, 'YXZ'); pom.add(q); } pom.position.y = h - .02; G.add(pom); return G;
}

/** Serpentin : ruban de papier enroulé le long d'une courbe. */
export function serpentin(points, coul, { tours = 9, r = .22, large = .13, serre = 0 } = {}) {
  const c = new THREE.CatmullRomCurve3(points.map(p => V(...p))), n = tours * 34, P = [], I = [], F = c.computeFrenetFrames(n, false);
  for (let i = 0; i <= n; i++) { const u = i / n, a = u * tours * Math.PI * 2, q = c.getPointAt(u), rr2 = r * lerp(1, .55, serre * u), T = F.tangents[i]; q.addScaledVector(F.normals[i], Math.cos(a) * rr2).addScaledVector(F.binormals[i], Math.sin(a) * rr2); P.push(q.x - T.x * large / 2, q.y - T.y * large / 2, q.z - T.z * large / 2, q.x + T.x * large / 2, q.y + T.y * large / 2, q.z + T.z * large / 2); if (i < n) { const k = i * 2; I.push(k, k + 1, k + 2, k + 2, k + 1, k + 3); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setIndex(I); g.computeVertexNormals(); return ombre(new THREE.Mesh(g, phys({ color: coul, roughness: .55, side: THREE.DoubleSide, sheen: .4 })));
}

/** Confettis ronds et carrés : place(i) donne [x, y, z, à plat ?]. */
export function confettis(n, place, taille = .085) {
  const G = new THREE.Group(), mm = FETE.map(c => phys({ color: c, roughness: .5, side: THREE.DoubleSide, clearcoat: .3 })), gg = [new THREE.CircleGeometry(taille, 18), new THREE.PlaneGeometry(taille * 1.7, taille * 1.7), new THREE.PlaneGeometry(taille * 2.6, taille * .9)];
  for (let i = 0; i < n; i++) { const m = new THREE.Mesh(gg[Math.floor(rnd(i * 1.9) * 3)], mm[Math.floor(rnd(i * 3.3 + 2) * mm.length)]), [x, y, z, plat] = place(i); m.position.set(x, y, z); m.rotation.set(plat ? -Math.PI / 2 + (rnd(i + 3) - .5) * .3 : rnd(i + 3) * 6, plat ? (rnd(i + 8) - .5) * .3 : rnd(i + 8) * 6, rnd(i + 5) * 6); G.add(m); } return ombre(G);
}

/** Flûte de champagne, hauteur h. */
export function flute(h = 2.4) {
  const G = new THREE.Group(), pt = a => a.map(([x, y]) => new THREE.Vector2(x * h, y * h)), verre = phys({ color: '#fff', transparent: true, opacity: .2, roughness: .03, clearcoat: 1, envMapIntensity: 2.4, side: THREE.DoubleSide, depthWrite: false }), pied = new THREE.Mesh(new THREE.LatheGeometry(pt([[0, .018], [.12, .012], [.155, .006], [.155, 0], [0, 0]]), 64), verre), tige = new THREE.Mesh(new THREE.LatheGeometry(pt([[.05, .015], [.016, .05], [.012, .2], [.015, .33], [.03, .38]]), 40), verre), coupe = new THREE.Mesh(new THREE.LatheGeometry(pt([[.004, .37], [.04, .4], [.082, .5], [.104, .65], [.108, .8], [.1, 1]]), 72), verre);
  const vin = new THREE.Mesh(new THREE.LatheGeometry(pt([[0, .385], [.036, .405], [.078, .5], [.1, .65], [.103, .8], [.1025, .84], [0, .84]]), 72), phys({ color: '#f2bd4a', roughness: .1, transparent: true, opacity: .82, clearcoat: 1, emissive: '#c97f10', emissiveIntensity: .28 })), bulle = new THREE.MeshBasicMaterial({ color: '#fff3cc', transparent: true, opacity: .85 }), gb = new THREE.SphereGeometry(.011 * h, 10, 8); G.add(pied, tige, vin, coupe);
  for (let i = 0; i < 46; i++) { const y = .42 + rnd(i) * .41, a = rnd(i + 9) * 6.28, r = Math.sqrt(rnd(i + 4)) * .088 * Math.min(1, (y - .37) * 6), b = new THREE.Mesh(gb, bulle); b.position.set(Math.cos(a) * r * h, y * h, Math.sin(a) * r * h); b.scale.setScalar(.4 + rnd(i + 2) * .8); G.add(b); } const ec = new THREE.Mesh(new THREE.TorusGeometry(.095 * h, .008 * h, 10, 60), phys({ color: '#fff4d6', roughness: .9 })); ec.rotation.x = Math.PI / 2; ec.position.y = .842 * h; G.add(ec); pied.castShadow = vin.castShadow = true; return G;
}

/** Guirlande d'ampoules entre deux points, avec du mou. */
export function guinguette(a, b, mou, n) {
  const G = new THREE.Group(), A = V(...a), B = V(...b), c = new THREE.QuadraticBezierCurve3(A, V((A.x + B.x) / 2, (A.y + B.y) / 2 - mou * 2, (A.z + B.z) / 2), B); G.add(new THREE.Mesh(new THREE.TubeGeometry(c, 80, .025, 8), phys({ color: '#0e1020', roughness: .7 }))); const amp = new THREE.MeshBasicMaterial({ color: new THREE.Color('#ffd58a').multiplyScalar(2.6) }), cul = phys({ color: '#15172a', roughness: .5 });
  for (let i = 0; i < n; i++) { const p = c.getPointAt((i + .5) / n), d = new THREE.Mesh(new THREE.CylinderGeometry(.06, .075, .16, 16), cul), s = new THREE.Mesh(new THREE.SphereGeometry(.13, 20, 16), amp), l = S.lueur('#ffc56b', .42, .3); d.position.copy(p).y -= .09; s.position.copy(p).y -= .26; l.position.copy(s.position); G.add(d, s, l); } return G;
}

/** Langue de belle-mère : un tube et son rouleau de papier. */
export function sansGene(c1, c2) {
  const G = new THREE.Group(), t = toile(256, 64, g => { for (let i = 0; i < 8; i++) { g.fillStyle = i % 2 ? c2 : c1; g.fillRect(i * 32, 0, 32, 64); } }); t.wrapS = THREE.RepeatWrapping; t.repeat.x = 3; const tube = new THREE.Mesh(new THREE.CylinderGeometry(.09, .11, .95, 28), phys({ color: c1, roughness: .35, clearcoat: .6 })); tube.rotation.z = Math.PI / 2; tube.position.set(-.5, .12, 0); const s = [], P = [], U = [], I = [], n = 150; for (let i = 0; i <= n; i++) { const u = i / n, a = -Math.PI / 2 + u * Math.PI * 6.2, r = lerp(.36, .06, u); s.push([Math.cos(a) * r, .37 + Math.sin(a) * r]); } s.unshift([-.06, .03]); s.forEach(([x, y], i) => { P.push(x, y, -.13, x, y, .13); U.push(i / n, 0, i / n, 1); if (i < s.length - 1) { const k = i * 2; I.push(k, k + 1, k + 2, k + 2, k + 1, k + 3); } }); const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(P, 3)); g.setAttribute('uv', new THREE.Float32BufferAttribute(U, 2)); g.setIndex(I); g.computeVertexNormals(); G.add(tube, new THREE.Mesh(g, phys({ map: t, roughness: .45, side: THREE.DoubleSide }))); return ombre(G);
}
