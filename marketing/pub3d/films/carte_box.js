// Publication du 28 décembre : la box, une loupe à la main, montre les 3 lignes à regarder sur sa facture. Image 1080 × 1350 (recadrée au montage).
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as X from '../src/objets_box.js';
import { gant } from '../src/objets_tiroir.js';
import { lumieres } from '../src/decor_salon.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
const { THREE, W, toile, rr, ombre } = S, V = (x, y, z) => new THREE.Vector3(x, y, z), phys = o => new THREE.MeshPhysicalMaterial(o);
await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#f3e6d2', 60, 160);
const L = lumieres(scene); L.centre.set(0, 1.5, 0); L.pos.set(-8, 12, 11); L.cle.color.set('#fff0d6'); L.cle.intensity = 820; L.ciel.color.set('#fdf6ea'); L.ciel.intensity = .8; L.contre.color.set('#ffe2b8'); L.contre.intensity = 1.2; L.amb.intensity = .45;
const cam = S.camera([{ p: [.1, 4.75, 20.6], l: [0, 3.95, .4], fov: 35.3, ap: .1 }]);
const monde = S.rendu(scene, cam, { expo: 1.0, grade: [1.03, 1, .95], vignette: .55, photo: true, sous: (i, N) => L.sous(i, N) });
const [jour, bois, the, croissant, plante, petite] = await Promise.all([O.decorPhoto(monde.R, 'reading_room', .575, { fond: 1, plafond: 12 }), O.matiere('wood_table_001', 3, 3, { roughness: 1, specularIntensity: .22, envMapIntensity: .35, color: '#f0d2ac' }), O.modele('tea_set_01', 1.15, ['tea_set_01_cup_small_01', 'tea_set_01_saucer_circular_03']), O.entier('croissant', .62), O.entier('potted_plant_04', 3.6), O.entier('potted_plant_02', 5.2)]);
 scene.environment = jour.env; scene.environmentRotation.y = jour.angle; scene.environmentIntensity = .5;
const table = new THREE.Mesh(new RoundedBoxGeometry(17, .5, 11, 5, .12), bois); table.position.set(0, -.25, -.6); table.receiveShadow = true; scene.add(table);

// un mur peint, avec la lumière d'une fenêtre
const mur = toile(2048, 2048, (g, w, h) => { g.fillStyle = '#1c6a4e'; g.fillRect(0, 0, w, h); for (let i = 0; i < 9000; i++) { g.fillStyle = S.rnd(i) > .5 ? 'rgba(255,255,255,.018)' : 'rgba(0,20,10,.03)'; g.beginPath(); g.ellipse(S.rnd(i * 1.3) * w, S.rnd(i * 2.1) * h, 4 + S.rnd(i) * 26, 3 + S.rnd(i + 9) * 8, S.rnd(i + 4) * 3, 0, 7); g.fill(); } g.filter = 'blur(13px)'; g.save(); g.translate(w * .5, h * .33); g.transform(1, .2, -.34, 1, 0, 0); g.fillStyle = 'rgba(255,232,170,.2)'; for (let a = 0; a < 3; a++) for (let b = 0; b < 3; b++) g.fillRect(-520 + a * 350, -470 + b * 290, 318, 258); g.restore(); g.filter = 'none'; });
const fondMur = new THREE.Mesh(new THREE.PlaneGeometry(26, 26), phys({ map: mur, roughness: .92, envMapIntensity: .5 })); fondMur.position.set(0, 6, -6.2); fondMur.receiveShadow = true; scene.add(fondMur);

