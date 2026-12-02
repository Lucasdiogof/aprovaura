# Google Play — pt-BR

> **HISTÓRICO (revisado em 01/12/2026; não usar como fonte para a 1.3.1):** ele descreve a 1.3.0 e/ou estados anteriores (por exemplo versão gratuita, IA desligada, teste de 3 dias, "sem cartão" em texto de loja, R$ 190,00, público exclusivamente adulto, ausência de fluxo de responsável e de professor). Fonte atual: `docs/release/v1.3.0/google-play/01_FICHA_DA_LOJA.md` (ficha) e `docs/release/GOOGLE_PLAY_DECLARACOES.md` (declarações 1.3.1). Mantido apenas como registro.

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Fonte: docs/release/FATOS_ETAPA09.md. Contagens verificadas por script. Limite das notas da versão (500) e limites de nome/benefícios da assinatura: [INCERTO — confirmar no Play Console].

## Ficha principal

### Título (28/30 chars)
```text
AprovAura: ENEM e Vestibular
```

### Descrição curta (75/80 chars)
```text
Questões, simulados, revisão de erros e redação para o ENEM e vestibulares.
```

### Descrição completa (1424/4000 chars)
```text
AprovAura é o app de estudos para quem se prepara para o ENEM, vestibulares e outras provas no Brasil. Questões, simulados, revisão de erros e redação num só fluxo de estudo.

O QUE VOCÊ FAZ NO APP
• Questões por matéria e por tópico, com trilhas por assunto e filtro de dificuldade
• Simulados personalizados: escolha matérias, nível e número de questões
• Revisão de erros e favoritos, para voltar ao que você mais erra
• Prática rápida: uma rodada só com questões que você ainda não respondeu
• Redação: escreva sobre temas de proposta, salve rascunhos e acompanhe seus textos
• Aura e níveis: cada acerto rende Aura; o mascote Aurudo reage a metas diárias, sequências e subidas de nível
• Temas claro e escuro; português, inglês e espanhol
• Mesma conta no celular e na web

ASSINATURA PREMIUM
• Teste de 72 horas sem cobrança automática, após confirmar seu e-mail (uma vez por pessoa).
• Depois do teste, o acesso completo é por assinatura: R$ 19,90 por mês ou R$ 189,90 por ano (cerca de 20% de economia sobre 12 meses).
• A assinatura renova automaticamente até ser cancelada. O pagamento é cobrado na sua conta do Google Play. Gerencie ou cancele a qualquer momento em Play Store > Perfil > Pagamentos e assinaturas > Assinaturas.

LINKS
Política de Privacidade: https://lucksrei.com/projects/aura/privacy/
Termos de Uso: https://lucksrei.com/projects/aura/terms/
Suporte: https://lucksrei.com/projects/aura/support/
```

### Notas da versão (153/500 chars)
```text
Melhorias de desempenho e estabilidade. Prática rápida com questões que você ainda não respondeu, recuperação de senha pelo app e nova identidade visual.
```

## Assinatura

- Produto de assinatura (ID do catálogo semeado em `supabase/migrations/20261129000100_payment_integrations.sql`; confirmar no Play Console): `aprovaura_premium`, com dois base plans: `monthly` e `annual`.
- Os dois base plans: renovação automática (auto-renewing), moeda BRL.
- **Não criar oferta nem SKU chamado "free trial".** O teste de 72h é do próprio app (sem cobrança automática, sem cobrança automática) e NÃO é oferta da loja.

### Nome do produto (17/55 chars)
```text
AprovAura Premium
```

Benefícios (limite por item [INCERTO — confirmar no Play Console]; mantidos em 40 caracteres ou menos):
- Questões e simulados, todas as matérias (39/40 chars)
- Redação com rascunhos salvos (28/40 chars)
- Revisão de erros e favoritos (28/40 chars)
- Mesma conta no celular e na web (31/40 chars)

### Descrição do produto (55/80 chars)
```text
Acesso completo ao AprovAura, com renovação automática.
```

| Base plan | Preço (BRL) | Período | Texto de apoio |
|---|---|---|---|
| `monthly` | 19,90 | 1 mês, renovação automática | Mensal: R$ 19,90, renova todo mês |
| `annual` | 190,00 | 1 ano, renovação automática | Anual: R$ 189,90, renova todo ano |

O plano anual deve aparecer também como preço total (R$ 189,90/ano) no paywall; link de cancelamento: Play Store > Pagamentos e assinaturas > Assinaturas.
