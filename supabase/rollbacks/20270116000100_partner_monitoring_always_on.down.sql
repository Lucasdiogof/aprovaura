create or replace function _student_shares(p_student uuid) returns boolean
language sql stable security definer set search_path = public, pg_temp as $$
  select coalesce((select granted from study_sharing_consents where user_id = p_student order by id desc limit 1), false)
     and _share_eligible(p_student);
$$;
grant execute on function get_my_sharing_authorization() to authenticated;
grant execute on function set_study_sharing(boolean, text, boolean, boolean) to authenticated;
grant execute on function authorize_adult_sharing(text) to authenticated;
notify pgrst, 'reload schema';
