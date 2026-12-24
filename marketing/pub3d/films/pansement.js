// « Même pas mal ! » : un ours a une mutuelle qui colle, comme un pansement. Il a très peur de l'enlever… et ça ne fait pas mal du tout.
import * as S from '../src/studio.js';
import * as O from '../src/objets.js';
import * as K from '../src/objets_cabinet.js';
import * as X from '../src/commun.js';
import { lumieres } from '../src/decor_salon.js';
import { fanions } from '../src/objets_box.js';
const { THREE, seg, out3, back, inOut, inOutQ, lerp, amorti, clamp } = S, V = (x, y, z) => new THREE.Vector3(x, y, z);

// repères (secondes), calés sur la voix : voir pansement.son.json
const T = { colle: 2.65, essai: 3.65, relache: 4.72, mal: 5.5, prend: 6.65, trois: 7.6, deux: 8.45, un: 9.45, rip: 10.25, oh: 10.95, joie: 11.4, danse: 12.75, scan: 16.35, laser: 16.8, clic: 17.8, ok: 18.65, logo: 20.3, titre: 20.6, fin: 23.2 };
const F = 60 / 132, ZB = 2.7;

await S.prepare();
const scene = new THREE.Scene(); const L = lumieres(scene); L.cle.angle = .7; L.doux = 1.5;
let cam; const monde = S.rendu(scene, { get cam() { return cam.cam; }, pose: t => cam.pose(t) }, { expo: .94, grade: [1.02, 1, .98], vignette: .7, photo: true, ech: globalThis.ECH ?? .78, sous: (i, N) => L.sous(i, N) });
const [piece, sc0, sc1, sc2, res, ech] = await Promise.all([K.cabinet(monde.R, scene), ...['ecrans/m_scan0', 'ecrans/m_scan1', 'ecrans/m_scan2', 'ecrans/m_res', 'images/echeancier_mutuelle'].map(n => O.image(`/${n}.jpg`))]);
const nours = K.ours(), A = nours.userData, colle = K.pansement(), Q = colle.userData, thermo = K.thermometre(), H = thermo.userData, canard = piece.canard; scene.add(nours, colle, thermo, canard);
// la tête du canard : c'est là que le pansement atterrit
const tete = new THREE.Box3(), pt = V(0, 0, 0); canard.updateMatrixWorld(true); { const tout = new THREE.Box3().setFromObject(canard), y0 = lerp(tout.min.y, tout.max.y, .66); canard.traverse(m => { if (!m.isMesh) return; const a = m.geometry.attributes.position; for (let i = 0; i < a.count; i++) { pt.fromBufferAttribute(a, i).applyMatrix4(m.matrixWorld); if (pt.y > y0) tete.expandByPoint(pt); } }); } const ct = tete.getCenter(V(0, 0, 0)), rt = (tete.max.x - tete.min.x) / 2;
const guirlande = fanions(13), Gu = guirlande.userData; scene.add(guirlande); guirlande.children.forEach(m => { if (m.geometry?.type === 'ShapeGeometry') m.scale.setScalar(2.1); });

// textes 3D, échéancier, iPhone
const o = { verni: true, lueur: .34, prof: .3, tranche: '#b4530a' }, mots = { c3: S.mot('3', 1.65, o), c2: S.mot('2', 1.65, o), c1: S.mot('1', 1.65, o), mal: S.mot('MÊME PAS MAL !', 1.4, { large: 5.2, ...o }), an: S.mot('APRÈS 1 AN', 1.5, { large: 4.7, ...o }), veux: S.mot('QUAND TU VEUX', 1.4, { large: 5.0, ...o }), frais: S.mot('SANS FRAIS', 1.5, { large: 4.7, ...o }), toi: S.mot('ET TOI ?', 1.1, { large: 2.2, ...o }) }; scene.add(...Object.values(mots));
const facture = X.feuille(ech, 2.2), { papier, HF } = facture.userData; scene.add(facture); const laser = X.laserVert(scene, 2.2);
const ecran = X.ecranApp({ papier, fond: '#5f8f8c', heure: '10:24', titre: 'Cadre ton échéancier', laser: T.laser, clic: T.clic, duree: .9, etapes: [[0, sc0], [18.08, sc1], [18.38, sc2], [T.ok, res]] }), tel = O.iphone(ecran, 1.78, { teinte: '#b8aea2', dos: '#968c80' }); tel.userData.ecran.material.specularIntensity = .22; scene.add(tel);

