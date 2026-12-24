// « Le cadenas déjà ouvert » : une voiture et une maison enchaînées à leur assurance. Un oiseau se pose sur le cadenas : clac, il n'était plus fermé.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as R from '../src/objets_rue.js';
import * as X from '../src/commun.js';
import { lumieres } from '../src/decor_salon.js';
const { THREE, W, H, seg, out3, back, inOut, inOutQ, lerp, amorti, rnd, clamp } = S, V = (x, y, z) => new THREE.Vector3(x, y, z);

// repères (secondes), calés sur la voix : voir cadenas.son.json
const T = { maison: 1.95, boulet: 3.25, effort: 5.15, vol: 7.35, toc: 8.02, clac: 8.5, ouvert: 9.5, part: 10.85, quand: 13.8, arrive: 15.55, scan: 15.7, laser: 16.15, clic: 17.1, ok: 18.0, logo: 19.8, titre: 20.15, fin: 23.2 };
const LOIN = 16, ZB = LOIN + 1.7;

await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#f0a98c', 26, 95);
const L = lumieres(scene); L.cle.angle = .75;
let cam; const monde = S.rendu(scene, { get cam() { return cam.cam; }, pose: t => cam.pose(t) }, { expo: .86, grade: [1.04, 1, .96], vignette: .75, photo: true, ech: globalThis.ECH ?? .78, sous: (i, N) => L.sous(i, N) });
const [ciel, paves, tuiles, lampadaire, banc, borne, bac, plante, sc0, sc1, sc2, res, avis] = await Promise.all([
  O.decorPhoto(monde.R, 'venice_sunrise', .62, { fond: 1, plafond: 24 }), O.matiere('cobblestone_floor_08', 9, 22, { roughness: 1, envMapIntensity: .6 }), O.matiere('clay_roof_tiles_02', 1.1, 1.1, { roughness: .9 }), O.entier('street_lamp_01', 7.2), O.entier('painted_wooden_bench', 1.5), O.entier('fire_hydrant', 1.35), O.entier('planter_box_01', .75), O.entier('potted_plant_02', 2.1),
  ...['ecrans/a_scan0', 'ecrans/a_scan1', 'ecrans/a_scan2', 'ecrans/a_res', 'images/avis_assurance'].map(n => O.image(`/${n}.jpg`))]);
const peint = S.toile(4096, 2048, (g, w, h) => { const d = g.createLinearGradient(0, 0, 0, h); for (const [k, c] of [[0, '#20499c'], [.36, '#2f63b4'], [.415, '#4a7cc6'], [.442, '#8a86c4'], [.462, '#d98aa0'], [.48, '#f7a57c'], [.5, '#ffc67e'], [1, '#ffc67e']]) d.addColorStop(k, c); g.fillStyle = d; g.fillRect(0, 0, w, h);
  for (let i = 0; i < 90; i++) { const x = rnd(i * 1.7) * w, y = h * (.36 + rnd(i * 2.9) * .115), l = 60 + rnd(i + 3) * 190; for (let q = 0; q < 7; q++) { const a = x + (q - 3) * l * .24, b = y + Math.sin(q * 2 + i) * 5, e = l * (.2 + .12 * rnd(i + q)), f = g.createRadialGradient(a, b, 0, a, b, e); f.addColorStop(0, 'rgba(255,205,190,.30)'); f.addColorStop(1, 'rgba(255,190,170,0)'); g.fillStyle = f; g.save(); g.translate(0, b * .72); g.scale(1, .28); g.fillRect(a - e, b - e, e * 2, e * 2); g.restore(); } } });
