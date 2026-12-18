import test from 'node:test';
import assert from 'node:assert/strict';
import worker from './index.mjs';

const UA = {
  android: 'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 Chrome/125.0 Mobile Safari/537.36',
  iphone: 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Version/17.5 Mobile/15E148 Safari/604.1',
  ipad: 'Mozilla/5.0 (iPad; CPU OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Version/17.5 Mobile/15E148 Safari/604.1',
  windows: 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 Chrome/125.0 Safari/537.36',
  linux: 'Mozilla/5.0 (X11; Linux x86_64; rv:126.0) Gecko/20100101 Firefox/126.0',
  mac: 'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 Version/17.5 Safari/605.1.15',
  fbAndroid: 'Mozilla/5.0 (Linux; Android 14; Pixel 8; wv) AppleWebKit/537.36 Chrome/125.0 Mobile Safari/537.36 [FB_IAB/FB4A;FBAV/460.0.0.0;]',
  igIphone: 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_5 like Mac OS X) AppleWebKit/605.1.15 Mobile/15E148 Instagram 330.0.0 (iPhone14,2)',
  fbBot: 'facebookexternalhit/1.1 (+http://www.facebook.com/externalhit_uatext.php)',
  waBot: 'WhatsApp/2.24.10.79 A',
};
const ASSETS = { fetch: async () => new Response('asset') };
const get = (path, ua, extra = {}) =>
  worker.fetch(new Request(`https://aprovaura.lucksrei.com${path}`, { headers: { ...(ua ? { 'user-agent': ua } : {}), ...extra } }), { ASSETS });
const PLAY = 'https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura';
const IOS = 'https://apps.apple.com/br/app/aprovaura/id6817047910';

test('Android vai para a Play, iPhone/iPad para a App Store', async () => {
  for (const [ua, to] of [[UA.android, PLAY], [UA.iphone, IOS], [UA.ipad, IOS]]) {
    const r = await get('/baixar', ua);
    assert.equal(r.status, 302);
    assert.equal(r.headers.get('location'), to);
    assert.equal(r.headers.get('cache-control'), 'no-store');
  }
});

test('computador vai para a Web preservando ref e UTM', async () => {
  for (const ua of [UA.windows, UA.linux]) {
    const r = await get('/baixar?ref=NY5WDE&utm_source=meta&utm_campaign=apv01', ua);
    assert.equal(r.status, 302);
    assert.equal(r.headers.get('location'), 'https://aprovaura.lucksrei.com/?ref=NY5WDE&utm_source=meta&utm_campaign=apv01');
  }
});

test('UTM e ref viram referrer da Play so se validos (formato do app de atribuicao)', async () => {
  const r = await get('/baixar?utm_source=Meta&utm_medium=paid&utm_campaign=apv01&utm_content=set1&utm_term=cr_2&ref=ny5wde', UA.android);
  const ref = new URL(r.headers.get('location')).searchParams.get('referrer');
  assert.equal(ref, 'utm_source=meta&utm_medium=paid&utm_campaign=apv01&utm_content=set1&utm_term=cr_2&ref=NY5WDE');
  const bad = await get('/baixar?utm_source=meta&utm_campaign=%22%3E%3Cscript%3E&ref=a', UA.android);
  assert.equal(new URL(bad.headers.get('location')).searchParams.get('referrer'), 'utm_source=meta');
  assert.equal((await get('/baixar', UA.android)).headers.get('location'), PLAY);
});

test('iOS nao recebe parametros extras na App Store', async () => {
  assert.equal((await get('/baixar?utm_source=meta&ref=ABCD12', UA.iphone)).headers.get('location'), IOS);
});

test('Mac decide por toque (iPad) ou Web, sem redirecionar no servidor', async () => {
  const r = await get('/baixar?ref=ABCD12', UA.mac);
  const b = await r.text();
  assert.equal(r.status, 200);
  assert.match(b, /maxTouchPoints>1\?"https:\/\/apps\.apple\.com/);
  assert.match(b, /https:\/\/aprovaura\.lucksrei\.com\/\?ref=ABCD12/);
});

test('navegadores internos recebem pagina com botoes e tentativa automatica', async () => {
  const fb = await (await get('/baixar?utm_source=meta', UA.fbAndroid)).text();
  assert.match(fb, /location\.replace\("https:\/\/play\.google\.com/);
  assert.match(fb, /App Store/);
  const ig = await get('/baixar', UA.igIphone);
  assert.equal(ig.status, 200);
  assert.match(await ig.text(), /location\.replace\("https:\/\/apps\.apple\.com/);
});

test('robos de preview recebem OG tags e nenhum redirecionamento', async () => {
  for (const ua of [UA.fbBot, UA.waBot]) {
    const r = await get('/baixar', ua);
    const b = await r.text();
    assert.equal(r.status, 200);
    assert.match(b, /og:image/);
    assert.doesNotMatch(b, /<script/);
  }
});

test('dispositivo desconhecido ve as tres opcoes; idioma segue Accept-Language', async () => {
  const b = await (await get('/baixar', '', { 'accept-language': 'es-AR' })).text();
  for (const s of ['Google Play', 'App Store', 'Usar en el navegador']) assert.ok(b.includes(s), s);
});

test('?to= forca destino e nao vaza para a Web; metodo invalido e outros caminhos', async () => {
  assert.equal((await get('/baixar?to=ios', UA.android)).headers.get('location'), IOS);
  assert.equal((await get('/baixar?to=web&ref=ABCD12', UA.android)).headers.get('location'), 'https://aprovaura.lucksrei.com/?ref=ABCD12');
  const post = await worker.fetch(new Request('https://aprovaura.lucksrei.com/baixar', { method: 'POST' }), { ASSETS });
  assert.equal(post.status, 405);
  assert.equal(await (await get('/outra', UA.android)).text(), 'asset');
});

test('parametro malicioso nunca chega ao HTML sem escape', async () => {
  const b = await (await get('/baixar?x=%22%3E%3Cscript%3Ealert(1)%3C/script%3E', '')).text();
  assert.doesNotMatch(b, /<script>alert/);
});
