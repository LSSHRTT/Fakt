// « Le jeu de Noël » : à table, chacun dit combien il paie son forfait. Le plus cher fait la vaisselle.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import { salon, lumieres } from '../src/decor_salon.js';
const { THREE, W, H, seg, out3, back, inOut, inOutQ, lerp, chute, amorti, rnd, clamp, mat, ombre, toile, rr, JAUNE, VERT } = S;

// repères (secondes) : calés sur la voix, voir noel.son.json
const T = { titre: .02, tel: 2.0, mamie: 4.0, cousin: 5.35, tonton: 6.95, clac: 8.12, aie: 8.3, matin: 12.02, scan: 12.65, vingt: 14.15, ok: 15.42, logo: 16.45, noel: 17.35, fin: 20 };

await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#1a0d07', 26, 70);
const L = lumieres(scene);
let cam; const monde = S.rendu(scene, { get cam() { return cam.cam; }, pose: t => cam.pose(t) }, { expo: 1.0, grade: [.98, 1, 1.12], vignette: .8, photo: true, ech: globalThis.ECH ?? .78, sous: (i, N) => L.sous(i, N) });
const D = await salon(monde.R, scene), { soir } = D;
const [mamie, cousin, tonton, choc, sc0, sc1, sc2, res] = await Promise.all(['images/mamie', 'images/cousin', 'images/tonton_fier', 'images/tonton_choc', 'ecrans/n_scan0', 'ecrans/n_scan1', 'ecrans/n_scan2', 'ecrans/n_res'].map(n => O.image(`/${n}.jpg`)));

