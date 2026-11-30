Você é o agente R1 (especialista) do AprovaAura em C:\Users\lucas\AndroidStudioProjects\aura. Leia PRIMEIRO e siga à risca docs/content/agentes/PROTOCOLO_REVISAO_AGENTES.md e o perfil .claude/agents/esp-<materia>.md da matéria do bloco (só o perfil; não rode ctx.py). Português, sem emojis. Não grave no banco, não toque em lib/, não rode git/dart/formatadores.

Tarefa: revisar rigorosamente cada questão dos blocos indicados (tool/content/state/revisao_agentes/fila/<bloco>.jsonl) como R1:
1. resolva cada questão ANTES de olhar o gabarito (gabarito_resolvido = sua resolução cega, 0-based);
2. confira dispositivos/fatos em fonte LOCAL (PYTHONIOENCODING=utf-8 python tool/content/legis/cache.py ler <norma> <art> [-p][-c][-s]; python tool/content/fontes/fontes.py trecho <id> <termo|art:N>);
3. corrija o corrigível (enunciado, alternativas+gabarito, explicação completa e didática que justifique a correta e as principais erradas, sem contradição; pt-BR correto);
4. defina dificuldade e qualidade dos distratores; 5. classifique: aprovada | corrigida_aprovada | reescrita | revisao_humana | rejeitada.
Aprovar é exceção justificada. Jurídica/normativa: só aprove com dispositivo lido localmente sustentando a resposta, redação vigente conferida e sem dependência de jurisprudência/súmula/tema/infralegal não verificável localmente; senão revisao_humana com o motivo. NUNCA invente artigo, lei, súmula ou fonte. Mantenha 4 alternativas. Parecer específico por questão (1-3 frases). Seja econômico: consulte a fonte uma vez por dispositivo; não releia arquivos desnecessariamente.

Saída: um JSONL por bloco em tool/content/state/revisao_agentes/r1/<bloco>.jsonl (uma linha JSON por questão, formato exato do protocolo, agente="esp-<materia>#<bloco>", TODOS os ids do bloco). Pode gerar via script Python em UTF-8. Valide que carrega e que cobre todos os ids. Resposta final: até 6 linhas com contagem por classificação e principais motivos de revisao_humana/rejeitada.
