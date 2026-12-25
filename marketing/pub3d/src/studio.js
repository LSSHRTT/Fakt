// Studio 3D des pubs MyFakt : objets, lumière, textes, caméra, sous-titres et rendu image par image.
// Chaque film (films/*.js) construit sa scène avec ces briques et fournit update(t).
import * as THREE from 'three';
import { TTFLoader } from 'three/examples/jsm/loaders/TTFLoader.js';
import { Font } from 'three/examples/jsm/loaders/FontLoader.js';
import { TextGeometry } from 'three/examples/jsm/geometries/TextGeometry.js';
import { RoundedBoxGeometry } from 'three/examples/jsm/geometries/RoundedBoxGeometry.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import barlow from '@expo-google-fonts/barlow-condensed/800ExtraBold/BarlowCondensed_800ExtraBold.ttf';
import barlowBold from '@expo-google-fonts/barlow-condensed/700Bold/BarlowCondensed_700Bold.ttf';
import inter from '@expo-google-fonts/inter/700Bold/Inter_700Bold.ttf';
import inter5 from '@expo-google-fonts/inter/500Medium/Inter_500Medium.ttf';
import iconPng from '../../../app/assets/icon/app_icon.png';

export { THREE };
export const W = 1080, H = 1920;
export const JAUNE = '#ffd92e', VERT = '#19ff8c', VERT_APP = '#23d57e';

// ---------- petites maths déterministes ----------
export const clamp = (x, a = 0, b = 1) => Math.min(b, Math.max(a, x));
export const lerp = (a, b, u) => a + (b - a) * u;
export const seg = (t, a, d) => clamp((t - a) / d);
export const out3 = u => 1 - (1 - u) ** 3;
export const outExpo = u => (u >= 1 ? 1 : 1 - 2 ** (-10 * u));
export const inOut = u => (u < .5 ? 4 * u * u * u : 1 - (-2 * u + 2) ** 3 / 2);
export const inOutQ = u => (u < .5 ? 16 * u ** 5 : 1 - (-2 * u + 2) ** 5 / 2);
export const back = (u, s = 1.9) => 1 + (s + 1) * (u - 1) ** 3 + s * (u - 1) ** 2;
export const rnd = i => { const x = Math.sin(i * 127.1 + 311.7) * 43758.5453; return x - Math.floor(x); };
/** Hauteur d'un objet lâché de h à l'instant t0, avec rebonds. */
export function chute(t, t0, h, d = .32, e = .22) {
  let s = (t - t0) / d; if (s < 0) return h; if (s < 1) return h * (1 - s * s);
  s -= 1; let A = e * h;
  for (let k = 0; k < 4; k++) { const L = 2 * Math.sqrt(A / h); if (s < L) { const u = s / L; return 4 * A * u * (1 - u); } s -= L; A *= e; }
  return 0;
}
/** Oscillation amortie après un choc. */
export const amorti = (t, t0, f = 5, k = 6) => (t < t0 ? 0 : Math.exp(-k * (t - t0)) * Math.sin((t - t0) * f * 2 * Math.PI));

// ---------- polices, images ----------
let police3d, icone;
const charge = src => new Promise((ok, ko) => { const i = new Image(); i.onload = () => ok(i); i.onerror = ko; i.src = src; });
export async function prepare() {
  for (const [n, u, w] of [['Barlow', barlow, '800'], ['Barlow', barlowBold, '700'], ['Inter', inter, '700'], ['Inter', inter5, '500']]) {
    const f = new FontFace(n, `url(${u})`, { weight: w }); await f.load(); document.fonts.add(f);
  }
  const bin = Uint8Array.from(atob(barlow.split(',')[1]), c => c.charCodeAt(0)).buffer;
  police3d = new Font(new TTFLoader().parse(bin)); icone = await charge(iconPng);
}
export const getIcone = () => icone;