// ---- les écrans des trois convives : une affiche de contact, comme sur iPhone ----
function affiche(nom, photo, photo2) {
  const t = toile(786, 1704, () => {}), { g } = t.userData;
  t.userData.dessine = u => {
    const pose = im => { const k = Math.max(786 / im.width, 1704 / im.height); g.drawImage(im, (786 - im.width * k) / 2, (1704 - im.height * k) / 2, im.width * k, im.height * k); };
    g.globalAlpha = 1; pose(photo); if (photo2 && u > 0) { g.globalAlpha = u; pose(photo2); g.globalAlpha = 1; }
    const d = g.createLinearGradient(0, 1050, 0, 1704); d.addColorStop(0, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(0,0,0,.55)'); g.fillStyle = d; g.fillRect(0, 1050, 786, 654);
    O.barreIOS(g); g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(255,255,255,.82)'; g.font = '700 36px Inter'; g.fillText('Mon forfait', 393, 196); g.fillStyle = '#fff'; g.font = '700 146px Inter'; g.shadowColor = 'rgba(0,0,0,.25)'; g.shadowBlur = 30; g.fillText(nom, 393, 305); g.shadowBlur = 0;
    g.fillStyle = 'rgba(20,16,14,.62)'; rr(g, 44, 1330, 698, 216, 56); g.fill(); g.lineWidth = 2; g.strokeStyle = 'rgba(255,255,255,.22)'; g.stroke(); g.fillStyle = '#fff'; g.font = '700 118px Inter'; g.fillText('••,•• €', 393, 1424); g.fillStyle = 'rgba(255,255,255,.66)'; g.font = '500 31px Inter'; g.fillText('par mois · exemple', 393, 1507); O.indicateur(g); t.needsUpdate = true;
  }; t.userData.dessine(0); return t;
}
const convives = [
  { nom: 'Mamie', p: [mamie], x: -2.05, z: 2.9, ry: .16, t: T.tel }, { nom: 'Cousin', p: [cousin], x: 2.35, z: -1.9, ry: -.18, t: T.tel + .35 }, { nom: 'Tonton', p: [tonton, choc], x: -1.75, z: -8.2, ry: .1, t: T.tel + .7 },
].map((v, i) => {
  const G = new THREE.Group(); G.position.set(v.x, 0, v.z); G.rotation.y = v.ry; const so = O.sousAssiette(), a = O.assiette(1.08); a.position.y = .06; G.add(so, a);
  const nap = O.serviette(D.rouge), f = O.fourchette(), k = O.couteau(); nap.position.set(-3.25, .02, .1); f.position.set(-3.25, .13, .1); k.position.set(3.0, .03, .1); G.add(nap, f, k);
  const tex = affiche(v.nom, ...v.p), pivot = new THREE.Group(); pivot.position.set(0, .2, .32); const p = O.iphone(tex, 1.76, { teinte: ['#c9b9a4', '#8fa0b5', '#a39a8e'][i], dos: ['#b9a891', '#51647d', '#857b70'][i] }); p.position.y = p.userData.H / 2; pivot.add(p); G.add(pivot); soir.add(G);
  return { ...v, G, a, f, k, pivot, tex };
});

// ---- étiquettes de prix en carton, avec leur ficelle ----
const etiquette = (txt, k) => { const G = O.etiquette(txt, k); soir.add(G); return G; };
const tags = [{ o: etiquette('€', 1.12), x: -1.35, y: .3, z: 4.15, t: 4.33, ry: -.1, rz: .06 }, { o: etiquette('€€', 1.35), x: 1.95, y: .3, z: -.55, t: 5.93, ry: .1, rz: -.05 }, { o: etiquette('€€€€€', 1.42), x: -.65, y: .08, z: -5.3, t: T.clac - .3, ry: -.05, rz: .035 }];

// ---- la vaisselle, l'éponge et la mousse ----
const pile = []; for (let i = 0; i < 15; i++) { const a = O.assiette(.68 + rnd(i) * .06); pile.push(a); soir.add(a); }
const eponge = new THREE.Group(); { const pores = toile(256, 256, g => { g.fillStyle = '#f2b824'; g.fillRect(0, 0, 256, 256); for (let i = 0; i < 420; i++) { g.fillStyle = `rgba(150,95,0,${.15 + rnd(i) * .3})`; g.beginPath(); g.ellipse(rnd(i * 3.1) * 256, rnd(i * 1.9) * 256, 1.5 + rnd(i) * 5, 1 + rnd(i + 4) * 4, rnd(i) * 3, 0, 7); g.fill(); } }), j = new THREE.Mesh(new O.Boite(1.25, .34, .82, .07), mat('#fff', .95, 0, { map: pores })), v = new THREE.Mesh(new O.Boite(1.25, .13, .82, .05), mat('#1b7a45', 1)); v.position.y = .23; eponge.add(j, v); ombre(eponge); soir.add(eponge); }
const mB = new THREE.MeshPhysicalMaterial({ color: '#fff', roughness: .03, transparent: true, opacity: .32, envMapIntensity: 3.4, clearcoat: 1, iridescence: 1, iridescenceIOR: 1.35, depthWrite: false }), gB = new THREE.SphereGeometry(1, 26, 18), mousse = []; for (let i = 0; i < 54; i++) { const b = new THREE.Mesh(gB, mB); b.userData.r = .06 + rnd(i) ** 2 * .24; mousse.push(b); soir.add(b); }

// ---- mots en relief ----
const o = { verni: true, lueur: .34, prof: .3, tranche: '#b4530a' }, m1 = S.mot('LE JEU', 2, { large: 4.5, ...o }), m2 = S.mot('DE NOËL', 2, { large: 4.8, ...o }); m1.position.set(0, 4.95, -4.4); m2.position.set(0, 3.55, -4.2);
const mA = S.mot('AÏE !', 2.7, { large: 3.9, ...o, face: '#f2331c', tranche: '#6d0f06', lueur: .3 }); mA.position.set(-.45, 4.35, -6.4); const mV1 = S.mot('LA', 1.05, { large: .9, ...o }), mV2 = S.mot('VAISSELLE !', 1.05, { large: 3.9, ...o }); mV1.position.set(-1.7, 5.98, -6.4); mV2.position.set(-.2, 4.95, -6.2); soir.add(m1, m2, mA, mV1, mV2);

// ================= le lendemain matin =================
const matin = new THREE.Group(); scene.add(matin); const jour = await O.decorPhoto(monde.R, 'christmas_photo_studio_05', .772, { fond: 1.0, plafond: 12 }); jour.sphere.position.y = 4.2; matin.add(jour.sphere);
{ const c = D.chemin(6.4, 31, 0, (g, w, h) => { g.fillStyle = '#e6dfd0'; g.fillRect(0, 0, w, h); for (let i = 0; i < 26000; i++) { g.fillStyle = rnd(i) > .5 ? 'rgba(255,255,248,.16)' : 'rgba(110,98,78,.09)'; const v = rnd(i + 3) > .5; g.fillRect(rnd(i * 1.7) * w, rnd(i * 2.3) * h, v ? 34 : 1.6, v ? 1.6 : 34); } }), m = D.lin.clone(); m.map = c.t; const n = new THREE.Mesh(c.g, m); n.position.set(0, .005, -2.2); n.receiveShadow = true; matin.add(n); }
const [the, cro] = await Promise.all([O.modele('tea_set_01', { tea_set_01_plate_large_circular_03: .32, tea_set_01_cup_small_01: 1.35, tea_set_01_saucer_circular_03: .3, tea_set_01_teapot_01: 3.0, tea_set_01_teapot_01_lid: .6 }), O.modele('croissant', 1.0)]);
const pos = (o, x, y, z, ry = 0) => { o.position.set(x, y, z); o.rotation.y = ry; matin.add(o); return o; };
pos(the.tea_set_01_plate_large_circular_03, 2.75, .03, -2.3); pos(cro.croissant, 2.75, .2, -2.3, .7); pos(the.tea_set_01_saucer_circular_03, -2.65, .03, -1.9); pos(the.tea_set_01_cup_small_01, -2.65, .16, -1.9, .6);
const cafe = new THREE.Mesh(new THREE.CircleGeometry(.62, 40), new THREE.MeshPhysicalMaterial({ color: '#2a1206', roughness: .08, clearcoat: 1 })); cafe.rotation.x = -Math.PI / 2; pos(cafe, -2.65, 1.18, -1.9); cafe.rotation.set(-Math.PI / 2, 0, 0);
pos(O.cadeau(1.7, 1.3, 1.4, O.papier('#f0e9da', '#b01a2c', 'pois'), '#a3142a'), 3.1, .02, -6.4, .5); pos(O.boule(.34, 0, 1.3), -1.6, .36, -4.6); pos(O.boule(.26, 1, 1.5), -.9, .28, -5.2); { const g = O.guirlande(-6.2, -8.2, z => (z + 7.2) * 3.2, 46); matin.add(g); }
const papier = toile(1000, 1390, (g, w, h) => {
  g.fillStyle = '#fbfaf6'; g.fillRect(0, 0, w, h); g.fillStyle = '#17804f'; g.beginPath(); g.arc(112, 122, 46, 0, 7); g.fill(); g.fillStyle = '#fff'; g.font = '800 58px Barlow'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('M', 112, 126); g.textAlign = 'left'; g.fillStyle = '#17181a'; g.font = '800 96px Barlow'; g.fillText('FACTURE MOBILE', 184, 128); g.fillStyle = '#7c7a74'; g.font = '500 28px Inter'; g.fillText('Exemple · décembre 2026', 72, 222); g.fillStyle = '#d9d6ce'; g.fillRect(72, 270, w - 144, 3);
  const li = [['Forfait mobile', 1], ['Appels et SMS', 0], ['Données', 0], ['Options', 1], ['Assurance téléphone', 1], ['Service client', 0]]; li.forEach(([a, p], i) => { const y = 330 + i * 92; g.fillStyle = '#2b2a28'; g.font = '700 34px Inter'; g.fillText(a, 72, y); g.fillStyle = '#b9b6ae'; rr(g, 72, y + 28, 260 + rnd(i) * 170, 11, 6); g.fill(); g.textAlign = 'right'; g.fillStyle = p ? '#2b2a28' : '#9b988f'; g.font = '700 34px Inter'; g.fillText(p ? '••,•• €' : 'inclus', w - 72, y); g.textAlign = 'left'; g.fillStyle = '#ebe8e0'; g.fillRect(72, y + 54, w - 144, 2); });
  g.fillStyle = '#17181a'; rr(g, 60, 960, w - 120, 150, 26); g.fill(); g.fillStyle = '#fff'; g.font = '800 62px Barlow'; g.fillText('TOTAL À PAYER', 104, 1040); g.textAlign = 'right'; g.fillStyle = JAUNE; g.font = '800 84px Barlow'; g.fillText('••,•• €', w - 104, 1040); g.textAlign = 'left'; let x = 72; for (let i = 0; i < 74; i++) { const l = 2 + Math.floor(rnd(i) * 4) * 2; g.fillStyle = '#17181a'; if (i % 2) g.fillRect(x, 1190, l, 96); x += l + 1; } g.fillStyle = '#a8a59c'; for (let i = 0; i < 3; i++) { rr(g, 520, 1200 + i * 34, 400 - i * 70, 10, 5); g.fill(); }
});
const gp = new THREE.PlaneGeometry(3.5, 4.86, 24, 60), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const x = pp.getX(i), y = pp.getY(i); pp.setZ(i, .05 + .3 * Math.max(0, (y - 1.2) / 1.25) ** 2 + .14 * Math.max(0, (-y - 1.4) / 1.05) ** 2 - .03 * Math.exp(-(((y - .05) / .05) ** 2)) + .012 * Math.sin(x * 1.7 + y)); } gp.computeVertexNormals();
const facture = new THREE.Mesh(gp, new THREE.MeshPhysicalMaterial({ map: papier, roughness: .82, side: THREE.DoubleSide })); facture.rotation.set(-Math.PI / 2, 0, .05); facture.position.set(0, .03, 0); matin.add(ombre(facture));
const ecranApp = toile(786, 1704, () => {}), hero = O.iphone(ecranApp, 1.92, { teinte: '#b8aea2', dos: '#968c80' }); hero.userData.ecran.material.specularIntensity = .22; matin.add(hero);
const laser = new THREE.Mesh(new THREE.PlaneGeometry(4.1, .07), new THREE.MeshBasicMaterial({ color: new THREE.Color(VERT).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); laser.rotation.x = -Math.PI / 2;
const nappe = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { f: { value: 1 } }, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 v;uniform float f;void main(){float a=(1.-v.y*.8)*smoothstep(0.,.1,v.x)*smoothstep(1.,.9,v.x);gl_FragColor=vec4(vec3(.05,1.,.45)*a*.22*f,1.);}' })), lv = new THREE.PointLight(VERT, 0, 8, 1.7); matin.add(laser, nappe, lv);
const m20 = S.mot('20 SECONDES', 1.1, { large: 2.9, ...o }); m20.position.set(0, 5.05, -.3); matin.add(m20);

function dessineApp(t) {
  const { g } = ecranApp.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; const plein = (im, a = 1) => { g.globalAlpha = a; g.drawImage(im, 0, 0, 786, 1704); g.globalAlpha = 1; };
  if (t < 13.95) { // viseur : on cadre la facture
    const p = inOut(seg(t, T.scan, 1.15)); g.fillStyle = '#d9d2c3'; g.fillRect(0, 0, 786, 1704); g.save(); g.translate(393, 1010 - p * 170); g.rotate(-.05 + p * .03); g.shadowColor = 'rgba(0,0,0,.35)'; g.shadowBlur = 40; g.drawImage(papier.userData.c, -310, -431, 620, 862); g.restore();
    let d = g.createLinearGradient(0, 0, 0, 300); d.addColorStop(0, 'rgba(0,0,0,.9)'); d.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = d; g.fillRect(0, 0, 786, 300); d = g.createLinearGradient(0, 1340, 0, 1704); d.addColorStop(0, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(0,0,0,.8)'); g.fillStyle = d; g.fillRect(0, 1340, 786, 364);
    g.strokeStyle = VERT; g.lineWidth = 11; g.lineCap = 'round'; g.lineJoin = 'round'; for (const [x, y, a, b] of [[60, 370, 1, 1], [726, 370, -1, 1], [60, 1300, 1, -1], [726, 1300, -1, -1]]) { g.beginPath(); g.moveTo(x, y + b * 78); g.lineTo(x, y + b * 22); g.quadraticCurveTo(x, y, x + a * 22, y); g.lineTo(x + a * 78, y); g.stroke(); }
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.font = '700 40px Inter'; g.fillText('Cadre ta facture', 393, 190); g.lineWidth = 8; g.strokeStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 66, 0, 7); g.stroke(); g.fillStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 52, 0, 7); g.fill(); const f = 1 - seg(t, 13.8, .15); if (t > 13.8) { g.fillStyle = `rgba(255,255,255,${1 - f * .3})`; g.fillRect(0, 0, 786, 1704); }
  } else { plein(sc0); plein(sc1, seg(t, 14.35, .12)); plein(sc2, seg(t, 14.85, .12)); plein(res, seg(t, T.ok - .05, .12)); const fl = 1 - seg(t, 13.95, .2); if (fl > 0) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, 786, 1704); } }
  O.barreIOS(g, '10:24'); O.indicateur(g); ecranApp.needsUpdate = true;
}

