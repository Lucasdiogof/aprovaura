"""Correcoes editoriais (pt) das pendencias ChatGPT + fragmentos EN/ES correspondentes.
Cada edicao: (campo, idx_opcao|None, (pt_old,pt_new), (en_old,en_new), (es_old,es_new), justificativa).
Familias geradas por regra; casos unicos em U (chave = prefixo do id)."""
import re


def familias(Q):
    """Q: id -> {prompt,options,explanation} (pt atual). Retorna id -> [edicoes]."""
    out = {}
    for i, q in Q.items():
        e = q["explanation"]; p = q["prompt"]
        if "contou os índices a partir de 1 em vez de 0" in e:
            out[i] = [("explanation", None, ("contou os índices a partir de 1 em vez de 0", "deslocou o intervalo do laço uma posição para a frente"),
                ("counted the indices starting at 1 instead of 0", "shifted the loop range one position forward"),
                ("contó los índices a partir de 1 en lugar de 0", "desplazó el intervalo del bucle una posición hacia adelante"),
                "Distrator (soma deslocada v[a+1..b+1]) explicado como indice 1-based, o que invalidaria v[0]; descricao correta do deslocamento.")]
        elif "(estratégia gulosa)" in e:
            E = {}
            for a, b, c in re.findall(r"([A-E])–([A-E]) \((\d+)\)", p):
                E[(a, b)] = E[(b, a)] = int(c)

            def paths(u, seen):
                if u == "E":
                    yield [u]; return
                for (x, y) in E:
                    if x == u and y not in seen:
                        for r in paths(y, seen | {y}):
                            yield [u] + r
            P = {sum(E[(r[k], r[k + 1])] for k in range(len(r) - 1)): "-".join(r) for r in paths("A", {"A"})}
            n = re.search(r"(\d+) resulta de quem escolheu sempre o enlace", e).group(1)
            path = P[int(n)]
            out[i] = [("explanation", None,
                (f"{n} resulta de quem escolheu sempre o enlace de menor custo a partir do nó atual (estratégia gulosa), sem comparar o caminho completo",
                 f"{n} é o custo do caminho {path}, que é válido, mas não é o de menor custo, pois não foi comparado com os demais"),
                (f"{n} results from someone who always chose the lowest-cost link from the current node (greedy strategy), without comparing the complete path",
                 f"{n} is the cost of path {path}, which is valid but not the lowest-cost one, because it was not compared with the others"),
                (f"{n} resulta de quien eligió siempre el enlace de menor coste desde el nodo actual (estrategia voraz), sin comparar el camino completo",
                 f"{n} es el coste del camino {path}, que es válido pero no es el de menor coste, pues no se comparó con los demás"),
                "Estrategia gulosa tem empate em B (B-D = B-E) ou nao e unívoca; distrator reescrito como custo de caminho valido nao minimo.")]
        elif "somou a razão n vezes em vez de usar a soma da progressão" in e:
            out[i] = [("explanation", None, ("somou a razão n vezes em vez de usar a soma da progressão", "somou a razão ao primeiro depósito e multiplicou o resultado pelo número de meses, sem considerar que os depósitos crescem em progressão"),
                ("added the common difference n times instead of using the sum of the progression", "added the common difference to the first deposit and multiplied the result by the number of months, ignoring that the deposits grow in a progression"),
                ("sumó la diferencia común n veces en lugar de utilizar la suma de la progresión", "sumó la diferencia común al primer depósito y multiplicó el resultado por el número de meses, sin considerar que los depósitos crecen en progresión"),
                "Distrator (a1+r)*n nao era somar a razao n vezes; descricao corrigida.")]
        elif "50 fotos resulta de quem dividiu gigabytes por megabytes sem converter as unidades" in e:
            out[i] = [("explanation", None, ("50 fotos resulta de quem dividiu gigabytes por megabytes sem converter as unidades", "50 fotos resulta de um erro de conversão de unidades por um fator de 10 (tratando 1 GB como 100 MB)"),
                ("50 photos results from someone who divided gigabytes by megabytes without converting units", "50 photos results from a unit-conversion error by a factor of 10 (treating 1 GB as 100 MB)"),
                ("50 fotos resulta de quien dividió gigabytes por megabytes sin convertir las unidades", "50 fotos resulta de un error de conversión de unidades por un factor de 10 (tratando 1 GB como 100 MB)"),
                "Dividir GB por MB sem converter daria 0,5, nao 50; 50 = erro de fator 10.")]
        elif re.match(r"Uma escola tem \d+ alunos no Ensino Fundamental", p):
            out[i] = [("prompt", None, ("Uma escola tem", "Uma instituição de ensino tem"), ("A school has", "An educational institution has"), ("Una escuela tiene", "Una institución educativa tiene"),
                "Escola com Ensino Superior e incoerente; 'instituicao de ensino' e precisa.")]
    return out


