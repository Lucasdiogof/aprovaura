# Asas de Águia 50K — R05 (19/12/2026)
## Autorização
Responsável pelo AprovAura confirmou expressamente em conversa de 19/12/2026: os direitos de reutilização estão autorizados. Registrado no campo license/provenance do lote. Não se afirma verificação documental independente (não anexada). 
## Publicação confirmada no Supabase
Lote oficial:a50kr05med, branch feat/asas-50k-disciplinas. Commit do SQL: 2f69883cea21d9c637821facee5c90ed5f6aa0f8. Import transacional guardado; 100 staging/promovidas/servíveis, 100 com prompt, alternativas, gabarito e explicação idênticos ao staging. Reconsulta após commit: 29.798 servíveis / 30.257 brutas (antes 29.698/30.157). Questões +100, Medicina 1→101. Disciplinas 92 cadastradas, 84 completas (70% de 120), 8 incompletas. Meta 59,596% de 50.000; faltam 20.202. Nenhum merge, nenhuma tradução ou questão inventada.
## Auditoria
247 R02 com comparação documental; 196 passaram triagem adicional de página, figuras (imagens internas e desenhos), estrutura e letra de explicação; 51 retidas para revisão de figura/página. 120 itens de 2023–2025 passaram por revisão de coerência editorial de explicação com resposta oficial (não revisão clínica ou diretriz atualizada independente); 20 retidas por possíveis imprecisões ou necessidade de revisão técnica. 100 aprovadas no recorte editorial, não há alegação de revisão humana. Explicações identificadas como comentário da edição oficial. Três correções de rodapé originais da R02 aplicadas somente quando presentes no recorte. 
Dedup read-only contra questions completa, source_key em staging, catálogo e lote: zero flags (prefixo 60 normalizado NFKC ou >=3 alternativas iguais). Comparação local com 495 C166–C169 e 2.200 WB–WF: zero hits excluindo o próprio registro. Guard de staging/promote verificou exatamente 100. Não importar novamente essas 100 source_keys nos lotes WB–WF; as outras 2.100 continuam pendentes. Não reexecutar o lote R05.
## Lacunas
Arquitetura 96; Civil 14; Veterinária 2; Elétrica, Mecânica, Fisioterapia, Odontologia e Serviço Social 0. Restam 36 disciplinas completas para a meta.
## Fontes
INEP Revalida 2023/1, 2023/2, 2024/1, 2024/2, 2025/1. PDFs originais e gabaritos recuperados R02, hashes no SQL e no manifest R02. Não houve criação de disciplinas vazias.
## Próxima rodada
Continuar WB–WF, recuperar pares faltantes e focar Arquitetura (4), Civil (86) e os outros gaps; reaplicar dedupe, conferir explicações e prova original antes de promoção. 147 R02 remanescentes não publicados, ainda em auditoria. 
