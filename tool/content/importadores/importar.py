#!/usr/bin/env python3
"""Importador de fontes externas de questões com PORTÃO DE LICENÇA (zero tokens, zero API).
  python importar.py status                       lista fontes e o que é permitido
  python importar.py baixar <fonte-id> <url> <arquivo>   baixa para staging_referencia/ (cache por ETag/sha256; NUNCA entra no catálogo)
  python importar.py importar <fonte-id> <arquivo.json>  recusa sem uso_comercial_autorizado=true + autorizacao_ref; senão converte para o formato de staging
Hoje NENHUMA fonte está autorizada para uso comercial: `importar` recusa todas. Download só para referência/estudo (estatística de tópicos, estilo).
Formato de staging (futuro): preserva enunciado, alternativas (4 ou 5), gabarito oficial, ano, banca, prova, número, matéria, tópico, categoria, imagens, proveniência, licença, anulação e versões."""
import hashlib, json, os, sys, time, urllib.request

AQUI = os.path.dirname(os.path.abspath(__file__)); REG = os.path.join(AQUI, "fontes_questoes.json"); REF = os.path.join(AQUI, "staging_referencia")
CAMPOS_STAGING = ("fonte", "ano", "banca", "prova", "numero", "materia", "topico", "categoria", "enunciado", "alternativas", "n_alternativas", "gabarito_oficial", "anulada", "imagens", "proveniencia", "licenca", "versao", "baixado_em", "sha256")


def registro(): return json.load(open(REG, encoding="utf-8"))["fontes"]


def pode_importar(fid):
    f = registro().get(fid)
    if not f: raise SystemExit(f"fonte desconhecida: {fid}")
    if not f.get("uso_comercial_autorizado") or not f.get("autorizacao_ref"):
        raise SystemExit(f"RECUSADO: {fid} sem uso_comercial_autorizado=true e autorizacao_ref (uso={f['uso']}). Só referência/estudo, fora do catálogo comercial.")
    return f


def baixar(fid, url, arq):
    if fid not in registro(): raise SystemExit(f"fonte desconhecida: {fid}")
    os.makedirs(REF, exist_ok=True); dest = os.path.join(REF, arq); meta = dest + ".meta.json"; hdr = {"User-Agent": "aprovaaura-pesquisa"}
    if os.path.exists(meta): hdr["If-None-Match"] = json.load(open(meta)).get("etag", "")
    try: r = urllib.request.urlopen(urllib.request.Request(url, headers=hdr), timeout=60); dados = r.read(); etag = r.headers.get("ETag", "")
    except urllib.error.HTTPError as e:
        if e.code == 304: return "cache_valido"
        raise
    open(dest, "wb").write(dados); json.dump({"fonte": fid, "url": url, "etag": etag, "sha256": hashlib.sha256(dados).hexdigest(), "baixado_em": time.strftime("%Y-%m-%d"), "uso": "referencia_estudo"}, open(meta, "w"))
    return f"baixado {len(dados)} bytes"


def para_staging(fid, item, lic):  # mapeamento mínimo; cada fonte autorizada ganha seu conversor
    alt = item.get("alternativas") or []
    return {**{k: item.get(k) for k in CAMPOS_STAGING}, "fonte": fid, "n_alternativas": len(alt), "licenca": lic, "versao": 1}


if __name__ == "__main__":
    a = sys.argv[1:]
    if a[:1] == ["status"]:
        for k, f in registro().items(): print(f"{k:18} uso={f['uso']:26} comercial_autorizado={f['uso_comercial_autorizado']}  dados: {f['dados'][:60]}")
    elif a[:1] == ["baixar"] and len(a) == 4: print(baixar(a[1], a[2], a[3]))
    elif a[:1] == ["importar"] and len(a) == 3: f = pode_importar(a[1]); print("autorizada:", f)
    else: print(__doc__)
