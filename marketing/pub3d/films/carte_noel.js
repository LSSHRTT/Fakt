// Publication du 25 décembre : la pile de factures est ficelée, elle attendra demain.
import * as S from '../src/studio.js';
import { decorNoel } from '../src/decor_noel.js';
const { THREE, W, H, rnd, mat, ombre, toile, rr, JAUNE } = S;
await S.prepare();
const scene = new THREE.Scene(), { bougies, cle } = decorNoel(scene);
bougies[0].position.set(2.35, 0, 1.2); bougies[1].position.set(-2.5, 0, .2); bougies[2].position.set(2.9, 0, -5); cle.position.set(-5, 13, 11); cle.target.position.set(0, 1, 2);
// pile de factures
const pile = new THREE.Group(), L = 3.0, P = 3.5; pile.position.set(0, .02, 2.6); pile.rotation.y = -.16; scene.add(pile);
const dessus = toile(720, 840, (g, w, h) => { g.fillStyle = '#fbf7ee'; g.fillRect(0, 0, w, h); g.fillStyle = '#17804f'; g.fillRect(0, 0, w, 18); g.fillStyle = '#1b1611'; g.font = '800 120px Barlow'; g.fillText('FACTURE', 50, 165); g.fillStyle = '#8d8070'; g.font = '700 28px Inter'; g.fillText('Exemple', 54, 212); for (let i = 0; i < 9; i++) { g.fillStyle = '#b9ad9b'; rr(g, 54, 280 + i * 58, 190 + rnd(i) * 190, 15, 8); g.fill(); rr(g, w - 160, 280 + i * 58, 100, 15, 8); g.fill(); } });
const teintes = ['#f7f2e6', '#fffdf6', '#efe6d2', '#f6f1ff', '#fff6e6']; let y = 0;
for (let i = 0; i < 17; i++) { const e = .05 + rnd(i) * .035, m = new THREE.Mesh(new THREE.BoxGeometry(L, e, P), [0, 1, 2, 3, 4, 5].map(f => f === 2 && i === 16 ? mat('#fff', .85, 0, { map: dessus }) : mat(teintes[i % 5], .9))); m.position.set((rnd(i + 5) - .5) * .13, y + e / 2, (rnd(i + 9) - .5) * .13); m.rotation.y = (rnd(i + 3) - .5) * .07; y += e + .006; pile.add(m); }
// ruban et nœud
const ru = mat('#c4162c', .32, .1, { envMapIntensity: 1.5, side: THREE.DoubleSide }), b = (w, h, d, x, yy, z) => { const m = new THREE.Mesh(new THREE.BoxGeometry(w, h, d), ru); m.position.set(x, yy, z); pile.add(m); };
b(.42, .03, P + .26, 0, y + .02, 0); b(L + .26, .03, .42, 0, y + .025, 0); b(.42, y + .04, .03, 0, y / 2, P / 2 + .12); b(.03, y + .04, .42, L / 2 + .12, y / 2, 0); b(.03, y + .04, .42, -L / 2 - .12, y / 2, 0);
function boucle(sens) { // bande de ruban en boucle
  const n = 40, pos = [], idx = []; for (let i = 0; i <= n; i++) { const a = i / n * Math.PI * 2, r = 1.02 * Math.abs(Math.sin(a / 2)) ** .7, X = sens * r * Math.sin(a / 2 + .0) * 1.05, Y = .62 * Math.sin(a) * r + .12 * r, w = .13 + .1 * r; pos.push(X, Y, -w, X, Y, w); if (i < n) { const k = i * 2; idx.push(k, k + 1, k + 2, k + 1, k + 3, k + 2); } }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.Float32BufferAttribute(pos, 3)); g.setIndex(idx); g.computeVertexNormals(); const m = new THREE.Mesh(g, ru); m.position.set(0, y + .1, 0); m.rotation.y = .5; return m;
}
pile.add(boucle(1), boucle(-1)); const noeud = new THREE.Mesh(new S.THREE.SphereGeometry(.2, 20, 14), ru); noeud.scale.set(1.15, .85, 1); noeud.position.set(0, y + .16, 0); pile.add(noeud);
for (const s of [1, -1]) { const g = new THREE.PlaneGeometry(.34, 1.25, 1, 12), p = g.attributes.position; for (let i = 0; i < p.count; i++) p.setZ(i, Math.sin(p.getY(i) * 4) * .07); g.computeVertexNormals(); const m = new THREE.Mesh(g, ru); m.position.set(s * .42, y + .1, .62); m.rotation.set(-Math.PI / 2 + .06, 0, s * .55); pile.add(m); }
ombre(pile);
// étiquette « DEMAIN »
{ const l = 2.05, h = .95, s = new THREE.Shape(), a = l / 2, c = h / 2, k = .28; s.moveTo(-a + k, -c); s.lineTo(a, -c); s.lineTo(a, c); s.lineTo(-a + k, c); s.lineTo(-a, c - k); s.lineTo(-a, -c + k); s.closePath(); const t = new THREE.Path(); t.absarc(-a + .24, 0, .08, 0, Math.PI * 2, true); s.holes.push(t);
  const geo = new THREE.ExtrudeGeometry(s, { depth: .07, bevelEnabled: true, bevelSize: .015, bevelThickness: .015, bevelSegments: 2 }), uv = geo.attributes.uv, p = geo.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, (p.getX(i) + a) / l, (p.getY(i) + c) / h);
  const tx = toile(860, 400, (g, w, H2) => { g.fillStyle = JAUNE; g.fillRect(0, 0, w, H2); g.strokeStyle = 'rgba(40,26,4,.85)'; g.lineWidth = 8; g.setLineDash([24, 16]); g.strokeRect(176, 32, w - 208, H2 - 64); g.fillStyle = '#1d1407'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '800 205px Barlow'; g.fillText('DEMAIN', w / 2 + 72, H2 / 2 + 12); });
  const m = new THREE.Mesh(geo, [mat('#fff', .5, 0, { map: tx, emissive: '#fff', emissiveMap: tx, emissiveIntensity: .25 }), mat('#c8860c', .6)]); m.position.set(.2, .66, 4.8); m.rotation.set(-.12, -.06, .05); scene.add(ombre(m)); }
const m1 = S.mot('JOYEUX', 2, { large: 4.7 }), m2 = S.mot('NOËL', 2, { large: 3.9 }); m1.position.set(0, 4.25, -1.2); m2.position.set(0, 2.3, -1.0); scene.add(m1, m2);
const cam = S.camera([{ p: [0, 5.4, 15.6], l: [0, 2.0, 1.2], fov: 42, ap: .07 }]), monde = S.rendu(scene, cam, { expo: 1.15, grade: [1.05, .99, .9], vignette: 1.05 });
S.lance({ duree: 1, monde: { R: monde.R, frame: (t, f, N) => monde.frame(1, f, N, () => bougies.forEach(x => x.userData.flamme(1))) }, dessus: { dessine(g) {
  g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.font = '700 50px Inter'; g.shadowColor = 'rgba(0,0,0,.7)'; g.shadowBlur = 24; g.strokeStyle = 'rgba(8,8,6,.92)'; g.lineWidth = 12; const t = "Aujourd'hui, les factures attendent."; g.strokeText(t, W / 2, 1560); g.shadowBlur = 0; g.fillStyle = '#fff'; g.fillText(t, W / 2, 1560);
} } });
window.pret = true;
