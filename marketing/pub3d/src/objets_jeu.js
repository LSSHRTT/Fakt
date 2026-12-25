// Le plateau télé du 2 janvier : le minuteur animateur, la Flemme et son fauteuil, le chrono, les trois lampes, l'enseigne, les rideaux, le public et la coupe.
import * as S from './studio.js';
import { galet, yeux, bouche, phys } from './objets_rue.js';
import { poils, pelage } from './objets_cabinet.js';
import { gant } from './objets_tiroir.js';
const { THREE, rnd, ombre, toile, rr, lerp, clamp } = S, V = (x, y, z) => new THREE.Vector3(x, y, z), M = (g, m, x = 0, y = 0, z = 0) => { const o = new THREE.Mesh(g, m); o.position.set(x, y, z); return o; }, nom = (o, n) => { o.name = n; return o; };
const Y = V(0, 1, 0), FIN = [44, 30], email = (c, r = .18) => phys({ color: c, roughness: r, clearcoat: 1, clearcoatRoughness: .04, envMapIntensity: 1.1 });
const chrome = phys({ color: '#e6e9ee', metalness: 1, roughness: .14, envMapIntensity: 1.2 }), or = phys({ color: '#e9b03a', metalness: 1, roughness: .22, envMapIntensity: 1.3 }), noir = email('#17181d', .3);
const membre = (r, m) => M(galet(r, 1, r, 2.6, null, FIN), m), tend = (m, p, d) => { const e = d.clone().sub(p), l = e.length(); m.position.copy(p).addScaledVector(e, .5); m.quaternion.setFromUnitVectors(Y, e.normalize()); m.scale.set(1, l / 1.86, 1); return e; };
const fourrure = (g, p) => { const f = pelage(g, p); f.children[1].name = 'fourrure'; return f; };