U = {}


def u(p, *edits):
    U[p] = list(edits)


u("0c36df37", ("explanation", None, ("O ovo com casca calcária é característico de répteis e aves.", "O ovo com casca calcária é característico de aves e de muitos répteis."),
    ("Eggs with calcareous shells are characteristic of reptiles and birds.", "Eggs with calcareous shells are characteristic of birds and many reptiles."),
    ("El huevo con cáscara calcárea es característico de reptiles y aves.", "El huevo con cáscara calcárea es característico de las aves y de muchos reptiles."), "Generalizacao: nem todo reptil tem ovo calcario."))
u("a5edce91", ("explanation", None, ("ocorre em répteis, pelo coração de três câmaras,", "ocorre em répteis não crocodilianos, de coração com três câmaras,"),
    ("occurs in reptiles because of their three-chambered heart", "occurs in non-crocodilian reptiles, which have a three-chambered heart,"),
    ("ocurre en los reptiles debido al corazón de tres cámaras", "ocurre en los reptiles no cocodrilianos, que tienen corazón de tres cámaras,"), "Crocodilianos tem coracao de quatro camaras."))
u("37eeafcb", ("explanation", None, ("que depositam ovos em água limpa e parada; sem criadouros,", "que depositam os ovos nas paredes de recipientes com água parada, onde as larvas se desenvolvem; sem criadouros,"),
    ("which lay eggs in clean, standing water. Without breeding sites,", "which lay eggs on the walls of containers holding standing water, where the larvae develop. Without breeding sites,"),
    ("que depositan huevos en agua limpia y estancada. Sin criaderos,", "que depositan los huevos en las paredes de recipientes con agua estancada, donde se desarrollan las larvas. Sin criaderos,"), "Postura nas paredes do recipiente, nao na agua."),
    ("explanation", None, ("e o Aedes se desenvolve em água limpa, e não em água poluída.", "e o Aedes prefere água parada relativamente limpa, embora possa usar água com alguma matéria orgânica."),
    ("and Aedes develops in clean rather than polluted water.", "and Aedes prefers relatively clean standing water, although it can use water with some organic matter."),
    ("y Aedes se desarrolla en agua limpia, no contaminada.", "y Aedes prefiere agua estancada relativamente limpia, aunque puede usar agua con algo de materia orgánica."), "Aedes tambem usa agua com materia organica."))
u("300592f9", ("explanation", None, ("A fermentação láctica, além de não ser a do fermento, não libera gás.", "A fermentação láctica, além de não ser a do fermento biológico, é feita por bactérias e não libera O₂."),
    ("Lactic acid fermentation, besides not being the process performed by baker's yeast, does not release gas.", "Lactic acid fermentation, besides not being the process performed by baker's yeast, is carried out by bacteria and does not release O₂."),
    ("La fermentación láctica, además de no ser la que realiza la levadura de panadería, no libera gas.", "La fermentación láctica, además de no ser la que realiza la levadura de panadería, la hacen bacterias y no libera O₂."), "Fermentacao heterolactica libera gas; afirmacao absoluta removida."))
u("cac3039e", ("explanation", None, ("Não existe vacina disponível contra a doença.", "Ainda não há vacina licenciada para uso rotineiro contra a doença."),
    ("No vaccine against the disease is available.", "There is still no licensed vaccine for routine use against the disease."),
    ("No existe una vacuna disponible contra la enfermedad.", "Todavía no hay una vacuna autorizada para uso rutinario contra la enfermedad."), "Afirmacao dependente de vigencia; precisada."))
u("f1c40728", ("explanation", None, ("abstenção cabe quando não se obtém evidência suficiente.", "abstenção cabe quando o auditor não consegue obter evidência suficiente e os possíveis efeitos são relevantes e generalizados."),
    ("a disclaimer of opinion applies when sufficient evidence cannot be obtained.", "a disclaimer of opinion applies when the auditor cannot obtain sufficient evidence and the possible effects are material and pervasive."),
    ("la denegación de opinión procede cuando no se obtiene evidencia suficiente.", "la denegación de opinión procede cuando el auditor no puede obtener evidencia suficiente y los posibles efectos son materiales y generalizados."), "Precisao tecnica (NBC TA 705)."))
