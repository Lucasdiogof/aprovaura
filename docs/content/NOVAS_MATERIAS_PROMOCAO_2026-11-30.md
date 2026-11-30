# Promoção das 39 matérias novas (lotes n001–n009) — 30/11/2026
Projeto `cesuqfgrtcitatxvokez` (produção = QA). Scripts: `tool/content/integracao/novas_materias.py` (+ `novas_i18n.txt`, traduções en/es dos 236 tópicos). Backup pré-operação: `C:\dev\aura-backups\20261130_novas\`.
- Nós: 236 nós raiz (um por tópico com questão; padrão de Atualidades/Redação), 472 traduções en/es, 313 vínculos `catalog_node_categories` (matriz da matéria ∪ categorias das questões do tópico). `catalog_nodes` 611→847.
- Promoção: 9 lotes, um por vez (500×8 + 294 = 4.294). `questions` 4.965→9.259; 0 prompts duplicados; 0 questões em nó com filhos; 2.609 antigas com md5 `735462d2…` idêntico.
- `content_coverage`: enem 4.351, vestibular 5.037, concurso 5.307, total único 9.259, sem_categoria 52.
- `content_category_subjects`: enem 20, vestibular 21, concurso 44 matérias. Prática Rápida com categoria: 1.000 sorteios por categoria, 0 fora da categoria.
- App: `subject_names.dart` (rótulos pt/en/es, ícone e cor por área das 39 matérias; `DynamicSubject` usa o mapa, fallback antigo para chaves desconhecidas).
- Reverter: `python novas_materias.py - reverter` (content_unpromote_batch n001–n009 + apaga os 236 nós; traduções e vínculos saem por cascade). Recusa se houver histórico de usuário nas questões.