// ---------- le minuteur, animateur du jeu ----------
export function minuteur() {
  const G = new THREE.Group(), C = new THREE.Group(); G.add(C); const yc = 2.02, R = 1.3, rouge = email('#ee2f36'), creme = '#fff6df';
  C.add(M(galet(R + .13, R + .13, .72, 3.4, null, [96, 64]), rouge, 0, yc, -.46)); const jonc = new THREE.TorusGeometry(R + .01, .1, 24, 110); C.add(M(jonc, chrome, 0, yc, .4));
  // cadran bombé : graduations, chiffres et temps restant
  const cad = toile(1200, 1200, () => {}); let vu = -1; const cadran = min => { const k = Math.round(min * 20); if (k === vu) return; vu = k; const { g } = cad.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.fillStyle = creme; g.fillRect(0, 0, 1200, 1200); g.translate(600, 600);
    g.fillStyle = '#ff9d1e'; g.beginPath(); g.arc(0, 0, 560, -Math.PI / 2, -Math.PI / 2 + min / 60 * 2 * Math.PI); g.arc(0, 0, 392, -Math.PI / 2 + min / 60 * 2 * Math.PI, -Math.PI / 2, true); g.fill();
    for (let i = 0; i < 60; i++) { g.save(); g.rotate(i * Math.PI / 30); g.fillStyle = '#2a1a1c'; const f = i % 5 === 0; rr(g, f ? -8 : -4, -572, f ? 16 : 8, f ? 46 : 28, 4); g.fill(); g.restore(); }
    g.fillStyle = '#2a1a1c'; g.font = '800 104px Barlow'; g.textAlign = 'center'; g.textBaseline = 'middle'; for (let i = 0; i < 12; i++) { const a = i * Math.PI / 6; g.fillText(String(i * 5), Math.sin(a) * 466, -Math.cos(a) * 466 + 6); } cad.needsUpdate = true; };
  { const g2 = new THREE.RingGeometry(0.0001, R, 96, 14), p = g2.attributes.position; for (let i = 0; i < p.count; i++) { const r = Math.hypot(p.getX(i), p.getY(i)) / R; p.setZ(i, .2 * (1 - r * r)); } g2.computeVertexNormals(); C.add(M(g2, phys({ map: cad, roughness: .55, clearcoat: .12, clearcoatRoughness: .3, specularIntensity: .4 }), 0, yc, .38)); }
  const y = yeux(.33, .44, '#2f6fd0', '#ffe2b0', { cils: '#3a1518' }); y.position.set(0, yc + .2, .52); C.add(y); const bo = bouche(1.0); bo.position.set(0, yc - .5, .615); bo.rotation.x = .1; C.add(bo); for (const s of [-1, 1]) { const j = M(galet(.17, .11, .03, 2.2, null, FIN), phys({ color: '#ff7a6b', roughness: .6, transparent: true, opacity: .55 }), s * .86, yc - .18, .5); j.rotation.y = s * .2; C.add(j); }
  // deux cloches, le marteau, la poignée
  const cloches = [-1, 1].map(s => { const B = new THREE.Group(), g = new THREE.SphereGeometry(.5, 48, 24, 0, Math.PI * 2, 0, Math.PI / 2); g.scale(1, .86, 1); const m = or.clone(); m.side = THREE.DoubleSide; const bord = new THREE.TorusGeometry(.5, .045, 14, 60); bord.rotateX(Math.PI / 2); const b = new THREE.Group(); b.add(M(g, m), M(bord, or), M(new THREE.SphereGeometry(.09, 24, 16), or, 0, .46, 0)); b.position.y = .24; B.add(M(new THREE.CylinderGeometry(.06, .06, .4, 20), chrome, 0, .1, 0), b); B.position.set(s * .8, yc + 1.12, -.15); B.rotation.z = -s * .55; C.add(B); return { B, b, s }; });
  const mart = new THREE.Group(); mart.add(M(new THREE.CylinderGeometry(.04, .04, .62, 16), chrome, 0, .3, 0)); { const c = new THREE.CylinderGeometry(.13, .13, .32, 28); c.rotateZ(Math.PI / 2); mart.add(M(c, rouge, 0, .64, 0)); } mart.position.set(0, yc + 1.32, -.15); C.add(mart);
  // nœud papillon à paillettes
  const bleu = phys({ color: '#2a56e8', roughness: .3, metalness: .35, clearcoat: 1 }), N = new THREE.Group(); for (const s of [-1, 1]) { const g = M(galet(.38, .27, .13, 3, p => { p.y *= .42 + .78 * Math.abs(p.x) / .38; return p; }), bleu, s * .35, 0, 0); g.rotation.z = s * .1; N.add(g); } N.add(M(galet(.13, .15, .14, 3), or)); N.position.set(0, yc - 1.36, .62); N.rotation.x = -.12; C.add(N);
  // jambes et souliers vernis, bras et gants, micro
  const jambes = [-1, 1].map(s => { const J = membre(.115, noir), P = new THREE.Group(); P.add(M(galet(.27, .2, .42, 2.8, p => { p.y *= p.z > 0 ? 1 - .3 * p.z / .42 : 1; return p; }, FIN), noir, 0, .19, .12), M(galet(.29, .05, .45, 3.4, null, FIN), phys({ color: '#fff6df', roughness: .5 }), 0, .05, .12)); C.add(J, P); return { J, P, s }; });
  const bras = [-1, 1].map(s => { const A = membre(.115, noir), B = new THREE.Group(), H = gant(s); H.scale.setScalar(1.72); B.add(H); C.add(A, B); return { A, B, s }; });
  const mic = new THREE.Group(); mic.add(M(new THREE.CylinderGeometry(.09, .065, .72, 28), noir, 0, -.3, 0), M(new THREE.SphereGeometry(.19, 32, 24), phys({ color: '#c9ced6', metalness: .9, roughness: .42 }), 0, .2, 0)); { const t = new THREE.TorusGeometry(.17, .03, 12, 40); t.rotateX(Math.PI / 2); mic.add(M(t, or, 0, .08, 0)); } bras[1].B.add(mic); mic.position.set(-.06, .28, .2); mic.rotation.set(.15, 0, .3);
  ombre(G); [y, bo].forEach(o => o.traverse(m => { m.castShadow = false; }));
  Object.assign(G.userData, { C, yeux: y, bouche: bo, cadran, mic, haut: yc + 2,
    sonne(k, t) { mart.rotation.z = k * .52 * Math.sin(t * 62); cloches.forEach(({ b, s }) => { b.rotation.z = k * .12 * Math.sin(t * 85 + s); b.position.y = .24 + k * .03 * Math.sin(t * 90 + s * 2); }); },
    main(i, p, rz = 0, rx = 0, ry = 0) { const o = bras[i], e = V(o.s * 1.3, yc - .12, -.1); tend(o.A, e, p); o.B.position.copy(p); o.B.rotation.set(rx, ry, rz); },
    pied(i, p, rx = 0) { const o = jambes[i]; o.P.position.copy(p); o.P.rotation.set(rx, o.s * .3, 0, 'YXZ'); tend(o.J, V(o.s * .5, yc - 1.25, 0), V(p.x, p.y + .3, p.z - .02)); } });
  cadran(10); G.userData.sonne(0, 0); G.userData.main(0, V(-1.9, 1.5, .5)); G.userData.main(1, V(1.9, 1.5, .5)); G.userData.pied(0, V(-.52, 0, .1)); G.userData.pied(1, V(.52, 0, .1)); return G;
}

