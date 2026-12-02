# Notas da versão — AprovAura 1.3.0 (build 12)

> **SUBSTITUÍDO PARCIALMENTE (01/12/2026):** decisão do dono: a 1.3.0 (1.3.0+12) é COMERCIAL completa (Premium mensal/anual, teste 72 h, redação por IA sem limite diário, parceiros, login social, e-mail confirmado), para TODAS as idades (decisão definitiva do dono, 01/12: sem restrição 18+, sem CAPTCHA; classificação etária indicativa não é exigência de maioridade) e foco Google Play. As passagens abaixo sobre "versão gratuita", "modelo desligado" e "IA desligada" estão **abandonadas**, assim como qualquer menção a público exclusivamente adulto/18+ ou a "13+" como piso; o histórico foi mantido. Fonte atual: `docs/release/v1.3.0/google-play/` (01 a 10).

> Curtas e honestas. Não prometem IA de redação nem cobrança ativa (Premium desligado por flag remota; correção por IA desativada). Limites: Google Play 500 caracteres por idioma; Apple "Novidades" 4000. Contagens por script.
> Versão de referência: `pubspec.yaml` 1.3.0+12 (Play em produção: versionCode 11 = 1.2.0; 12 > 11). Conferido no Git: login Google/Apple, cadastro social, objetivos ENEM/Vestibulares/Concursos com as 82 matérias e o filtro por objetivo em simulados/revisão/favoritos entraram DEPOIS do commit `508dfbb` (1.2.0+11); por isso aparecem como novidades.
> Modelo comercial: a 1.3.0 é **gratuita** nas lojas (sem paywall, sem compra). As notas não citam Premium, preço nem teste.
> Notas para revisores: ver INSTRUCOES_REVISORES.md.


## Português (pt-BR)

**Google Play** (297/500)
```text
Novidades: login com Google ou Apple, senha opcional, recuperação de senha e exclusão de conta no app. Onboarding com objetivos ENEM, Vestibulares e Concursos, mais matérias e questões, simulados, revisão de erros, favoritos e progresso por objetivo. Nova identidade visual e temas claro e escuro.
```

**App Store** (291/4000)
```text
Entre com Google ou Apple, senha opcional, recuperação de senha e exclusão de conta no app. Novo onboarding com objetivos ENEM, Vestibulares e Concursos, mais matérias e questões, simulados, revisão de erros, favoritos e progresso por objetivo. Nova identidade visual e temas claro e escuro.
```


## English (en-US)

**Google Play** (301/500)
```text
What is new: sign in with Google or Apple, optional password, password recovery and account deletion in the app. Onboarding with ENEM, Vestibulares and Concursos goals, more subjects and questions, mock exams, mistake review, favorites and progress by goal. New visual identity, light and dark themes.
```

**App Store** (295/4000)
```text
Sign in with Google or Apple, optional password, password recovery and account deletion in the app. New onboarding with ENEM, Vestibulares and Concursos goals, more subjects and questions, mock exams, mistake review, favorites and progress by goal. New visual identity and light and dark themes.
```


## Español (es-MX / es-ES)

**Google Play** (314/500)
```text
Novedades: entra con Google o Apple, contraseña opcional, recuperación de contraseña y eliminación de cuenta en la app. Onboarding con objetivos ENEM, Vestibulares y Concursos, más materias y preguntas, simulacros, repaso de errores, favoritos y progreso por objetivo. Nueva identidad visual, temas claro y oscuro.
```

**App Store** (310/4000)
```text
Entra con Google o Apple, contraseña opcional, recuperación de contraseña y eliminación de cuenta en la app. Nuevo onboarding con objetivos ENEM, Vestibulares y Concursos, más materias y preguntas, simulacros, repaso de errores, favoritos y progreso por objetivo. Nueva identidad visual y temas claro y oscuro.
```


## Versão curta (opcional)
- PT: Login com Google/Apple, senha opcional, objetivos ENEM/Vestibulares/Concursos, mais matérias e questões e nova identidade visual.
- EN: Google/Apple sign-in, optional password, ENEM/Vestibulares/Concursos goals, more subjects and questions, and a new look.
- ES: Acceso con Google/Apple, contraseña opcional, objetivos ENEM/Vestibulares/Concursos, más materias y preguntas y nueva identidad visual.

## Changelog interno (não publicar)
Versão 1.3.0+12 (30/11/2026). Login Google/Apple e cadastro tradicional/social ("Complete seu cadastro"); senha opcional, criar/alterar, recuperação; exclusão de conta no app (revoga token Apple); onboarding; indicação de professor no cadastro ou depois (Minha conta); objetivos ENEM/Vestibulares/Concursos; matérias e questões ampliadas; ordenação por estudo; simulados, revisão de erros, favoritos, progresso por objetivo; e-mails personalizados e notificações de segurança; tema claro/escuro; PT/EN/ES; nova identidade visual; Premium (Play Billing, StoreKit, Pix web) presente mas desligado (`enforcement_enabled=false`, provedores de produção desligados; nenhuma assinatura anexada na Apple); correção de redação por IA desativada (nenhum texto vai a provedor de IA); cabeçalho `x-aura-client` em todas as chamadas REST (política de apps antigos, migration `20261226000100`); acervo em 30/11/2026: 10.630 questões servidas (10.660 no banco) em 82/82 matérias (números mudam com as rodadas de conteúdo).
As notas públicas só citam o que foi confirmado no código/documentos lidos. **Atenção:** usar o AAB gerado depois do commit `98079ca` (ver RELEASE_CANDIDATO §2); a cópia de 18:39 não envia `x-aura-client`.
