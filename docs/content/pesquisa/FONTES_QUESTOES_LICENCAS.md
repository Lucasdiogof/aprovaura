# Fontes de questões: licenças e risco comercial (AprovaAura)

Pesquisa somente leitura em 27/11/2026. Não é parecer jurídico. Nada foi baixado, instalado ou contratado. Nenhum enunciado foi copiado.
Distinção usada: (a) licença do código, (b) licença do dataset/compilação, (c) direito sobre o conteúdo original (enunciados, textos-base, imagens de terceiros).

## Tabela-resumo

| Fonte | (a) código | (b) compilação | (c) conteúdo original | Veredito |
|---|---|---|---|---|
| api.enem.dev / yunger7/enem-api | GPL-2.0 | "dados públicos" (afirmação do site, sem licença formal) | Alega Lei 9.610 art. 8º; fundamento frágil (ver Fontes oficiais) | INCERTO (referência-estudo até parecer) |
| Vestibular-data/enem_data | não declarada | "domínio público" (afirmação) | Idem; JSON com imagens | INCERTO / SOMENTE REFERÊNCIA |
| pedrofernando0/vestibulares-etl | MIT (README) | nenhum dado ainda (scaffolding) | FUVEST/Unicamp/Unesp/ENEM: PDFs oficiais, só roadmap | NÃO USAR (vazio); ideia de pipeline apenas |
| beatrizmilz/BancoDeQuestoes | R/JSON | CC BY-NC-SA 4.0 (NC proíbe comercial; SA contamina) | ENEM, UERJ, FUVEST, UNICAMP, UNESP, ITA etc. | NÃO USAR (licença incompatível) |
| qapi.otunac.com | n/a | Pago por créditos; permite exibir com crédito "Questões fornecidas por QAPI" | Concursos (Cebraspe, FGV, Vunesp, FCC); origem/garantia de direitos não declaradas | INCERTO (termos não obtidos; /termos deu 404) |
| platform.enemhub.com.br | n/a | Termos detalhados: comercial só em plano pago, exibição em produto próprio; dataset perpétuo (ENEM R$ 900; completo R$ 9.900) | Termos 10.2: autoria de textos/imagens permanece com titulares; sem garantia de não violação; cliente indeniza | INCERTO (contratual ok, risco autoral recai sobre nós) |
| apidasquestoes.com.br | n/a | Licença permite cobrar, cache 30 dias, exibir ao usuário, processar com IA; proíbe redistribuir e treinar modelo | Origem e garantia não tratadas | INCERTO (autorização comercial explícita, sem lastro de origem) |
| quest.api.br | n/a | Planos R$ 19,90 a 89,90/mês; "coletadas de diários oficiais e sites das bancas"; termos não vistos | Concursos | INCERTO (ler termos antes) |
| maritaca-ai/enem (HF) | n/a | Apache-2.0 (metadado) | ENEM 2022-2024; conteúdo é do INEP | SOMENTE REFERÊNCIA-ESTUDO |
| eduagarcia/enem_challenge, oab_exams, BLUEX (HF) | n/a | Licença não confirmada | ENEM / OAB / USP+Unicamp | SOMENTE REFERÊNCIA-ESTUDO |
| INEP (provas/gabaritos ENEM) | n/a | Site gov.br sob CC BY-ND 3.0 BR (conteúdo do site) | Provas públicas para download; sem licença aberta específica para itens | INCERTO (melhor candidata, via consulta/autorização ao INEP) |
| FUVEST, Unicamp, Unesp/Vunesp, UERJ, UFG, Cebraspe, FGV, FCC, Cesgranrio | n/a | n/a | Provas públicas, direitos reservados (presumido); termos não localizados | INCERTO por padrão; autorização da titular |

Resumo: nenhuma fonte tem USO COMERCIAL AUTORIZADO com lastro sobre o conteúdo original. Os agregadores concedem licença sobre a própria compilação/serviço, mas não garantem os direitos do enunciado (o EnemHub declara isso expressamente).

## Evidências por fonte

### api.enem.dev (yunger7/enem-api)
- Site: ">2.700 questões, 2009-2023", sem vínculo com INEP/MEC; afirma dados de fontes abertas e de domínio público pelo art. 8º da Lei 9.610/98. docs.enem.dev: "todos os dados são públicos", uso sem crédito; código GPL-2.0.
- Endpoint documentado: `GET https://api.enem.dev/v1/exams` (title, year, disciplines, languages). Erros incluem 429 (limites não publicados nas páginas lidas). Campos de questão, paginação e anulações não verificados.
- Importação técnica: REST JSON, por exame/ano, imagens por URL. ENEM tem 5 alternativas (A-E), incompatível com schema 0-3.
- Risco: o art. 8º cobre "atos oficiais" normativos, não provas; a tese de "domínio público" é do projeto, não do INEP.

### Vestibular-data/enem_data
- Sem licença nomeada; README diz domínio público. JSON por ano com arrays por área (inglês 5, espanhol 5, linguagens 40, humanas 45, natureza 45, matemática 45); campos `enunciado`, `img[{src,nota}]`, `alternativa{a-e}`. Gabarito/anulação não descritos. Sem datas de atualização (14 commits).

### pedrofernando0/vestibulares-etl
- MIT, só scaffolding; scrapers de FUVEST/COMVEST/VUNESP em roadmap; schema não definido. Sem dados.

### beatrizmilz/BancoDeQuestoes
- CC BY-NC-SA 4.0: uso comercial vedado e compartilhamento pela mesma licença. Campo `validado`; estágio experimental. Mesmo que o conteúdo original fosse livre, a compilação NC impede importação.

