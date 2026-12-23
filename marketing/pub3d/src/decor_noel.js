// Décor « table de fête » : table en bois, chemin en lin, sapin, boules, bougies, guirlande floue et lumières.
import * as S from './studio.js';
const { THREE, rnd, mat, ombre, toile } = S;
export function decorNoel(scene) {
  scene.background = new THREE.Color('#0a0503'); scene.fog = new THREE.Fog('#0a0503', 22, 46); scene.environmentIntensity = .32;
// ---- table ----
const tb = S.bois('#1c0a04', '#6b3114', 6); tb.repeat.set(3, 3);
const table = new THREE.Mesh(new THREE.PlaneGeometry(26, 60), mat('#fff', .42, 0, { map: tb, envMapIntensity: .6 })); table.rotation.x = -Math.PI / 2; table.position.z = -8; table.receiveShadow = true; scene.add(table);
const lin = toile(256, 1024, (g, w, h) => { g.fillStyle = '#e9dfc9'; g.fillRect(0, 0, w, h); for (let i = 0; i < 9000; i++) { g.fillStyle = `rgba(${rnd(i) > .5 ? '255,250,235' : '150,130,100'},.10)`; rnd(i + 3) > .5 ? g.fillRect(rnd(i * 1.7) * w, rnd(i * 2.3) * h, 26, 1) : g.fillRect(rnd(i * 1.7) * w, rnd(i * 2.3) * h, 1, 26); } g.fillStyle = '#a3182a'; for (const x of [14, 24, w - 28, w - 18]) g.fillRect(x, 0, 5, h); });
lin.wrapT = THREE.RepeatWrapping; lin.repeat.set(1, 6);
const chemin = new THREE.Mesh(new THREE.PlaneGeometry(3.6, 60), mat('#fff', .95, 0, { map: lin })); chemin.rotation.x = -Math.PI / 2; chemin.position.set(.1, .012, -8); chemin.receiveShadow = true; scene.add(chemin);

// ---- branches de sapin et boules sur le chemin de table ----
{
  const geo = new THREE.ConeGeometry(.032, .62, 4); geo.translate(0, .31, 0); const n = 1500, im = new THREE.InstancedMesh(geo, mat('#1d5a34', .8), n), M = new THREE.Matrix4(), q = new THREE.Quaternion(), e = new THREE.Euler(), c = new THREE.Color();
  for (let i = 0; i < n; i++) { const z = 7.5 - i / n * 27, x = Math.sin(z * .8) * .55 + .1; e.set((rnd(i) - .5) * 2.4 + 1.1, rnd(i + 7) * 6.28, (rnd(i + 3) - .5) * 2.2); q.setFromEuler(e); M.compose(new THREE.Vector3(x + (rnd(i + 5) - .5) * .5, .06 + rnd(i + 11) * .16, z), q, new THREE.Vector3(1, .7 + rnd(i + 13) * .6, 1)); im.setMatrixAt(i, M); im.setColorAt(i, c.set('#1d5a34').multiplyScalar(.6 + rnd(i + 17) * .9)); }
  im.castShadow = im.receiveShadow = true; scene.add(im);
  for (let i = 0; i < 26; i++) { const z = 7 - i * 1.02, x = Math.sin(z * .8) * .55 + .1 + (rnd(i + 40) - .5) * 1.1, r = .14 + rnd(i + 50) * .16, b = new THREE.Mesh(new THREE.SphereGeometry(r, 24, 18), mat(['#c4162c', '#e2ad3e', '#c4162c', '#19a862'][i % 4], .16, i % 4 === 1 ? 1 : .35, { envMapIntensity: 2 })); b.position.set(x, r + .05, z); scene.add(ombre(b)); }
}
const bougies = [[1.25, 4.9, 1.7], [-3.05, .3, 2.3], [2.75, -4.4, 2.6], [-2.6, -9.6, 3.0], [2.5, -10.4, 2.4]].map(([x, z, h]) => { const b = S.bougie(h); b.position.set(x, 0, z); scene.add(b); return b; });

// ---- guirlande lumineuse, floue, au fond ----
for (let i = 0; i < 64; i++) { const u = rnd(i + 70), s = S.bokeh(['#ffb14a', '#ffcf7a', '#ff7a3c', '#ffd98f', '#3ddc84'][i % 5], .28 + rnd(i + 80) * .5, .16 + rnd(i + 90) * .3); s.position.set((u - .5) * 26, 1.5 + rnd(i + 60) * 15, -23 - rnd(i + 30) * 5); s.material.fog = false; scene.add(s); }

// ---- lumière ----
const cle = new THREE.SpotLight('#ffd2a0', 520, 60, .62, .75, 2); cle.position.set(-7, 15, 8); cle.target.position.set(0, 0, -2); cle.castShadow = true; cle.shadow.mapSize.set(2048, 2048); cle.shadow.camera.near = 4; cle.shadow.camera.far = 40; cle.shadow.bias = -.0006; cle.shadow.normalBias = .02; cle.shadow.radius = 5; scene.add(cle, cle.target);
const contre = new THREE.DirectionalLight('#ff8a4a', .75); contre.position.set(6, 6, -14); scene.add(contre); const froid = new THREE.DirectionalLight('#7fa8ff', .16); froid.position.set(9, 5, 9); scene.add(froid); scene.add(new THREE.HemisphereLight('#ffcf9a', '#2a1006', .28));

return { bougies, cle };
}
