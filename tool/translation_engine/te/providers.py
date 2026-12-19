"""Provedores de traducao. Para adicionar um: subclasse de Provider + register('nome', Classe)
(ou 'plugin': 'modulo.python' na config; o modulo chama te.providers.register).
Credenciais SO por variavel de ambiente (nome da variavel vem da config) - nunca em arquivo/log."""
import importlib
import json
import os
import re
import threading
import time
import urllib.error
import urllib.request
from collections import deque

# Franquias gratuitas mensais (caracteres). Config so pode REDUZIR, nunca aumentar.
FREE_CHARS_MONTH = {'azure': 2_000_000, 'google': 500_000}


class ProviderError(Exception):
    pass


class QuotaExceeded(ProviderError):
    pass


def http_json(url, payload, headers, timeout=120, retries=3):
    data = json.dumps(payload).encode()
    h = {'Content-Type': 'application/json', **headers}
    for k in range(retries):
        try:
            req = urllib.request.Request(url, data=data, headers=h, method='POST')
            with urllib.request.urlopen(req, timeout=timeout) as r:
                return json.loads(r.read().decode('utf-8'))
        except urllib.error.HTTPError as e:
            body = e.read().decode('utf-8', 'replace')[:200]
            if e.code in (429, 500, 502, 503, 504) and k < retries - 1:
                time.sleep(float(e.headers.get('Retry-After') or 2 ** (k + 1)))
                continue
            if e.code in (402, 403) or 'quota' in body.lower():
                raise QuotaExceeded('HTTP %s: %s' % (e.code, body))
            raise ProviderError('HTTP %s: %s' % (e.code, body))
        except (urllib.error.URLError, TimeoutError, OSError) as e:
            if k < retries - 1:
                time.sleep(2 ** (k + 1))
                continue
            raise ProviderError('rede: %s' % e)


class Provider:
    name = ''
    max_items = 100          # segmentos por requisicao
    max_chars = 20000        # caracteres por requisicao
    max_workers = 4
    chars_per_min = None     # throttling do plano gratuito
    local = False            # sem cobranca por traducao
    html = True              # False: envia Markdown puro (LLMs)

    def __init__(self, cfg=None):
        self.cfg = cfg or {}
        self._gate = threading.Lock()
        self._win = deque()

    def missing(self):
        """None se pronto; senao motivo (sem expor segredos)."""
        return None

    def _env(self, key, default=''):
        return os.environ.get(self.cfg.get(key, ''), default) if self.cfg.get(key) else default

    def monthly_limit(self):
        free = FREE_CHARS_MONTH.get(self.name)
        if free is None:
            return None
        lim = min(self.cfg.get('monthly_limit', free), free)
        return int(lim * float(self.cfg.get('safety', 0.9)))

    def throttle(self, n):
        if not self.chars_per_min:
            return
        with self._gate:
            while True:
                now = time.time()
                while self._win and now - self._win[0][0] > 60:
                    self._win.popleft()
                if sum(c for _, c in self._win) + n <= self.chars_per_min or not self._win:
                    self._win.append((now, n))
                    return
                time.sleep(max(0.5, 60 - (now - self._win[0][0])))

    def translate(self, texts, src, tgt):  # texts em HTML minimo -> lista de mesma ordem
        raise NotImplementedError


class Azure(Provider):
    name = 'azure'
    max_items, max_chars, max_workers = 100, 30000, 4
    chars_per_min = 30000  # F0: 33.3k/min

    def missing(self):
        return None if self._env('key_env') else 'defina a variavel de ambiente da chave (key_env)'

    def translate(self, texts, src, tgt):
        base = self.cfg.get('endpoint', 'https://api.cognitive.microsofttranslator.com')
        h = {'Ocp-Apim-Subscription-Key': self._env('key_env')}
        if self._env('region_env'):
            h['Ocp-Apim-Subscription-Region'] = self._env('region_env')
        r = http_json('%s/translate?api-version=3.0&from=%s&to=%s&textType=html' % (base, src, tgt),
                      [{'Text': t} for t in texts], h)
        return [x['translations'][0]['text'] for x in r]


class Google(Provider):
    name = 'google'
    max_items, max_chars, max_workers = 100, 25000, 4

    def missing(self):
        return None if self._env('key_env') else 'defina a variavel de ambiente da chave (key_env)'

    def translate(self, texts, src, tgt):
        r = http_json('https://translation.googleapis.com/language/translate/v2',
                      {'q': texts, 'source': src, 'target': tgt, 'format': 'html'},
                      {'X-Goog-Api-Key': self._env('key_env')})
        return [x['translatedText'] for x in r['data']['translations']]


