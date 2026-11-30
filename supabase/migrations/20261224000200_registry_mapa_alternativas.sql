-- Registro de revisao por agentes: guarda a correspondencia de alternativas (letra no parecer -> letra final apos embaralhar.aplicar).
-- Os pareceres originais em `revisores` NAO sao alterados. ADITIVA e REVERSIVEL (rollbacks/20261224000200_registry_mapa_alternativas.down.sql).
-- Formato: {"parecer_para_final":["C","A","B","D"], "gabarito_parecer":"D", "gabarito_final":"D", "original_r1":{...}?}
alter table content_review_registry add column if not exists mapa_alternativas jsonb;
