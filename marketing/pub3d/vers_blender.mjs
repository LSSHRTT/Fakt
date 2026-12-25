// node vers_blender.mjs <film> --images 14.75,20 --tmp <dossier> : la scène à l'instant voulu → <dossier>/s_XX.glb + s_XX.json (caméra, lumière)
import http from 'node:http'; import { build } from 'esbuild'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { createRequire } from 'node:module';
const ici = path.dirname(fileURLToPath(import.meta.url)), A = process.argv.slice(2), film = A[0], opt = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright'), tmp = opt('tmp', `/tmp/blender_${film}`); fs.mkdirSync(tmp, { recursive: true });
const js = (await build({ stdin: { contents: `import './films/${film}.js'; import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js'; window.GLTFExporter = GLTFExporter;`, resolveDir: ici }, bundle: true, format: 'esm', write: false, loader: { '.ttf': 'dataurl', '.png': 'dataurl', '.jpg': 'dataurl' }, nodePaths: [process.env.PUB3D_MODULES ?? path.join(ici, 'node_modules')], logLevel: 'error' })).outputFiles[0].text;
const page0 = '<!doctype html><meta charset="utf-8"><body><script>' + js.replace(/<\/script/g, '<\\/script').replace(/^/, '(async()=>{\n').concat('\n})().catch(e=>{window.erreur=String(e&&e.stack||e)})') + '</script>';
const TYPES = { '.js': 'text/javascript', '.jpg': 'image/jpeg', '.png': 'image/png', '.gltf': 'model/gltf+json' };
const srv = http.createServer((q, r) => { const u = decodeURIComponent(q.url.split('?')[0]); if (u === '/index.html') { r.writeHead(200, { 'content-type': 'text/html' }); return r.end(page0); } if (q.method === 'POST') { const f = path.join(tmp, path.basename(u)), w = fs.createWriteStream(f, { flags: +q.url.split('?')[1] ? 'a' : 'w' }); q.pipe(w); return w.on('finish', () => { r.writeHead(200); r.end('ok'); }); } const f = path.normalize(path.join(ici, u)); if (!f.startsWith(ici) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': TYPES[path.extname(f)] ?? 'application/octet-stream' }); fs.createReadStream(f).pipe(r); });
await new Promise(ok => srv.listen(0, '127.0.0.1', ok)); const url = `http://127.0.0.1:${srv.address().port}/index.html`;
const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] }), p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
p.on('console', m => { if (m.type() !== 'log') console.error(m.type(), m.text().slice(0, 160)); }); p.on('pageerror', e => console.error('page', String(e).slice(0, 500))); p.setDefaultTimeout(0); await p.goto(url); await p.waitForFunction('(window.pret&&window.GLTFExporter)||window.erreur', null, { timeout: 120000 }); const e0 = await p.evaluate('window.erreur'); if (e0) throw new Error(e0);
for (const [i, t] of opt('images', '1').split(',').map(Number).entries()) {
  const n = 's_' + String(i).padStart(2, '0'); console.log(t, await p.evaluate(async ([t, n]) => {
    const { THREE, scene, cam } = studio3d; film.monde.frame(t, film.fps, 1); const s = cam.pose(t), remis = []; scene.updateMatrixWorld(true); let k = 0; const lum = [];
    scene.traverse(o => {
      const m = Array.isArray(o.material) ? o.material[0] : o.material;
      if (o.isLight) lum.push({ type: o.type, c: o.color.toArray(), i: o.intensity, p: o.getWorldPosition(new THREE.Vector3()).toArray(), v: o.visible });
      if (o.isMesh && (!o.name || /^(m|pelage)_/.test(o.name))) o.name = `${o.isInstancedMesh && m.onBeforeCompile.toString().length > 60 ? 'pelage' : 'm'}_${k++}`;
      if (o.isMesh && (m.blending === THREE.AdditiveBlending || m.type === 'ShaderMaterial') && o.visible) { o.visible = false; remis.push(() => { o.visible = true; }); }
      if (o.name.startsWith('pelage')) { const q = new THREE.Mesh(o.geometry, new THREE.MeshStandardMaterial({ color: m.color, map: m.map ?? null, roughness: 1 })); q.name = o.name; o.parent.add(q); const v = o.visible; o.visible = false; remis.push(() => { o.visible = v; q.removeFromParent(); }); }
    });
    scene.traverse(o => { const q = o.geometry; if (o.isMesh && q.attributes.normal && !q.userData.ok) { q.normalizeNormals(); q.userData.ok = 1; } });
    const env = scene.environment, bg = scene.background; scene.environment = null; scene.background = null; const glb = await new GLTFExporter().parseAsync(scene, { binary: true, onlyVisible: true, maxTextureSize: 4096 }); scene.environment = env; scene.background = bg; remis.forEach(f => f());
    for (let o = 0; o < glb.byteLength; o += 2 ** 24) await fetch('/' + n + '.glb?' + o, { method: 'POST', body: glb.slice(o, o + 2 ** 24) }); await fetch('/' + n + '.json', { method: 'POST', body: JSON.stringify({ t, p: s.p, l: s.l, fov: s.fov, ap: s.ap, lum, angle: scene.environmentRotation.y, envi: scene.environmentIntensity }) }); return Math.round(glb.byteLength / 1e5) / 10 + ' Mo';
  }, [t, n]));
}
await b.close(); srv.close(); process.exit(0);