// ---- caméras ----
const camS = S.camera([
  { p: [2.4, 9.6, 15.5], l: [0, .8, -1.5], fov: 42, ap: .05 }, { t: 1.15, d: 1.15, p: [0, 5.2, 9.8], l: [0, 3.2, -3.2], fov: 42, ap: .055, e: out3 }, { t: 3.7, d: 1.9, p: [.35, 6.0, 9.6], l: [0, 1.5, -1.6], fov: 43, ap: .06, e: inOut },
  { t: 4.12, d: .5, p: [-1.5, 3.2, 11.0], l: [-1.8, 1.72, 2.9], fov: 38, ap: .075 }, { t: 5.5, d: .5, p: [1.9, 3.3, 6.2], l: [2.2, 1.75, -1.9], fov: 38, ap: .075 }, { t: 7.15, d: .6, p: [-1.3, 3.3, .4], l: [-1.55, 1.95, -8.2], fov: 37, ap: .075 },
  { t: 8.05, d: .5, p: [-.6, 3.4, 5.4], l: [-.6, 3.25, -7.6], fov: 42, ap: .07, e: inOut }, { t: 9.75, d: .5, p: [-.25, 3.3, 4.8], l: [-.25, 3.25, -7.2], fov: 42, ap: .07 }, { t: 11.4, d: 1.6, p: [-.1, 4.0, 4.6], l: [-.1, 3.85, -7.2], fov: 42, ap: .07, e: inOut },
], [[4.63, .05], [6.23, .07], [T.clac, .42], [T.aie + .35, .1], [11.35, .08]]);
const camM = S.camera([
  { p: [2.6, 7.2, 10.2], l: [0, 1.2, -.4], fov: 41, ap: .06 }, { t: 12.75, d: .8, p: [.9, 6.3, 8.9], l: [0, 1.55, -.3], fov: 41, ap: .06, e: out3 }, { t: 14.4, d: .8, p: [0, 3.7, 9.0], l: [0, 3.2, 0], fov: 40, ap: .06, e: inOut }, { t: 15.6, d: 1.2, p: [0, 3.5, 8.3], l: [0, 3.15, 0], fov: 40, ap: .06, e: inOut }, { t: 16.62, d: .7, p: [0, 3.1, 1.15], l: [0, 3.1, 0], fov: 40, ap: .008, e: u => u * u * u },
], []);
cam = S.relais(camS, camM, T.matin);