cam = S.camera([
  { p: [-1.5, 3.1, 13.4], l: [0, 2.35, .3], fov: 38, ap: .06 }, { t: 2.45, d: 2.45, p: [-.9, 3.0, 12.4], l: [0, 2.3, .3], fov: 38, ap: .06, e: u => u },
  { t: 2.85, d: .4, p: [.5, 2.3, 9.4], l: [0, 2.0, .8], fov: 38, ap: .05, e: inOut }, { t: 4.7, d: 1.85, p: [.9, 2.2, 8.7], l: [.1, 1.95, .8], fov: 38, ap: .05, e: u => u },
  { t: 5.35, d: .55, p: [0, 2.9, 14.2], l: [0, 2.35, .3], fov: 43, ap: .07, e: inOut }, { t: 7.4, d: 2.05, p: [0, 2.8, 13.4], l: [0, 2.4, .3], fov: 43, ap: .07, e: u => u },
  { t: 10.2, d: 2.8, p: [0, 3.7, 10.4], l: [0, 3.85, .6], fov: 41, ap: .05, e: u => u * u }, { t: 10.5, d: .28, p: [.3, 3.0, 14.4], l: [.1, 2.75, .3], fov: 43, ap: .07, e: out3 },
  { t: 12.6, d: 2.1, p: [0, 2.9, 13.6], l: [0, 2.95, .3], fov: 43, ap: .07, e: u => u }, { t: 14.4, d: 1.8, p: [-1.7, 2.8, 13.6], l: [0, 3.0, .3], fov: 43, ap: .07, e: inOut }, { t: 16.0, d: 1.6, p: [1.4, 2.8, 13.6], l: [0, 3.0, .3], fov: 43, ap: .07, e: inOut },
  { t: 16.75, d: .75, p: [.2, 2.7, ZB + 13.6], l: [.05, 1.95, ZB], fov: 37, ap: .055, e: inOut }, { t: 17.85, d: 1.1, p: [.1, 2.6, ZB + 13], l: [.05, 1.9, ZB], fov: 37, ap: .055, e: u => u },
  { t: 18.45, d: .6, p: [0, 2.6, ZB + 11.3], l: [0, 2.3, ZB + 2.6], fov: 40, ap: .05, e: inOut }, { t: 19.9, d: 1.45, p: [0, 2.5, ZB + 10.7], l: [0, 2.3, ZB + 2.6], fov: 40, ap: .05, e: inOut }, { t: 20.45, d: .55, p: [0, 2.0, ZB + 3.75], l: [0, 2.0, ZB + 2.6], fov: 40, ap: .006, e: u => u * u * u },
], [[T.rip, .1], [T.colle + .05, .05]]);

const sous = [
  [['Cet', .3], ['ours', .7], ['a', 1.05], ['une', 1.15], ['mutuelle…', 1.38], 2.2], [['qui', 2.3], ['colle !', 2.65], 3.55], [['Il', 3.7], ['voudrait', 3.8], ["l'enlever.", 4.1], 4.7], [['Mais…', 4.8], 5.45], [['ça', 5.55], ['va', 5.72], ['faire', 5.85], ['mal !', 6.08], 6.55], [['Allez,', 6.66], ['courage…', 7.0], 7.5],
  [['Trois…', 7.6], 8.38], [['Deux…', 8.45], 9.38], [['Un…', 9.45], 10.2], [['Oh ?', 10.95], 11.3], [['Même', 11.4], ['pas', 11.7], ['mal !', 11.93], 12.65],
  [['Après', 12.8], ['un', 13.02], ['an,', 13.18], 13.5], [['ta', 13.55], ['mutuelle', 13.68], ['perso,', 14.12], 14.52], [['tu', 14.54], ['la', 14.63], ['quittes', 14.72], 14.95], [['quand', 14.96], ['tu', 15.15], ['veux,', 15.26], 15.52], [['et', 15.55], ['sans', 15.7], ['frais.', 15.88], 16.35],
  [['Scanne', 16.43], ['ton', 16.92], ['échéancier', 17.03], 17.65], [['avec', 17.67], ['MyFakt,', 17.87], 18.24], [['et', 18.28], ['regarde', 18.43], 18.8], [['où', 18.84], ['tu', 18.98], ['te', 19.08], ['situes.', 19.16], 19.75],
];

