// « Le tiroir aux vieux contrats » : la nuit, un tiroir s'ouvre ; de vieux contrats y dorment et se servent dans le portefeuille. Clic : grillés ! Puis on scanne la facture.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as K from '../src/objets_tiroir.js';
import { lumieres } from '../src/decor_salon.js';
const { THREE, W, H, seg, out3, back, inOut, inOutQ, lerp, chute, amorti, rnd, clamp, toile, rr, JAUNE, VERT } = S, V = (x, y, z) => new THREE.Vector3(x, y, z);

// repères (secondes), calés sur la voix : voir tiroir.son.json
const T = { ouvre: .12, plonge: 1.75, toi: 4.6, mais: 6.3, mois: 7.1, clic: 9.7, grilles: 10.36, scan: 11.45, laser: 12.15, clicPhoto: 13.3, vingt: 13.95, ok: 15.15, logo: 16.75, titre: 17.3, fin: 20.4 };
const PULL = 4.4, FACE = 3.34, RONFLE = 1.9; // tiroir ouvert, façade fermée, période du ronflement

await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#0a1222', 45, 130);
const L = lumieres(scene); L.cle.angle = .62;
let cam; const monde = S.rendu(scene, { get cam() { return cam.cam; }, pose: t => cam.pose(t) }, { expo: 1.05, grade: [1, 1, 1], vignette: .95, photo: true, ech: globalThis.ECH ?? .78, sous: (i, N) => L.sous(i, N) });
const [piece, meuble, lampe, reveil, horloge, livres, plante, cadre, sc0, sc1, sc2, res, imFacture] = await Promise.all([
  O.decorPhoto(monde.R, 'reading_room', .575, { fond: 1, plafond: 10 }), O.entier('vintage_wooden_drawer_01', 8.28), O.entier('desk_lamp_arm_01', 6.4), O.entier('alarm_clock_01', 1.75), O.entier('mantel_clock_01', 1.9), O.modele('book_encyclopedia_set_01', 2.7), O.entier('potted_plant_04', 2.6), O.modele('standing_picture_frame_02', 2.6),
  ...['ecrans/t_scan0', 'ecrans/t_scan1', 'ecrans/t_scan2', 'ecrans/t_res', 'images/facture_gaz'].map(n => O.image(`/${n}.jpg`))]);
piece.sphere.position.y = 3; scene.add(piece.sphere); scene.environment = piece.env; scene.environmentRotation.y = piece.angle;

// ---- le meuble, ce qui est posé dessus ----
let pile = 0;
meuble.position.y = -8.28; scene.add(meuble); const tiroir = meuble.getObjectByName('vintage_wooden_drawer_01_drawer02'), z0 = tiroir.position.z, kM = 8.28 / 1.0905;
const pos = (o, x, y, z, ry = 0) => { o.position.set(x, y, z); o.rotation.y = ry; scene.add(o); return o; };
pos(lampe, 2.75, 0, 1.0, Math.PI - .62); pos(reveil, 1.05, 0, 1.35, -.18); Object.values(livres).slice(0, 7).forEach((b, i) => pos(b, -5.3 + i * .5, 0, -1.3 + rnd(i) * .12, 0)); pos(plante, 4.9, 0, -.6, 1); pos(cadre.standing_picture_frame_02, -.35, 0, -1.4, .12);
const PX = -2.35, PZ = 2.35; Object.values(livres).slice(0, 3).forEach((b, i) => { const c = b.clone(); c.scale.multiplyScalar(.8); c.rotation.set(0, 0, Math.PI / 2); const G = new THREE.Group(); G.add(c); c.position.x = 1.08; G.updateMatrixWorld(true); const bb = new THREE.Box3().setFromObject(G); G.userData.e = bb.max.y - bb.min.y; c.position.y -= bb.min.y; c.position.z -= (bb.min.z + bb.max.z) / 2; G.position.set(PX + (i - 1) * .07, i ? pile : 0, PZ); G.rotation.y = [.1, -.06, .05][i]; pile = (i ? pile : 0) + G.userData.e; scene.add(G); });
const pf = K.portefeuille(); pos(pf, PX, pile, PZ, .22);
let ampoule; lampe.traverse(m => { if (m.isMesh && /light/.test(m.material.name)) ampoule = m; }); if (ampoule) { ampoule.material = new THREE.MeshBasicMaterial({ color: '#111' }); ampoule.castShadow = false; }
lampe.updateMatrixWorld(true); const bA = new THREE.Box3().setFromObject(ampoule), P0 = bA.getCenter(V(0, 0, 0)), CIBLE = V(0, -.6, 6.0), rai = K.faisceau(), dirF = CIBLE.clone().sub(P0).normalize(); rai.scale.set(1, 9, 1); rai.quaternion.setFromUnitVectors(V(0, -1, 0), dirF); rai.position.copy(P0).addScaledVector(dirF, 4.55); scene.add(rai); const halo = S.lueur('#ffcf8a', 1.5, 0); halo.position.copy(P0).addScaledVector(dirF, .25); scene.add(halo);
const croix = K.croisillons(); scene.add(croix);