// ---------- la Flemme : une grosse boule de poils avachie (assise en y = 0) ----------
export function flemme() {
  const G = new THREE.Group(), C = new THREE.Group(); G.add(C); const bleu = poils('#22b8c9', .2, 11), clair = '#d6f6f0', peau = phys({ color: clair, roughness: .85, sheen: 1, sheenColor: new THREE.Color('#ffffff') }), rose = phys({ color: '#ff7fae', roughness: .32, sheen: 1, clearcoat: .3 });
  const mou = p => { const k = clamp((1.25 - p.y) / 2.5); p.x *= .8 + .4 * k * k; p.z *= .86 + .26 * k; if (p.y < -1.06) p.y = -1.06 + (p.y + 1.06) * .25; return p; };
  const corps = fourrure(galet(1.42, 1.34, 1.12, 2.15, mou, [72, 48]), bleu); corps.position.y = 1.2; C.add(corps);
  const mus = nom(M(galet(.62, .4, .34, 2.4, null, FIN), peau, 0, 1.18, 1.02), 'duvet'); C.add(mus); C.add(M(galet(.17, .11, .1, 2.4, null, FIN), rose, 0, 1.44, 1.35));
  const y = yeux(.33, .42, '#8a5a2a', '#1aa3b4', { cils: '#083e47', mat: true }); y.position.set(0, 1.74, .97); y.rotation.x = -.12; C.add(y); const bo = bouche(.8); bo.position.set(0, 1.12, 1.385); bo.rotation.x = .08; C.add(bo);
  // masque de nuit relevé sur le front
  const masque = new THREE.Group(), tm = toile(1024, 420, (g, w, h) => { g.fillStyle = '#ff6fa6'; g.fillRect(0, 0, w, h); g.strokeStyle = '#fff'; g.lineWidth = 20; g.lineCap = 'round'; for (const x of [300, 724]) { g.beginPath(); g.arc(x, 150, 104, .25, Math.PI - .25); g.stroke(); for (let i = 0; i < 4; i++) { const a = .55 + i * .68; g.beginPath(); g.moveTo(x + Math.cos(a) * 112, 150 + Math.sin(a) * 112); g.lineTo(x + Math.cos(a) * 156, 150 + Math.sin(a) * 156); g.stroke(); } } });
  { const g = new THREE.PlaneGeometry(1.9, .74, 48, 20), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), yy = p.getY(i), u = x / .95, v = yy / .37, c = Math.max(0, 1 - Math.abs(u) ** 5) ** .2 || 0, ech = yy < 0 ? 1 - .5 * Math.exp(-((u / .2) ** 2)) * -v : 1; p.setXYZ(i, x * (1 - .06 * v * v), yy * (.35 + .65 * c) * ech, -.42 * u * u + .06 * (1 - v * v) * c); } g.computeVertexNormals(); const m = nom(M(g, phys({ map: tm, roughness: .3, sheen: 1, side: THREE.DoubleSide, clearcoat: .25 })), 'satin'); masque.add(m); }
  masque.position.set(0, 2.42, .84); masque.rotation.x = -.62; C.add(masque); { const t = new THREE.TorusGeometry(1, .045, 10, 90); t.scale(1.09, 1, .98); t.rotateX(Math.PI / 2); const e = M(t, rose, 0, 2.3, -.02); e.rotation.x = .16; C.add(e); }
  // houppe
  for (const [x, r, h] of [[-.12, -.35, .3], [.05, .1, .36], [.2, .5, .27]]) { const m = fourrure(galet(.09, h, .09, 2, null, [20, 16]), bleu); m.position.set(x, 2.55 + h * .6, -.1); m.rotation.z = -r; C.add(m); }
  // pantoufles lapin, au bout de petites pattes
  const pieds = [-1, 1].map(s => { const P = new THREE.Group(), J = fourrure(galet(.3, .3, .62, 2.3, null, [30, 22]), bleu); J.position.set(0, .3, -.35); P.add(J); const L = poils('#ffb3d2', .09, 22), sem = fourrure(galet(.44, .5, .34, 2.4, null, [36, 26]), L); sem.children[1].name = 'pelage'; sem.position.set(0, .42, .36); P.add(sem); for (const k of [-1, 1]) { const o = pelage(galet(.12, .36, .08, 2.2, null, [22, 16]), L); o.children[1].name = 'pelage'; o.position.set(k * .17, 1.05, .34); o.rotation.z = -k * .22; P.add(o); P.add(M(new THREE.SphereGeometry(.055, 18, 12), noir, k * .15, .55, .74)); } P.add(M(galet(.06, .045, .04, 2, null, [16, 12]), phys({ color: '#d8487d', roughness: .4 }), 0, .43, .8)); P.scale.setScalar(.72); C.add(P); return P; });
  // bras : une patte étirée entre l'épaule et la main
  const bras = [-1, 1].map(s => { const A = fourrure(galet(.27, 1, .27, 2.5, null, [28, 40]), bleu), H = fourrure(galet(.34, .32, .34, 2.2, null, [30, 22]), bleu); C.add(A, H); return { A, H, s }; });
  y.traverse(o => { if (o.isMesh) o.castShadow = false; }); bo.castShadow = false; mus.castShadow = true;
  Object.assign(G.userData, { C, corps, yeux: y, bouche: bo, masque, pieds,
    main(i, p, ep) { const o = bras[i], e = ep ?? V(o.s * 1.18, 1.35, .25), d = p.clone().sub(e), l = d.length(); o.A.position.copy(e).addScaledVector(d, .5); o.A.quaternion.setFromUnitVectors(Y, d.normalize()); o.A.scale.set(1, l / 1.72, 1); o.H.position.copy(p); } });
  G.userData.main(0, V(-1.5, .75, 1.0)); G.userData.main(1, V(1.5, .75, 1.0)); pieds[0].position.set(-.98, -.12, 1.5); pieds[1].position.set(.98, -.12, 1.5); pieds[0].rotation.set(-.18, -.22, .08); pieds[1].rotation.set(-.12, .26, -.1); return G;
}

