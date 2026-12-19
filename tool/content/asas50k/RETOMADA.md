# Operação Asas de Águia 50K/120 — retomada (encerrada em 18/12/2026)

REGRA DEFINITIVA: nunca criar questões. Só provas oficiais já aplicadas, gabarito definitivo, 4 ou 5 alternativas. IA só extrai/classifica/dedup/explica.

## Estado em produção (Supabase cesuqfgrtcitatxvokez)
- Nós de catálogo de 10 matérias novas criados (nodes_u.sql): arquitetura, enfermagem, eng_civil, eng_eletrica, eng_mecanica, fisioterapia, medicina, odontologia, servico_social, veterinaria.
- Lote `oficial:a50kwa` publicado (+440). servable 29.258 -> 29.698.
- NÃO aplicados: lotes `tool/content/batches/oficial-a50kwb..wf` (2.200 q) e nós de eng_ambiental (nodes_v.sql). Lotes `a50kua..uf`, `v*`, `p*..t*` são inválidos/rascunho (origin errada) — ignorar.

## Antes de publicar mais
1. Confirmar origem oficial de cada questão (psha/gsha/url em provenance) e gabarito definitivo.
2. Inventariar PDFs do ZIP por disciplina nova (zip_resumo/) antes de buscas externas.
3. Re-dedupe contra produção e branch origin/feat/questoes-oficiais-c166-ufpr (c166dup.py).
4. Escrita em prod: `supabase db query -f <sql> --remote=cesuqfgrtcitatxvokez --yes` com SUPABASE_ACCESS_TOKEN do cofre local (vault.ps1, serviço supabase/aprovaura/production/pat) e aprovação do dono por comando.

## Pipeline (esta pasta)
cand_scan.py (candidatas inéditas -> new_clean.json) -> map_new.py/mkchunks.py (w/in_*) -> agentes classificam e escrevem explicações (w/INSTR.md -> w/out_*) -> `EXCL=eng_ambiental python build_new.py <rodada> 450` (gera lotes em tool/content/batches/oficial-a50k<rodada>*; retém normas técnicas e matérias <100; hold_*.json) -> nodes_sql.py <matérias> (nós) -> db query.
Dart: 30 disciplinas em lib/features/subjects/domain/entities/subject_names.dart (gen_dart.py). Scripts leem C:\dev\_asas50k\ (caminhos absolutos); ajustar ao mover.
Mapa de candidatas brutas (fora do git, 11.629): C:\dev\_asas\net\*\cands.json. Memória do assistente: aprovaura-asas-50k-120-disciplinas-2026-12-18.md.
