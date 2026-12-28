import json
O="tool/content/batches/lote-9010/resolucao/medicina_9010c_respostas.jsonl"
import os
assert not (os.path.exists(O) and os.path.getsize(O))
# calculo ilustrativo da questao 2: prevalencia ~ incidencia x duracao
inc,dur=10,1; inc2,dur2=10,3
calc=inc*dur<inc2*dur2
R=[
("L9010-9010-med-prod-001",0,"alta",
["Correta: IC com FE reduzida gera baixo débito, ativação do SRAA/simpático e retenção de Na e água, elevando a pressão hidrostática venosa e capilar, o que causa edema e turgência jugular.",
 "Incorreta: a perda de albumina por lesão glomerular é mecanismo da síndrome nefrótica; aqui o quadro (ortopneia, FE reduzida, estase jugular) indica congestão cardíaca, não hipoalbuminemia primária.",
 "Incorreta: o infarto antigo não mantém liberação de mediadores inflamatórios sistêmicos que expliquem o edema crônico; a permeabilidade capilar não é o mecanismo central da IC.",
 "Incorreta: obstrução linfática por fibrose seria linfedema, em geral assimétrico e não depressível de forma típica, e não explicaria turgência jugular nem crepitações.",
 "Incorreta: a vasodilatação excessiva ocorre em choque distributivo; na IC há vasoconstrição compensatória com resistência elevada, e a turgência jugular indica pressão venosa alta."],
 {"tipo":"conceito","texto":"Na IC sistólica o baixo débito ativa SRAA e sistema simpático, retém sódio e água e eleva pressões venosas e capilares; isso explica edema periférico, turgência jugular e crepitações."},[]),
("L9010-9010-med-prod-002",0,"alta",
["Correta: prevalência é aproximadamente incidência multiplicada pela duração; sem mudar o risco, a incidência fica estável e a maior sobrevida de doença não curável faz a prevalência subir.",
 "Incorreta: o tratamento só prolonga a sobrevida e não altera o risco de adoecer; a incidência não cai e a prevalência não diminui, pois os pacientes permanecem vivos como casos.",
 "Incorreta: a sobrevida maior não gera casos novos; incidência mede apenas casos novos e o enunciado diz que o risco de adoecer não mudou, logo ela não aumenta.",
 "Incorreta: a duração da doença interfere diretamente na prevalência (P ≈ I x D); com maior duração a prevalência aumenta, então não pode permanecer estável.",
 "Incorreta: a incidência não cai, pois o risco de adoecer é o mesmo; a segunda parte (prevalência em aumento) está certa, mas a justificativa e a incidência em queda estão erradas."],
 {"tipo":"calculo","texto":"Relação prevalência ≈ incidência x duração média: com incidência constante e duração maior, a prevalência aumenta; verificado numericamente com valores hipotéticos.","calculo":f"inc,dur=10,1; inc2,dur2=10,3; inc*dur<inc2*dur2 -> {calc}"},[]),
("L9010-9010-med-prod-003",3,"alta",
["Incorreta: aos 4 meses o aleitamento exclusivo ainda supre energia e nutrientes de lactente a termo em crescimento adequado; a introdução de papas é recomendada aos 6 meses.",
 "Incorreta: suco de frutas antes dos 6 meses substitui leite materno por alimento de menor valor nutricional e não é recomendado; o paladar não precisa de preparo antecipado.",
 "Incorreta: água e chás nos primeiros 6 meses são desnecessários no aleitamento exclusivo, pois o leite materno hidrata, e podem reduzir a sucção e a produção de leite.",
 "Correta: a recomendação do Ministério da Saúde e da OMS é aleitamento materno exclusivo até 6 meses, depois alimentos complementares mantendo o leite materno até 2 anos ou mais.",
 "Incorreta: com crescimento adequado não há indicação de fórmula; o objetivo não é ganho de peso acima da média, e a associação precoce pode reduzir o aleitamento materno."],
 {"tipo":"conceito","texto":"Recomendação de saúde pública (Guia Alimentar para crianças brasileiras menores de 2 anos, MS; OMS): aleitamento exclusivo até 6 meses, depois complementar sem interromper o leite materno."},
 [{"alternativa":3,"tipo":"fonte","descricao":"Cita-se a recomendação do MS/OMS de memória, sem consulta ao documento na data de referência; revisão humana deve confirmar a versão vigente."}]),
("L9010-9010-med-prod-004",2,"alta",
["Incorreta: a beneficência não se sobrepõe à vontade do paciente capaz; escolher a opção de maior benefício segundo a equipe configuraria paternalismo, não respeito à decisão.",
 "Incorreta: a não maleficência evita danos, mas não fundamenta o dever de acatar a recusa; o argumento de evitar toda cirurgia também não é correto para um procedimento indicado.",
 "Correta: o princípio da autonomia reconhece que o paciente capaz e esclarecido decide sobre o próprio corpo, o que sustenta o consentimento e a recusa informada, com registro em prontuário.",
 "Incorreta: a justiça trata da distribuição equitativa de recursos; liberar recursos do serviço não é o fundamento do respeito à recusa, que decorre da autonomia do indivíduo."],
 {"tipo":"conceito","texto":"No principialismo (Beauchamp e Childress) a autonomia fundamenta consentimento e recusa informados de paciente com capacidade decisória, mesmo contra a opinião técnica da equipe."},[]),
("L9010-9010-med-prod-005",1,"alta",
["Incorreta: declínio lento da memória recente ao longo de anos com consciência preservada caracteriza demência tipo Alzheimer, o oposto do quadro agudo desta paciente.",
 "Correta: início agudo, curso flutuante, déficit de atenção e causa orgânica reversível (aqui infecção urinária) são o núcleo do delirium e o distinguem da demência estabelecida.",
 "Incorreta: perda gradual de autonomia instrumental sem alteração de sono e vigília descreve demência; a paciente tinha autonomia até a semana anterior e tem inversão do ritmo.",
 "Incorreta: alucinações visuais estruturadas recorrentes com atenção preservada e curso estável por meses sugerem demência com corpos de Lewy, não delirium agudo.",
 "Incorreta: alteração persistente de linguagem e função executiva de início insidioso e sem relação com doenças clínicas sugere demência frontotemporal, não delirium."],
 {"tipo":"conceito","texto":"Delirium (DSM-5/CAM): início agudo, curso flutuante, alteração de atenção e consciência, com causa clínica identificável e reversível; demência é insidiosa e estável com consciência preservada."},[]),
]
with open(O,"w",encoding="utf-8") as f:
    for i,r,c,a,e,d in R:
        f.write(json.dumps({"id":i,"resposta":r,"confianca":c,"ambigua":False,"analise":a,"evidencia":e,"duvidas":d},ensure_ascii=False)+"\n")
print(calc)
