// « La promo de la box » : la box fait la fête, douze mois passent, le ballon éclate et le prix grimpe. Puis on scanne la facture.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as X from '../src/objets_box.js';
import { lumieres } from '../src/decor_salon.js';
const { THREE, W, H, seg, out3, back, inOut, inOutQ, lerp, chute, amorti, rnd, clamp, toile, rr, JAUNE, VERT } = S, V = (x, y, z) => new THREE.Vector3(x, y, z);

// repères (secondes), calés sur la voix : voir box.son.json
const T = { pouf: 9.32, retourne: 9.95, prix: 10.85, scan: 12.86, laser: 13.45, vingt: 15.1, ok: 16.02, logo: 17.2, titre: 17.95, fin: 20.4 };
const DEPARTS = [5.72, 6.08, 6.52, 6.74, 6.94, 7.24, 7.36, 7.47, 7.57, 7.66, 7.75, 8.72, 99];

await S.prepare();
const scene = new THREE.Scene(); scene.fog = new THREE.Fog('#cfc9bd', 40, 120);
const L = lumieres(scene);
let cam; const monde = S.rendu(scene, { get cam() { return cam.cam; }, pose: t => cam.pose(t) }, { expo: 1.0, grade: [1.0, 1, 1.03], vignette: .75, photo: true, ech: globalThis.ECH ?? .78, sous: (i, N) => L.sous(i, N) });
const [jour, meuble, plante, petite, vase, livres, cadre, sc0, sc1, sc2, res, imFacture] = await Promise.all([
  O.decorPhoto(monde.R, 'photo_studio_loft_hall', .435, { fond: .8, plafond: 12 }), O.entier('modern_wooden_cabinet', 9.5), O.entier('potted_plant_02', 7.6), O.entier('potted_plant_04', 3.5), O.modele('ceramic_vase_01', 3.4), O.modele('book_encyclopedia_set_01', 3.1), O.modele('standing_picture_frame_02', 3.2),
  ...['ecrans/b_scan0', 'ecrans/b_scan1', 'ecrans/b_scan2', 'ecrans/b_res', 'images/facture_box'].map(n => O.image(`/${n}.jpg`))]);
jour.sphere.position.y = 4.3; scene.add(jour.sphere); scene.environment = jour.env; scene.environmentRotation.y = jour.angle;

// ---- le meuble et sa déco ----
meuble.position.y = -9.5; scene.add(meuble);
const pos = (o, x, y, z, ry = 0) => { o.position.set(x, y, z); o.rotation.y = ry; scene.add(o); return o; };
pos(plante, -5.5, 0, -3.5, .6); pos(petite, 6.6, 0, -2.2, 1); pos(vase.ceramic_vase_01, 8.3, 0, -3.4); pos(cadre.standing_picture_frame_02, -7.9, 0, -2.6, -1.1);
Object.values(livres).slice(0, 8).forEach((b, i) => pos(b, 4.05 + i * .56, 0, -4.1 + rnd(i) * .1));