const voute = new THREE.Mesh(new THREE.SphereGeometry(140, 64, 48), new THREE.MeshBasicMaterial({ map: peint, side: THREE.BackSide, fog: false, depthWrite: false })); voute.renderOrder = -5; scene.add(voute);
const rayon = S.toile(512, 512, g => { const d = g.createRadialGradient(256, 256, 0, 256, 256, 256); d.addColorStop(0, 'rgba(255,248,214,1)'); d.addColorStop(.13, 'rgba(255,236,176,.95)'); d.addColorStop(.17, 'rgba(255,205,130,.5)'); d.addColorStop(.5, 'rgba(255,170,100,.16)'); d.addColorStop(1, 'rgba(255,150,90,0)'); g.fillStyle = d; g.fillRect(0, 0, 512, 512); }), soleil = new THREE.Sprite(new THREE.SpriteMaterial({ map: rayon, fog: false, depthWrite: false, transparent: true, blending: THREE.AdditiveBlending })); soleil.scale.setScalar(46); scene.add(soleil); scene.environment = ciel.env; scene.environmentRotation.y = ciel.angle;

// ---- la rue ----
const sol = new THREE.Mesh(new THREE.PlaneGeometry(40, 100), paves); sol.rotation.x = -Math.PI / 2; sol.position.set(0, 0, -12); sol.receiveShadow = true; scene.add(sol);
const pierre = new THREE.MeshPhysicalMaterial({ color: '#d9c8b0', roughness: .9 }); for (const s of [-1, 1]) for (let i = 0; i < 34; i++) { const b = S.ombre(new THREE.Mesh(new O.Boite(1.1, .24, 2.3, .05), pierre)); b.position.set(s * 4.35, .09, -58 + i * 2.36); const d = S.ombre(new THREE.Mesh(new O.Boite(3.4, .2, 2.3, .03), pierre)); d.position.set(s * 6.65, .1, -58 + i * 2.36); scene.add(b, d); }
const COUL = ['#e9a27c', '#f0cf8e', '#8fb8a6', '#e7b7a4', '#a9bfd6', '#f3dcb8', '#d98a6a'], VOL = ['#2f6b5b', '#8b3a30', '#2f5d8a', '#5a7a3a', '#7a4a7a']; for (const s of [-1, 1]) { let z = 24; for (let i = 0; z > -58; i++) { const l = 4.6 + rnd(i + s * 9) * 2.6, h = 5.2 + rnd(i * 3 + s) * 3.6, f = R.facade(l, h, 4.4, COUL[(i * 3 + (s > 0 ? 2 : 0)) % 7], VOL[(i * 2 + (s > 0 ? 1 : 0)) % 5], tuiles, i * 7 + (s > 0 ? 3 : 41)); f.position.set(s * 8.4, .15, z - l / 2); f.rotation.y = -s * Math.PI / 2; scene.add(f); z -= l + .06; } }
const pos = (o, x, y, z, ry = 0) => { o.position.set(x, y, z); o.rotation.y = ry; scene.add(o); return o; };
pos(lampadaire, -4.2, .2, -3.2); for (const [x, z] of [[4.2, -13], [-4.2, -24], [4.2, 9], [-4.2, 12]]) pos(lampadaire.clone(), x, .2, z); pos(banc, 5.1, .2, -4.4, -Math.PI / 2); pos(borne, -4.15, .2, -.6, .5); pos(bac, 4.5, .2, -.9, Math.PI / 2); pos(plante, 4.5, .55, -.9, 1); pos(plante.clone(), -4.6, .2, -8, 2); pos(plante.clone(), 4.6, .2, 14.5, 2.4); pos(borne.clone(), 4.2, .2, 18, 2); pos(plante.clone(), -4.7, .2, 15.5, .4);

// ---- les personnages ----
const auto = R.voiture(), A = auto.userData, mais = R.maison(tuiles), B = mais.userData, piaf = R.oiseau(), P = piaf.userData; scene.add(auto, mais, piaf);
const RB = 2.75, boulet = R.boulet(RB); pos(boulet, 0, -.12, -6.4); const cad = R.cadenas(); scene.add(cad); const CZ = -3.35, CY = 1.75; cad.scale.setScalar(1.2);
const ch = [R.chaine(34), R.chaine(34), R.chaine(22), R.chaine(34)]; scene.add(...ch);
const fumee = R.bouffees(26, '#f3dcc0'), chem = R.bouffees(10, '#fff3e0'), eclat = R.bouffees(18, '#ffe27a', true); scene.add(fumee, chem, eclat);

