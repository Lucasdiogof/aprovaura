-- Decisão do proprietário (01/12/2026): o acompanhamento acadêmico por professor parceiro vale para qualquer idade,
-- desde que haja autorização: consentimento do aluno registrado e elegibilidade verificada (admin). Para menores, a
-- elegibilidade verificada com método 'guardian_consent' representa a autorização do responsável legal.
-- Reverte a restrição "somente adultos" da migration 20261228000100 (A3) e restaura a regra de 20261209 em diante.
create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and coalesce((select status = 'verified' from study_sharing_eligibility where user_id = p_student), false)
     and coalesce((select age_band = 'adult' or e.method = 'guardian_consent'
                     from user_age_declarations a, study_sharing_eligibility e
                    where a.user_id = p_student and e.user_id = p_student), true);
$$;
create or replace function set_study_sharing(p_granted boolean, p_version text, p_declared_minor boolean default false, p_guardian_consent boolean default false)
returns void language plpgsql security definer set search_path = public, pg_temp as $$
begin
  if auth.uid() is null then raise exception 'not authenticated' using errcode = '28000'; end if;
  if p_granted and not coalesce((select status = 'verified' from study_sharing_eligibility where user_id = auth.uid()), false) then
    raise exception 'sharing requires verified eligibility' using errcode = 'P0051';
  end if;
  if p_granted and exists (select 1 from user_age_declarations a join study_sharing_eligibility e on e.user_id = a.user_id
      where a.user_id = auth.uid() and a.age_band <> 'adult' and e.method <> 'guardian_consent') then
    raise exception 'sharing for a declared minor requires verified guardian authorization' using errcode = 'P0051';
  end if;
  insert into study_sharing_consents (user_id, granted, consent_version, declared_minor, guardian_consent)
  values (auth.uid(), p_granted, left(p_version, 40),
          coalesce((select age_band <> 'adult' from user_age_declarations where user_id = auth.uid()), false), false);
end $$;
notify pgrst, 'reload schema';
