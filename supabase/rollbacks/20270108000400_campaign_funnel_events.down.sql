delete from campaign_events where event in ('paywall_view','subscribed');
alter table campaign_events drop constraint if exists campaign_events_event_check;
alter table campaign_events add constraint campaign_events_event_check
  check (event in ('signup','first_question','ten_questions','first_session','d1','d7','d30'));
-- views/funcoes: reaplicar as definicoes de 20270108000100 se necessario.
