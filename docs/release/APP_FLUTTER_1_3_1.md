> **HISTÓRICO / OBSOLETO** — fluxo de idade e responsável removido na 1.3.1 (ver SIMPLIFICACAO_1_3_1.md). Não implementar.

# App Flutter 1.3.1: compartilhamento acadêmico, IA para idade/menor e denúncias admin

Branch `feat/1.3.1-flutter` (sobre `feat/1.3.1`). Nada publicado.

## 1. Acompanhamento pelo professor (Minha conta)
`lib/features/partners/` (domínio `study_sharing.dart`, repositório, `StudySharingCubit`, `StudySharingSection`). O vínculo/seleção do professor continua no cartão "Professor" (`TeacherAccountSection`); o cartão de acompanhamento só aparece com professor vinculado.
Etapas (`SharingPhase`), derivadas de `get_my_sharing_authorization` + último pedido (`get_my_age_status`):
- precisa de autorização (adulto: diálogo que explica o que é compartilhado; menor: "Pedir ao responsável", mesmo pedido da conta);
- **pendente** (e-mail mascarado, reenviar); **vencido** (pedir de novo); **revogado** (a autorização do responsável existiu e não vale mais: pedir de novo);
- **autorizado e desligado** (o aluno liga) e **ativo** (o aluno desliga = revoga o próprio consentimento).
"O que é compartilhado" explica: nome e estatísticas de estudo; desligado, só status de assinatura; e que são **três coisas separadas** (autorização de uso, autorização do responsável para compartilhar, consentimento do aluno). O menor nunca autoriza sozinho.
Observação: "revogado" é inferido no cliente (pedido `granted` mas compartilhamento não elegível); o servidor não expõe um estado "revogado" explícito. Se o backend passar a expor, trocar a derivação em `SharingView.derive`.

## 2. IA: idade desconhecida / menor sem autorização
A recusa `not_allowed` da edge `evaluate-essay` (antes de cota e envio) agora mostra `EssayAiAccessNote` na tela da redação enviada: texto claro ("sua redação está salva e nenhuma correção foi consumida") e atalho: **informar data de nascimento** (tela de idade aberta fora do gate, `showBirthDatePage`; ao salvar, o app pede a correção de novo) ou **pedir autorização ao responsável** (`showGuardianRequestSheet` com texto próprio da IA). Pendente: só aviso. Sem dado de idade ou adulto: aviso neutro de antes. A redação e a cota não mudam. A denúncia de correção (`essay_report_correction.dart`) já existia e tem testes próprios.
Observação: o servidor atual (`essay_ai_allowed_for_user`) ainda permite idade desconhecida em conta legada; o app só reage ao que o servidor recusar. A mudança "desconhecida não libera IA" é do backend.

## 3. Denúncias de correção por IA (admin)
Portal admin, rota `/partners/essay-reports` (menu "Denúncias da IA"; as RPCs validam admin no banco). Lista com filtro (abertas, em análise, tratadas, descartadas, todas), motivo, texto do aluno (sem a redação), provedor/modelo/nota/versão do prompt; ações: em análise, **marcar como tratada**, descartar, com nota opcional.
Contrato usado em `PortalApi`: `admin_list_essay_correction_reports(p_status, p_limit)` e `admin_resolve_essay_correction_report(p_id, p_status, p_note)`. **Atenção**: a migration `20270102000100` de `feat/1.3.1` ainda define `admin_update_essay_correction_report(p_id, p_status, p_resolution)`; o backend precisa criar `admin_resolve_essay_correction_report` (ou ajustar `resolveEssayCorrectionReport` em `portal_api.dart` para o nome/parâmetro final). Colunas lidas: `id, created_at, status, reason, details, provider, model, prompt_version, total_score, resolution`. Testes usam fakes de `PortalApi`.

## 4. Age Signals
Ver `AGE_SIGNALS.md`.