// ---- la box en fête ----
const box = X.boxInternet(); pos(box, 0, 0, -2.2); const B = box.userData, fan = X.fanions(9); scene.add(fan);
const bal = [{ b: X.ballon(1.62, '#e5242f', 'PROMO'), c: V(.15, 6.35, -3.2), t: T.pouf, f: 1.1 }, { b: X.ballon(.82, '#ffc21f'), c: V(-1.95, 5.0, -3.7), t: T.pouf + .13, f: 1.5 }, { b: X.ballon(.76, '#2aa9e0'), c: V(2.15, 5.25, -3.8), t: T.pouf + .24, f: 1.35 }];
const attache = V(-1.78, 1.68, -.55); bal.forEach((o, i) => { scene.add(o.b); o.fil = X.fil(18); scene.add(o.fil); o.e = X.eclats(o.b.userData.R, ['#e5242f', '#ffc21f', '#2aa9e0'][i], i ? 12 : 34, i * 31 + 4); scene.add(o.e); });
const tag = X.etiquettePrix(); scene.add(tag); const cal = X.calendrier(); pos(cal, 3.25, 0, -1.55, -.2);
const etoileBD = (() => { const s = new THREE.Shape(); for (let i = 0; i < 36; i++) { const a = i / 36 * Math.PI * 2, r = i % 2 ? 1.35 + rnd(i) * .35 : 2.5 + rnd(i) * .8; i ? s.lineTo(Math.cos(a) * r, Math.sin(a) * r) : s.moveTo(r, 0); } const G = new THREE.Group(); for (const [k, c, z] of [[1, '#ffffff', 0], [.78, '#ff5a2c', .03]]) { const m = new THREE.Mesh(new THREE.ShapeGeometry(s), new THREE.MeshBasicMaterial({ color: new THREE.Color(c).multiplyScalar(k === 1 ? 1.5 : 1.15) })); m.scale.setScalar(k); m.position.z = z; G.add(m); } scene.add(G); return G; })();
const o = { verni: true, lueur: .34, prof: .3, tranche: '#b4530a' }, mPouf = S.mot('POUF !', 1.5, { large: 3.15, ...o }); mPouf.position.set(0, 5.55, -2.4); scene.add(mPouf);
const m20 = S.mot('20 SECONDES', 1.1, { large: 2.9, ...o }); m20.position.set(0, 5.05, 1.5); scene.add(m20);

// ---- confettis ----
const gC = new THREE.PlaneGeometry(.13, .085), mC = new THREE.MeshPhysicalMaterial({ roughness: .5, side: THREE.DoubleSide, clearcoat: .4 }), COUL = ['#ef3b4a', '#ffd23a', '#2fb7e8', '#33c978', '#ff8a2a', '#ffffff'].map(c => new THREE.Color(c)), M = new THREE.Matrix4(), Q = new THREE.Quaternion(), E = new THREE.Euler(), P3 = V(0, 0, 0), S3 = V(1, 1, 1);
function nuee(n, g = gC, m = mC, coul = COUL) { const I = new THREE.InstancedMesh(g, m, n); for (let i = 0; i < n; i++) I.setColorAt(i, coul[i % coul.length]); I.frustumCulled = false; I.castShadow = I.receiveShadow = true; scene.add(I); return I; }
const pose = (I, i, x, y, z, a, b, c, k = 1) => { E.set(a, b, c); Q.setFromEuler(E); I.setMatrixAt(i, M.compose(P3.set(x, y, z), Q, S3.setScalar(k))); };
const auSol = nuee(230); for (let i = 0; i < 230; i++) { const x = (rnd(i) - .5) * 15, z = -4.3 + rnd(i + 300) * 8.8; pose(auSol, i, x, .025 + rnd(i + 5) * .02, z, -Math.PI / 2 + (rnd(i + 1) - .5) * .5, (rnd(i + 2) - .5) * .5, rnd(i + 3) * 6); }
const pluie = nuee(150), explose = nuee(90);
// ce qui tombe selon la saison : neige, pétales, feuilles, neige
const gP = new THREE.CircleGeometry(.09, 10); const saisons = [{ a: 3.7, b: 5.95, c: ['#ffffff', '#eef6ff'], v: 1.5 }, { a: 5.95, b: 6.95, c: ['#ffb3cf', '#ffd9e6'], v: 1.9 }, { a: 7.2, b: 7.85, c: ['#d9822b', '#b9501c', '#e8b23a'], v: 2.6 }, { a: 7.6, b: 9.3, c: ['#ffffff', '#eef6ff'], v: 1.5 }].map(s => ({ ...s, I: nuee(110, gP, mC, s.c.map(c => new THREE.Color(c))) }));

// ---- le prix qui grimpe ----
const tour = X.pieces(27), pancarte = S.mot('TON PRIX', .8, { large: 2.7, ...o }); tour.position.set(.3, 0, -3.95); tour.add(pancarte); scene.add(tour);