### QAPI (OTUNAC)
- API REST `https://qapi.otunac.com/api/questoes` (header `Q-Api-Key`, chaves `qb_`) e MCP `/mcp`. 49.131 questões com gabarito e comentários; 10 itens por página (`page`, `size`). R$ 0,01 por requisição; PDFs de provas 100 créditos. Exige crédito "Questões fornecidas por QAPI". Limites de taxa não divulgados. Termos não lidos.

### EnemHub
- Dataset de 208.727 questões (ENEM: 7.814, 2005-2025, 21 edições), JSONL/Parquet; ~1 em 5 com imagem; sem resolução comentada; amostra grátis de 200 itens. Termos: 11.4 comercial só em plano pago; 11.5 via API sem armazenamento persistente (cache 24 h); 12.3 dataset perpétuo; 9.2 sem revenda/redistribuição/treino de produto concorrente; 10.2 direitos de textos e imagens ficam com titulares; 19 sem garantia de não violação; 20 indenização pelo cliente.
- Dataset comprado seria a rota tecnicamente mais viável (cópia perpétua), mas o risco autoral permanece conosco.

### API das Questões
- Concursos (>100 mil, >400 bancas). Licença: cobrar, cache 30 dias, exibir, processar com IA; sem redistribuição, sem treino. Cache de 30 dias inviabiliza catálogo próprio persistente (modelo é consulta em tempo real).

### Quest API
- 2,7 milhões de questões (alegação do site), coleta em diários oficiais e sites das bancas. Trial 7 dias/3.000 créditos; planos de 60 a 1.000 req/min. Termos não vistos.

### Hugging Face
- maritaca-ai/enem: Apache-2.0 declarado; pede citação de dois artigos (arXiv 2311.14169, 2303.17003). A licença cobre a organização do dataset, não os direitos do INEP. BLUEX, enem_challenge e oab_exams: licença não confirmada; tratar como pesquisa.

## Fontes oficiais

- INEP: gov.br/inep publica provas e gabaritos de 1998 a 2026 (cadernos 2026 liberados em 18/11/2026); o site declara CC BY-ND 3.0 BR. ND (sem derivações) conflita com adaptar enunciados ou reduzir 5 para 4 alternativas. Textos-base, imagens e trechos literários são de terceiros, com direitos próprios. Decisões da CMRI mostram que o INEP restringe parâmetros de itens para permitir reutilização, indício de que trata o banco de itens como ativo próprio. Anulações não verificadas (abas não carregaram).
- Lei 9.610/98 art. 8º IV exclui de proteção "atos oficiais" (leis, decretos, decisões). Aplicar isso a provas é interpretação controversa. O art. 46 (limitações de uso) não cobre revenda em produto Premium. Parecer jurídico necessário.
- FUVEST: provas desde 1977 gratuitas no acervo do site; termos de uso não lidos. O aviso de proibição comercial encontrado refere-se a livro da EDUSP, não às provas.
- Unicamp (Comvest), Unesp/Vunesp, UERJ, UFG, Cebraspe, FGV, FCC, Cesgranrio: termos específicos não localizados; presumir direitos reservados e pedir autorização.
- Bancas privadas de concurso (Cebraspe, FGV, FCC, Cesgranrio, Vunesp) têm interesse comercial próprio no acervo: risco maior que o das provas estatais.

## Compatibilidade com o schema AprovaAura (4 alternativas, gabarito 0-3)

- ENEM, FUVEST, Unicamp e Unesp têm 5 alternativas; Cebraspe usa certo/errado. Importar exigiria remover um distrator, o que é derivação (conflita com CC BY-ND do INEP) e pode degradar a qualidade pedagógica.
- Itens com imagem (~20%) e anulados/gabarito alterado exigem campos extras (imagem, status, fonte, ano, nº de alternativas).
- Recomendação: schema com `alternativas` de tamanho variável (4 ou 5), `fonte`, `licenca`, `status_gabarito` e `imagem`; ou usar provas oficiais só como referência de estilo para itens originais.

## Recomendação

1. Não importar nada para o catálogo Premium agora: nada tem autorização comercial com lastro no conteúdo original.
2. Caminho de menor risco: itens autorais originais, com provas oficiais só como referência de estilo/competência.
3. Se reutilização for desejada: parecer jurídico sobre art. 8º/46 e pedido formal de autorização ao INEP (depois às bancas); só então avaliar o dataset ENEM do EnemHub (R$ 900), sabendo que o risco autoral permanece.
4. Não usar BancoDeQuestoes (NC-SA) em hipótese comercial.

## URLs consultadas

https://api.enem.dev/ · https://docs.enem.dev/ · https://docs.enem.dev/api-reference · https://github.com/yunger7/enem-api · https://github.com/Vestibular-data/enem_data · https://github.com/pedrofernando0/vestibulares-etl · https://github.com/beatrizmilz/BancoDeQuestoes · https://qapi.otunac.com/ · https://qapi.otunac.com/termos (404) · https://platform.enemhub.com.br/ · https://platform.enemhub.com.br/termos · https://www.apidasquestoes.com.br/ · https://www.apidasquestoes.com.br/licenca · https://quest.api.br/ · https://www.gov.br/inep/pt-br/areas-de-atuacao/avaliacao-e-exames-educacionais/enem/provas-e-gabaritos · https://huggingface.co/datasets/maritaca-ai/enem · https://huggingface.co/datasets/portuguese-benchmark-datasets/BLUEX · buscas web sobre INEP/FUVEST/Unicamp/Vunesp

## Lacunas

Não verificados: termos de UERJ, UFG, Cebraspe, FGV, FCC, Cesgranrio, Unicamp, Unesp; campos de questão e paginação do api.enem.dev; licença de enem_challenge/oab_exams/BLUEX; termos do Quest API e do QAPI; PyPI/npm e dados abertos gov.br (sem achado relevante).