const un = V(1, 1, 1), qa = new THREE.Quaternion(), qb = new THREE.Quaternion(), eu = new THREE.Euler(), ma = new THREE.Matrix4(), pc = V(0, 0, 0);
function update(t) {
  const s = cam.pose(t); L.centre.set(0, 1.4, clamp(s.l[2], 0, 3)); L.pos.set(-7.5, 10.5, 11); L.cle.color.set('#fff0d8'); L.cle.intensity = 560; L.ciel.color.set('#e8f4ff'); L.ciel.intensity = .62; L.contre.position.set(-6, 7, -9); L.contre.color.set('#d8f0ff'); L.contre.intensity = 1.5; L.amb.color.set('#f4fbff'); L.amb.groundColor.set('#a8745a'); L.amb.intensity = .55; scene.environmentIntensity = .55;
  const cl = (a, d) => 1 - Math.max(0, 1 - Math.abs(((t + a) % d) - d + .12) / .09), bat = (t - 11.46) / F, dans = seg(t, 11.4, .15) * (1 - seg(t, 20.2, .1)), saut = dans * Math.abs(Math.sin(bat * Math.PI)) * (t < 16.3 ? .5 : .16), ecr = dans * (1 - Math.abs(Math.sin(bat * Math.PI))) ** 3 * .08;

  // ---- l'ours ----
  const peur = seg(t, T.mal - .1, .3) * (1 - seg(t, T.rip, .05)), trem = (peur * .5 + seg(t, T.trois, 2.4) * (t < T.rip ? 1 : 0)) * .035, arr = seg(t, T.rip, .12) * (1 - seg(t, T.rip + .35, .4)); nours.position.set(Math.sin(t * 67) * trem, saut, 0); A.C.scale.set(1 + ecr, 1 - ecr, 1 + ecr); A.C.rotation.set(-.1 * arr + .02 * Math.sin(t * 2), .06 * Math.sin(t * 1.3) * (1 - peur) + .18 * dans * Math.sin(bat * Math.PI / 2) * (t < 16.3 ? 1 : .4), .09 * dans * Math.sin(bat * Math.PI));
  const bas = seg(t, 2.6, .2) * (1 - seg(t, 4.75, .25)) + seg(t, 6.6, .25) * (1 - seg(t, 7.3, .3)) + seg(t, 11.12, .12) * (1 - seg(t, 11.38, .12)), regT = seg(t, T.scan, .3); A.T.rotation.set(.2 * bas - .06 * peur - .14 * arr + .07 * dans * Math.sin(bat * Math.PI * 2), .1 * Math.sin(t * 1.1) * (1 - peur) + .1 * regT, .07 * Math.sin(t * 1.6) + .12 * dans * Math.sin(bat * Math.PI));
  A.jambes.forEach((j, i) => { const k = i ? 1 : -1; j.rotation.set(-.16 * dans * Math.max(0, Math.sin(bat * Math.PI + i * Math.PI)) - .3 * arr - .12 * (t < 2.6 ? Math.max(0, Math.sin(t * 5 + i * Math.PI)) : 0), k * .28 + k * .1 * dans * Math.sin(bat * Math.PI), 0); });
  const ferme = t < T.trois ? 1 : lerp(.75, -.02, seg(t, T.trois, 2.1)), Y = A.yeux.userData.regarde; if (t < 2.6) Y(cl(.4, 2.1), .25 * Math.sin(t * 2.1), 0, .15, -.1); else if (t < 4.75) Y(cl(.1, 2.9), .12, .42, .05, .1); else if (t < 5.4) Y(1.05, 0, .1, .3, .45); else if (t < T.prend) Y(1.1, .3 * Math.sin(t * 9), 0, .45, .6); else if (t < T.trois) Y(.85, .1, .3, .2, .55); else if (t < T.rip) Y(clamp(ferme + .05 * Math.sin(t * 40)), 0, 0, -.1, .4); else if (t < T.oh) Y(-.04, 0, 0, -.25, .1); else if (t < T.oh + .17) Y([1.1, -.04], 0, .1, .2, 0); else if (t < T.joie) Y(1.18, 0, .5, .55, .15); else Y(cl(.9, 2.3), regT ? .1 : .2 * Math.sin(t * 2), regT ? .15 : -.05, .35, .15);
  A.bouche.userData.dit(t < 2.6 ? 'sourire' : t < 3.6 ? 'triste' : t < 4.75 ? 'effort' : t < 5.45 ? 'triste' : t < T.prend ? 'choc' : t < T.trois ? 'triste' : t < T.rip ? 'effort' : t < T.oh ? 'effort' : t < T.joie ? 'choc' : 'joie', t > 5.45 && t < T.prend ? .25 : t > T.oh && t < T.joie ? .45 : .5 + .5 * Math.sin(t * 9) ** 2);

  const plop = amorti(t, T.rip + 1.15, 5, 4), jc = dans * Math.abs(Math.sin(bat * Math.PI + 1.1)) * .34 + Math.max(0, Math.sin(seg(t, T.rip, .35) * Math.PI)) * .4 + Math.max(0, Math.sin(seg(t, T.colle, .3) * Math.PI)) * .12; canard.position.set(2.2, jc, 1.05); canard.rotation.set(0, -.3 + (t > 5.3 && t < T.rip ? -.12 : 0), .1 * dans * Math.sin(bat * Math.PI + 1)); canard.scale.set(1 + .1 * plop, 1 - .16 * plop, 1 + .1 * plop);
  // ---- le pansement et les pattes ----
  const tire = inOut(seg(t, T.essai + .1, .35)) * (1 - seg(t, T.relache, .07)), f0 = Q.demi - tire * (1.18 + .07 * Math.sin(t * 31)) - (t > T.prend + .35 && t < T.rip ? .16 + .02 * Math.sin(t * 50) : 0) - amorti(t, T.relache, 6, 5) * .03, ar = seg(t, T.rip, .22), f = lerp(f0, -Q.demi, ar * ar * .4 + ar * .6), rr = lerp(.34, .42, ar), th = lerp(t > T.trois ? 1.9 : 2.05, 1.35, ar), bout = Q.bout(f, rr, th);
  nours.updateMatrixWorld(true); const vol = seg(t, T.rip + .2, .16), av = seg(t, T.rip + .2, .95), tomb = t > T.rip + 1.15; // il vole, puis coiffe le canard
  const hc = canard.position.y, wob = 1 - seg(t, T.rip + 1.15, .5); canard.updateMatrixWorld(true); const but = V(ct.x, ct.y + rt * .62, ct.z + rt * .98).applyMatrix4(canard.matrixWorld), ech2 = lerp(1, .56, av); pc.lerpVectors(V(1.9, 2.9, 2.3), but, inOut(av)); pc.y += Math.sin(av * Math.PI) * 2.3; eu.set(lerp(.4, -.5, av) + (1 - av) * Math.sin(t * 9) * .6, lerp(1.2, canard.rotation.y, av), lerp(-3.4, .2, inOut(av))); qa.setFromEuler(eu); ma.compose(tomb ? but : pc, qa, un.setScalar(ech2)); Q.forme({ f, r: rr, th, mat: A.C.matrixWorld, k: vol, rl: lerp(1.7, rt * 1.04 / .56, av ** 3), ml: ma, onde: .09 * (1 - av) + .015 * wob * Math.sin(t * 30) });
  const m0 = V(-1.75, .95, .95), repos1 = V(1.75, .95, .95), dg = V(0, 0, 0), dd = V(0, 0, 0); // main gauche, main droite (à l'image)
  const joueG = V(-1.12, 2.95, 1.12), joueD = V(1.12, 2.95, 1.12), k1 = inOut(seg(t, 3.5, .25)) * (1 - inOut(seg(t, 5.2, .25))), k2 = inOut(seg(t, 5.3, .25)) * (1 - inOut(seg(t, T.prend, .3))), k3 = inOut(seg(t, T.prend + .05, .3)), prise = bout.clone().add(V(lerp(.16, .1, tire), .66 * tire, lerp(.12, .02, tire)));
  dd.copy(repos1).lerp(prise, Math.max(k1, k3)).lerp(joueD, k2); dg.copy(m0).lerp(V(-1.35, 1.35, 1.25), k1).lerp(joueG, k2).lerp(V(-1.5, .75, 1.15), k3 * (1 - k2)); if (t > T.rip) { const u = seg(t, T.rip + .05, .22), v = out3(u); dd.lerpVectors(bout.clone().add(V(.16, 0, .12)), V(2.25, 3.0, .9), v); dg.lerp(V(-1.9, 1.5, .6), v); }
  if (t > 10.85) { const w = inOut(seg(t, 10.85, .3)), j = seg(t, T.joie - .05, .2); dd.lerp(V(1.35, 1.5, 1.25), w); dg.lerp(V(-1.35, 1.5, 1.25), w); const b2 = Math.sin(bat * Math.PI); dd.lerp(V(1.95, 3.0 + .75 * b2, .7), j); dg.lerp(V(-1.95, 3.0 - .75 * b2 * (t < 12.75 ? -1 : 1), .7), j); if (regT) { dd.lerp(V(1.7, 1.5 + .15 * b2, 1.0), regT); dg.lerp(V(-1.7, 1.5 - .15 * b2, 1.0), regT); } }
  A.main(0, dg, .2, -.1); A.main(1, dd, -.2, -.1);

  Gu.tend(V(-5.6, 9.5, -4.0), V(5.6, 9.3, -4.0), .95, t);
  // ---- le thermomètre et le canard ----
  const chaud = t < 2.6 ? .3 : t < 5.4 ? lerp(.3, .45, seg(t, 3.5, 1)) : t < T.rip ? .45 + .15 * seg(t, 5.4, .3) + .15 * back(seg(t, T.trois, .25), 1.5) + .13 * back(seg(t, T.deux, .25), 1.5) + .12 * back(seg(t, T.un, .25), 1.5) : lerp(1, .3, inOut(seg(t, T.oh, .5))); H.niveau(chaud + (t > T.mal && t < T.rip ? .012 * Math.sin(t * 47) : 0)); const jt = dans * Math.abs(Math.sin(bat * Math.PI + .5)) * .4 + Math.max(0, Math.sin(seg(t, T.rip, .4) * Math.PI)) * .5; thermo.position.set(-2.3, jt, .15); thermo.rotation.set(0, .32, .05 * Math.sin(t * 2) + .1 * dans * Math.sin(bat * Math.PI) + (t > T.trois && t < T.rip ? .02 * Math.sin(t * 60) : 0));
  if (t < 5.3) H.yeux.userData.regarde(cl(.7, 2.6), .45, 0, .1, 0); else if (t < T.rip) H.yeux.userData.regarde(1.12, .5, -.1, .5, .45); else if (t < T.joie) H.yeux.userData.regarde(1.18, .4, -.1, .6, .1); else H.yeux.userData.regarde(cl(.2, 1.9), .3, 0, .3, .1); H.bouche.userData.dit(t < 5.3 ? 'sourire' : t < T.rip ? 'effort' : t < T.joie ? 'choc' : 'joie', .5);

  // ---- textes, échéancier, iPhone ----
  const mot = (m, a, b, y, z = .2, p = .022) => { S.animeMot(m, t, a, b, 5, p); m.position.set(0, y, z); }; mot(mots.c3, T.trois, 8.36, 4.3); mot(mots.c2, T.deux, 9.36, 4.3); mot(mots.c1, T.un, 10.2, 4.7); mot(mots.mal, T.joie, 12.66, 6.05); mot(mots.an, 12.82, 14.3, 6.05); mot(mots.veux, 14.72, 15.45, 6.05, .2, .015); mot(mots.frais, 15.6, 16.25, 6.05, .2, .015); mot(mots.toi, 18.45, 20.0, 4.2, ZB + 2.5, .03);
  const fa = back(seg(t, T.scan - .05, .5), 1.2), range = inOut(seg(t, 17.85, .5)); facture.visible = t > T.scan - .1; facture.position.set(lerp(-1.6, -.9, fa), lerp(-2.4, HF / 2 + .3, fa) + Math.sin(t * 2.2) * .03 - range * .25, ZB); facture.rotation.set(-.05, .1, .03 + (1 - fa) * .3);
  tel.visible = t > T.scan + .1; if (tel.visible) ecran.userData.dessine(t); const ap = back(seg(t, T.scan + .15, .45), 1.1), r = inOutQ(seg(t, 17.87, .58)); tel.position.set(lerp(lerp(5, 1.06, ap), 0, r), lerp(1.6, 2.0, r) + Math.sin(t * 2) * .03, lerp(ZB + 1.34, ZB + 2.6, r)); tel.rotation.set(lerp(-.06, 0, r), lerp(lerp(-1.6, -.26, ap), 0, r), lerp((1 - ap) * -.5 - .05, 0, r) + amorti(t, T.ok + .05, 2, 5) * .05); laser(t, T.laser, facture, .9);
}

const croix = (g, i, r) => { if (i % 3) { g.fillStyle = '#f0b48a'; S.rr(g, -r * 1.5, -r * .5, r * 3, r, r * .5); g.fill(); g.fillStyle = '#f9d3b2'; g.fillRect(-r * .55, -r * .42, r * 1.1, r * .84); } else { g.fillStyle = '#ff6b5e'; g.beginPath(); g.moveTo(0, r * .9); g.bezierCurveTo(-r * 1.7, -r * .3, -r * .8, -r * 1.4, 0, -r * .45); g.bezierCurveTo(r * .8, -r * 1.4, r * 1.7, -r * .3, 0, r * .9); g.fill(); } };
const fin = X.carteFin('ELLE TE COLLE ?', T.logo, T.titre, croix);
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { S.sousTitres(g, t, sous); X.pastille(g, t, T.ok + .1, T.logo); fin(g, t); } } });
window.pret = true;
