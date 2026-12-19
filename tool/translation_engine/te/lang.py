"""Deteccao barata de idioma por segmento: texto que ja esta em ES/EN (disciplinas de idiomas) nao deve ser traduzido."""
import re

_PT = set('não uma você são está também então pelo pela dos das nos nas ao aos mais seu sua ser entre sobre quando porque qual quais '
          'foram sendo isso esse essa isto não-se podem deve devem apenas ainda após até cada onde'.split())
_ES = set('el los las una del muy más pero sin cuando donde qué cómo está son hay su sus también porque aunque según sobre '
          'ser fue entre ese esa esto todos todas es la y en un lo con al por qué'.split())
_EN = set('the of and is are to in that it for with as on was by this be or an at from not have has but which they their '
          'been were what when where how'.split())
_W = re.compile(r"[^\W\d_]+", re.U)


def lang_scores(text):
    ws = [w.lower() for w in _W.findall(text)]
    pt = sum(w in _PT for w in ws) + sum(c in 'ãõç' for c in text.lower())
    es = sum(w in _ES for w in ws) + sum(c in 'ñ¿¡' for c in text.lower())
    en = sum(w in _EN for w in ws)
    return pt, es, en, len(ws)


def is_foreign(text):
    """True se o texto parece ES/EN (e nao PT). Textos curtos (<5 palavras) nunca sao 'estrangeiros'."""
    pt, es, en, n = lang_scores(text)
    return n >= 5 and max(es, en) >= 3 and max(es, en) > pt * 1.5


_PT_WEAK = set('de que para com os as do da em um é se por ao na no são não uma mais seu sua foi pelo pela'.split())


def pt_words(text):
    return sum(w.lower() in _PT_WEAK or w.lower() in _PT for w in _W.findall(text))