// ---- facture, iPhone ----
const papier = toile(1000, 1390, g => g.drawImage(imFacture, 0, 0, 1000, 1390)), gp = new THREE.PlaneGeometry(3.3, 4.59, 24, 60), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const x = pp.getX(i), y = pp.getY(i); pp.setZ(i, .05 + .3 * Math.max(0, (y - 1.2) / 1.25) ** 2 + .14 * Math.max(0, (-y - 1.4) / 1.05) ** 2 - .03 * Math.exp(-(((y - .05) / .05) ** 2)) + .012 * Math.sin(x * 1.7 + y)); } gp.computeVertexNormals();
const facture = S.ombre(new THREE.Mesh(gp, new THREE.MeshPhysicalMaterial({ map: papier, roughness: .82, side: THREE.DoubleSide }))); facture.rotation.set(-Math.PI / 2, 0, .04); scene.add(facture); const ZF = 1.85;
const ecranApp = toile(786, 1704, () => {}), tel = O.iphone(ecranApp, 1.92, { teinte: '#b8aea2', dos: '#968c80' }); tel.userData.ecran.material.specularIntensity = .22; scene.add(tel);
const laser = new THREE.Mesh(new THREE.PlaneGeometry(3.8, .07), new THREE.MeshBasicMaterial({ color: new THREE.Color(VERT).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })); laser.rotation.x = -Math.PI / 2;
const nappe = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { f: { value: 1 } }, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 v;uniform float f;void main(){float a=(1.-v.y*.8)*smoothstep(0.,.1,v.x)*smoothstep(1.,.9,v.x);gl_FragColor=vec4(vec3(.05,1.,.45)*a*.22*f,1.);}' })), lv = new THREE.PointLight(VERT, 0, 8, 1.7); scene.add(laser, nappe, lv);

function dessineApp(t) {
  const { g } = ecranApp.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; const plein = im => g.drawImage(im, 0, 0, 786, 1704), clic = 14.62;
  if (t < clic + .15) {
    const p = inOut(seg(t, T.laser, 1.1)); g.fillStyle = '#c89a68'; g.fillRect(0, 0, 786, 1704); g.save(); g.translate(393, 1010 - p * 170); g.rotate(-.05 + p * .03); g.shadowColor = 'rgba(0,0,0,.35)'; g.shadowBlur = 40; g.drawImage(papier.userData.c, -310, -431, 620, 862); g.restore();
    let d = g.createLinearGradient(0, 0, 0, 300); d.addColorStop(0, 'rgba(0,0,0,.9)'); d.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = d; g.fillRect(0, 0, 786, 300); d = g.createLinearGradient(0, 1340, 0, 1704); d.addColorStop(0, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(0,0,0,.8)'); g.fillStyle = d; g.fillRect(0, 1340, 786, 364);
    g.strokeStyle = VERT; g.lineWidth = 11; g.lineCap = 'round'; g.lineJoin = 'round'; for (const [x, y, a, b] of [[60, 370, 1, 1], [726, 370, -1, 1], [60, 1300, 1, -1], [726, 1300, -1, -1]]) { g.beginPath(); g.moveTo(x, y + b * 78); g.lineTo(x, y + b * 22); g.quadraticCurveTo(x, y, x + a * 22, y); g.lineTo(x + a * 78, y); g.stroke(); }
    g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.font = '700 40px Inter'; g.fillText('Cadre ta facture', 393, 190); g.lineWidth = 8; g.strokeStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 66, 0, 7); g.stroke(); g.fillStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 52, 0, 7); g.fill(); if (t > clic) { g.fillStyle = `rgba(255,255,255,${.7 + .3 * seg(t, clic, .15)})`; g.fillRect(0, 0, 786, 1704); }
  } else { plein(t >= T.ok ? res : t >= 15.6 ? sc2 : t >= 15.15 ? sc1 : sc0); const fl = 1 - seg(t, clic + .15, .2); if (fl > 0) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, 786, 1704); } }
  O.barreIOS(g, '10:24'); O.indicateur(g); ecranApp.needsUpdate = true;
}