const sous = [
  [['Ce', .28], ['soir,', .38], ['à', .77], ['table,', .92], 1.26], [['lance', 1.29], ['le', 1.62], ['jeu !', 1.77], 2.14], [['Chacun', 2.17], ['dit', 2.48], ['combien', 2.64], ['il', 3.0], 3.02], [['paie', 3.05], ['son', 3.37], ['forfait.', 3.53], 3.95],
  [['Mamie ?', 4.0], 4.32], [['Tout', 4.35], ['petit', 4.6], ['prix.', 4.78], 5.15], [['Ton', 5.36], ['cousin ?', 5.5], 5.92], [['Ça', 5.95], ['passe.', 6.14], 6.75], [['Et', 6.96], ['tonton…', 7.1], 8.0],
  [['Le', 9.72], ['plus', 9.8], ['cher', 9.98], 10.14], [['fait', 10.17], ['la', 10.36], ['vaisselle !', 10.48], 11.3], [['Et', 11.92], ['demain,', 12.0], 12.38], [['il', 12.41], ['scanne', 12.5], ['sa', 12.82], ['facture', 13.0], 13.32], [['avec', 13.35], ['MyFakt.', 13.55], 14.05],
  [['En', 14.15], ['20', 14.25], ['secondes,', 14.5], 14.98], [['il', 15.01], ['sait', 15.1], ["s'il", 15.28], ['peut', 15.48], 15.55], [['payer', 15.58], ['moins.', 15.8], 16.3],
];