// ---- dans le tiroir ----
const D = new THREE.Group(); scene.add(D);
const gaz = K.contrat({ titre: 'GAZ', coul: '#d9601f', dessin: K.FLAMME, bonnet: ['#2f5d8a', '#f3ead6'], sens: 1, vieux: .45, iris: '#7a4a1e', graine: 3 }), mob = K.contrat({ titre: 'FORFAIT', coul: '#6b4fa0', dessin: null, bonnet: ['#b8323f', '#f3ead6'], sens: -1, vieux: .3, iris: '#3d6b4f', graine: 17 }), ass = K.contrat({ titre: 'ASSURANCE', coul: '#2c6e63', dessin: null, bonnet: ['#4d7a4a', '#f0d9a0'], sens: 1, vieux: .95, moustache: true, iris: '#4a6f96', h: 4.3, w: 1.95, graine: 41 });
D.add(gaz, mob, ass); const couette = K.couette(); D.add(couette);
const web = K.araignee(1.55), web2 = K.araignee(1.2); ass.userData.C.add(web); web.position.set(-1.25, 3.3, -.12); web.rotation.set(0, 0, -Math.PI * .5); D.add(web2); web2.position.set(1.32, -.2, -4.2); web2.rotation.y = .3; web2.scale.x = -1;
const NT = 230, tas = K.pieces(NT); D.add(tas); for (let i = 0; i < NT; i++) { const a = rnd(i) * 6.28, r = Math.sqrt(rnd(i + 300)), x = Math.cos(a) * r * 1.6, z = -1.35 + Math.sin(a) * r * 1.0, h = -1.55 + .85 * (1 - r * r) + .12 * Math.sin(x * 4 + z * 3); tas.userData.pose(i, x, h + rnd(i + 5) * .1, z, (rnd(i + 1) - .5) * 1.3, rnd(i + 2) * 6, (rnd(i + 3) - .5) * 1.3); } tas.instanceMatrix.needsUpdate = true;
const VOL = Array.from({ length: 15 }, (_, i) => ({ t: 6.92 + i * .14, x: 1.68 + (rnd(i) - .5) * .3, d: .92 })), vole = K.pieces(VOL.length, .25); scene.add(vole);
const JET = 34, jet = K.pieces(JET, .25); scene.add(jet); const mP = K.pieces(4, .27); scene.add(mP);

// ---- textes 3D ----
const o = { verni: true, lueur: .34, prof: .3, tranche: '#b4530a' }, mChut = S.mot('CHUT…', 1.2, { large: 2.9, ...o }), mGr = S.mot('GRILLÉS !', 1.3, { large: 3.3, ...o }), m20 = S.mot('20 SECONDES', 1.1, { large: 2.75, ...o }); scene.add(mChut, mGr, m20);
const zz = Array.from({ length: 9 }, () => { const m = S.mot('Z', .5, { verni: true, face: '#dcebff', tranche: '#5a86c8', lueur: .42, prof: .3 }); scene.add(m); return m; });
const poudre = K.poussiere(210, [-4, -1, 0, 4, 6, 10]); scene.add(poudre); const nuage = K.poussiere(120, [-2, -.6, 6, 2, 2.4, 8.4]); nuage.material.size = .14; scene.add(nuage);