// ---------- textures ----------
export function toile(w, h, dessine) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); dessine(g, w, h);
  const t = new THREE.CanvasTexture(c); t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; t.userData = { c, g }; return t;
}
export function rr(g, x, y, w, h, r) { g.beginPath(); g.roundRect(x, y, w, h, r); }
function bruit(x, y) { // bruit de valeur lissé
  const xi = Math.floor(x), yi = Math.floor(y), f = x - xi, k = y - yi, s = a => a * a * (3 - 2 * a), n = (a, b) => rnd(a * 57.3 + b * 131.9);
  return lerp(lerp(n(xi, yi), n(xi + 1, yi), s(f)), lerp(n(xi, yi + 1), n(xi + 1, yi + 1), s(f)), s(k));
}
export function bois(c1, c2, planches = 5) {
  const t = toile(1024, 1024, (g, w, h) => {
    const im = g.createImageData(w, h), a = new THREE.Color(c1), b = new THREE.Color(c2);
    for (let y = 0; y < h; y++) {
      const p = Math.floor(y / h * planches), bord = Math.min(1, Math.abs((y / h * planches) % 1 - 0) * 60, (1 - (y / h * planches) % 1) * 60);
      for (let x = 0; x < w; x++) {
        const v = bruit(x * .006 + p * 31, y * .16) * .55 + bruit(x * .02 + p * 7, y * .5) * .3 + bruit(x * .09, y * .9) * .15;
        const u = clamp(v * 1.25 - .15 + (rnd(p + 3) - .5) * .25), i = (y * w + x) * 4, o = .35 + .65 * bord;
        im.data[i] = 255 * Math.sqrt(lerp(a.r, b.r, u)) * o; im.data[i + 1] = 255 * Math.sqrt(lerp(a.g, b.g, u)) * o; im.data[i + 2] = 255 * Math.sqrt(lerp(a.b, b.b, u)) * o; im.data[i + 3] = 255;
      }
    }
    g.putImageData(im, 0, 0);
  });
  t.wrapS = t.wrapT = THREE.RepeatWrapping; return t;
}

// ---------- objets ----------
export const mat = (color, rough = .6, metal = 0, x = {}) => new THREE.MeshStandardMaterial({ color, roughness: rough, metalness: metal, ...x });
export function ombre(o, porte = true, recoit = true) { o.traverse(m => { if (m.isMesh) { m.castShadow = porte; m.receiveShadow = recoit; } }); return o; }

