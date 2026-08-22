/* ============================================================
   MyFakt — landing v2 · scène 3D + scrollytelling
   L'acteur : UNE FACTURE. 5 états pilotés par la progression du scroll.
   Fallbacks : prefers-reduced-motion → scène masquée (CSS gère).
============================================================ */
(() => {
  'use strict';

  const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const stage = document.getElementById('stage');

  /* ---------- Barre de progression + reveals (toujours actifs) ---------- */
  const prog = document.getElementById('prog');
  const onScroll = () => {
    const h = document.documentElement;
    const p = h.scrollTop / Math.max(1, h.scrollHeight - h.clientHeight);
    if (prog) prog.style.width = (p * 100).toFixed(2) + '%';
  };
  addEventListener('scroll', onScroll, { passive: true });
  onScroll();

  const io = new IntersectionObserver(
    entries => entries.forEach(e => {
      if (e.isIntersecting) e.target.classList.add('on');
    }),
    { threshold: 0.18 }
  );
  document.querySelectorAll('[data-rise]').forEach(el => io.observe(el));

  /* ---------- Scène 3D ---------- */
  // On ne charge la 3D que si : WebGL dispo + mouvement autorisé.
  const can3D = !reduceMotion && !!document.createElement('canvas').getContext('webgl');
  if (!can3D || typeof THREE === 'undefined') return;

  let W = innerWidth, H = innerHeight;
  const renderer = new THREE.WebGLRenderer({
    canvas: stage,
    antialias: true,
    alpha: true,
    powerPreference: 'low-power',
  });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.setSize(W, H);
  renderer.outputEncoding = THREE.sRGBEncoding;

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(38, W / H, 0.1, 60);
  camera.position.set(0, 0, 7);

  /* ---- La facture ---- */
  const paperW = 2.6, paperH = 3.7;
  const group = new THREE.Group();
  group.position.set(1.55, -0.15, 0); // à droite sur desktop
  scene.add(group);

  // Texture procédurale de facture (canvas 2D → texture) : zéro download.
  function makeBillTexture() {
    const c = document.createElement('canvas');
    c.width = 512; c.height = 724;
    const x = c.getContext('2d');
    x.fillStyle = '#F6F4ED'; // papier chaud
    x.fillRect(0, 0, c.width, c.height);

    // grain léger
    for (let i = 0; i < 1400; i++) {
      x.fillStyle = `rgba(0,0,0,${Math.random() * .04})`;
      x.fillRect(Math.random() * c.width, Math.random() * c.height, 1, 1);
    }

    // entête
    x.fillStyle = '#10151A';
    x.font = 'bold 34px Inter, Arial';
    x.fillText('FACTURE D\'ÉNERGIE', 40, 78);
    x.font = '16px Inter, Arial';
    x.fillStyle = '#5A6572';
    x.fillText('Référence client : 845-2291-K', 40, 108);
    x.fillText('Période : 01/01 – 31/12', 40, 132);

    // lignes tabulaires
    const rows = [
      ['Abonnement', '14,20 €'], ['Consommation', '96,40 €'],
      ['Transport', '28,10 €'], ['Taxes', '31,80 €'],
    ];
    let y = 190;
    for (const [label, price] of rows) {
      x.fillStyle = '#20272E'; x.font = '600 17px Inter, Arial';
      x.fillText(label, 40, y);
      x.textAlign = 'right'; x.fillText(price, c.width - 40, y); x.textAlign = 'left';
      x.strokeStyle = 'rgba(0,0,0,.08)';
      x.beginPath(); x.moveTo(40, y + 16); x.lineTo(c.width - 40, y + 16); x.stroke();
      y += 52;
    }

    // total encadré
    y += 26;
    x.fillStyle = '#10151A';
    x.fillRect(40, y, c.width - 80, 64);
    x.fillStyle = '#F6F4ED';
    x.font = 'bold 30px Inter, Arial';
    x.fillText('TOTAL À PAYER', 56, y + 41);
    x.textAlign = 'right';
    x.fillText('170,50 €', c.width - 56, y + 41);
    x.textAlign = 'left';

    // tampon rouge "hausse"
    x.save();
    x.translate(c.width - 150, y + 130);
    x.rotate(-.18);
    x.globalAlpha = .82;
    x.fillStyle = '#C0392B';
    x.font = '900 26px Inter, Arial';
    x.fillText('+ 9 %', 0, 0);
    x.strokeStyle = '#C0392B';
    x.lineWidth = 3;
    x.strokeRect(-16, -32, 128, 46);
    x.restore();

    // pli horizontal (ombre)
    const grad = x.createLinearGradient(0, c.height * .58, 0, c.height * .58 + 26);
    grad.addColorStop(0, 'rgba(0,0,0,0)');
    grad.addColorStop(.5, 'rgba(0,0,0,.07)');
    grad.addColorStop(1, 'rgba(0,0,0,0)');
    x.fillStyle = grad;
    x.fillRect(0, c.height * .58, c.width, 26);

    const tex = new THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    tex.encoding = THREE.sRGBEncoding;
    return tex;
  }

  const billMat = new THREE.MeshStandardMaterial({
    map: makeBillTexture(),
    roughness: .86,
    metalness: .02,
  });
  const billGeo = new THREE.PlaneGeometry(paperW, paperH, 48, 48);
  const bill = new THREE.Mesh(billGeo, billMat);
  group.add(bill);

  /* ---- Cadre scan lumineux (visible pendant l'acte 2) ---- */
  const frameG = new THREE.Group();
  const frameMat = new THREE.MeshBasicMaterial({ color: 0x34D399 });
  const barW = paperW * .92, barH = 0.035;
  const topBar = new THREE.Mesh(new THREE.PlaneGeometry(barW, barH), frameMat);
  const botBar = new THREE.Mesh(new THREE.PlaneGeometry(barW, barH), frameMat);
  const sideL = new THREE.Mesh(new THREE.PlaneGeometry(barH, paperH * .92), frameMat);
  const sideR = new THREE.Mesh(new THREE.PlaneGeometry(barH, paperH * .92), frameMat);
  topBar.position.y = paperH / 2; botBar.position.y = -paperH / 2;
  sideL.position.x = -paperW / 2; sideR.position.x = paperW / 2;
  frameG.add(topBar, botBar, sideL, sideR);
  frameG.position.z = 0.02;
  frameG.visible = false;
  group.add(frameG);

  /* ---- Scanline qui balaie ---- */
  const line = new THREE.Mesh(
    new THREE.PlaneGeometry(barW, .06),
    new THREE.MeshBasicMaterial({ color: 0x34D399, transparent: true, opacity: .95 })
  );
  line.visible = false;
  line.position.z = 0.03;
  group.add(line);

  /* ---- Particules d'extraction (acte 3-4) ---- */
  const COUNT = 260;
  const positions = new Float32Array(COUNT * 3);
  const seeds = [];
  for (let i = 0; i < COUNT; i++) {
    seeds.push({
      x: (Math.random() - .5) * paperW,
      y: (Math.random() - .5) * paperH,
    });
  }
  const pGeo = new THREE.BufferGeometry();
  pGeo.setAttribute('position', new THREE.BufferAttribute(positions, 3));
  const particles = new THREE.Points(pGeo, new THREE.PointsMaterial({
    color: 0x34D399,
    size: 0.035,
    transparent: true,
    opacity: 0,
    sizeAttenuation: true,
  }));
  group.add(particles);

  /* ---- Lumières ---- */
  const key = new THREE.DirectionalLight(0xffffff, 1.05); key.position.set(3, 4, 6);
  const rim = new THREE.DirectionalLight(0x34D399, 0.85); rim.position.set(-4, 2, -3);
  const amb = new THREE.AmbientLight(0xffffff, .5);
  scene.add(key, rim, amb);

  /* ---- Progression globale du scroll (0→1 sur toute la page) ---- */
  let progress = 0;
  function readProgress() {
    const doc = document.documentElement;
    const max = doc.scrollHeight - doc.clientHeight;
    progress = max > 0 ? doc.scrollTop / max : 0;
  }
  addEventListener('scroll', () => { readProgress(); }, { passive: true });

  /* ---- Pointeur (parallax inertielle) ---- */
  const pointer = { x: 0, y: 0, tx: 0, ty: 0 };
  addEventListener('pointermove', e => {
    pointer.tx = (e.clientX / W - .5) * 2;
    pointer.ty = -(e.clientY / H - .5) * 2;
  }, { passive: true });

  /* ---- Responsive ---- */
  function layout() {
    W = innerWidth; H = innerHeight;
    camera.aspect = W / H;
    camera.updateProjectionMatrix();
    renderer.setSize(W, H);
    // Mobile : objet centré, plus haut ; desktop : à droite.
    const mobile = W < 800;
    group.position.x = mobile ? 0 : 1.55;
    group.position.y = mobile ? 0.9 : -0.15;
    const s = mobile ? .78 : 1;
    group.scale.set(s, s, s);
  }
  layout();
  addEventListener('resize', layout);

  const clamp01 = v => Math.min(1, Math.max(0, v));
  const smooth = t => t * t * (3 - 2 * t);
  const easeInOut = t => t < .5 ? 2*t*t : -1+(4-2*t)*t;

  /* ---- Boucle ---- */
  let visible = true;
  new IntersectionObserver(es => { visible = es[0].isIntersecting; }).observe(document.body);

  const clock = new THREE.Clock();
  function tick() {
    requestAnimationFrame(tick);
    const dt = clock.getDelta();
    const t = clock.elapsedTime;

    // Parallax souris (inertiel)
    pointer.x += (pointer.tx - pointer.x) * .05;
    pointer.y += (pointer.ty - pointer.y) * .05;

    // Flottement idle
    const bobY = Math.sin(t * .9) * .07;
    const rotIdleX = Math.sin(t * .6) * .04;

    // Progression locale : la page fait ~9 actes → on mappe les actes clés.
    // Acte 1 hero:0-0.12 | papier:0.12-0.25 | scan:0.25-0.42 | analyse:0.42-0.62
    // économie:0.62-0.75 | actions/premium/faq/final: reste.
    const pScanStart = .17, pScanEnd = .30;
    const pAnalyzeStart = .33, pAnalyzeEnd = .52;
    const pEcoStart = .54, pEcoEnd = .68;

    const scanning = clamp01((progress - pScanStart) / (pScanEnd - pScanStart));
    const analyzing = clamp01((progress - pAnalyzeStart) / (pAnalyzeEnd - pAnalyzeStart));
    const eco = clamp01((progress - pEcoStart) / (pEcoEnd - pEcoStart));

    /* --- Rotation / position selon l'acte --- */
    // Papier brut : incliné, désaxé
    const baseRotZ = -.16 + pointer.x * .05;
    // Redressement au moment du scan
    const straighten = smooth(scanning);
    group.rotation.z = baseRotZ * (1 - straighten);
    group.rotation.y = (-.34 + rotIdleX) * (1 - straighten) + pointer.x * .22 * straighten;
    group.rotation.x = .1 * (1 - straighten) + (-pointer.y * .16) * straighten + Math.sin(t*.7)*.03*straighten;

    // Dissolution finale (économie → fin) : la feuille s'efface en particules
    const dissolve = smooth(clamp01((progress - .66) / (.10)));
    billMat.opacity = 1 - dissolve * .92;
    billMat.transparent = true;
    particles.material.opacity = Math.max(analyzing * .9, dissolve * 1) * (1 - dissolve * .15);

    // Cadre scan : visible pendant l'acte scan
    frameG.visible = scanning > 0 && scanning < 1;
    const pulse = (Math.sin(t * 6) * .5 + .5);
    frameMat.color.setRGB(.2 + pulse * .05, .83 + pulse * .07, .6);

    // Scanline balaie pendant l'acte scan
    line.visible = scanning > 0.05 && scanning < 0.95;
    if (line.visible) {
      const ly = paperH / 2 - (paperH * ((t * .45) % 1));
      line.position.y = ly;
      line.material.opacity = .55 + pulse * .4;
    }

    // Particules : extraction (analyse) puis convergence (économie)
    const arr = pGeo.attributes.position.array;
    for (let i = 0; i < COUNT; i++) {
      const sd = seeds[i];
      // position de départ : sur la feuille
      let px = sd.x, py = sd.y, pz = 0.05;
      // phase analyse : orbitent autour
      if (analyzing > 0) {
        const a = analyzing;
        const ang = sd.x * 3 + t * (.6 + a * .8) + i;
        const r = 1.1 + (i % 5) * .22;
        px += (Math.cos(ang) * r - px) * a;
        py += (Math.sin(ang * 1.3) * r - py) * a;
        pz = .3 * a;
      }
      // phase économie : convergent vers un point central-haut
      if (eco > 0) {
        const cx = -.2, cy = 1.5;
        px += (cx - px) * eco;
        py += (cy - py) * eco;
        pz += (0.6 - pz) * eco;
      }
      positions[i * 3] = px;
      positions[i * 3 + 1] = py;
      positions[i * 3 + 2] = pz;
    }
    pGeo.attributes.position.needsUpdate = true;

    // Parallax caméra douce
    camera.position.x += (pointer.x * .35 - camera.position.x) * .04;
    camera.position.y += (pointer.y * .22 - camera.position.y) * .04;
    camera.lookAt(0, 0, 0);

    renderer.render(scene, camera);
  }
  readProgress();
  tick();

  // Pause quand l'onglet est caché (économie CPU)
  document.addEventListener('visibilitychange', () => {
    if (document.hidden) { cancelAnimationFrame(0); } else { tick(); }
  });
})();
