# Inventário das fichas teóricas (somente leitura, 2026-12-10)

Inventário completo: `fichas_inventario.json` (scratchpad da sessão; 260 itens com id, arquivo, formato, subject, tópico, catalog_node_id, título, palavras, seções, referências, parecer, lote, idiomas).

## Quantidades atuais
- **260 itens** em **75 matérias**, 198 tópicos distintos. (AUDITORIA_TEORIA.md de 27/11 listava 125 em 65; está defasada. TEORIA_STATUS.md já diz 260.)
- Por lote: 0001 = 8, 0002 = 45, 0005 = 72, 0006 = 135 (45 fichas + 90 complementares).
- Por tipo: ficha 170, resumo 30, exemplo_resolvido 30, erros_comuns 30 (os 90 complementares são do lote-0006).
- Formato: **JSONL** em `tool/content/batches/lote-*/autoria/*teoria*.jsonl`. Esquema A (`conteudo_md`, `nivel`, `categorias`; 50 fichas dos lotes 0001/0002, Markdown com `##`) e esquema B (`conteudo`; 210 fichas, 54 sem nenhum título de seção). Não há Markdown/SQL/JSON soltos. Há também trilhas em `tool/content/curriculum/trilhas*/*.json` (15, não inventariadas aqui) e versões pré-correção em `versoes/fichas_pre_correcao/`.
- Matérias com mais itens: educacao_financeira 10, economia 10, filosofia 10, governanca_controle 10, gestao_projetos 10, adm_publica 9.
- Idiomas: apenas pt-BR (nenhum campo de tradução).

## Banco remoto (SELECT)
Não existe tabela de teoria/ficha/lição. Só `catalog_nodes` (998 nós, 82 subjects), `catalog_node_translations` e `catalog_node_categories`. Nenhuma ficha está no banco.

## Servido ao app?
Não. `lib/` só cita "teoria" em descrições de matéria (subject.dart/subject_names.dart); sem asset, rota ou consulta de fichas. Nenhuma ficha está publicada.

## Vínculo com catalog_nodes
Os ids de tópico das fichas (`materia.slug`) NÃO são ids do catálogo (nós são UUID). Vínculo feito por matéria + título normalizado do tópico (matriz curricular) = nó do catálogo.
- Com nó correspondente único: **258/260** (0 ambíguos). Sem correspondência: 2 fichas de `redacao` (`redacao.competencias_enem`, `redacao.proposta_intervencao`).
- Tópico fora da matriz curricular: 4 fichas (`redacao.proposta_intervencao`, `redacao.argumentacao`, `redacao.competencias_enem`, `atualidades.Meio ambiente e clima`).
- Todas as 75 matérias existem em `catalog_nodes`. Muitos matches caem em nós-raiz/tópicos, não necessariamente folhas; revisar antes de ligar.

## Problemas
- Ids duplicados: 0; textos duplicados: 0.
- Sem referências: 68 (todas do lote-0006 complementar: erros_comuns 26, resumo 22, exemplo_resolvido 20).
- Revisão: 252 `aprovado` por IA, 8 `ajustar` (4 do lote-0001, 3 do 0005, 1 do 0006); **nenhuma revisão humana**; 97 marcadas `requer_revisao_humana`; 60 corrigidas após parecer (aguardam nova revisão em parte).
- Curtas (<150 palavras): 73 (resumos/erros comuns, mas também 24 fichas). Mín. 43, mediana 228, máx. 826 palavras.
- `data_referencia` ausente em 39 (lote-0001/0002 sem o campo).
- Meta-texto de processo vazando para o aluno em fichas de dir_ambiental e direitos_humanos (relatado em FICHAS_REVISAO_PENDENCIAS.md); texto com mojibake apenas no console, arquivos UTF-8.
- Fontes: 'bancas-programas' é o referenciado em muitas; não é texto oficial verificável.

## Recomendação de normalização
Um arquivo Markdown por ficha, `content/theory/<subject>/<slug>.md`, com front-matter YAML: `id, subject, topic_key, catalog_node_id (UUID resolvido), tipo, titulo, locale, nivel, categorias, data_referencia, referencias[], revisao{ia, humana, requer_humana}, lote`. Corpo Markdown com seções padronizadas (Ideia central, Exemplo, Erros comuns, Resumo). Converter os 54 sem seções, unificar `conteudo_md`/`conteudo`, resolver os 2-4 tópicos de redação/atualidades, e só importar para tabela (`theory_cards` com locale) o que passar revisão. Corrigir meta-texto antes de qualquer publicação.

## Amostra
- `L1-teo-001` (matematica_financeira.juros_compostos, lote-0001, ajustar): "Juros compostos: o juro que rende juro. Ideia central: Nos juros compostos, o juro de cada período é calculado sobre o saldo do período anterior... Fórmula M = C · (1 + i)^n ..."
- `L5-0005-logistica-teoria-T01` (logistica.cadeia_suprimentos, lote-0005): "Cadeia de suprimentos: fluxos, agentes e efeito chicote. A cadeia de suprimentos (supply chain) é a rede de organizações (fornecedores, fabricantes, distribuidores, varejistas e cliente final) ligadas por três fluxos..."
