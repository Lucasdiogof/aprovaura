# Lote T-fisica-02 — produção de teoria (Física)

Lote de produção do pacote `pacote/out/work/lotes/teoria_T-fisica-02.json` (18 nós, alvo de 27 textos teóricos), devolvido no envelope do contrato 1.1.0.

- Lote: `lotes/T-fisica-02.json` (um registro `ficha` por texto; `source_id` `TF02-fisica-NNNN`, de 0001 a 0027).
- Manifesto: `MANIFESTO_T-fisica-02.json` (produção por rodada, palavras, categorias, versão, validação, pendências).
- Relatórios do validador: `relatorios/T-fisica-02/`.
- Idioma: só pt-BR. Traduções en/es ficam para a frente de tradução.
- Estado editorial: `review_state = rascunho`, `requires_human_review = true`, `published = false`. Nada aprovado nem publicado.

## Situação (12/12/2026)

**Estruturalmente válido: 27 registros, 0 erros, 0 avisos, exit code 0** no validador autossuficiente do pacote de 12/12/2026 (catálogo real, 250 fichas existentes, trilhas) e no validador do repositório. A validação estrutural não é aprovação pedagógica: todos os textos continuam aguardando revisão humana.

### Reconciliação de categorias

O lote reconciliado por outra sessão (`T-fisica-02_reconciliado.json`) foi comparado campo a campo com este: só `categories` diferia. As categorias conferem 27/27 com o lote congelado do pacote atualizado (categorias reais das questões). Agora elas são lidas diretamente desse lote.

| Categorias | Textos |
|---|---|
| ENEM, Vestibular e Concurso | 11 |
| ENEM e Vestibular | 13 |
| Só Vestibular | 3 |

A validação em cópia com categoria fictícia, usada antes do pacote atualizado, foi abandonada.

### Correção após a entrega

`TF02-fisica-0001` (carga elétrica e Lei de Coulomb) passou à `version = 2`, com ajustes pontuais de condições de validade, e depois à `version = 3`, que alinha a tabela de fórmulas ($Q = \pm ne$) e o ponto de prova sobre contato (esferas idênticas e isoladas):

- $Q = +ne$ ou $Q = -ne$, com $n \geq 0$ (número de elétrons em falta ou em excesso) e $n = \lvert Q\rvert/e$;
- no contato, o sinal final é o da carga total do par (ou ambos neutros), para condutores isolados; ressalvas de aterramento e de isolantes;
- divisão proporcional aos raios apresentada como aproximação (esferas afastadas, ligadas por fio fino);
- validade da Lei de Coulomb (cargas puntiformes, eletrostática, meio homogêneo) e da série triboelétrica.

Os outros 26 textos não foram alterados.

## Como validar

Pela raiz do ZIP do pacote:

```
python contratos/validate_batch.py lotes/T-fisica-02.json
```

Ou no repositório:

```
cd tool/content/learning/contratos
python validate_batch.py ../producao/teoria/lotes/T-fisica-02.json --relatorio-dir -
```

## Referências

Cada texto cita 2 a 4 fontes com URL https (70 no total): seções do livro aberto OpenStax College Physics 2e (cada URL aberta e título da seção conferido em 12/12/2026), artigo de revisão da revista Medicina (USP Ribeirão Preto, aberto e conferido), Matriz de Referência do ENEM (INEP), Quadro Geral de Unidades do Inmetro e apostila de radioatividade da CNEN. As três últimas foram localizadas por busca, sem leitura integral; estão com `verified = parcial` e o motivo em `verificacao`.

## Produção (27 de 27)

| Rodada | Nó(s) | source_id | Textos |
|---|---|---|---|
| 1 | Eletricidade | 0001–0005 | Coulomb; campo, potencial e capacitores; corrente e Ohm; circuitos; potência e consumo |
| 2 | Magnetismo e Eletromagnetismo; Ondulatória | 0006–0011 | campo magnético; força magnética; indução; ondas; fenômenos ondulatórios; acústica |
| 3 | Óptica; Espelhos esféricos e 5 subnós | 0012–0018 | óptica geométrica; Gauss; côncavo; convexo; foco e centro; raios notáveis; imagens |
| 4 | Lentes e 5 subnós | 0019–0024 | lentes; convergentes; divergentes; miopia; hipermetropia; presbiopia |
| 5 | Fluidos; Física Moderna | 0025–0027 | hidrostática; quântica (fóton, fotoelétrico, Bohr); relatividade e nuclear |

Exemplos numéricos recalculados por script.

## Pendências

Resolvidas: `categories` dos 27 registros; validação com categoria fictícia.

Abertas:

1. Revisão humana de conteúdo (obrigatória antes de qualquer aprovação).
2. INEP, Inmetro e CNEN: links localizados por busca, sem leitura integral automatizada (`verified = parcial`).
3. Os nós "Questões complementares" de Espelhos esféricos e de Lentes não receberam texto próprio, por não serem tópicos de conteúdo; os textos dos nós-pai os cobrem.