// ---- facture, iPhone ----
const papier = toile(1000, 1390, g => g.drawImage(imFacture, 0, 0, 1000, 1390)), LF = 2.2, HF = LF * 1.39, gp = new THREE.PlaneGeometry(LF, HF, 24, 50), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const x = pp.getX(i), y = pp.getY(i); pp.setZ(i, .06 * (x / 1.1) ** 2 + .03 * Math.sin(y * 2.3 + x) + .2 * Math.max(0, (-y - 1.0) / .53) ** 2); } gp.computeVertexNormals();
const facture = S.ombre(new THREE.Mesh(gp, new THREE.MeshPhysicalMaterial({ map: papier, roughness: .82, side: THREE.DoubleSide }))); scene.add(facture);
const ecranApp = toile(786, 1704, () => {}), tel = O.iphone(ecranApp, 1.78, { teinte: '#b8aea2', dos: '#968c80' }); tel.userData.ecran.material.specularIntensity = .22; scene.add(tel);
const laser = new THREE.Mesh(new THREE.PlaneGeometry(LF + .35, .07), new THREE.MeshBasicMaterial({ color: new THREE.Color(VERT).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })), voile = new THREE.Mesh(new THREE.PlaneGeometry(LF, 1), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { f: { value: 1 } }, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 v;uniform float f;void main(){gl_FragColor=vec4(vec3(.05,1.,.45)*pow(1.-v.y,1.6)*.26*f,1.);}' })), lv = new THREE.PointLight(VERT, 0, 8, 1.7); scene.add(laser, voile, lv); const lPf = new THREE.PointLight('#dfe9ff', 0, 4.4, 1.5); lPf.position.set(PX - .5, pile + 2.6, PZ + 1.9); scene.add(lPf);

function dessineApp(t) {
  const { g } = ecranApp.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; const plein = im => g.drawImage(im, 0, 0, 786, 1704), clic = T.clicPhoto;
  if (t < clic + .15) {
    const p = inOut(seg(t, T.laser, 1.0)); g.fillStyle = '#6b4526'; g.fillRect(0, 0, 786, 1704); g.save(); g.translate(393, 880 - p * 40); g.rotate(.04 - p * .035); g.shadowColor = 'rgba(0,0,0,.45)'; g.shadowBlur = 40; g.drawImage(papier.userData.c, -310, -431, 620, 862); g.restore();
    let d = g.createLinearGradient(0, 0, 0, 300); d.addColorStop(0, 'rgba(0,0,0,.9)'); d.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = d; g.fillRect(0, 0, 786, 300); d = g.createLinearGradient(0, 1340, 0, 1704); d.addColorStop(0, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(0,0,0,.8)'); g.fillStyle = d; g.fillRect(0, 1340, 786, 364);
    g.strokeStyle = VERT; g.lineWidth = 11; g.lineCap = 'round'; g.lineJoin = 'round'; for (const [x, y, a, b] of [[60, 370, 1, 1], [726, 370, -1, 1], [60, 1300, 1, -1], [726, 1300, -1, -1]]) { g.beginPath(); g.moveTo(x, y + b * 78); g.lineTo(x, y + b * 22); g.quadraticCurveTo(x, y, x + a * 22, y); g.lineTo(x + a * 78, y); g.stroke(); }
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.font = '700 40px Inter'; g.fillText('Cadre ta facture', 393, 190); g.lineWidth = 8; g.strokeStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 66, 0, 7); g.stroke(); g.fillStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 52, 0, 7); g.fill(); if (t > clic) { g.fillStyle = `rgba(255,255,255,${.7 + .3 * seg(t, clic, .15)})`; g.fillRect(0, 0, 786, 1704); }
  } else { plein(t >= T.ok ? res : t >= 14.62 ? sc2 : t >= 14.05 ? sc1 : sc0); const fl = 1 - seg(t, clic + .15, .2); if (fl > 0) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, 786, 1704); } }
  O.barreIOS(g, '03:12'); O.indicateur(g); ecranApp.needsUpdate = true;
}

// ---- caméra ----
cam = S.camera([
  { p: [.3, 2.9, 20.5], l: [0, 1.15, 4], fov: 40, ap: .09 }, { t: 1.8, d: 1.8, p: [0, 3.1, 18.6], l: [0, 1.2, 4.5], fov: 40, ap: .09, e: out3 },
  { t: 2.75, d: .95, p: [.1, 4.3, 14.6], l: [0, .75, 5.6], fov: 36, ap: .09, e: inOut }, { t: 4.4, d: 1.6, p: [-.1, 3.9, 13.7], l: [0, .85, 5.6], fov: 36, ap: .09, e: u => u },
  { t: 5.1, d: .6, p: [-.9, 3.4, 10.4], l: [-.05, 2.0, 4.6], fov: 34, ap: .07 }, { t: 6.1, d: 1.0, p: [-.6, 3.3, 9.9], l: [-.05, 2.0, 4.6], fov: 34, ap: .07, e: u => u },
  { t: 6.6, d: .5, p: [1.7, 2.7, 12.2], l: [.72, .75, 5.6], fov: 34, ap: .07 }, { t: 6.98, d: .38, p: [1.6, 2.7, 12.0], l: [.72, .78, 5.6], fov: 34, ap: .07, e: u => u },
  { t: 7.36, d: .38, p: [-4.1, 4.2, 11.6], l: [-2.3, 2.15, 2.4], fov: 34, ap: .06, e: inOut }, { t: 7.92, d: .56, p: [-4.0, 4.1, 11.0], l: [-2.3, 2.3, 2.4], fov: 34, ap: .06, e: u => u },
  { t: 8.42, d: .5, p: [.7, 4.5, 17.2], l: [-.2, 1.1, 4.6], fov: 38, ap: .08, e: inOut }, { t: 9.5, d: 1.08, p: [.35, 4.3, 16.4], l: [-.15, 1.05, 4.7], fov: 38, ap: .08, e: u => u },
  { t: 9.98, d: .3, p: [0, 3.8, 18.6], l: [0, 1.85, 5.2], fov: 40, ap: .07, e: out3 }, { t: 11.3, d: 1.2, p: [0, 3.9, 17.9], l: [0, 1.85, 5.2], fov: 40, ap: .07, e: u => u },
  { t: 12.1, d: .65, p: [.2, 2.3, 21.6], l: [.05, .95, 7.6], fov: 36, ap: .055 }, { t: 13.35, d: 1.2, p: [.1, 2.2, 21.0], l: [.05, .9, 7.6], fov: 36, ap: .055, e: u => u },
  { t: 14.1, d: .7, p: [0, 1.4, 19.7], l: [0, 1.05, 11], fov: 40, ap: .05, e: inOut }, { t: 16.2, d: 1.8, p: [0, 1.25, 19.0], l: [0, 1.05, 11], fov: 40, ap: .05, e: inOut }, { t: 16.92, d: .7, p: [0, .75, 12.1], l: [0, .75, 11], fov: 40, ap: .006, e: u => u * u * u },
], [[1.95, .05], [T.clic + .02, .09], [T.grilles + .3, .1]]);

