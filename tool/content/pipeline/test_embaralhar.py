"""python -m unittest discover -s tool/content/pipeline -p "test_embaralhar.py"  (parte permanente do pipeline de expansão)
Garante: nenhuma alternativa perdida/duplicada, gabarito e explicação preservados, consistência PT/EN/ES, distribuição A–D sem padrão,
reprodutibilidade, compatibilidade com TODAS as famílias geradoras, tratamento de 3/5 alternativas e de questões dependentes de posição."""
import collections, os, random, sys, unittest
D = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, D); sys.path.insert(0, os.path.join(D, "..", "geradores"))
import embaralhar as E


def q(i, n=4, c=0, expl="A alternativa A está certa; as letras B e C não."):
    return {"id": i, "alternativas": [f"opção {i} {k}" for k in range(n)], "gabarito": c, "explicacao": expl}


def correta(x):
    return x["alternativas"][x["gabarito"]]


class Embaralhar(unittest.TestCase):
    def test_preserva_alternativas_e_gabarito(self):
        for n in (3, 4, 5):
            for k in range(300):
                o = q(f"t-{n}-{k}", n, k % n); e = E.aplicar(o)
                self.assertEqual(sorted(e["alternativas"]), sorted(o["alternativas"]))  # nada perdido nem duplicado
                self.assertEqual(correta(e), correta(o))  # o gabarito acompanha o texto
                self.assertEqual([o["alternativas"][i] for i in e["ordem_original"]], e["alternativas"])  # id estável
                self.assertEqual(sorted(e["ordem_original"]), list(range(n)))

    def test_explicacao_acompanha(self):
        o = q("x-1", 4, 2, "A alternativa C é a correta; as letras A e D erram. Veja (B).")
        e = E.aplicar(o); novo = "ABCD"[e["gabarito"]]
        self.assertIn(f"A alternativa {novo} é a correta", e["explicacao"])
        inv = {old: new for new, old in enumerate(e["ordem_original"])}
        self.assertIn(f"(" + "ABCD"[inv[1]] + ")", e["explicacao"])

    def test_explicacao_sem_letras_nao_muda(self):
        o = q("x-2", 4, 1, "O valor correto é 4,53 km; os demais vêm de erros comuns."); self.assertEqual(E.aplicar(o)["explicacao"], o["explicacao"])

    def test_reprodutivel_e_idempotente(self):
        o = q("r-1"); a, b = E.aplicar(o), E.aplicar(dict(o)); self.assertEqual(a, b)
        self.assertEqual(E.aplicar(a), a)  # reaplicar não reembaralha

    def test_idiomas_mesma_ordem(self):
        for k in range(200):
            pt, en, es = q(f"m-{k}", 4, k % 4), q(f"m-{k}-en", 4, k % 4), q(f"m-{k}-es", 4, k % 4)
            self.assertEqual(E.permutacao(pt), E.permutacao(en)); self.assertEqual(E.permutacao(pt), E.permutacao(es))
            self.assertEqual(E.aplicar(pt)["gabarito"], E.aplicar(en)["gabarito"])

    def test_distribuicao_sem_padrao(self):
        for gab in (lambda k: 0, lambda k: k % 4):  # pior caso: tudo A; ou gabarito cíclico
            seq = [E.aplicar(q(f"d-{k:05d}", 4, gab(k)))["gabarito"] for k in range(4000)]
            c = collections.Counter(seq); esp = len(seq) / 4
            self.assertLess(sum((c[i] - esp) ** 2 / esp for i in range(4)), 16.27)  # χ² gl=3, p<0,001
            ciclo = sum(1 for a, b in zip(seq, seq[1:]) if b == (a + 1) % 4) / (len(seq) - 1)
            rep = sum(1 for a, b in zip(seq, seq[1:]) if a == b) / (len(seq) - 1)
            self.assertAlmostEqual(ciclo, .25, delta=.04); self.assertAlmostEqual(rep, .25, delta=.04)
            run = best = 1
            for a, b in zip(seq, seq[1:]): run = run + 1 if a == b else 1; best = max(best, run)
            self.assertLess(best, 12)

    def test_posicional_nao_embaralha(self):
        for txt in ("Todas as anteriores", "Nenhuma das anteriores", "As alternativas A e B", "Apenas A e C", "Ambas as anteriores"):
            o = q("p-1"); o["alternativas"][3] = txt
            e = E.aplicar(o); self.assertEqual(e["alternativas"], o["alternativas"]); self.assertEqual(e["embaralhada"], False)
        o = q("p-2"); o["alternativas"][1] = "Fica abaixo do nível do mar e acima do anterior"; self.assertTrue(E.aplicar(o)["embaralhada"])

    def test_formato_legado_options(self):
        o = {"id": "uuid-1", "options": ["a", "b", "c", "d"], "correct_index": 1, "explanation": "A alternativa B."}
        e = E.aplicar(o); self.assertEqual(e["options"][e["correct_index"]], "b"); self.assertIn("alternativa " + "ABCD"[e["correct_index"]], e["explanation"])

    def test_todas_as_familias_geradoras(self):
        import gerador as G
        for nome in G.FAMILIAS:
            for sem in range(3):
                x = G.montar(nome, random.Random(sem), sem % 4)
                x = dict(x, id=f"g-{nome}-{sem}"); e = E.aplicar(x)
                self.assertEqual(sorted(e["alternativas"]), sorted(x["alternativas"]), nome)
                self.assertEqual(correta(e), correta(x), nome)
                self.assertEqual(len(set(e["alternativas"])), len(e["alternativas"]), nome)

    def test_gerador_nao_usa_posicao_fixa(self):
        import gerador as G
        pos = collections.Counter(G.montar("juros_compostos", random.Random(s), None)["gabarito"] for s in range(400))
        self.assertTrue(all(pos[i] > 60 for i in range(4)), pos)


if __name__ == "__main__":
    unittest.main()
