# Resultado G1 — Administração / Contabilidade / Economia (R2, R3, R4 e R0 reaberto pelo R5)

Data: 2026-12-10. Brief: `tool/content/learning/recuperacao/BRIEF_AREA.md`. Execução por 7 agentes de matéria (um escritor por arquivo), coordenada pelo agente G1. O seed e o banco não foram tocados, nada foi publicado e não houve commit. `build_recovered_seed.py` não foi rodado. Nenhuma ficha está como `aprovada`: **a revisão por IA não equivale a revisão humana**, e isso está registrado em `revisao.pendencias` de cada JSON.

Arquivos: `tool/content/learning/recuperacao/{R0,R2,R3,R4}/<source_id>.json` + `.md` (54 registros; 53 com corpo e 1 fundido). Propostas: seções "G1" em `recuperacao/R2/_propostas.md`, `R3/_propostas.md` e `R4/_propostas.md`.

Validação: `python recuperacao/validate_rec.py R5 R0 R2 R3 R4` deu **0 erros** em 177 registros. Houve 2 avisos, nenhum de ficha do G1 (`L1-teo-007` e `dir_internacional_publico-T03`). Todas as contas dos exemplos foram recalculadas em Python.

## 1. Números

| lote | fichas | palavras antes → depois | estado final |
|---|---:|---:|---|
| R0 (reabertas pelo R5) | 5 | 1.504 → 4.044 | 5 `revisao_humana_pendente` |
| R2 | 15 | 7.589 → 8.121 | 12 `revisada_ia`, 3 `revisao_humana_pendente` (normativas) |
| R3 | 15 | 1.107 → 10.599 | 9 `revisada_ia`, 5 `revisao_humana_pendente`, 1 `aposentada` (fundida) |
| R4 | 19 | 4.823 → 15.847 | 19 `revisao_humana_pendente` |
| **total** | **54** | **15.023 → 38.611** | 21 `revisada_ia`, 32 `revisao_humana_pendente`, 1 aposentada |

- O "antes" das fichas que foram alvo do R5 usa a contagem do CSV (pré-R5). Contra a versão do R5, por exemplo, gestao_projetos-T02 vai de 653 → 796.
- **Referências** (53 fichas com corpo): **133 verificadas, 40 parciais, 1 não verificada** (TCU NAT, em auditoria-T03: o endereço deu 404). Nenhuma ficha ficou com referência só de banca ou sem referência.
- **Ações:** 43 `recuperar`, 10 `reclassificar` (mudança de kind ou título) e 1 `fundir`.

## 2. Lista por ficha

Colunas `v/p/n` = referências verificadas / parciais / não verificadas.

