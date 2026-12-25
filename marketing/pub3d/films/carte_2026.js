// Publication du 31 décembre : à minuit moins une, trois papiers restent dans le carton « 2026 ». Image 1080 × 1350 (recadrée au montage).
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as K from '../src/objets_tiroir.js';
import * as N from '../src/objets_reveillon.js';
import { lumieres } from '../src/decor_salon.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
const { THREE, toile, rr, rnd, ombre } = S, phys = o => new THREE.MeshPhysicalMaterial(o);
await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#0d1230', 40, 120);
const L = lumieres(scene); L.centre.set(0, 2, 0); L.pos.set(-7, 12, 13); L.cle.color.set('#ffe9c8'); L.cle.intensity = 900; L.ciel.color.set('#aebcff'); L.ciel.intensity = .55; L.contre.color.set('#ffb765'); L.contre.intensity = 1.5; L.amb.intensity = .35;
const cam = S.camera([{ p: [0, 4.9, 20.6], l: [0, 3.95, .4], fov: 35.3, ap: .085 }]);
const monde = S.rendu(scene, cam, { expo: 1.0, grade: [1.02, 1, 1], vignette: .6, photo: true, sous: (i, n) => L.sous(i, n) });
const [env, bois] = await Promise.all([O.decorPhoto(monde.R, 'photo_studio_loft_hall', .575, { fond: 1, plafond: 9 }), O.matiere('wood_table_001', 3, 3, { roughness: .9, specularIntensity: .3, envMapIntensity: .4, color: '#d9a878' })]);
scene.environment = env.env; scene.environmentRotation.y = env.angle; scene.environmentIntensity = .5;
const table = new THREE.Mesh(new RoundedBoxGeometry(19, .5, 9, 5, .12), bois); table.position.set(0, -.25, .4); table.receiveShadow = true; scene.add(table);

// ---- le mur bleu nuit à moulures, l'horloge et les guirlandes ----
const ZM = -4.6, bleu = phys({ color: '#1b2a63', roughness: .7, envMapIntensity: .55 }), mur = new THREE.Mesh(new THREE.PlaneGeometry(30, 26), bleu); mur.position.set(0, 6, ZM); mur.receiveShadow = true; scene.add(mur);
for (const [x, l] of [[-6.6, 4.6], [0, 7.4], [6.6, 4.6]]) for (const [r, e] of [[0, .16], [.36, .07]]) for (const [a, b, X, Y] of [[l - r * 2, e, 0, 1], [l - r * 2, e, 0, -1], [e, 11.6 - r * 2, 1, 0], [e, 11.6 - r * 2, -1, 0]]) { const m = new THREE.Mesh(new RoundedBoxGeometry(a, b, .16, 3, .05), bleu); m.position.set(x + X * (l / 2 - r), 4.4 + Y * (5.8 - r), ZM + .06); scene.add(ombre(m)); }
const RH = 2.15, h = N.horloge(RH, 23, 59); h.position.set(0, 4.2, ZM + .32); scene.add(h);
scene.add(N.guinguette([-7, 7.4, -3.4], [-1.9, 8.6, -3.6], .75, 7), N.guinguette([1.9, 8.6, -3.6], [7, 7.4, -3.4], .75, 7));

// ---- le carton ----
const LC = 6.0, HC = 1.12, PC = 2.7;
const boite = N.carton(LC, HC, PC, (g, w, H) => {
  g.fillStyle = 'rgba(28,20,14,.9)'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '800 345px Barlow'; g.fillText('2026', w / 2, H / 2 + 16);
  g.save(); g.translate(w - 372, H / 2 + 8); g.rotate(-.09); g.scale(.78, .78); g.strokeStyle = g.fillStyle = 'rgba(196,30,34,.92)'; g.lineWidth = 13; rr(g, -218, -112, 436, 224, 26); g.stroke(); g.font = '800 104px Barlow'; g.fillText('NE PAS', 0, -46); g.fillText('ROUVRIR', 0, 54); g.restore();
  g.save(); g.translate(300, H / 2); g.scale(.82, .82); g.fillStyle = g.strokeStyle = 'rgba(28,20,14,.82)'; for (const x of [-72, 72]) { g.beginPath(); g.moveTo(x, -104); g.lineTo(x + 56, -30); g.lineTo(x + 20, -30); g.lineTo(x + 20, 66); g.lineTo(x - 20, 66); g.lineTo(x - 20, -30); g.lineTo(x - 56, -30); g.fill(); } g.fillRect(-140, 90, 280, 15); g.restore();
}); boite.position.set(0, 0, .35); scene.add(boite);