let mode = '', vu = -1;
function update(t) {
  const k = t < T.matin ? 'soir' : 'matin'; if (k === 'matin' && t !== vu) dessineApp(vu = t);
  if (k !== mode) { mode = k; soir.visible = k === 'soir'; matin.visible = k === 'matin'; const p = k === 'soir' ? D.photo : jour; scene.environment = p.env; scene.environmentRotation.y = p.angle; scene.environmentIntensity = k === 'soir' ? 1.05 : .5; scene.fog.color.set(k === 'soir' ? '#1a0d07' : '#cfc9c2');
    L.cle.color.set(k === 'soir' ? '#ffe3c6' : '#fff3e2'); L.cle.intensity = k === 'soir' ? 430 : 330; L.ciel.color.set(k === 'soir' ? '#ffe6cc' : '#eef3ff'); L.ciel.intensity = k === 'soir' ? .55 : .75; L.contre.intensity = k === 'soir' ? 1.0 : .5; L.contre.color.set(k === 'soir' ? '#ff9a55' : '#ffffff'); }
  const s = cam.pose(t); L.centre.set(s.l[0], 0, k === 'soir' ? Math.min(2, s.l[2] + 2) : 0); L.pos.set(L.centre.x - 7, 13.5, L.centre.z + 8); if (k === 'soir') majSoir(t); else majMatin(t);
}
function majSoir(t) {
  D.maj(t); S.animeMot(m1, t, T.titre, 2.0, 8); S.animeMot(m2, t, T.titre + .28, 2.08, 8); S.animeMot(mA, t, T.aie, 9.35, 8, .05); S.animeMot(mV1, t, 10.42, 11.9, 7); S.animeMot(mV2, t, 10.5, 11.9, 7, .03);
  const choc2 = t >= T.clac ? T.clac : 1e9, u2 = seg(t, T.clac + .06, .1); if (convives[2].tex.userData.u !== u2) { convives[2].tex.userData.u = u2; convives[2].tex.userData.dessine(u2); }
  for (const [i, v] of convives.entries()) {
    const u = seg(t, v.t, .42); v.pivot.rotation.x = lerp(Math.PI / 2 - .02, -.16, back(u, 1.6)) + amorti(t, v.t + .42, 3, 8) * .12; v.pivot.position.set(0, lerp(.42, .2, u), lerp(1.75, .32, out3(u)));
    if (i === 2) { const s = t - choc2, sa = s > 0 ? Math.max(0, .75 * (1 - ((s - .22) / .22) ** 2)) * (s < .44 ? 1 : 0) : 0; v.f.position.y = .13 + sa; v.k.position.y = .03 + sa; v.f.rotation.z = sa * .9; v.k.rotation.z = -sa * .8; v.a.position.y = .06 + sa * .35; v.pivot.position.y += sa * .5; v.pivot.rotation.x -= sa * .12; }
  }
  for (const [i, g] of tags.entries()) { const h = chute(t, g.t, 12, .3, i === 2 ? .035 : .1); g.o.visible = t > g.t; g.o.position.set(g.x, g.y + g.o.userData.b + h, g.z); g.o.rotation.set(-.09, g.ry, g.rz + amorti(t, g.t + .3, 3.5, 6) * (i === 2 ? .1 : .16)); if (i === 2 && t > 9.45) g.o.position.y += inOut(seg(t, 9.45, .4)) * 13; }
  pile.forEach((a, i) => { const t0 = 9.95 + i * .092, h = chute(t, t0, 9, .26, .05), y = .3 + i * .19, o = Math.sin(t * 5 + 1) * .012 * i * seg(t, 10.4, .6); a.visible = t > t0; a.position.set(1.05 + (rnd(i + 5) - .5) * .14 + o, y + h, -5.6 + (rnd(i + 8) - .5) * .1); a.rotation.set((rnd(i) - .5) * .05, i, (rnd(i + 1) - .5) * .05 + o * .4); });
  const t0 = 11.05, h = chute(t, t0, 7, .3, .12), o = Math.sin(t * 5 + 1) * .18 * seg(t, 10.4, .6), yh = .3 + 15 * .19 + .2; eponge.visible = t > t0; eponge.position.set(1.05 + o, yh + h, -5.6); eponge.rotation.set(0, .5, amorti(t, t0 + .3, 3, 6) * .2);
  mousse.forEach((b, i) => { const s = t - t0 - .28; b.visible = s > 0; const a = i * 2.4, r = (.5 + rnd(i) * 1.7) * out3(clamp(s / .6)); b.position.set(1.05 + Math.cos(a) * r, yh + .1 + rnd(i + 3) * 1.6 * out3(clamp(s / .7)) - s * s * .2, -5.6 + Math.sin(a) * r); b.scale.setScalar(b.userData.r * back(clamp(s / .25), 2)); });
}
function majMatin(t) {
  S.animeMot(m20, t, 14.2, 15.36, 6, .03);
  const pr = inOut(seg(t, T.scan, 1.15)), f = Math.min(seg(t, T.scan - .12, .15), 1 - seg(t, T.scan + 1.12, .2)), r = inOutQ(seg(t, 13.75, .75)), zL = lerp(-2.2, 2.3, pr), ar = back(seg(t, 11.95, .62), 1.1), px = lerp(6, 0, ar), py = lerp(3.25, 2.95, r) + Math.sin(t * 2) * .035, pz = lerp(lerp(-.7, .9, pr), 0, r);
  hero.position.set(px, py, pz); hero.rotation.set(lerp(-1.0, 0, r), lerp(.1, 0, r), lerp((1 - ar) * -.8, 0, r) + amorti(t, 14.5, 2, 5) * .05);
  laser.visible = nappe.visible = f > .01; laser.position.set(0, .34, zL); laser.material.opacity = f; const Hn = py - .4; nappe.scale.set(3.7, Hn, 1); nappe.position.set(0, .34 + Hn / 2, (zL + pz) / 2); nappe.rotation.x = Math.atan2(pz - zL, Hn); nappe.material.uniforms.f.value = f; lv.intensity = 9 * f; lv.position.set(0, 1.0, zL);
}

