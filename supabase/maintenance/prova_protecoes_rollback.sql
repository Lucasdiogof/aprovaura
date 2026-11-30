-- Prova das proteções no backend real SEM persistir nada: tudo roda num DO e termina em exception (rollback total).
-- O resultado volta na mensagem de erro "PROVA: ...".
do $$
declare a uuid := gen_random_uuid(); b uuid := gen_random_uuid(); r text := ''; n int;
begin
  -- A: conta de e-mail sem prova real (como o invasor sob autoconfirm) + identidade Google => deve ser RECUSADA
  insert into auth.users (id, aud, role, email, email_confirmed_at, raw_app_meta_data, raw_user_meta_data) values (a,'authenticated','authenticated','zz-prova-a@example.invalid', now(), '{"provider":"email"}', '{}');
  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values (a::text, a, '{"email":"zz-prova-a@example.invalid"}', 'email', now(), now(), now());
  update auth.users set email_confirmed_at = now() where id = a;  -- simula o "confirmar" do autoconfirm (sem e-mail enviado)
  select count(*) into n from email_verifications where user_id = a; r := r || 'A.prova_gerada_por_autoconfirm=' || n || '; ';
  begin
    insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values ('g-prova-a', a, '{"email":"zz-prova-a@example.invalid","email_verified":true,"sub":"g-prova-a"}', 'google', now(), now(), now());
    r := r || 'A.vinculo=PERMITIDO(FALHA); ';
  exception when sqlstate 'P0014' then r := r || 'A.vinculo=RECUSADO(ok); ';
  end;
  -- B: conta com prova real (código) => vínculo permitido
  insert into auth.users (id, aud, role, email, email_confirmed_at, raw_app_meta_data, raw_user_meta_data, confirmation_sent_at) values (b,'authenticated','authenticated','zz-prova-b@example.invalid', null, '{"provider":"email"}', '{}', now());
  insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values (b::text, b, '{"email":"zz-prova-b@example.invalid"}', 'email', now(), now(), now());
  update auth.users set email_confirmed_at = now() where id = b;
  select count(*) into n from email_verifications where user_id = b and method = 'otp'; r := r || 'B.prova_otp_com_codigo=' || n || '; ';
  begin
    insert into auth.identities (provider_id, user_id, identity_data, provider, last_sign_in_at, created_at, updated_at) values ('g-prova-b', b, '{"email":"zz-prova-b@example.invalid","email_verified":true,"sub":"g-prova-b"}', 'google', now(), now(), now());
    r := r || 'B.vinculo=PERMITIDO(ok); ';
  exception when others then r := r || 'B.vinculo=RECUSADO(FALHA:' || sqlerrm || '); ';
  end;
  raise exception 'PROVA: %', r;
end $$;
