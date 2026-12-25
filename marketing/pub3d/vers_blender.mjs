// node vers_blender.mjs <film> --images 442,99 | --de 0 --a 669 [--pas 1] --tmp <dossier> : prépare les images pour blender_rendu.py.
// Pour chaque numéro d'image : p_00442.glb (la scène), p_00442.json (caméra, lampes, mouvement pendant la pose). Attend s'il y en a déjà --avance en réserve.
import http from 'node:http'; import { build } from 'esbuild'; import fs from 'node:fs'; import path from 'node:path'; import { fileURLToPath } from 'node:url'; import { createRequire } from 'node:module';
const ici = path.dirname(fileURLToPath(import.meta.url)), A = process.argv.slice(2), film = A[0], opt = (k, d) => { const i = A.indexOf('--' + k); return i < 0 ? d : A[i + 1]; };
const { chromium } = createRequire(import.meta.url)(process.env.PLAYWRIGHT ?? 'playwright'), tmp = opt('tmp', `/tmp/blender_${film}`), avance = +opt('avance', 10); fs.mkdirSync(path.join(tmp, 'f'), { recursive: true });
const js = (await build({ stdin: { contents: `import './films/${film}.js'; import { GLTFExporter } from 'three/examples/jsm/exporters/GLTFExporter.js'; window.GLTFExporter = GLTFExporter;`, resolveDir: ici }, bundle: true, format: 'esm', write: false, loader: { '.ttf': 'dataurl', '.png': 'dataurl', '.jpg': 'dataurl' }, nodePaths: [process.env.PUB3D_MODULES ?? path.join(ici, 'node_modules')], logLevel: 'error' })).outputFiles[0].text;
const page0 = '<!doctype html><meta charset="utf-8"><body><script>' + js.replace(/<\/script/g, '<\\/script').replace(/^/, '(async()=>{\n').concat('\n})().catch(e=>{window.erreur=String(e&&e.stack||e)})') + '</script>';
const TYPES = { '.js': 'text/javascript', '.jpg': 'image/jpeg', '.png': 'image/png', '.gltf': 'model/gltf+json' };
const srv = http.createServer((q, r) => { const [u, o] = decodeURIComponent(q.url).split('?'); if (u === '/index.html') { r.writeHead(200, { 'content-type': 'text/html' }); return r.end(page0); } if (q.method === 'POST') { const c = path.join(tmp, path.basename(u)), j = c.endsWith('.json'), w = fs.createWriteStream(j ? c + '.part' : c, { flags: +o ? 'a' : 'w' }); q.pipe(w); return w.on('finish', () => { if (j) fs.renameSync(c + '.part', c); r.writeHead(200); r.end('ok'); }); } const f = path.normalize(path.join(ici, u)); if (!f.startsWith(ici) || !fs.existsSync(f)) { r.writeHead(404); return r.end(); } r.writeHead(200, { 'content-type': TYPES[path.extname(f)] ?? 'application/octet-stream' }); fs.createReadStream(f).pipe(r); });
await new Promise(ok => srv.listen(0, '127.0.0.1', ok));
const b = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--disable-gpu-watchdog'] }), p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
p.on('console', m => { if (m.type() === 'error') console.error('console', m.text().slice(0, 200)); }); p.on('pageerror', e => console.error('page', String(e).slice(0, 500))); p.setDefaultTimeout(0); await p.goto(`http://127.0.0.1:${srv.address().port}/index.html`); await p.waitForFunction('(window.pret&&window.GLTFExporter)||window.erreur', null, { timeout: 120000 }); const e0 = await p.evaluate('window.erreur'); if (e0) throw new Error(e0);
await p.evaluate(() => {
  const { THREE, scene, cam, maj } = studio3d; let n = 0;
  const nomme = () => scene.traverse(o => { if (o.userData.__n) return; const m = Array.isArray(o.material) ? o.material[0] : o.material, base = o.name.replace(/[^\w]/g, '') || (o.isInstancedMesh && m.onBeforeCompile.toString().length > 60 ? 'pelage' : 'm'); Object.defineProperty(o.userData, '__n', { value: 1 }); o.name = `${base}~${n++}`; });
  const locales = () => { const r = {}; scene.traverse(o => { if (o === scene) return; o.updateMatrix(); r[o.name] = [...o.position.toArray(), ...o.quaternion.toArray(), ...o.scale.toArray()]; }); return r; }, pose = s => ({ p: s.p, l: s.l, fov: s.fov, ap: s.ap });
  window.prepare = async i => {
    const t = i / film.fps, d = .275 / film.fps, nom = 'p_' + String(i).padStart(5, '0'); nomme(); maj(t - d); nomme(); const M0 = locales(), c0 = pose(cam.pose(t - d)); maj(t + d); const M1 = locales(), c1 = pose(cam.pose(t + d)); maj(t); scene.updateMatrixWorld(true);
    const bouge = {}; for (const k in M0) if (M0[k].some((v, j) => Math.abs(v - M1[k][j]) > 1e-5)) bouge[k] = [M0[k], M1[k]];
    const lampes = [], remis = []; scene.traverse(o => { if (o.isLight) lampes.push({ type: o.type, c: o.color.toArray(), i: o.intensity, p: o.getWorldPosition(new THREE.Vector3()).toArray() }); });
    scene.traverse(o => {
      const m = Array.isArray(o.material) ? o.material[0] : o.material, cache = q => { const v = q.visible; q.visible = false; remis.push(() => { q.visible = v; }); };
      if (o.isLight || o.name.startsWith('soleilPeint') || (m && m.type === 'ShaderMaterial')) return cache(o);
      if (/^(pelage|fourrure)/.test(o.name) && o.isInstancedMesh) { const q = new THREE.Mesh(o.geometry, new THREE.MeshStandardMaterial({ color: m.color, map: m.map ?? null, roughness: 1 })); q.name = o.name; q.position.copy(o.position); q.quaternion.copy(o.quaternion); q.scale.copy(o.scale); o.parent.add(q); q.visible = o.visible; cache(o); remis.push(() => q.removeFromParent()); }
      const g = o.geometry; if (o.isMesh && g.attributes.normal && !g.__ok) { g.normalizeNormals(); g.__ok = 1; }
    });
    const ud = []; scene.traverse(o => { ud.push([o, o.userData]); o.userData = {}; if (o.geometry) { ud.push([o.geometry, o.geometry.userData]); o.geometry.userData = {}; } for (const m of [o.material].flat()) if (m && Object.keys(m.userData).length) { ud.push([m, m.userData]); m.userData = {}; } });
    const env = scene.environment, bg = scene.background; scene.environment = null; scene.background = null; let glb;
    try { glb = await new GLTFExporter().parseAsync(scene, { binary: true, onlyVisible: true, maxTextureSize: 2048 }); } finally { scene.environment = env; scene.background = bg; ud.reverse().forEach(([o, u]) => { o.userData = u; }); remis.reverse().forEach(f => f()); }
    for (let o = 0; o < glb.byteLength; o += 2 ** 24) await fetch('/' + nom + '.glb?' + o, { method: 'POST', body: glb.slice(o, o + 2 ** 24) });
    await fetch('/' + nom + '.json', { method: 'POST', body: JSON.stringify({ i, t, ...pose(cam.pose(t)), pose: [c0, c1], bouge, lampes, angle: scene.environmentRotation.y, plateau: studio3d.plateau?.(t) }) }); return [Math.round(glb.byteLength / 1e5) / 10, Object.keys(bouge).length];
  };
});
const l = opt('images') ? opt('images').split(',').map(Number) : Array.from({ length: Math.ceil((+opt('a') - +opt('de', 0)) / +opt('pas', 1)) }, (_, k) => +opt('de', 0) + k * +opt('pas', 1)), t0 = Date.now(); let faits = 0;
for (const i of l) {
  const n = String(i).padStart(5, '0'); if (fs.existsSync(path.join(tmp, 'f', n + '.png')) || fs.existsSync(path.join(tmp, `p_${n}.json`))) continue;
  while (fs.readdirSync(tmp).filter(f => /^p_.*json$/.test(f)).length >= avance) await new Promise(ok => setTimeout(ok, 1000));
  const r = await p.evaluate(i => window.prepare(i), i); if (faits++ < 3) console.log(i, r.join(' Mo, objets en mouvement : '), ((Date.now() - t0) / faits / 1000).toFixed(1), 's/image');
}
fs.writeFileSync(path.join(tmp, 'fini'), ''); await b.close(); srv.close(); process.exit(0);
