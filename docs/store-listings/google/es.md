# Google Play — es

> **HISTÓRICO (revisado em 01/12/2026; não usar como fonte para a 1.3.1):** ele descreve a 1.3.0 e/ou estados anteriores (por exemplo versão gratuita, IA desligada, teste de 3 dias, "sem cartão" em texto de loja, R$ 190,00, público exclusivamente adulto, ausência de fluxo de responsável e de professor). Fonte atual: `docs/release/v1.3.0/google-play/01_FICHA_DA_LOJA.md` (ficha) e `docs/release/GOOGLE_PLAY_DECLARACOES.md` (declarações 1.3.1). Mantido apenas como registro.

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Fonte: docs/release/FATOS_ETAPA09.md. Contagens verificadas por script. Limite das notas da versão (500) e limites de nome/benefícios da assinatura: [INCERTO — confirmar no Play Console].

## Ficha principal

### Título (28/30 chars)
```text
AprovAura: ENEM y Vestibular
```

### Descrição curta (66/80 chars)
```text
Preguntas, simulacros, repaso de errores y redacción para el ENEM.
```

### Descrição completa (1451/4000 chars)
```text
AprovAura es la app de estudio para quien se prepara para el ENEM, exámenes de ingreso universitario y otras pruebas en Brasil. Preguntas, simulacros, repaso de errores y redacción en un solo flujo de estudio.

QUÉ PUEDES HACER
• Preguntas por materia y por tema, con rutas por asunto y filtro de dificultad
• Simulacros personalizados: elige materias, nivel y número de preguntas
• Repaso de errores y favoritos, para volver a lo que más fallas
• Práctica rápida: una ronda solo con preguntas que aún no respondiste
• Redacción: escribe sobre temas tipo examen, guarda borradores y sigue tus textos
• Aura y niveles: cada acierto da Aura; la mascota Aurudo reacciona a metas diarias, rachas y subidas de nivel
• Temas claro y oscuro; portugués, inglés y español
• Una misma cuenta en el móvil y en la web

SUSCRIPCIÓN PREMIUM
• Prueba de 72 horas sin cobro automático, después de confirmar tu correo (una vez por persona).
• Pasada la prueba, el acceso completo es por suscripción: R$ 19,90 al mes o R$ 189,90 al año (cerca de 20% menos que 12 meses).
• La suscripción se renueva automáticamente hasta que la canceles. El pago se carga a tu cuenta de Google Play. Gestiona o cancela cuando quieras en Play Store > Perfil > Pagos y suscripciones > Suscripciones.

ENLACES
Política de Privacidad: https://lucksrei.com/projects/aura/privacy/
Términos de Uso: https://lucksrei.com/projects/aura/terms/
Soporte: https://lucksrei.com/projects/aura/support/
```

### Notas da versão (150/500 chars)
```text
Mejoras de rendimiento y estabilidad. Práctica rápida con preguntas que no respondiste, recuperación de contraseña en la app y nueva identidad visual.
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
- Preguntas y simulacros completos (32/40 chars)
- Redacción con borradores guardados (34/40 chars)
- Repaso de errores y favoritos (29/40 chars)
- Una cuenta en móvil y web (25/40 chars)

### Descrição do produto (55/80 chars)
```text
Acceso completo a AprovAura, con renovación automática.
```

| Base plan | Preço (BRL) | Período | Texto de apoio |
|---|---|---|---|
| `monthly` | 19,90 | 1 mês, renovação automática | Mensual: R$ 19,90, se renueva cada mes |
| `annual` | 190,00 | 1 ano, renovação automática | Anual: R$ 189,90, se renueva cada año |

O plano anual deve aparecer também como preço total (R$ 189,90/ano) no paywall; link de cancelamento: Play Store > Pagamentos e assinaturas > Assinaturas.
