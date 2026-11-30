"""Controle central de liberação de acervos (fonte > instituição > edição > aplicação > questão).
Regras em liberacao/regras.json. Tudo é BLOQUEADO por padrão; protocolo pendente NÃO é autorização.
Resolução: casam as regras cujo escopo é subconjunto dos atributos do item; a mais específica (mais chaves) vence por campo,
mas `habilitado: false` em QUALQUER nível que case é um interruptor que desabilita (sem apagar registros).
Publicável externo = habilitado + autorizacao 'autorizada' + revisao_pedagogica 'aprovada_humana' + direitos de terceiros resolvidos.
  python liberacao.py status | resolver fonte=enem edicao=2025 | desabilitar fonte=enem | habilitar ... (grava só em regras.json)"""
import json, os, sys

AQUI = os.path.dirname(os.path.abspath(__file__)); REGRAS = os.path.join(AQUI, "regras.json")
CHAVES = ("fonte", "instituicao", "edicao", "aplicacao", "questao_id")
AUT = {"autorizada", "pendente_inep", "pendente_terceiros", "restrita", "anulada", "pendente_validacao", "pendente"}
PED = {"pendente", "aprovada_ia", "aprovada_humana", "reprovada"}
DIR = {"nao_analisado", "pendente_terceiros", "liberados", "sem_terceiros", "restritos"}
PADRAO = {"habilitado": False, "autorizacao": "pendente", "revisao_pedagogica": "pendente", "direitos_terceiros": "nao_analisado"}


def carregar(p=REGRAS):
    return json.load(open(p, encoding="utf-8")) if os.path.exists(p) else {"versao": 1, "regras": []}


def resolver(item, regras=None):
    """item: dict com chaves de CHAVES. Retorna estado efetivo + `publicavel` + motivos de bloqueio."""
    regras = carregar() if regras is None else regras
    casam = [r for r in regras["regras"] if all(item.get(k) == v for k, v in r["escopo"].items())]
    casam.sort(key=lambda r: len(r["escopo"]))
    ef = dict(PADRAO); desligado = [r["escopo"] for r in casam if r.get("habilitado") is False]
    for r in casam:
        for c in ("habilitado", "autorizacao", "revisao_pedagogica", "direitos_terceiros"):
            if c in r: ef[c] = r[c]
    bloq = []
    if desligado or not ef["habilitado"]: bloq.append("desabilitado")
    if ef["autorizacao"] != "autorizada": bloq.append("autorizacao:" + ef["autorizacao"])
    if ef["revisao_pedagogica"] != "aprovada_humana": bloq.append("revisao:" + ef["revisao_pedagogica"])
    if ef["direitos_terceiros"] not in ("liberados", "sem_terceiros"): bloq.append("direitos:" + ef["direitos_terceiros"])
    ef["publicavel"] = not bloq; ef["bloqueios"] = bloq
    return ef


def validar(regras):
    for r in regras["regras"]:
        assert r["escopo"] and set(r["escopo"]) <= set(CHAVES), r
        assert r.get("autorizacao", "pendente") in AUT and r.get("revisao_pedagogica", "pendente") in PED and r.get("direitos_terceiros", "nao_analisado") in DIR, r


def _selftest():
    R = {"regras": [{"escopo": {"fonte": "enem"}, "habilitado": True, "autorizacao": "autorizada", "revisao_pedagogica": "aprovada_humana", "direitos_terceiros": "liberados"},
                    {"escopo": {"fonte": "enem", "edicao": "2020"}, "habilitado": False}]}
    validar(R)
    assert resolver({"fonte": "enem", "edicao": "2025"}, R)["publicavel"]
    assert not resolver({"fonte": "enem", "edicao": "2020"}, R)["publicavel"]  # interruptor por edição
    assert not resolver({"fonte": "openstax"}, R)["publicavel"]  # padrão bloqueado
    assert not resolver({"fonte": "enem", "edicao": "2025"}, {"regras": [{"escopo": {"fonte": "enem"}, "habilitado": True, "autorizacao": "pendente_inep"}]})["publicavel"]


def _args(a): return dict(x.split("=", 1) for x in a)


if __name__ == "__main__":
    _selftest(); cmd = sys.argv[1] if len(sys.argv) > 1 else "status"; R = carregar(); validar(R)
    if cmd == "status": print(json.dumps(R, ensure_ascii=False, indent=1))
    elif cmd == "resolver": print(json.dumps(resolver(_args(sys.argv[2:]), R), ensure_ascii=False))
    elif cmd in ("habilitar", "desabilitar"):
        esc = _args(sys.argv[2:]); r = next((x for x in R["regras"] if x["escopo"] == esc), None)
        if not r: r = {"escopo": esc}; R["regras"].append(r)
        r["habilitado"] = cmd == "habilitar"; validar(R); json.dump(R, open(REGRAS, "w", encoding="utf-8", newline="\n"), ensure_ascii=False, indent=1); print("ok", esc, r["habilitado"])