// ---------- le fauteuil en velours capitonné ----------
export function fauteuil() {
  const G = new THREE.Group(), v = phys({ color: '#f2a413', roughness: .78, sheen: 1, sheenRoughness: .35, sheenColor: new THREE.Color('#ffe9a8') }), bois = email('#5a2a16', .3), ve = (g, x, y, z) => nom(M(g, v, x, y, z), 'velours');
  // dossier : bosses en losange, boutons dans les creux
  const L = 3.9, H = 3.5, nx = 4, ny = 3, bosse = (x, y) => { const a = x * nx, b = y * ny, d = Math.abs(Math.sin((a + b) * Math.PI / 2) * Math.sin((a - b) * Math.PI / 2)); return Math.pow(d, .45); }, bord = (x, y) => Math.pow(clamp(1 - Math.abs(x) ** 6) * clamp(1 - Math.abs(y) ** 8), .3), g = new THREE.PlaneGeometry(2, 2, 150, 130), p = g.attributes.position; const forme = (x, y) => { const larg = L / 2 * (1 + .05 * y), haut = H / 2 + .34 * (1 - x * x) * clamp(y); return [x * larg, y * haut, .1 + .34 * bosse(x, y) * bord(x, y) + .2 * bord(x, y) - .12 * y]; };
  for (let i = 0; i < p.count; i++) p.setXYZ(i, ...forme(p.getX(i), p.getY(i))); g.computeVertexNormals(); const D = new THREE.Group(); D.add(ve(g, 0, 0, 0), ve(galet(L / 2 + .16, H / 2 + .3, .42, 5, q => { q.y += .24 * (1 - (q.x / 2.1) ** 2) * clamp(q.y); return q; }, [80, 50]), 0, .04, -.26)); D.position.set(0, 2.75, -1.15); D.rotation.x = -.1; G.add(D);
  for (let i = -nx; i <= nx; i++) for (let j = -ny; j <= ny; j++) if ((i + j) % 2 === 0) { const x = i / nx, y = j / ny; if (Math.abs(x) > .9 || Math.abs(y) > .9) continue; const [a, b, c] = forme(x, y); D.add(M(galet(.09, .09, .05, 2.2, null, [20, 14]), or, a, b, c + .03)); }
  // assise, accoudoirs roulés, socle, clous dorés, pieds
  G.add(ve(galet(1.72, .42, 1.5, 4, q => { q.y += .1 * (1 - (q.x / 1.7) ** 2) * (q.y > 0 ? 1 : 0); return q; }, [70, 40]), 0, .98, .3), ve(galet(2.2, .42, 1.62, 6, null, [70, 40]), 0, .5, .12));
  for (const s of [-1, 1]) { G.add(ve(galet(.4, .72, 1.52, 4.5, null, [40, 40]), s * 1.95, 1.2, .2)); const r = galet(.47, .47, 1.62, 3.2, null, [44, 40]); G.add(ve(r, s * 2.02, 1.86, .22)); const c = new THREE.CylinderGeometry(.3, .3, .06, 40); c.rotateX(Math.PI / 2); G.add(M(c, or, s * 2.02, 1.86, 1.83)); for (let i = 0; i < 9; i++) G.add(M(new THREE.SphereGeometry(.05, 14, 10), or, s * 2.02, 1.3 - i * .14, 1.7)); for (const z of [-1.1, 1.3]) { const f = new THREE.CylinderGeometry(.15, .08, .34, 24); G.add(M(f, bois, s * 1.75, .02, z)); } }
  for (let i = 0; i < 17; i++) G.add(M(new THREE.SphereGeometry(.05, 14, 10), or, -1.52 + i * .19, .3, 1.7)); return ombre(G);
}

