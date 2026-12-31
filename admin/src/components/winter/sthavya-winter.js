/* <sthavya-winter> : seasonal snow globe for the STHAVYA admin sidebar.
   Shows 1 Dec to 15 Jan. Add the "always" attribute to test at other times. */
(() => {
if (customElements.get('sthavya-winter')) return;
const rnd = (a, b) => a + Math.random() * (b - a);

class SthavyaWinter extends HTMLElement {
  connectedCallback() {
    const now = new Date(), m = now.getMonth();
    this.year = m === 11 ? now.getFullYear() + 1 : now.getFullYear();
    this.key = 'sthavya-winter-hidden-' + this.year;
    let hidden; try { hidden = localStorage.getItem(this.key); } catch {}
    const season = m === 11 || (m === 0 && now.getDate() <= 15);
    if (!this.hasAttribute('always') && (!season || hidden)) return;
    const flakes = Array.from({ length: 22 }, () =>
      `<circle class="f" cx="${rnd(0, 200)}" cy="0" r="${rnd(.6, 1.8)}" fill="#fff" style="animation-delay:-${rnd(0, 5)}s;animation-duration:${rnd(3, 6)}s"/>`).join('');
    const tree = [[52,64],[62,74],[72,86]].map(([top, base], i) =>
      `<path d="M165 ${top} L${178 + i * 3} ${base} H${152 - i * 3}Z" fill="#1F7A4D"/>`).join('');
    const bulbs = [[161,62,'#FFD66B'],[169,70,'#FF5A5F'],[158,73,'#62C6D6'],[173,82,'#FFD66B'],[160,83,'#FF5A5F']]
      .map(([x, y, c], i) => `<circle class="b" cx="${x}" cy="${y}" r="2.5" fill="${c}" style="animation-delay:${i * .25}s"/>`).join('');
    const root = this.shadowRoot || this.attachShadow({ mode: 'open' });
    root.innerHTML = `<style>
      :host{display:block;container-type:inline-size;margin-bottom:8px;position:relative;font:700 12px/1.3 system-ui,sans-serif}
      button{border:0;padding:0;cursor:pointer;font:inherit;color:#fff}
      .globe{display:block;width:100%;border-radius:12px;overflow:hidden;background:#17204A;position:relative}
      button:focus-visible{outline:2px solid #F5B800;outline-offset:2px}
      svg{display:block;width:100%;height:auto}
      .t{position:absolute;left:10px;top:8px;text-align:left}.t small{display:block;font-weight:400;opacity:.8}
      .x{position:absolute;right:4px;top:4px;background:#0008;border-radius:99px;width:22px;height:22px}
      .f{animation:fall linear infinite}@keyframes fall{from{transform:translateY(-6px)}to{transform:translateY(112px)}}
      .b{animation:tw .9s ease-in-out infinite alternate}@keyframes tw{to{opacity:.25}}
      .shake{animation:sh .5s}@keyframes sh{20%{transform:rotate(-4deg)}40%{transform:rotate(4deg)}60%{transform:rotate(-3deg)}80%{transform:rotate(2deg)}}
      @container (max-width:100px){.t,.x{display:none}svg{height:48px}}
      @media (prefers-reduced-motion:reduce){*{animation:none!important}}
    </style>
    <button class="globe" type="button" aria-label="Winter magic: shake the snow globe">
      <span class="t"><span class="c"></span><small>Tap the globe ❄</small></span>
      <svg viewBox="0 0 200 110" preserveAspectRatio="xMidYMax slice" aria-hidden="true">
        <circle cx="132" cy="36" r="9" fill="#FFF3C4"/><circle cx="128" cy="33" r="8" fill="#17204A"/>
        <path d="M0 86Q55 72 105 86T200 82V110H0Z" fill="#EEF4FF"/>
        <path d="M20 62h34v28H20z" fill="#B4533F"/><path d="M14 64L37 44L60 64Z" fill="#fff"/><path d="M31 70h12v11H31z" fill="#FFD66B"/>
        ${tree}${bulbs}<path d="M165 45l2 5 5 1-4 3 1 5-4-3-4 3 1-5-4-3 5-1z" fill="#FFD66B"/>
        <g><path d="M76 92v-8l8-2 8-10h22l9 10 9 2v8z" fill="#F5B800"/><path d="M94 76h9v7H88zm13 0h6l6 7h-12z" fill="#17204A"/>
        <circle cx="88" cy="93" r="6" fill="#111"/><circle cx="119" cy="93" r="6" fill="#111"/>
        <path d="M93 72Q100 52 117 64L110 72Z" fill="#E5383B"/><path d="M91 70h22v4H91z" fill="#fff"/><circle cx="117" cy="65" r="3.5" fill="#fff"/></g>
        ${flakes}
      </svg>
    </button>
    <button class="x" type="button" aria-label="Hide winter decoration this season">×</button>`;
    const globe = root.querySelector('.globe'), label = root.querySelector('.c');
    this.turn = 0;
    globe.onclick = () => {
      globe.classList.remove('shake'); void globe.offsetWidth; globe.classList.add('shake');
      this.magic(this.turn++ % 3);
    };
    root.querySelector('.x').onclick = () => {
      try { localStorage.setItem(this.key, '1'); } catch {}
      this.stop(); clearInterval(this.timer); this.style.display = 'none';
    };
    const newYear = new Date(this.year, 0, 1).getTime();
    let before = Date.now() < newYear;
    const tick = () => {
      const s = Math.max(0, Math.floor((newYear - Date.now()) / 1000));
      label.textContent = !s ? `Happy New Year ${this.year}` :
        s > 86400 ? `${Math.ceil(s / 86400)} days to ${this.year}` :
        `${this.year} in ${s / 3600 | 0}h ${(s % 3600) / 60 | 0}m ${s % 60}s`;
      if (!s && before) { before = false; this.magic(2); }
    };
    tick(); this.timer = setInterval(tick, 1000);
    this.esc = e => e.key === 'Escape' && this.stop();
    addEventListener('keydown', this.esc);
  }

  disconnectedCallback() { this.stop(); clearInterval(this.timer); removeEventListener('keydown', this.esc); }
  stop() { cancelAnimationFrame(this.raf); this.layer?.remove(); this.layer = null; }

  magic(kind) {
    this.stop();
    const c = this.layer = document.createElement('canvas'), g = c.getContext('2d');
    const W = innerWidth, H = innerHeight, d = devicePixelRatio || 1;
    c.width = W * d; c.height = H * d; g.scale(d, d);
    c.setAttribute('aria-hidden', 'true');
    c.style.cssText = 'position:fixed;inset:0;width:100%;height:100%;pointer-events:none;z-index:9999';
    document.body.append(c);
    const text = [ 'Let it snow', 'Gifts on the way', (Date.now() < new Date(this.year, 0, 1) ? 'Cheers to ' : 'Happy New Year ') + this.year ][kind];
    const title = y => { g.fillStyle = '#fff'; g.textAlign = 'center'; g.font = `800 ${Math.min(64, W / 12)}px system-ui,sans-serif`; g.fillText(text, W / 2, y); };
    if (matchMedia('(prefers-reduced-motion:reduce)').matches) {
      g.fillStyle = '#17204A'; g.fillRect(0, 0, W, 130); title(88);
      setTimeout(() => this.layer === c && this.stop(), 3000); return;
    }
    const flakes = Array.from({ length: kind === 0 ? 420 : 90 }, () => ({ x: rnd(0, W), y: rnd(-H, 0), r: rnd(1, 4.5), v: rnd(70, 220), p: rnd(0, 7) }));
    let sparks = [], gifts = [], next = 0, nextGift = .4, last = 0, start;
    const box = (x, y, w, h, f, r = 0) => { g.fillStyle = f; g.beginPath(); g.roundRect(x, y, w, h, r); g.fill(); };
    const dot = (x, y, r, f) => { g.fillStyle = f; g.beginPath(); g.arc(x, y, r, 0, 7); g.fill(); };
    const frame = now => {
      start ??= now;
      const t = (now - start) / 1000, dt = Math.min(.033, t - last); last = t;
      if (t > 8) return this.stop();
      g.clearRect(0, 0, W, H);
      g.globalAlpha = Math.max(0, Math.min(1, t * 2, 8 - t));
      g.fillStyle = 'rgba(10,16,48,.76)'; g.fillRect(0, 0, W, H);   // night falls
      for (const f of flakes) {
        f.y += f.v * dt; f.x += Math.sin(t * 1.5 + f.p) * 40 * dt + (kind === 0 ? 50 * dt : 0);
        if (f.y > H) { f.y = -5; f.x = rnd(-100, W); }
        dot(f.x, f.y, f.r, '#fff');
      }
      if (kind === 0) {                                              // snow piles up
        const h = Math.min(70, t * 14);
        g.fillStyle = '#EEF4FF'; g.beginPath(); g.moveTo(0, H);
        for (let x = 0; x <= W + 20; x += 20) g.lineTo(x, H - h - Math.sin(x / 90) * h / 4);
        g.lineTo(W, H); g.fill(); title(H * .4);
      }
      if (kind === 1) {                                              // Santa car delivery
        const x = -160 + (W + 320) * t / 7, y = H - 70;
        box(0, y + 48, Math.max(0, x), 5, '#ffffff55'); title(H * .4);
        if (t > nextGift && x < W) { gifts.push({ x, y, vx: rnd(-90, -20), vy: rnd(-520, -300), c: ['#E5383B','#1F7A4D','#62C6D6'][gifts.length % 3] }); nextGift += .35; }
        for (const q of gifts) {
          q.vy += 900 * dt; q.y += q.vy * dt; q.x += q.vx * dt;
          if (q.y > H - 34) { q.y = H - 34; q.vy *= -.4; q.vx *= .8; }
          box(q.x, q.y, 24, 24, q.c, 4); box(q.x + 10, q.y, 4, 24, '#FFD66B'); box(q.x, q.y + 10, 24, 4, '#FFD66B');
        }
        box(x, y + 12, 130, 34, '#F5B800', 14); box(x + 30, y - 12, 66, 34, '#F5B800', 14);
        box(x + 40, y - 4, 22, 16, '#17204A', 4); box(x + 68, y - 4, 20, 16, '#17204A', 4);
        for (const w of [28, 102]) { dot(x + w, y + 46, 14, '#111'); dot(x + w, y + 46, 5, '#ccc'); }
        g.fillStyle = '#E5383B'; g.beginPath(); g.moveTo(x + 40, y - 12); g.quadraticCurveTo(x + 56, y - 60, x + 100, y - 34); g.lineTo(x + 86, y - 12); g.fill();
        box(x + 36, y - 16, 56, 9, '#fff', 4); dot(x + 101, y - 33, 8, '#fff');
      }
      if (kind === 2) {                                              // fireworks
        if (t > next && t < 6.5) {
          const x = rnd(W * .15, W * .85), y = rnd(H * .12, H * .55), col = ['#F5B800','#FF5A5F','#62C6D6','#72D49B','#D9A0FF'][sparks.length % 5 | 0];
          for (let i = 0; i < 70; i++) { const a = i / 70 * 6.28, s = rnd(80, 260); sparks.push({ x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: 1.4, col }); }
          sparks.push({ life: 0 }); next += .45;
        }
        sparks = sparks.filter((s, i) => s.life > 0 || i > sparks.length - 3);
        for (const s of sparks) if (s.life > 0) {
          s.life -= dt; s.vy += 90 * dt; s.vx *= .98; s.x += s.vx * dt; s.y += s.vy * dt;
          dot(s.x, s.y, Math.max(0, s.life * 2.4), s.col);
        }
        title(H * .5);
      }
      this.raf = requestAnimationFrame(frame);
    };
    this.raf = requestAnimationFrame(frame);
  }
}
customElements.define('sthavya-winter', SthavyaWinter);
})();