// ---- caméra ----
cam = S.camera([
  { p: [.5, 5.4, 14.6], l: [0, 3.95, -2.6], fov: 43, ap: .07 }, { t: 2.2, d: 2.2, p: [0, 4.7, 12.6], l: [0, 3.95, -2.6], fov: 43, ap: .07, e: out3 },
  { t: 2.62, d: .5, p: [-1.0, 2.3, 7.4], l: [-1.2, .95, -.4], fov: 38, ap: .07 }, { t: 3.5, d: .55, p: [-.3, 4.3, 6.4], l: [.05, 6.15, -3.2], fov: 42, ap: .07 },
  { t: 4.35, d: .6, p: [2.5, 3.0, 8.4], l: [2.62, 1.6, -1.9], fov: 42, ap: .08, e: inOut }, { t: 8.7, d: 4.2, p: [2.45, 2.8, 7.5], l: [2.7, 1.45, -1.9], fov: 42, ap: .08, e: u => u },
  { t: 9.12, d: .42, p: [.1, 4.6, 6.2], l: [.12, 6.1, -3.2], fov: 41, ap: .07 }, { t: 9.3, d: .2, p: [.1, 4.7, 5.5], l: [.12, 6.2, -3.2], fov: 40, ap: .07 }, { t: 9.5, d: .18, p: [0, 4.6, 8.4], l: [0, 5.6, -3], fov: 43, ap: .06, e: out3 },
  { t: 10.12, d: .5, p: [-1.0, 2.6, 8.6], l: [-.95, 1.2, -1.2], fov: 39, ap: .075 }, { t: 10.95, d: .45, p: [.3, 2.6, 9.4], l: [0, 2.6, -3], fov: 42, ap: .07 }, { t: 12.6, d: 1.6, p: [.4, 2.6, 10.8], l: [0, 4.1, -3.6], fov: 46, ap: .07, e: inOut },
  { t: 13.3, d: .62, p: [.9, 6.5, 10.6], l: [0, 1.5, 1.3], fov: 42, ap: .065 }, { t: 15.2, d: .8, p: [0, 3.75, 10.9], l: [0, 3.25, 1.85], fov: 40, ap: .06, e: inOut }, { t: 16.7, d: 1.3, p: [0, 3.4, 9.7], l: [0, 3.1, 1.85], fov: 40, ap: .06, e: inOut }, { t: 17.36, d: .7, p: [0, 3.05, 3.0], l: [0, 3.05, 1.85], fov: 40, ap: .008, e: u => u * u * u },
], [[T.pouf, .3], [T.pouf + .13, .08], [10.3, .06]]);

const sous = [
  [['Ta', .2], ['box', .31], ['internet,', .48], 1.0], [['au', 1.1], ['début,', 1.18], 1.5], [["c'est", 1.53], ['la', 1.86], ['fête !', 1.95], 2.34], [['Petit', 2.38], ['prix,', 2.66], 3.0], [['gros', 3.03], ['ballon.', 3.28], 3.75],
  [['Et', 3.9], ['puis', 4.02], ['les', 4.27], ['mois', 4.46], ['passent.', 4.75], 5.18], [['Janvier,', 5.27], 6.0], [['mars,', 6.19], 6.8], [['juin,', 6.97], 7.5], [['décembre…', 7.72], 8.5], [['Et', 8.86], ['là,', 9.0], 9.28],
  [['Finie,', 9.83], ['la', 10.12], ['promo.', 10.26], 10.76], [['Ton', 10.86], ['prix', 11.0], ['grimpe,', 11.22], 11.72], [['sans', 11.76], ['faire', 11.92], ['de', 12.2], ['bruit.', 12.32], 12.72], [['Alors', 12.86], ['scanne', 13.16], ['ta', 13.6], ['facture', 13.76], 14.1], [['avec', 14.13], ['MyFakt.', 14.39], 14.98],
  [['En', 15.1], ['20', 15.18], ['secondes,', 15.42], 15.82], [['tu', 15.85], ['sais', 16.0], ['si', 16.08], ['tu', 16.16], 16.22], [['peux', 16.25], ['payer', 16.41], ['moins.', 16.64], 17.2],
];