// ---------- affichage du chrono ----------
const SEG = { 0: 'abcdef', 1: 'bc', 2: 'abged', 3: 'abgcd', 4: 'fgbc', 5: 'afgcd', 6: 'afgedc', 7: 'abc', 8: 'abcdefg', 9: 'abcdfg', '-': 'g', ' ': '' };
export function chrono(l = 4.6) {
  const G = new THREE.Group(), h = l * .4, t = toile(1500, 600, () => {}); let vu = ''; const affiche = (s, coul = '#ff4a2a', deux = true) => { const c = Math.max(0, Math.round(s)), txt = String(Math.floor(c / 60)).padStart(2, '0') + String(c % 60).padStart(2, '0'), cle = txt + coul + deux; if (cle === vu) return; vu = cle; const { g } = t.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.shadowBlur = 0; g.fillStyle = '#0c0709'; g.fillRect(0, 0, 1500, 600);
    const chiffre = (x, d) => { const w = 210, H2 = 400, e = 50, y0 = 100, S7 = { a: [e * .6, 0, w - e * 1.2, e], d: [e * .6, H2 - e, w - e * 1.2, e], g: [e * .6, H2 / 2 - e / 2, w - e * 1.2, e], f: [0, e * .6, e, H2 / 2 - e], b: [w - e, e * .6, e, H2 / 2 - e], e: [0, H2 / 2 + e * .4, e, H2 / 2 - e], c: [w - e, H2 / 2 + e * .4, e, H2 / 2 - e] }; for (const k in S7) { const on = SEG[d].includes(k), [a, b, c2, d2] = S7[k]; g.fillStyle = on ? coul : 'rgba(255,120,90,.07)'; g.shadowColor = coul; g.shadowBlur = on ? 46 : 0; rr(g, x + a, y0 + b, c2, d2, 20); g.fill(); } g.shadowBlur = 0; };
    [120, 400, 830, 1110].forEach((x, i) => chiffre(x + (i > 1 ? 40 : 10), txt[i])); g.fillStyle = deux ? coul : 'rgba(255,120,90,.07)'; g.shadowColor = coul; g.shadowBlur = deux ? 40 : 0; for (const y of [215, 385]) { g.beginPath(); g.arc(752, y, 33, 0, 7); g.fill(); } g.shadowBlur = 0; t.needsUpdate = true; };
  const cadre = M(galet(l / 2 + .28, h / 2 + .28, .3, 9, null, [90, 50]), email('#3a1470', .3), 0, 0, -.2); G.add(cadre, nom(M(new THREE.PlaneGeometry(l, h), phys({ map: t, roughness: .5, specularIntensity: .25, emissive: '#ffffff', emissiveMap: t, emissiveIntensity: 1.1 }), 0, 0, .115), 'led')); G.userData = { affiche, l, h }; affiche(600); return ombre(G, true, false);
}

// ---------- ampoules : place(i) → [x, y, z] ----------
export function ampoules(n, place, r = .1) {
  const G = new THREE.Group(), on = nom(new THREE.Group(), 'x'), L = []; void on; const mA = new THREE.MeshStandardMaterial({ color: '#fff1c4', emissive: '#ffc65a', emissiveIntensity: 2.4, roughness: .3 }), mB = new THREE.MeshStandardMaterial({ color: '#c99a4a', emissive: '#ff9a2a', emissiveIntensity: .5, roughness: .3 }), g = new THREE.SphereGeometry(r, 20, 14), c = new THREE.CylinderGeometry(r * 1.25, r * 1.25, r * .5, 20); c.rotateX(Math.PI / 2);
  for (let i = 0; i < n; i++) { const [x, y, z] = place(i), m = nom(M(g, mA, x, y, z), 'ampoule'); G.add(m, M(c, or, x, y, z - r * .8)); L.push(m); } G.userData = { /** chenillard : une ampoule sur trois plus sombre */ court(k) { L.forEach((m, i) => { m.material = ((i + k) % 3 + 3) % 3 === 0 ? mB : mA; }); } }; return G;
}
const contour = (l, h, pas) => { const P = [], nx = Math.round(l / pas), ny = Math.round(h / pas); for (let i = 0; i < nx; i++) P.push([-l / 2 + l * i / nx, h / 2]); for (let i = 0; i < ny; i++) P.push([l / 2, h / 2 - h * i / ny]); for (let i = 0; i < nx; i++) P.push([l / 2 - l * i / nx, -h / 2]); for (let i = 0; i < ny; i++) P.push([-l / 2, -h / 2 + h * i / ny]); return P; };