u("59ad1d03", ("explanation", None, ("2 resulta de usar potências com os expoentes trocados.", "2 não decorre de um cálculo correto; trocar os expoentes levaria a 1/4, e não a 2."),
    ("2 results from using powers with swapped exponents.", "2 does not come from a correct calculation; swapping the exponents would give 1/4, not 2."),
    ("2 resulta de usar potencias con los exponentes intercambiados.", "2 no procede de un cálculo correcto; intercambiar los exponentes daría 1/4, no 2."), "Troca dos expoentes da 1/4, nao 2."))
u("23d86b1d", ("explanation", None, ("256 multiplica as bases 2 · 2 = 4 e mantém os expoentes (4⁴)", "256 multiplica as bases (2 · 2 = 4) e combina os expoentes corretamente (5 + 3 − 4 = 4), chegando a 4⁴"),
    ("256 multiplies bases 2 · 2 = 4 and retains the exponents (4⁴)", "256 multiplies the bases (2 · 2 = 4) and combines the exponents correctly (5 + 3 − 4 = 4), reaching 4⁴"),
    ("256 multiplica las bases 2 · 2 = 4 y mantiene los exponentes (4⁴)", "256 multiplica las bases (2 · 2 = 4) y combina correctamente los exponentes (5 + 3 − 4 = 4), llegando a 4⁴"), "'mantem os expoentes' ambiguo."))
u("8b87920f", ("explanation", None, ("√82 soma e subtrai os radicandos, o que só vale em produtos;", "√82 soma e subtrai os radicandos (72 + 18 − 8), o que não é permitido: radicais semelhantes se combinam somando os coeficientes;"),
    ("√82 adds and subtracts the radicands, which only works for products;", "√82 adds and subtracts the radicands (72 + 18 − 8), which is not allowed: like radicals are combined by adding their coefficients;"),
    ("√82 suma y resta los radicandos, lo que solo vale en productos;", "√82 suma y resta los radicandos (72 + 18 − 8), lo que no está permitido: los radicales semejantes se combinan sumando sus coeficientes;"), "Erro matematico: somar radicandos nao vale nem em produtos (produto multiplica radicandos)."))
u("86304ca7", ("explanation", None, ("λ = 2L/n = 0,533 m; f = v/λ = 400/0,533 = 750,00 Hz.", "λ = 2L/n = 1,6/3 ≈ 0,533 m; f = v/λ = 400/(1,6/3) = 750 Hz (valor exato; 0,533 m é aproximado)."),
    ("λ = 2L/n = 0.533 m; f = v/λ = 400/0.533 = 750.00 Hz.", "λ = 2L/n = 1.6/3 ≈ 0.533 m; f = v/λ = 400/(1.6/3) = 750 Hz (exact value; 0.533 m is approximate)."),
    ("λ = 2L/n = 0,533 m; f = v/λ = 400/0,533 = 750,00 Hz.", "λ = 2L/n = 1,6/3 ≈ 0,533 m; f = v/λ = 400/(1,6/3) = 750 Hz (valor exacto; 0,533 m es aproximado)."), "Arredondamento intermediario nao sinalizado."))
u("4c0307dd", ("explanation", None, ("1/2 usa 90 no denominador (um zero para cada algarismo do período em vez de noves)", "1/2 vem de usar 90 no denominador (um nove e um zero, como em dízimas com parte não periódica) em vez de 99: 45/90 = 1/2"),
    ("1/2 uses 90 in the denominator (a zero for each digit of the repeating block instead of nines)", "1/2 comes from using 90 in the denominator (a nine and a zero, as in decimals with a non-repeating part) instead of 99: 45/90 = 1/2"),
    ("1/2 utiliza 90 en el denominador (un cero por cada cifra del período en lugar de nueves)", "1/2 procede de usar 90 en el denominador (un nueve y un cero, como en los decimales con parte no periódica) en vez de 99: 45/90 = 1/2"), "Explicacao do 90 contradizia 'um zero por algarismo'."))
