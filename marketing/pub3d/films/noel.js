// « Le jeu de Noël » : à table, chacun dit combien il paie son forfait. Le plus cher fait la vaisselle.
import * as S from '../src/studio.js';
import { decorNoel } from '../src/decor_noel.js';
const { THREE, W, H, seg, out3, back, inOut, inOutQ, outExpo, lerp, chute, amorti, rnd, clamp, mat, ombre, toile, rr, JAUNE, VERT } = S;

// repères (secondes) : calés sur la voix, voir voix/noel.json
const T = { titre: .02, tel: 2.0, mamie: 4.0, cousin: 5.35, tonton: 6.95, clac: 8.12, aie: 8.3, vaisselle: 9.7, demain: 11.9, scan: 12.7, vingt: 14.15, ok: 15.45, logo: 16.45, noel: 17.35, fin: 20 };

await S.prepare();
const scene = new THREE.Scene();

const { bougies, cle } = decorNoel(scene);

// ---- les trois convives ----
function ecranConvive(nom, coul) {
  return toile(520, 1070, (g, w, h) => {
    const d = g.createLinearGradient(0, 0, 0, h); d.addColorStop(0, '#fffaf0'); d.addColorStop(1, '#f3e6cf'); g.fillStyle = d; g.fillRect(0, 0, w, h); g.fillStyle = '#17181a'; rr(g, w / 2 - 74, 26, 148, 40, 20); g.fill();
    g.fillStyle = coul; g.beginPath(); g.arc(w / 2, 300, 118, 0, 7); g.fill(); g.fillStyle = '#fff'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = '800 150px Barlow'; g.fillText(nom[0], w / 2, 310);
    g.fillStyle = '#1d1712'; g.font = '800 112px Barlow'; g.fillText(nom, w / 2, 520); g.fillStyle = '#7b6a58'; g.font = '700 38px Inter'; g.fillText('Mon forfait', w / 2, 626);
    g.fillStyle = '#1d1712'; rr(g, 62, 700, w - 124, 168, 34); g.fill(); g.fillStyle = JAUNE; g.font = '800 116px Barlow'; g.fillText('••,•• €', w / 2, 788); g.fillStyle = '#a39380'; g.font = '700 28px Inter'; g.fillText('Exemple', w / 2, 1000);
  });
}
const convives = [
  { nom: 'MAMIE', c: '#c4162c', x: -1.95, z: 2.9, ry: .2, t: T.tel }, { nom: 'COUSIN', c: '#2f6fe0', x: 2.15, z: -1.9, ry: -.22, t: T.tel + .35 }, { nom: 'TONTON', c: '#17804f', x: -1.35, z: -8.2, ry: .1, t: T.tel + .7 },
].map(v => {
  const G = new THREE.Group(); G.position.set(v.x, 0, v.z); G.rotation.y = v.ry; const a = S.assiette(); G.add(a);
  const f = S.fourchette(), k = S.couteau(); f.position.set(-2.25, .05, .1); k.position.set(2.2, .05, .1); f.rotation.y = .04; k.rotation.y = -.05; G.add(f, k);
  const nap = ombre(new THREE.Mesh(new S.THREE.BoxGeometry(.72, .06, 2.7), mat('#a3182a', .9))); nap.position.set(-2.25, .02, .1); G.add(nap);
  const pivot = new THREE.Group(); pivot.position.set(0, .16, .32); const p = S.telephone(ecranConvive(v.nom, v.c), 1.72); p.position.y = p.userData.H / 2; pivot.add(p); G.add(pivot); scene.add(G);
  return { ...v, G, a, f, k, pivot };
});