/** L'enseigne « LE DÉFI / 10 MINUTES », entourée d'ampoules. */
export function enseigne() {
  const G = new THREE.Group(), l = 6.3, h = 2.9; G.add(M(galet(l / 2 + .1, h / 2 + .1, .34, 8, null, [90, 50]), email('#d3203a', .3), 0, 0, -.32), M(galet(l / 2 - .34, h / 2 - .34, .12, 9, null, [90, 50]), phys({ color: '#22094a', roughness: .75 }), 0, 0, .02)); const P = contour(l - .32, h - .32, .36), A = ampoules(P.length, i => [P[i][0], P[i][1], .1], .085); G.add(A);
  const m1 = S.mot('LE DÉFI', 1.0, { verni: true, large: 3.3, lueur: .8, prof: .22, tranche: '#b4530a' }), m2 = S.mot('10 MINUTES', 1.0, { verni: true, large: 4.7, lueur: .7, prof: .2, face: '#ffffff', tranche: '#7b3df0' }); m1.position.set(0, .12, .14); m2.position.set(0, -.98, .14); m1.name = m2.name = 'lettre'; G.add(m1, m2); G.userData = { ampoules: A.userData, m1, m2 }; return ombre(G, true, false);
}

// ---------- les trois lampes : forfait, box, électricité ----------
const ICO = [g => { rr(g, -62, -108, 124, 216, 28); g.lineWidth = 22; g.stroke(); g.beginPath(); g.moveTo(-18, 74); g.lineTo(18, 74); g.stroke(); }, g => { g.lineWidth = 24; for (const r of [130, 82]) { g.beginPath(); g.arc(0, 70, r, -Math.PI * .78, -Math.PI * .22); g.stroke(); } g.beginPath(); g.arc(0, 66, 22, 0, 7); g.fill(); }, g => { g.beginPath(); g.moveTo(26, -124); g.lineTo(-78, 20); g.lineTo(-8, 20); g.lineTo(-26, 124); g.lineTo(78, -24); g.lineTo(8, -24); g.closePath(); g.fill(); }];
export function lampes(ecart = 1.62, r = .62) {
  const G = new THREE.Group(), L = ICO.map((ico, i) => { const B = new THREE.Group(), t = toile(400, 400, () => {}); let vu = -1; const m = phys({ map: t, roughness: .3, clearcoat: 1, emissive: '#ffffff', emissiveMap: t, emissiveIntensity: .25 }), etat = k => { const q = Math.round(k * 10); if (q === vu) return; vu = q; const { g } = t.userData, on = k > .5; g.setTransform(1, 0, 0, 1, 0, 0); const d = g.createRadialGradient(170, 150, 20, 200, 200, 210); d.addColorStop(0, on ? '#7dffb8' : '#6b5a92'); d.addColorStop(1, on ? '#0fae5c' : '#2c1d4d'); g.fillStyle = d; g.fillRect(0, 0, 400, 400); g.translate(200, 200); g.strokeStyle = g.fillStyle = on ? '#ffffff' : 'rgba(235,225,255,.62)'; g.lineCap = g.lineJoin = 'round'; if (on) { g.lineWidth = 46; g.beginPath(); g.moveTo(-92, 6); g.lineTo(-26, 72); g.lineTo(98, -70); g.stroke(); } else ico(g); m.emissiveIntensity = .22 + 1.1 * k; t.needsUpdate = true; }; const dg = new THREE.RingGeometry(.0001, r, 72, 10), p = dg.attributes.position; for (let j = 0; j < p.count; j++) p.setZ(j, .16 * (1 - (Math.hypot(p.getX(j), p.getY(j)) / r) ** 2)); dg.computeVertexNormals(); const a = new THREE.TorusGeometry(r + .05, .1, 20, 80); B.add(nom(M(dg, m), 'led'), M(a, or), M(galet(r + .1, r + .1, .2, 6, null, [60, 30]), email('#3a1470', .3), 0, 0, -.2)); B.position.x = (i - 1) * ecart; G.add(B); etat(0); return { B, etat }; }); G.userData = { L }; return ombre(G, true, false);
}