class Libre(Provider):
    name = 'libre'
    local = True
    max_items, max_chars, max_workers = 50, 20000, 2

    def missing(self):
        try:
            urllib.request.urlopen(self.cfg.get('url', 'http://localhost:5000') + '/languages', timeout=3).read()
            return None
        except Exception as e:
            return 'LibreTranslate indisponivel em %s (%s)' % (self.cfg.get('url', 'http://localhost:5000'), type(e).__name__)

    def translate(self, texts, src, tgt):
        p = {'q': texts, 'source': src, 'target': tgt, 'format': 'html'}
        if self._env('key_env'):
            p['api_key'] = self._env('key_env')
        r = http_json(self.cfg.get('url', 'http://localhost:5000') + '/translate', p, {})
        return r['translatedText']


class Ollama(Provider):
    """LLM local (gratis). Baseline de qualidade e fallback offline."""
    name = 'ollama'
    local = True
    html = False
    max_items, max_chars, max_workers = 1, 6000, 4
    LANG = {'en': 'American English', 'es': 'neutral Latin American Spanish'}

    def missing(self):
        try:
            urllib.request.urlopen(self.cfg.get('url', 'http://localhost:11434') + '/api/tags', timeout=3).read()
            return None
        except Exception as e:
            return 'Ollama indisponivel (%s)' % type(e).__name__

    def translate(self, texts, src, tgt):
        out = []
        for t in texts:
            toks = sorted(set(re.findall(r'XQ\d+X', t)))
            rule = ('Copy these placeholders unchanged, each exactly once: %s. ' % ', '.join(toks)) if toks else \
                'The text has no placeholders: never add any. '
            r = http_json(self.cfg.get('url', 'http://localhost:11434') + '/api/chat', {
                'model': self.cfg.get('model', 'gemma3:12b'), 'stream': False, 'options': {'temperature': 0},
                'messages': [
                    {'role': 'system', 'content': 'You translate Brazilian Portuguese study material into %s. '
                     'Keep every HTML tag exactly as is. %sDo not add, omit or explain anything. '
                     'Output only the translation.' % (self.LANG[tgt], rule)},
                    {'role': 'user', 'content': t}]}, {}, timeout=600)
            out.append(r['message']['content'].strip())
        return out


class TGemma(Ollama):
    """TranslateGemma (Google) via Ollama: prompt oficial do modelo, sem system prompt."""
    name = 'tgemma'
    NAME = {'en': ('English', 'en'), 'es': ('Spanish', 'es')}

    def translate(self, texts, src, tgt):
        L, c = self.NAME[tgt]
        out = []
        for t in texts:
            p = ('You are a professional Portuguese (pt-BR) to %s (%s) translator. Your goal is to accurately convey the meaning and '
                 'nuances of the original Portuguese text while adhering to %s grammar, vocabulary, and cultural sensitivities.\n'
                 'Produce only the %s translation, without any additional explanations or commentary. Keep every HTML tag and every '
                 'placeholder such as XQ12X exactly as is. Please translate the following Portuguese text into %s:\n\n\n%s') % (L, c, L, L, L, t)
            r = http_json(self.cfg.get('url', 'http://localhost:11434') + '/api/chat', {
                'model': self.cfg.get('model', 'translategemma:12b'), 'stream': False, 'options': {'temperature': 0},
                'messages': [{'role': 'user', 'content': p}]}, {}, timeout=600)
            out.append(r['message']['content'].strip())
        return out


class Mock(Provider):
    """Deterministico, sem rede: para testes."""
    name = 'mock'
    local = True
    max_items, max_chars, max_workers = 10, 4000, 4

    def translate(self, texts, src, tgt):
        return ['[%s] %s' % (tgt, t) for t in texts]


PROVIDERS = {c.name: c for c in (Azure, Google, Libre, Ollama, TGemma, Mock)}


def register(name, cls):
    PROVIDERS[name] = cls


def get(name, cfg=None):
    cfg = cfg or {}
    if cfg.get('plugin'):
        importlib.import_module(cfg['plugin'])
    if name not in PROVIDERS:
        raise ProviderError('provedor desconhecido: %s (disponiveis: %s)' % (name, ', '.join(PROVIDERS)))
    return PROVIDERS[name](cfg)
