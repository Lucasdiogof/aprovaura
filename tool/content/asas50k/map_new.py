import re,json,collections
RULES=[ # (codigo, regex em cargo+exam)
('veterinaria',r'veterin|zootec'),
('odontologia',r'odont|dentista|sa[uú]de bucal|pr[oó]tese dent'),
('radiologia',r'radiolog|radiolo|radiogra|imagem'),
('fonoaudiologia',r'fonoaud'),
('terapia_ocupacional',r'terapeuta ocup|terapia ocup'),
('fisioterapia',r'fisioterap'),
('farmacia',r'farm[aá]c'),
('nutricao',r'nutri'),
('biomedicina',r'biom[eé]dic|bioqu[ií]mic|an[aá]lises cl[ií]nicas|laborat'),
('enfermagem',r'enfermeir|enfermagem'),
('medicina',r'm[eé]dic|medicina|revalida|cirurgi'),
('eng_seg_trabalho',r'seguran[cç]a do trabalho'),
('eng_ambiental',r'ambiental|sanitar|gestor ambiental|saneamento'),
('eng_florestal',r'florestal'),
('agronomia',r'agr[oô]nom|agr[ií]col'),
('geologia',r'ge[oó]log|geol[oó]gic|mineral'),
('eng_quimica',r'engenh\w+ qu[ií]mic|engenheiro qu[ií]mic|qu[ií]mico'),
('eng_eletrica',r'engenh\w+ el[eé]tric|eletricista|engenheiro el[eé]tr|el[eé]trica'),
('eng_mecanica',r'mec[aâ]nic'),
('eng_producao',r'engenh\w+ de produ[cç][aã]o|engenheiro de produ[cç][aã]o'),
('eng_civil',r'engenh\w+ civil|engenheiro civil|mobilidade|engenheiro - eng|engenharia'),
('arquitetura',r'arquitet|urbanis'),
('servico_social',r'servi[cç]o social|assistente social|orientador social|educador social|cuidador social'),
('biblioteconomia',r'bibliotec'),
('comunicacao',r'jornalis|comunica[cç][aã]o|publicidade|rela[cç][oõ]es p[uú]blicas|design'),
('secretariado',r'secretari'),
('comercio_exterior',r'com[eé]rcio exterior'),
('turismo',r'turismo|hotel'),
]
def tag(q):
    t=(str(q.get('cargo'))+' '+str(q.get('exam'))).lower()
    for k,r in RULES:
        if re.search(r,t): return k
if __name__=='__main__':
    d=json.load(open('new_clean.json',encoding='utf-8'))
    c=collections.Counter(); per=collections.defaultdict(list)
    for i,q in enumerate(d):
        k=tag(q)
        if k: c[k]+=1; per[k].append(i)
    for k,v in c.most_common(): print(k,v)
    print(sum(c.values()))
