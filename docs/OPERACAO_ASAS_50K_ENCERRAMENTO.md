# Operação Asas de Águia 50K — encerramento (27/12/2026)

## Estado real da produção (Supabase `cesuqfgrtcitatxvokez`)
- Questões servíveis: **58.517** (brutas 58.976). Meta 50.000: 117,0%; reserva 55.000: 106,4%.
- Por categoria (servíveis): concurso 48.155 · vestibular 10.266 · ENEM 5.883 · ENADE 2.763 (uma questão pode estar em mais de uma categoria).
- Alternativas: 4 = 21.178 · 5 = 37.340 (5 alternativas só chegam a apps com `x-aura-options-max: 5`).
- 120/120 disciplinas com questões; ≥100: 120 · ≥120: 119 (99,2%) · ≥150: 107 (89,2%). Mínimo 103 (Direito Agrário).
- Integridade (verificação F16/F18): sem categorias órfãs, opções/gabarito válidos, `catalog_stats_health` sem erro, 120 disciplinas, ENADE não vaza para outras categorias. Sem duplicata exata; 2 grupos "iguais" na checagem aproximada são falsos positivos (a−b/a+b, AA/aa). Uma duplicata real criada na F18 foi removida.
- Sem proveniência: 2.589 questões legadas (conhecidas, fora do acervo auditado).

## Compatibilidade app 1.9.0+29 × banco
37/37 testes autenticados (F17) com JWT real; 270 testes de Flutter direcionados (catálogo, ENADE, simulado, questões, disciplinas) passando; `flutter analyze` sem erros. Android 1.9.0 (29) publicado na Play (leitura da API: produção `completed`); App Store ainda mostra 1.8.0 na consulta pública.

## Migrations
11 registradas em `schema_migrations`; as demais foram aplicadas por SQL direto sem registro. As 3 "parciais" do diagnóstico F17 são falsos positivos: `content_classification` teve a política substituída por `question_categories_premium_read` (content_gate); `content_gate` tem um objeto de formato dinâmico; as funções de `guardian_consent` foram removidas de propósito por `20270101000200_guardian_unify` (o banco usa `guardian_*` unificado). Nada foi reaplicado.

## Pendências
Traduções EN/ES das questões · 61 do IFES sem URL oficial de gabarito e 32 do MPES sem dificuldade (retidas) · 11 retidas e 50 bloqueadas do Web F15 · Direito Agrário a 17 de 120 · 2.589 sem proveniência · registro das migrations antigas (opcional) · permissão da conta de serviço da Play para publicar (hoje só leitura) · confirmar aprovação do iOS 1.9.0.
