# Verificação de marca do Google (OAuth) — AprovaAura (30/11/2026)

Objetivo: a tela de login do Google mostrar "AprovaAura" (e não o domínio técnico do Supabase). Escopos pedidos: apenas `openid`, `email`, `profile` (não sensíveis; a verificação de marca não exige revisão de escopos sensíveis).
Páginas: https://lucksrei.com/projects/aura/ · /privacy/ · /terms/ (prontas; falta publicar, ver `EXIGENCIAS_E_DECISOES.md` §Pendências).

## Feito por nós (sem console)
- [x] Logotipo 120x120 PNG a partir do ícone do app: `docs/legal/assets/aprovaaura-google-logo-120x120.png` (15 KB; limite do Google: PNG/JPG até 1 MB, quadrado, entre 120x120 e 1000x1000).
- [x] Páginas inicial, privacidade e termos em PT/EN/ES, mesmo nome "AprovaAura" da tela de consentimento, com contato marketing@lucksrei.com e link de exclusão de dados; links internos validados em servidor local.
- [x] Gerador + publicação em um comando: `python tool/legal/publish_site.py --address "<endereço>" [--push]`.
- [ ] Após publicar: conferir que a home exibe o nome, o link para a política e que /privacy/ cita Google como provedor de login (cita, item 2.1 e 4).

## Exige ação do dono no console (nós não temos/devemos usar a conta)
1. **Search Console** (https://search.google.com/search-console): adicionar a propriedade `lucksrei.com` por **domínio** e verificar por registro TXT no DNS (Cloudflare > DNS > adicionar o TXT informado). A conta Google do Search Console deve ser **proprietária ou editora** do projeto Cloud (requisito do Google).
2. **Google Cloud Console > Google Auth Platform > Branding** (projeto do OAuth do app):
   - Nome do app: `AprovaAura`
   - E-mail de suporte: marketing@lucksrei.com; logotipo: o PNG acima.
   - Página inicial: https://lucksrei.com/projects/aura/
   - Política de privacidade: https://lucksrei.com/projects/aura/privacy/
   - Termos de serviço: https://lucksrei.com/projects/aura/terms/
   - **Domínios autorizados**: `lucksrei.com` e o domínio do Supabase do projeto (`cesuqfgrtcitatxvokez.supabase.co` conforme registrado na documentação do projeto; confirmar em Supabase > Project Settings > API, e usar o domínio de nível superior que o console aceitar, `supabase.co`).
   - E-mail de contato do desenvolvedor: marketing@lucksrei.com.
3. **Público**: tipo de usuário **Externo**; status de publicação **Em produção** (se estiver em "Testando", só usuários de teste entram e a marca não é exibida).
4. **Data Access (escopos)**: manter só `openid`, `.../auth/userinfo.email`, `.../auth/userinfo.profile`.
5. Clicar em **Verificar marca** (Verify branding) e responder ao e-mail do Google, se pedirem. Prazo típico: alguns dias úteis.
6. **Supabase > Authentication > Providers > Google**: o Client ID/Secret devem ser os do mesmo projeto Cloud verificado. As URIs de redirecionamento autorizadas continuam apontando ao domínio do Supabase (isso é normal); o nome exibido passa a ser o da marca verificada. Para o domínio técnico sumir de vez, só com **domínio próprio no Supabase (Custom Domain, recurso pago, add-on)**: não contratamos; é opção futura.

## Observações
- A verificação de marca confere que o domínio da política/termos é seu (Search Console) e que a página inicial descreve o app e liga à política. Por isso não pode haver placeholder nas páginas: por essa razão o endereço do controlador é o único bloqueio de publicação.
- Não foi feito nada no console (exige login do dono; não guardamos senha). Credenciais: nenhuma lida do cofre.