// ---- textes 3D, avis, iPhone ----
const o = { verni: true, lueur: .34, prof: .3, tranche: '#b4530a' }, mOuv = S.mot('OUVERT !', 1.6, { large: 4.5, ...o }), mAn = S.mot('APRÈS 1 AN', 1.5, { large: 4.9, ...o }), mQ = S.mot('QUAND TU VEUX', 1.4, { large: 5.1, ...o }), mToi = S.mot('ET TOI ?', 1.1, { large: 2.2, ...o }); scene.add(mOuv, mAn, mQ, mToi);
const facture = X.feuille(avis, 2.2), { papier, HF } = facture.userData; scene.add(facture); const laser = X.laserVert(scene, 2.2);
const ecran = X.ecranApp({ papier, fond: '#9a8a78', heure: '07:32', titre: 'Cadre ton avis', laser: T.laser, clic: T.clic, duree: .9, etapes: [[0, sc0], [17.38, sc1], [17.7, sc2], [T.ok, res]] }), tel = O.iphone(ecran, 1.78, { teinte: '#b8aea2', dos: '#968c80' }); tel.userData.ecran.material.specularIntensity = .22; scene.add(tel);

// ---- caméra ----
cam = S.camera([
  { p: [-3.4, 1.7, 11.0], l: [-1.62, 1.6, 0], fov: 38, ap: .07 }, { t: 1.75, d: 1.75, p: [-2.8, 1.8, 10.0], l: [-1.6, 1.6, 0], fov: 38, ap: .07, e: out3 },
  { t: 2.25, d: .45, p: [2.9, 2.0, 10.3], l: [1.62, 1.9, 0], fov: 39, ap: .07, e: inOut }, { t: 3.2, d: .9, p: [2.6, 2.0, 9.8], l: [1.62, 1.9, 0], fov: 39, ap: .07, e: u => u },
  { t: 4.0, d: .7, p: [.5, 5.0, 16.2], l: [0, 2.75, -2.2], fov: 41, ap: .09 }, { t: 5.1, d: 1.1, p: [.2, 4.8, 15.4], l: [0, 2.75, -2.2], fov: 41, ap: .09, e: u => u },
  { t: 5.6, d: .45, p: [.1, 2.3, 14.8], l: [0, 2.25, -.6], fov: 45, ap: .06, e: inOut }, { t: 7.3, d: 1.7, p: [-.1, 2.1, 13.9], l: [0, 2.2, -.6], fov: 45, ap: .06, e: u => u },
  { t: 7.8, d: .5, p: [-.5, 4.0, 4.3], l: [0, 3.35, -3.3], fov: 40, ap: .05, e: inOut }, { t: 8.46, d: .66, p: [-.42, 3.9, 3.7], l: [0, 3.35, -3.3], fov: 40, ap: .05, e: u => u }, { t: 8.7, d: .22, p: [-.4, 4.0, 4.4], l: [0, 3.35, -3.3], fov: 42, ap: .05, e: out3 },
  { t: 9.3, d: .5, p: [0, 2.7, 14.6], l: [0, 3.0, -.8], fov: 43, ap: .07, e: inOut }, { t: 10.8, d: 1.5, p: [0, 2.6, 13.9], l: [0, 3.0, -.8], fov: 43, ap: .07, e: u => u },
  { t: 12.2, d: 1.4, p: [1.5, 2.3, LOIN * .32 + 14.2], l: [0, 3.0, LOIN * .32], fov: 43, ap: .07, e: u => u * u }, { t: 15.1, d: 2.9, p: [-1.1, 2.2, LOIN * .93 + 14], l: [0, 3.0, LOIN * .93], fov: 43, ap: .07, e: u => u },
  { t: 15.98, d: .88, p: [.2, 2.5, ZB + 13.6], l: [.05, 1.75, ZB], fov: 37, ap: .055, e: out3 }, { t: 17.15, d: 1.1, p: [.1, 2.4, ZB + 13], l: [.05, 1.7, ZB], fov: 37, ap: .055, e: u => u },
  { t: 17.8, d: .6, p: [0, 2.5, ZB + 11.3], l: [0, 2.15, ZB + 2.6], fov: 40, ap: .05, e: inOut }, { t: 19.4, d: 1.6, p: [0, 2.35, ZB + 10.7], l: [0, 2.15, ZB + 2.6], fov: 40, ap: .05, e: inOut }, { t: 19.95, d: .55, p: [0, 1.85, ZB + 3.75], l: [0, 1.85, ZB + 2.6], fov: 40, ap: .006, e: u => u * u * u },
], [[T.clac, .12], [8.95, .06], [4.0, .05]]);