const sous = [
  [['Chuuut…', .3], 1.05], [['Dans', 1.27], ['ton', 1.42], ['tiroir,', 1.62], 2.3], [['de', 2.42], ['vieux', 2.55], ['contrats', 2.82], ['dorment.', 3.24], 3.95],
  [['Toi,', 4.62], ['tu', 5.06], ['les', 5.16], ['as', 5.27], ['oubliés.', 5.4], 6.1], [['Mais', 6.32], ['eux…', 6.56], 7.0], [['chaque', 7.12], ['mois,', 7.42], 7.88], [['ils', 7.97], ['se', 8.16], ['servent !', 8.34], 9.2],
  [['Ha !', 10.0], 10.3], [['Allez,', 11.48], 11.82], [['scanne', 11.86], ['leur', 12.14], ['facture', 12.36], 12.8], [['avec', 12.82], ['MyFakt.', 13.03], 13.7], [['En', 14.0], ['20', 14.12], ['secondes,', 14.32], 14.66], [['tu', 14.68], ['sais', 14.77], ['si', 14.9], ['tu', 14.98], ['peux', 15.06], 15.2], [['payer', 15.2], ['moins.', 15.36], 16.3],
];

const e3 = V(0, 0, 0); let vu = -1;
function update(t) {
  const s = cam.pose(t), jour = t < T.clic ? 0 : Math.min(1, seg(t, T.clic, .05) * (1 - .5 * (t > T.clic + .09 && t < T.clic + .13 ? 1 : 0))), nuit = 1 - jour;
  // lumière : la lune passe par la fenêtre, puis la lampe s'allume
  if (nuit > .5) { L.pos.set(-7.5, 10.5, 17); L.centre.set(.2, -.4, 4.4); L.doux = .26; L.cle.color.set('#8fb6ff'); L.cle.intensity = 940; L.cle.angle = .5; croix.visible = true; croix.position.copy(L.pos).lerp(L.centre, .4); croix.lookAt(L.pos); }
  else { L.pos.copy(P0).addScaledVector(dirF, .35); L.centre.copy(CIBLE); L.doux = .16; L.cle.color.set('#ffcb8a'); L.cle.intensity = 270; L.cle.angle = 1.05; croix.visible = false; }
  L.ciel.color.set(nuit > .5 ? '#7fa4ee' : '#ffe2bd'); L.ciel.intensity = lerp(.75, .28, nuit); L.contre.color.set('#6f9bff'); L.contre.intensity = lerp(1.0, 1.7, nuit); L.amb.color.set(nuit > .5 ? '#3f62a8' : '#ffe6c8'); L.amb.groundColor.set(nuit > .5 ? '#141a2c' : '#4a2c18'); L.amb.intensity = lerp(.55, .5, nuit); scene.environmentIntensity = lerp(.42, .16, nuit); piece.sphere.material.color.setRGB(...(nuit > .5 ? [.036, .07, .165] : [.0052, .0098, .025])); monde.mF.uniforms.gr.value.set(...(nuit > .5 ? [.84, .97, 1.22] : [1.05, 1, .95]));
  if (ampoule) ampoule.material.color.setRGB(...(jour ? [9 * jour, 6.4 * jour, 3.6 * jour] : [.02, .02, .03])); rai.material.uniforms.f.value = jour * (1 - .55 * seg(t, 11.6, .8)); halo.material.opacity = jour * .9; reveil.rotation.z = amorti(t, T.clic + .05, 9, 4) * .06; reveil.position.y = Math.abs(amorti(t, T.clic + .05, 7, 5)) * .25; lampe.rotation.x = amorti(t, T.clic, 5, 7) * .02;

  // le tiroir grince : il avance par à-coups
  const u = seg(t, T.ouvre, 1.55), cran = u + .028 * Math.sin(u * 34) * (1 - u), pull = PULL * lerp(.12, 1, out3(clamp(cran))) + amorti(t, T.ouvre + 1.55, 4, 7) * .12; tiroir.position.z = z0 + pull / kM; D.position.set(0, 0, FACE + pull); const monte = back(seg(t, 1.0, .75), 1.3), sous0 = lerp(-3.7, 0, monte); gaz.visible = mob.visible = ass.visible = t > .72;

  // les dormeurs
  const ph = k => (Math.sin((t / RONFLE + k) * Math.PI * 2) + 1) / 2, saute = q => (t > T.clic + q ? Math.max(0, 1 - ((t - T.clic - q - .2) / .2) ** 2) * (t < T.clic + q + .4) : 0), reveille = t > T.clic + .06, gene = t > 11.5, G = gaz.userData, Mb = mob.userData, A = ass.userData;
  const dort = (c, q, k, dy, inc) => { c.rotation.set(-.1 + inc * .05 * ph(k), 0, Math.sin(t * .9 + k * 6) * .018); c.scale.set(1 - .008 * ph(k), 1 + .018 * ph(k) - .1 * amorti(t, T.clic + q + .4, 4, 8), 1); };
  dort(gaz, 0, 0, 0, 1); dort(mob, .05, .35, 0, 1); dort(ass, .1, .6, 0, 1);
  const bx = inOut(seg(t, 11.42, .5)), haut = reveille ? .28 * back(seg(t, T.clic + .1, .3), 2) : 0; gaz.position.set(lerp(.9, -.42, bx), -2.0 + sous0 + haut + saute(0) * .75 + bx * 1.25, lerp(-2.2, -1.75, bx)); mob.position.set(lerp(-.9, -1.62, bx), -2.0 + sous0 + haut * .8 + saute(.05) * .6 + 1.05 * bx, lerp(-2.25, -3.0, bx)); ass.position.set(lerp(-.02, 1.0, bx), -1.15 + sous0 * 1.25 + haut * .5 + saute(.1) * .5 + .75 * bx, -3.55); if (gene) { for (const [c, k] of [[mob, 1], [ass, 2]]) c.position.x += Math.sin(t * 38 + k) * .006; }
  [gaz, mob, ass].forEach((c, i) => { const b = c.userData.bonnet, v = t - T.clic - .08 - i * .05, y = v > 0 ? Math.max(0, 5.2 * v - 11.5 * v * v) : 0; b.position.y = c.userData.h - .06 + y; b.rotation.z = -(i === 1 ? -1 : 1) * .1 + (y > 0 ? Math.sin(v * 9) * .5 : 0) + amorti(t, T.clic + .55 + i * .05, 3, 6) * .12; });
  const cli = (a, d) => Math.max(0, 1 - Math.abs(((t + a) % d) - d + .12) / .09);
  if (!reveille) {
    // le contrat de gaz ouvre un œil, vérifie qu'on ne regarde pas, et se sert
    const oeil = inOut(seg(t, 6.42, .3)), re = t > 7.3 ? -.35 : lerp(.55, -.55, inOut(seg(t, 6.8, .25)));
    G.yeux([0, .62 * oeil * (1 - cli(.2, 1.7))], oeil * re, .1, .02 + .07 * oeil, .1 * oeil); oeil > .3 ? G.parle('malin', 1) : G.parle('dort', ph(0)); Mb.yeux(0, 0, 0, .01 * ph(.35), -.12); Mb.parle('dort', ph(.35)); A.yeux(0, 0, 0, .02 * ph(.6), -.2); A.parle('dort', ph(.6) * .8); if (A.moustache) A.moustache.scale.y = 1 + .12 * ph(.6);
    // sa main sort de la couette, paume ouverte
    const m = back(seg(t, 6.62, .35), 1.4), gr = VOL.reduce((a, q) => a + Math.max(0, 1 - Math.abs(t - q.t - q.d) / .07), 0); G.main(0, -.2, 1.0, .35, 0, 0, .1, false); G.main(1, lerp(.55, .78, m), lerp(.7, 1.72, m) - gr * .1, lerp(.1, .95, m), -.15, .9, .3, m > .02); Mb.main(0, 0, 0, 0, 0, 0, 0, false); Mb.main(1, 0, 0, 0, 0, 0, 0, false); A.main(0, 0, 0, 0, 0, 0, 0, false); A.main(1, 0, 0, 0, 0, 0, 0, false);
  } else {
    const ch = back(seg(t, T.clic + .06, .16), 2.2), c = t < 11.3 ? 1 : 1 - cli(.5, 2.1), rg = gene ? Math.sin(t * 2.6) * .4 : 0; const ou = lerp(1.15, .92, seg(t, 11.3, .3)) * ch;
    G.yeux(ou * c, gene ? .35 + .1 * Math.sin(t * 5) : 0, gene ? -.12 : .05, .16, gene ? .3 : .1); Mb.yeux(ou, gene ? .5 : .15, .05, .18, gene ? .35 : .12); A.yeux(ou * (1 - cli(1.1, 1.9)), gene ? -.55 + rg * .3 : -.1, 0, .16, gene ? .3 : .1); gene ? (G.parle('gene'), Mb.parle('gene'), A.parle('gene')) : (G.parle('choc', .7 + .3 * ch), Mb.parle('choc', .5 + .3 * ch), A.parle('choc', .3));
    // mains en l'air, puis il tend sa facture
    const l = back(seg(t, T.clic + .1, .28), 2), tr = Math.sin(t * 31) * .018 * (t < 11.4); G.main(0, lerp(-.7, -1.02, l), lerp(1.2, lerp(2.95, 1.35, bx), l) + tr, lerp(.3, lerp(.45, 2.2, bx), l), .25 * (1 - bx), bx * .5, .35 + bx * .35); G.main(1, lerp(.7, 1.02, l), lerp(1.2, lerp(2.95, 1.35, bx), l) - tr, lerp(.3, lerp(.45, 2.2, bx), l), -.25 * (1 - bx), bx * .5, .35 + bx * .35);
    Mb.main(0, -.98, lerp(1.2, 2.9, l) - .9 * bx, .4, .25, 0, .35); Mb.main(1, .72, lerp(1.2, 3.5, l) - 1.6 * bx, .55, -.2, 0, .1); A.main(0, -1.1, lerp(1.4, 3.3, l) - .7 * bx, .5, .2, 0, .3); A.main(1, 1.12, lerp(1.4, 3.4, l) - .7 * bx, .4, -.2, 0, .3);
  }
  // couette : elle respire, puis tombe
  const tb = inOut(seg(t, T.clic + .12, .34)), P = [[-.32, -1.85], [-.22, -1.35], [-.36, -.65], [-.58, -.06], [-1.0, .2], [-1.75, .22]], Q = [[-1.75, -.5], [-1.2, -.42], [-.72, -.34], [-.55, -.06], [-1.35, .26], [-2.75, .26]]; const de = inOut(seg(t, .82, .55)), RG = [[-1.6, -1.95], [-1.5, -1.7], [-1.5, -1.45], [-1.5, -1.2], [-1.55, -1.0], [-1.65, -.85]]; couette.userData.pose(P.map((p, i) => [lerp(lerp(RG[i][0], p[0], de) + sous0 * Math.max(0, 1 - i * .4) * .8 * de, Q[i][0], tb) + Math.sin(de * Math.PI) * 1.7 * (i / 5) + Math.sin(tb * Math.PI) * .5 * Math.max(0, 1 - i * .25), lerp(lerp(RG[i][1], p[1], de), Q[i][1], tb)]), .3 * (1 - tb) * de, [.3 * ph(.35), .3 * ph(0) + .5 * seg(t, 7.3, 1.8)]); couette.visible = t > .9; tas.visible = t > 9.6;
  for (const q of [web, web2]) q.material.opacity = .75 * (q === web ? 1 - .92 * Math.min(seg(t, 7.0, .2), 1 - seg(t, 8.05, .3)) : 1) * (1 - seg(t, T.clic + .1, .2)); web.visible = t < T.clic + .3; web2.visible = t > 1.7 && t < T.clic + .3;

  // le portefeuille perd ses pièces, une par une
  const V0 = V(PX, pile + 1.0, PZ + .1); let coup = 0; VOL.forEach((q, i) => { const v = (t - q.t) / q.d, w = clamp(v), sx = V0.x + (rnd(i) - .5) * .7, ez = FACE + PULL - 1.25, k = v < 0 || v > 1.04 ? .0001 : 1; coup += Math.max(0, 1 - Math.abs(t - q.t) / .08); vole.userData.pose(i, lerp(sx, q.x, w ** 1.9), lerp(V0.y, -.2, w ** 1.3) + 4 * 1.75 * w * (1 - w), lerp(V0.z, FACE + PULL - 1.0, w ** 1.6), t * 9 + i, i, t * 7 + i * 2, k); }); vole.instanceMatrix.needsUpdate = true; vole.visible = t > 6.6 && t < 9.7; const mai = seg(t, 6.8, 2.6); lPf.intensity = 15 * nuit * Math.min(seg(t, 6.95, .3), 1 - seg(t, 8.5, .8) * .5); pf.position.y = pile + coup * .06; pf.rotation.z = Math.sin(t * 40) * .012 * coup; pf.scale.set(1, 1 - .05 * coup, lerp(1, .8, mai)); pf.userData.bil.forEach((b, i) => { b.position.y = pf.userData.h * .62 + i * .06 - mai * .25; });
  // pièces qui sautent de peur, pièces dans les mains
  for (let i = 0; i < JET; i++) { const v = t - T.clic - .12 - rnd(i) * .1, a = rnd(i + 3) * 6.28, sp = 1.2 + rnd(i + 9) * 2.4, y = -1.0 + (5 + rnd(i + 5) * 4.5) * v - 9.5 * v * v; jet.userData.pose(i, Math.cos(a) * sp * v + (rnd(i + 2) - .5) * 1.8, y, FACE + PULL - 1.2 + Math.sin(a) * sp * v * .7, t * 11 + i, i, t * 8 + i, v > 0 && y > -2 ? 1 : .0001); } jet.instanceMatrix.needsUpdate = true; jet.visible = t > T.clic && t < 11.4;
  const tient = t > T.clic + .1 && t < 11.5; mP.visible = tient; if (tient) { [[mob, -.98, 2.9], [mob, .72, 3.5], [ass, -1.1, 3.3], [ass, 1.12, 3.4]].forEach(([c, x, y], i) => { c.updateMatrixWorld(true); e3.set(x, y * out3(seg(t, T.clic + .1, .28)) + .34, i === 1 ? .6 : .45).applyMatrix4(c.matrixWorld); mP.userData.pose(i, e3.x, e3.y, e3.z, Math.PI / 2, 0, Math.sin(t * 9 + i) * .2); }); mP.instanceMatrix.needsUpdate = true; }

  // Z Z Z
  zz.forEach((m, i) => { const per = RONFLE * 1.5, v = ((t - 1.7 + i * per / 9 * 1) % per + per) % per / per, src = [[.9, 1.9, -1.9], [-.9, 1.9, -1.9], [.1, 3.4, -3.2]][i % 3]; m.visible = t > 1.9 && t < T.clic && !(i % 3 === 0 && t > 6.35); m.position.set(src[0] + Math.sin(v * 6 + i) * .22 + v * .35 * (i % 3 === 1 ? -1 : 1), src[1] + .35 + v * 2.1, FACE + PULL + src[2] + .4); const k = Math.min(1, v * 5) * (1 - seg(v, .78, .22)) * lerp(.5, 1.05, v); m.scale.setScalar(Math.max(.001, k)); m.rotation.set(0, Math.sin(t * 1.5 + i) * .3, Math.sin(t * 2 + i) * .22 - .1); });
  S.animeMot(mChut, t, -1.2, 1.12, 5, .02); mChut.position.set(0, 3.15, 6.6); mChut.rotation.y = Math.sin(t * 2) * .05; S.animeMot(mGr, t, T.grilles - .22, 11.32, 6, .028); mGr.position.set(0, 4.5, 6.6); S.animeMot(m20, t, 13.92, 16.0, 5, .02); m20.position.set(0, 2.98, 10.8);
  poudre.userData.vole(t); poudre.material.opacity = nuit > .5 ? .38 : .75; poudre.material.color.set(nuit > .5 ? '#a9c6ff' : '#ffd9a0'); const nb = seg(t, 1.0, .3) * (1 - seg(t, 2.6, 1.6)); nuage.userData.vole(t * 2.4); nuage.material.opacity = .34 * nb; nuage.visible = nb > 0; nuage.material.color.set('#b9cdf5');

  // la facture, l'iPhone, le laser
  const fa = back(seg(t, 11.5, .5), 1.2), range = inOut(seg(t, 13.5, .5)); facture.visible = t > 11.48; facture.position.set(lerp(-.4, -.86, fa), lerp(-2.6, -.12, fa) + Math.sin(t * 2.2) * .03 - range * .3, FACE + PULL + .62); facture.rotation.set(-.05, .1, .03 + Math.sin(t * 24) * .006);
  tel.visible = t > 11.7; if (t > 11.7 && t !== vu) dessineApp(vu = t); const ar = back(seg(t, 11.75, .5), 1.1), r = inOutQ(seg(t, 13.45, .62)); tel.position.set(lerp(lerp(5, 1.1, ar), 0, r), lerp(-.25, .75, r) + Math.sin(t * 2) * .03, lerp(9.7, 11, r)); tel.rotation.set(lerp(-.06, 0, r), lerp(lerp(-1.6, -.26, ar), 0, r), lerp((1 - ar) * -.5 - .05, 0, r) + amorti(t, T.ok + .05, 2, 5) * .05);
  const pr = inOut(seg(t, T.laser, 1.0)), fo = Math.min(seg(t, T.laser - .1, .14), 1 - seg(t, T.laser + .98, .18)), yL = facture.position.y + lerp(HF / 2, -HF / 2, pr); laser.visible = voile.visible = fo > .01; laser.position.set(facture.position.x, yL, facture.position.z + .2); laser.rotation.y = .1; laser.material.opacity = fo; voile.scale.y = .9; voile.position.set(facture.position.x, yL + .45, facture.position.z + .16); voile.rotation.y = .1; voile.material.uniforms.f.value = fo; lv.intensity = 3.2 * fo; lv.position.set(facture.position.x, yL, facture.position.z + .8);
}