| lote | matéria | ficha | ação | palavras | v/p/n | estado | perfil revisor |
|---|---|---|---|---|---|---|---|
| R0 | gestao_pessoas | L6-0006-gestao_pessoas-teoria-T01 | recuperar | 225→789 | 0/2/0 | rhp | adm |
| R0 | gestao_pessoas | L6-0006-gestao_pessoas-teoria-T02 | recuperar | 200→709 | 1/1/0 | rhp | adm |
| R0 | gestao_pessoas | L6-0006-gestao_pessoas-teoria-T03 | reclassificar (título) | 222→806 | 3/1/0 | rhp | adm |
| R0 | gestao_projetos | L6-0006-gestao_projetos-teoria-T01 | recuperar | 382→944 | 2/1/0 | rhp | adm |
| R0 | gestao_projetos | L6-0006-gestao_projetos-teoria-T02 | recuperar | 475→796 | 2/0/0 | rhp | adm |
| R2 | economia | L2-estat_econ-teo-03 | recuperar | 251→788 | 2/1/0 | ria | economia |
| R2 | economia | L6-T-economia-compl-01 | recuperar | 551→532 | 1/1/0 | ria | economia |
| R2 | economia | L6-T-economia-compl-02 | recuperar | 598→576 | 2/1/0 | ria | economia |
| R2 | economia | L6-T-economia-compl-03 | recuperar | 461→367 | 4/1/0 | rhp (normativa) | economia + normativo |
| R2 | economia | L6-T-economia-compl-04 | recuperar | 404→352 | 2/0/0 | ria | economia |
| R2 | economia | L6-T-economia-compl-05 | recuperar | 564→467 | 2/0/0 | ria | economia |
| R2 | economia | L6-T-economia-compl-06 | recuperar | 460→566 | 1/1/0 | ria | economia |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-01 | recuperar | 667→625 | 2/1/0 | ria | finanças |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-02 | recuperar | 598→605 | 3/0/0 | ria | finanças |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-03 | recuperar | 669→291 | 2/0/0 | ria | finanças |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-04 | recuperar | 660→430 | 4/0/0 | rhp (normativa) | jurídico |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-05 | recuperar | 642→585 | 2/1/0 | ria | finanças |
| R2 | educacao_financeira | L6-T-educacao_financeira-compl-06 | recuperar | 590→383 | 4/1/0 | rhp (normativa) | jurídico |
| R2 | logistica | L5-0005-logistica-teoria-T01 | recuperar | 244→841 | 2/3/0 | ria | adm/logística |
| R2 | logistica | L5-0005-logistica-teoria-T03 | recuperar | 230→713 | 2/1/0 | ria | adm/logística |
| R3 | adm_materiais | L5-0005-adm_materiais-prod-T01 | recuperar | 71→720 | 2/0/0 | ria | adm/logística |
| R3 | adm_materiais | L5-0005-adm_materiais-prod-T02 | recuperar | 71→636 | 2/0/0 | ria | adm/logística |
| R3 | adm_materiais | L5-0005-adm_materiais-prod-T03 | recuperar | 68→741 | 3/0/0 | rhp (Lei 14.133) | adm + jurídico |
| R3 | adm_publica | L6-T-adm_publica-compl-04 | reclassificar (resumo→ficha) | 83→878 | 2/0/0 | rhp | jurídico |
| R3 | contabilidade_custos | L5-0005-contabilidade_custos-prod-T01 | recuperar | 81→954 | 2/1/0 | ria | contábil |
| R3 | contabilidade_custos | L5-0005-contabilidade_custos-prod-T02 | recuperar | 62→743 | 2/1/0 | rhp (CPC 16) | contábil |
| R3 | contabilidade_custos | L5-0005-contabilidade_custos-prod-T03 | recuperar | 79→583 | 2/0/0 | ria | contábil |
| R3 | gestao_pessoas | L6-T-gestao_pessoas-compl-02 | reclassificar (→ficha) | 111→768 | 0/2/0 | ria | adm |
| R3 | gestao_pessoas | L6-T-gestao_pessoas-compl-05 | reclassificar (→ficha) | 84→763 | 1/1/0 | ria | adm |
| R3 | gestao_processos_qualidade | L5-0005-gestao_processos_qualidade-prod-T01 | reclassificar (título) | 65→796 | 2/1/0 | ria | adm |
| R3 | gestao_processos_qualidade | L5-0005-gestao_processos_qualidade-prod-T02 | reclassificar (título) | 47→772 | 1/3/0 | ria | adm |
| R3 | gestao_processos_qualidade | L5-0005-gestao_processos_qualidade-prod-T03 | recuperar | 46→623 | 2/1/0 | ria | adm |
| R3 | gestao_projetos | L6-T-gestao_projetos-compl-04 | reclassificar (resumo→ficha) | 64→781 | 2/1/0 | ria | adm |
| R3 | governanca_controle | L6-T-governanca_controle-compl-03 | reclassificar (resumo→ficha) | 85→841 | 2/0/0 | rhp | jurídico + adm |
| R3 | governanca_controle | L6-T-governanca_controle-compl-06 | fundir → compl-03 ("Erros comuns") | 90→0 | – | aposentada | – |
| R4 | adm_publica | L6-0006-adm_publica-teoria-T01 | recuperar | 275→937 | 3/1/0 | rhp | jurídico |
| R4 | adm_publica | L6-0006-adm_publica-teoria-T02 | recuperar | 293→925 | 5/1/0 | rhp | jurídico |
| R4 | adm_publica | L6-0006-adm_publica-teoria-T03 | recuperar | 224→817 | 4/0/0 | rhp | jurídico |
| R4 | afo | L2-contab_afo-teo-03 | recuperar | 276→775 | 2/1/0 | rhp | jurídico/contábil |
| R4 | arquivologia | L2-adm_arq-teo-02 | recuperar | 190→888 | 4/1/0 | rhp | jurídico |
| R4 | auditoria | L5-0005-auditoria-teoria-T01 | recuperar | 329→869 | 4/0/0 | rhp | contábil-auditoria |
| R4 | auditoria | L5-0005-auditoria-teoria-T02 | recuperar | 254→781 | 2/1/0 | rhp | contábil-auditoria |
| R4 | auditoria | L5-0005-auditoria-teoria-T03 | recuperar | 266→903 | 4/1/1 | rhp | contábil-auditoria |
| R4 | conhecimentos_bancarios | L5-0005-conhecimentos_bancarios-teoria-T01 | recuperar | 182→785 | 5/2/0 | rhp | jurídico (bancário) |
| R4 | conhecimentos_bancarios | L5-0005-conhecimentos_bancarios-teoria-T02 | recuperar | 151→748 | 3/0/0 | rhp | jurídico (bancário) |
| R4 | conhecimentos_bancarios | L5-0005-conhecimentos_bancarios-teoria-T03 | recuperar | 202→650 | 5/0/0 | rhp | jurídico (PLD) |
| R4 | contabilidade_publica | L2-contab_afo-teo-02 | reclassificar (título) | 226→766 | 1/1/0 | rhp | jurídico/contábil |
| R4 | economia | L6-0006-economia-teoria-T03 | recuperar | 298→931 | 6/0/0 | rhp | economia + normativo |
| R4 | educacao_financeira | L6-0006-educacao_financeira-teoria-T02 | recuperar | 259→666 | 4/0/0 | rhp | adm/finanças + jurídico |
| R4 | etica_servico_publico | L2-adm_arq-teo-03 | recuperar | 237→1014 | 3/0/0 | rhp | jurídico |
| R4 | gestao_projetos | L6-0006-gestao_projetos-teoria-T03 | recuperar | 394→857 | 2/1/0 | rhp | adm |
| R4 | governanca_controle | L6-0006-governanca_controle-teoria-T01 | recuperar | 264→779 | 2/0/0 | rhp | jurídico |
| R4 | governanca_controle | L6-0006-governanca_controle-teoria-T02 | recuperar | 255→909 | 4/1/0 | rhp | jurídico + auditoria |
| R4 | governanca_controle | L6-0006-governanca_controle-teoria-T03 | recuperar | 248→847 | 2/1/0 | rhp | jurídico |