// ---- la facture, debout, et ses trois lignes ----
const LF = 4.75, HF = 4.1, TX = 1400, TY = Math.round(TX * HF / LF);
const icone = [
  (g, x, y) => { g.strokeStyle = '#d01f0e'; g.lineWidth = 22; g.lineCap = g.lineJoin = 'round'; g.beginPath(); g.moveTo(x - 74, y + 44); g.lineTo(x - 22, y - 6); g.lineTo(x + 10, y + 24); g.lineTo(x + 72, y - 44); g.moveTo(x + 22, y - 48); g.lineTo(x + 74, y - 48); g.lineTo(x + 74, y + 4); g.stroke(); },
  (g, x, y) => { g.fillStyle = '#17181a'; rr(g, x - 66, y - 56, 132, 120, 20); g.fill(); g.fillStyle = '#fff'; g.fillRect(x - 52, y - 16, 104, 66); g.fillStyle = '#17181a'; for (const s of [-34, 34]) { rr(g, x + s - 8, y - 74, 16, 36, 8); g.fill(); } g.strokeStyle = '#1a9b5b'; g.lineWidth = 17; g.lineCap = g.lineJoin = 'round'; g.beginPath(); g.moveTo(x - 27, y + 16); g.lineTo(x - 7, y + 35); g.lineTo(x + 31, y - 3); g.stroke(); },
  (g, x, y) => { g.fillStyle = '#17181a'; g.font = '800 118px Barlow'; g.textAlign = 'center'; g.fillText('+ €', x, y + 6); g.textAlign = 'left'; },
];
const LIGNES = [['Fin de la promo', 'Après, le prix grimpe.'], ["Fin d'engagement", 'Après, tu es libre de partir.'], ['Options payantes', "Tu t'en sers vraiment ?"]];
const papier = toile(TX, TY, (g, w, h) => {
  g.fillStyle = '#fffdf6'; g.fillRect(0, 0, w, h); g.textBaseline = 'middle'; g.fillStyle = '#2456c9'; g.beginPath(); g.arc(138, 122, 58, 0, 7); g.fill(); g.strokeStyle = '#fff'; g.lineWidth = 12; g.lineCap = 'round'; for (const r of [22, 42]) { g.beginPath(); g.arc(138, 148, r, Math.PI * 1.24, Math.PI * 1.76); g.stroke(); } g.fillStyle = '#fff'; g.beginPath(); g.arc(138, 146, 8, 0, 7); g.fill();
  g.fillStyle = '#17181a'; g.font = '800 116px Barlow'; g.fillText('FACTURE INTERNET', 232, 126); g.fillStyle = '#8d887c'; g.font = '500 38px Inter'; g.textAlign = 'right'; g.fillText('Facture d\'exemple', w - 84, h - 58); g.textAlign = 'left'; g.fillStyle = '#d9d4c6'; g.fillRect(80, 216, w - 160, 5);
  LIGNES.forEach(([t, n], i) => { const y = 366 + i * 304;
    if (i) { g.fillStyle = '#e8e2d3'; g.fillRect(80, y - 152, w - 160, 4); }
    g.fillStyle = '#ffd92e'; g.beginPath(); g.arc(150, y, 70, 0, 7); g.fill(); g.fillStyle = '#17181a'; g.font = '800 118px Barlow'; g.textAlign = 'center'; g.fillText(i + 1, 149, y + 7); g.textAlign = 'left';
    g.font = '800 126px Barlow'; const l = g.measureText(t).width; g.fillStyle = 'rgba(255,226,60,.62)'; g.beginPath(); g.moveTo(258, y - 74); g.lineTo(276 + l, y - 82); g.lineTo(284 + l, y + 24); g.lineTo(254, y + 32); g.fill(); g.fillStyle = '#17181a'; g.fillText(t, 266, y - 22);
    g.font = '600 56px Inter'; g.fillStyle = '#4b4a45'; g.fillText(n, 268, y + 84); icone[i](g, w - 150, y); });
});
const gp = new THREE.PlaneGeometry(LF, HF, 30, 50), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const x = pp.getX(i) / (LF / 2), y = pp.getY(i) / (HF / 2); pp.setZ(i, .05 * x * x + .02 * Math.sin(y * 5 + x) + .2 * Math.max(0, x - .82) * Math.max(0, -y - .75) * 14); } gp.computeVertexNormals();
const facture = ombre(new THREE.Mesh(gp, phys({ map: papier, roughness: .8, side: THREE.DoubleSide }))); facture.position.set(0, HF / 2 + .03, 1.35); facture.rotation.set(-.045, 0, -.012); scene.add(facture);
for (let i = 1; i < 4; i++) { const f = ombre(new THREE.Mesh(gp, phys({ color: '#f4eedd', roughness: .9, side: THREE.DoubleSide }))); f.position.copy(facture.position).add(V((i % 2 ? .05 : -.06), 0, -.05 * i)); f.rotation.set(-.045, 0, -.012 + (i % 2 ? -.016 : .014)); scene.add(f); }

