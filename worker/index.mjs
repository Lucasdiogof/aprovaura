// Smart Link de distribuicao: /baixar escolhe a loja (ou a Web) pelo aparelho.
// Nao toca em login/cadastro/Supabase; o resto do site continua servido direto pelos assets.
const PLAY = 'https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura';
const IOS = 'https://apps.apple.com/br/app/aprovaura/id6817047910';

const UTM = ['utm_source', 'utm_medium', 'utm_campaign', 'utm_content', 'utm_term'];
const BOT = /bot|crawl|spider|facebookexternalhit|facebot|whatsapp\/|slurp|embedly|skypeuripreview|pinterest|inspectiontool/i;
// Navegadores internos (webview de apps): o redirecionamento direto nem sempre abre a loja.
const IAB = /FBAN|FBAV|FB_IAB|FBIOS|Instagram|WhatsApp|Messenger|musical_ly|TikTok|Snapchat|MicroMessenger|Line\//i;

const T = {
  pt: ['Baixe o AprovAura', 'Questões comentadas, flashcards, teoria e redação para ENEM, vestibulares e concursos.', 'Usar no navegador', 'Se não abrir sozinho, toque no botão da sua loja.'],
  en: ['Get AprovAura', 'Explained questions, flashcards, theory and essays for ENEM, entrance exams and civil-service tests.', 'Use in the browser', 'If it does not open, tap your store button.'],
  es: ['Descarga AprovAura', 'Preguntas comentadas, flashcards, teoría y redacción para ENEM, exámenes de ingreso y concursos.', 'Usar en el navegador', 'Si no se abre solo, toca el botón de tu tienda.'],
};

const esc = (s) => s.replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);

export function os(ua) {
  if (/Android/i.test(ua)) return 'android';
  if (/iPhone|iPad|iPod/i.test(ua)) return 'ios';
  if (/Macintosh/i.test(ua)) return 'mac'; // iPadOS 13+ finge ser Mac: decide no navegador por toque
  if (/Windows NT|X11|CrOS|Linux/i.test(ua)) return 'desktop';
  return 'other';
}

// So repassa a Play o que o app de atribuicao entende (ids [a-z0-9_-]{1,40}) e o codigo de indicacao.
export function playUrl(q) {
  const parts = [];
  for (const k of UTM) {
    const v = (q.get(k) || '').toLowerCase();
    if (/^[a-z0-9_-]{1,40}$/.test(v)) parts.push(`${k}=${v}`);
  }
  const ref = q.get('ref') || '';
  if (/^[A-Za-z0-9]{4,12}$/.test(ref)) parts.push(`ref=${ref.toUpperCase()}`);
  return parts.length ? `${PLAY}&referrer=${encodeURIComponent(parts.join('&'))}` : PLAY;
}

function page({ origin, web, play, ios, lang, auto, og }) {
  const [title, sub, webLabel, hint] = T[lang];
  const btn = (href, label, cls) => `<a class="b ${cls}" href="${esc(href)}">${label}</a>`;
  const go = auto ? `<script>setTimeout(function(){location.replace(${JSON.stringify(auto).replace(/</g, '\\u003c')})},60)</script>` : '';
  return `<!doctype html><html lang="${lang}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>${title}</title><meta name="robots" content="noindex"><meta name="description" content="${esc(sub)}">
<meta property="og:title" content="${title}"><meta property="og:description" content="${esc(sub)}"><meta property="og:type" content="website">
<meta property="og:image" content="${origin}/icons/Icon-512.png"><meta name="twitter:card" content="summary">
<style>body{margin:0;min-height:100vh;display:grid;place-items:center;background:#F8FAFE;font:16px/1.4 Arial,Helvetica,sans-serif;color:#1d1b2e}
main{width:min(92vw,400px);padding:28px 24px;background:#fff;border:1px solid #E2DAF7;border-radius:20px;text-align:center}
img{width:72px;height:72px;border-radius:16px}h1{margin:12px 0 6px;font-size:22px;color:#5b4bd5}p{margin:0 0 18px;color:#555}
.b{display:block;margin:10px 0;padding:14px;border-radius:12px;font-weight:700;text-decoration:none}
.s{background:#7B6CF2;color:#fff}.w{border:2px solid #7B6CF2;color:#5b4bd5}small{display:block;margin-top:14px;color:#777}</style></head>
<body><main><img src="${origin}/icons/Icon-192.png" alt="AprovAura"><h1>${title}</h1><p>${sub}</p>
${btn(play, 'Google Play', 's')}${btn(ios, 'App Store', 's')}${btn(web, webLabel, 'w')}${auto ? `<small>${hint}</small>` : ''}</main>${go}</body></html>`;
}

const NOSTORE = { 'cache-control': 'no-store', vary: 'User-Agent, Accept-Language', 'x-robots-tag': 'noindex' };
const redirect = (to) => new Response(null, { status: 302, headers: { ...NOSTORE, location: to } });
const html = (body) => new Response(body, { headers: { ...NOSTORE, 'content-type': 'text/html; charset=utf-8' } });

export default {
  async fetch(req, env) {
    const url = new URL(req.url);
    if (!/^\/baixar\/?$/.test(url.pathname)) return env.ASSETS.fetch(req);
    if (req.method !== 'GET' && req.method !== 'HEAD') return new Response('Method Not Allowed', { status: 405, headers: { allow: 'GET, HEAD' } });

    const ua = req.headers.get('user-agent') || '';
    const q = url.searchParams;
    // ?to=android|ios|web forca o destino (QR por plataforma, testes); nao segue para a Web.
    const to = q.get('to');
    const web = new URL('/', url);
    q.forEach((v, k) => { if (k !== 'to') web.searchParams.append(k, v); });
    const play = playUrl(q);
    const lang = ['pt', 'en', 'es'].find((l) => (req.headers.get('accept-language') || 'pt').toLowerCase().startsWith(l)) || 'pt';
    const ctx = { origin: url.origin, web: web.href, play, ios: IOS, lang };

    if (to === 'android') return redirect(play);
    if (to === 'ios') return redirect(IOS);
    if (to === 'web') return redirect(web.href);
    if (BOT.test(ua)) return html(page({ ...ctx, auto: null }));

    const kind = os(ua);
    const store = kind === 'android' ? play : kind === 'ios' ? IOS : null;
    if (store) return IAB.test(ua) ? html(page({ ...ctx, auto: store })) : redirect(store);
    if (kind === 'desktop') return redirect(web.href);
    if (kind === 'mac') {
      const js = `<script>location.replace(navigator.maxTouchPoints>1?${JSON.stringify(IOS)}:${JSON.stringify(web.href).replace(/</g, '\\u003c')})</script>`;
      return html(`<!doctype html><meta charset="utf-8"><title>AprovAura</title><noscript><meta http-equiv="refresh" content="0;url=${esc(web.href)}"></noscript>${js}`);
    }
    return html(page({ ...ctx, auto: null }));
  },
};