const p0 = V(0, 0, 0), p1 = V(0, 0, 0); let vu = -1;
function update(t) {
  // lumière : le soleil balaie la pièce pendant que les mois passent, pénombre quand le prix grimpe en douce
  const s = cam.pose(t), an = seg(t, 5.2, 3.3), balaie = t > 5.2 && t < 8.5 ? Math.sin(an * Math.PI * 2 * 4) : 0, nuit = inOut(seg(t, 10.75, .4)) * (t < 12.82 ? 1 : 0), jourB = t > 5.2 && t < 8.5 ? .78 + .3 * Math.cos(an * Math.PI * 2 * 4) : 1;
  L.centre.set(s.l[0] * .6, 0, lerp(-2, 1.6, +(t >= 12.82))); L.pos.set(L.centre.x - 7 + balaie * 8, 13.5, L.centre.z + 9); L.cle.color.set(nuit > .5 ? '#ffdcae' : '#fff0dc'); L.cle.intensity = 460 * jourB * (1 - .42 * nuit); L.ciel.color.set('#e9f1ff'); L.ciel.intensity = .7 * (1 - .55 * nuit) * jourB; L.contre.color.set('#dff0ff'); L.contre.intensity = .9 * (1 - .4 * nuit); L.amb.intensity = .5 * (1 - .5 * nuit); scene.environmentIntensity = .72 * (1 - .5 * nuit); jour.sphere.material.color.setScalar(.74 * (1 - .62 * nuit) * (.6 + .4 * jourB));

  // la box : elle danse, suit les mois des yeux, sursaute, s'inquiète, puis retrouve le sourire
  const fete = 1 - seg(t, T.pouf, .1), rejoue = seg(t, T.ok, .3), dz = Math.sin(t * Math.PI * 4.2), saut = fete * (t < 3.9 ? 1 : .35) * Math.abs(dz) * .16 + rejoue * Math.abs(Math.sin((t - T.ok) * 9)) * .2 + (t > T.pouf ? .5 * Math.max(0, 1 - ((t - T.pouf - .16) / .16) ** 2) * (t < T.pouf + .32) : 0);
  box.position.y = saut; box.rotation.z = fete * (t < 3.9 ? 1 : .3) * Math.sin(t * Math.PI * 2.1) * .05 + amorti(t, T.pouf + .3, 4, 7) * .05; box.scale.y = 1 + (fete * (t < 3.9 ? 1 : .3)) * .035 * dz - amorti(t, T.pouf + .32, 4, 8) * .1;
  const bas = back(seg(t, T.pouf + .3, .45), 1.4) * (1 - rejoue), haut = .42 + (fete * (t < 3.9 ? 1 : .35) + rejoue) * .24 * Math.sin(t * 13); B.bras.forEach((a, i) => { const q = i ? -1 : 1; a.rotation.z = q * lerp(haut, 1.95, bas) + amorti(t, T.pouf + .75, 3, 5) * .12 * q; });
  B.chapeau.position.set(lerp(-.55, -.95, bas), B.H - .01, .05); B.chapeau.rotation.set(0, 0, lerp(.16, .62, bas) + Math.sin(t * 13) * .03 * fete);
  const cil = 1 - .95 * Math.max(0, 1 - Math.abs(((t + .4) % 2.3) - 2.1) / .09);
  if (t < 3.75) B.visage('joie', {}); else if (t < 8.75) B.visage('rond', { dx: 3.4 + Math.sin(t * 5) * .7, dy: t > 5.7 ? -1.6 + Math.sin(t * 9) * .9 : 0, oeil: cil }); else if (t < T.pouf + .4) B.visage(t < T.pouf ? 'rond' : 'choc', { dy: t < T.pouf ? -2.4 : 0, coul: t < T.pouf ? '#86e9ff' : '#ffe27a' });
  else if (t < 10.8) B.visage('triste', { dx: -2.6 * seg(t, 9.85, .2), oeil: cil, coul: '#ff9d5c' }); else if (t < 12.82) B.visage('choc', { dy: -3 * seg(t, 10.95, .5), coul: '#ff9d5c' }); else if (t < T.ok) B.visage('rond', { dy: 1.4, oeil: cil }); else B.visage('joie', { coul: '#7dffb8' });
  box.updateMatrixWorld(true); fan.userData.tend(B.bout(0, p0), B.bout(1, p1), lerp(.55, .25, bas), t); fan.visible = t < T.pouf + .3 || t >= T.ok; if (t >= T.pouf && t < T.ok) fan.visible = true;

  // ballons, ficelles, éclats
  const tremble = seg(t, 8.8, .5) * (t < T.pouf ? 1 : 0); bal.forEach((b, i) => { const v = V(b.c.x + Math.sin(t * b.f + i * 2) * .2 + tremble * Math.sin(t * 90) * .035, b.c.y + Math.sin(t * b.f * 1.6 + i) * .14, b.c.z); b.b.visible = t < b.t; b.b.position.copy(v); b.b.rotation.set(0, Math.atan2(s.p[0] - v.x, s.p[2] - v.z) + Math.sin(t * .8 + i) * .05, Math.sin(t * b.f + i * 2) * -.08); b.b.scale.setScalar(1 + tremble * .13 * (i ? .4 : 1) * seg(t, 8.8, .52)); if (i) b.b.position.y -= 0;
    const c0 = V(b.c.x + Math.sin(b.t * b.f + i * 2) * .2, b.c.y + Math.sin(b.t * b.f * 1.6 + i) * .14, b.c.z); b.e.userData.vole(c0, t - b.t); if (t >= 12.82) b.e.visible = false; const q = clamp((t - b.t) / .5), y0 = v.y - 1.2 * b.b.userData.R, pied = i ? V(b.c.x * .45, 2.05, -3.1) : attache.clone(), h = V(lerp(v.x, pied.x + .6 - i * .5, q), lerp(y0, .05, q * q), lerp(v.z, pied.z - .3 + (i ? -.6 : .9), q)); if (i) pied.y = lerp(2.05, .05, q * q);
    b.fil.userData.suit([pied, V(lerp(pied.x, h.x, .33) + lerp(-.12, .5, q), lerp(lerp(pied.y, h.y, .33), .04, q * q), lerp(pied.z, h.z, .33) + .3 * q), V(lerp(pied.x, h.x, .7) + .1, lerp(lerp(pied.y, h.y, .7), .04, q * q), lerp(pied.z, h.z, .7)), h]); b.fil.visible = t < 12.82; });
  const e = seg(t, T.pouf, .07), f = 1 - seg(t, T.pouf + .13, .1); etoileBD.visible = e > 0 && f > 0; etoileBD.position.set(.15, 6.3, -3.4); etoileBD.rotation.z = .2; etoileBD.scale.setScalar(Math.max(.01, 1.15 * out3(e) * (.4 + .6 * f))); S.animeMot(mPouf, t, T.pouf + .03, 9.78, .9, .012);

  // étiquette : « petit prix » puis « promo terminée »
  const tr = inOutQ(seg(t, T.retourne, .42)); tag.position.set(-1.78, .02 + Math.sin(tr * Math.PI) * .7, -.52); tag.rotation.set(-.1 * (1 - 2 * tr), .16 + Math.PI * tr + amorti(t, T.retourne + .42, 3, 6) * .2, Math.sin(t * 4) * .02 * fete); tag.scale.setScalar(1 + .06 * amorti(t, 2.42, 3, 5)); tag.visible = t < 12.82;

  cal.userData.tourne(DEPARTS.map(d => t - d)); cal.visible = t < 12.82; cal.position.y = Math.abs(amorti(t, 8.74, 3, 9)) * .06;

  // confettis et saisons
  for (let i = 0; i < 150; i++) { const v = 1.5 + rnd(i + 7) * 1.4, h = 11, y = h - ((t * v + rnd(i) * h) % h); pose(pluie, i, (rnd(i + 20) - .5) * 9 + Math.sin(t * 2 + i) * .3, y, -5 + rnd(i + 40) * 9, t * 4 + i, t * 3 * (rnd(i) + .4), i); } pluie.instanceMatrix.needsUpdate = true; pluie.visible = t < 3.95 || t > T.ok; pluie.count = t > T.ok ? 90 : 150;
  for (let i = 0; i < 90; i++) { const u = t - T.pouf, a = rnd(i) * 6.28, z = rnd(i + 50) * 2 - .7, k = (5 + rnd(i + 9) * 9) * (1 - Math.exp(-3 * Math.max(0, u))) / 3; pose(explose, i, .15 + Math.cos(a) * k, Math.max(.04, 6.3 + z * k * .7 - 1.6 * u * u), -3 + Math.sin(a) * k * .7 + k * .5, u * 9 + i, u * 7 * rnd(i), i); } explose.instanceMatrix.needsUpdate = true; explose.visible = t > T.pouf && t < 12.82; auSol.visible = true;
  saisons.forEach((q, j) => { const on = t > q.a && t < q.b + .25; q.I.visible = on; if (!on) return; const k = Math.min(seg(t, q.a, .25), 1 - seg(t, q.b, .25)); for (let i = 0; i < 110; i++) { const v = q.v * (1 + rnd(i + j * 9)), h = 8.5, y = h - ((t * v + rnd(i + j * 33) * h) % h); pose(q.I, i, 2 + (rnd(i + 11 + j) - .5) * 9 + Math.sin(t * 1.7 + i) * .4, y, -4.5 + rnd(i + 70 + j) * 9, t * 2.4 + i, t * 1.9 * rnd(i), i, k * (.5 + rnd(i + 2) * .9)); } q.I.instanceMatrix.needsUpdate = true; });

  // la tour de pièces monte sur la pointe des pieds
  const N = 27, pas = seg(t, T.prix + .1, 1.72) * 13, n = Math.floor(pas) + back(clamp((pas % 1) / .55), 1.2), ht = lerp(2.0, N * .2 + .1, clamp(n / 13, 0, 1.02)) * out3(seg(t, T.prix - .04, .22)); tour.visible = t > T.prix - .05 && t < 12.82; tour.position.y = ht - N * .2; tour.rotation.z = Math.sin(t * 3.1) * .012 * seg(t, 11.3, .8); pancarte.position.set(0, N * .2 + .06, .1); pancarte.rotation.y = Math.sin(t * 2.4) * .12; tour.children.forEach((c, i) => { if (c !== pancarte) c.visible = tour.position.y + i * .2 > -.25; });

  // facture et iPhone
  const fa = out3(seg(t, T.scan - .02, .5)); facture.visible = t > 12.82; facture.position.set(0, .03, lerp(-3.4, ZF, fa));
  tel.visible = t > 12.82; if (t > 12.82 && t !== vu) dessineApp(vu = t); S.animeMot(m20, t, 14.98, 16.5, 5, .022);
  const pr = inOut(seg(t, T.laser, 1.1)), fo = Math.min(seg(t, T.laser - .12, .15), 1 - seg(t, T.laser + 1.08, .2)), r = inOutQ(seg(t, 14.55, .7)), zL = ZF + lerp(-2.1, 2.2, pr), ar = back(seg(t, 13.0, .58), 1.1), py = lerp(3.25, 2.95, r) + Math.sin(t * 2) * .035, pz = ZF + lerp(lerp(-.6, .9, pr), 0, r);
  tel.position.set(lerp(-6, 0, ar), py, pz); tel.rotation.set(lerp(-1.0, 0, r), lerp(-.1, 0, r), lerp((1 - ar) * .8, 0, r) + amorti(t, 15.25, 2, 5) * .05);
  laser.visible = nappe.visible = fo > .01 && t > 12.82; laser.position.set(0, .34, zL); laser.material.opacity = fo; const Hn = py - .4; nappe.scale.set(3.4, Hn, 1); nappe.position.set(0, .34 + Hn / 2, (zL + pz) / 2); nappe.rotation.x = Math.atan2(pz - zL, Hn); nappe.material.uniforms.f.value = fo; lv.intensity = t > 12.82 ? 9 * fo : 0; lv.position.set(0, 1.0, zL);
}