u("7d98fbe9", ("explanation", None, ("13,3% vem da razão 372/28, que não mede acuracidade.", "13,3% vem da razão 372/28 ≈ 13,3 (um número, não um percentual), que não mede acuracidade."),
    ("13.3% comes from the ratio 372/28, which does not measure accuracy.", "13.3% comes from the ratio 372/28 ≈ 13.3 (a number, not a percentage), which does not measure accuracy."),
    ("el 13,3% procede de la razón 372/28, que no mide exactitud.", "el 13,3% procede de la razón 372/28 ≈ 13,3 (un número, no un porcentaje), que no mide exactitud."), "Razao 372/28 nao e percentual."))
u("6fb829ce", ("explanation", None, ("14,3% resulta de inverter a divisão (50 / 3,50).", "14,3% resulta de inverter a divisão (50 / 3,50 ≈ 14,29), operação sem sentido para o yield."),
    ("14.3% results from reversing the division (50 / 3.50).", "14.3% results from reversing the division (50 / 3.50 ≈ 14.29), a meaningless operation for the yield."),
    ("El 14,3% resulta de invertir la división (50 / 3,50).", "El 14,3% resulta de invertir la división (50 / 3,50 ≈ 14,29), operación sin sentido para la rentabilidad por dividendo."), "Inversao da 14,29, nao percentual."))
u("270071de", ("options", 3, ("os danos materiais sofrem decadência e podem", "os danos materiais não prescrevem e podem"),
    ("material damage is subject to forfeiture of rights and can be claimed", "material damage is not subject to limitation and can be claimed"),
    ("los daños materiales están sujetos a caducidad y pueden reclamarse", "los daños materiales no prescriben y pueden reclamarse"), "Alternativa contraditoria (decadencia + a qualquer tempo)."),
    ("explanation", None, ("separar danos morais e materiais entre prescrição e decadência não tem respaldo legal", "tratar os danos materiais como imprescritíveis, separando-os dos morais, não tem respaldo legal"),
    ("dividing nonpecuniary and material damage between limitation and forfeiture of rights has no legal basis", "treating material damage as not subject to limitation, separating it from nonpecuniary damage, has no legal basis"),
    ("separar los daños morales y materiales entre prescripción y caducidad carece de respaldo legal", "tratar los daños materiales como imprescriptibles, separándolos de los morales, carece de respaldo legal"), "Ajuste da explicacao ao distrator corrigido."))
u("e6da94eb", ("prompt", None, ("por instrumento público, sem qualquer", "por instrumento público devidamente registrado no registro civil, sem qualquer"),
    ("through a public instrument without", "through a public instrument duly registered with the civil registry, without"),
    ("mediante instrumento público, sin", "mediante instrumento público debidamente inscrito en el Registro Civil, sin"), "Emancipacao so produz efeitos com registro (CC art. 9, II)."),
    ("explanation", None, ("Pedro preenche os requisitos", "A emancipação deve ser registrada (art. 9º, II, do CC), o que o enunciado já pressupõe. Pedro preenche os requisitos"),
    ("Pedro meets these requirements", "Emancipation must be registered (Civil Code, Article 9, II), which the question already assumes. Pedro meets these requirements"),
    ("Pedro reúne los requisitos", "La emancipación debe inscribirse en el Registro Civil (art. 9, II, del Código Civil), lo que el enunciado ya presupone. Pedro reúne los requisitos"), "Idem."))
u("8128aac0", ("explanation", None, ("deixa o sentido ambíguo ou conduz a resultado manifestamente absurdo;", "deixa o sentido ambíguo ou obscuro ou conduz a resultado manifestamente absurdo ou desarrazoado;"),
    ("leaves the meaning ambiguous or leads to a manifestly absurd result;", "leaves the meaning ambiguous or obscure or leads to a manifestly absurd or unreasonable result;"),
    ("deja el sentido ambiguo o conduce a un resultado manifiestamente absurdo;", "deja el sentido ambiguo u oscuro o conduce a un resultado manifiestamente absurdo o irrazonable;"), "Art. 32 CVDT completo."))
u("452e9cf3", ("explanation", None, ("impõe às partes eliminar as consequências", "impõe às partes eliminar, na medida do possível, as consequências"),
    ("requires the parties to eliminate the consequences", "requires the parties to eliminate, as far as possible, the consequences"),
    ("impone a las partes eliminar las consecuencias", "impone a las partes eliminar, en la medida de lo posible, las consecuencias"), "Art. 71.1 CVDT."))