/** Mot en relief : une lettre = un objet, pour les faire tomber une par une. */
export function mot(texte, taille = 1, { prof = .28, face = JAUNE, tranche = '#c8560c', espace = .04, lueur = .3, large = 0, verni = false } = {}) {
  const G = new THREE.Group(), vern = (c, e) => new THREE.MeshPhysicalMaterial({ color: c, roughness: .26, clearcoat: 1, clearcoatRoughness: .05, emissive: c, emissiveIntensity: e, envMapIntensity: .75 });
  const mf = verni ? vern(face, lueur) : mat(face, .42, 0, { emissive: face, emissiveIntensity: lueur }), mt = verni ? vern(tranche, .06) : mat(tranche, .6, 0, { emissive: tranche, emissiveIntensity: .12 });
  let x = 0; const L = [];
  for (const ch of texte) {
    if (ch === ' ') { x += taille * .28; continue; }
    const geo = new TextGeometry(ch, { font: police3d, size: taille, depth: prof * taille, curveSegments: verni ? 12 : 6, bevelEnabled: true, bevelThickness: .03 * taille, bevelSize: .018 * taille, bevelSegments: verni ? 4 : 2 });
    geo.computeBoundingBox(); const b = geo.boundingBox, w = b.max.x - b.min.x; geo.translate(-(b.min.x + b.max.x) / 2, 0, 0);
    const m = new THREE.Mesh(geo, [mf, mt]); m.position.x = x + w / 2; m.userData.x = m.position.x; x += w + espace * taille; L.push(m); G.add(m);
  }
  x -= espace * taille; L.forEach(m => { m.position.x -= x / 2; m.userData.x = m.position.x; });
  G.userData = { lettres: L, largeur: x }; if (large) G.scale.setScalar(large / x); return ombre(G, true, false);
}
/** Fait tomber les lettres une à une à partir de t0 ; les renvoie en l'air à partir de t1. */
export function animeMot(G, t, t0, t1 = 1e9, h = 7, pas = .045) {
  G.visible = t > t0 - .02 && t < t1 + .7;
  G.userData.lettres.forEach((m, i) => {
    const a = t0 + i * pas; m.position.y = chute(t, a, h, .3, .16) + (t > t1 ? 9 * ((t - t1 - i * .02 > 0 ? t - t1 - i * .02 : 0) ** 2) * 6 : 0);
    m.rotation.z = (1 - seg(t, a, .3)) * (rnd(i + 9) - .5) * 1.6 + amorti(t, a + .3, 3.2, 7) * (rnd(i + 2) - .5) * .5; m.rotation.x = amorti(t, a + .3, 3, 8) * .25;
  });
}
export function telephone(tex, L = 1.62, coque = '#17181a') {
  const G = new THREE.Group(), Ht = L * 2.06, e = .17;
  const c = new THREE.Mesh(new RoundedBoxGeometry(L, Ht, e, 5, .083), mat(coque, .32, .85)); G.add(c);
  const s = new THREE.Shape(), a = L / 2 - .055, b = Ht / 2 - .055, r = .2;
  s.moveTo(-a + r, -b); s.lineTo(a - r, -b); s.quadraticCurveTo(a, -b, a, -b + r); s.lineTo(a, b - r); s.quadraticCurveTo(a, b, a - r, b); s.lineTo(-a + r, b); s.quadraticCurveTo(-a, b, -a, b - r); s.lineTo(-a, -b + r); s.quadraticCurveTo(-a, -b, -a + r, -b);
  const g = new THREE.ShapeGeometry(s, 10), p = g.attributes.position, uv = g.attributes.uv; for (let i = 0; i < p.count; i++) uv.setXY(i, (p.getX(i) + a) / (2 * a), (p.getY(i) + b) / (2 * b));
  const ecran = new THREE.Mesh(g, new THREE.MeshBasicMaterial({ map: tex })); ecran.position.z = e / 2 + .004; G.add(ecran);
  // reflet du verre, très léger
  const v = new THREE.Mesh(g, new THREE.MeshStandardMaterial({ color: '#000', roughness: .12, metalness: 0, transparent: true, opacity: .1, envMapIntensity: 1.6 })); v.position.z = e / 2 + .008; G.add(v);
  G.userData = { ecran, H: Ht }; ombre(G); ecran.castShadow = v.castShadow = false; ecran.receiveShadow = false; return G;
}
const PROFIL = [[0, 0], [.95, 0], [1.02, .05], [1.55, .13], [1.86, .24], [1.9, .27], [1.86, .3], [1.5, .2], [1.02, .1], [0, .09]].map(p => new THREE.Vector2(...p));
const geoAssiette = new THREE.LatheGeometry(PROFIL, 56), geoFilet = new THREE.TorusGeometry(1.78, .022, 6, 60);
const mAss = mat('#f3efe6', .22, 0), mOr = mat('#e0ac45', .28, 1);
export function assiette(k = 1) { const G = new THREE.Group(), a = new THREE.Mesh(geoAssiette, mAss), f = new THREE.Mesh(geoFilet, mOr); f.rotation.x = Math.PI / 2; f.position.y = .262; G.add(a, f); G.scale.setScalar(k); return ombre(G); }
export function couteau() { const G = new THREE.Group(), m = new THREE.Mesh(new RoundedBoxGeometry(.13, .05, 1.5, 2, .025), mOr), l = new THREE.Mesh(new RoundedBoxGeometry(.2, .025, 1.7, 2, .012), mat('#d9dde0', .2, 1)); m.position.z = .85; l.position.z = -.72; G.add(m, l); return ombre(G); }
export function fourchette() { const G = new THREE.Group(), m = new THREE.Mesh(new RoundedBoxGeometry(.12, .05, 2.1, 2, .025), mOr), b = new THREE.Mesh(new RoundedBoxGeometry(.36, .04, .34, 2, .02), mOr); m.position.z = .55; b.position.z = -.6; G.add(m, b); for (let i = 0; i < 4; i++) { const d = new THREE.Mesh(new RoundedBoxGeometry(.05, .035, .8, 2, .015), mOr); d.position.set(-.145 + i * .097, 0, -1.1); G.add(d); } return ombre(G); }
export function lueur(couleur, r = 1, force = 1) { // halo additif, toujours face caméra
  const t = toile(128, 128, (g) => { const d = g.createRadialGradient(64, 64, 0, 64, 64, 64); d.addColorStop(0, 'rgba(255,255,255,1)'); d.addColorStop(.25, 'rgba(255,255,255,.45)'); d.addColorStop(1, 'rgba(255,255,255,0)'); g.fillStyle = d; g.fillRect(0, 0, 128, 128); });
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, color: couleur, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, opacity: force })); s.scale.setScalar(r * 2); return s;
}
export function bokeh(couleur, r, force = .5) { // point lumineux flou : disque net
  const t = toile(128, 128, (g) => { g.fillStyle = 'rgba(255,255,255,.75)'; g.beginPath(); g.arc(64, 64, 56, 0, 7); g.fill(); g.lineWidth = 5; g.strokeStyle = '#fff'; g.stroke(); });
  const s = new THREE.Sprite(new THREE.SpriteMaterial({ map: t, color: couleur, blending: THREE.AdditiveBlending, depthWrite: false, transparent: true, opacity: force })); s.scale.setScalar(r * 2); return s;
}
export function bougie(h = 2.2, r = .3) {
  const G = new THREE.Group(), c = new THREE.Mesh(new THREE.CylinderGeometry(r, r * 1.03, h, 28), mat('#f6ead2', .55, 0, { emissive: '#ff9a3c', emissiveIntensity: .12 })); c.position.y = h / 2; G.add(c); ombre(G);
  const f = lueur('#ffb347', .55, 1), n = lueur('#fff2c4', .2, 1), l = new THREE.PointLight('#ff9b45', 14, 11, 1.7); f.position.y = h + .3; n.position.y = h + .26; f.scale.set(.75, 1.25, 1); n.scale.set(.26, .6, 1); l.position.y = h + .5; G.add(f, n, l);
  G.userData.flamme = t => { const v = .86 + .14 * bruit(t * 7 + h * 9, 3); l.intensity = 14 * v; f.scale.set(.75 * v, 1.25 * v, 1); }; return G;
}