// ---- 2D : sous-titres, carte de fin ----
const conf = Array.from({ length: 46 }, (_, i) => [rnd(i) * W, rnd(i + 200) * H, 16 + rnd(i + 400) * 20, 210 + rnd(i + 600) * 260]);
function fin(g, t) {
  const a = seg(t, T.logo - .02, .16); if (a <= 0) return; g.save(); g.globalAlpha = a; const d = g.createRadialGradient(W / 2, 800, 60, W / 2, 900, 1250); d.addColorStop(0, '#0f6a43'); d.addColorStop(.45, '#063b25'); d.addColorStop(1, '#010b07'); g.fillStyle = d; g.fillRect(0, 0, W, H);
  for (const [i, [x, y, r, v]] of conf.entries()) { g.save(); g.globalAlpha = a * .5; g.translate(x, (y + (t - T.logo) * v) % (H + 80) - 40); g.rotate(i); g.scale(1, Math.max(.12, Math.abs(Math.cos(t * 4 + i)))); g.fillStyle = '#e9b83c'; g.beginPath(); g.arc(0, 0, r, 0, 7); g.fill(); g.lineWidth = r * .14; g.strokeStyle = '#ffe9a3'; g.beginPath(); g.arc(0, 0, r * .78, 0, 7); g.stroke(); g.fillStyle = '#9a6212'; g.font = `800 ${r * 1.25}px Barlow`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('€', 0, r * .08); g.restore(); }
  const z = back(seg(t, T.logo + .04, .42), 2.1), C = 300; g.globalAlpha = Math.min(1, z * 1.2) * a; g.save(); g.translate(W / 2, 640); g.scale(z, z); g.rotate((1 - z) * -.25); g.shadowColor = 'rgba(25,255,140,.55)'; g.shadowBlur = 90; g.fillStyle = '#04130c'; rr(g, -C / 2, -C / 2, C, C, 68); g.fill(); g.shadowBlur = 0; g.save(); rr(g, -C / 2, -C / 2, C, C, 68); g.clip(); g.drawImage(S.getIcone(), -C / 2, -C / 2, C, C); g.restore(); g.lineWidth = 7; g.strokeStyle = JAUNE; rr(g, -C / 2, -C / 2, C, C, 68); g.stroke(); g.restore();
  g.font = '700 156px Inter'; g.textBaseline = 'alphabetic'; g.textAlign = 'left'; const nom = 'MyFakt', LL = [...nom].map(c => g.measureText(c).width - 3), tot = LL.reduce((x, y) => x + y, 0); let x = (W - tot) / 2;
  [...nom].forEach((c, i) => { const u = seg(t, T.logo + .16 + i * .035, .34); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = i < 2 ? '#fff' : S.VERT_APP; g.fillText(c, x, 990 + (1 - back(u, 1.8)) * 90); x += LL[i]; });
  g.textAlign = 'center'; const jn = 'ET DANS TON TIROIR ?'; g.font = '800 118px Barlow'; const l2 = [...jn].map(c => g.measureText(c).width + 1), tt = l2.reduce((p, q) => p + q, 0); let xx = (W - tt) / 2;
  [...jn].forEach((c, i) => { const u = seg(t, T.titre + i * .024, .3); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = JAUNE; g.shadowColor = 'rgba(255,190,30,.45)'; g.shadowBlur = 26; g.fillText(c, xx + l2[i] / 2, 1180 - (1 - back(u, 2.4)) * 70); g.shadowBlur = 0; xx += l2[i]; });
  const b = out3(seg(t, T.titre + .55, .4)); g.globalAlpha = a * b; g.font = '700 44px Inter'; g.fillStyle = '#eafff4'; g.fillText("Gratuit sur l'App Store", W / 2, 1300 + (1 - b) * 24); g.font = '500 36px Inter'; g.fillStyle = 'rgba(234,255,244,.72)'; g.fillText('3 scans offerts chaque mois', W / 2, 1362 + (1 - b) * 24); g.restore();
}
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { S.sousTitres(g, t, sous); if (t > T.ok + .1 && t < T.logo) { g.save(); g.globalAlpha = seg(t, T.ok + .1, .15) * (1 - seg(t, 16.3, .15)); g.font = '500 34px Inter'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(4,16,11,.96)'; rr(g, W / 2 - 190, 1452, 380, 62, 31); g.fill(); g.fillStyle = '#fff'; g.fillText('Exemple de résultat', W / 2, 1484); g.restore(); } fin(g, t); } } });
window.pret = true;
