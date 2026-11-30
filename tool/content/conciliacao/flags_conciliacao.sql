-- Flags da conciliacao de 01/12/2026 (detector por codigo / achados do subagente de explicacoes). Nao altera questions nem gabarito.
begin;
insert into question_quality_flags (question_id, tipo, severidade, evidencia, estado, detector, revisor) values
 ('8d2d15ab-d737-4632-aa34-d7d205cb3cb0', 'ambiguidade_possivel', 'alta', 'Duas alternativas corretas: 2/3 x 3/4 = 1/2 e a alternativa C (2/4) vale o mesmo (conferido por Fraction). Sugestao (NAO aplicada, exige confirmacao independente): trocar 2/4 por distrator errado, p.ex. 5/12.', 'quarentena', 'manual', 'conciliacao-agente-20261201'),
 ('faa30945-6ad1-4fc6-9aa2-8eb61b903391', 'ambiguidade_possivel', 'alta', 'Duas alternativas corretas: 3/4 - 1/4 = 1/2 e a alternativa B (2/4) vale o mesmo (conferido por Fraction). Sugestao (NAO aplicada, exige confirmacao independente): trocar 2/4 por distrator errado, p.ex. 1/3.', 'quarentena', 'manual', 'conciliacao-agente-20261201'),
 ('86b9e901-295d-5d6e-b9e6-e0ce7b2b5558', 'dependente_de_texto', 'media', 'remete a trecho truncado ("No mesmo trecho ..."): o sentimento predominante nao pode ser inferido de um fragmento de enunciado', 'quarentena', 'manual', 'conciliacao-agente-20261201'),
 ('a6931bc5-6e1e-5f2e-9f10-23a891411fb1', 'dependente_de_texto', 'baixa', 'remete a "No mesmo texto sobre exercicio e saude cardiovascular" sem o texto no enunciado (o texto esta na questao irma e4c6c759); possivelmente respondivel so pela conjuncao, mantida em circulacao, revisar', 'aberta', 'manual', 'conciliacao-agente-20261201')
on conflict (question_id, tipo) do nothing;
commit;
