# Checklist de homologação em produção — AprovAura 1.6.0

Pré-requisito: migrations aplicadas e conferidas (ver `PREFLIGHT_PRODUCAO.md`), com autorização do dono. Contas: uma Premium de teste, uma sem Premium (cofre; nunca em chat). Conteúdo: **só o real, aprovado editorialmente**; nada sintético em produção. Marque cada item com data e quem testou.

## A. Antes de publicar o app (banco e Web)
- [ ] `select count(*)` das tabelas novas = 0 (teoria, trilhas, flashcards) e `questions` inalterado (17.021 + eventuais importações autorizadas).
- [ ] RPCs novas existem; `anon` sem EXECUTE; chamada sem login devolve 401/403.
- [ ] Sem Premium: RPCs de teoria, trilhas e flashcards devolvem 402 `premium_required`; com Premium respondem (vazias).
- [ ] App 1.5.1+18 (publicado) continua funcionando com o banco novo (ver seção B).
- [ ] Web publicada com a 1.6.0 (deploy manual autorizado) carrega, entra e navega.

## B. Compatibilidade com versões anteriores (1.5.1 e anteriores)
- [ ] Login, Praticar, simulado, revisão de erros, redação, perfil e assinatura na versão publicada, após as migrations.
- [ ] Nenhuma função/tabela existente foi alterada pelas migrations (preflight: diferenças só de normalização do dump).
- [ ] Versão antiga não mostra Teoria/Trilhas/Flashcards (não existem nela) e não erra.

## C. Android (aparelho físico e 1 emulador pequeno)
- [ ] Instalar 1.6.0 por cima da anterior: sessão e progresso mantidos.
- [ ] Home, Praticar, Teoria, Trilhas, Flashcards, Histórico, Perfil; temas claro/escuro; fonte grande; PT/EN/ES.
- [ ] Aurudo 2.0 na Home e no fundo do app; app em segundo plano e volta (sem crash).
- [ ] Marcar etapa de trilha: só conclui com o critério real (leitura, prática, cartões, erros pendentes = 0).

## D. iOS (Mac; não validado no PC)
- [ ] Build e instalação; mesmos fluxos de C; Entrar com a Apple; compra/restauração no sandbox.
- [ ] Aurudo em segundo plano sem crash; teclado e área segura.

## E. Web
- [ ] Chrome/Safari/Firefox: login, Teoria (KaTeX), Trilhas, Flashcards, duas abas simultâneas avaliando cartões.
- [ ] IndexedDB indisponível (modo privado de alguns navegadores): erro visível ao avaliar, nenhuma avaliação perdida em silêncio.

## F. Autenticação
- [ ] E-mail/senha, Google, Apple; recuperação de senha; e-mail confirmado; exclusão de conta (dados de teoria/trilhas/flashcards removidos).

## G. Assinaturas
- [ ] Premium ativo libera teoria/trilhas/flashcards; compra e restauração (Play/Apple); conciliação periódica ativa (cron `payments-reconcile`).

## H. Teoria, trilhas, flashcards (com o primeiro conteúdo real aprovado)
- [ ] Ficha abre, lê até o fim, marca estudada só após a leitura; favoritos; fórmulas e referências.
- [ ] Trilha: iniciar, avançar etapas, retomar após fechar o app; histórico de avaliações.
- [ ] Flashcards: sessão, 4 avaliações, agenda de revisão, histórico, ritmo diário; cartões novos aparecem sem reinstalar.
- [ ] Matéria sem conteúdo não mostra aba vazia.

## I. Conteúdo dinâmico (sem novo build)
- [ ] Publicar ficha → aparece (≤ 30 s ao reentrar na matéria; cache de grade até 10 min).
- [ ] Publicar flashcards → hub e sessão mostram os cartões novos.
- [ ] Publicar tradução → ficha abre traduzida; ficha atualizada sem tradução nova → português com aviso (nunca texto antigo).
- [ ] Despublicar ficha/cartão/trilha → some; progresso do usuário preservado.
- [ ] Tópico e questões novas → matéria/tópico aparece na grade de Praticar.

## J. Acesso offline
- [ ] Conteúdo protegido em cache some ao sair da conta e ao perder o acesso; **expiração do grant offline** (precisa chave RSA de produção; só testável aqui) após o prazo.
- [ ] Avaliações feitas offline sincronizam ao voltar a rede; fila não perde eventos; cartão rejeitado aparece no registro de rejeições.

## K. Troca de conta e perda de Premium
- [ ] Sair e entrar com outra conta: nada da conta anterior (progresso, favoritos, cartões, fila) aparece.
- [ ] Expirar o Premium com o app aberto: telas pagas mostram a assinatura; dados do usuário preservados; ao renovar, voltam.
- [ ] Duas contas no mesmo navegador/aparelho: diários separados por dono.

## L. Encerramento
- [ ] Monitorar erros e RPCs (logs) por 24 h; plano de rollback pronto (`supabase/rollbacks/*.down.sql`, não destrutivo: move para `learning_archive`); tabelas só com conteúdo real.