Legenda: ria = `revisada_ia`, rhp = `revisao_humana_pendente`.

- **Etapas:** R2 e R3 estão em `ia_rodada_1`; R0 e R4 em `ia_rodada_2`.
- **Alvos do R5:** os 13 alvos do R5 copiam `procedencia.fundidas` do R5.
- **Vigência:** as normativas têm `expires_at` 2027-12-10 e `expiry_policy` "norma". Valores voláteis (FGC, tetos do INSS, PGBL) foram omitidos de propósito, ficando só a regra.

## 3. Erros de conteúdo achados e corrigidos

**Gestão, processos e projetos**
- **gestao_pessoas-T03:** o título cobria só motivação, mas o nó é "Comportamento organizacional e clima". O título foi ampliado e entraram as camadas de cultura de Schein e a pesquisa de clima. Isso resolve a pendência do R5.
- **gestao_pessoas-T01/T02:** faltavam métodos de avaliação e de treinamento; foram acrescentados.
- **gestao_projetos-compl-04:** faltava a resposta "escalar" do PMBOK 6, e as reservas de contingência e gerencial não estavam situadas; ambas foram corrigidas. A seção de qualidade foi escrita do zero, porque o nó é "Riscos e qualidade".

**Governança e administração pública**
- **governanca_controle-compl-03:** a "equidade" é princípio do IBGC. Foi trocada pela lista do art. 3º do Decreto 9.203/2017.
- **governanca_controle-T02:** o IIA publicou nova declaração do Modelo das Três Linhas em 8/7/2026, e a referência e o texto foram atualizados.
- **governanca_controle-T01:** CF arts. 70, 71 e 74 conferidos no Planalto, o que resolve a pendência do R5.
- **governanca_controle-T03:** o guia da CGU tinha sido marcado como verificado só pela existência do PDF; foi rebaixado para parcial.
- **adm_publica-T01 a T03:**
  - CF arts. 37 §§3º e 8º, 5º XXXIII, 70, 71 e 74, que o R5 deixara não verificados, agora estão conferidos.
  - A cessão de servidores às OS está no art. 14 da Lei 9.637, não no art. 12.
  - A agência executiva passou a ter base legal (Lei 9.649/1998, arts. 51 e 52).
  - Entraram os prazos da LAI e da Lei 13.460.
  - A seção de governo digital saiu da T03 e foi para a ficha do nó próprio (compl-04).
