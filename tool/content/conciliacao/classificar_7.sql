-- 7 casos pendentes de classificacao (geografia: trivia de pontos turisticos/Goias), decididos por conteudo, metodo 'revisao_agente' (revisao por IA, nao humana).
begin;
create temp table _c (qid uuid, cats text[], motivo text) on commit drop;
insert into _c values
 ('019287a9-aa2e-4a05-aae6-b06eb2ea58e1', '{enem,vestibular}', 'Coliseu (Roma Antiga): patrimonio historico-cultural mundial, geografia/historia cobradas em ENEM e vestibular; sem enquadramento de concurso'),
 ('0dd5a586-d5a1-4fce-bbab-67c600e06b59', '{enem,vestibular}', 'Sagrada Familia (Gaudi/Barcelona): arte e patrimonio mundial, ENEM e vestibular; sem concurso'),
 ('43ca0df3-4397-4c39-8f1e-0b0319b7b180', '{enem,vestibular}', 'Torre Eiffel (Paris): localizacao e patrimonio, ENEM e vestibular; sem concurso'),
 ('6e6e5f30-6540-4de8-9aed-c0e3e5ecf9f9', '{enem,vestibular}', 'Big Ben/Elizabeth Tower: cultura geral geografica, ENEM e vestibular; sem concurso'),
 ('6e98f819-d128-4ca9-81e9-daa425f97b81', '{enem,vestibular}', 'Torre de Pisa: localizacao e geologia (solo instavel), ENEM e vestibular; sem concurso'),
 ('79513036-d130-47a4-acb2-2c9f25f76c5d', '{vestibular,concurso}', 'Caldas Novas: turismo/aguas termais de Goias; conhecimentos regionais goianos em vestibulares locais e concursos de Goias (irmas do no Municipios ja estao em concurso); fora do escopo ENEM'),
 ('ceb61090-afd5-4cbc-a102-4f9e1974d1ce', '{vestibular}', 'Rio das Almas: historia regional de Goias; mesma decisao das questoes irmas do no (vestibular); concurso nao se justifica (conteudo obscuro, confianca baixa)');
insert into question_categories (question_id, category) select qid, unnest(cats) from _c on conflict do nothing;
update question_category_classification k set applied_categories = c.cats, dropped_categories = array(select x from unnest(k.proposed_categories) x where x <> all (c.cats)),
  review_state = 'revisado', method = 'revisao_agente', reason = 'revisao_agente (conciliacao 01/12): ' || c.motivo
from _c c where k.question_id = c.qid and k.review_state = 'pendente';
commit;
select (select count(*) from question_category_classification where review_state='pendente') pendentes, (select count(*) from questions q where not exists (select 1 from question_categories k where k.question_id=q.id)) sem_categoria;
