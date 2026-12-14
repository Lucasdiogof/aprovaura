# Reconciliação de flashcards — produção 14/12/2026

## Estado verificado diretamente no banco
- 4.884 flashcards, 4.884 versões correntes, 8.963 vínculos de categoria, 82 matérias, 893 nós.
- 0 IDs duplicados, 0 grupos de fronts normalizados repetidos na mesma matéria, 0 pares front/back idênticos normalizados, 0 registros sem categoria ou versão atual.
- 0 publicados, 4.884 rascunhos com revisão humana exigida. Não foi realizada revisão humana ou publicação.
- 483 registros antes retidos por referências bibliográficas sem URL recuperados sem alterar o conteúdo original. 23 IDs antes retidos substituídos pela versão 2; o JSON ao lado é a fonte canônica dessas versões. Não importar o conteúdo v1 para esses IDs; traduções existentes/em produção devem usar source_version=2 e ser refeitas a partir do novo texto.

## Correção de contrato aplicada
O arquivo `20261214165539_flashcards_reference_contract_alignment.applied.sql` preserva o SQL efetivamente aplicado em produção via migration registrada pelo MCP. O schema_referencia.json 1.1.0 permite referência a livro sem URL, mas a RPC anterior exigia URL para todos os tipos. O ajuste mantém HTTPS obrigatório para artigos, legislação, normas e sites oficiais, valida URLs presentes e preserva owner, ACL, search_path e a proteção de publicação. Testes transacionais da migration passaram; fixture revertida. anon/authenticated continuam sem EXECUTE, service_role continua autorizado.

## Atenção: ordem de migrations
O MCP gerou versão 20261214165539, anterior a 20270112000300_flashcards_srs.sql. Não copiar o SQL aplicado diretamente para supabase/migrations com essa versão: a função não existiria em uma instalação limpa nessa ordem. A main não foi modificada. Reconciliar no CLI/local com uma migration idempotente posterior à migration SRS, guardando a versão aplicada e verificando o histórico remoto, sem reaplicar a mudança cegamente. Não editar migrations históricas nem executar db push automático. Testar rebuild vazio e upgrade do banco existente. A regressão original usa um cartão já importado; para instalação vazia, usar fixture autocontida ou testes separados. Não alterar RLS, grants, ou aprovação editorial.

## Publicação
A regra vigente exige revisão humana por administrador real e versão exata. Não marcar revisão humana inexistente. Uma autorização de política para publicação com revisão IA requer desenho explícito, trilha de auditoria verdadeira e controles próprios. O acervo ainda exige auditoria pedagógica e bibliográfica, especialmente legislação, saúde, estatísticas e fontes parciais. Deduplicação semântica não foi comprovada pela auditoria de texto exato. Evitar duplicar o acervo R32 e os lotes Claude; manter um único ID canônico por posição.