- **Arquivologia (teo-02):**
  - Os arts. 22 a 24 da Lei 8.159 foram revogados pela LAI.
  - O Decreto 4.073/2002 foi revogado em parte pelos Decretos 10.148/2019 e 12.599/2025.
  - A eliminação de documentos segue a Resolução CONARQ 40/2014, com a redação da Resolução 44/2020.
- **Ética (teo-03):**
  - As exceções do item VII foram corrigidas.
  - Registrado que o Decreto 6.029/2007 revogou itens do Código.
  - A censura ética foi separada das penalidades disciplinares do art. 127 da Lei 8.112.

**Economia e finanças**
- **economia-compl-03:** descrevia o regime de metas antigo. Agora traz a meta contínua (Decreto 12.079/2024 e Res. CMN 5.141/2024) e a LC 200/2023.
- **economia-T03:** a referência tinha meta-texto ("conferir ... antes de aprovar"). Entraram também a regra de descumprimento da meta, a autonomia do BCB (LC 179/2021), o lado fiscal e exemplos.
- **economia-compl-04:** saiu o limiar de concentração do HHI, que não tinha fonte verificada.
- **educacao_financeira-T02:**
  - A Res. CMN 3.517/2007 (CET) está revogada; a base passou a ser a Res. CMN 4.881/2020.
  - CDC arts. 52 e 54-A e art. 104-A (Lei 14.181/2021) conferidos.
  - Entrou um exemplo de parcelas fixas (sistema Price).
- **educacao_financeira-compl-06:** entrou o teto do rotativo (Lei 14.690/2023, art. 28).
- **conhecimentos_bancarios-T01:**
  - A finalidade do CMN está no art. 2º da Lei 4.595, não no art. 3º.
  - Os incisos I a III do art. 3º e o art. 6º foram revogados pela LC 179.
  - A composição atual do CMN é a da Lei 9.069/1995, art. 8º, com a redação da Lei 14.600/2023.
- **conhecimentos_bancarios-T03:**
  - A vedação de dar ciência vale para qualquer pessoa (redação de 2012, art. 11, II), não só para o cliente.
  - Entraram a Lei 13.974/2020 (Coaf) e a Circular BCB 3.978/2020 consolidada.
- **conhecimentos_bancarios-T02:** entraram a Lei 12.865/2013 (instituições de pagamento) e a Res. CMN 3.919/2010 (tarifas).

**Contabilidade, auditoria e AFO**
- **auditoria-T01:** os riscos inerente e de controle são avaliados separadamente, conforme a NBC TA 315 (R2).
- **auditoria-T02:** saiu a afirmação, sem base nas normas lidas, de que os papéis de trabalho pertencem ao auditor. Entraram os prazos da NBC TA 230.
- **auditoria-T03:**
  - Saiu a frase com "conferir".
  - Uso inapropriado da base de continuidade leva a opinião adversa.
  - Entrou a NBC TA 570 (R1), vigente a partir de 2027.
- **afo-03:**
  - Faltava deduzir os créditos extraordinários do excesso de arrecadação (art. 43 §4º).
  - Na União o crédito extraordinário é aberto por medida provisória (CF art. 167 §3º c/c art. 62).
- **afo-02:** o nó é receita e despesa, mas o texto só tratava de despesa. A receita foi acrescentada e o título mudou.
- **custos-T02:** a regra "variação de estoque × custo fixo unitário" só vale com custo fixo unitário constante. Entraram a fórmula geral e a ociosidade, conforme o CPC 16.

**Outras**
- **logistica-T03:** aplicada a ressalva do parecer. Com mais CDs cai o custo de distribuição, mas sobem os de transferência, estoque e instalações.
- **adm_materiais-T03:** "norma de cada ente" virou Lei 14.133/2021 e Lei 4.320/1964.
- **Forma (todas):**
  - Fórmulas em texto plano foram para LaTeX.
  - Saíram as seções "Progressão", "Conexões" e "Comparações".
  - Referências só de banca foram trocadas.
  - Nenhuma conta antiga estava errada.

