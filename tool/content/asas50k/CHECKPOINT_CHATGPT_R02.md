# Asas de Águia 50K — R02 (18/12/2026)

## Produção (consulta direta no início da rodada)
29.698 servíveis (59,40% de 50.000), 30.157 brutas; 92 disciplinas cadastradas; 83 completas (69,17% de 120); faltam 20.302 questões. Zero inserções, zero novas disciplinas, zero descartes definitivos nesta rodada. Nenhum merge.

## Recuperação e auditoria
- WB–WF: 2.200 pendentes. WA (440) já publicado, não importar.
- Recuperados 18 PDFs oficiais do INEP (todos com SHA-256 idêntico ao manifesto). Dez pares Revalida: oito completos e dois incompletos.
- 295 candidatas Revalida; 247 com enunciado e alternativas na ordem conferidos no bloco numerado, gabarito oficial correspondente; 48 aguardam arquivo faltante (38 de 2026/2 sem caderno, 10 de 2025/2 sem gabarito).
- 3 alternativas D de Revalida 2025/1 tinham rodapé PRIMEIRA EDIÇÃO; patch isolado registra texto do PDF. Não altera SQL original.
- 54 candidatas R01 + 247 R02 = 301 com conferência documental (R01 tinha verificação menos granular). Não são questões aprovadas para produção. Revisão individual das explicações, figuras e direitos ainda pendente.
- Busca de texto nos 392 PDFs únicos do acervo anterior não encontrou novas correspondências além das 54 de R01.
- 387 candidatas em 86 grupos por hash do PDF + número; não são duplicatas por si: cadernos compilados. Chave completa (hash, cargo, caderno, número) sem colisão nas 2.200. WA: 24 questões em 12 grupos resolvidos pela mesma chave. Permanecem dois alertas de conjuntos de alternativas da R01.
- Nenhuma duplicata normalizada identificada por R01 contra produção e c166–c169 (495 itens); repetir a checagem antes da publicação.

## Direitos de reutilização
Os 2.200 registros têm status de autorização declarada sem verificação independente. Não encontrei prova independente de licença de reutilização comercial específica. Acesso público não é autorização. Distribuição: FEPESE 1.159, Selecon 429, INEP 398, FGV 130, Cesgranrio 68, IBFC 16. Nenhum e-mail enviado. Prioridade: obter documentos/termos aplicáveis ou confirmação escrita das três primeiras instituições (1.986 candidatas). Revalida 2025/2 usa caderno identificado como preliminar no URL: verificar versão e definitividade antes de publicar.

## Gaps
Arquitetura 96; Engenharia Civil 14; Veterinária 2; Medicina 1; Engenharia Elétrica, Engenharia Mecânica, Fisioterapia, Odontologia e Serviço Social 0. As 28 novas disciplinas ainda não cadastradas. Próxima rodada: verificar as fontes das disciplinas restantes, permissões, revisão de explicações; manter lotes de 300–500, sem tradução e sem criação de questões.

## Evidências
ZIP R02: auditoria linha a linha, patch, manifesto, scripts e 18 PDFs com hash. R01: f9bb6423365dc77305599ce93e5ace157396edac. PDFs originais INEP: URLs registradas no manifesto.
