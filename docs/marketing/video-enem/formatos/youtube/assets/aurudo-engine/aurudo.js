/*!
 * Aurudo Animation Engine — personagem articulado do AprovAura para vídeos em HTML/GSAP.
 *
 * Arquitetura: rig 2D híbrido.
 *  - Corpo: recortes da arte oficial (rig/*.webp) montados numa hierarquia de articulações
 *    (pélvis > tronco > cabeça/braços; pélvis > coxas; botas no chão).
 *  - Rosto: vetorial (SVG) sobre o visor — olhos, pálpebras, sobrancelhas e boca paramétricos.
 *  - Poses especiais (pensar, comemorar, estudar, farmar, frustrar): "cartões" com os kits
 *    oficiais inteiros, trocados no meio do movimento.
 *
 * Determinismo: tudo é função pura do tempo. `render(t)` calcula a pose a partir do roteiro
 * (clipes agendados) sem estado acumulado, então qualquer instante pode ser buscado em
 * qualquer ordem e duas renderizações produzem os mesmos quadros. Sem timers, sem Math.random.
 */
(function (global) {
  'use strict';

  const D2R = Math.PI / 180;
  const PALM_C = [381, 866]; // centro da concha da palma (peça palm_up, coordenadas do canvas)
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const lerp = (a, b, t) => a + (b - a) * t;
  const sat = (t) => clamp(t, 0, 1);
  const smooth = (t) => { t = sat(t); return t * t * (3 - 2 * t); };
  const smoother = (t) => { t = sat(t); return t * t * t * (t * (t * 6 - 15) + 10); };
  const outBack = (t, s = 1.70158) => { t = sat(t) - 1; return 1 + (s + 1) * t * t * t + s * t * t; };
  const outCubic = (t) => 1 - Math.pow(1 - sat(t), 3);
  const inCubic = (t) => Math.pow(sat(t), 3);
  const bell = (t) => (t <= 0 || t >= 1 ? 0 : Math.sin(Math.PI * t));
  const EASES = { linear: sat, smooth, smoother, outBack, outCubic, inCubic };

  // gerador pseudoaleatório com semente (mulberry32): mesma semente, mesma sequência
  function rng(seed) {
    let a = seed >>> 0;
    return () => {
      a = (a + 0x6d2b79f5) >>> 0;
      let t = a;
      t = Math.imul(t ^ (t >>> 15), t | 1);
      t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  // ruído suave 1D determinístico
  function noise1(x, seed = 1) {
    const h = (i) => { const r = rng((i * 374761393 + seed * 668265263) >>> 0); return r() * 2 - 1; };
    const i = Math.floor(x), f = x - i, u = f * f * (3 - 2 * f);
    return lerp(h(i), h(i + 1), u);
  }

  // ------------------------------------------------------------------ matrizes afins 2D
  // [a,b,c,d,e,f]: x' = a x + c y + e ; y' = b x + d y + f  (igual a CSS matrix())
  const M = {
    I: () => [1, 0, 0, 1, 0, 0],
    mul(m, n) {
      return [m[0] * n[0] + m[2] * n[1], m[1] * n[0] + m[3] * n[1], m[0] * n[2] + m[2] * n[3],
        m[1] * n[2] + m[3] * n[3], m[0] * n[4] + m[2] * n[5] + m[4], m[1] * n[4] + m[3] * n[5] + m[5]];
    },
    T: (x, y) => [1, 0, 0, 1, x, y],
    R(deg, px = 0, py = 0) {
      const r = deg * D2R, c = Math.cos(r), s = Math.sin(r);
      return [c, s, -s, c, px - c * px + s * py, py - s * px - c * py];
    },
    S: (sx, sy, px = 0, py = 0) => [sx, 0, 0, sy, px - sx * px, py - sy * py],
    ap: (m, p) => [m[0] * p[0] + m[2] * p[1] + m[4], m[1] * p[0] + m[3] * p[1] + m[5]],
    css: (m) => 'matrix(' + m.map((v) => Math.round(v * 1e5) / 1e5).join(',') + ')',
  };
  const chain = (...ms) => ms.reduce((acc, m) => M.mul(acc, m), M.I());

  // ------------------------------------------------------------------ expressões
  // olho: open (abertura), happy (0 oval -> 1 arco feliz), size, tilt (+ baixa o canto interno:
  // bravo; - levanta: preocupado), squint; boca: smile (-1 triste .. 1 sorriso), mouthOpen,
  // mouthW, mouthRound (boca em "o"); brow: opacidade da sobrancelha, browTilt, browY.
  const FACE_KEYS = ['open', 'happy', 'size', 'tilt', 'squint', 'smile', 'mouthOpen', 'mouthW', 'mouthRound',
    'brow', 'browTilt', 'browY', 'asym', 'sparkle'];
  const BASE_FACE = { open: 1, happy: 1, size: 1, tilt: 0, squint: 0, smile: 0.8, mouthOpen: 0, mouthW: 1,
    mouthRound: 0, brow: 0, browTilt: 0, browY: 0, asym: 0, sparkle: 0 };
  const EMOTIONS = {
    happy: { face: {}, body: {} },
    neutral: { face: { happy: 0, open: 0.85, smile: 0.35 }, body: {} },
    curious: { face: { happy: 0, open: 1.05, size: 1.05, smile: 0.25, mouthRound: 0.35, mouthOpen: 0.18, brow: 0.8, browTilt: -0.6, asym: 0.35 }, body: { headRot: 7 } },
    thinking: { face: { happy: 0, open: 0.9, smile: 0.05, mouthW: 0.7, brow: 0.6, browTilt: -0.3, asym: 0.25 }, body: { headRot: -5 } },
    focused: { face: { happy: 0, open: 0.55, tilt: 0.35, smile: 0.1, mouthW: 0.75, brow: 0.7, browTilt: 0.5 }, body: { lean: 2 } },
    confident: { face: { happy: 0.55, open: 0.75, tilt: 0.15, smile: 1, mouthW: 1.05, brow: 0.5, browTilt: 0.3 }, body: { headRot: -3, headDy: -4 } },
    surprised: { face: { happy: 0, open: 1.25, size: 1.12, smile: 0, mouthOpen: 0.75, mouthRound: 1, mouthW: 0.7, brow: 1, browY: -16 }, body: { headDy: -8, lean: -3 } },
    excited: { face: { happy: 1, smile: 1, mouthOpen: 0.55, mouthW: 1.12, sparkle: 1 }, body: { headDy: -6 } },
    confused: { face: { happy: 0, open: 1, smile: -0.15, mouthW: 0.8, brow: 0.9, browTilt: -0.8, asym: 1 }, body: { headRot: 9 } },
    worried: { face: { happy: 0, open: 0.9, tilt: -0.55, smile: -0.45, mouthW: 0.8, brow: 1, browTilt: -0.9 }, body: { headRot: 3, headDy: 4 } },
    sad: { face: { happy: 0, open: 0.62, tilt: -0.75, smile: -0.85, mouthW: 0.85, brow: 0.9, browTilt: -1 }, body: { headRot: 4, headDy: 10, lean: 3 } },
    angry: { face: { happy: 0, open: 0.65, tilt: 0.9, smile: -0.6, mouthW: 0.8, brow: 1, browTilt: 1 }, body: { headDy: 4 } },
    cool: { face: { happy: 0.8, open: 0.72, tilt: 0.2, smile: 1, mouthW: 1.02, asym: 0.25, brow: 0.4, browTilt: 0.35 }, body: { headRot: -3, headDy: -3 } },
    motivated: { face: { happy: 0.25, open: 0.8, tilt: 0.35, smile: 0.9, mouthW: 1.05, brow: 0.8, browTilt: 0.55 }, body: { headDy: -4 } },
    proud: { face: { happy: 1, open: 0.8, smile: 1, mouthW: 1.08 }, body: { headRot: -5, headDy: -8, lean: -3 } },
    satisfied: { face: { happy: 1, open: 0.9, smile: 0.85, mouthW: 0.95 }, body: { headRot: 3 } },
    laughing: { face: { happy: 1, smile: 1, mouthOpen: 0.9, mouthW: 1.15 }, body: { headDy: -4 } },
    celebrating: { face: { happy: 1, smile: 1, mouthOpen: 0.8, mouthW: 1.15, sparkle: 1 }, body: {} },
    idea: { face: { happy: 0, open: 1.2, size: 1.1, smile: 0.7, mouthOpen: 0.45, mouthW: 0.9, brow: 0.9, browY: -12, sparkle: 1 }, body: { headDy: -8 } },
  };

  // ------------------------------------------------------------------ rig (DOM)
  let UID = 0;
  class Rig {
    constructor(parent, opts) {
      const R = (this.R = opts.rig || global.AURUDO_RIG);
      if (!R) throw new Error('Aurudo: rig-data.js não carregado');
      this.base = (opts.assets || 'assets/aurudo-engine/rig/').replace(/\/?$/, '/');
      this.uid = ++UID;
      const el = (this.el = document.createElement('div'));
      el.className = 'aurudo';
      el.style.cssText = 'position:absolute;left:0;top:0;width:0;height:0;pointer-events:none;';
      const sh = (this.shadow = document.createElement('div'));
      sh.style.cssText = 'position:absolute;left:0;top:0;width:400px;height:64px;border-radius:50%;transform-origin:0 0;' +
        'background:radial-gradient(closest-side,rgba(60,20,120,.34),rgba(60,20,120,0));';
      el.appendChild(sh);
      const st = (this.stage = document.createElement('div'));
      st.style.cssText = 'position:absolute;left:0;top:0;width:0;height:0;transform-origin:0 0;';
      el.appendChild(st);
      this.parts = {};
      const mk = (name, info, extra) => {
        const im = document.createElement('img');
        im.src = this.base + info.src;
        im.alt = '';
        im.draggable = false;
        im.style.cssText = `position:absolute;left:0;top:0;width:${info.w}px;height:${info.h}px;transform-origin:0 0;` + (extra || '');
        st.appendChild(im);
        return im;
      };
      for (const [name, info] of Object.entries(R.parts)) this.parts[name] = mk(name, info);
      // peças da v2 substituídas (coxas raster, braços sem cotovelo)
      for (const n of ['thigh_l', 'thigh_r', 'wave_fore', 'sleeve_r', 'sleeve_up_far']) if (this.parts[n]) this.parts[n].style.display = 'none';
      // braço esquerdo pendurado: espelho do direito (a arte só tem um braço baixo)
      this.parts.sleeve_l_up = mk('sleeve_l_up', R.parts.sleeve_up_far);
      this.parts.sleeve_l_lo = mk('sleeve_l_lo', R.parts.sleeve_lo);
      this.parts.glove_l = mk('glove_l', R.parts.glove_r);
      this.parts.glove_l_point = mk('glove_l_point', R.parts.glove_point);
      // mãos abertas com a palma para cima (farmAura); a esquerda é o espelho da direita
      if (R.parts.palm_up) { this.parts.palm_l = mk('palm_l', R.parts.palm_up); this.parts.palm_up.style.visibility = this.parts.palm_l.style.visibility = 'hidden'; }
      this.hidden = new Set(opts.hide || []);
      // rosto vetorial
      const ns = 'http://www.w3.org/2000/svg';
      const svg = (this.face = document.createElementNS(ns, 'svg'));
      svg.setAttribute('viewBox', '0 0 1254 1254');
      svg.setAttribute('width', '1254');
      svg.setAttribute('height', '1254');
      svg.style.cssText = 'position:absolute;left:0;top:0;overflow:visible;transform-origin:0 0;';
      const u = this.uid;
      svg.innerHTML =
        `<defs><clipPath id="au-visor-${u}"><path d="${R.visor}"/></clipPath>` +
        `<filter id="au-glow-${u}" x="-60%" y="-60%" width="220%" height="220%">` +
        `<feGaussianBlur in="SourceAlpha" stdDeviation="9" result="b"/>` +
        `<feFlood flood-color="#8b5cf6" flood-opacity="1"/><feComposite in2="b" operator="in" result="g"/>` +
        `<feGaussianBlur in="SourceAlpha" stdDeviation="3" result="b2"/>` +
        `<feFlood flood-color="#c4b5fd" flood-opacity="1"/><feComposite in2="b2" operator="in" result="g2"/>` +
        `<feMerge><feMergeNode in="g"/><feMergeNode in="g"/><feMergeNode in="g2"/><feMergeNode in="SourceGraphic"/></feMerge></filter></defs>` +
        `<g clip-path="url(#au-visor-${u})"><g filter="url(#au-glow-${u})" fill="#f6f2ff" stroke="#f6f2ff" stroke-linejoin="round" stroke-linecap="round">` +
        `<path class="au-eye-a"/><path class="au-eye-b"/><path class="au-brow-a" fill="none"/><path class="au-brow-b" fill="none"/>` +
        `<path class="au-mouth"/><g class="au-spark" stroke="none"><path class="au-spark-a"/><path class="au-spark-b"/></g></g></g>`;
      st.appendChild(svg);
      // pernas e short vetoriais: deformam sem costura e dobram o joelho
      const lg = (this.legs = document.createElementNS(ns, 'svg'));
      lg.setAttribute('viewBox', '0 0 1254 1254');
      lg.setAttribute('width', '1254');
      lg.setAttribute('height', '1254');
      lg.style.cssText = 'position:absolute;left:0;top:0;overflow:visible;transform-origin:0 0;z-index:2;';
      const gstops = (rimL, rimR) => `<stop offset="0" stop-color="${rimL}"/><stop offset=".1" stop-color="#181538"/><stop offset=".38" stop-color="#2c2d5c"/><stop offset=".5" stop-color="#34366a"/>` +
        `<stop offset=".78" stop-color="#1b1c48"/><stop offset=".93" stop-color="#26379e"/><stop offset="1" stop-color="${rimR}"/>`;
      lg.innerHTML = `<defs><linearGradient id="au-lga-${u}" gradientUnits="userSpaceOnUse">${gstops('#6a2cf0', '#1d3fe0')}</linearGradient>` +
        `<linearGradient id="au-lgb-${u}" gradientUnits="userSpaceOnUse">${gstops('#2a3fd8', '#1aa2ff')}</linearGradient>` +
        `<linearGradient id="au-sh-${u}" gradientUnits="userSpaceOnUse" x1="450" y1="0" x2="855" y2="0"><stop offset="0" stop-color="#5a24e0"/>` +
        `<stop offset=".07" stop-color="#211c50"/><stop offset=".5" stop-color="#2b2c5e"/><stop offset=".9" stop-color="#1d2672"/><stop offset="1" stop-color="#1890ff"/></linearGradient></defs>` +
        `<path class="au-leg-b" fill="none" stroke="url(#au-lgb-${u})" stroke-linecap="round"/>` +
        `<path class="au-leg-a" fill="none" stroke="url(#au-lga-${u})" stroke-linecap="round"/>` +
        `<path class="au-shorts" fill="url(#au-sh-${u})"/>`;
      st.appendChild(lg);
      this.lg = { a: lg.querySelector('.au-leg-a'), b: lg.querySelector('.au-leg-b'), sh: lg.querySelector('.au-shorts'),
        ga: lg.querySelector('#au-lga-' + u), gb: lg.querySelector('#au-lgb-' + u) };
      // antebraços vetoriais para o gesto de farmar Aura: apontados para a câmera, o tubo da manga
      // encurta pela perspectiva sem deformar a arte raster
      const fa = (this.foreV = document.createElementNS(ns, 'svg'));
      fa.setAttribute('viewBox', '0 0 1254 1254');
      fa.setAttribute('width', '1254');
      fa.setAttribute('height', '1254');
      fa.style.cssText = 'position:absolute;left:0;top:0;overflow:visible;transform-origin:0 0;z-index:24;visibility:hidden;';
      const fstops = '<stop offset="0" stop-color="#fdfbff"/><stop offset=".45" stop-color="#f3eefc"/><stop offset=".8" stop-color="#d9ccf1"/><stop offset=".94" stop-color="#b9a6e6"/><stop offset="1" stop-color="#9fd3ff"/>';
      fa.innerHTML = `<defs><linearGradient id="au-fr-${u}" gradientUnits="userSpaceOnUse">${fstops}</linearGradient>` +
        `<linearGradient id="au-fl-${u}" gradientUnits="userSpaceOnUse">${fstops}</linearGradient></defs>` +
        `<line class="au-fore-r" stroke="url(#au-fr-${u})" stroke-linecap="round"/><line class="au-fore-l" stroke="url(#au-fl-${u})" stroke-linecap="round"/>`;
      st.appendChild(fa);
      this.fv = { r: fa.querySelector('.au-fore-r'), l: fa.querySelector('.au-fore-l'), gr: fa.querySelector('#au-fr-' + u), gl: fa.querySelector('#au-fl-' + u) };
      // brilhos secundários na cabeça: luz que corre no anel de Aura e cintilar da estrela
      const gl = (this.glow = document.createElementNS(ns, 'svg'));
      gl.setAttribute('viewBox', '0 0 1254 1254');
      gl.setAttribute('width', '1254');
      gl.setAttribute('height', '1254');
      gl.style.cssText = 'position:absolute;left:0;top:0;overflow:visible;transform-origin:0 0;z-index:22;mix-blend-mode:screen;';
      gl.innerHTML = `<defs><radialGradient id="au-gl-${u}"><stop offset="0" stop-color="#ffffff" stop-opacity="1"/><stop offset=".35" stop-color="#bff3ff" stop-opacity=".7"/>` +
        `<stop offset="1" stop-color="#7dd3fc" stop-opacity="0"/></radialGradient></defs>` +
        `<ellipse class="au-glint" rx="46" ry="16" fill="url(#au-gl-${u})"/>` +
        `<path class="au-star" fill="url(#au-gl-${u})"/>` +
        (opts.debugRing ? `<ellipse class="au-ringdbg" fill="none" stroke="red" stroke-width="3"/>` : '');
      st.appendChild(gl);
      this.gl = { glint: gl.querySelector('.au-glint'), star: gl.querySelector('.au-star'), dbg: gl.querySelector('.au-ringdbg') };
      // efeitos independentes do corpo: interrogações (pensar) e confete (comemorar), da arte oficial
      this.fx = {};
      const fxImg = (name, card, layer, parent) => {
        const c = (R.cards || {})[card];
        const L = c && c.layers.find((x) => x.name === layer);
        if (!L) return;
        const im = document.createElement('img');
        im.src = this.base + L.src;
        im.alt = '';
        im.style.cssText = `position:absolute;left:0;top:0;width:${L.w}px;height:${L.h}px;transform-origin:0 0;opacity:0;z-index:30;`;
        parent.appendChild(im);
        this.fx[name] = { el: im, L, card: c };
      };
      fxImg('marks', 'think', 'particles', st);
      fxImg('burst', 'celebrate', 'particles', el);
      // energias opcionais sobre as palmas (farmAura energy)
      this.fx.energy = ['R', 'L'].map(() => {
        const d = document.createElement('div');
        d.style.cssText = 'position:absolute;left:0;top:0;width:74px;height:74px;margin:-37px 0 0 -37px;border-radius:50%;opacity:0;z-index:31;' +
          'background:radial-gradient(circle at 40% 38%,#fff 0,#f1ebff 16%,#c4b5fd 34%,#8b5cf6 58%,rgba(124,58,237,.35) 72%,rgba(124,58,237,0) 74%);' +
          'box-shadow:0 0 26px 8px rgba(139,92,246,.45),0 0 60px 18px rgba(125,211,252,.22);';
        st.appendChild(d);
        return d;
      });
      for (const n of opts.hide || []) if (this.parts[n]) this.parts[n].style.opacity = 0;
      this.f = {
        eyeA: svg.querySelector('.au-eye-a'), eyeB: svg.querySelector('.au-eye-b'),
        browA: svg.querySelector('.au-brow-a'), browB: svg.querySelector('.au-brow-b'),
        mouth: svg.querySelector('.au-mouth'), spark: svg.querySelector('.au-spark'),
        sparkA: svg.querySelector('.au-spark-a'), sparkB: svg.querySelector('.au-spark-b'),
      };
      // cartões de pose
      this.cards = {};
      for (const [cname, c] of Object.entries(R.cards || {})) {
        const box = document.createElement('div');
        box.style.cssText = 'position:absolute;left:0;top:0;width:0;height:0;transform-origin:0 0;opacity:0;';
        const layers = {};
        for (const L of c.layers) {
          const im = document.createElement('img');
          im.src = this.base + L.src;
          im.alt = '';
          im.style.cssText = `position:absolute;left:0;top:0;width:${L.w}px;height:${L.h}px;transform-origin:0 0;`;
          box.appendChild(im);
          layers[L.name] = { el: im, info: L };
        }
        el.appendChild(box);
        this.cards[cname] = { box, layers, info: c };
      }
      this.props = [];
      parent.appendChild(el);
    }

    placePart(name, m, info, z) {
      const el = this.parts[name];
      info = info || this.R.parts[name];
      el.style.transform = M.css(M.mul(m, M.T(info.x, info.y)));
      el.style.zIndex = z;
    }

    draw(p) {
      const R = this.R, J = R.joints, C = R.center, G = R.ground;
      const s = p.scale, fv = p.fvis;
      // palco: canvas 1254 -> mundo (espelhado pela direção)
      const stageM = [s * fv, 0, 0, s, p.x - s * fv * C, p.y - s * G - p.lift * s];
      this.stage.style.transform = M.css(stageM);
      this.stage.style.opacity = p.rigAlpha;
      const sw = 400 * s * p.shadowW, shh = 64 * s * p.shadowW;
      this.shadow.style.transform = `translate(${p.x - sw / 2 + p.shadowDx * s * Math.sign(fv || 1)}px,${p.y - shh / 2}px)`;
      this.shadow.style.width = sw + 'px';
      this.shadow.style.height = shh + 'px';
      this.shadow.style.opacity = p.shadowA * p.visible;
      this.el.style.opacity = p.visible;

      // hierarquia. tn = quanto o corpo está virado para a direção em que olha (0 = 3/4 da arte)
      const tn = p.turn || 0;
      const Wj = J.waist, N = J.neck;
      const P = chain(M.T(p.pelvis.dx, p.pelvis.dy), M.R(p.pelvis.rot, Wj[0], Wj[1]));
      const T = chain(P, M.R(p.torso.rot, Wj[0], Wj[1]), M.S(p.torso.sx * (1 - 0.035 * tn), p.torso.sy, Wj[0], Wj[1]));
      const Hd = chain(T, M.T(p.head.dx + 9 * tn, p.head.dy), M.R(p.head.rot + 1.2 * tn, N[0], N[1]));
      const flip = fv < 0;
      const logoC = R.parts.logo.pivot;
      // braço direito (lado de perto): ombro -> cotovelo -> punho
      const aR = p.armR, aL = p.armL;
      const armR = chain(T, M.T(10 * tn, 0), M.R(aR.e, J.shoulder_r[0], J.shoulder_r[1]));
      // fs: encurtamento do antebraço apontado para a câmera (escala só ao longo do antebraço; a mão não deforma)
      const E = J.elbow_r, W = J.wrist_r, AX = Math.atan2(W[1] - E[1], W[0] - E[0]) / D2R;
      const fsM = (f) => (f === 1 ? M.I() : chain(M.R(AX, E[0], E[1]), M.S(f, 1, E[0], E[1]), M.R(-AX, E[0], E[1])));
      const wT = (f) => M.T((f - 1) * (W[0] - E[0]), (f - 1) * (W[1] - E[1]));
      const fR = aR.fs == null ? 1 : aR.fs, fL = aL.fs == null ? 1 : aL.fs;
      const elbR = chain(armR, M.R(-aR.el, E[0], E[1]));
      const foreR = chain(elbR, fsM(fR));
      const gloveR = chain(elbR, wT(fR), M.R(aR.wr, W[0], W[1]));
      // braço esquerdo: pendurado (espelho do direito, atrás do tronco) ou erguido (arte do aceno)
      const SWAP = 76;
      const kitL = aL.kit || (aL.e >= SWAP ? 'wave' : 'down');
      const auto = !aL.kit;
      const eDown = auto ? aL.e + 12 * smooth((aL.e - 50) / (SWAP - 50)) : aL.e;
      const eUp = auto ? (aL.e - SWAP) - 24 * (1 - smooth((aL.e - SWAP) / 26)) : aL.e - SWAP;
      const MIR = [-1, 0, 0, 1, J.shoulder_r[0] + J.shoulder_l_down[0], 0];
      const armLd = chain(T, M.T(-14 * tn, 0), M.R(-eDown, J.shoulder_l_down[0], J.shoulder_l_down[1]), MIR);
      const elbL = chain(armLd, M.R(-aL.el, E[0], E[1]));
      const foreLd = chain(elbL, fsM(fL));
      const gloveL = chain(elbL, wT(fL), M.R(aL.wr, W[0], W[1]));
      // palma para cima: presa ao punho, orientação própria (o punho compensa a rotação do antebraço)
      const palmM = (g, mir, a) => { const q = M.ap(g, W), k = a.ps || 1; return chain(M.T(q[0], q[1]), M.S(mir ? -k : k, k), M.R(a.pt || 0), M.T(-W[0], -W[1])); };
      const palmR = palmM(gloveR, false, aR), palmL = palmM(gloveL, true, aL);
      const armLu = chain(T, M.R(-eUp, J.shoulder_l[0], J.shoulder_l[1]));
      const foreLu = chain(armLu, M.R(-aL.elw, J.elbow_l[0], J.elbow_l[1]));
      const handLu = chain(foreLu, M.R(aL.wr, J.wrist_l[0], J.wrist_l[1]));
      this.mats = { P, T, Hd, armR, foreR, gloveR, armLd, foreLd, gloveL, armLu, foreLu, handLu, palmR, palmL, stage: stageM };

      const z = { boot_r: 3, boot_l: 4, pack_far: 5, sleeve_l_up: 6, sleeve_l_lo: 7, glove_l: 7, glove_l_point: 7, torso: 8, logo: 9,
        wave_up: 10, wave_lo: 11, wave_hand: 12, wave_cuff: 13, strap: 14, sleeve_up: 15, sleeve_lo: 16, glove_r: 17, glove_point: 17, head: 20, face: 21 };
      if (p.armRFront) { z.sleeve_up = 23; z.sleeve_lo = 24; z.glove_r = 25; z.glove_point = 25; }
      if (p.armLFront) { z.sleeve_l_lo = 23; z.glove_l = 24; z.glove_l_point = 24; }
      if (p.armLFront === 'all') z.sleeve_l_up = 22;
      // braço erguido passa na frente do capacete (senão a mão some atrás do halo)
      if (kitL === 'wave' && aL.e > SWAP + 4) { z.wave_up = 26; z.wave_lo = 27; z.wave_hand = 28; z.wave_cuff = 29; }

      // botas no chão (pé = sola); pernas vetoriais do quadril ao topo da bota
      const Bm = {};
      for (const [k, boot, f] of [['a', 'boot_l', p.footA], ['b', 'boot_r', p.footB]]) {
        const bi = R.parts[boot];
        const sole = [bi.x + bi.w / 2, G];
        Bm[k] = chain(M.T(f.dx, f.dy), M.R(f.rot, sole[0], sole[1]));
        this.placePart(boot, Bm[k], null, z[boot]);
      }
      this.drawLegs(P, Bm);
      this.placePart('torso', T, null, z.torso);
      if (this.parts.pack_far) { this.placePart('pack_far', T, null, z.pack_far); this.parts.pack_far.style.clipPath = p.packClip > 0.1 ? `inset(0 0 ${p.packClip}% 0)` : ''; }
      const LT = chain(T, M.T(20 * tn + 5 * (p.twist || 0), 0), M.S((1 - 0.1 * tn) * (flip ? -1 : 1), 1, logoC[0], logoC[1]));
      this.placePart('logo', LT, null, z.logo);
      this.placePart('sleeve_up', armR, null, z.sleeve_up);
      this.placePart('sleeve_lo', foreR, null, z.sleeve_lo);
      this.placePart('glove_r', gloveR, null, z.glove_r);
      this.placePart('glove_point', gloveR, null, z.glove_point);
      this.parts.glove_point.style.opacity = aR.point || 0;
      this.placePart('head', Hd, null, z.head);
      const show = (n, on) => { this.parts[n].style.visibility = on ? 'visible' : 'hidden'; };
      const dn = kitL === 'down';
      for (const n of ['sleeve_l_up', 'sleeve_l_lo', 'glove_l', 'glove_l_point']) show(n, dn);
      for (const n of ['wave_up', 'wave_lo', 'wave_hand', 'wave_cuff', 'strap']) show(n, !dn);
      show('glove_point', (aR.point || 0) > 0.001);
      this.placePart('sleeve_l_up', armLd, R.parts.sleeve_up_far, z.sleeve_l_up);
      this.placePart('sleeve_l_lo', foreLd, R.parts.sleeve_lo, z.sleeve_l_lo);
      this.placePart('glove_l', gloveL, R.parts.glove_r, z.glove_l);
      this.placePart('glove_l_point', gloveL, R.parts.glove_point, z.glove_l_point);
      this.parts.glove_l_point.style.opacity = aL.point || 0;
      if (dn) show('glove_l_point', (aL.point || 0) > 0.001);
      // troca punho -> palma aberta: o punho gira (achata) e some, a palma abre por cima
      if (this.parts.palm_up) {
        for (const [g, pn, gm, pm, a, zz] of [['glove_r', 'palm_up', gloveR, palmR, aR, z.glove_r], ['glove_l', 'palm_l', gloveL, palmL, aL, z.glove_l]]) {
          const v = a.palm || 0;
          if (!this.hidden.has(g)) this.parts[g].style.opacity = v > 0 ? 1 - smooth((v - 0.1) / 0.45) : '';
          if (v > 0) this.placePart(g, chain(gm, M.S(1, 1 - 0.3 * smooth(v / 0.55), W[0], W[1])), R.parts.glove_r, zz);
          show(pn, v > 0.001 && (pn === 'palm_up' || dn));
          if (v > 0.001) {
            this.placePart(pn, chain(pm, M.S(1, 0.7 + 0.3 * smooth((v - 0.3) / 0.6), W[0], W[1])), R.parts.palm_up, zz + 1);
            this.parts[pn].style.opacity = smooth((v - 0.3) / 0.45);
          }
        }
      }
      // antebraço vetorial (vf): substitui a manga raster quando o antebraço aponta para a câmera
      const vR = aR.vf || 0, vL = dn ? aL.vf || 0 : 0;
      this.foreV.style.visibility = vR > 0.001 || vL > 0.001 ? 'visible' : 'hidden';
      if (vR > 0.001 || vL > 0.001) {
        for (const [ln, gr, a, am, gm, v, sn, part] of [[this.fv.r, this.fv.gr, aR, armR, gloveR, vR, 1, 'sleeve_lo'], [this.fv.l, this.fv.gl, aL, armLd, gloveL, vL, -1, 'sleeve_l_lo']]) {
          const e0 = M.ap(am, E), w0 = M.ap(gm, W);
          const dx = w0[0] - e0[0], dy = w0[1] - e0[1], dl = Math.hypot(dx, dy) || 1;
          const r = 41;
          // encurta um pouco antes do punho (a luva cobre a ponta) e nunca degenera
          const x2 = e0[0] + dx * 0.92 + 0.01, y2 = e0[1] + dy * 0.92;
          ln.setAttribute('x1', e0[0]); ln.setAttribute('y1', e0[1]); ln.setAttribute('x2', x2); ln.setAttribute('y2', y2);
          ln.setAttribute('stroke-width', 2 * r);
          ln.style.opacity = v;
          // gradiente perpendicular ao antebraço: luz do alto/fora, sombra lavanda embaixo, borda ciano
          let nx = -dy / dl, ny = dx / dl;
          if (ny > 0) { nx = -nx; ny = -ny; }
          const mx = (e0[0] + x2) / 2, my = (e0[1] + y2) / 2;
          gr.setAttribute('x1', mx + nx * r); gr.setAttribute('y1', my + ny * r);
          gr.setAttribute('x2', mx - nx * r); gr.setAttribute('y2', my - ny * r);
          if (!this.hidden.has(part)) this.parts[part].style.opacity = v > 0.001 ? 1 - v : '';
        }
      } else for (const part of ['sleeve_lo', 'sleeve_l_lo']) if (!this.hidden.has(part)) this.parts[part].style.opacity = '';
      this.placePart('wave_up', armLu, null, z.wave_up);
      this.placePart('wave_lo', foreLu, null, z.wave_lo);
      this.placePart('wave_hand', handLu, null, z.wave_hand);
      this.placePart('wave_cuff', foreLu, null, z.wave_cuff);
      this.placePart('strap', T, null, z.strap);
      this.face.style.transform = M.css(Hd);
      this.face.style.zIndex = z.face;
      this.drawFace(p.face, p.blink, flip, tn);
      this.drawGlow(p, Hd);
      this.drawFx(p, Hd);
      this.drawCards(p, stageM);
      for (const pr of this.props) this.drawProp(pr, p);
    }

    drawLegs(P, Bm) {
      const R = this.R, J = R.joints;
      this.legs.style.transform = 'none';
      const legs = [['a', J.hip_l, J.knee_l, 150, this.lg.a, this.lg.ga], ['b', J.hip_r, J.knee_r, 146, this.lg.b, this.lg.gb]];
      for (const [k, hip, knee, w, path, grad] of legs) {
        const h = M.ap(P, [hip[0], hip[1] - 26]);
        const kn = M.ap(Bm[k], [knee[0], knee[1] + 22]);
        const dx = kn[0] - h[0], dy = kn[1] - h[1];
        const L = Math.hypot(dx, dy) || 1;
        const L0 = knee[1] + 22 - (hip[1] - 26) + 0.001;
        const ux = dx / L, uy = dy / L;
        // normal apontando para a frente do corpo (+x do canvas): o joelho dobra para a frente
        let nx = -uy, ny = ux;
        if (nx < 0) { nx = -nx; ny = -ny; }
        const bend = clamp((L0 - L) * 1.5, 0, 46);
        const mx = (h[0] + kn[0]) / 2 + nx * bend, my = (h[1] + kn[1]) / 2 + ny * bend;
        path.setAttribute('d', `M${h[0]},${h[1]} Q${mx},${my} ${kn[0]},${kn[1]}`);
        path.setAttribute('stroke-width', w);
        const gx = (h[0] + kn[0]) / 2 + nx * bend * 0.5, gy = (h[1] + kn[1]) / 2 + ny * bend * 0.5;
        grad.setAttribute('x1', gx - (w / 2) * nx); grad.setAttribute('y1', gy - (w / 2) * ny);
        grad.setAttribute('x2', gx + (w / 2) * nx); grad.setAttribute('y2', gy + (w / 2) * ny);
      }
      const q = (x, y) => M.ap(P, [x, y]).map((v) => Math.round(v * 10) / 10).join(',');
      // fundo do short entre as pernas (a barra do moletom cobre o topo; as pernas cobrem as laterais)
      this.lg.sh.setAttribute('d', `M${q(520, 880)} L${q(770, 880)} L${q(772, 936)} Q${q(650, 922)} ${q(522, 936)} Z`);
    }

    drawGlow(p, Hd) {
      const R = this.R, rg = R.ring, t = p.t;
      if (!rg) return;
      this.glow.style.transform = M.css(Hd);
      // a luz percorre o arco da frente do anel em ~3,5 s, a cada 7 s, e some nas pontas
      const per = 7, run = 3.5, ph = ((t % per) + per) % per;
      const u = ph / run;
      const th = (0.08 + 0.84 * sat(u)) * Math.PI; // 0..pi = metade de baixo (frente)
      const cr = Math.cos(rg.rot * D2R), sr = Math.sin(rg.rot * D2R);
      const ex = rg.a * Math.cos(th), ey = rg.b * Math.sin(th);
      const gx = rg.c[0] + ex * cr - ey * sr, gy = rg.c[1] + ex * sr + ey * cr;
      const tang = Math.atan2(rg.b * Math.cos(th) * cr + rg.a * Math.sin(th) * sr, -rg.a * Math.sin(th) * cr - rg.b * Math.cos(th) * sr) / D2R;
      this.gl.glint.setAttribute('transform', `translate(${gx},${gy}) rotate(${tang})`);
      this.gl.glint.style.opacity = u < 1 ? 0.55 * bell(sat(u)) : 0;
      const [sx, sy] = R.star;
      const pulse = 0.5 + 0.5 * Math.sin((2 * Math.PI * t) / 2.6);
      const r = 62 * (0.9 + 0.12 * pulse), k = r * 0.16;
      this.gl.star.setAttribute('d', `M${sx},${sy - r} Q${sx + k},${sy - k} ${sx + r},${sy} Q${sx + k},${sy + k} ${sx},${sy + r} Q${sx - k},${sy + k} ${sx - r},${sy} Q${sx - k},${sy - k} ${sx},${sy - r} Z`);
      this.gl.star.setAttribute('transform', `rotate(${4 * Math.sin(t * 0.7)} ${sx} ${sy})`);
      this.gl.star.style.opacity = 0.12 + 0.3 * pulse;
      if (this.gl.dbg) {
        this.gl.dbg.setAttribute('cx', rg.c[0]); this.gl.dbg.setAttribute('cy', rg.c[1]);
        this.gl.dbg.setAttribute('rx', rg.a); this.gl.dbg.setAttribute('ry', rg.b);
        this.gl.dbg.setAttribute('transform', `rotate(${rg.rot} ${rg.c[0]} ${rg.c[1]})`);
      }
    }

    drawFx(p, Hd) {
      const fx = p.fx || {};
      const en = fx.energy;
      this.fx.energy.forEach((d, i) => {
        if (!en || en.a <= 0) { d.style.opacity = 0; return; }
        const q = this.point(i ? 'palmUpL' : 'palmUpR');
        const ph = p.t * 2.1 + i * 2.3;
        const s = (en.s || 1) * (1 + 0.06 * Math.sin(p.t * 3.3 + i));
        d.style.transform = `translate(${q[0] + 3 * Math.sin(ph * 0.7)}px,${q[1] - 74 - 6 * Math.sin(ph)}px) scale(${s})`;
        d.style.opacity = en.a;
      });
      const R = this.R;
      const flip = p.fvis < 0;
      const m = this.fx.marks;
      if (m) {
        const st = fx.marks;
        if (!st || st.a <= 0) m.el.style.opacity = 0;
        else {
          const I = m.card, L = m.L, k = I.k * 1.05;
          const toRig = chain(M.T(R.center - 28, R.ground - 1), M.S(k, k), M.T(-I.anchor[0], -I.anchor[1]));
          const cx = L.x + L.w / 2, cy = L.y + L.h / 2;
          const mm = chain(Hd, toRig, M.T(0, st.dy || 0), M.S((st.s || 1) * (flip ? -1 : 1), st.s || 1, cx, cy), M.T(L.x, L.y));
          m.el.style.transform = M.css(mm);
          m.el.style.opacity = st.a;
        }
      }
      const b = this.fx.burst;
      if (b) {
        const st = fx.burst;
        if (!st || st.a <= 0) b.el.style.opacity = 0;
        else {
          const s = p.scale, fv = p.fvis, L = b.L, k = b.card.k * 1.1 * (st.s || 1);
          const W0 = [s * fv, 0, 0, s, p.x - s * fv * R.center, p.y - s * R.ground];
          const cx = L.x + L.w / 2, cy = L.y + L.h / 2;
          const mm = chain(W0, M.T(R.center + 10, 660 + (st.dy || 0)), M.R(st.rot || 0), M.S(k, k), M.T(-cx, -cy), M.T(L.x, L.y));
          b.el.style.transform = M.css(mm);
          b.el.style.opacity = st.a * p.visible;
        }
      }
    }

    drawFace(f, blink, flip, tn = 0) {
      const F = this.R.face;
      // olhar: em espelho, o "para a direita" da tela vira esquerda no canvas
      const lx = clamp(f.lookX, -1, 1) * (flip ? -1 : 1), ly = clamp(f.lookY, -1, 1);
      const ox = lx * 42 + 30 * tn, oy = ly * 26;
      const open = Math.max(0, f.open * (1 - blink));
      const eye = (c, w, h, inner, asymK) => {
        const cx = c[0] + ox, cy = c[1] + oy;
        const sz = f.size * (1 + asymK);
        const W2 = (w * sz) / 2;
        const happy = sat(f.happy);
        const hh = h * sz;
        // topo: arco para cima; base: para baixo (oval) ou para cima (arco feliz)
        const a = hh * lerp(open, 1.15, happy * 0) * (1 - 0.35 * f.squint);
        const top = a * (happy > 0 ? lerp(1, 1.25, happy) : 1);
        const th = hh * 0.62; // espessura do arco feliz
        const bOval = hh * open * (1 - 0.35 * f.squint);
        const bHappy = -(top - th);
        const b = lerp(bOval, bHappy, happy);
        const legY = cy + happy * hh * 0.55;
        const ti = f.tilt * hh * 0.9; // + baixa o canto interno
        const Lx = cx - W2, Rx = cx + W2;
        const tiltL = inner === 'right' ? 0 : ti, tiltR = inner === 'right' ? ti : 0;
        const k = 4 / 3;
        const blinkSquash = happy * blink;
        const yy = (y) => lerp(y, legY + (top - th) * -0.2, blinkSquash);
        return `M${Lx},${yy(legY)} C${Lx},${yy(legY - top * k + tiltL)} ${Rx},${yy(legY - top * k + tiltR)} ${Rx},${yy(legY)}` +
          ` C${Rx},${yy(legY + b * k)} ${Lx},${yy(legY + b * k)} ${Lx},${yy(legY)} Z`;
      };
      const asym = f.asym * 0.12;
      this.f.eyeA.setAttribute('d', eye(F.eye_l, 150 * (1 + 0.04 * tn), 58, 'right', asym));
      this.f.eyeB.setAttribute('d', eye(F.eye_r, 126 * (1 - 0.2 * tn), 54, 'left', -asym));
      const sw = 6 + 4 * sat(f.happy);
      this.f.eyeA.setAttribute('stroke-width', sw);
      this.f.eyeB.setAttribute('stroke-width', sw);
      // sobrancelhas: traços luminosos acima dos olhos
      const brow = (c, w, inner) => {
        const cx = c[0] + ox, cy = c[1] + oy - 92 * f.size + f.browY;
        const t = f.browTilt * 16 * (inner === 'right' ? 1 : -1);
        return `M${cx - w / 2},${cy - t} Q${cx},${cy - 12} ${cx + w / 2},${cy + t}`;
      };
      this.f.browA.setAttribute('d', brow(F.eye_l, 92, 'right'));
      this.f.browB.setAttribute('d', brow(F.eye_r, 78, 'left'));
      for (const b of [this.f.browA, this.f.browB]) {
        b.setAttribute('stroke-width', 13);
        b.style.opacity = sat(f.brow);
      }
      // boca
      const mc = [F.mouth[0] + ox * 0.9, F.mouth[1] + oy * 0.8];
      const mw = 42 * f.mouthW * (1 - 0.45 * f.mouthRound);
      const sm = f.smile * 16;
      const mo = f.mouthOpen * 44;
      let d;
      if (mo < 2) {
        d = `M${mc[0] - mw},${mc[1] - sm * 0.4} Q${mc[0]},${mc[1] + sm} ${mc[0] + mw},${mc[1] - sm * 0.4}`;
        this.f.mouth.setAttribute('fill', 'none');
        this.f.mouth.setAttribute('stroke-width', 9);
      } else {
        const r = f.mouthRound;
        const topY = mc[1] - sm * 0.35 * (1 - r) - mo * 0.25 * r;
        const botY = mc[1] + sm * 0.5 * (1 - r) + mo;
        d = `M${mc[0] - mw},${topY} Q${mc[0]},${topY + (1 - r) * sm * 0.4 - r * mo * 0.4} ${mc[0] + mw},${topY}` +
          ` C${mc[0] + mw},${botY + mo * 0.2} ${mc[0] - mw},${botY + mo * 0.2} ${mc[0] - mw},${topY} Z`;
        this.f.mouth.setAttribute('fill', '#f6f2ff');
        this.f.mouth.setAttribute('stroke-width', 6);
      }
      this.f.mouth.setAttribute('d', d);
      // brilhos nos olhos (empolgado / ideia)
      const sp = sat(f.sparkle);
      this.f.spark.style.opacity = sp;
      const star = (c, r) => {
        const [x, y] = c;
        return `M${x},${y - r} Q${x + r * 0.18},${y - r * 0.18} ${x + r},${y} Q${x + r * 0.18},${y + r * 0.18} ${x},${y + r} Q${x - r * 0.18},${y + r * 0.18} ${x - r},${y} Q${x - r * 0.18},${y - r * 0.18} ${x},${y - r} Z`;
      };
      this.f.sparkA.setAttribute('d', star([F.eye_l[0] + 80 + ox, F.eye_l[1] - 60 + oy], 20 * sp));
      this.f.sparkB.setAttribute('d', star([F.eye_r[0] + 70 + ox, F.eye_r[1] - 64 + oy], 15 * sp));
    }

    drawCards(p, stageM) {
      const R = this.R;
      for (const [cname, c] of Object.entries(this.cards)) {
        const st = p.cards[cname];
        if (!st || st.alpha <= 0) { c.box.style.opacity = 0; c.box.style.visibility = 'hidden'; continue; }
        const I = c.info;
        const k = I.k * (st.k || 1);
        // cartão -> canvas do rig: escala k ao redor da âncora (pés), levada a (centro, chão)
        const toRig = chain(M.T(R.center + (st.dx || 0), R.ground + (st.dy || 0)), M.S(k, k), M.T(-I.anchor[0], -I.anchor[1]));
        const fv = p.fvis;
        const s = p.scale;
        // cartões não espelham a camiseta: invertidos só quando virado para a esquerda
        const W = [s * fv, 0, 0, s, p.x - s * fv * R.center, p.y - s * R.ground - p.lift * s];
        const base = M.mul(W, toRig);
        c.box.style.visibility = 'visible';
        c.box.style.opacity = st.alpha * p.visible;
        c.box.style.transform = 'none';
        for (const [lname, L] of Object.entries(c.layers)) {
          const tr = st.parts && st.parts[lname];
          let m = base;
          if (tr) {
            const pv = L.info.pivot || [0, 0];
            m = chain(base, M.T(tr.dx || 0, tr.dy || 0), M.R(tr.rot || 0, pv[0], pv[1]), M.S(tr.s || 1, tr.s || 1, pv[0], pv[1]));
          }
          L.el.style.transform = M.css(M.mul(m, M.T(L.info.x, L.info.y)));
          L.el.style.opacity = tr && tr.alpha != null ? tr.alpha : 1;
        }
      }
    }

    // pontos do corpo no canvas (para prender objetos)
    point(name) {
      const m = this.mats;
      const pts = {
        handL: [m.handLu, [1062, 585]], palmL: [m.handLu, [1040, 610]], fistL: [m.gloveL, this.R.joints.fist_c],
        fistR: [m.gloveR, this.R.joints.fist_c], fingerL: [m.gloveL, this.R.joints.finger_tip], fingerR: [m.gloveR, this.R.joints.finger_tip],
        head: [m.Hd, [660, 300]], chest: [m.T, [660, 790]],
        palmUpR: [m.palmR, PALM_C], palmUpL: [m.palmL, PALM_C],
      };
      const [mm, pt] = pts[name];
      return M.ap(mm, pt);
    }

    worldPoint(name) {
      return M.ap(this.mats.stage, this.point(name));
    }

    drawProp(pr, p) {
      const vis = pr.visible(p.t);
      pr.el.style.visibility = vis > 0 ? 'visible' : 'hidden';
      if (vis <= 0) return;
      pr.el.style.opacity = vis;
      const at = pr.attach(p.t);
      let m;
      if (at && this.mats) {
        const pt = this.point(at);
        m = chain(this.mats.stage, M.T(pt[0], pt[1]), M.R(pr.rot || 0), M.S(p.fvis < 0 ? -1 : 1, 1), M.S(pr.scale || 1, pr.scale || 1),
          M.T(-pr.anchor[0], -pr.anchor[1]));
        pr.el.style.transform = M.css(m);
        pr.el.style.zIndex = pr.z || 30;
      }
    }
  }

  // ------------------------------------------------------------------ ator (roteiro + avaliação)
  class Aurudo {
    constructor(parent, opts = {}) {
      this.opts = Object.assign({ x: 540, y: 1800, scale: 0.45, facing: 1, seed: 7 }, opts);
      this.rig = new Rig(parent, opts);
      this.el = this.rig.el;
      this.cursor = 0;
      this.moves = []; // segmentos de locomoção, em ordem
      this.clips = []; // gestos e ajustes transitórios
      this.emotions = [{ t: -1, name: opts.emotion || 'happy', dur: 0, k: 1 }];
      this.looks = [{ t: -1, x: 0, y: 0, dur: 0 }];
      this.turns = [{ t: -1, v: 0, dur: 0 }];
      this.blinks = [];
      this.extraBlinks = [];
      this.end = { x: this.opts.x, y: this.opts.y, scale: this.opts.scale, facing: this.opts.facing };
      this.props = [];
      this.autoBlink = opts.autoBlink !== false;
      this.duration = 0;
    }

    // -------------------------------------------------- utilidades de agenda
    at(t) { this.cursor = t; return this; }
    wait(d) { this.cursor += d; return this; }
    _t(o) { return o && o.at != null ? o.at : this.cursor; }
    _push(c) { this.clips.push(c); this.duration = Math.max(this.duration, c.t1 + (c.fout || 0)); return c; }
    _advance(o, t1) { if (!o || o.wait !== false) this.cursor = Math.max(this.cursor, t1); this.duration = Math.max(this.duration, t1); }

    place(x, y, o = {}) {
      this.end = { x, y: y != null ? y : this.end.y, scale: o.scale || this.end.scale, facing: o.facing || this.end.facing };
      this.moves.push({ type: 'place', t0: this._t(o), t1: this._t(o), to: { ...this.end } });
      return this;
    }

    // -------------------------------------------------- locomoção
    /** Anda até (x, y). opções: speed (px/s), duration, stride, gait ('walk'|'run'|'sneak'), scaleTo, at. */
    walkTo(x, y, o = {}) {
      if (typeof y === 'object' && y !== null) { o = y; y = undefined; }
      const gait = o.gait || 'walk';
      const G = Aurudo.GAITS[gait];
      const from = { ...this.end };
      const to = { x, y: y != null ? y : from.y, scale: o.scaleTo || from.scale, facing: from.facing };
      const dx = to.x - from.x;
      let t0 = this._t(o);
      // vira antes, se for preciso
      const dir = Math.abs(dx) > 1 ? Math.sign(dx) : from.facing;
      if (dir !== from.facing && o.turn !== false) {
        this.turnTo(dir > 0 ? 'right' : 'left', { at: t0 });
        t0 = this.cursor;
        from.facing = dir;
      }
      to.facing = dir;
      const sAvg = (from.scale + to.scale) / 2;
      const dist = Math.hypot(dx, (to.y - from.y) * 1.6);
      if (dist < 2) { this.end = { ...to }; return this; }
      // L = quanto o corpo avança por passo (px de mundo); T = duração de um passo.
      // O primeiro e o último passo valem meio passo (arrancada e freada), então n passos cobrem (n-1)*L.
      const L = (o.stride || G.step) * sAvg;
      let T = G.stepT;
      if (o.speed) T = clamp(L / o.speed, G.stepT * 0.75, G.stepT * 1.4);
      let n = Math.max(2, Math.round(dist / L) + 1);
      if (o.duration) {
        // tempo imposto pela cena: escolhe o nº de passos que deixa cadência e passada mais naturais
        let best = n, cost = Infinity;
        for (let k = 2; k <= 80; k++) {
          const c = Math.abs(Math.log(o.duration / k / G.stepT)) + Math.abs(Math.log(dist / (k - 1) / L));
          if (c < cost) { cost = c; best = k; }
        }
        n = best; T = o.duration / n;
      }
      const dur = n * T;
      const seg = { type: 'walk', gait, G, t0, t1: t0 + dur, from, to, n, T, accel: o.accel !== false, decel: o.decel !== false, dir };
      seg.steps = this._planSteps(seg);
      this.moves.push(seg);
      if (o.orient !== false) {
        this.orient(typeof o.orient === 'number' ? o.orient : 1, { at: t0 - 0.1, duration: 0.6 });
        if (seg.decel && o.faceCamera !== false) this.orient(0, { at: seg.t1 - 0.15, duration: 0.75 });
      }
      this.end = { ...to };
      this._advance(o, seg.t1);
      return this;
    }
    runTo(x, y, o = {}) { if (typeof y === 'object' && y !== null) { o = y; y = undefined; } return this.walkTo(x, y, { ...o, gait: 'run' }); }
    stepTo(x, y, o = {}) { if (typeof y === 'object' && y !== null) { o = y; y = undefined; } return this.walkTo(x, y, { ...o, gait: 'step' }); }
    walkToward(dy, o = {}) { return this.walkTo(this.end.x, this.end.y + dy, { scaleTo: this.end.scale * (1 + dy / 900), ...o }); }
    walkAway(dy, o = {}) { return this.walkTo(this.end.x, this.end.y - dy, { scaleTo: this.end.scale * (1 - dy / 900), ...o }); }
    enter(side, x, o = {}) {
      const W = o.width || 1080;
      const sx = side === 'left' ? -260 : W + 260;
      this.place(sx, o.y != null ? o.y : this.end.y, { at: this._t(o), facing: side === 'left' ? 1 : -1, scale: o.scale });
      return this.walkTo(x, { ...o, turn: false });
    }
    exit(side, o = {}) {
      const W = o.width || 1080;
      const x = side === 'left' ? -300 : W + 300;
      return (o.run ? this.runTo(x, { ...o, decel: false }) : this.walkTo(x, { ...o, decel: false }));
    }

    _bodyAt(seg, t) {
      const u = sat((t - seg.t0) / (seg.t1 - seg.t0));
      const s = Aurudo.profile(u, seg.accel, seg.decel, 1 / seg.n);
      return { x: lerp(seg.from.x, seg.to.x, s), y: lerp(seg.from.y, seg.to.y, s), scale: lerp(seg.from.scale, seg.to.scale, s), s, u };
    }

    _restFoot(body, foot, facing) {
      const R = this.rig.R, P = R.parts[foot === 'a' ? 'boot_l' : 'boot_r'];
      const cx = P.x + P.w / 2;
      return [body.x + body.scale * facing * (cx - R.center), body.y + body.scale * (foot === 'a' ? 0 : -6)];
    }

    _planSteps(seg) {
      const { n, t0, t1, T } = seg;
      const f = seg.to.facing;
      const b0 = this._bodyAt(seg, t0);
      let plant = { a: this._restFoot(b0, 'a', f), b: this._restFoot(b0, 'b', f) };
      seg.plant0 = { ...plant };
      const steps = [];
      // o pé 'a' é sempre o de trás em relação à direção (a arte é espelhada com o corpo)
      let foot = 'a';
      for (let k = 0; k < n; k++) {
        const s0 = t0 + k * T, s1 = s0 + T;
        // o pé pousa onde ficaria em repouso no meio da sua fase de apoio; nos dois últimos passos,
        // na posição final (freada), para os pés terminarem juntos sem ajuste depois
        const tm = !seg.decel || k < n - 2 ? Math.min(t1, s1 + T * 0.5) : t1;
        const to = this._restFoot(this._bodyAt(seg, tm), foot, f);
        steps.push({ t0: s0, t1: s1, foot, from: plant[foot], to });
        plant = { ...plant, [foot]: to };
        foot = foot === 'a' ? 'b' : 'a';
      }
      seg.finalPlant = plant;
      return steps;
    }

    /** Vira o corpo: 'left' | 'right' | 'front' (front = 3/4 original, olhando para a câmera). */
    turnTo(dir, o = {}) {
      const to = dir === 'left' ? -1 : 1;
      const t0 = this._t(o);
      if (to === this.end.facing) { if (dir === 'front') this.lookAt('camera', { at: t0 }); return this; }
      const d = o.duration || 0.5;
      this.moves.push({ type: 'turn', t0, t1: t0 + d, from: { ...this.end }, to: { ...this.end, facing: to } });
      this.end.facing = to;
      this._advance(o, t0 + d);
      return this;
    }

    /**
     * Orienta o corpo: 0 = a pose 3/4 da arte (de frente para a câmera), 1 = virado para a direção
     * em que está olhando. Rosto, cabeça, tronco, logo e ombros se deslocam juntos (sem espelhar).
     */
    orient(v, o = {}) {
      this.turns.push({ t: this._t(o), v, dur: o.duration != null ? o.duration : 0.5 });
      this.turns.sort((a, b) => a.t - b.t);
      if (o.hold) this._advance(o, this._t(o) + o.hold);
      return this;
    }

    /**
     * Cinemática inversa de 2 ossos (ombro-cotovelo-punho) no canvas do rig. side 'R' (braço de perto)
     * ou 'L' (braço de longe, espelhado). Devolve e (ombro) e el (cotovelo) que levam o centro do punho
     * a (tx, ty). bend 'out' põe o cotovelo para fora do corpo.
     */
    _ik(side, tx, ty, bend = 'out') {
      const J = this.rig.R.joints;
      const S0 = J.shoulder_r, E0 = J.elbow_r, F0 = J.fist_c;
      const L1 = Math.hypot(E0[0] - S0[0], E0[1] - S0[1]), L2 = Math.hypot(F0[0] - E0[0], F0[1] - E0[1]);
      const ang = (x, y) => Math.atan2(y, x) / D2R;
      const norm = (a) => ((a + 540) % 360) - 180;
      let u0 = ang(E0[0] - S0[0], E0[1] - S0[1]), f0 = ang(F0[0] - E0[0], F0[1] - E0[1]);
      let Sx = S0[0], Sy = S0[1];
      if (side === 'L') { Sx = J.shoulder_l_down[0]; Sy = J.shoulder_l_down[1]; u0 = 180 - u0; f0 = 180 - f0; }
      const dx = tx - Sx, dy = ty - Sy;
      const d = clamp(Math.hypot(dx, dy), Math.abs(L1 - L2) + 1, L1 + L2 - 0.5);
      const base = ang(dx, dy);
      const a = Math.acos(clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)) / D2R;
      let best = null;
      for (const sg of [1, -1]) {
        const Au = base + sg * a;
        const ex = Sx + L1 * Math.cos(Au * D2R), ey = Sy + L1 * Math.sin(Au * D2R);
        const out = bend === 'down' ? ey : side === 'L' ? ex : -ex; // cotovelo para fora do corpo (ou para baixo)
        if (!best || out > best.out) best = { Au, ex, ey, out };
      }
      const Af = ang(tx - best.ex, ty - best.ey);
      let e, el;
      if (side === 'R') { e = best.Au - u0; el = f0 + e - Af; } else { e = u0 - best.Au; el = Af - f0 + e; }
      return { e: norm(e), el: norm(el) };
    }

    /** Pulo intencional com antecipação e aterrissagem. opções: height (px), x (destino), duration. */
    jump(o = {}) {
      const t0 = this._t(o);
      const d = o.duration || 0.95;
      const from = { ...this.end };
      const to = { ...from, x: o.x != null ? o.x : from.x, y: o.y != null ? o.y : from.y };
      this.moves.push({ type: 'jump', t0, t1: t0 + d, from, to, height: o.height || 120, arms: o.arms !== false });
      this.end = { ...to };
      this._advance(o, t0 + d);
      return this;
    }

    // -------------------------------------------------- gestos
    _gesture(name, o, dur, apply, extra = {}) {
      const t0 = this._t(o);
      const c = this._push({ name, t0, t1: t0 + dur, fin: o.fin != null ? o.fin : 0.25, fout: o.fout != null ? o.fout : 0.3, apply, k: o.intensity != null ? o.intensity : 1, ...extra });
      this._advance(o, t0 + dur);
      return c;
    }

    /**
     * Acena: o braço sobe aos poucos, o antebraço balança no cotovelo e o punho acompanha com atraso
     * (follow-through); a cabeça inclina para a mão, o ombro sobe, o peso vai para o outro lado e o
     * corpo dá um pequeno quique a cada balanço.
     */
    wave(o = {}) {
      const dur = o.duration || 2.6;
      const cycles = o.cycles || 2;
      this._gesture('wave', o, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        const up = Math.min(0.55, dur * 0.24), down = Math.min(0.6, dur * 0.24);
        const raise = smoother(lt / up) * (1 - smoother((lt - (dur - down)) / down));
        const wu = sat((lt - up * 0.8) / (dur - up * 0.8 - down * 0.9));
        const amp = smooth(wu / 0.12) * smooth((1 - wu) / 0.12) * c.k;
        const ph = 2 * Math.PI * cycles * wu;
        const osc = Math.sin(ph), lag = Math.sin(ph - 1.0);
        p.armL.e = lerp(p.armL.e, lerp(p.armL.e, 97 + 2.5 * osc * amp, raise), w);
        p.armL.elw = lerp(p.armL.elw, (8 + 15 * osc * amp) * raise, w);
        p.armL.wr = lerp(p.armL.wr, (12 * lag * amp - 3) * raise, w);
        p.head.rot += (3.5 * raise + 1.2 * lag * amp) * w;
        p.head.dy += -2 * raise * w;
        p.torso.rot += -1.8 * raise * w;
        p.pelvis.dx += -5 * raise * w;
        p.pelvis.rot += -0.8 * raise * w;
        p.pelvis.dy += -2 * Math.abs(osc) * amp * w;
        p.face.mouthOpen = Math.max(p.face.mouthOpen, 0.3 * amp * w);
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }

    /**
     * Aponta com o indicador: olha para o alvo, orienta o corpo, o cotovelo sobe primeiro e o braço
     * estende até o alvo (IK), com um pequeno toque de ênfase. Alvo {x,y} no mundo ou 'up' | 'forward' | 'down'.
     */
    pointAt(target, o = {}) {
      const dur = o.duration || 2.0;
      const t0 = this._t(o);
      const R = this.rig.R, C = R.center, G = R.ground, J = R.joints;
      if (target && typeof target === 'object') this.lookAt(target, { at: t0, duration: 0.3 });
      if (o.orient !== false) { this.orient(0.5, { at: t0 + 0.05, duration: 0.45 }); this.orient(0, { at: t0 + dur - 0.3, duration: 0.6 }); }
      this._gesture('point', { ...o, at: t0 }, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        let tx, ty;
        if (typeof target === 'string') {
          const d = { up: [0.4, -1], forward: [1, -0.25], down: [0.8, 0.7] }[target] || [1, -0.25];
          tx = J.shoulder_l_down[0] + d[0] * 600; ty = J.shoulder_l_down[1] + d[1] * 600;
        } else {
          tx = C + (target.x - p.x) / (p.scale * (p.fvis || 1)); ty = G + (target.y - p.y) / p.scale + p.lift;
        }
        const side = tx >= C ? 'L' : 'R';
        const ik = this._ik(side, tx, ty);
        // tempos encolhem em gestos curtos (cenas de anúncio), sem perder a ordem olhar -> cotovelo -> braço
        const st = Math.min(0.28, dur * 0.18), rs = Math.min(0.42, dur * 0.3), tl = Math.min(0.5, dur * 0.3);
        const r = outBack(sat((lt - st) / rs), 1.0) * (1 - smoother((lt - (dur - tl)) / tl));
        const lead = 1 - smooth((lt - st) / rs);
        const tap = bell(sat((lt - st - rs - 0.15) / 0.3)) * r;
        const arm = side === 'L' ? p.armL : p.armR;
        if (side === 'L') p.armL.kit = 'down';
        arm.e = lerp(arm.e, lerp(arm.e, ik.e + 3 * tap, r), w);
        arm.el = lerp(arm.el, lerp(arm.el, ik.el + 30 * lead - 5 * tap, r), w);
        arm.wr = lerp(arm.wr, 0, w);
        arm.point = Math.max(arm.point || 0, smooth((r - 0.15) / 0.3) * w);
        const sg = side === 'L' ? 1 : -1;
        p.torso.rot += 2.5 * r * w * sg;
        p.pelvis.dx += 4 * r * w * sg;
        p.head.dy += -2 * tap * w;
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }

    /** Apresenta algo ao lado (palma aberta). */
    present(target, o = {}) {
      const dur = o.duration || 1.6;
      this._gesture('present', o, dur, (p, t, w, c) => {
        const u = (t - c.t0) / dur;
        const r = outBack(u / 0.25, 1.2) * (1 - smooth((u - 0.85) / 0.15));
        p.armL.e = lerp(p.armL.e, lerp(p.armL.e, 92, r), w);
        p.armL.wr = lerp(p.armL.wr, 14 * r, w);
        p.torso.rot += 3 * r * w;
        p.head.rot += 4 * r * w;
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }

    /** Punho para cima (sinal de positivo/comemoração com a mão direita). */
    fistPump(o = {}) {
      const dur = o.duration || 1.2;
      const reps = o.reps || 2;
      this._gesture('fist', o, dur, (p, t, w, c) => {
        const u = (t - c.t0) / dur;
        const r = smooth(u / 0.18) * (1 - smooth((u - 0.82) / 0.18));
        const pump = Math.abs(Math.sin(Math.PI * reps * sat((u - 0.12) / 0.7)));
        p.armR.e = lerp(p.armR.e, (120 + 22 * pump) * r, w);
        p.armR.wr = lerp(p.armR.wr, -40 * r, w);
        p.armRFront = p.armRFront || r > 0.6;
        p.pelvis.dy += -6 * pump * r * w;
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }
    thumbsUp(o = {}) { return this.fistPump({ reps: 1, duration: 1.1, ...o }); }

    /** Cruza os braços na frente do peito. */
    crossArms(o = {}) {
      const dur = o.duration || 1.6;
      this._gesture('cross', o, dur, (p, t, w, c) => {
        const u = (t - c.t0) / dur;
        const r = smooth(u / 0.2) * (1 - smooth((u - 0.85) / 0.15));
        p.armR.e = lerp(p.armR.e, -58 * r, w);
        p.armR.wr = lerp(p.armR.wr, -30 * r, w);
        p.armL.e = lerp(p.armL.e, -50 * r, w);
        p.armL.wr = lerp(p.armL.wr, -30 * r, w);
        p.head.rot += -3 * r * w;
        p.armRFront = true;
      });
      return this;
    }

    /** Fala: boca sincronizada por sílabas pseudoaleatórias + gestos leves. */
    talk(o = {}) {
      const dur = o.duration || 2;
      const seed = (o.seed || 3) + Math.round(this._t(o) * 10);
      this._gesture('talk', o, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        const syl = Math.max(0, noise1(lt * 7.5, seed)) * 1.4;
        const env = smooth(lt / 0.1) * smooth((dur - lt) / 0.1);
        p.face.mouthOpen = Math.max(p.face.mouthOpen, clamp(syl, 0, 0.75) * env * w);
        p.head.rot += 2.2 * noise1(lt * 1.6, seed + 9) * w;
        p.head.dy += 3 * Math.abs(noise1(lt * 3.1, seed + 4)) * w;
        if (o.gesture !== false) p.armL.e = lerp(p.armL.e, Math.max(p.armL.e, 20 + 18 * (noise1(lt * 1.2, seed + 2) + 1)), w * 0.7);
      });
      return this;
    }

    nod(o = {}) {
      const dur = o.duration || 0.7;
      this._gesture('nod', o, dur, (p, t, w, c) => { const u = (t - c.t0) / dur; p.head.dy += 9 * Math.sin(2 * Math.PI * 2 * u) * bell(u) * w; p.head.rot += -2 * bell(u) * w; });
      return this;
    }
    shakeHead(o = {}) {
      const dur = o.duration || 0.8;
      this._gesture('shake', o, dur, (p, t, w, c) => { const u = (t - c.t0) / dur; p.head.rot += 7 * Math.sin(2 * Math.PI * 2.5 * u) * bell(u) * w; p.face.lookX += 0.5 * Math.sin(2 * Math.PI * 2.5 * u) * bell(u) * w; });
      return this;
    }
    tiltHead(deg = 8, o = {}) {
      const dur = o.duration || 1.2;
      this._gesture('tilt', o, dur, (p, t, w) => { p.head.rot += deg * w; }, { fin: 0.25, fout: 0.3 });
      return this;
    }
    /** Ajusta a postura: estica, ombros sobem e descem. */
    adjust(o = {}) {
      const dur = o.duration || 0.9;
      this._gesture('adjust', o, dur, (p, t, w, c) => {
        const u = (t - c.t0) / dur;
        const b = bell(u);
        p.torso.sy *= 1 + 0.03 * b * w; p.torso.sx *= 1 - 0.01 * b * w;
        p.armR.e += 8 * b * w; p.armL.e += 8 * b * w; p.head.dy -= 6 * b * w;
      });
      return this;
    }
    /** Chama atenção: mão para o alto, pulinho no lugar. */
    callAttention(o = {}) {
      const t0 = this._t(o);
      this.pointAt('up', { at: t0, duration: o.duration || 1.3, wait: false });
      this.emotion('excited', { at: t0, duration: 0.2 });
      return this.wave({ at: t0 + 0.1, duration: (o.duration || 1.3) - 0.1, cycles: 3 });
    }
    /** Dança: passos de lado, braços alternados, cabeça no ritmo. bpm opcional. */
    dance(o = {}) {
      const dur = o.duration || 3;
      const bpm = o.bpm || 112;
      this.emotion('laughing', { at: this._t(o), duration: 0.2 });
      this._gesture('dance', o, dur, (p, t, w, c) => {
        const beat = ((t - c.t0) * bpm) / 60;
        const s = Math.sin(Math.PI * beat);
        const env = smooth((t - c.t0) / 0.3) * smooth((c.t1 - t) / 0.3) * w;
        p.pelvis.dx += 26 * Math.sin(Math.PI * beat * 0.5) * env;
        p.pelvis.dy += -14 * Math.abs(s) * env;
        p.pelvis.rot += 4 * Math.sin(Math.PI * beat * 0.5) * env;
        p.torso.rot += -3 * Math.sin(Math.PI * beat * 0.5) * env;
        p.head.rot += 6 * Math.sin(Math.PI * beat * 0.5 + 0.6) * env;
        const alt = Math.sin(Math.PI * beat * 0.5) > 0;
        p.armR.e = lerp(p.armR.e, alt ? 130 : 20, env);
        p.armL.e = lerp(p.armL.e, alt ? 20 : 120, env);
        p.armRFront = p.armRFront || alt;
        const lift = Math.max(0, Math.sin(Math.PI * beat));
        if (Math.floor(beat) % 2) p.footA.dy -= 26 * lift * env; else p.footB.dy -= 26 * lift * env;
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }

    /** Pega um objeto: abaixa, alcança com a mão esquerda e traz para perto. */
    pickUp(o = {}) {
      const dur = o.duration || 1.2;
      this._gesture('pick', o, dur, (p, t, w, c) => {
        const u = (t - c.t0) / dur;
        const reach = smooth(u / 0.35) * (1 - smooth((u - 0.45) / 0.3));
        const hold = smooth((u - 0.45) / 0.3) * (1 - smooth((u - 0.9) / 0.1));
        p.pelvis.dy += 26 * reach * w;
        p.torso.rot += 6 * reach * w;
        p.head.rot += 6 * reach * w;
        p.armL.e = lerp(p.armL.e, 58 * reach + 92 * hold, w);
        p.face.lookY += 0.6 * reach * w;
      });
      return this;
    }

    /** Estende a mão para coletar uma Aura: alcança, pega (por volta de t0+0.45), traz para perto e relaxa. */
    collect(o = {}) {
      const dur = o.duration || 1.6;
      this._gesture('collect', o, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        const reach = smoother(lt / 0.38) * (1 - smoother((lt - (dur - 0.45)) / 0.45));
        const e = lerp(104, 82, smoother((lt - 0.55) / 0.4));
        p.armL.e = lerp(p.armL.e, lerp(p.armL.e, e, reach), w);
        p.armL.wr = lerp(p.armL.wr, -10 * reach, w);
        const grab = bell(sat((lt - 0.4) / 0.35));
        p.pelvis.dy += -5 * grab * w;
        p.head.rot += 2 * grab * w;
      }, { fin: 0.01, fout: 0.01 });
      return this;
    }

    /**
     * Farma Aura (só com o rig). style:
     *  'pump'   ergue os dois braços em V e desce, joelhos dobram na descida (padrão);
     *  'alt'    braços alternados (um sobe enquanto o outro desce), corpo balança para o lado do braço erguido;
     *  'hop'    como 'pump', com um pulinho a cada subida;
     *  'charge' ergue os dois braços e segura, punhos tremendo de energia, agachado; solta no fim.
     * `beats` = subidas (em 'charge', duração = beats * period). `farmHits(o)` devolve [{t, hand}] dos
     * instantes em que a Aura deve chegar às mãos; `farmPeaks(o)` só os tempos.
     */
    farm(o = {}) {
      const t0 = this._t(o), beats = o.beats || 3, per = o.period || 0.7, style = o.style || 'pump';
      const dur = beats * per + 0.25;
      this.emotion('excited', { at: t0, duration: 0.25 });
      this.emotion(style === 'charge' ? 'focused' : 'laughing', { at: t0 + per * 0.4, duration: 0.3 });
      if (style === 'charge') this.emotion('laughing', { at: t0 + dur - 0.35, duration: 0.25 });
      this.lookAt({ look: [0, -0.5] }, { at: t0 + 0.05, duration: 0.3 });
      this.lookAt('camera', { at: t0 + dur - 0.2, duration: 0.35 });
      const cyc = (lt, ph) => (lt < beats * per ? 0.5 - 0.5 * Math.cos((2 * Math.PI * lt) / per + ph) : 0);
      const es = (u) => u * u * (3 - 2 * u);
      this._gesture('farm', { at: t0, fin: 1e-3, fout: 1e-3, wait: false }, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        const env = smooth(lt / 0.12) * (1 - smooth((lt - (dur - 0.2)) / 0.2));
        let uR, uL;
        if (style === 'alt') {
          uR = es(cyc(lt, 0)); uL = es(lt < beats * per ? cyc(lt, Math.PI) * smooth(lt / (per * 0.5)) : 0);
        } else if (style === 'charge') {
          uR = uL = smoother(lt / 0.35) * (1 - smoother((lt - (dur - 0.45)) / 0.4));
        } else {
          uR = uL = es(cyc(lt, 0));
        }
        // 0 = braço caído ao lado do corpo, 1 = esticado em V acima do ombro
        const hi = [[262, 548], [1023, 548]], lo = [[372, 892], [913, 892]];
        const shake = style === 'charge' ? Math.sin(lt * 2 * Math.PI * 9) * uR : 0;
        const pos = (i, u) => [lerp(lo[i][0], hi[i][0], u) + 6 * shake * (i ? 1 : -1), lerp(lo[i][1], hi[i][1], u) + 5 * shake];
        const [rx, ry] = pos(0, uR), [lx, ly] = pos(1, uL);
        const ikR = this._ik('R', rx, ry, 'out'), ikL = this._ik('L', lx, ly, 'out');
        const k = env * w;
        p.armR.e = lerp(p.armR.e, ikR.e, k);
        p.armR.el = lerp(p.armR.el, ikR.el, k);
        p.armR.wr = lerp(p.armR.wr, -35 * uR, k);
        p.armL.kit = 'down';
        p.armL.e = lerp(p.armL.e, ikL.e, k);
        p.armL.el = lerp(p.armL.el, ikL.el, k);
        p.armL.wr = lerp(p.armL.wr, -35 * uL, k);
        p.armRFront = p.armRFront || uR > 0.25;
        p.armLFront = p.armLFront || (uL > 0.25 ? 'all' : false);
        const ease = (uR + uL) / 2;
        if (style === 'charge') {
          p.pelvis.dy += (12 * ease + 1.5 * shake) * w;
          p.torso.sy *= 1 - 0.02 * ease * w;
          p.head.dy += (4 * ease + shake) * w;
        } else {
          // joelhos dobram quando os braços descem e o corpo estica quando sobem
          p.pelvis.dy += (14 * (1 - ease) * env - 4 * ease) * w;
          p.torso.sy *= 1 + (0.025 * ease - 0.02 * (1 - ease) * env) * w;
          p.head.dy += (5 * (1 - ease) * env - 4 * ease) * w;
        }
        if (style === 'alt') {
          const sw = uR - uL;
          p.torso.rot += -3 * sw * w; p.pelvis.dx += -6 * sw * w; p.head.rot += -4 * sw * w;
        } else if (style !== 'charge') {
          p.head.rot += 2 * Math.sin((Math.PI * lt) / per) * env * w;
        }
        if (style === 'hop') {
          const h = 36 * Math.pow(ease, 3);
          p.lift += h * w; p.shadowW *= 1 - 0.003 * h * w; p.shadowA *= 1 - 0.006 * h * w;
          p.footA.rot += -4 * ease * w; p.footB.rot += 3 * ease * w;
        }
        p.face.mouthOpen = Math.max(p.face.mouthOpen, (style === 'charge' ? 0.15 : 0.4) * ease * w);
      });
      this._advance(o, t0 + dur);
      return this;
    }
    /** Instantes (e mão) em que a Aura chega em `farm(o)` (mesmas opções). */
    farmHits(o = {}) {
      const t0 = o.at != null ? o.at : this.cursor, beats = o.beats || 3, per = o.period || 0.7, style = o.style || 'pump';
      const out = [];
      if (style === 'alt') {
        for (let i = 0; i < beats; i++) { out.push({ t: t0 + (i + 0.5) * per, hand: 'fistR' }); if (i) out.push({ t: t0 + i * per, hand: 'fistL' }); }
      } else if (style === 'charge') {
        for (let tt = t0 + 0.45, i = 0; tt < t0 + beats * per - 0.3; tt += 0.28, i++) out.push({ t: tt, hand: i & 1 ? 'fistL' : 'fistR' });
      } else {
        for (let i = 0; i < beats; i++) { out.push({ t: t0 + (i + 0.5) * per, hand: 'fistR' }); out.push({ t: t0 + (i + 0.5) * per, hand: 'fistL' }); }
      }
      return out.sort((a, b) => a.t - b.t);
    }
    farmPeaks(o = {}) {
      const t0 = o.at != null ? o.at : this.cursor, beats = o.beats || 3, per = o.period || 0.7;
      return Array.from({ length: beats }, (_, i) => t0 + (i + 0.5) * per);
    }

    // -------------------------------------------------- poses especiais (cartões)
    /** Troca o corpo por uma pose oficial durante `duration`. name: think | celebrate | study | farm | frustrated */
    pose(name, o = {}) {
      const dur = o.duration || 2;
      const t0 = this._t(o);
      const fade = o.fade != null ? o.fade : 0.05;
      this._push({ name: 'card:' + name, card: name, t0, t1: t0 + dur, fade, opts: o, k: 1, fin: 0, fout: 0 });
      this._advance(o, t0 + dur);
      return this;
    }
    /**
     * Pensa (só com o rig): olha para cima, a cabeça inclina, o cotovelo sobe e a mão chega ao
     * queixo (IK); segura com toques lentos e olhares; as interrogações aparecem como efeito à parte.
     * duration = tempo segurando; total = 0.9 + duration + 0.6.
     */
    think(o = {}) {
      const t0 = this._t(o), hold = o.duration || 2.4, pre = 0.9, post = 0.6, total = pre + hold + post;
      this.emotion('thinking', { at: t0, duration: 0.5 });
      this.lookAt({ look: [0.35, -0.75] }, { at: t0 + 0.1, duration: 0.45 });
      this.lookAt({ look: [-0.25, -0.6] }, { at: t0 + pre + hold * 0.45, duration: 0.4 });
      this._gesture('think', { at: t0, fin: 1e-3, fout: 1e-3, wait: false }, total, (p, t, w, c) => {
        const lt = t - c.t0;
        const inn = smoother((lt - 0.15) / 0.75), out = smoother((lt - (pre + hold)) / post);
        const r = inn * (1 - out);
        // braço de perto (sempre na frente do corpo). A mão percorre um arco do repouso até o queixo e
        // a cinemática inversa resolve ombro e cotovelo a cada quadro: o cotovelo sai para fora e o
        // antebraço dobra junto, sem passar por pose de braço esticado.
        const J = this.rig.R.joints;
        const cx = (o.chin ? o.chin[0] : 600) + p.head.dx, cy = (o.chin ? o.chin[1] : 676) + p.head.dy;
        const P0 = J.fist_c, P1 = [300, 780], u = r, v = 1 - u;
        const hx = v * v * P0[0] + 2 * u * v * P1[0] + u * u * cx, hy = v * v * P0[1] + 2 * u * v * P1[1] + u * u * cy;
        const ik = this._ik('R', hx, hy, 'out');
        const k = smooth(u / 0.12) * w;
        p.armR.e = lerp(p.armR.e, ik.e, k);
        p.armR.el = lerp(p.armR.el, ik.el, k);
        const tp = lt > pre + 0.3 && lt < pre + hold - 0.3 ? Math.max(0, Math.sin(2 * Math.PI * 0.7 * (lt - pre - 0.3))) : 0;
        p.armR.wr = lerp(p.armR.wr, ((o.wr != null ? o.wr : -25) - 5 * tp) * u, w);
        if (r > 0.3) p.armRFront = true;
        p.head.rot += -5 * r * w;
        p.head.dy += 3 * r * w;
        p.torso.rot += 1.2 * r * w;
        const mu = lt - pre - 0.1;
        const a = smooth(mu / 0.25) * (1 - smooth((lt - (pre + hold - 0.2)) / 0.3));
        if (a > 0) p.fx.marks = { a: a * w, s: 0.15 + 0.85 * outBack(sat(mu / 0.4), 1.6), dy: -6 * Math.sin(lt * 1.7) - 10 * sat(mu / 1.2) };
      });
      this._advance(o, t0 + total);
      return this;
    }
    study(o = {}) { return this.pose('study', { duration: 3, ...o }); }
    sit(o = {}) { return this.pose('study', { duration: 3, ...o }); }
    /**
     * Farmar Aura (gesto do meme): em pé e relaxado, cotovelos colados ao tronco, antebraços para a
     * frente (encurtados pela perspectiva) e as duas mãos abertas com a palma para cima, subindo e
     * descendo em oposição de fase (180°) como uma balança, entre a cintura e o peito. Entrada: olha
     * para a câmera, flexiona os cotovelos, gira os punhos e leva as mãos à altura média; saída: a
     * alternância diminui, as mãos se alinham, os punhos relaxam e os braços voltam ao repouso.
     * opções: duration (total, 8), cycleDuration (1.9), amplitude (1), enterDuration/exitDuration (0.8),
     * expression ('cool': sorriso confiante, olhos relaxados), secondary (1 = respiração/peso/cabeça), energy (0 = clean; 0..1 = energias
     * sobre as palmas). Pontos: worldPoint('palmUpR'|'palmUpL'); picos em farmAuraPeaks(o).
     */
    farmAura(o = {}) {
      const t0 = this._t(o);
      const F = this._farmAuraTimes(o);
      const { enter, exit, cyc, dur, wStart, wEnd, ramp } = F;
      const amp = o.amplitude == null ? 1 : o.amplitude, sec = o.secondary == null ? 1 : o.secondary;
      const energy = o.energy != null ? o.energy : o.particles ? 1 : 0;
      this.lookAt('camera', { at: t0, duration: 0.35 });
      this.emotion(o.expression || 'cool', { at: t0 + 0.1, duration: 0.45 });
      // geometria no referencial do braço direito (o esquerdo é o espelho): ombro, cotovelo e punho
      const J = this.rig.R.joints, S = J.shoulder_r, E = J.elbow_r, W = J.wrist_r;
      const AX = Math.atan2(W[1] - E[1], W[0] - E[0]) / D2R, L2 = Math.hypot(W[0] - E[0], W[1] - E[1]);
      const norm = (a) => ((a + 540) % 360) - 180;
      const solve = (e, tx, ty) => {
        const c = Math.cos(e * D2R), s = Math.sin(e * D2R);
        const ex = S[0] + c * (E[0] - S[0]) - s * (E[1] - S[1]), ey = S[1] + s * (E[0] - S[0]) + c * (E[1] - S[1]);
        return { el: norm(AX + e - Math.atan2(ty - ey, tx - ex) / D2R), fs: Math.hypot(tx - ex, ty - ey) / L2 };
      };
      // braço superior quase vertical, colado ao tronco (~10° de abertura). O de trás fica perto do repouso:
      // está escondido pelo tronco e cobre os recortes da mochila na arte
      const E_UP = { R: -24, L: -6 };
      const MID = { R: [434, 820], L: [418, 820] }; // punho na altura média (o de trás sai um pouco mais para o lado)
      const PALM_S = o.palmScale || 1.6; // a luva aberta tem o tamanho do punho original
      const A = 42 * amp;          // meia amplitude vertical: abdômen <-> parte de baixo do peito
      this._gesture('farmAura', { ...o, at: t0, fin: 0.01, fout: 0.01 }, dur, (p, t, w) => {
        const lt = t - t0;
        const pose = smoother(lt / enter) * (1 - smoother((lt - (dur - exit)) / exit));
        const env = ramp > 0 ? smooth((t - wStart) / ramp) * (1 - smooth((t - (wEnd - ramp)) / ramp)) : 0;
        const ph = (2 * Math.PI * (t - wStart)) / cyc;
        const off = Math.sin(ph) * env; // +1: mão direita no alto, esquerda embaixo
        for (const side of ['R', 'L']) {
          const a = side === 'R' ? p.armR : p.armL;
          const o1 = side === 'R' ? off : -off;
          const e = E_UP[side] * pose + 1.5 * o1;
          const tx = lerp(W[0], MID[side][0] + 2 * o1, pose), ty = lerp(W[1], MID[side][1] - A * o1, pose);
          const k = solve(e, tx, ty);
          if (side === 'L') { a.kit = 'down'; p.armLFront = 'all'; } else p.armRFront = true;
          a.e = lerp(a.e, e, w);
          a.el = lerp(a.el, k.el, w);
          a.fs = lerp(a.fs, k.fs, w);
          a.wr = lerp(a.wr, 0, w);
          a.palm = Math.max(a.palm, smooth((pose - 0.4) / 0.45) * w);
          a.vf = Math.max(a.vf || 0, smooth((pose - 0.35) / 0.4) * w);
          a.pt = lerp(a.pt, -3 * o1 * pose, w);
          a.ps = lerp(a.ps, PALM_S, w);
        }
        // o braço de trás não cobre mais a ponta da mochila: recorta a ponta que ficaria solta sob a mão
        p.packClip = Math.max(p.packClip || 0, 24 * pose * w);
        // secundário discreto: ombros relaxados, peso e cabeça acompanhando a balança devagar
        const s2 = sec * pose * w;
        p.torso.sy += -0.006 * s2;
        p.torso.rot += 0.5 * Math.sin(ph - 0.5) * env * s2;
        p.pelvis.dx += 2.2 * Math.sin(ph - 0.5) * env * s2;
        p.head.rot += (2.5 + 1.6 * Math.sin(ph - 0.9) * env) * s2;
        if (energy > 0) p.fx.energy = { a: energy * smooth((pose - 0.75) / 0.25) * w, s: 0.9 + 0.1 * energy };
      });
      return this;
    }
    _farmAuraTimes(o = {}) {
      const enter = o.enterDuration != null ? o.enterDuration : 0.8, exit = o.exitDuration != null ? o.exitDuration : 0.8;
      const cyc = o.cycleDuration || 1.9;
      const dur = Math.max(o.duration || 8, enter + exit + 0.5);
      const t0 = o.at != null ? o.at : this.cursor;
      const wStart = t0 + enter * 0.85, wEnd = t0 + dur - exit * 0.85;
      return { enter, exit, cyc, dur, wStart, wEnd, ramp: Math.min(cyc * 0.5, (wEnd - wStart) / 2) };
    }
    /** Instantes em que cada mão chega ao alto no farmAura: [{t, hand: 'palmUpR'|'palmUpL'}]. */
    farmAuraPeaks(o = {}) {
      const { cyc, wStart, wEnd } = this._farmAuraTimes(o);
      const out = [];
      for (let i = 0; ; i++) {
        const t = wStart + cyc * (0.25 + 0.5 * i);
        if (t > wEnd - cyc * 0.3) break;
        out.push({ t, hand: i % 2 ? 'palmUpL' : 'palmUpR' });
      }
      return out;
    }
    frustrated(o = {}) { return this.pose('frustrated', { duration: 2.2, ...o }); }
    /**
     * Comemora (só com o rig, trajetória contínua): alegria, agacha (antecipação), impulso com os
     * braços, salto em parábola com o punho erguido, pouso, joelhos absorvem o impacto, equilíbrio e
     * volta ao repouso. O confete é um efeito à parte. Padrão 3,6 s.
     */
    celebrate(o = {}) {
      const t0 = this._t(o), dur = o.duration || 3.6;
      const A0 = 0.3, A1 = 0.68, TO = 0.8, LD = 1.42, Hj = o.height || 150;
      this.emotion('excited', { at: t0, duration: 0.25 });
      this.emotion('celebrating', { at: t0 + TO - 0.1, duration: 0.2 });
      this.emotion('laughing', { at: t0 + LD + 0.4, duration: 0.4 });
      this._gesture('celebrate', { at: t0, fin: 1e-3, fout: 1e-3, wait: false }, dur, (p, t, w, c) => {
        const lt = t - c.t0;
        const air = lt > TO && lt < LD ? (lt - TO) / (LD - TO) : -1;
        const lift = air >= 0 ? 4 * Hj * air * (1 - air) : 0;
        const crouch = smooth((lt - A0) / (A1 - A0)) * (1 - smoother((lt - A1) / (TO - A1)));
        const absorb = lt >= LD ? smooth((lt - LD) / 0.07) * (1 - smoother((lt - LD - 0.07) / 0.45)) : 0;
        const sl = lt - LD - 0.45;
        const settle = sl > 0 ? Math.sin(sl * 7) * Math.exp(-sl * 3.2) : 0;
        p.lift += lift * w;
        p.pelvis.dy += (32 * crouch + 30 * absorb - 5 * settle) * w;
        const stretch = air >= 0 ? bell(sat(air / 0.45)) : 0;
        p.torso.sy *= 1 - (0.045 * crouch + 0.045 * absorb) * w + 0.03 * stretch * w;
        p.head.dy += (8 * crouch + 9 * absorb + 2 * settle) * w;
        p.torso.rot += (2.5 * crouch + 1.5 * absorb) * w;
        if (air >= 0) {
          const tk = bell(air);
          p.footA.dy -= 48 * tk * w; p.footA.rot += -12 * tk * w; p.footA.dx += 12 * tk * w;
          p.footB.dy -= 22 * tk * w; p.footB.rot += 7 * tk * w;
        }
        // braços: puxam para trás no agachamento; no impulso o punho direito sobe e o esquerdo dobra no peito
        // o punho só desce depois do pouso, mesmo em comemorações curtas
        const dS = Math.max(dur - 1.0, LD + 0.1), dL = Math.max(0.3, Math.min(0.85, dur - dS - 0.05));
        const up = smoother((lt - (TO - 0.14)) / 0.36) * (1 - smoother((lt - dS) / dL));
        const ikR = this._ik('R', 425 + 6 * settle, 540 - 6 * absorb);
        const ikL = this._ik('L', 772, 770 + 10 * absorb);
        const pump = sl > 0 ? 7 * Math.sin(sl * 9) * Math.exp(-sl * 2.5) : 0;
        p.armR.e = lerp(p.armR.e, lerp(p.armR.e + 22 * crouch, ikR.e + pump, up), w);
        p.armR.el = lerp(p.armR.el, lerp(p.armR.el + 10 * crouch, ikR.el + 12, up), w);
        p.armR.wr = lerp(p.armR.wr, -20 * up, w);
        p.armRFront = p.armRFront || up > 0.35;
        const up2 = smoother((lt - TO) / 0.4) * (1 - smoother((lt - dS + 0.1) / dL));
        p.armL.kit = 'down';
        p.armL.e = lerp(p.armL.e, lerp(p.armL.e - 14 * crouch, ikL.e, up2), w);
        p.armL.el = lerp(p.armL.el, lerp(p.armL.el + 8 * crouch, ikL.el, up2), w);
        p.armLFront = p.armLFront || p.armL.el > 60;
        const hN = lift / Hj;
        p.shadowW *= 1 - 0.4 * hN; p.shadowA *= 1 - 0.5 * hN;
        const bt = lt - TO + 0.05;
        const ba = smooth(bt / 0.12) * (1 - smooth((bt - 1.1) / 0.9));
        if (ba > 0 && o.burst !== false) p.fx.burst = { a: ba * w, s: 0.5 + 0.65 * outCubic(bt / 0.8), rot: 5 * sat(bt / 2), dy: 70 * sat((bt - 0.4) / 1.6) };
      });
      this._advance(o, t0 + dur);
      return this;
    }

    // -------------------------------------------------- rosto e olhar
    emotion(name, o = {}) {
      if (!EMOTIONS[name]) throw new Error('Aurudo: emoção desconhecida ' + name);
      const t = this._t(o);
      this.emotions.push({ t, name, dur: o.duration != null ? o.duration : 0.4, k: o.intensity != null ? o.intensity : 1 });
      this.emotions.sort((a, b) => a.t - b.t);
      if (o.hold) this._advance(o, t + o.hold);
      return this;
    }
    showEmotion(name, o) { return this.emotion(name, o); }

    /** Olhar: alvo {x,y} no mundo, ou 'camera' | 'left' | 'right' | 'up' | 'down' | 'forward'. follow: função t->{x,y}. */
    lookAt(target, o = {}) {
      const t = this._t(o);
      this.looks.push({ t, target, dur: o.duration != null ? o.duration : 0.35, head: o.head !== false });
      this.looks.sort((a, b) => a.t - b.t);
      if (o.hold) this._advance(o, t + o.hold);
      return this;
    }

    blink(o = {}) { this.extraBlinks.push(this._t(o)); return this; }

    // -------------------------------------------------- objetos
    /** Prende um elemento (dentro do mesmo container) a um ponto do corpo. */
    hold(el, o = {}) {
      const t0 = this._t(o);
      const t1 = o.until != null ? o.until : Infinity;
      el.style.position = 'absolute';
      el.style.left = '0';
      el.style.top = '0';
      el.style.transformOrigin = '0 0';
      if (el.parentNode !== this.rig.stage.parentNode) this.rig.el.appendChild(el);
      const pr = {
        el, anchor: o.anchor || [0, 0], scale: o.scale || 1, rot: o.rot || 0, z: o.z || 30,
        attach: () => o.to || 'handL',
        visible: (t) => (t >= t0 && t < t1 ? 1 : 0),
      };
      this.rig.props.push(pr);
      return this;
    }

    // -------------------------------------------------- avaliação
    static profile(u, accel, decel, ramp = 0.3) {
      // posição normalizada com aceleração/desaceleração (velocidade contínua)
      const r1 = accel ? ramp : 0, r2 = decel ? ramp : 0;
      const vmax = 1 / (1 - r1 / 2 - r2 / 2);
      if (u <= 0) return 0;
      if (u >= 1) return 1;
      if (u < r1) return (vmax * u * u) / (2 * r1);
      if (u > 1 - r2) { const q = 1 - u; return 1 - (vmax * q * q) / (2 * r2); }
      return vmax * (u - r1 / 2);
    }

    _rest() {
      return {
        t: 0, x: this.opts.x, y: this.opts.y, scale: this.opts.scale, facing: this.opts.facing, fvis: this.opts.facing,
        lift: 0, visible: 1, rigAlpha: 1, shadowW: 1, shadowA: 1, shadowDx: 0,
        pelvis: { dx: 0, dy: 0, rot: 0 }, torso: { rot: 0, sx: 1, sy: 1 }, head: { rot: 0, dx: 0, dy: 0 },
        armR: { e: 0, wr: 0, el: 0, point: 0, fs: 1, palm: 0, pt: 0, ps: 1, vf: 0 }, armL: { e: 0, wr: 0, el: 0, elw: 0, point: 0, kit: null, fs: 1, palm: 0, pt: 0, ps: 1, vf: 0 }, armRFront: false, armLFront: false,
        turn: 0, twist: 0, fx: {}, packClip: 0,
        footA: { dx: 0, dy: 0, rot: 0 }, footB: { dx: 0, dy: 0, rot: 0 },
        face: { ...BASE_FACE, lookX: 0, lookY: 0 }, blink: 0, cards: {}, moving: 0,
      };
    }

    _locomotion(p, t) {
      // último estado conhecido antes de t
      let state = { ...this.opts };
      let active = null;
      for (const m of this.moves) {
        if (m.t0 > t) break;
        if (t < m.t1) { active = m; break; }
        state = { ...state, ...m.to };
      }
      p.x = state.x; p.y = state.y; p.scale = state.scale; p.facing = state.facing; p.fvis = state.facing;
      // atividade contínua (0..1): desliga respiração/idle suavemente durante deslocamentos
      p.moving = 0;
      let lastWalk = null;
      for (const mv of this.moves) {
        if (mv.type === 'place') continue;
        if (mv.t0 > t + 0.4) break;
        p.moving = Math.max(p.moving, smooth((t - mv.t0 + 0.15) / 0.4) * smooth((mv.t1 + 0.5 - t) / 0.55));
        if (mv.type === 'walk' && mv.t1 <= t) lastWalk = mv;
      }
      // assentamento depois de parar: o corpo recebe o peso, compensa e relaxa
      if (lastWalk && lastWalk.decel && t - lastWalk.t1 < 0.7 && (!active || active.type === 'place')) {
        const G = lastWalk.G, u = (t - lastWalk.t1) / 0.7;
        p.pelvis.dy += G.bob * 0.9 * bell(sat(u / 0.55));
        p.torso.rot += -G.lean * 0.7 * bell(u);
        p.head.rot += G.lean * 0.5 * bell(sat((u - 0.12) / 0.88));
        p.head.dy += G.bob * 0.4 * bell(sat((u - 0.1) / 0.6));
      }
      if (!active || active.type === 'place') return;
      const m = active;
      const f = m.to.facing;
      const toLocal = (wx, wy, body, foot) => {
        const R = this.rig.R, P = R.parts[foot === 'a' ? 'boot_l' : 'boot_r'];
        const restX = P.x + P.w / 2;
        const cx = R.center + (wx - body.x) / (body.scale * f);
        const cy = R.ground + (wy - body.y) / body.scale;
        return [cx - restX, cy - (foot === 'a' ? R.ground : R.ground - 6)];
      };
      if (m.type === 'walk') {
        const b = this._bodyAt(m, t);
        p.x = b.x; p.y = b.y; p.scale = b.scale; p.facing = f; p.fvis = f;
        const G = m.G, T = m.T;
        const ph = (t - m.t0) / T; // fase contínua, em passos
        const k = Math.min(m.n - 1, Math.floor(ph));
        const st = m.steps[k];
        const u = ph - k;
        // o pé fica no ar só entre a saída e o contato; antes e depois, apoio duplo
        const su = sat((u - 0.06) / G.swing);
        const e = smoother(su);
        const plant = { ...m.plant0 };
        for (let i = 0; i <= k; i++) plant[m.steps[i].foot] = i < k ? m.steps[i].to : m.steps[i].from;
        for (const foot of ['a', 'b']) {
          const fp = foot === 'a' ? p.footA : p.footB;
          let wpos, lift = 0, rot = 0;
          if (foot === st.foot) {
            wpos = [lerp(st.from[0], st.to[0], e), lerp(st.from[1], st.to[1], e)];
            const dist = Math.hypot(st.to[0] - st.from[0], st.to[1] - st.from[1]) / b.scale;
            const amp = clamp(dist / (2 * G.step), 0.35, 1);
            lift = G.lift * Math.pow(bell(su), 0.9) * amp;
            // calcanhar sai primeiro (bico para baixo), bico sobe antes do contato
            rot = G.toe * amp * (0.8 * Math.sin(Math.PI * sat(su / 0.5)) * (su < 0.5 ? 1 : 0) - 0.6 * bell(sat((su - 0.45) / 0.55)));
          } else {
            wpos = plant[foot] || this._restFoot(b, foot, f);
            if (G.flight && u > 1 - G.flight) { const q = sat((u - (1 - G.flight)) / G.flight); lift = G.lift * 0.3 * bell(q); rot = G.toe * 0.5 * bell(q); }
          }
          const loc = toLocal(wpos[0], wpos[1], b, foot);
          fp.dx = loc[0]; fp.dy = loc[1] - lift; fp.rot = rot;
        }
        // amplitude do corpo cresce na arrancada e some na freada (sem saltos entre passos)
        const env = smooth((t - m.t0) / (0.8 * T)) * (m.decel ? smooth((m.t1 - t) / (0.8 * T)) : 1);
        const up = (1 + Math.cos(2 * Math.PI * (ph - 0.42))) / 2; // 1 na passagem, 0 logo após o contato
        const side = Math.sin(Math.PI * ph); // + apoio no pé b, - apoio no pé a
        p.pelvis.dy += -G.bob * up * env;
        p.pelvis.dx += G.sway * side * env;
        p.pelvis.rot += G.hipRot * side * env;
        p.torso.rot += G.lean * env - G.hipRot * 0.5 * side * env;
        // cabeça estável: absorve parte do sobe-desce e balança com atraso
        p.head.dy += G.bob * 0.35 * up * env;
        p.head.rot += G.hipRot * 0.25 * Math.sin(Math.PI * (ph - 0.2)) * env;
        // braços em oposição às pernas (pé 'a' à frente -> braço esquerdo à frente)
        const arm = G.arm * Math.sin(Math.PI * (ph - 0.08)) * env;
        p.armL.e += arm;
        p.armR.e += arm;
        // cotovelos levemente dobrados; o antebraço acompanha o balanço com atraso
        const fw = Math.sin(Math.PI * (ph - 0.3));
        p.armR.el += (9 + 8 * Math.max(0, -fw)) * env;
        p.armL.el += (9 + 8 * Math.max(0, fw)) * env;
        p.armR.wr += (Math.abs(arm) * 0.2 + 3 * fw) * env;
        p.armL.wr += -3 * fw * env;
        p.twist += -side * env;
        p.head.rot += 1.2 * env;
        p.shadowW = 1 + 0.04 * up * env;
      } else if (m.type === 'turn') {
        const u = sat((t - m.t0) / (m.t1 - m.t0));
        const e = smoother(u);
        const v = Math.cos(Math.PI * e) * m.from.facing;
        p.fvis = Math.sign(v || m.to.facing) * Math.max(0.04, Math.abs(v));
        p.facing = u < 0.5 ? m.from.facing : m.to.facing;
        p.pelvis.dy += 6 * bell(u);
        p.footA.dy -= 10 * bell(sat(u / 0.55));
        p.footB.dy -= 10 * bell(sat((u - 0.45) / 0.55));
        p.blinkForce = bell(sat((u - 0.32) / 0.36)); // pisca no meio da virada

      } else if (m.type === 'jump') {
        const u = sat((t - m.t0) / (m.t1 - m.t0));
        const A = 0.28, L = 0.78;
        const crouch = u < A ? smooth(u / A) : u > L ? bell(sat((u - L) / (1 - L))) * 0.8 : 0;
        const airU = sat((u - A) / (L - A));
        const air = u > A && u < L ? 4 * airU * (1 - airU) : 0;
        p.x = lerp(m.from.x, m.to.x, smooth(airU));
        p.y = lerp(m.from.y, m.to.y, smooth(airU));
        p.lift += m.height / p.scale * air;
        p.pelvis.dy += 34 * crouch;
        p.torso.sy *= 1 - 0.06 * crouch + 0.05 * (u > A && u < A + 0.12 ? bell((u - A) / 0.12) : 0);
        p.head.dy += 6 * crouch;
        const tuck = bell(airU) * (u > A && u < L ? 1 : 0);
        p.footA.dy -= 30 * tuck; p.footB.dy -= 24 * tuck;
        p.footA.rot += -8 * tuck; p.footB.rot += 6 * tuck;
        if (m.arms) {
          p.armR.e += -18 * crouch + 110 * tuck;
          p.armL.e += -14 * crouch + 100 * tuck;
          p.armRFront = p.armRFront || tuck > 0.4;
        }
        p.shadowW = 1 - 0.45 * air;
        p.shadowA = 1 - 0.6 * air;
      }
    }

    _idle(p, t) {
      // repouso: respiração lenta e discreta, peso trocando devagar, olhadinhas ocasionais
      const k = 1 - p.moving;
      const seed = this.opts.seed;
      const br = Math.sin((2 * Math.PI * t) / 3.8);
      p.torso.sy *= 1 + 0.007 * br * k;
      p.torso.sx *= 1 - 0.003 * br * k;
      p.head.dy += -1.6 * br * k;
      p.armR.e += (1.2 * br + 0.8 * noise1(t * 0.25, seed)) * k;
      p.armL.e += (1.2 * br + 0.8 * noise1(t * 0.25, seed + 5)) * k;
      const ws = noise1(t * 0.12, seed + 11);
      p.pelvis.dx += 3 * ws * k;
      p.pelvis.rot += 0.45 * ws * k;
      p.torso.rot += -0.3 * ws * k;
      p.head.rot += 0.9 * noise1(t * 0.17, seed + 21) * k;
      // sacadas: o olhar fica parado e muda rápido de tempos em tempos
      const sac = (P, s) => {
        const x = t / P, i = Math.floor(x);
        const h = (j) => rng((j * 7919 + s * 104729) >>> 0)() * 2 - 1;
        return lerp(h(i - 1), h(i), smooth(((x - i) * P) / 0.16));
      };
      p.face.lookX += 0.1 * sac(2.9, seed + 31) * k;
      p.face.lookY += 0.05 * sac(3.7, seed + 41) * k;
    }

    // trilha de chaves com transição: uma nova chave parte do valor atual (mesmo no meio de outra)
    static _track(list, t, vec) {
      let to = vec(list[0]), from = to, t0 = -1e9, dur = 0;
      for (let i = 1; i < list.length; i++) {
        const e = list[i];
        if (e.t > t) break;
        const w0 = dur > 0 ? smooth((e.t - t0) / dur) : 1;
        from = from.map((v, j) => lerp(v, to[j], w0));
        to = vec(e); t0 = e.t; dur = e.dur;
      }
      const w = dur > 0 ? smooth((t - t0) / dur) : 1;
      return from.map((v, j) => lerp(v, to[j], w));
    }

    _face(p, t) {
      const NF = FACE_KEYS.length;
      const vecE = (e) => {
        const P = EMOTIONS[e.name], b = P.body;
        const v = FACE_KEYS.map((key) => (P.face[key] != null ? lerp(BASE_FACE[key], P.face[key], e.k) : BASE_FACE[key]));
        v.push((b.headRot || 0) * e.k, (b.headDy || 0) * e.k, (b.lean || 0) * e.k);
        return v;
      };
      const ev = Aurudo._track(this.emotions, t, vecE);
      for (let i = 0; i < NF; i++) p.face[FACE_KEYS[i]] = ev[i];
      p.head.rot += ev[NF];
      p.head.dy += ev[NF + 1];
      p.torso.rot += ev[NF + 2];
      // olhar
      const vecL = (l) => {
        const tg = typeof l.target === 'function' ? l.target(t) : l.target;
        if (tg == null) return [0, 0];
        if (tg.look) return [tg.look[0] * p.facing, tg.look[1]];
        if (typeof tg === 'string') {
          const f = p.facing;
          return { camera: [0.15 * f, 0.05], forward: [0.8 * f, 0], left: [-0.9, 0], right: [0.9, 0], up: [0.15 * f, -1], down: [0.1 * f, 0.9], center: [0, 0] }[tg] || [0, 0];
        }
        const hx = p.x, hy = p.y - 820 * p.scale;
        return [clamp((tg.x - hx) / 320, -1, 1), clamp((tg.y - hy) / 360, -1, 1)];
      };
      const [lx, ly] = Aurudo._track(this.looks, t, vecL);
      let lc = this.looks[0];
      for (const l of this.looks) if (l.t <= t) lc = l;
      p.face.lookX += lx; p.face.lookY += ly;
      if (lc.head !== false) { p.head.rot += ly * -4 * p.facing + lx * 3; p.head.dx += lx * 6 * p.facing; }
      // piscadas automáticas (sementes fixas)
      let bl = p.blinkForce || 0;
      const times = this._blinkTimes();
      for (const bt of times) { const d = t - bt; if (d >= 0 && d < 0.2) bl = Math.max(bl, bell(d / 0.2)); }
      p.blink = clamp(bl, 0, 1);
    }


    _blinkTimes() {
      if (this._bt && this._btN === this.extraBlinks.length) return this._bt;
      const r = rng(this.opts.seed * 97 + 13);
      const out = [];
      if (this.autoBlink) { let t = 0.6 + r() * 1.5; while (t < 600) { out.push(t); if (r() < 0.18) out.push(t + 0.28); t += 2.2 + r() * 3.2; } }
      this._bt = out.concat(this.extraBlinks);
      this._btN = this.extraBlinks.length;
      return this._bt;
    }

    _cards(p, t) {
      for (const c of this.clips) {
        if (!c.card || t < c.t0 - c.fade || t >= c.t1 + c.fade) continue;
        // fade <= 0.02: corte seco (troca de desenho, como na animação 2D), sem quadro com fantasma
        const a = c.fade <= 0.02 ? (t >= c.t0 && t < c.t1 ? 1 : 0)
          : smooth((t - (c.t0 - c.fade)) / (2 * c.fade)) * (1 - smooth((t - (c.t1 - c.fade)) / (2 * c.fade)));
        const lt = t - c.t0, dur = c.t1 - c.t0;
        const st = { alpha: a, parts: {} };
        const cn = c.card;
        if (cn === 'think') {
          // dois toques lentos no queixo e depois quieto, só respirando
          const taps = lt > 0.5 && lt < 2.1 ? Math.max(0, Math.sin(2 * Math.PI * 0.9 * (lt - 0.5))) : 0;
          st.parts.hand = { rot: 6 * taps };
          st.parts.particles = { dy: -4 * Math.sin(lt * 1.6), alpha: smooth(lt / 0.5) };
          st.dy = -1.5 * Math.sin(lt * 1.65);
        } else if (cn === 'celebrate') {
          // um pulo (0-0.62s), pouso amortecido e balanço que acalma
          const J = 0.62, air = lt < J ? 4 * (lt / J) * (1 - lt / J) : 0;
          const land = bell(sat((lt - J) / 0.3));
          const calm = Math.exp(-Math.max(0, lt - J) * 1.6);
          p.lift = Math.max(p.lift, 95 * air);
          st.dy = 10 * land + 3 * Math.sin((lt - J) * 4.2) * calm * (lt > J ? 1 : 0);
          st.parts.arm = { rot: 6 * Math.sin(2 * Math.PI * 1.3 * lt) * calm, dy: -4 * air };
          st.parts.particles = { s: 1 + 0.05 * Math.sin(lt * 2.6), rot: 2 * Math.sin(lt * 1.4) };
          p.shadowW = 1 - 0.4 * air; p.shadowA = 1 - 0.5 * air;
        } else if (cn === 'study') {
          const tap = Math.max(0, Math.sin(2 * Math.PI * 3.2 * lt)) * (Math.sin(lt * 1.3) > -0.4 ? 1 : 0);
          st.parts.hand = { rot: 10 * tap, dy: 4 * tap };
          st.dy = -2 * Math.sin(lt * 2);
        } else if (cn === 'farm') {
          st.parts.arm = { rot: -3 * Math.sin(lt * 3) };
          st.parts.orb = { rot: -3 * Math.sin(lt * 3), s: 1 + 0.06 * Math.sin(lt * 6) };
        } else if (cn === 'frustrated') {
          st.parts.scribble = { rot: lt * 220, s: 1 + 0.06 * Math.sin(lt * 8) };
          st.parts.sparks = { alpha: 0.5 + 0.5 * Math.abs(Math.sin(lt * 5)) };
          st.dx = 3 * Math.sin(lt * 30) * Math.max(0, 1 - lt);
        }
        if (c.opts.dx) st.dx = (st.dx || 0) + c.opts.dx;
        if (c.opts.dy) st.dy = (st.dy || 0) + c.opts.dy;
        if (c.opts.k) st.k = c.opts.k;
        p.cards[cn] = st;
        p.rigAlpha = Math.min(p.rigAlpha, 1 - a);
      }
    }

    evaluate(t) {
      const p = this._rest();
      p.t = t;
      p.turn = Aurudo._track(this.turns, t, (e) => [e.v])[0];
      this._locomotion(p, t);
      this._idle(p, t);
      this._face(p, t);
      for (const c of this.clips) {
        if (c.card || !c.apply) continue;
        if (t < c.t0 - (c.fin || 0) * 0 || t >= c.t1) continue;
        const w = smooth((t - c.t0) / (c.fin || 1e-3)) * smooth((c.t1 - t) / (c.fout || 1e-3));
        if (w > 0) c.apply(p, t, w, c);
      }
      this._cards(p, t);
      return p;
    }

    render(t) {
      const p = this.evaluate(t);
      this.rig.draw(p);
      this.pose_ = p;
      return p;
    }

    /** Liga o ator a uma timeline GSAP: render(t) a cada quadro, inclusive em seek. */
    attach(tl, offset = 0, duration) {
      const D = duration || Math.max(this.duration, 0.1);
      const proxy = { t: 0 };
      tl.fromTo(proxy, { t: 0 }, { t: D, duration: D, ease: 'none', immediateRender: false, onUpdate: () => this.render(proxy.t) }, offset);
      this.render(0);
      return this;
    }

    worldPoint(name) { return this.rig.worldPoint(name); }
  }

  Aurudo.GAITS = {
    // stepT: duração de um passo (s); step: avanço do corpo por passo (px do canvas do rig, escala 1);
    // lift/bob/sway em px do canvas; hipRot/lean/arm/toe em graus; swing: fração do passo com o pé no ar
    walk: { stepT: 0.62, step: 190, lift: 28, bob: 7, sway: 5, hipRot: 1.5, lean: 3, arm: 14, toe: 7, swing: 0.8, flight: 0 },
    step: { stepT: 0.5, step: 90, lift: 14, bob: 3, sway: 3, hipRot: 0.8, lean: 0.5, arm: 4, toe: 4, swing: 0.8, flight: 0 },
    run: { stepT: 0.33, step: 320, lift: 46, bob: 13, sway: 3, hipRot: 2, lean: 8, arm: 28, toe: 11, swing: 0.74, flight: 0.25 },
    sneak: { stepT: 0.85, step: 110, lift: 20, bob: 3, sway: 6, hipRot: 1, lean: 5, arm: 4, toe: 5, swing: 0.82, flight: 0 },
  };

  Aurudo.EMOTIONS = EMOTIONS;
  Aurudo.M = M;
  Aurudo.rng = rng;
  Aurudo.noise1 = noise1;
  Aurudo.EASES = EASES;
  global.Aurudo = Aurudo;
})(typeof window !== 'undefined' ? window : globalThis);
