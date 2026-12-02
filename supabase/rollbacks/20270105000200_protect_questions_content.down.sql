drop policy if exists questions_premium_read on public.questions;
create policy questions_premium_read on public.questions for select using ((select public.content_access_ok()));
drop policy if exists question_translations_premium_read on public.question_translations;
create policy question_translations_premium_read on public.question_translations for select using ((select public.content_access_ok()));
drop policy if exists question_categories_premium_read on public.question_categories;
create policy question_categories_premium_read on public.question_categories for select using ((select public.content_access_ok()));
