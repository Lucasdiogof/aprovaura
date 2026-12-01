# Google Play: conferência pós-aprovação (01/12/2026)

Leitura no Play Console (conta developers/7231040649358841478, app 4972959530782676385). Nada foi salvo nem enviado.
Resumo: "Requerem atenção" vazio; 10 declarações em "Com medidas tomadas".

| Declaração | Resposta atual (console) | Esperado (GOOGLE_PLAY_DECLARACOES.md) | Ação |
|---|---|---|---|
| Público-alvo e conteúdo (editada 20/10) | Marcadas só 13-15, 16-17, 18+ (Até 5, 6-8, 9-12 desmarcadas) | Decisão do dono: todas as idades | NÃO alterado: marcar 5-, 6-8, 9-12 aciona a Política para Famílias (SDKs Google Sign-In/Apple/Billing, possível exigência de tela neutra de idade, texto de menores na política). Dono deve confirmar o risco e marcar (ou aceitar omitir "até 5 anos") |
| Política de privacidade | https://lucksrei.com/projects/aura/privacy/ | mesma URL (versão legal 2026-12-01 ativada) | OK; confirmar no site que cobre menores |
| Segurança dos dados (editada 01/12) | Enviada em 01/12 | Seção 4 do doc | Não reaberta campo a campo; conferir só "menores/Famílias" se o público mudar |
| Anúncios, ID de publicidade, Classificação de conteúdo, Funcionalidades financeiras, Apps de saúde/governamentais, Detalhes de início de sessão (todas 20/10) | Concluídas | Conforme tabela do doc | Não verificados em detalhe. Classificação IARC e Acesso ao app: reabrir só se público/conta de revisão mudar. Formulário de IA generativa: não listado entre as declarações |
| Exclusão de conta | parte do Data safety | app + URL data-deletion | não verificada |

## Edge-to-edge (Android 15)
Código próprio sem APIs depreciadas (nenhum setStatusBarColor/setNavigationBarColor/SystemChrome; temas sem cores de barras). O aviso vem provavelmente do embedding Flutter/plugins. Correção para a PRÓXIMA versão: `MainActivity.kt` agora chama `enableEdgeToEdge()` (androidx.activity >= 1.8) antes do super.onCreate. Sem build gerado: validar compilação e visual (barras) ao gerar a 1.3.1; se persistir o aviso, ver a lista de APIs depreciadas em Play Console > Qualidade > Android vitals/Pré-lançamento.
