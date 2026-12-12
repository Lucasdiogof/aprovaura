"""Testes de build_pacote.py com fixtures sinteticas (sem rede). Rodar: python -m unittest test_build_pacote -v"""
import glob, hashlib, json, os, shutil, tempfile, unittest

import build_pacote as bp

HERE = os.path.dirname(os.path.abspath(__file__))
FX = os.path.join(HERE, "fixtures")


def rodar(saida, catalogo=None, extra=()):
    return bp.main(["--catalogo", catalogo or os.path.join(FX, "catalogo.json"), "--saida", saida,
                    "--base", os.path.join(FX, "base"), "--docs", "none", "--repo", "none", *extra])


def jl(*p):
    with open(os.path.join(*p), encoding="utf-8") as f:
        return json.load(f)


def hashes(saida):
    h = {}
    for dp, _, fs in os.walk(saida):
        for fn in fs:
            if fn != "_meta.json":
                p = os.path.join(dp, fn)
                with open(p, "rb") as f:
                    h[os.path.relpath(p, saida)] = hashlib.sha256(f.read()).hexdigest()
    return h


class T(unittest.TestCase):
    def setUp(self):
        self.d = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, self.d, True)
        self.old = (bp.BATCH_MAX,)
        self.addCleanup(lambda: setattr(bp, "BATCH_MAX", self.old[0]))

    def test_contagens(self):
        inv = rodar(self.d)
        self.assertEqual(inv["catalogo"]["nos"], 8)
        # M1 (pai do deposito M1c), M1a, M1b, M2, H1, I1; H2 (0 questoes) e M1c (deposito) ficam fora
        self.assertEqual(inv["teoria"]["topicos_estudaveis"], 6)
        self.assertEqual(inv["teoria"]["topicos_sem_teoria"], 3)  # M1, M1b, I1
        self.assertEqual(inv["catalogo"]["questoes_em_topicos"] + inv["catalogo"]["questoes_fora_de_topicos"], 2 + 30 + 12 + 5 + 70 + 20 + 9)
        f = inv["fichas"]
        self.assertEqual((f["total"], f["elegiveis_para_publicacao"], f["aguardando_revisao_humana"]), (4, 2, 2))
        self.assertEqual(f["sem_referencias"], ["F3"])
        self.assertEqual(f["refs_sem_url"], ["F4"])  # F3 nao tem referencias (lista a parte)
        self.assertEqual(f["com_verificar_fonte_aberto"], ["F4"])
        self.assertEqual(f["com_texto_meta"], ["F4"])
        self.assertEqual(f["duplicadas"]["n_mesmo_no_tipo"], 1)
        self.assertEqual(inv["traducoes"]["fichas_com_en"], 0)
        self.assertEqual(inv["flashcards"]["estrutura"], "inexistente")
        tr = inv["trilhas"]
        self.assertEqual((tr["total"], tr["d3_incompletas"], tr["etapas_mixed_sem_ficha_aprovada"], tr["etapas_so_pratica"]), (1, ["trilha-teste"], 2, 1))
        self.assertEqual(tr["materias_sem_trilha"], ["ingles"])

    def test_arquivos_de_trabalho(self):
        rodar(self.d)
        w = os.path.join(self.d, "work")
        self.assertEqual({r["catalog_node_id"] for r in jl(w, "topicos_sem_teoria.json")}, {"M1", "M1b", "I1"})
        m1 = next(r for r in jl(w, "topicos_sem_teoria.json") if r["catalog_node_id"] == "M1")
        self.assertEqual(m1["questions_total"], 2 + 5)  # proprio + deposito dobrado
        self.assertEqual(m1["nos_complementares"], ["M1c"])
        b = next(r for r in jl(w, "topicos_sem_teoria.json") if r["catalog_node_id"] == "M1b")
        self.assertEqual((b["parent_title"], b["curricular_path"], b["related_sheet_ids"]), ("Álgebra", "Álgebra > Inequações", []))
        self.assertEqual(len(jl(w, "flashcards_pendentes.json")), 6)
        self.assertEqual([x["id"] for x in jl(w, "traducoes_pendentes.json")], ["F1", "F2"])
        self.assertEqual(len(jl(w, "trilhas_incompletas.json")), 1)

    def test_lotes_sem_sobreposicao(self):
        bp.BATCH_MAX = 2
        rodar(self.d)
        idx = jl(self.d, "work", "lotes", "INDICE_LOTES.json")
        for frente, esperado in (("teoria", {"M1", "M1b", "I1"}), ("flashcards", {"M1", "M1a", "M1b", "M2", "H1", "I1"})):
            nos = [n for e in idx if e["frente"] == frente for n in e["no_ids"]]
            self.assertEqual(len(nos), len(set(nos)))
            self.assertEqual(set(nos), esperado)
            for e in idx:
                if e["frente"] == frente:
                    self.assertLessEqual(e["n_topicos"], 2)
                    self.assertTrue(os.path.exists(os.path.join(self.d, "work", e["arquivo"])))

    def test_deterministico_e_ids_estaveis(self):
        bp.BATCH_MAX = 2
        a, b = os.path.join(self.d, "a"), os.path.join(self.d, "b")
        rodar(a); rodar(b)
        self.assertEqual(hashes(a), hashes(b))

    def test_congelar_preserva_lotes(self):
        bp.BATCH_MAX = 2
        rodar(self.d, extra=("--congelar-lotes",))
        antes = {e["batch_id"]: e["no_ids"] for e in jl(self.d, "work", "lotes", "INDICE_LOTES.json")}
        cat = jl(FX, "catalogo.json")
        cat["nodes"].insert(0, {"id": "M0", "subject": "matematica", "title": "Aritmetica", "parent_id": None, "order_index": -1, "categories": [],
                                "i18n": {}, "questions_total": 15, "questions_by_difficulty": {"facil": 15}})
        novo = os.path.join(self.d, "catalogo2.json")
        with open(novo, "w", encoding="utf-8") as f:
            json.dump(cat, f)
        rodar(self.d, catalogo=novo)
        depois = {e["batch_id"]: e for e in jl(self.d, "work", "lotes", "INDICE_LOTES.json")}
        for bid, nos in antes.items():
            self.assertEqual(depois[bid]["no_ids"], nos, bid)  # lote ja distribuido nao muda de id nem de conteudo
            self.assertTrue(depois[bid]["congelado"])
        novos = [e for e in depois.values() if "M0" in e["no_ids"]]
        self.assertEqual(len(novos), 2)  # teoria e flashcards, em lotes novos
        self.assertTrue(all(not e["congelado"] and e["batch_id"] not in antes for e in novos))
        for frente in ("teoria", "flashcards"):
            nos = [n for e in depois.values() if e["frente"] == frente for n in e["no_ids"]]
            self.assertEqual(len(nos), len(set(nos)))


if __name__ == "__main__":
    unittest.main()