// ---------- le plateau : rideaux, sol brillant, podium, ampoules ----------
export function plateau(scene) {
  const G = new THREE.Group(), prune = '#5b18b0', vel = phys({ color: prune, roughness: .8, sheen: 1, sheenRoughness: .4, sheenColor: new THREE.Color('#c79bff'), side: THREE.DoubleSide });
  const pli = (l, h, n, prof, graine, serre = 0) => { const g = new THREE.PlaneGeometry(l, h, n * 14, 26), p = g.attributes.position; for (let i = 0; i < p.count; i++) { const x = p.getX(i), y = p.getY(i), u = x / l + .5, v = .5 - y / h, k = u * n * Math.PI * 2 + Math.sin(u * 23 + graine) * .8; p.setXYZ(i, x + Math.sin(k * .5 + graine) * .05 + serre * Math.sin(v * Math.PI) * (u - .5), y, prof * (Math.sin(k) * .7 + .3 * Math.sin(k * 2 + 1)) * (.55 + .45 * v)); } g.computeVertexNormals(); return g; };
  // fond en arc et deux pans devant
  for (let i = -2; i <= 2; i++) { const a = i * .36, m = nom(M(pli(6.6, 17, 9, .34, i * 3.1), vel), 'rideau'); m.position.set(Math.sin(a) * 15.5, 7.9, 9.4 - Math.cos(a) * 15.8); m.rotation.y = -a; G.add(m); }
  const vel2 = vel.clone(); vel2.color.set('#c01f4e'); vel2.sheenColor.set('#ff9ab8'); for (const s of [-1, 1]) { const m = nom(M(pli(3.4, 17, 7, .3, s * 2, -1.2), vel2), 'rideau'); m.position.set(s * 6.1, 7.9, -3.3); m.rotation.y = -s * .3; G.add(m); const e = new THREE.TorusGeometry(.72, .1, 14, 50); e.rotateX(Math.PI / 2); G.add(M(e, or, s * 6.3, 5.2, -3.2)); }
  // sol : grands rayons brillants
  const sol = toile(2048, 2048, (g, w) => { g.fillStyle = '#2a0d57'; g.fillRect(0, 0, w, w); g.translate(w / 2, w / 2); for (let i = 0; i < 20; i++) { g.fillStyle = i % 2 ? '#3d1580' : '#22094a'; g.beginPath(); g.moveTo(0, 0); g.arc(0, 0, w, i * Math.PI / 10, (i + 1) * Math.PI / 10); g.fill(); } }); const s1 = nom(M(new THREE.CircleGeometry(16, 96), phys({ map: sol, roughness: .16, clearcoat: 1, clearcoatRoughness: .05 })), 'sol'); s1.rotation.x = -Math.PI / 2; G.add(s1);
  const RP = 4.7, HP = .42, pod = new THREE.CylinderGeometry(RP, RP + .06, HP, 120), dessus = toile(2048, 2048, (g, w) => { g.fillStyle = '#ffb21c'; g.fillRect(0, 0, w, w); g.translate(w / 2, w / 2); for (let i = 0; i < 24; i++) { g.fillStyle = i % 2 ? '#ff8a1c' : '#ffc53a'; g.beginPath(); g.moveTo(0, 0); g.arc(0, 0, w, i * Math.PI / 12, (i + 1) * Math.PI / 12); g.fill(); } g.lineWidth = 26; g.strokeStyle = '#fff3cf'; g.beginPath(); g.arc(0, 0, 940, 0, 7); g.stroke(); }), D2 = M(new THREE.CircleGeometry(RP, 120), phys({ map: dessus, roughness: .28, clearcoat: 1, clearcoatRoughness: .06 }), 0, HP + .002, 0); D2.rotation.x = -Math.PI / 2; const PO = nom(new THREE.Group(), 'podium'); PO.add(M(pod, email('#d3203a', .3), 0, HP / 2, 0), D2); for (const yy of [.03, HP - .02]) { const j = new THREE.TorusGeometry(RP + .05, .05, 12, 160); j.rotateX(Math.PI / 2); PO.add(M(j, or, 0, yy, 0)); } G.add(PO);
  const n = 48, A = ampoules(n, i => { const a = Math.PI * (i + .5) / n; return [Math.cos(a) * (RP + .1), HP / 2, Math.sin(a) * (RP + .1)]; }, .085); G.add(A);
  ombre(G); scene.add(G); G.userData = { ampoules: A.userData, HP }; return G;
}

// ---------- le public, vu de dos ----------
export function spectateur(coul, genre, graine = 1) {
  const G = new THREE.Group(), p = poils(coul, .1, 18), f = g => { const o = pelage(g, p); o.children[1].name = 'pelage'; return o; }; G.add(f(galet(.78, .74, .7, 2.3, null, [40, 28]))); G.children[0].position.y = 1.25; const c = f(galet(.9, .9, .72, 2.3, null, [40, 28])); c.position.y = .1; G.add(c);
  for (const s of [-1, 1]) { const o = genre === 'lapin' ? f(galet(.17, .62, .11, 2.3, null, [24, 18])) : genre === 'chat' ? f(galet(.27, .34, .13, 1.5, null, [24, 18])) : f(galet(.28, .28, .14, 2.2, null, [24, 18])); o.position.set(s * (genre === 'lapin' ? .3 : .55), genre === 'lapin' ? 2.4 : 1.95, 0); o.rotation.z = -s * (genre === 'lapin' ? .14 : .3) + (rnd(graine) - .5) * .1; G.add(o); }
  const bras = [-1, 1].map(s => { const b = f(galet(.2, .5, .2, 2.3, null, [22, 18])); b.position.set(s * .82, .85, -.25); G.add(b); return { b, s }; }); G.userData = { /** applaudit : les bras montent */ bravo(k, t) { bras.forEach(({ b, s }) => { b.position.set(s * lerp(.86, .7, k), lerp(.5, 1.62, k) + k * .12 * Math.sin(t * 16 + graine * 3 + s), -.3); b.rotation.set(-.3 * k, 0, s * lerp(-.3, .35, k) + k * .28 * Math.sin(t * 16 + graine * 3)); }); } }; G.userData.bravo(0, 0); return G;
}