// ---- la box, derrière, qui tient la page et la loupe ----
const box = X.boxInternet(), B = box.userData; box.scale.setScalar(1.12); box.position.set(-.1, HF - 1.0, -.15); box.rotation.set(.05, .05, .02); B.chapeau.visible = false; scene.add(box); B.visage('rond', { dx: 1.8, dy: 1.2 });
B.bras[0].rotation.set(0, 0, .5); B.bras[1].rotation.set(0, 0, -.42); box.updateMatrixWorld(true);
const mBras = phys({ color: '#22252a', roughness: .5, clearcoat: .3 }), bras = pts => scene.add(ombre(new THREE.Mesh(new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(q => V(...q))), 40, .1, 14), mBras)));
const RL = .6, centre = V(2.02, 3.1, 2.35), prise = V(2.36, 4.42, 2.3);
// loupe : une vraie lentille en verre (la ligne est redessinée en plus grand derrière la vitre)
const loupe = new THREE.Group(); loupe.position.copy(centre); loupe.rotation.set(-.05, -.08, 0); scene.add(loupe);
const zoom = toile(700, 700, g => { g.fillStyle = '#fffdf6'; g.fillRect(0, 0, 700, 700); g.save(); g.translate(350, 356); g.scale(2.7, 2.7); icone[0](g, 0, 0); g.restore(); const d = g.createRadialGradient(350, 350, 210, 350, 350, 350); d.addColorStop(0, 'rgba(60,90,110,0)'); d.addColorStop(1, 'rgba(40,70,95,.34)'); g.fillStyle = d; g.fillRect(0, 0, 700, 700); });
const vue = new THREE.Mesh(new THREE.CircleGeometry(RL, 72), phys({ map: zoom, roughness: .5 })), verre = new THREE.Mesh(new THREE.SphereGeometry(RL * 1.9, 64, 32, 0, Math.PI * 2, 0, Math.asin(1 / 1.9)), phys({ color: '#fff', transparent: true, opacity: .06, roughness: .02, clearcoat: 1, envMapIntensity: 2.2 })); verre.rotation.x = Math.PI / 2; verre.position.z = -RL * 1.9 * Math.cos(Math.asin(1 / 1.9)) + .02; loupe.add(vue, verre);
const laiton = phys({ color: '#e0a83c', metalness: 1, roughness: .2, envMapIntensity: 1.3 }), anneau = new THREE.Mesh(new THREE.TorusGeometry(RL + .05, .085, 24, 96), laiton); loupe.add(anneau); ombre(loupe); verre.castShadow = false;
{ const d = prise.clone().sub(centre).normalize(), dep = centre.clone().addScaledVector(d, RL + .08), lon = 1.15, pose = (m, k) => { m.position.copy(dep).addScaledVector(d, k); m.quaternion.setFromUnitVectors(V(0, 1, 0), d); scene.add(ombre(m)); }; pose(new THREE.Mesh(new THREE.CylinderGeometry(.075, .075, .3, 24), laiton), .1); pose(new THREE.Mesh(new THREE.CapsuleGeometry(.12, lon - .24, 8, 28), phys({ color: '#5a2d16', roughness: .3, clearcoat: .8 })), .2 + lon / 2); }

// mains : l'une tient la page, l'autre la loupe
const mg = gant(1), md = gant(-1); mg.scale.setScalar(1.5); md.scale.setScalar(1.45); mg.position.set(-2.26, HF + .22, 1.5); mg.rotation.set(Math.PI - .25, 0, -.12); md.position.copy(prise).add(V(.1, -.04, .12)); md.rotation.set(-.15, -.35, 1.25); scene.add(ombre(mg), ombre(md));
bras([[-1.8, 4.75, -.1], [-2.5, 4.95, .2], [-2.72, 5.0, .85], [-2.26, HF + .4, 1.44]]); bras([[1.8, 4.5, .1], [2.45, 4.35, .55], [2.95, 4.4, 1.4], [2.56, 4.36, 2.36]]);

// ---- le petit-déjeuner ----
const pos = (o, x, y, z, ry = 0) => { o.position.set(x, y, z); o.rotation.y = ry; scene.add(o); return o; };
pos(plante, -3.55, 0, -2.6, .5); pos(petite, 3.9, 0, -3.4, 2);
{ const t = the.tea_set_01_cup_small_01, s = the.tea_set_01_saucer_circular_03; if (s) { s.scale.multiplyScalar(.2); pos(s, 2.95, 0, 2.6); } if (t) t.scale.multiplyScalar(.86); pos(t, 2.95, .08, 2.6, -.6); }
pos(croissant, -2.35, 0, 2.5, .5);

// ---- titre ----
const o = { verni: true, lueur: .4, prof: .32, tranche: '#b4530a' }, m1 = S.mot('3 LIGNES', 1.25, { large: 4.5, ...o }), m2 = S.mot('À REGARDER', .8, { large: 4.0, ...o, face: '#ffffff', tranche: '#0d3d2a', lueur: .42 }); m1.position.set(0, 6.98, -.4); m2.position.set(0, 6.06, -.2); scene.add(m1, m2);
S.lance({ duree: 1, monde: { R: monde.R, frame: (t, f, N) => monde.frame(1, f, N, () => {}) }, dessus: { dessine() {} } });
window.pret = true;