// ---------- caméra ----------
/** clés : { t: arrivée, d: durée du trajet, p, l, fov, ap (ouverture), e: easing } */
export function camera(cles, chocs = []) {
  const c = new THREE.PerspectiveCamera(38, W / H, .1, 200);
  return { cam: c, pose(t) {
    let s = { p: [...cles[0].p], l: [...cles[0].l], fov: cles[0].fov ?? 38, ap: cles[0].ap ?? .04 };
    for (const k of cles.slice(1)) {
      const u = (k.e ?? inOutQ)(seg(t, k.t - k.d, k.d)); if (u <= 0) break;
      for (const n of ['p', 'l']) s[n] = s[n].map((v, i) => lerp(v, k[n][i], u)); s.fov = lerp(s.fov, k.fov ?? s.fov, u); s.ap = lerp(s.ap, k.ap ?? s.ap, u);
    }
    const o = [Math.sin(t * .9) * .05 + Math.sin(t * 2.3 + 1) * .02, Math.sin(t * 1.1 + 2) * .04 + Math.sin(t * 2.9) * .015, 0]; let q = 0;
    for (const [tc, f] of chocs) if (t >= tc) q += f * Math.exp(-7 * (t - tc)) * Math.sin((t - tc) * 55);
    s.p = s.p.map((v, i) => v + o[i] + (i === 1 ? q : 0)); s.l = s.l.map((v, i) => v + o[i] * .4 + (i === 1 ? q * .8 : i === 0 ? q * .35 : 0)); return s;
  } };
}

/** Enchaîne deux caméras : la première jusqu'à tc, la seconde ensuite. */
export const relais = (a, b, tc) => ({ cam: a.cam, pose: t => (t < tc ? a : b).pose(t) });