// ---- 2D : mousse qui passe du soir au matin, sous-titres, carte de fin ----
const bul = Array.from({ length: 210 }, (_, i) => ({ x: rnd(i * 1.3 + 4) * W, y: rnd(i * 2.1 + 8) * H, r: 110 + rnd(i + 90) * 190, d: rnd(i + 300) * .16 }));
function transition(g, t) {
  if (t < 11.62 || t > 12.5) return; for (const b of bul) { const a = out3(seg(t, 11.62 + b.d + (1 - b.y / H) * .1, .24)), q = 1 - inOut(seg(t, 12.02 + b.d + (1 - b.y / H) * .14, .22)), r = b.r * Math.min(a, q); if (r < 2) continue; const y = b.y + (1 - a) * 240 - (1 - q) * 160, d = g.createRadialGradient(b.x - r * .3, y - r * .35, r * .08, b.x, y, r); d.addColorStop(0, '#ffffff'); d.addColorStop(.72, '#f3f7fb'); d.addColorStop(.93, '#d3dfea'); d.addColorStop(1, '#eef4f9'); g.fillStyle = d; g.beginPath(); g.arc(b.x, y, r, 0, 7); g.fill(); }
}
const flocons = Array.from({ length: 90 }, (_, i) => [rnd(i) * W, rnd(i + 200) * H, 2 + rnd(i + 400) * 6, 60 + rnd(i + 600) * 150]);
function fin(g, t) {
  const a = seg(t, T.logo - .02, .16); if (a <= 0) return; g.save(); g.globalAlpha = a; const d = g.createRadialGradient(W / 2, 800, 60, W / 2, 900, 1250); d.addColorStop(0, '#0f6a43'); d.addColorStop(.45, '#063b25'); d.addColorStop(1, '#010b07'); g.fillStyle = d; g.fillRect(0, 0, W, H);
  for (const [x, y, r, v] of flocons) { g.globalAlpha = a * (.18 + r * .08); g.fillStyle = '#eafff4'; g.beginPath(); g.arc((x + Math.sin(t * 1.3 + y) * 22 + W) % W, (y + (t - T.logo) * v) % H, r, 0, 7); g.fill(); }
  const z = back(seg(t, T.logo + .04, .42), 2.1), D = 300; g.globalAlpha = Math.min(1, z * 1.2) * a; g.save(); g.translate(W / 2, 640); g.scale(z, z); g.rotate((1 - z) * -.25); g.shadowColor = 'rgba(25,255,140,.55)'; g.shadowBlur = 90; g.fillStyle = '#04130c'; rr(g, -D / 2, -D / 2, D, D, 68); g.fill(); g.shadowBlur = 0; g.save(); rr(g, -D / 2, -D / 2, D, D, 68); g.clip(); g.drawImage(S.getIcone(), -D / 2, -D / 2, D, D); g.restore(); g.lineWidth = 7; g.strokeStyle = JAUNE; rr(g, -D / 2, -D / 2, D, D, 68); g.stroke(); g.restore();
  g.font = '700 156px Inter'; g.textBaseline = 'alphabetic'; g.textAlign = 'left'; const nom = 'MyFakt', L = [...nom].map(c => g.measureText(c).width - 3), tot = L.reduce((x, y) => x + y, 0); let x = (W - tot) / 2;
  [...nom].forEach((c, i) => { const u = seg(t, T.logo + .16 + i * .035, .34); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = i < 2 ? '#fff' : S.VERT_APP; g.fillText(c, x, 990 + (1 - back(u, 1.8)) * 90); x += L[i]; });
  g.textAlign = 'center'; const jn = 'JOYEUX NOËL !'; g.font = '800 128px Barlow'; const LL = [...jn].map(c => g.measureText(c).width + 1), tt = LL.reduce((p, q) => p + q, 0); let xx = (W - tt) / 2;
  [...jn].forEach((c, i) => { const u = seg(t, T.noel + i * .026, .3); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = JAUNE; g.shadowColor = 'rgba(255,190,30,.45)'; g.shadowBlur = 26; g.fillText(c, xx + LL[i] / 2, 1180 - (1 - back(u, 2.4)) * 70); g.shadowBlur = 0; xx += LL[i]; });
  const b = out3(seg(t, T.noel + .55, .4)); g.globalAlpha = a * b; g.font = '700 44px Inter'; g.fillStyle = '#eafff4'; g.fillText("Gratuit sur l'App Store", W / 2, 1300 + (1 - b) * 24); g.font = '500 36px Inter'; g.fillStyle = 'rgba(234,255,244,.72)'; g.fillText('3 scans offerts chaque mois', W / 2, 1362 + (1 - b) * 24); g.restore();
}
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { transition(g, t); S.sousTitres(g, t, sous); fin(g, t); } } });
window.pret = true;
