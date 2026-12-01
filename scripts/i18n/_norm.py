"""Normalizacao numerica p/ comparar pt x en/es: milhar equivalente, romano de seculo/ordinais (XI = 11th = 11o)."""
import re
_R = {"I":1,"V":5,"X":10,"L":50,"C":100,"M":1000}
def _rom(s):
    t=0
    for i,c in enumerate(s):
        v=_R[c]; t+= -v if i+1<len(s) and _R[s[i+1]]>v else v
    return t
_ROMAN_CTX = re.compile(r"\b(s[ée]culos?|s[ée]c\.|siglos?|centur(?:y|ies)|[Cc]apítulo|[Cc]hapter|[Cc]ap[íi]tulo|[Rr]eino)\s+([IVXLCM]{1,7})\b")
def norm(s):
    s = _ROMAN_CTX.sub(lambda m: f"{m.group(1)} {_rom(m.group(2))}", s)
    s = re.sub(r"\b([IVXLCM]{1,7})\s+(century|siglo|s[ée]culo)\b", lambda m: f"{_rom(m.group(1))} {m.group(2)}", s)
    s = re.sub(r"\b(\d+)(?:st|nd|rd|th|º|°|\.º|o|ª)\b", r"\1", s)
    s = re.sub(r"\b([1-9]\d{0,2})[.,\s ](\d{3})\b", r"\1\2", s)
    return sorted(x.replace(",",".") for x in re.findall(r"\d+(?:[.,]\d+)?", s))
