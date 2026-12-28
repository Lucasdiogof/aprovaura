# Protocolo de revisão por agentes especialistas (permanente)

Decisão do dono (01/12/2026): a revisão humana individual de cada questão pode ser substituída por revisão rigorosa de agentes especialistas, **sem aprovação em massa** e **sem nunca rotular como revisão humana**. Todo registro leva `revisor_tipo = "agente_ia"`. Código: `tool/content/revisao_agentes/revisao_agentes.py` (testes: `test_revisao_agentes.py`). Registro versionado: `tool/content/registro/revisao_agentes.jsonl`.

## Papéis (cada questão passa por pelo menos dois agentes distintos)
- **R1 especialista** (`aura-conteudo`, com a disciplina e a categoria no pedido; até a E6 era o `esp-<materia>`): vê tudo (enunciado, alternativas, gabarito, explicação, referências, parecer anterior). Resolve a questão por conta própria ANTES de olhar o gabarito, confere fonte local, corrige o que for corrigível e classifica.
- **R2 independente e cego**: recebe só enunciado + alternativas do texto FINAL (já corrigido pelo R1). Não vê gabarito, explicação nem parecer do R1. Responde, aponta ambiguidade, qualidade dos distratores, vigência.
- **R3 desempate**: só em divergência (R2 discorda do gabarito, vê ambiguidade, dúvida de vigência ou distratores fracos). Também cego. Persistindo a divergência: **bloqueada** (`revisao_humana`).

## Conferências (por questão)
1. Resolução própria do gabarito; 2. verificação independente cega; 3. explicação completa, didática e sem contradição (justifica a correta e as principais erradas; ≥150 caracteres); 4. fontes/vigência (abaixo); 5. dificuldade (facil|medio|dificil) coerente; 6. distratores plausíveis e sem pistas; 7. padrão editorial pt-BR (capitalização, pontuação, ortografia, enunciado terminado em `?`, `:` ou `.`; sem "todas/nenhuma das anteriores"); 8. ambiguidade e duplicidade (exata + MinHash contra banco vivo, legado e staging; feito por script); 9. proveniência autoral (terceiros sem licença nunca passam).

## Fontes e legislação
- Só cite artigo/lei/súmula que você **leu** em fonte local: `python tool/content/legis/cache.py ler <norma> <artigo> [-p P] [-c INCISO] [-s ALINEA]` (leis-mcp, espelho versionado) ou `python tool/content/fontes/fontes.py trecho <id> <termo|art:N>`. NUNCA invente fonte nem artigo.
- Espelho "sem revogação registrada" **não confirma vigência**. Em matéria jurídica/normativa, só aprove quando: o dispositivo foi lido em fonte local, o texto lido sustenta a alternativa correta, a redação lida é a vigente (anotações "Redação dada pela…" conferidas) e a questão não depende de jurisprudência, súmula, tema de repercussão, regulamento infralegal ou alteração recente que não possa ser lida localmente. Caso contrário: **`revisao_humana`** com o motivo exato. Na dúvida, `revisao_humana`.
- `fontes_verificadas` do R1 deve trazer `fonte`, `dispositivo` e `texto_conferido` (trecho literal lido). O script rejeita aprovação normativa sem isso.

## Classes
`aprovada` (nada a mudar) · `corrigida_aprovada` (você corrigiu e o texto final está correto) · `reescrita` (defeito que exige nova autoria) · `revisao_humana` (não dá para verificar com fonte local confiável, ambiguidade que você não resolve, vigência incerta) · `rejeitada` (errada, artificial, duplicata ou indefensável). **Aprovar é exceção justificada, não padrão**: cada decisão traz parecer específico da questão (não genérico).

## Formatos (JSONL, uma linha por questão; salvar em `tool/content/state/revisao_agentes/<r1|r2|r3>/<bloco>.jsonl`)
R1: `{"id","agente":"aura-conteudo:<materia>#<bloco>","classificacao","correcao":{"enunciado"?,"alternativas"?,"gabarito"?,"explicacao"?},"dificuldade","gabarito_resolvido":<int 0-based, SUA resolução cega>,"ambiguidade":bool,"distratores":"bons|fracos","vigencia":"ok|nao_verificavel|desatualizado|n/a","fontes_verificadas":[{"fonte","dispositivo","texto_conferido"}],"parecer":"…"}`
Se mudar `alternativas`, informe também `gabarito` (índice 0-based no novo vetor) e corrija a explicação.
R2/R3: `{"id","agente":"r2#<bloco>","resposta":<int 0-based>,"ambigua":bool,"distratores":"bons|fracos","dificuldade","vigencia":"ok|duvida|desatualizado|n/a","parecer":"…"}`

## Regras de independência
R2/R3 nunca leem `state/revisao_agentes/fila/`, nem `r1/`, nem os lotes em `batches/`: só o arquivo de entrada cega. R1 nunca escreve em `r2/` ou `r3/`. Nenhum agente grava no banco.