const sous = [
  [['Cette', .3], ['voiture', .62], ['veut', 1.06], ['partir.', 1.38], 1.9], [['Cette', 2.06], ['maison', 2.36], ['aussi !', 2.82], 3.25], [['Mais', 3.38], ['leur', 3.64], ['assurance', 3.95], 4.42], [['les', 4.46], ['retient…', 4.66], 5.2], [['Allez,', 5.3], 5.9], [['pousse…', 6.0], 6.75], [['pousse !', 6.86], 7.5],
  [['Oh ?', 8.85], 9.15], [['Mais…', 9.2], 9.48], [['il', 9.52], ['était', 9.65], ['déjà', 9.92], ['ouvert !', 10.2], 10.9], [['Après', 11.12], ['un', 11.55], ['an,', 11.75], 12.08], [['ton', 12.14], ['assurance', 12.24], ['auto', 12.76], 13.08], [['ou', 13.1], ['habitation,', 13.2], 13.78],
  [['tu', 13.83], ['la', 13.92], ['quittes', 14.05], 14.62], [['quand', 14.68], ['tu', 14.86], ['veux !', 15.1], 15.7], [['Scanne', 15.77], ['ton', 16.18], ['avis', 16.52], 16.88], [['avec', 16.9], ['MyFakt,', 17.2], 17.62], [['et', 17.66], ['regarde', 17.76], ['où', 18.13], 18.17], [['tu', 18.18], ['te', 18.38], ['situes.', 18.52], 19.25],
];