// ---------- la coupe ----------
export function coupe() {
  const G = new THREE.Group(), prof = [[0, 0], [.62, 0], [.66, .1], [.5, .2], [.2, .3], [.13, .5], [.15, .72], [.34, .86], [.66, 1.12], [.82, 1.5], [.86, 1.95], [.92, 2.02], [.86, 2.06], [.78, 1.95], [.72, 1.5], [.5, 1.15], [0, 1.0]].map(([x, y]) => new THREE.Vector2(x, y)); const m = or.clone(); m.side = THREE.DoubleSide; G.add(M(new THREE.LatheGeometry(prof, 90), m)); for (const s of [-1, 1]) { const c = new THREE.CatmullRomCurve3([V(s * .8, 1.82, 0), V(s * 1.28, 1.8, 0), V(s * 1.3, 1.3, 0), V(s * .92, 1.08, 0), V(s * .55, 1.12, 0)]); G.add(M(new THREE.TubeGeometry(c, 50, .075, 16), or)); }
  const s = new THREE.Shape(); for (let i = 0; i < 10; i++) { const a = i * Math.PI / 5 + Math.PI / 2, q = i % 2 ? .17 : .38; i ? s.lineTo(Math.cos(a) * q, Math.sin(a) * q) : s.moveTo(Math.cos(a) * q, Math.sin(a) * q); } s.closePath(); const g = new THREE.ExtrudeGeometry(s, { depth: .07, bevelEnabled: true, bevelThickness: .03, bevelSize: .03, bevelSegments: 4 }); const e = M(g, email('#e5243f', .25), 0, 1.58, .8); e.rotation.x = -.12; G.add(e); return ombre(G);
}

/** Télécommande tenue par la Flemme. */
export function telecommande() { const G = new THREE.Group(); G.add(M(galet(.2, .08, .52, 5, null, FIN), noir)); for (let i = 0; i < 9; i++) G.add(M(galet(.035, .03, .035, 2.4, null, [14, 10]), i === 0 ? email('#ff3d4a', .3) : phys({ color: '#d8dbe2', roughness: .5 }), (i % 3 - 1) * .1, .08, -.34 + Math.floor(i / 3) * .16)); return ombre(G); }

/** Grande coche verte en relief, posée sur la facture. */
export function coche(k = 1) { const s = new THREE.Shape([[-.62, .06], [-.4, .28], [-.14, .02], [.46, .66], [.68, .44], [-.14, -.42]].map(([x, y]) => new THREE.Vector2(x * k, y * k))); const g = new THREE.ExtrudeGeometry(s, { depth: .16 * k, bevelEnabled: true, bevelThickness: .05 * k, bevelSize: .05 * k, bevelSegments: 5 }), m = nom(M(g, new THREE.MeshPhysicalMaterial({ color: '#2bff97', roughness: .26, clearcoat: 1, emissive: '#2bff97', emissiveIntensity: .3 })), 'mot'); return ombre(new THREE.Group().add(m)); }

/** Rayon de projecteur (aperçu seulement ; Blender refait le sien d'après studio3d.rayons). */
export function rayon(coul, l, r0, r1) { const g = new THREE.CylinderGeometry(r0, r1, l, 48, 1, true); g.translate(0, -l / 2, 0); const m = new THREE.Mesh(g, new THREE.ShaderMaterial({ transparent: true, depthWrite: false, side: THREE.DoubleSide, blending: THREE.AdditiveBlending, uniforms: { c: { value: new THREE.Color(coul) }, f: { value: 1 } }, vertexShader: 'varying vec2 v;varying vec3 n,e;void main(){v=uv;vec4 p=modelViewMatrix*vec4(position,1.);n=normalize(normalMatrix*normal);e=normalize(-p.xyz);gl_Position=projectionMatrix*p;}', fragmentShader: 'varying vec2 v;varying vec3 n,e;uniform vec3 c;uniform float f;void main(){float k=pow(abs(dot(normalize(n),normalize(e))),2.2)*pow(v.y,1.4);gl_FragColor=vec4(c*k*.34*f,1.);}' })); const G = new THREE.Group(); G.add(m); G.userData = { vers(p, q, f) { G.position.copy(p); G.quaternion.setFromUnitVectors(V(0, -1, 0), q.clone().sub(p).normalize()); m.material.uniforms.f.value = f; G.visible = f > .01; } }; return G; }
