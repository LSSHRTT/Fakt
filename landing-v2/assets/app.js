/* ============================================================
   MyFakt — landing v2 · scène 3D + scrollytelling + interactions
   Facture 3D : ondulation papier temps réel, 5 états au scroll.
============================================================ */
(() => {
  'use strict';
  const reduceMotion = matchMedia('(prefers-reduced-motion: reduce)').matches;
  const $ = s => document.querySelector(s);
  const $$ = s => document.querySelectorAll(s);

  /* ---------- Barre de progression ---------- */
  const prog = $('#prog');
  const onScroll = () => {
    const h = document.documentElement;
    prog.style.width = ((h.scrollTop / Math.max(1, h.scrollHeight - h.clientHeight)) * 100).toFixed(2) + '%';
  };
  addEventListener('scroll', onScroll, { passive: true }); onScroll();

  /* ---------- Titres : découpe mot à mot (préserve <em> et <br>) ---------- */
  $$('[data-split]').forEach(el => {
    const out = document.createDocumentFragment();
    let i = 0;
    const pushWord = (word, cls) => {
      const w = document.createElement('span');
      w.className = 'w';
      const inner = document.createElement('span');
      inner.textContent = word;
      inner.style.transitionDelay = (i * .06) + 's';
      if (cls) inner.className = cls;
      w.appendChild(inner);
      out.appendChild(w);
      out.appendChild(document.createTextNode(' '));
      i++;
    };
    [...el.childNodes].forEach(node => {
      if (node.nodeType === Node.TEXT_NODE) {
        node.textContent.split(/\s+/).filter(Boolean).forEach(w => pushWord(w, ''));
      } else if (node.nodeName === 'BR') {
        out.appendChild(document.createElement('br'));
      } else {
        const italic = /^(EM|I|B|STRONG)$/.test(node.nodeName);
        const cls = italic ? (node.nodeName === 'EM' || node.nodeName === 'I' ? 'it' : '') : '';
        (node.textContent || '').split(/\s+/).filter(Boolean)
          .forEach(w => pushWord(w, cls));
      }
    });
    el.textContent = '';
    el.appendChild(out);
  });

  /* ---------- Apparitions (rise + split) ---------- */
  const io = new IntersectionObserver(es => es.forEach(e => {
    if (e.isIntersecting) e.target.classList.add('on');
  }), { threshold: .16 });
  $$('[data-rise],[data-split],details.faq').forEach(el => io.observe(el));

  /* ---------- Compteur d'actes ---------- */
  const actNum = $('#actNum'), actBarFill = $('#actBarFill');
  const acts = $$('main > act[id]');
  let lastAct = -1;
  new IntersectionObserver(es => {
    es.forEach(e => {
      if (!e.isIntersecting) return;
      const i = acts.indexOf ? acts.indexOf(e.target) : [...acts].indexOf(e.target);
      if (i !== -1 && i !== lastAct) {
        lastAct = i;
        if (actNum) actNum.textContent = String(i + 1).padStart(2, '0');
        if (actBarFill) actBarFill.style.transform = `scaleX(${(i + 1) / acts.length})`;
      }
    });
  }, { threshold: .45 }).forEachNothing = null;
  (() => {
    const obs = new IntersectionObserver(entries => {
      entries.forEach(e => {
        if (!e.isIntersecting) return;
        const idx = Array.prototype.indexOf.call(acts, e.target);
        if (idx !== -1 && idx !== lastAct) {
          lastAct = idx;
          if (actNum) actNum.textContent = String(idx + 1).padStart(2, '0');
          if (actBarFill) actBarFill.style.transform = `scaleX(${(idx + 1) / acts.length})`;
        }
      });
    }, { threshold: .4 });
    acts.forEach(a => obs.observe(a));
  })();

  /* ---------- Boutons magnétiques (desktop) ---------- */
  if (matchMedia('(pointer:fine)').matches && !reduceMotion) {
    $$('.btn-apple,.cta-top').forEach(btn => {
      btn.addEventListener('pointermove', e => {
        const r = btn.getBoundingClientRect();
        const dx = (e.clientX - r.left - r.width / 2) / r.width;
        const dy = (e.clientY - r.top - r.height / 2) / r.height;
        btn.style.transform = `translate(${dx * 7}px,${dy * 7}px)`;
      });
      btn.addEventListener('pointerleave', () => { btn.style.transform = ''; });
    });
  }

  /* ---------- Estimateur ---------- */
  const sliders = [
    { id: 'r-energy', out: 'v-energy', w: .18 },
    { id: 'r-tel', out: 'v-tel', w: .12 },
    { id: 'r-ins', out: 'r-ins', w: 0 }, // placeholder remplacé ci-dessous
  ];
  const conf = [
    { id: 'r-energy', out: 'v-energy', rate: .18 },
    { id: 'r-tel', out: 'v-tel', rate: .12 },
    { id: 'r-ins', out: 'v-ins', rate: .15 },
  ];
  function paintRange(input) {
    const min = +input.min || 0, max = +input.max || 100, v = +input.value;
    input.style.setProperty('--fill', (((v - min) / (max - min)) * 100).toFixed(1) + '%');
  }
  const estVal = $('#estVal'), estRange = $('#estRange');
  let estShown = 0, estTarget = 0;
  function computeEstimate() {
    let monthlyGap = 0;
    conf.forEach(({ id, out, rate }) => {
      const input = document.getElementById(id);
      if (!input) return;
      const v = +input.value;
      monthlyGap += v * rate;
      const o = document.getElementById(out);
      if (o) o.textContent = `${v} €/mois`;
      paintRange(input);
    });
    estTarget = Math.round(monthlyGap * 12);
  }
  function tickEstimator() {
    estShown += (estTarget - estShown) * .12;
    if (Math.abs(estTarget - estShown) < .6) estShown = estTarget;
    if (estVal) estVal.textContent = Math.round(estShown).toLocaleString('fr-FR');
    requestAnimationFrame(tickEstimator);
  }
  conf.forEach(({ id }) => {
    const input = document.getElementById(id);
    if (!input) return;
    input.addEventListener('input', computeEstimate);
    paintRange(input);
  });
  computeEstimate();
  if (!reduceMotion) requestAnimationFrame(tickEstimator);
  else if (estVal) estVal.textContent = estTarget.toLocaleString('fr-FR');

  /* ============================================================
     SCÈNE 3D
  ============================================================ */
  const stage = $('#stage');
  const can3D = !reduceMotion && !!document.createElement('canvas').getContext('webgl');
  if (!can3D || typeof THREE === 'undefined') return;

  let W = innerWidth, H = innerHeight;
  const renderer = new THREE.WebGLRenderer({ canvas: stage, antialias: true, alpha: true, powerPreference: 'low-power' });
  renderer.setPixelRatio(Math.min(devicePixelRatio, 2));
  renderer.setSize(W, H);

  const scene = new THREE.Scene();
  const camera = new THREE.PerspectiveCamera(38, W / H, .1, 60);
  camera.position.set(0, 0, 7);

  /* ---- Texture facture ultra-détaillée (procédurale) ---- */
  function makeBillTexture() {
    const c = document.createElement('canvas');
    c.width = 512; c.height = 724;
    const x = c.getContext('2d');

    x.fillStyle = '#F7F5EE'; x.fillRect(0, 0, c.width, c.height);
    for (let i = 0; i < 1600; i++) {
      x.fillStyle = `rgba(60,50,30,${Math.random() * .05})`;
      x.fillRect(Math.random() * c.width, Math.random() * c.height, 1.2, 1.2);
    }

    // logo rond + nom fournisseur
    x.fillStyle = '#10151A';
    x.beginPath(); x.arc(c.width - 78, 64, 22, 0, 7); x.fill();
    x.fillStyle = '#F7F5EE';
    x.font = '900 20px Inter,Arial'; x.textAlign = 'center';
    x.fillText('€', c.width - 78, 71);
    x.textAlign = 'left';
    x.fillStyle = '#10151A';
    x.font = 'bold 30px Inter,Arial';
    x.fillText("FACTURE D'ÉNERGIE", 40, 74);
    x.font = '15px Inter,Arial'; x.fillStyle = '#5A6572';
    x.fillText('Client 845-2291-K · Compteur 312B', 40, 102);
    x.fillText('Période : 01/01 – 31/12 · Édition juin', 40, 124);

    // tableau
    const rows = [['Abonnement', '14,20 €'], ['Consommation', '96,40 €'], ['Transport', '28,10 €'], ['Taxes & contributions', '31,80 €']];
    let y = 176;
    for (const [l, p] of rows) {
      x.fillStyle = '#20272E'; x.font = '600 17px Inter,Arial';
      x.fillText(l, 40, y);
      x.textAlign = 'right'; x.fillText(p, c.width - 40, y); x.textAlign = 'left';
      x.strokeStyle = 'rgba(0,0,0,.09)';
      x.beginPath(); x.moveTo(40, y + 14); x.lineTo(c.width - 40, y + 14); x.stroke();
      y += 50;
    }

    // total
    y += 20;
    x.fillStyle = '#10151A'; x.fillRect(40, y, c.width - 80, 62);
    x.fillStyle = '#F7F5EE';
    x.font = 'bold 28px Inter,Arial';
    x.fillText('TOTAL À PAYER', 56, y + 39);
    x.textAlign = 'right'; x.fillText('170,50 €', c.width - 56, y + 39); x.textAlign = 'left';

    // code-barres
    const byy = y + 96;
    let bx = 44;
    while (bx < c.width - 190) {
      const w = 1 + Math.random() * 3.4;
      x.fillStyle = '#14181C';
      if (Math.random() > .42) x.fillRect(bx, byy, w, 46);
      bx += w + 1 + Math.random() * 2.4;
    }

    // bloc QR stylisé
    const qx = c.width - 132, qy = byy - 4, qs = 88;
    x.fillStyle = '#14181C'; x.fillRect(qx, qy, qs, qs);
    x.fillStyle = '#F7F5EE';
    for (let a = 0; a < 7; a++) for (let b = 0; b < 7; b++)
      if ((a * b + a + b * 3) % 3 === 0) x.fillRect(qx + 8 + a * 10.4, qy + 8 + b * 10.4, 8, 8);
    // coins de repérage QR
    [[qx + 6, qy + 6], [qx + qs - 34, qy + 6], [qx + 6, qy + qs - 34]].forEach(([px, py]) => {
      x.strokeStyle = '#F7F5EE'; x.lineWidth = 5;
      x.strokeRect(px, py, 26, 26);
    });

    // tampon hausse
    x.save(); x.translate(150, y + 150); x.rotate(-.16); x.globalAlpha = .85;
    x.fillStyle = '#C0392B'; x.font = '900 27px Inter,Arial';
    x.fillText('+ 9 %', 0, 0);
    x.strokeStyle = '#C0392B'; x.lineWidth = 3;
    x.strokeRect(-14, -33, 118, 46);
    x.restore();

    // tache café discrète
    const stain = x.createRadialGradient(90, c.height - 110, 4, 90, c.height - 110, 52);
    stain.addColorStop(0, 'rgba(120,84,40,.13)');
    stain.addColorStop(1, 'rgba(120,84,40,0)');
    x.fillStyle = stain;
    x.beginPath(); x.arc(90, c.height - 110, 52, 0, 7); x.fill();

    // perforation bas
    x.setLineDash([7, 9]); x.strokeStyle = 'rgba(0,0,0,.25)'; x.lineWidth = 2;
    x.beginPath(); x.moveTo(0, c.height - 56); x.lineTo(c.width, c.height - 56); x.stroke();
    x.setLineDash([]);
    x.fillStyle = '#8A94A0'; x.font = '11px Inter,Arial';
    x.fillText('À conserver — MyFakt lit cette page en 3 secondes.', 24, c.height - 24);

    const tex = new THREE.CanvasTexture(c);
    tex.anisotropy = 4;
    tex.encoding = THREE.sRGBEncoding;
    return tex;
  }

  const paperW = 2.6, paperH = 3.7;
  const group = new THREE.Group();
  scene.add(group);

  const billGeo = new THREE.PlaneGeometry(paperW, paperH, 42, 58);
  const billMat = new THREE.MeshStandardMaterial({ map: makeBillTexture(), roughness: .87, metalness: .02, side: THREE.DoubleSide });
  const bill = new THREE.Mesh(billGeo, billMat);
  group.add(bill);

  // positions d'origine des sommets (pour l'ondulation)
  const basePos = billGeo.attributes.position.array.slice();

  /* ---- Cadre scan ---- */
  const frameG = new THREE.Group();
  const frameMat = new THREE.MeshBasicMaterial({ color: 0x34D399 });
  const mk = (w, h, px, py) => { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, h), frameMat); m.position.set(px, py, .02); frameG.add(m); };
  mk(paperW * .95, .04, 0, paperH / 2); mk(paperW * .95, .04, 0, -paperH / 2);
  mk(.04, paperH * .95, -paperW / 2, 0); mk(.04, paperH * .95, paperW / 2, 0);
  frameG.visible = false; group.add(frameG);

  /* ---- Scanline ---- */
  const line = new THREE.Mesh(
    new THREE.PlaneGeometry(paperW * .95, .05),
    new THREE.MeshBasicMaterial({ color: 0x34D399, transparent: true })
  );
  line.visible = false; line.position.z = .03; group.add(line);

  /* ---- Particules ---- */
  const COUNT = 300;
  const seeds = [];
  for (let i = 0; i < COUNT; i++) seeds.push({ x: (Math.random() - .5) * paperW, y: (Math.random() - .5) * paperH });
  const pGeo = new THREE.BufferGeometry();
  pGeo.setAttribute('position', new THREE.BufferAttribute(new Float32Array(COUNT * 3), 3));
  const particles = new THREE.Points(pGeo, new THREE.PointsMaterial({ color: 0x34D399, size: .034, transparent: true, opacity: 0 }));
  group.add(particles);

  /* ---- Lumières ---- */
  const key = new THREE.DirectionalLight(0xffffff, 1.05); key.position.set(3, 4, 6);
  const rim = new THREE.DirectionalLight(0x34D399, .8); rim.position.set(-4, 2, -3);
  scene.add(key, rim, new THREE.AmbientLight(0xffffff, .5));

  /* ---- Progression & pointeur ---- */
  let progress = 0;
  const readProgress = () => {
    const d = document.documentElement;
    progress = d.scrollTop / Math.max(1, d.scrollHeight - d.clientHeight);
  };
  readProgress();
  addEventListener('scroll', () => { readProgress(); onScroll(); }, { passive: true });

  const pointer = { x: 0, y: 0, tx: 0, ty: 0 };
  addEventListener('pointermove', e => {
    pointer.tx = (e.clientX / W - .5) * 2;
    pointer.ty = -(e.clientY / H - .5) * 2;
  }, { passive: true });

  function layout() {
    W = innerWidth; H = innerHeight;
    camera.aspect = W / H; camera.updateProjectionMatrix();
    renderer.setSize(W, H);
    const mobile = W < 800;
    group.position.x = mobile ? 0 : 1.55;
    group.position.y = mobile ? .95 : -.15;
    group.scale.setScalar(mobile ? .76 : 1);
  }
  layout(); addEventListener('resize', layout);

  const clamp01 = v => Math.min(1, Math.max(0, v));
  const smooth = t => t * t * (3 - 2 * t);
  let visible = true;
  document.addEventListener('visibilitychange', () => visible = !document.hidden);

  const clock = new THREE.Clock();
  function tick() {
    requestAnimationFrame(tick);
    if (!visible) return;
    const t = clock.getElapsedTime();

    pointer.x += (pointer.tx - pointer.x) * .05;
    pointer.y += (pointer.ty - pointer.y) * .05;

    const pScan = smooth(clamp01((progress - .16) / (.15)));
    const pAnalyze = smooth(clamp01((progress - .32) / (.20)));
    const pEco = smooth(clamp01((progress - .54) / (.14)));
    const dissolve = smooth(clamp01((progress - .68) / (.10)));

    // Ondulation papier (vent doux), amortie quand la feuille se redresse
    const pos = billGeo.attributes.position.array;
    const wind = (1 - pScan) * .5 + .5;
    for (let i = 0; i < pos.length; i += 3) {
      const bx = basePos[i], by = basePos[i + 1];
      pos[i + 2] =
        Math.sin(bx * 1.8 + t * 1.4) * .055 * wind +
        Math.cos(by * 1.2 + t * .9) * .035 * wind;
    }
    billGeo.attributes.position.needsUpdate = true;
    billGeo.computeVertexNormals();

    // Rotations
    const straighten = pScan;
    group.rotation.z = (-.17 + pointer.x * .05) * (1 - straighten);
    group.rotation.y = (-.36 + Math.sin(t * .6) * .04) * (1 - straighten) + pointer.x * .24 * straighten;
    group.rotation.x = .09 * (1 - straighten) - pointer.y * .17 * straighten + Math.sin(t * .7) * .03 * straighten;

    billMat.transparent = true;
    billMat.opacity = 1 - dissolve * .93;
    particles.material.opacity = Math.min(1, pAnalyze * .95 + dissolve) * (dissolve < 1 ? 1 : 0);

    // Cadre + scanline
    frameG.visible = pScan > 0.02 && pScan < 0.98;
    const pulse = Math.sin(t * 6) * .5 + .5;
    line.visible = pScan > 0.08 && pScan < 0.92;
    if (line.visible) {
      line.position.y = paperH / 2 - paperH * ((t * .42) % 1);
      line.material.opacity = .55 + pulse * .4;
    }

    // Particules : extraction puis convergence
    const arr = pGeo.attributes.position.array;
    for (let i = 0; i < COUNT; i++) {
      const sd = seeds[i];
      let px = sd.x, py = sd.y, pz = .05;
      if (pAnalyze > 0) {
        const ang = sd.x * 3 + t * (.6 + pAnalyze * .8) + i * .7;
        const r = 1.15 + (i % 5) * .2;
        px += (Math.cos(ang) * r - px) * pAnalyze;
        py += (Math.sin(ang * 1.35) * r - py) * pAnalyze;
        pz = .32 * pAnalyze;
      }
      if (pEco > 0) {
        px += (-.25 - px) * pEco;
        py += (1.55 - py) * pEco;
        pz += (.7 - pz) * pEco;
      }
      arr[i * 3] = px; arr[i * 3 + 1] = py; arr[i * 3 + 2] = pz;
    }
    pGeo.attributes.position.needsUpdate = true;

    camera.position.x += (pointer.x * .38 - camera.position.x) * .04;
    camera.position.y += (pointer.y * .24 - camera.position.y) * .04;
    camera.lookAt(0, 0, 0);
    renderer.render(scene, camera);
  }

  layout();
  readProgress();
  tick();
})();