// ---------- rendu : N sous-images = flou de mouvement + profondeur de champ + bords lisses ----------
export function rendu(scene, cam, { grade = [1.04, 1, .93], expo = 1, vignette = 1.05, photo = false, sous = null, ech = 1 } = {}) {
  const R = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true, powerPreference: 'high-performance' }); R.setPixelRatio(1); R.setSize(W, H, false);
  R.shadowMap.enabled = true; R.shadowMap.type = THREE.PCFShadowMap; R.toneMapping = THREE.NoToneMapping;
  if (!photo) scene.environment = new THREE.PMREMGenerator(R).fromScene(new RoomEnvironment(), .04).texture;
  globalThis.studio3d = { THREE, scene, cam, R }; // pour vers_blender.mjs
  const o = { type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter };
  const w1 = Math.round(W * ech), h1 = Math.round(H * ech), A = new THREE.WebGLRenderTarget(w1, h1, o), S = new THREE.WebGLRenderTarget(W, H, { ...o, depthBuffer: false }), B1 = new THREE.WebGLRenderTarget(W / 6, H / 6, { ...o, depthBuffer: false }), B2 = B1.clone();
  const oc = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), q = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)), qs = new THREE.Scene(); qs.add(q); q.frustumCulled = false;
  const vs = 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}', sh = (fs, u, x = {}) => new THREE.ShaderMaterial({ vertexShader: vs, fragmentShader: 'varying vec2 v;' + fs, uniforms: u, depthTest: false, depthWrite: false, ...x });
  const mA = sh('uniform sampler2D a;uniform float k;void main(){gl_FragColor=vec4(min(texture2D(a,v).rgb,vec3(6.))*k,1.);}', { a: { value: A.texture }, k: { value: 1 } }, { blending: THREE.CustomBlending, blendEquation: THREE.AddEquation, blendSrc: THREE.OneFactor, blendDst: THREE.OneFactor, transparent: true });
  const mT = sh('uniform sampler2D a;void main(){vec3 c=texture2D(a,v).rgb;float l=max(c.r,max(c.g,c.b));gl_FragColor=vec4(c*smoothstep(1.05,2.4,l),1.);}', { a: { value: S.texture } });
  const mB = sh('uniform sampler2D a;uniform vec2 d;void main(){vec3 c=vec3(0.);float w=0.;for(int i=-14;i<=14;i++){float g=exp(-float(i*i)/70.);c+=texture2D(a,v+d*float(i)).rgb*g;w+=g;}gl_FragColor=vec4(c/w,1.);}', { a: { value: null }, d: { value: new THREE.Vector2() } });
  const mF = sh(`uniform sampler2D a,b;uniform float t,ex,vg;uniform vec3 gr;float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
    vec3 aces(vec3 x){return clamp((x*(2.51*x+.03))/(x*(2.43*x+.59)+.14),0.,1.);}
    void main(){vec3 c=texture2D(a,v).rgb+texture2D(b,v).rgb*.42;vec2 q=(v-.5)*vec2(.9,1.);c*=ex*gr*(1.-vg*dot(q,q)*1.35);c=aces(c*.92);c=pow(c,vec3(1./2.2));c+=(h(v*vec2(1080.,1920.)+t*97.)-.5)*.03;gl_FragColor=vec4(c,1.);}`,
    { a: { value: S.texture }, b: { value: B1.texture }, t: { value: 0 }, ex: { value: expo }, vg: { value: vignette }, gr: { value: new THREE.Vector3(...grade) } });
  const passe = (m, cible) => { q.material = m; R.setRenderTarget(cible); R.render(qs, oc); };
  const dr = new THREE.Vector3(), up = new THREE.Vector3();
  return { R, mF, frame(t, fps, N, update) {
    R.autoClear = true; R.setRenderTarget(S); R.setClearColor(0, 1); R.clear();
    for (let i = 0; i < N; i++) {
      const ts = t + ((i + .5) / N - .5) * .55 / fps; update(ts); sous?.(i, N, ts); const s = cam.pose(ts), c = cam.cam; c.fov = s.fov; c.updateProjectionMatrix(); c.position.set(...s.p); c.lookAt(...s.l); c.updateMatrixWorld();
      const a = i * 2.39996, r = Math.sqrt((i + .5) / N) * s.ap; dr.setFromMatrixColumn(c.matrixWorld, 0); up.setFromMatrixColumn(c.matrixWorld, 1); c.position.addScaledVector(dr, Math.cos(a) * r).addScaledVector(up, Math.sin(a) * r); c.lookAt(...s.l);
      c.setViewOffset(w1, h1, (i * .618 + .3) % 1 - .5, (i * .7549 + .6) % 1 - .5, w1, h1); R.autoClear = true; R.setRenderTarget(A); R.render(scene, c); c.clearViewOffset();
      R.autoClear = false; mA.uniforms.k.value = 1 / N; passe(mA, S);
    }
    passe(mT, B2); mB.uniforms.a.value = B2.texture; mB.uniforms.d.value.set(1 / (W / 6), 0); passe(mB, B1); mB.uniforms.a.value = B1.texture; mB.uniforms.d.value.set(0, 1 / (H / 6)); passe(mB, B2);
    mF.uniforms.b.value = B2.texture; mF.uniforms.t.value = t; passe(mF, null);
  } };
}