// ---- 2D : sous-titres, carte de fin ----
const conf = Array.from({ length: 80 }, (_, i) => [rnd(i) * W, rnd(i + 200) * H, 8 + rnd(i + 400) * 13, 120 + rnd(i + 600) * 220, ['#ffd92e', '#19ff8c', '#ffffff', '#ef3b4a'][i % 4]]);
function fin(g, t) {
  const a = seg(t, T.logo - .02, .16); if (a <= 0) return; g.save(); g.globalAlpha = a; const d = g.createRadialGradient(W / 2, 800, 60, W / 2, 900, 1250); d.addColorStop(0, '#0f6a43'); d.addColorStop(.45, '#063b25'); d.addColorStop(1, '#010b07'); g.fillStyle = d; g.fillRect(0, 0, W, H);
  for (const [i, [x, y, r, v, c]] of conf.entries()) { g.globalAlpha = a * .5; g.fillStyle = c; g.save(); g.translate((x + Math.sin(t * 1.5 + y) * 26 + W) % W, (y + (t - T.logo) * v) % H); g.rotate(t * 2 + i); g.scale(1, Math.cos(t * 4 + i)); g.fillRect(-r / 2, -r / 3, r, r * .66); g.restore(); }
  const z = back(seg(t, T.logo + .04, .42), 2.1), D = 300; g.globalAlpha = Math.min(1, z * 1.2) * a; g.save(); g.translate(W / 2, 640); g.scale(z, z); g.rotate((1 - z) * -.25); g.shadowColor = 'rgba(25,255,140,.55)'; g.shadowBlur = 90; g.fillStyle = '#04130c'; rr(g, -D / 2, -D / 2, D, D, 68); g.fill(); g.shadowBlur = 0; g.save(); rr(g, -D / 2, -D / 2, D, D, 68); g.clip(); g.drawImage(S.getIcone(), -D / 2, -D / 2, D, D); g.restore(); g.lineWidth = 7; g.strokeStyle = JAUNE; rr(g, -D / 2, -D / 2, D, D, 68); g.stroke(); g.restore();
  g.font = '700 156px Inter'; g.textBaseline = 'alphabetic'; g.textAlign = 'left'; const nom = 'MyFakt', LL = [...nom].map(c => g.measureText(c).width - 3), tot = LL.reduce((x, y) => x + y, 0); let x = (W - tot) / 2;
  [...nom].forEach((c, i) => { const u = seg(t, T.logo + .16 + i * .035, .34); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = i < 2 ? '#fff' : S.VERT_APP; g.fillText(c, x, 990 + (1 - back(u, 1.8)) * 90); x += LL[i]; });
  g.textAlign = 'center'; const jn = 'ET TA BOX À TOI ?'; g.font = '800 124px Barlow'; const l2 = [...jn].map(c => g.measureText(c).width + 1), tt = l2.reduce((p, q) => p + q, 0); let xx = (W - tt) / 2;
  [...jn].forEach((c, i) => { const u = seg(t, T.titre + i * .024, .3); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = JAUNE; g.shadowColor = 'rgba(255,190,30,.45)'; g.shadowBlur = 26; g.fillText(c, xx + l2[i] / 2, 1180 - (1 - back(u, 2.4)) * 70); g.shadowBlur = 0; xx += l2[i]; });
  const b = out3(seg(t, T.titre + .5, .4)); g.globalAlpha = a * b; g.font = '700 44px Inter'; g.fillStyle = '#eafff4'; g.fillText("Gratuit sur l'App Store", W / 2, 1300 + (1 - b) * 24); g.font = '500 36px Inter'; g.fillStyle = 'rgba(234,255,244,.72)'; g.fillText('3 scans offerts chaque mois', W / 2, 1362 + (1 - b) * 24); g.restore();
}
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { S.sousTitres(g, t, sous); if (t > T.ok + .1 && t < T.logo) { g.save(); g.globalAlpha = seg(t, T.ok + .1, .15) * (1 - seg(t, 16.75, .15)); g.font = '500 34px Inter'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(4,16,11,.86)'; rr(g, W / 2 - 190, 1452, 380, 62, 31); g.fill(); g.fillStyle = '#fff'; g.fillText('Exemple de résultat', W / 2, 1484); g.restore(); } fin(g, t); } } });
window.pret = true;
