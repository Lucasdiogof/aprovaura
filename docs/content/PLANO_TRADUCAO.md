# Plano de tradução EN/ES (arquitetura; nada traduzido em massa ainda)

Estado: **plano**. Nenhuma tradução foi produzida; o acervo é pt-BR (campo `idioma`). Meta: PT/EN/ES sem triplicar o custo de tokens.

## Princípios
1. **Só traduzir o que está estável**: questões `publicavel` (ou `revisao_especializada_pendente` sem pendência de correção). Nunca traduzir itens em recuperação, rejeitados ou desatualizados.
2. **Determinísticas: traduzir a família uma vez.** Os templates de enunciado, rótulos de distratores e passos de explicação de cada família (`fam_*`) viram um dicionário por idioma (`geradores/i18n/<familia>.<idioma>.json`); o gerador renderiza EN/ES por substituição com os mesmos valores numéricos (formato numérico por locale: `1.234,5` pt/es; `1,234.5` en). Custo de tokens: 1 tradução por família (≈100 famílias), não por questão.
3. **Conceituais e jurídicas**: tradução por lote com memória de tradução (TM) e glossário. Questões de direito brasileiro (leis, CF, jurisprudência) **não** são traduzidas como equivalentes de outros ordenamentos: ficam pt-BR ou recebem rótulo "conteúdo de legislação brasileira" na versão traduzida, decisão do dono.
4. **Equivalência semântica validada**: retro-tradução determinística não existe; usar (a) para determinísticas, verificação computacional dos mesmos valores (o `codigo` é independente de idioma); (b) para conceituais, resolução cega da versão traduzida por agente restrito e comparação do gabarito com o original (divergência ⇒ rejeita a tradução).
5. **Rastreabilidade**: cada tradução guarda `traducao_de` (id da questão-origem), `idioma`, `hash_origem` (invalida se a original mudar), estado próprio (produzida/revisada/aprovada IA). A contagem canônica continua por questão-origem; traduções contam separadas por idioma.

## Infra local (zero tokens)
- `glossario/<area>.<idioma>.tsv` (termo pt → termo EN/ES, por matéria; termos técnicos não traduzidos literalmente).
- `memoria_traducao.jsonl` (segmento pt → idioma → tradução, com hash): segmentos repetidos (ex.: "Qual é a alternativa correta?", unidades, verbos de comando) nunca vão ao agente.
- Passo `pipeline/traduzir.py preparar <lote> <idioma>`: monta somente segmentos ainda sem TM, em grupos; `ingest` valida marcadores de formatação, números preservados e alternativas na mesma ordem.

## Ordem sugerida
1. Famílias certificadas (≈100) em EN e ES: custo baixo, ganho imediato (milhares de itens).
2. Teoria/fichas aprovadas.
3. Conceituais publicáveis de matérias universais (matemática, ciências, lógica, computação).
4. Jurídicas/administrativas: só mediante decisão do dono.

## Não feito / riscos
- Nenhum agente de tradução foi disparado; nenhuma TM existe. Qualidade de EN/ES depende de revisão por falante nativo para uso comercial (fora do escopo de IA).
