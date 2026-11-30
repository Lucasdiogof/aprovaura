with g as (select * from public.editorial_revisao_log
            where lote in ('defeitos2_r2_aposentar_20261201', 'defeitos2_r2_aposentar2_20261201')
              and tabela = 'question_provenance' and revertido_em is null
              and depois->>'review_note' like 'defeitos2_r2: familia_repetitiva%'),
up as (update public.question_provenance p set review_state = g.antes->>'review_state', review_note = g.antes->>'review_note',
         reviewed_at = (g.antes->>'reviewed_at')::timestamptz, updated_at = now()
       from g where g.antes is not null and p.question_id = g.row_id and p.review_state = 'aposentada' and p.review_note = g.depois->>'review_note' returning g.id),
de as (delete from public.question_provenance p using g where g.antes is null and p.question_id = g.row_id and p.review_state = 'aposentada'
         and p.review_note = g.depois->>'review_note' returning g.id),
mk as (update public.editorial_revisao_log l set revertido_em = now() where l.id in (select id from up union all select id from de) returning 1)
select (select count(*) from g) alvo, (select count(*) from up) restaurados, (select count(*) from de) removidos, (select count(*) from mk) marcados;