// ---- étiquettes de prix : €, €€, €€€€€ ----
function etiquette(txt, k) {
  const L = txt.length > 3 ? 2.35 : txt.length > 1 ? 1.5 : 1.15, Ht = 1, G = new THREE.Group();
  const s = new THREE.Shape(), a = L / 2, b = Ht / 2, c = .3; s.moveTo(-a + c, -b); s.lineTo(a - .08, -b); s.quadraticCurveTo(a, -b, a, -b + .08); s.lineTo(a, b - .08); s.quadraticCurveTo(a, b, a - .08, b); s.lineTo(-a + c, b); s.lineTo(-a, b - c); s.lineTo(-a, -b + c); s.closePath();
  const trou = new THREE.Path(); trou.absarc(-a + .24, 0, .085, 0, Math.PI * 2, true); s.holes.push(trou);
  const geo = new THREE.ExtrudeGeometry(s, { depth: .1, bevelEnabled: true, bevelSize: .02, bevelThickness: .02, bevelSegments: 2, curveSegments: 14 }), uv = geo.attributes.uv, p = geo.attributes.position; for (let i = 0; i < uv.count; i++) uv.setXY(i, (p.getX(i) + a) / L, (p.getY(i) + b) / Ht);
  const tx = toile(Math.round(420 * L), 420, (g, w, h) => { g.fillStyle = JAUNE; g.fillRect(0, 0, w, h); g.strokeStyle = 'rgba(40,26,4,.85)'; g.lineWidth = 9; g.setLineDash([26, 18]); g.beginPath(); g.moveTo(190, 34); g.lineTo(w - 34, 34); g.lineTo(w - 34, h - 34); g.lineTo(190, h - 34); g.stroke(); g.fillStyle = '#1d1407'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.font = `800 ${txt.length > 3 ? 272 : 300}px Barlow`; g.fillText(txt, w / 2 + (txt.length > 3 ? 62 : 60), h / 2 + 14); });
  const m = new THREE.Mesh(geo, [mat('#fff', .5, 0, { map: tx, emissive: '#fff', emissiveMap: tx, emissiveIntensity: .3 }), mat('#c8860c', .6)]); G.add(m); G.scale.setScalar(k); G.userData = { b: b * k, L: L * k }; scene.add(ombre(G)); return G;
}
const tags = [
  { o: etiquette('€', 1.05), x: -1.3, y: .3, z: 4.0, t: 4.33, ry: -.1, rz: .06 }, { o: etiquette('€€', 1.35), x: 1.7, y: .3, z: -.7, t: 5.93, ry: .1, rz: -.05 }, { o: etiquette('€€€€€', 1.62), x: -.45, y: .02, z: -5.7, t: T.clac - .3, ry: -.05, rz: .035 },
];

// ---- la vaisselle ----
const pile = []; for (let i = 0; i < 15; i++) { const a = S.assiette(.66 + rnd(i) * .1); pile.push(a); scene.add(a); }
const eponge = new THREE.Group(); { const j = new THREE.Mesh(new THREE.BoxGeometry(1.1, .3, .7), mat('#ffd23c', .95)), v = new THREE.Mesh(new THREE.BoxGeometry(1.1, .1, .7), mat('#1f9d57', 1)); v.position.y = .2; eponge.add(j, v); ombre(eponge); scene.add(eponge); }
const mousse = []; for (let i = 0; i < 26; i++) { const b = new THREE.Mesh(new THREE.SphereGeometry(.07 + rnd(i) * .15, 14, 10), mat('#fff', .08, 0, { transparent: true, opacity: .5, envMapIntensity: 3 })); mousse.push(b); scene.add(b); }

// ---- mots ----
const m1 = S.mot('LE JEU', 2, { large: 4.7 }), m2 = S.mot('DE NOËL', 2, { large: 5.0 }); m1.position.set(0, 5.0, -4.4); m2.position.set(0, 3.55, -4.2); scene.add(m1, m2);
const mA = S.mot('AÏE !', 2.7, { face: '#ff4a2c', tranche: '#7a1408', lueur: .35, large: 4.2 }); mA.position.set(-.45, 4.2, -6.4); scene.add(mA);
const mV1 = S.mot('LA', 1.05, { large: 1.0 }), mV2 = S.mot('VAISSELLE !', 1.05, { large: 4.5 }); mV1.position.set(-1.95, 6.1, -6.4); mV2.position.set(-.2, 4.95, -6.2); scene.add(mV1, mV2);

