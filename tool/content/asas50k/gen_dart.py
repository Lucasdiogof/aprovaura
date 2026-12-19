import sys,re
sys.path.insert(0,'.')
from taxonomy import T
F='C:/dev/asas-work/lib/features/subjects/domain/entities/subject_names.dart'
ICON={'medicina':'medical_services_outlined','enfermagem':'health_and_safety_outlined','fisioterapia':'accessibility_new_rounded','odontologia':'sentiment_satisfied_outlined','farmacia':'medication_outlined','nutricao':'restaurant_outlined','biomedicina':'biotech_outlined','fonoaudiologia':'record_voice_over_outlined','radiologia':'radar_outlined','terapia_ocupacional':'pan_tool_alt_outlined','veterinaria':'pets_outlined','zootecnia':'cruelty_free_outlined','agronomia':'agriculture_outlined','eng_florestal':'park_outlined','geologia':'terrain_outlined','gestao_ambiental':'eco_outlined','eng_ambiental':'water_drop_outlined','eng_civil':'apartment_outlined','eng_eletrica':'electric_bolt_outlined','eng_mecanica':'precision_manufacturing_outlined','eng_producao':'factory_outlined','eng_seg_trabalho':'engineering_outlined','eng_quimica':'science_outlined','arquitetura':'architecture_outlined','servico_social':'volunteer_activism_outlined','biblioteconomia':'local_library_outlined','comunicacao':'campaign_outlined','secretariado':'event_note_outlined','comercio_exterior':'public_outlined','turismo':'luggage_outlined'}
AREA={'saude':('medicina','enfermagem','fisioterapia','odontologia','farmacia','nutricao','biomedicina','fonoaudiologia','radiologia','terapia_ocupacional','veterinaria','zootecnia'),'eng':('eng_florestal','geologia','eng_ambiental','eng_civil','eng_eletrica','eng_mecanica','eng_producao','eng_seg_trabalho','eng_quimica','arquitetura','gestao_ambiental'),'agro':('agronomia',)}
COL={'saude':['2E9E8F','3AA39A','2B8F7F','36A084','2F9A92','3FA58B','2A9487','35A094','2D9B8C','38A38F','3BA882','31A07A'],'eng':['C07A3A','B8823F','C98A45','BF7B4F','B5753A','C48B50','BA7F42','C68246','B97A44','C28C4B','7FA352'],'agro':['6FA34B']}
def area(k):
    for a,l in AREA.items():
        if k in l: return a,l.index(k)
    return 'serv',0
OTH=['8A6FC4','9A74B8','A56FA3','8F7BC9','9C6FBA']
q=lambda s:s.replace("'","\\'")
txt=open(F,encoding='utf-8').read()
if "'medicina': (" in txt: sys.exit('ja existe')
out=[]
for i,(k,(pt,en,es,ic,tops)) in enumerate(T.items()):
    a,j=area(k); c=(COL[a][j%len(COL[a])] if a!='serv' else OTH[i%len(OTH)])
    out.append(f"""  '{k}': (
    pt: '{q(pt)}',
    en: '{q(en)}',
    es: '{q(es)}',
    descPt: 'Questões de concursos e provas oficiais de {q(pt)}.',
    descEn: 'Questions from public exams and official tests in {q(en)}.',
    descEs: 'Preguntas de concursos y pruebas oficiales de {q(es)}.',
    icon: Icons.{ICON[k]},
    color: Color(0xFF{c}),
  ),""")
idx=txt.rindex('\n};')
open(F,'w',encoding='utf-8',newline='\n').write(txt[:idx]+'\n'+'\n'.join(out)+txt[idx:])
print(len(out),'entradas')