u("59d592d5", ("explanation", None, ("possível se o edital expressamente a previr (art. 17, §1º)", "possível mediante ato motivado, com explicitação dos benefícios, e desde que expressamente prevista no edital (art. 17, §1º)"),
    ("possible if expressly provided for in the tender notice (Article 17, paragraph 1)", "possible by reasoned act stating the resulting benefits, and only if expressly provided for in the tender notice (Article 17, paragraph 1)"),
    ("posible si el pliego la prevé expresamente (art. 17, § 1)", "posible mediante acto motivado que explicite los beneficios, y solo si el pliego la prevé expresamente (art. 17, § 1)"), "Art. 17 §1 Lei 14.133 exige ato motivado (confirmado no Planalto)."))
u("79d35b93", ("prompt", None, ("Um agente diplomático acreditado no Estado receptor é acusado", "Um agente diplomático estrangeiro, acreditado no Estado receptor e que não é nacional nem residente permanente dele, é acusado"),
    ("A diplomatic agent accredited to the receiving State is accused", "A foreign diplomatic agent accredited to the receiving State, who is neither a national nor a permanent resident of it, is accused"),
    ("Un agente diplomático acreditado en el Estado receptor es acusado", "Un agente diplomático extranjero acreditado en el Estado receptor, que no es nacional ni residente permanente de este, es acusado"), "Enunciado nao excluia art. 38 CVRD."))
u("bda19eed", ("explanation", None, ("Por isso a penhora do credor de Marta é possível.", "Por isso, quanto à propriedade, Marta continua a ser havida como dona, e a penhora de seu credor não é nula por esse motivo (a posse de Rui pode ser defendida por embargos de terceiro, Súmula 84 do STJ, o que é questão distinta)."),
    ("Therefore attachment by Marta's creditor is possible.", "Therefore, as to ownership, Marta continues to be regarded as the owner, and attachment by her creditor is not void for that reason (Rui's possession may be defended by third-party motions, STJ Precedent 84, which is a separate issue)."),
    ("Por ello es posible el embargo por el acreedor de Marta.", "Por ello, en cuanto a la propiedad, Marta sigue siendo considerada propietaria, y el embargo por su acreedor no es nulo por ese motivo (la posesión de Rui puede defenderse mediante tercería, Súmula 84 del STJ, lo que es una cuestión distinta)."), "Separar dominio registral de protecao da posse (Sumula 84 STJ)."))
u("b7344167", ("explanation", None, ("com demonstração de vantagem econômica.", "desde que haja previsão em edital e a autoridade ateste que as condições e os preços permanecem vantajosos (arts. 106 e 107)."),
    ("with economic advantage demonstrated.", "provided the tender notice allows it and the authority certifies that conditions and prices remain advantageous (Articles 106 and 107)."),
    ("con demostración de ventaja económica.", "siempre que lo prevea el pliego y la autoridad certifique que las condiciones y los precios siguen siendo ventajosos (arts. 106 y 107)."), "Condicoes dos arts. 106/107."))
u("0ec9ab85", ("prompt", None, ("A fotografa casamentos", "Uma empregada fotografa casamentos"),
    ("One photographs weddings", "One of them photographs weddings"),
    ("Una fotografía bodas", "Una de ellas fotografía bodas"), "Erro de digitacao tornava o sujeito ambiguo."))
u("4ca3d503", ("explanation", None, ("ignoram esses critérios.", "ignoram esses critérios (a dispensa do canal interno só se justificaria diante de risco concreto de retaliação ou de destruição de provas, que o enunciado não descreve)."),
    ("ignore these criteria.", "ignore these criteria (bypassing internal channels would be justified only by a concrete risk of retaliation or destruction of evidence, which the question does not describe)."),
    ("ignoran estos criterios.", "ignoran estos criterios (prescindir del canal interno solo se justificaría ante un riesgo concreto de represalias o de destrucción de pruebas, que el enunciado no describe)."), "Generalizacao sobre canal interno."))
u("c8a613c2", ("explanation", None, ("O bem público é outra falha de mercado (não rival e não excludente),", "O bem público é outro conceito (não rival e não excludente), associado a problemas de provisão,"),
    ("A public good is another market failure (non-rival and non-excludable),", "A public good is a different concept (non-rival and non-excludable), associated with provision problems,"),
    ("El bien público es otro fallo de mercado (no rival y no excluible),", "El bien público es otro concepto (no rival y no excluible), asociado a problemas de provisión,"), "Bem publico nao e falha de mercado em si."))