// ---- le lendemain : la facture et le téléphone qui la lit ----
const Z = 13.5;
const papier = toile(720, 1000, (g, w, h) => { g.fillStyle = '#fbf7ee'; g.fillRect(0, 0, w, h); g.fillStyle = '#17804f'; g.fillRect(0, 0, w, 18); g.fillStyle = '#1b1611'; g.font = '800 104px Barlow'; g.fillText('FORFAIT', 60, 170); g.fillStyle = '#8d8070'; g.font = '700 26px Inter'; g.fillText('Exemple de facture', 62, 216); for (let i = 0; i < 8; i++) { g.fillStyle = '#b9ad9b'; rr(g, 62, 290 + i * 58, 210 + rnd(i) * 200, 15, 8); g.fill(); rr(g, w - 160, 290 + i * 58, 98, 15, 8); g.fill(); } g.fillStyle = '#1b1611'; rr(g, 50, 800, w - 100, 118, 18); g.fill(); g.fillStyle = '#fff'; g.font = '800 48px Barlow'; g.fillText('TOTAL À PAYER', 86, 876); g.fillStyle = JAUNE; g.textAlign = 'right'; g.fillText('••,•• €', w - 86, 876); });
const gp = new THREE.PlaneGeometry(3.5, 4.86, 1, 30), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const y = pp.getY(i); pp.setZ(i, .03 + .34 * Math.max(0, (y - 1.2) / 1.25) ** 2 + .16 * Math.max(0, (-y - 1.4) / 1.05) ** 2); } gp.computeVertexNormals();
const facture = new THREE.Mesh(gp, mat('#fff', .85, 0, { map: papier, side: THREE.DoubleSide, emissive: '#fff', emissiveMap: papier, emissiveIntensity: .1 })); facture.rotation.set(-Math.PI / 2, 0, .05); facture.position.set(0, .03, Z); scene.add(ombre(facture));
const ecranApp = toile(540, 1112, () => {}), hero = S.telephone(ecranApp, 2.0); scene.add(hero);
const laser = new THREE.Mesh(new THREE.PlaneGeometry(4.3, .1), new THREE.MeshBasicMaterial({ color: new THREE.Color(VERT).multiplyScalar(2.2), transparent: true, opacity: .95, blending: THREE.AdditiveBlending, depthWrite: false })); laser.rotation.x = -Math.PI / 2;
const nappe = new THREE.Mesh(new THREE.PlaneGeometry(1, 1), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { f: { value: 1 } }, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 v;uniform float f;void main(){float a=(1.-v.y*.75)*smoothstep(0.,.1,v.x)*smoothstep(1.,.9,v.x);gl_FragColor=vec4(vec3(.1,1.,.5)*a*.17*f,1.);}' }));
const lv = new THREE.PointLight(VERT, 0, 9, 1.6); scene.add(laser, nappe, lv);

function dessineApp(t) {
  const { g, c } = ecranApp.userData, w = c.width, h = c.height; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1;
  const d = g.createRadialGradient(w / 2, h * .42, 30, w / 2, h * .42, h * .72); d.addColorStop(0, '#0d5a38'); d.addColorStop(1, '#021a10'); g.fillStyle = d; g.fillRect(0, 0, w, h); g.fillStyle = '#000'; rr(g, w / 2 - 74, 26, 148, 40, 20); g.fill();
  g.drawImage(S.getIcone(), 46, 104, 66, 66); g.fillStyle = '#fff'; g.textBaseline = 'middle'; g.textAlign = 'left'; g.font = '700 40px Inter'; g.fillText('MyFakt', 130, 139);
  const k = seg(t, T.vingt - .1, T.ok - T.vingt), fini = seg(t, T.ok, .3); g.textAlign = 'center';
  if (fini < 1) { g.globalAlpha = 1 - fini; g.lineWidth = 26; g.strokeStyle = 'rgba(255,255,255,.12)'; g.beginPath(); g.arc(w / 2, 560, 158, 0, 7); g.stroke(); g.strokeStyle = VERT; g.lineCap = 'round'; g.beginPath(); g.arc(w / 2, 560, 158, -Math.PI / 2, -Math.PI / 2 + Math.PI * 2 * Math.max(.001, k)); g.stroke(); g.fillStyle = '#fff'; g.font = '800 168px Barlow'; g.fillText(String(Math.round(k * 20)), w / 2, 552); g.font = '700 32px Inter'; g.fillStyle = 'rgba(255,255,255,.72)'; g.fillText('secondes', w / 2, 650); g.font = '700 36px Inter'; g.fillText(k < .02 ? 'Je lis ta facture…' : 'Je compare les offres…', w / 2, 800); }
  if (fini > 0) { const z = back(fini, 2.2); g.globalAlpha = Math.min(1, fini * 2); g.save(); g.translate(w / 2, 560); g.scale(z, z); g.shadowColor = 'rgba(25,255,140,.6)'; g.shadowBlur = 50; g.fillStyle = VERT; g.beginPath(); g.arc(0, -96, 104, 0, 7); g.fill(); g.shadowBlur = 0; g.strokeStyle = '#04301c'; g.lineWidth = 26; g.lineCap = g.lineJoin = 'round'; g.beginPath(); g.moveTo(-46, -94); g.lineTo(-10, -58); g.lineTo(52, -132); g.stroke(); g.fillStyle = '#fff'; g.font = '800 84px Barlow'; g.fillText('TU PEUX', 0, 92); g.fillStyle = JAUNE; g.fillText('PAYER MOINS', 0, 174); g.restore(); g.font = '700 26px Inter'; g.fillStyle = 'rgba(255,255,255,.6)'; g.fillText('Exemple', w / 2, 800); }
  g.globalAlpha = 1; g.fillStyle = 'rgba(255,255,255,.55)'; rr(g, w / 2 - 84, h - 34, 168, 9, 5); g.fill(); ecranApp.needsUpdate = true;
}

// ---- caméra ----
const cam = S.camera([
  { p: [1.6, 11.5, 15.5], l: [0, .4, -1.5], fov: 40, ap: .05 },
  { t: 1.15, d: 1.15, p: [0, 5.6, 9.6], l: [0, 3.15, -3.2], fov: 42, ap: .06, e: out3 },
  { t: 3.7, d: 1.9, p: [.35, 6.6, 9.0], l: [0, 1.2, -1.6], fov: 43, ap: .06, e: inOut },
  { t: 4.12, d: .5, p: [-1.6, 3.3, 10.7], l: [-1.78, 1.55, 2.9], fov: 40, ap: .1 },
  { t: 5.5, d: .5, p: [1.75, 3.4, 6.0], l: [2.0, 1.6, -1.9], fov: 40, ap: .1 },
  { t: 7.15, d: .6, p: [-1.0, 3.5, 1.4], l: [-1.2, 1.75, -8.2], fov: 38, ap: .1 },
  { t: 8.05, d: .5, p: [-.45, 3.4, 5.2], l: [-.45, 3.45, -7.0], fov: 42, ap: .09, e: inOut },
  { t: 9.75, d: .5, p: [-.15, 3.3, 4.6], l: [-.2, 3.3, -7.2], fov: 42, ap: .09 },
  { t: 11.2, d: 1.3, p: [-.15, 4.3, 5.2], l: [-.2, 3.95, -7.2], fov: 43, ap: .09, e: inOut },
  { t: 12.4, d: .75, p: [.7, 6.9, Z + 7.4], l: [0, 1.75, Z - .1], fov: 41, ap: .07 },
  { t: 14.35, d: .75, p: [0, 3.5, Z + 7.6], l: [0, 3.0, Z], fov: 40, ap: .06, e: inOut },
  { t: 16.6, d: .75, p: [0, 3.3, Z + 1.32], l: [0, 3.3, Z], fov: 40, ap: .01, e: u => u * u * u },
], [[4.63, .05], [6.23, .07], [T.clac, .42], [T.aie + .35, .1], [11.35, .08]]);
const monde = S.rendu(scene, cam, { expo: 1.12, grade: [1.05, .99, .9], vignette: 1.1 });

const V = [[.25, 'Ce soir,', 0], [.77, 'à table,', 0]];
const sous = [
  [['Ce', .28], ['soir,', .38], ['à', .77], ['table,', .92], 1.26], [['lance', 1.29], ['le', 1.62], ['jeu !', 1.77], 2.14], [['Chacun', 2.17], ['dit', 2.48], ['combien', 2.64], ['il', 3.0], 3.02], [['paie', 3.05], ['son', 3.37], ['forfait.', 3.53], 3.95],
  [['Mamie ?', 4.0], 4.32], [['Tout', 4.35], ['petit', 4.6], ['prix.', 4.78], 5.15], [['Ton', 5.36], ['cousin ?', 5.5], 5.92], [['Ça', 5.95], ['passe.', 6.14], 6.75], [['Et', 6.96], ['tonton…', 7.1], 8.0],
  [['Le', 9.72], ['plus', 9.8], ['cher', 9.98], 10.14], [['fait', 10.17], ['la', 10.36], ['vaisselle !', 10.48], 11.3], [['Et', 11.92], ['demain,', 12.0], 12.38], [['il', 12.41], ['scanne', 12.5], ['sa', 12.82], ['facture', 13.0], 13.32], [['avec', 13.35], ['MyFakt.', 13.55], 14.05],
  [['En', 14.15], ['20', 14.25], ['secondes,', 14.5], 14.98], [['il', 15.01], ['sait', 15.1], ["s'il", 15.28], ['peut', 15.48], 15.55], [['payer', 15.58], ['moins.', 15.8], 16.3],
];

function update(t) {
  bougies.forEach(b => b.userData.flamme(t)); S.animeMot(m1, t, T.titre, 2.0, 8); S.animeMot(m2, t, T.titre + .28, 2.08, 8); S.animeMot(mA, t, T.aie, 9.35, 8, .05); S.animeMot(mV1, t, 10.42, 11.75, 7); S.animeMot(mV2, t, 10.5, 11.75, 7, .03);
  const choc = t >= T.clac ? T.clac : 1e9;
  for (const [i, v] of convives.entries()) {
    const u = seg(t, v.t, .42); v.pivot.rotation.x = lerp(Math.PI / 2 - .02, -.2, back(u, 1.6)) + amorti(t, v.t + .42, 3, 8) * .12; v.pivot.position.z = lerp(1.7, .32, out3(u));
    if (i === 2) { const s = t - choc; const sa = s > 0 ? Math.max(0, .75 * (1 - ((s - .22) / .22) ** 2)) * (s < .44 ? 1 : 0) : 0; v.f.position.y = v.k.position.y = .05 + sa; v.f.rotation.z = sa * .9; v.k.rotation.z = -sa * .8; v.a.position.y = sa * .35; v.pivot.position.y = .16 + sa * .5; v.pivot.rotation.x += (s > 0 && s < .44 ? sa * -.12 : 0); }
  }
  for (const [i, g] of tags.entries()) {
    const h = chute(t, g.t, 12, .3, i === 2 ? .035 : .1); g.o.visible = t > g.t; g.o.position.set(g.x, g.y + g.o.userData.b + h, g.z); g.o.rotation.set(-.09, g.ry, g.rz + amorti(t, g.t + .3, 3.5, 6) * (i === 2 ? .1 : .16));
    if (i === 2 && t > 9.45) { const u = inOut(seg(t, 9.45, .4)); g.o.position.y += u * 13; }
  }
  pile.forEach((a, i) => { const t0 = 9.95 + i * .092, h = chute(t, t0, 9, .26, .05); a.visible = t > t0; const y = .26 + i * .205, o = Math.sin(t * 5 + 1) * .012 * i * seg(t, 10.4, .6); a.position.set(.75 + (rnd(i + 5) - .5) * .16 + o, y + h, -5.6 + (rnd(i + 8) - .5) * .12); a.rotation.set((rnd(i) - .5) * .06, 0, (rnd(i + 1) - .5) * .06 + o * .4); });
  { const t0 = 11.05, h = chute(t, t0, 7, .3, .12), o = Math.sin(t * 5 + 1) * .18 * seg(t, 10.4, .6); eponge.visible = t > t0; eponge.position.set(.75 + o, .26 + 15 * .205 + .22 + h, -5.6); eponge.rotation.set(0, .5, amorti(t, t0 + .3, 3, 6) * .2); mousse.forEach((b, i) => { const s = t - t0 - .3; b.visible = s > 0 && s < 1.6; const a = i * 2.4, r = (1.1 + rnd(i) * 1.6) * out3(clamp(s / .8)); b.position.set(.75 + Math.cos(a) * r, 3.7 + rnd(i + 3) * 1.8 * out3(clamp(s / .9)) - s * s * .25, -5.6 + Math.sin(a) * r); }); }
  // lendemain
  const e = inOut(seg(t, 11.7, .8)); cle.color.set('#ffd2a0').lerp(new THREE.Color('#fff1da'), e); cle.position.set(lerp(-7, -5, e), 15, lerp(8, Z + 7, e)); cle.target.position.set(0, 0, lerp(-2, Z, e));
  const s = seg(t, T.scan, 1.15), pr = inOut(s) , f = Math.min(seg(t, T.scan - .12, .15), 1 - seg(t, T.scan + 1.12, .2)), r = inOutQ(seg(t, 13.75, .75)), zL = lerp(Z - 2.2, Z + 2.3, pr);
  const ar = back(seg(t, 11.95, .6), 1.1); hero.visible = t > 11.5; const px = lerp(6, 0, ar), py = lerp(3.0, 3.3, r) + Math.sin(t * 2) * .04, pz = lerp(lerp(Z - .5, Z + .7, pr), Z, r); hero.position.set(px, py, pz); hero.rotation.set(lerp(-1.02, 0, r), lerp(0, Math.PI * 0, r), lerp((1 - ar) * -.8, 0, r) + amorti(t, 14.5, 2, 5) * .05);
  laser.visible = nappe.visible = f > .01; laser.position.set(0, .3, zL); laser.material.opacity = f; const Hn = py - .3; nappe.scale.set(3.9, Hn, 1); nappe.position.set(0, .3 + Hn / 2, (zL + pz) / 2); nappe.rotation.x = Math.atan2(pz - zL, Hn); nappe.material.uniforms.f.value = f; lv.intensity = 8 * f; lv.position.set(0, 1.0, zL);
  dessineApp(t);
}

// ---- 2D : sous-titres et carte de fin ----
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
S.lance({ duree: T.fin, monde: { R: monde.R, frame: (t, f, N) => monde.frame(t, f, N, update) }, dessus: { couvre: t => t > T.logo + .16, dessine(g, t) { S.sousTitres(g, t, sous); fin(g, t); } } });
window.pret = true;