## 4. Pendências para o revisor humano

**Por perfil**
- **Jurídico (21 fichas):** governança T01 a T03 e compl-03; adm_publica T01 a T03 e compl-04; arquivologia; ética; AFO-02/03; bancários T01 a T03; educação financeira compl-04/06 e T02; adm_materiais-T03.
- **Contábil-auditoria:** custos T01 a T03; auditoria T01 a T03; governança-T02.
- **Adm/economia/finanças:** as demais.

**Fontes a conferir**
- Plano Diretor de 1995 no original (parcial: TLS inválido na Biblioteca da Presidência e login na USP).
- Itens 12, 13 e 16 do CPC 16 (R1) no PDF oficial.
- MCASP 11ª ed.: etapas da receita e da despesa.
- NBC TA 530 e 701; TCU NAT (não verificada).
- Vigência da Res. CMN 4.881/2020.
- Aplicação prática do teto da Lei 14.690/2023, art. 28.
- Alteração da LC 200 pela LC 239/2026, que não foi detalhada.
- Texto em português da Res. CMN 5.141 no DOU.

**Livros conferidos só por catálogo (ISBN/edição), sem capítulo:** PMBOK 6/8, Chiavenato, Dutra, Robbins, Campos, Juran, BPM CBOK, Mankiw, Giambiagi, Chopra, Bowersox. O site da OMG (BPMN) e o do PMI bloqueiam leitura automatizada.

**Decisões em aberto**
- **Escopo:** RIR/2018 na custos-T02? Lei 13.848/2019 (agências reguladoras) na adm_publica-T02?
- **Referência de EVM:** trocar o Practice Standard (2011) pelo The Standard for Earned Value Management?
- **Revisões pontuais:** termos "indicadores a priori/a posteriori" (T&D), modelo de Ulrich, data do DASP (1938), número da série do Dicionário de Terminologia Arquivística.

## 5. Propostas (gravadas nos `_propostas.md`)

- **R4: ordem de carga (bloqueante para o build).** `build_recovered_seed.py` e `validate_rec.py` (sem argumento) carregam R0..R5 em ordem alfabética com `dict.update`. Assim **o R5 sobrescreve a rodada 2** gravada em R0/ e R4/ para os 13 alvos do R5 do G1. O G5 registrou o mesmo problema. O orquestrador precisa dar precedência à rodada mais recente antes do build.
- **R2: nós de economia sem ficha-mãe.** Conceitos básicos, Setor externo, Economia brasileira, Estruturas de mercado e Teoria do consumidor só têm complementos. São candidatos a uma rodada R3.
- **R2: flag errada em economia-compl-05.** A flag normativa e o perfil jurídico são falso positivo; o `expires_at` herdado deveria sair.
- **R2: sem fusão nos pares do mesmo nó.** Os pares de economia e de educação financeira foram mantidos, sem similaridade acusada.
- **R2: ponto de pedido.** O tema fica só em adm_materiais-T02, e foi retirado da logistica-T03.
- **R3: governança pública.** compl-03 foi promovida a ficha e compl-06 fundida nela.
- **R3: título estreito.** O título da adm_materiais-T01 é mais estreito que o nó.
- **R4: título incompleto.** bancários-T03 não tem "ética" no título, que o nó inclui.

## 6. Riscos

- Se o build rodar sem corrigir a ordem de carga, as 13 fichas revisadas na rodada 2 voltam à versão do R5 no seed recuperado.
- Fichas normativas dependem de normas recentes: NBC TA 570 (R1), Resolução BCB 591/2026, Three Lines 2026, LC 239/2026. Reconferir até 2027-12-10.
- As 21 fichas `revisada_ia` do R2/R3 foram escritas e revisadas pelo mesmo agente (`ia_rodada_1`). Ainda falta uma rodada 2 independente antes da revisão humana.
- **Extensão:**
  - L2-adm_arq-teo-03 tem 1.014 palavras, acima da meta de 950 mas dentro do máximo de 1.300.
  - Custos-T03 (583) e alguns complementos ficaram abaixo da meta do tipo. O validador não acusou.
- **LaTeX:** há `\text{}` com acentos dentro de fórmulas. A renderização no `flutter_math_fork` não foi testada no preview.
- **Similaridade externa:** não houve checagem contra fontes externas. Os textos são autorais e os exemplos, próprios.