u("f8e86371", ("explanation", None, ("A concepção não confere personalidade plena, apenas protege os direitos do nascituro, que dependem do nascimento com vida.", "A concepção não confere personalidade plena: a lei apenas põe a salvo os direitos do nascituro, e há debate doutrinário sobre sua extensão (direitos patrimoniais, como herança e doação, dependem do nascimento com vida)."),
    ("Conception does not confer full legal personality; it only protects the rights of the unborn child, which depend on live birth.", "Conception does not confer full legal personality: the law only safeguards the rights of the unborn child, and there is scholarly debate about their extent (property rights, such as inheritance and gifts, depend on live birth)."),
    ("La concepción no confiere personalidad plena, sino que únicamente protege los derechos del nasciturus, que dependen del nacimiento con vida.", "La concepción no confiere personalidad plena: la ley solo pone a salvo los derechos del nasciturus, y existe debate doctrinal sobre su alcance (los derechos patrimoniales, como la herencia y la donación, dependen del nacimiento con vida)."), "Nem todos os direitos do nascituro dependem do nascimento."))
u("a62b0fd9", ("explanation", None, ("aplicada em infrações leves, e não tem prazo", "aplicável à infração de dar causa à inexecução parcial do contrato quando não se justificar sanção mais grave (art. 156, §2º), e não tem prazo"),
    ("applied to minor offenses, and has no term", "applicable to the offense of causing partial nonperformance of the contract when a more serious sanction is not warranted (Article 156, paragraph 2), and has no term"),
    ("aplicada en infracciones leves, y no tiene plazo", "aplicable a la infracción de causar la inejecución parcial del contrato cuando no se justifique una sanción más grave (art. 156, § 2), y no tiene plazo"), "Art. 156 §2 Lei 14.133."))
u("7b2a315d", ("options", 0, ("pois a população cresce de forma linear, com 5 bactérias a mais a cada divisão.", "pois a população cresce de forma linear, e não por duplicação a cada geração."),
    ("because the population grows linearly, with 5 more bacteria at each division.", "because the population grows linearly, rather than doubling each generation."),
    ("pues la población crece de forma lineal, con 5 bacterias más en cada división.", "pues la población crece de forma lineal, y no por duplicación en cada generación."), "300 nao decorre de +5 por divisao."),
    ("explanation", None, ("que somam um número fixo de indivíduos por intervalo.", "que tratam o crescimento como linear, e não como duplicação."),
    ("which add a fixed number of individuals per interval.", "which treat growth as linear rather than as doubling."),
    ("que suman un número fijo de individuos por intervalo.", "que tratan el crecimiento como lineal y no como duplicación."), "Idem."))
u("5e815710", ("explanation", None, ("Dependência é um uso temporário;", "Dependência é uma relação de uso, em que uma classe depende de outra sem formar com ela um todo e suas partes;"),
    ("Dependency is temporary use;", "Dependency is a usage relationship, in which one class depends on another without forming a whole and its parts;"),
    ("La dependencia es un uso temporal;", "La dependencia es una relación de uso, en la que una clase depende de otra sin formar con ella un todo y sus partes;"), "Dependencia nao e necessariamente uso temporario."))
u("a8309fde", ("explanation", None, ("funções, como medicina e policiamento, que não se adaptam", "funções, como as que exigem presença física no atendimento direto a pacientes ou no policiamento ostensivo, que não se adaptam"),
    ("some functions, such as medicine and policing, are inherently", "some functions, such as those requiring physical presence in direct patient care or visible policing, are inherently"),
    ("funciones, como la medicina y la actividad policial, que por su naturaleza no se adaptan", "funciones, como las que exigen presencia física en la atención directa a pacientes o en el patrullaje, que por su naturaleza no se adaptan"), "Medicina/policiamento admitem teletrabalho em parte."))
u("032b53d0", ("options", 1, ("2,83 anos²,", "2,83 anos,"), ("2.83 years²,", "2.83 years,"), ("2,83 años²,", "2,83 años,"), "Desvio padrao tem unidade de anos, nao anos²."))
u("7f7b3831", ("prompt", None, ("Qual comando encerra", "Em um sistema Linux usual, qual comando encerra"),
    ("Which command forcibly", "On a typical Linux system, which command forcibly"), ("¿Qué comando termina", "En un sistema Linux habitual, ¿qué comando termina"), "Numeros de sinais dependem da arquitetura."))