// ---- les trois papiers ----
const chap = (c1, c2, m, x, rz, k = .94) => { const c = N.chapeauPointu(c1, c2, m); c.position.set(x, 0, -.02); c.rotation.z = rz; c.scale.setScalar(k); return c; };
const promo = K.contrat({ titre: 'PROMO', titre2: 'TERMINÉE', coul: '#d5283f', chapeau: chap('#ffd92e', '#ef3f5f', 'spirale', -.14, .2), sens: -1, vieux: .12, iris: '#2f7a55', graine: 3 }),
  option = K.contrat({ titre: 'OPTION', titre2: 'OUBLIÉE', coul: '#6b45b5', chapeau: chap('#19b877', '#fff3c4', 'pois', .16, -.2, .8), sens: 1, vieux: .22, h: 3.25, iris: '#7a4a1e', graine: 17 }),
  vieux = K.contrat({ titre: 'CONTRAT', titre2: 'JAMAIS RELU', coul: '#1f6f63', chapeau: chap('#2f8fff', '#ffd92e', 'etoiles', .14, -.2), sens: 1, vieux: .85, moustache: true, iris: '#3b5b8c', graine: 41 });
const pose = (c, x, y, z, ry, rz, k = 1.22) => { c.scale.setScalar(k); c.position.set(x, y, z); c.rotation.set(0, ry, rz); c.userData.C.traverse(m => { if (m.isMesh) m.castShadow = true; }); c.userData.bonnet.position.y = c.userData.h - .04; scene.add(c); };
pose(promo, -2.0, .1, -.1, .1, .05, 1.16); pose(vieux, 2.0, .1, -.1, -.1, -.05, 1.16); pose(option, 0, -.09, 1.0, 0, .01, 1.12);
promo.userData.yeux(1.1, .35, .25, .1, .3); promo.userData.parle('choc', .75);
option.userData.yeux(.62, -.1, .1, -.06, -.42); option.userData.parle('boude', 1);
vieux.userData.yeux([.5, .62], -.3, .3, -.02, .18); vieux.userData.parle('dort', .3);
// les mains s'accrochent au bord du carton
promo.userData.main(0, -.42, 1.0, 1.6, .1, Math.PI - .2, .3); promo.userData.main(1, .42, 1.0, 1.6, -.1, Math.PI - .2, .1);
vieux.userData.main(0, -.42, 1.0, 1.6, .1, Math.PI - .2, .1); vieux.userData.main(1, .7, 1.0, 1.6, -.1, Math.PI - .2, .3);
option.userData.main(0, 0, 0, 0, 0, 0, 0, false); option.userData.main(1, 0, 0, 0, 0, 0, 0, false);

// ---- la fête autour ----
const fl = N.flute(2.15); fl.position.set(-2.9, 0, 2.7); scene.add(fl);
const sg = N.sansGene('#ef3f5f', '#ffd92e'); sg.position.set(2.98, 0, 3.05); sg.rotation.y = .5; sg.scale.setScalar(1.25); scene.add(sg);
scene.add(N.serpentin([[-3.35, 1.55, 1.3], [-3.5, 1.0, 1.95], [-3.2, .25, 2.2], [-2.3, .2, 2.7], [-1.3, .16, 2.9]], '#19b877', { tours: 9, r: .17 }), N.serpentin([[3.1, 1.5, 1.4], [3.35, .95, 1.95], [3.3, .28, 2.2], [3.9, .18, 2.8]], '#ffd92e', { tours: 7, r: .17 }), N.serpentin([[.2, .15, 3.15], [1.0, .16, 2.8], [1.75, .15, 3.1]], '#2f8fff', { tours: 6, r: .14 }));
scene.add(N.serpentin([[-4.4, 8.9, -1.6], [-3.95, 7.4, -1.5], [-3.75, 5.9, -1.6], [-3.95, 4.6, -1.7]], '#ef3f5f', { tours: 10, r: .2 }), N.serpentin([[4.4, 8.9, -1.6], [3.95, 7.2, -1.5], [3.8, 5.8, -1.6], [4.0, 4.4, -1.7]], '#19b877', { tours: 10, r: .2 }));
scene.add(N.confettis(230, i => [(rnd(i) - .5) * 10, .012 + rnd(i + 1) * .01, 1.9 + rnd(i + 2) * 2.4, 1]), N.confettis(64, i => { const g = i % 2 ? 1 : -1; return [g * (2.0 + rnd(i) * 2.4), 2.0 + rnd(i + 40) * 6.6, -3.2 + rnd(i + 80) * 2]; }, .075));

// ---- titre ----
const o = { verni: true, lueur: .4, prof: .32, tranche: '#b4530a' }, m1 = S.mot('À LAISSER', .7, { large: 3.9, ...o, face: '#ffffff', tranche: '#101a45', lueur: .42 }), m2 = S.mot('EN 2026', 1.15, { large: 4.6, ...o }); m1.position.set(0, 7.27, .1); m2.position.set(0, 6.05, .2); for (const m of [m1, m2]) ombre(m, false); scene.add(m1, m2);
S.lance({ duree: 1, monde: { R: monde.R, frame: (t, f, n) => monde.frame(1, f, n, () => {}) }, dessus: { dessine() {} } });
window.pret = true;
