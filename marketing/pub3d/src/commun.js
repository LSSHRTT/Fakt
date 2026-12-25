// Ce qui revient dans chaque film : l'écran de l'iPhone pendant le scan, le laser vert, la feuille de papier et la carte de fin.
import * as S from './studio.js';
import * as O from './objets.js';
const { THREE, W, H, seg, out3, back, inOut, rnd, toile, rr, JAUNE, VERT } = S;

export function feuille(image, LF) { const HF = LF * 1.39, t = toile(1000, 1390, g => g.drawImage(image, 0, 0, 1000, 1390)), gp = new THREE.PlaneGeometry(LF, HF, 24, 50), pp = gp.attributes.position; for (let i = 0; i < pp.count; i++) { const x = pp.getX(i), y = pp.getY(i); pp.setZ(i, .06 * (x / 1.1) ** 2 + .03 * Math.sin(y * 2.3 + x) + .2 * Math.max(0, (-y - HF * .33) / .53) ** 2); } gp.computeVertexNormals(); const m = S.ombre(new THREE.Mesh(gp, new THREE.MeshPhysicalMaterial({ map: t, roughness: .82, side: THREE.DoubleSide }))); m.userData = { papier: t, LF, HF }; return m; }

/** Laser : passe(t, t0, feuille) balaie la feuille de haut en bas en une seconde. */
export function laserVert(scene, LF) {
  const l = new THREE.Mesh(new THREE.PlaneGeometry(LF + .35, .07), new THREE.MeshBasicMaterial({ color: new THREE.Color(VERT).multiplyScalar(3), transparent: true, blending: THREE.AdditiveBlending, depthWrite: false })), v = new THREE.Mesh(new THREE.PlaneGeometry(LF, 1), new THREE.ShaderMaterial({ transparent: true, depthWrite: false, blending: THREE.AdditiveBlending, uniforms: { f: { value: 1 } }, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=projectionMatrix*modelViewMatrix*vec4(position,1.);}', fragmentShader: 'varying vec2 v;uniform float f;void main(){gl_FragColor=vec4(vec3(.05,1.,.45)*pow(1.-v.y,1.6)*.26*f,1.);}' })), p = new THREE.PointLight(VERT, 0, 8, 1.7); l.name = 'laser'; v.name = 'voileLaser'; scene.add(l, v, p);
  return (t, t0, f, duree = 1) => { const pr = inOut(seg(t, t0, duree)), fo = Math.min(seg(t, t0 - .1, .14), 1 - seg(t, t0 + duree - .02, .18)), { HF } = f.userData, y = f.position.y + HF / 2 - pr * HF, ry = f.rotation.y; l.visible = v.visible = fo > .01; l.position.set(f.position.x, y, f.position.z + .2); l.rotation.y = v.rotation.y = ry; l.material.opacity = fo; v.scale.y = .9; v.position.set(f.position.x, y + .45, f.position.z + .16); v.material.uniforms.f.value = fo; p.intensity = 3.2 * fo; p.position.set(f.position.x, y, f.position.z + .8); };
}

/** Écran de l'app : appareil photo jusqu'au clic, puis les écrans [[début, image], …]. */
export function ecranApp({ papier, fond = '#6b4526', heure = '08:05', titre = 'Cadre ta facture', laser, clic, duree = 1, etapes }) {
  const e = toile(786, 1704, () => {}); let vu = -1; e.userData.dessine = t => {
    if (t === vu) return; vu = t; const { g } = e.userData; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1;
    if (t < clic + .15) {
      const p = inOut(seg(t, laser, duree)); g.fillStyle = fond; g.fillRect(0, 0, 786, 1704); g.save(); g.translate(393, 880 - p * 40); g.rotate(.04 - p * .035); g.shadowColor = 'rgba(0,0,0,.45)'; g.shadowBlur = 40; g.drawImage(papier.userData.c, -310, -431, 620, 862); g.restore();
      let d = g.createLinearGradient(0, 0, 0, 300); d.addColorStop(0, 'rgba(0,0,0,.9)'); d.addColorStop(1, 'rgba(0,0,0,0)'); g.fillStyle = d; g.fillRect(0, 0, 786, 300); d = g.createLinearGradient(0, 1340, 0, 1704); d.addColorStop(0, 'rgba(0,0,0,0)'); d.addColorStop(1, 'rgba(0,0,0,.8)'); g.fillStyle = d; g.fillRect(0, 1340, 786, 364);
      g.strokeStyle = VERT; g.lineWidth = 11; g.lineCap = 'round'; g.lineJoin = 'round'; for (const [x, y, a, b] of [[60, 370, 1, 1], [726, 370, -1, 1], [60, 1300, 1, -1], [726, 1300, -1, -1]]) { g.beginPath(); g.moveTo(x, y + b * 78); g.lineTo(x, y + b * 22); g.quadraticCurveTo(x, y, x + a * 22, y); g.lineTo(x + a * 78, y); g.stroke(); }
      g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = '#fff'; g.font = '700 40px Inter'; g.fillText(titre, 393, 190); g.lineWidth = 8; g.strokeStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 66, 0, 7); g.stroke(); g.fillStyle = '#fff'; g.beginPath(); g.arc(393, 1530, 52, 0, 7); g.fill(); if (t > clic) { g.fillStyle = `rgba(255,255,255,${.7 + .3 * seg(t, clic, .15)})`; g.fillRect(0, 0, 786, 1704); }
    } else { let im = etapes[0][1]; for (const [d, i] of etapes) if (t >= d) im = i; g.drawImage(im, 0, 0, 786, 1704); const fl = 1 - seg(t, clic + .15, .2); if (fl > 0) { g.fillStyle = `rgba(255,255,255,${fl})`; g.fillRect(0, 0, 786, 1704); } }
    O.barreIOS(g, heure); O.indicateur(g); e.needsUpdate = true;
  }; return e;
}

/** Pastille « Exemple de résultat » entre a et b. */
export function pastille(g, t, a, b, texte = 'Exemple de résultat') { if (t <= a || t >= b) return; g.save(); g.globalAlpha = seg(t, a, .15) * (1 - seg(t, b - .3, .15)); g.font = '500 34px Inter'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillStyle = 'rgba(4,16,11,.96)'; rr(g, W / 2 - 190, 1452, 380, 62, 31); g.fill(); g.fillStyle = '#fff'; g.fillText(texte, W / 2, 1484); g.restore(); }

/** Carte de fin : fond vert, logo, phrase jaune, App Store. pluie = (g, i, rayon) dessine ce qui tombe (pièces par défaut). */
export function carteFin(phrase, tLogo, tTitre, pluie) {
  const conf = Array.from({ length: 46 }, (_, i) => [rnd(i) * W, rnd(i + 200) * H, 16 + rnd(i + 400) * 20, 210 + rnd(i + 600) * 260]);
  const piece = (g, i, r) => { g.fillStyle = '#e9b83c'; g.beginPath(); g.arc(0, 0, r, 0, 7); g.fill(); g.lineWidth = r * .14; g.strokeStyle = '#ffe9a3'; g.beginPath(); g.arc(0, 0, r * .78, 0, 7); g.stroke(); g.fillStyle = '#9a6212'; g.font = `800 ${r * 1.25}px Barlow`; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('€', 0, r * .08); };
  return (g, t) => {
    const a = seg(t, tLogo - .02, .16); if (a <= 0) return; g.save(); g.globalAlpha = a; const d = g.createRadialGradient(W / 2, 800, 60, W / 2, 900, 1250); d.addColorStop(0, '#0f6a43'); d.addColorStop(.45, '#063b25'); d.addColorStop(1, '#010b07'); g.fillStyle = d; g.fillRect(0, 0, W, H);
    for (const [i, [x, y, r, v]] of conf.entries()) { g.save(); g.globalAlpha = a * .5; g.translate(x, (y + (t - tLogo) * v) % (H + 80) - 40); g.rotate(i); g.scale(1, Math.max(.12, Math.abs(Math.cos(t * 4 + i)))); (pluie ?? piece)(g, i, r); g.restore(); }
    const z = back(seg(t, tLogo + .04, .42), 2.1), C = 300; g.globalAlpha = Math.min(1, z * 1.2) * a; g.save(); g.translate(W / 2, 640); g.scale(z, z); g.rotate((1 - z) * -.25); g.shadowColor = 'rgba(25,255,140,.55)'; g.shadowBlur = 90; g.fillStyle = '#04130c'; rr(g, -C / 2, -C / 2, C, C, 68); g.fill(); g.shadowBlur = 0; g.save(); rr(g, -C / 2, -C / 2, C, C, 68); g.clip(); g.drawImage(S.getIcone(), -C / 2, -C / 2, C, C); g.restore(); g.lineWidth = 7; g.strokeStyle = JAUNE; rr(g, -C / 2, -C / 2, C, C, 68); g.stroke(); g.restore();
    g.font = '700 156px Inter'; g.textBaseline = 'alphabetic'; g.textAlign = 'left'; const nom = 'MyFakt', LL = [...nom].map(c => g.measureText(c).width - 3), tot = LL.reduce((x, y) => x + y, 0); let x = (W - tot) / 2;
    [...nom].forEach((c, i) => { const u = seg(t, tLogo + .16 + i * .035, .34); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = i < 2 ? '#fff' : S.VERT_APP; g.fillText(c, x, 990 + (1 - back(u, 1.8)) * 90); x += LL[i]; });
    g.textAlign = 'center'; g.font = '800 118px Barlow'; let l2 = [...phrase].map(c => g.measureText(c).width + 1), tt = l2.reduce((p, q) => p + q, 0); if (tt > W - 130) { const k = (W - 130) / tt; g.font = `800 ${118 * k}px Barlow`; l2 = [...phrase].map(c => g.measureText(c).width + 1); tt = l2.reduce((p, q) => p + q, 0); } let xx = (W - tt) / 2;
    [...phrase].forEach((c, i) => { const u = seg(t, tTitre + i * .024, .3); g.globalAlpha = a * Math.min(1, u * 2); g.fillStyle = JAUNE; g.shadowColor = 'rgba(255,190,30,.45)'; g.shadowBlur = 26; g.fillText(c, xx + l2[i] / 2, 1180 - (1 - back(u, 2.4)) * 70); g.shadowBlur = 0; xx += l2[i]; });
    const b = out3(seg(t, tTitre + .55, .4)); g.globalAlpha = a * b; g.font = '700 44px Inter'; g.fillStyle = '#eafff4'; g.fillText("Gratuit sur l'App Store", W / 2, 1300 + (1 - b) * 24); g.font = '500 36px Inter'; g.fillStyle = 'rgba(234,255,244,.72)'; g.fillText('3 scans offerts chaque mois', W / 2, 1362 + (1 - b) * 24); g.restore();
  };
}