const fini = V(0, 0, 0);
const poseBouffee = (G, i, x, y, z, r, a) => { const s = G.children[i]; s.position.set(x, y, z); s.scale.setScalar(r); s.material.opacity = a; s.visible = a > .003; };
function update(t) {
  const s = cam.pose(t), libre = seg(t, T.clac, .01), effort = seg(t, T.effort, .3) * (1 - seg(t, 7.35, .5)), tire = t < T.clac ? .35 + .65 * effort : 0, av = t < T.part ? 0 : (() => { const u = clamp((t - T.part) / (T.arrive - T.part)); return LOIN * (u < .2 ? u * u * 2.8 : u > .85 ? 1 - (1 - u) ** 2 * 4.444 * 1 : lerp(.112, .9, (u - .2) / .65)); })(), roule = av > 0 && t < T.arrive + .1, visite = t > T.arrive - .1;
  // lumière : le soleil se lève au bout de la rue
  const cz = clamp(s.l[2], -4, ZB + 2); L.centre.set(0, .6, cz); L.pos.set(-7.5, 10.5, cz + 11); L.cle.color.set('#ffdcb4'); L.cle.intensity = 470; L.ciel.color.set('#ffd9b8'); L.ciel.intensity = .5; L.contre.position.set(3, 5.5, -16); L.contre.color.set('#ffb163'); L.contre.intensity = 2.7; L.amb.color.set('#ffe7d0'); L.amb.groundColor.set('#8a5a44'); L.amb.intensity = .5; scene.environmentIntensity = .5; voute.position.set(s.p[0], 0, s.p[2]); soleil.position.set(s.p[0] + 6, 5 + 3.2 * seg(t, 0, 20), s.p[2] - 118);

  const ecart = t < 7.3 || t > 9.4 ? 0 : 1.7 * inOut(clamp((t < T.part ? 10.5 - s.p[2] : 0) / 4.5));
  // ---- la voiture ----
  const vib = Math.sin(t * 71) * .012 * (.4 + effort), elan = effort * (.34 + .2 * Math.sin(t * 6.5)), saute = (q, a = .7, d = .42) => { const u = (t - q) / d; return u > 0 && u < 1 ? 4 * a * u * (1 - u) : 0; }, fete = t > 9.55 && t < T.part ? 1 : 0;
  const ja = saute(8.88, .5) + fete * Math.abs(Math.sin((t - 9.55) * 6.2)) * .42, guet = visite && t < 17.6 ? Math.max(0, Math.sin((t - T.arrive) * 5.4)) ** .8 * 1.25 : 0;
  auto.position.set(-1.62 - ecart + (visite ? .1 : 0), ja + vib + (roule ? Math.abs(Math.sin(av * 1.9)) * .07 : 0) + guet, elan + av + saute(8.88, .0)); auto.rotation.set(-.05 * effort + (roule ? .02 * Math.sin(av * 2.2) : 0), roule ? .07 * Math.sin(av * .55) : t < 9 ? .12 * (1 - effort) : .1, vib * .6); A.C.rotation.x = -.07 * effort - .05 * Math.sin(t * 13) * effort; A.C.position.y = .03 * Math.sin(t * 38) * (.3 + effort) * .5;
  const rot = t < T.clac ? t * 3 * effort * 9 : av / .45; A.roues.forEach((r, i) => { r.rotation.x = (effort > 0 && t < T.clac ? (t - T.effort) * 34 : av / .45); }); A.valises[1].rotation.z = Math.sin(t * 24) * .05 * (effort + .3 * (roule ? 1 : 0)); A.valises[1].position.y = 2.7 + (roule ? Math.abs(Math.sin(av * 1.9)) * .1 : 0);
  const cl = (a, d) => 1 - Math.max(0, 1 - Math.abs(((t + a) % d) - d + .12) / .09), regard = t < 8.86 ? 0 : t < 9.5 ? .75 : 0;
  if (t < T.effort) A.yeux.userData.regarde(cl(.3, 2.3), .12 * Math.sin(t * 2.2), t < 1.8 ? .05 : 0, .1, -.22); else if (t < 7.7) A.yeux.userData.regarde(.42 + .12 * Math.sin(t * 9), 0, .12, -.42, -.5); else if (t < 8.86) A.yeux.userData.regarde(.6, 0, 0, 0, .25); else if (t < 9.5) A.yeux.userData.regarde(1.18, regard, .1, .5, .2); else A.yeux.userData.regarde(cl(.9, 2.1) * (visite && t < 17.6 ? 1.05 : 1), visite ? .45 : .2 * Math.sin(t * 2), visite ? -.25 : .05, .35, .2);
  A.bouche.userData.dit(t < T.effort ? (t < 3.3 ? 'sourire' : 'triste') : t < 7.6 ? 'effort' : t < 8.86 ? 'triste' : t < 9.6 ? 'choc' : visite && t < 17.7 ? 'sourire' : 'joie', t < 7.6 ? .5 + .5 * Math.sin(t * 20) : 1);

  // ---- la maison ----
  const pas = av * 1.15, jm = saute(8.93, .62) + fete * Math.abs(Math.sin((t - 9.55) * 6.2 + 1.2)) * .5, gm = visite && t < 17.6 ? Math.max(0, Math.sin((t - T.arrive) * 5.4 + Math.PI)) ** .8 * 1.1 : 0, impat = t < 3.3 ? Math.abs(Math.sin(t * 7)) * .16 : 0, hb = .55 + (roule ? Math.abs(Math.sin(pas)) * .16 : 0) - .12 * effort + .02 * Math.sin(t * 3); mais.position.set(1.62 + ecart, jm + gm, .72 * elan + av);
  const g1 = roule ? Math.sin(pas) : 0, sol0 = jm + gm > .02 ? -.05 : 0, gl = effort * ((t * 2.6) % 1), gr = effort * ((t * 2.6 + .5) % 1);
  B.tient(hb + impat * .3, [-.42, Math.max(0, roule ? Math.cos(pas) * .34 : 0) + sol0, roule ? g1 * .55 : lerp(.1, .55 - gl * 1.1, effort), -.5 * effort], [.42, Math.max(0, roule ? -Math.cos(pas) * .34 : 0) + sol0 + impat, roule ? -g1 * .55 : lerp(.1, .55 - gr * 1.1, effort), -.5 * effort]); B.C.rotation.set(.2 * effort + (roule ? .05 : 0), t < 9 ? -.14 * (1 - effort) : -.12, (roule ? .07 * Math.sin(pas) : 0) + Math.sin(t * 61) * .012 * effort + .03 * Math.sin(t * 5) * (t < 3.3 ? 1 : 0)); B.C.position.z = .1 * effort;
  if (t < T.effort) B.yeux.userData.regarde(cl(1.1, 2.7), -.2 + .1 * Math.sin(t * 3), 0, .1, t < 3.3 ? .1 : .4); else if (t < 7.7) B.yeux.userData.regarde(.3 + .15 * Math.sin(t * 8), 0, .1, -.3, -.5); else if (t < 8.9) B.yeux.userData.regarde(.6, 0, 0, 0, .35); else if (t < 9.5) B.yeux.userData.regarde(1.18, -.75, .1, .5, .25); else B.yeux.userData.regarde(cl(.2, 2.5), visite ? -.45 : -.2 * Math.sin(t * 2), visite ? -.3 : 0, .3, .2);
  B.bouche.userData.dit(t < T.effort ? (t < 3.3 ? 'joie' : 'triste') : t < 7.6 ? 'effort' : t < 8.9 ? 'triste' : t < 9.6 ? 'choc' : visite && t < 17.7 ? 'sourire' : 'joie', t < 3.3 ? .3 : t < 7.6 ? .5 + .5 * Math.sin(t * 17) : 1);
  const leve = Math.max(fete, roule && t > 13.7 ? 1 : 0) * (.5 + .5 * Math.sin(t * 9)), bal = roule ? Math.sin(pas) * .3 : 0; B.main(1, 1.52, lerp(.35, .3, effort) + .1, .35 + bal * .6, 0, Math.PI, .25); B.valise.position.set(1.52, .02, .36 + bal * .6); B.valise.rotation.set(bal * .5, .25, .08 * Math.sin(t * 6)); if (t > 8.9 && t < 9.5) B.main(0, -1.35, 1.35, .75, .4, 0, .2); else if (leve > 0 || fete) B.main(0, -1.45, 1.5 + leve * .7, .5, .2 + .3 * leve, 0, .25); else B.main(0, -1.4, lerp(.45, .7, effort), lerp(.35, .95, effort), .1, .5 * effort, .25);

  // ---- boulet, cadenas, oiseau ----
  const coup = amorti(t, T.clac, 5, 5), tension = Math.sin(t * 63) * .012 * effort; boulet.position.z = -6.4 + .05 * effort * Math.sin(t * 6.5); cad.visible = t < 13.5; const tombe = seg(t, 9.0, .32) ** 2; cad.position.set(0, lerp(CY + tension + .05 * coup, .12, tombe) + Math.abs(amorti(t, 9.32, 5, 7)) * .12, lerp(CZ + .1 * effort, CZ + .7, tombe)); cad.rotation.set(lerp(-.05, -1.35, tombe), .06 * Math.sin(t * 2), .05 * coup + .02 * Math.sin(t * 40) * effort);
  const pic = q => Math.max(0, 1 - Math.abs(t - q) / .07), toc = pic(T.toc) + pic(T.toc + .2), ou = back(seg(t, T.clac, .16), 2.4); cad.userData.anse.position.y = 1.1 + .34 * ou; cad.userData.anse.rotation.y = -.75 * ou * seg(t, T.clac + .05, .25);
  const vole = out3(seg(t, T.vol, .52)), sur = V(0, CY + 2.32, CZ), fuit = seg(t, T.clac + .02, .5), acc = roule || visite || t > 9.4; if (!acc) { fini.copy(sur); fini.x += (1 - vole) * 2.6 + fuit * .5; fini.y += (1 - vole) * 2.2 + .3 * Math.sin(vole * Math.PI) + .34 * ou * 1.2 + fuit * .75; fini.z += (1 - vole) * 3.2 + fuit * 1.1; } else { const e = inOut(seg(t, 9.4, .8)); fini.set(lerp(.5, 1.62 - .1, e), lerp(CY + 3.4, 3.42 + mais.position.y + (hb - .55), e) + (visite ? 0 : 0), lerp(CZ + 1.1, mais.position.z + .35, e)); }
  piaf.position.copy(fini); piaf.visible = t > T.vol - .05; const pose0 = vole >= 1 && t < T.clac || (acc && t > 10.25), batt = pose0 ? 0 : 1; P.replie(pose0 ? 1 : 0); if (batt) P.bat(Math.sin(t * 52) * .85); P.C.rotation.set(toc * .85 + (pose0 && !acc ? .1 : 0), 0, pose0 && t < T.toc - .1 ? .22 * Math.sin((t - 7.85) * 9) : 0); piaf.rotation.y = acc ? -.25 : .28; piaf.scale.setScalar(acc ? .95 : 1.12); P.yeux.userData.regarde(t > T.clac && t < 9.4 ? 1.2 : cl(.6, 1.9), 0, toc ? .3 : 0, .2, .1);

  // ---- chaînes : tendues pendant l'effort, puis elles tombent ----
  const ct = seg(t, T.clac + .08, .42) ** 2, reb = Math.abs(amorti(t, T.clac + .5, 6, 7)) * .1, bas = (p, x, z, k = ct) => V(lerp(p.x, x, k), lerp(p.y, .07 + reb, k), lerp(p.z, z, k)), mou = lerp(.75, .04, clamp(tire)), an = V(0, cad.position.y + 1.62, cad.position.z);
  const chaineVers = (I, sx, dep) => { if (t > 13.5) { I.visible = false; return; } const a = V(sx * .3, CY + 1.5, CZ), P0 = [a]; for (let i = 1; i < 6; i++) { const u = i / 6, p = V(lerp(a.x, dep.x, u), lerp(a.y, dep.y, u) - mou * 4 * u * (1 - u) + tension * 3 * Math.sin(u * 9), lerp(a.z, dep.z, u)); P0.push(p); } P0.push(dep); I.userData.suit(P0.map((p, i) => bas(p, sx * (.5 + i * .3) + .28 * Math.sin(i * 2.1), lerp(-3.0, -1.2, i / 6) + .2 * Math.cos(i * 1.7)))); };
  const za = t < T.clac ? auto.position.z : 0, zm = t < T.clac ? mais.position.z : 0; chaineVers(ch[0], -1, V(-1.62 - ecart, .75, za - 1.62)); chaineVers(ch[1], 1, V(1.62 + ecart, .95, zm - .95));
  if (t < 13.5) { const f = t < T.clac ? auto.position.y : 0, cx = -1.62 - ecart; ch[2].userData.suit([[-1.14, .3], [-1.19, .85], [-.95, 1.26], [-.45, 1.34], [0, 1.35], [.45, 1.34], [.95, 1.26], [1.19, .85], [1.14, .3]].map(([x, y], i) => bas(V(cx + x, y + f, za + 1.12 + .02 * Math.sin(t * 60) * effort), cx + x * 1.12, 1.95 + .25 * Math.sin(i * 1.9)))); const y0 = .8 + (hb - .55), rx = 1.17, rz = .95, tour = []; for (let i = 0; i <= 16; i++) { const a = i / 16 * Math.PI * 2 + Math.PI / 2, c = Math.cos(a), q = Math.sin(a), k = (Math.abs(c) ** 7 + Math.abs(q) ** 7) ** (-1 / 7); tour.push(bas(V(1.62 + ecart + c * k * rx, y0 + .1 * q * effort * -1.6, zm + .1 * effort + q * k * rz), 1.62 + ecart + c * k * rx * 1.12, q * k * rz * 1.15 + .15)); } ch[3].userData.suit(tour); }
  ch[2].visible = ch[3].visible = t < 13.5;

  // ---- fumées ----
  for (let i = 0; i < 26; i++) { const act = effort > .05 || (t > T.part && t < T.part + 1.1), per = .62, ph = ((t + rnd(i) * per) % per) / per, x0 = i % 3 ? -1.62 + (i % 2 ? .9 : -.9) : 1.62 + (rnd(i + 3) - .5) * .8, z0 = (act && t > T.part ? av : elan) + (i % 3 ? -.9 : .1); poseBouffee(fumee, i, x0 + (rnd(i + 5) - .5) * .6, .15 + ph * .75, z0 - .3 - ph * 1.6, .35 + ph * 1.25, act ? .5 * (1 - ph) * Math.min(1, ph * 6) * (effort > .05 ? effort : 1) : 0); }
  for (let i = 0; i < 10; i++) { const per = 1.7, ph = ((t + i * per / 10) % per) / per; poseBouffee(chem, i, 1.62 + .6 + .25 * Math.sin(i + ph * 4) , mais.position.y + hb + 3.0 + ph * 1.5, mais.position.z - .3 - ph * (roule ? 2.4 : .5), .22 + ph * .6, .55 * (1 - ph) * Math.min(1, ph * 5) * (effort > .3 ? 1 : .55)); }
  for (let i = 0; i < 18; i++) { const v = t - T.clac, a = i / 18 * 6.283 + rnd(i) * .5, r = .5 + out3(clamp(v / .55)) * (1 + rnd(i + 7) * 1.3); poseBouffee(eclat, i, Math.cos(a) * r, CY + 1.5 + Math.sin(a) * r, CZ + .6, (.25 + rnd(i + 2) * .5) * (1 - .5 * clamp(v / .6)), v > 0 && v < .6 ? 1 - (v / .6) ** 2 : 0); }

  // ---- textes, avis, iPhone ----
  S.animeMot(mOuv, t, 9.6, 10.9, 5, .025); mOuv.position.set(0, 5.95, -.4); S.animeMot(mAn, t, 11.12, 13.7, 5, .022); mAn.position.set(0, 5.95, av - .2); S.animeMot(mQ, t, 13.95, 15.3, 5, .018); mQ.position.set(0, 5.95, av - .2); S.animeMot(mToi, t, 17.72, 19.5, 5, .03); mToi.position.set(0, 4.05, ZB + 2.5);
  const fa = back(seg(t, T.scan - .05, .5), 1.2), range = inOut(seg(t, 17.2, .5)); facture.visible = t > T.scan - .1; facture.position.set(lerp(-1.6, -.9, fa), lerp(-1.9, HF / 2 + .12, fa) + Math.sin(t * 2.2) * .03 - range * .25, ZB); facture.rotation.set(-.05, .1, .03 + (1 - fa) * .3);
  tel.visible = t > T.scan + .1; if (tel.visible) ecran.userData.dessine(t); const ar = back(seg(t, T.scan + .15, .45), 1.1), r = inOutQ(seg(t, 17.22, .58)); tel.position.set(lerp(lerp(5, 1.06, ar), 0, r), lerp(1.42, 1.85, r) + Math.sin(t * 2) * .03, lerp(ZB + 1.34, ZB + 2.6, r)); tel.rotation.set(lerp(-.06, 0, r), lerp(lerp(-1.6, -.26, ar), 0, r), lerp((1 - ar) * -.5 - .05, 0, r) + amorti(t, T.ok + .05, 2, 5) * .05); laser(t, T.laser, facture, .9);
}

const fin = X.carteFin('ET TON CADENAS ?', T.logo, T.titre);
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { S.sousTitres(g, t, sous); X.pastille(g, t, T.ok + .1, T.logo); fin(g, t); } } });
window.pret = true;