// ---------- sous-titres (dessinés en 2D, nets) ----------
/** groupes : [[ [mot, début], ... , fin ], ...] */
export function sousTitres(g, t, groupes, y = 1392) {
  for (const G of groupes) {
    const fin = G[G.length - 1], mots = G.slice(0, -1), t0 = mots[0][1] - .06; if (t < t0 || t > fin) continue;
    let k = 0; mots.forEach((m, i) => { if (t >= m[1] - .03) k = i; });
    g.save(); g.font = '700 58px Inter'; g.textBaseline = 'middle'; const esp = 17, L = mots.map(m => g.measureText(m[0]).width), tot = L.reduce((a, b) => a + b, 0) + esp * (mots.length - 1);
    const z = .9 + .1 * out3(seg(t, t0, .14)); g.globalAlpha = seg(t, t0, .08) * (1 - seg(t, fin - .07, .07)); g.translate(W / 2, y); g.scale(z, z); let x = -tot / 2; g.lineJoin = 'round';
    mots.forEach((m, i) => {
      const actif = i === k, s = actif ? 1 + .09 * (1 - out3(seg(t, m[1] - .03, .22))) : 1; g.save(); g.translate(x + L[i] / 2, 0); g.scale(s, s); g.textAlign = 'center';
      g.shadowColor = 'rgba(0,0,0,.65)'; g.shadowBlur = 22; g.shadowOffsetY = 4; g.strokeStyle = 'rgba(8,8,6,.92)'; g.lineWidth = 13; g.strokeText(m[0], 0, 0); g.shadowColor = 'transparent';
      g.fillStyle = actif ? JAUNE : '#fff'; g.fillText(m[0], 0, 0); g.restore(); x += L[i] + esp;
    }); g.restore();
  }
}

// ---------- branchement avec render.mjs ----------
export function lance({ duree, fps = 30, monde, dessus }) {
  const c2 = document.createElement('canvas'); c2.width = W; c2.height = H; const g = c2.getContext('2d'); document.body.style.margin = 0; document.body.append(c2);
  window.film = { duree, fps, monde, image(i, N = 8, q = .95) {
    const t = i / fps; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.clearRect(0, 0, W, H); const plein = dessus.couvre?.(t); if (!plein) { monde.frame(t, fps, N); g.drawImage(monde.R.domElement, 0, 0); }
    dessus.dessine(g, t); return c2.toDataURL('image/jpeg', q).split(',')[1];
  }, calque(i) { const t = i / fps; g.setTransform(1, 0, 0, 1, 0, 0); g.globalAlpha = 1; g.clearRect(0, 0, W, H); dessus.dessine(g, t); return { plein: !!dessus.couvre?.(t), png: c2.toDataURL('image/png').split(',')[1] }; } };
}
