// Publication du 25 décembre : la pile de factures est ficelée comme un cadeau, elle attendra demain.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import { salon, lumieres } from '../src/decor_salon.js';
const { THREE, W, rnd, mat, ombre, toile, rr } = S;
await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#1a0d07', 26, 70);
const L = lumieres(scene); L.centre.set(0, 0, 1.5); L.pos.set(-6, 14, 10);
const cam = S.camera([{ p: [.3, 6.7, 20.2], l: [0, 2.62, 1], fov: 40, ap: .1 }]);
const monde = S.rendu(scene, cam, { expo: 1.0, grade: [.98, 1, 1.12], vignette: .8, photo: true, sous: (i, N) => L.sous(i, N) });
const D = await salon(monde.R, scene, { z0: -1.6 }), { soir } = D;

// la pile : tranche de papier, feuilles qui dépassent, facture du dessus
const pile = new THREE.Group(), l = 3.05, p = 3.7, h = 1.5; pile.position.set(0, .04, 2.5); pile.rotation.y = -.2; soir.add(pile);
const papier = (c, o = {}) => mat(c, .92, 0, o), tranche = toile(1024, 512, (g, w, H) => { g.fillStyle = '#e9e2d2'; g.fillRect(0, 0, w, H); for (let y = 0, i = 0; y < H; i++) { const e = 2 + rnd(i) * 5; g.fillStyle = ['#f6f1e4', '#fffaf0', '#ddd3bf', '#efe7d6', '#cfc4ae'][Math.floor(rnd(i + 7) * 5)]; g.fillRect(0, y, w, e); g.fillStyle = `rgba(70,50,28,${.14 + rnd(i + 2) * .34})`; g.fillRect(rnd(i) * 60, y + e, w - rnd(i + 5) * 90, 1.3); y += e + 1.3; } });
const cote = papier('#fff', { map: tranche }), corps = new THREE.Mesh(new THREE.BoxGeometry(l, h, p), [cote, cote, papier('#f4eede'), papier('#ddd'), cote, cote]); corps.position.y = h / 2; pile.add(corps);
for (let i = 0; i < 13; i++) { const f = new THREE.Mesh(new O.Boite(l + .02, .022, p + .02, .02), papier(['#fffaf0', '#f1ead9', '#e7eefb', '#fff3d9', '#f8f4ea'][i % 5])); f.position.set((rnd(i + 5) - .5) * .2, .08 + i * .112 + rnd(i) * .03, (rnd(i + 9) - .5) * .2); f.rotation.y = (rnd(i + 3) - .5) * .11; pile.add(f); }
const facture = toile(1220, 1480, (g, w, H) => {
  g.fillStyle = '#fffdf7'; g.fillRect(0, 0, w, H); g.fillStyle = '#17804f'; g.fillRect(0, 0, w, 26); g.fillStyle = '#17120c'; g.font = '800 170px Barlow'; g.fillText('FACTURE', 84, 230); g.fillStyle = '#8b7f6e'; g.font = '500 40px Inter'; g.fillText('Exemple · décembre 2026', 90, 300);
  ['Abonnement', 'Options', 'Consommation', 'Mise en service', 'Assurance', 'Taxes'].forEach((t, i) => { const y = 440 + i * 104; g.fillStyle = '#3b332a'; g.font = '500 44px Inter'; g.fillText(t, 90, y); g.textAlign = 'right'; g.fillText('••,•• €', w - 90, y); g.textAlign = 'left'; g.fillStyle = '#e2d9c8'; g.fillRect(90, y + 34, w - 180, 3); });
  g.fillStyle = '#17120c'; rr(g, 84, 1100, w - 168, 150, 26); g.fill(); g.fillStyle = '#fff'; g.font = '700 58px Inter'; g.fillText('Total à payer', 130, 1196); g.textAlign = 'right'; g.fillStyle = '#ffd92e'; g.fillText('••,•• €', w - 130, 1196);
});
facture.flipY = false; const haut = h + .03, feuille = new THREE.Mesh(new O.Boite(l, .025, p, .02), papier('#fff', { map: facture })); feuille.position.y = haut; feuille.rotation.y = .035; pile.add(feuille);

// ruban de satin, nœud, étiquette et sa ficelle
const ru = O.satin('#8f0c1f'); ru.roughness = .42; ru.envMapIntensity = .75; const bande = (a, b, c, x, y, z) => { const m = new THREE.Mesh(new O.Boite(a, b, c, .012), ru); m.position.set(x, y, z); pile.add(m); }, H1 = haut + .035, dx = l / 2 + .13, dz = p / 2 + .13;
bande(.44, .024, 2 * dz, 0, H1, 0); bande(2 * dx, .024, .44, 0, H1 + .006, 0);
for (const s of [1, -1]) { const v = new THREE.Mesh(new THREE.BoxGeometry(.44, H1, .024), ru), u = new THREE.Mesh(new THREE.BoxGeometry(.024, H1, .44), ru); v.position.set(0, H1 / 2, s * dz); u.position.set(s * dx, H1 / 2, 0); pile.add(v, u); }
const n = O.noeud(ru, 1.35); n.position.y = H1 + .03; n.rotation.y = .3; pile.add(n); ombre(pile);
const et = O.etiquette('DEMAIN', 1.0, 2.7); et.position.set(.55, .62, 5.05); et.rotation.set(-.16, -.05, .05); soir.add(et);

// autour : branches, boules, étoiles, verre
soir.add(O.guirlande(6.9, 3.6, z => -2.95 + Math.sin(z) * .25, 26), O.guirlande(7.0, 4.4, z => 3.0 + Math.sin(z * 1.3) * .25, 20));
[[-2.75, 5.9, .42, 0], [-3.45, 4.7, .3, 1], [-2.35, 6.7, .24, 2], [2.95, 6.1, .38, 1], [3.6, 5.0, .27, 0], [2.4, 6.85, .2, 3], [-2.55, .6, .3, 2]].forEach(([x, z, r, k]) => { const b = O.boule(r, k, .8 + k * .4); b.position.set(x, r + .03, z); soir.add(b); });
[[-1.6, 6.5, .2], [1.35, 6.75, .15], [2.5, 1.2, .2], [-2.5, 2.4, .15]].forEach(([x, z, r], i) => { const e = O.etoile(r); e.position.set(x, .07, z); e.rotation.set(-Math.PI / 2, 0, i * 1.3); soir.add(e); });

const o = { verni: true, lueur: .48, prof: .34, tranche: '#b4530a' }, m1 = S.mot('JOYEUX', 2.25, { large: 5.6, ...o }), m2 = S.mot('NOËL', 2.25, { large: 4.6, ...o }); m1.position.set(0, 5.18, -2.6); m2.position.set(0, 2.9, -2.3); soir.add(m1, m2);
S.lance({ duree: 1, monde: { R: monde.R, frame: (t, f, N) => monde.frame(1, f, N, () => D.maj(1)) }, dessus: { dessine(g) {
  g.textAlign = 'center'; g.textBaseline = 'middle'; g.lineJoin = 'round'; g.font = '700 50px Inter'; g.shadowColor = 'rgba(0,0,0,.7)'; g.shadowBlur = 24; g.strokeStyle = 'rgba(8,8,6,.92)'; g.lineWidth = 12; const t = "Aujourd'hui, les factures attendent."; g.strokeText(t, W / 2, 1556); g.shadowBlur = 0; g.fillStyle = '#fff'; g.fillText(t, W / 2, 1556);
} } });
window.pret = true;
