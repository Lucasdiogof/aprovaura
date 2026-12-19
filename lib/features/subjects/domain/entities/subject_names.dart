import 'package:material_ui/material_ui.dart';
import 'package:aura/core/l10n/app_language.dart';

/// Names, descriptions, icon and accent of the subjects that live only in the
/// database (competitive-exam subjects). Accents are muted and share one
/// luminance band so they read on light and dark surfaces; hue groups the area
/// (Direito spans the wheel at low saturation).
/// Keep names in sync with `SUBJ` in tool/content/integracao/novas_materias.py.
typedef SubjectMeta = ({
  String pt,
  String en,
  String es,
  String descPt,
  String descEn,
  String descEs,
  IconData icon,
  Color color,
});

const Map<String, SubjectMeta> catalogSubjectMeta = {
  'adm_geral': (
    pt: 'Administração Geral',
    en: 'General Management',
    es: 'Administración General',
    descPt:
        'Teorias da administração, funções, estrutura, liderança e cultura organizacional.',
    descEn:
        'Management theories, functions, structure, leadership and organizational culture.',
    descEs:
        'Teorías de la administración, funciones, estructura, liderazgo y cultura organizacional.',
    icon: Icons.business_center_outlined,
    color: Color(0xFF3F7EAC),
  ),
  'adm_materiais': (
    pt: 'Administração de Materiais',
    en: 'Materials Management',
    es: 'Administración de Materiales',
    descPt: 'Estoques, curva ABC, compras e gestão patrimonial.',
    descEn: 'Inventory, ABC analysis, purchasing and asset management.',
    descEs: 'Inventarios, curva ABC, compras y gestión patrimonial.',
    icon: Icons.inventory_2_outlined,
    color: Color(0xFF4087CC),
  ),
  'adm_publica': (
    pt: 'Administração Pública',
    en: 'Public Administration',
    es: 'Administración Pública',
    descPt:
        'Modelos de gestão pública, reforma gerencial, governança e transparência.',
    descEn:
        'Public management models, managerial reform, governance and transparency.',
    descEs:
        'Modelos de gestión pública, reforma gerencial, gobernanza y transparencia.',
    icon: Icons.location_city_outlined,
    color: Color(0xFF6691C7),
  ),
  'afo': (
    pt: 'Administração Financeira e Orçamentária',
    en: 'Public Finance and Budgeting',
    es: 'Administración Financiera y Presupuestaria',
    descPt: 'Orçamento público, ciclo orçamentário, receitas, despesas e LRF.',
    descEn:
        'Public budget, budget cycle, revenue, spending and fiscal responsibility law.',
    descEs:
        'Presupuesto público, ciclo presupuestario, ingresos, gastos y ley de responsabilidad fiscal.',
    icon: Icons.payments_outlined,
    color: Color(0xFF668230),
  ),
  'arquitetura_computadores': (
    pt: 'Arquitetura de Computadores',
    en: 'Computer Architecture',
    es: 'Arquitectura de Computadoras',
    descPt:
        'CPU, memória, entrada e saída, representação numérica e desempenho.',
    descEn:
        'CPU, memory, input and output, number representation and performance.',
    descEs:
        'CPU, memoria, entrada y salida, representación numérica y rendimiento.',
    icon: Icons.memory_outlined,
    color: Color(0xFF328856),
  ),
  'arquivologia': (
    pt: 'Arquivologia',
    en: 'Archival Science',
    es: 'Archivística',
    descPt:
        'Gestão documental, classificação, avaliação, preservação e Lei de Arquivos.',
    descEn:
        'Records management, classification, appraisal, preservation and the archives law.',
    descEs:
        'Gestión documental, clasificación, valoración, preservación y ley de archivos.',
    icon: Icons.folder_copy_outlined,
    color: Color(0xFF4677CE),
  ),
  'auditoria': (
    pt: 'Auditoria',
    en: 'Auditing',
    es: 'Auditoría',
    descPt:
        'Auditoria governamental e independente: normas, riscos, evidências e relatórios.',
    descEn:
        'Government and independent auditing: standards, risks, evidence and reports.',
    descEs:
        'Auditoría gubernamental e independiente: normas, riesgos, evidencias e informes.',
    icon: Icons.fact_check_outlined,
    color: Color(0xFF5C9227),
  ),
  'banco_dados': (
    pt: 'Banco de Dados',
    en: 'Databases',
    es: 'Bases de Datos',
    descPt: 'Modelagem, SQL, normalização, transações e noções de BI e NoSQL.',
    descEn:
        'Modeling, SQL, normalization, transactions and BI and NoSQL basics.',
    descEs:
        'Modelado, SQL, normalización, transacciones y nociones de BI y NoSQL.',
    icon: Icons.storage_outlined,
    color: Color(0xFF289564),
  ),
  'ciencia_dados_ia': (
    pt: 'Ciência de Dados e IA',
    en: 'Data Science and AI',
    es: 'Ciencia de Datos e IA',
    descPt: 'Mineração de dados, aprendizado de máquina e ética em IA.',
    descEn: 'Data mining, machine learning and AI ethics.',
    descEs: 'Minería de datos, aprendizaje automático y ética en IA.',
    icon: Icons.insights_outlined,
    color: Color(0xFF3B9E7E),
  ),
  'computacao_nuvem': (
    pt: 'Computação em Nuvem',
    en: 'Cloud Computing',
    es: 'Computación en la Nube',
    descPt: 'IaaS, PaaS e SaaS, virtualização e contêineres.',
    descEn: 'IaaS, PaaS and SaaS, virtualization and containers.',
    descEs: 'IaaS, PaaS y SaaS, virtualización y contenedores.',
    icon: Icons.cloud_outlined,
    color: Color(0xFF248874),
  ),
  'conhecimentos_bancarios': (
    pt: 'Conhecimentos Bancários',
    en: 'Banking Knowledge',
    es: 'Conocimientos Bancarios',
    descPt:
        'Sistema Financeiro Nacional, BCB, produtos bancários e lavagem de dinheiro.',
    descEn:
        'National financial system, central bank, banking products and money laundering.',
    descEs:
        'Sistema financiero nacional, banco central, productos bancarios y lavado de dinero.',
    icon: Icons.credit_card_outlined,
    color: Color(0xFF5C9E3A),
  ),
  'contabilidade_custos': (
    pt: 'Contabilidade de Custos',
    en: 'Cost Accounting',
    es: 'Contabilidad de Costos',
    descPt:
        'Classificação de custos, métodos de custeio, ponto de equilíbrio e orçamento.',
    descEn: 'Cost classification, costing methods, break-even and budgeting.',
    descEs:
        'Clasificación de costos, métodos de costeo, punto de equilibrio y presupuesto.',
    icon: Icons.request_quote_outlined,
    color: Color(0xFF358925),
  ),
  'contabilidade_geral': (
    pt: 'Contabilidade Geral',
    en: 'General Accounting',
    es: 'Contabilidad General',
    descPt:
        'Patrimônio, escrituração, demonstrações contábeis e análise de balanços.',
    descEn:
        'Equity, bookkeeping, financial statements and balance sheet analysis.',
    descEs:
        'Patrimonio, registro contable, estados financieros y análisis de balances.',
    icon: Icons.receipt_long_outlined,
    color: Color(0xFF389638),
  ),
  'contabilidade_publica': (
    pt: 'Contabilidade Pública',
    en: 'Public Accounting',
    es: 'Contabilidad Pública',
    descPt:
        'Plano de contas, variações patrimoniais e demonstrações do setor público.',
    descEn: 'Chart of accounts, equity changes and public sector statements.',
    descEs:
        'Plan de cuentas, variaciones patrimoniales y estados del sector público.',
    icon: Icons.pie_chart_outline,
    color: Color(0xFF2BA33F),
  ),
  'criminologia': (
    pt: 'Criminologia',
    en: 'Criminology',
    es: 'Criminología',
    descPt:
        'Escolas, teorias do desvio, vitimologia, controle social e política criminal.',
    descEn:
        'Schools, deviance theories, victimology, social control and criminal policy.',
    descEs:
        'Escuelas, teorías de la desviación, victimología, control social y política criminal.',
    icon: Icons.local_police_outlined,
    color: Color(0xFFAD655A),
  ),
  'didatica': (
    pt: 'Didática',
    en: 'Teaching Methods',
    es: 'Didáctica',
    descPt: 'Planejamento, métodos, recursos e mediação do ensino.',
    descEn: 'Planning, methods, resources and teaching mediation.',
    descEs: 'Planificación, métodos, recursos y mediación de la enseñanza.',
    icon: Icons.school_outlined,
    color: Color(0xFFC05381),
  ),
  'dir_administrativo': (
    pt: 'Direito Administrativo',
    en: 'Administrative Law',
    es: 'Derecho Administrativo',
    descPt:
        'Princípios, atos, poderes, agentes, serviços públicos e improbidade.',
    descEn:
        'Principles, acts, powers, civil servants, public services and misconduct.',
    descEs:
        'Principios, actos, poderes, agentes, servicios públicos e improbidad.',
    icon: Icons.apartment_outlined,
    color: Color(0xFFB27649),
  ),
  'dir_ambiental': (
    pt: 'Direito Ambiental',
    en: 'Environmental Law',
    es: 'Derecho Ambiental',
    descPt:
        'Princípios, licenciamento, áreas protegidas e responsabilidade ambiental.',
    descEn:
        'Principles, licensing, protected areas and environmental liability.',
    descEs:
        'Principios, licenciamiento, áreas protegidas y responsabilidad ambiental.',
    icon: Icons.park_outlined,
    color: Color(0xFFA28C50),
  ),
  'dir_civil': (
    pt: 'Direito Civil',
    en: 'Civil Law',
    es: 'Derecho Civil',
    descPt:
        'Parte geral, obrigações, contratos, responsabilidade civil, família e sucessões.',
    descEn:
        'General part, obligations, contracts, liability, family and succession.',
    descEs:
        'Parte general, obligaciones, contratos, responsabilidad civil, familia y sucesiones.',
    icon: Icons.handshake_outlined,
    color: Color(0xFF7A7D33),
  ),
  'dir_constitucional': (
    pt: 'Direito Constitucional',
    en: 'Constitutional Law',
    es: 'Derecho Constitucional',
    descPt:
        'Direitos fundamentais, organização do Estado e dos Poderes, controle de constitucionalidade.',
    descEn:
        'Fundamental rights, state and branch organization, judicial review.',
    descEs:
        'Derechos fundamentales, organización del Estado y de los Poderes, control de constitucionalidad.',
    icon: Icons.flag_outlined,
    color: Color(0xFF758C45),
  ),
  'dir_consumidor': (
    pt: 'Direito do Consumidor',
    en: 'Consumer Law',
    es: 'Derecho del Consumidor',
    descPt:
        'CDC: relação de consumo, responsabilidade, práticas abusivas e contratos.',
    descEn:
        'Consumer code: consumer relations, liability, abusive practices and contracts.',
    descEs:
        'Código del consumidor: relación de consumo, responsabilidad, prácticas abusivas y contratos.',
    icon: Icons.shopping_cart_outlined,
    color: Color(0xFF629C40),
  ),
  'dir_eleitoral': (
    pt: 'Direito Eleitoral',
    en: 'Electoral Law',
    es: 'Derecho Electoral',
    descPt:
        'Direitos políticos, partidos, candidaturas, propaganda e crimes eleitorais.',
    descEn:
        'Political rights, parties, candidacies, campaigning and electoral crimes.',
    descEs:
        'Derechos políticos, partidos, candidaturas, propaganda y delitos electorales.',
    icon: Icons.how_to_vote_outlined,
    color: Color(0xFF478642),
  ),
  'dir_empresarial': (
    pt: 'Direito Empresarial',
    en: 'Business Law',
    es: 'Derecho Empresarial',
    descPt:
        'Empresário, sociedades, títulos de crédito, recuperação e falência.',
    descEn:
        'Entrepreneurs, companies, credit instruments, restructuring and bankruptcy.',
    descEs:
        'Empresario, sociedades, títulos de crédito, recuperación y quiebra.',
    icon: Icons.storefront_outlined,
    color: Color(0xFF3D9551),
  ),
  'dir_financeiro': (
    pt: 'Direito Financeiro',
    en: 'Financial Law',
    es: 'Derecho Financiero',
    descPt:
        'Orçamento como lei, receita, despesa, dívida pública e responsabilidade fiscal.',
    descEn:
        'Budget as law, revenue, spending, public debt and fiscal responsibility.',
    descEs:
        'Presupuesto como ley, ingresos, gasto, deuda pública y responsabilidad fiscal.',
    icon: Icons.account_balance_wallet_outlined,
    color: Color(0xFF4D9D77),
  ),
  'dir_internacional_publico': (
    pt: 'Direito Internacional Público',
    en: 'Public International Law',
    es: 'Derecho Internacional Público',
    descPt: 'Fontes, sujeitos, tratados e responsabilidade internacional.',
    descEn: 'Sources, subjects, treaties and international responsibility.',
    descEs: 'Fuentes, sujetos, tratados y responsabilidad internacional.',
    icon: Icons.flag_circle_outlined,
    color: Color(0xFF378578),
  ),
  'dir_militar': (
    pt: 'Direito Militar',
    en: 'Military Law',
    es: 'Derecho Militar',
    descPt:
        'Código Penal Militar, Justiça Militar, hierarquia, disciplina e estatuto dos militares.',
    descEn:
        'Military Penal Code, military courts, hierarchy, discipline and service members statute.',
    descEs:
        'Código Penal Militar, Justicia Militar, jerarquía, disciplina y estatuto de los militares.',
    icon: Icons.shield_outlined,
    color: Color(0xFF4B8D98),
  ),
  'dir_penal': (
    pt: 'Direito Penal',
    en: 'Criminal Law',
    es: 'Derecho Penal',
    descPt:
        'Teoria da lei penal, crime, pena e parte especial do Código Penal.',
    descEn:
        'Criminal law theory, crime, punishment and the Penal Code special part.',
    descEs:
        'Teoría de la ley penal, delito, pena y parte especial del Código Penal.',
    icon: Icons.gavel_outlined,
    color: Color(0xFF5D93BD),
  ),
  'dir_previdenciario': (
    pt: 'Direito Previdenciário',
    en: 'Social Security Law',
    es: 'Derecho Previsional',
    descPt: 'Seguridade social, RGPS, benefícios, custeio e regimes próprios.',
    descEn:
        'Social security, general scheme, benefits, funding and public schemes.',
    descEs:
        'Seguridad social, régimen general, prestaciones, financiamiento y regímenes propios.',
    icon: Icons.elderly_outlined,
    color: Color(0xFF6277B2),
  ),
  'dir_proc_civil': (
    pt: 'Direito Processual Civil',
    en: 'Civil Procedure',
    es: 'Derecho Procesal Civil',
    descPt:
        'CPC/2015: partes, atos, tutelas, procedimento comum, recursos e execução.',
    descEn:
        'Civil procedure code: parties, acts, injunctions, procedure, appeals and enforcement.',
    descEs:
        'CPC/2015: partes, actos, tutelas, procedimiento común, recursos y ejecución.',
    icon: Icons.description_outlined,
    color: Color(0xFF7E7BC9),
  ),
  'dir_proc_penal': (
    pt: 'Direito Processual Penal',
    en: 'Criminal Procedure',
    es: 'Derecho Procesal Penal',
    descPt: 'Inquérito, ação penal, provas, prisões, procedimentos e recursos.',
    descEn:
        'Investigation, prosecution, evidence, detention, procedures and appeals.',
    descEs:
        'Investigación, acción penal, pruebas, prisiones, procedimientos y recursos.',
    icon: Icons.balance_outlined,
    color: Color(0xFF9884C2),
  ),
  'dir_proc_trabalho': (
    pt: 'Direito Processual do Trabalho',
    en: 'Labor Procedure',
    es: 'Derecho Procesal Laboral',
    descPt:
        'Justiça do Trabalho: competência, procedimentos e recursos trabalhistas.',
    descEn: 'Labor courts: jurisdiction, procedures and labor appeals.',
    descEs:
        'Justicia laboral: competencia, procedimientos y recursos laborales.',
    icon: Icons.work_history_outlined,
    color: Color(0xFF9B5FBE),
  ),
  'dir_trabalho': (
    pt: 'Direito do Trabalho',
    en: 'Labor Law',
    es: 'Derecho Laboral',
    descPt:
        'Relação de emprego, jornada, remuneração, FGTS, rescisão e direito coletivo.',
    descEn:
        'Employment relationship, hours, pay, severance fund, termination and collective law.',
    descEs:
        'Relación laboral, jornada, remuneración, fondo de garantía, despido y derecho colectivo.',
    icon: Icons.engineering_outlined,
    color: Color(0xFFB16AB6),
  ),
  'dir_tributario': (
    pt: 'Direito Tributário',
    en: 'Tax Law',
    es: 'Derecho Tributario',
    descPt:
        'Competência, obrigação e crédito tributário e limites ao poder de tributar.',
    descEn: 'Taxing powers, tax obligation and credit, and limits on taxation.',
    descEs:
        'Competencia, obligación y crédito tributario y límites a la potestad tributaria.',
    icon: Icons.receipt_outlined,
    color: Color(0xFFC572B2),
  ),
  'direitos_humanos': (
    pt: 'Direitos Humanos',
    en: 'Human Rights',
    es: 'Derechos Humanos',
    descPt: 'Tratados, sistemas global e interamericano e grupos vulneráveis.',
    descEn:
        'Treaties, global and inter-American systems and vulnerable groups.',
    descEs: 'Tratados, sistemas global e interamericano y grupos vulnerables.',
    icon: Icons.volunteer_activism_outlined,
    color: Color(0xFFB05E85),
  ),
  'economia': (
    pt: 'Economia',
    en: 'Economics',
    es: 'Economía',
    descPt:
        'Micro, macro, economia brasileira, setor externo e políticas monetária e fiscal.',
    descEn:
        'Micro, macro, the Brazilian economy, external sector and monetary and fiscal policy.',
    descEs:
        'Micro, macro, economía brasileña, sector externo y políticas monetaria y fiscal.',
    icon: Icons.trending_up_outlined,
    color: Color(0xFF32884F),
  ),
  'educacao_financeira': (
    pt: 'Educação Financeira',
    en: 'Financial Education',
    es: 'Educación Financiera',
    descPt:
        'Orçamento pessoal, consumo, crédito, poupança, investimento e inflação.',
    descEn:
        'Personal budget, spending, credit, saving, investing and inflation.',
    descEs:
        'Presupuesto personal, consumo, crédito, ahorro, inversión e inflación.',
    icon: Icons.savings_outlined,
    color: Color(0xFFA06E3B),
  ),
  'educacao_inclusiva': (
    pt: 'Educação Inclusiva',
    en: 'Inclusive Education',
    es: 'Educación Inclusiva',
    descPt:
        'Educação especial inclusiva, atendimento educacional especializado e Lei Brasileira de Inclusão.',
    descEn:
        'Inclusive special education, specialized support and the disability inclusion law.',
    descEs:
        'Educación especial inclusiva, atención educativa especializada y ley de inclusión.',
    icon: Icons.accessibility_new_outlined,
    color: Color(0xFFD45B83),
  ),
  'engenharia_software': (
    pt: 'Engenharia de Software',
    en: 'Software Engineering',
    es: 'Ingeniería de Software',
    descPt:
        'Processos, requisitos, UML, testes, métodos ágeis e qualidade de software.',
    descEn:
        'Processes, requirements, UML, testing, agile methods and software quality.',
    descEs:
        'Procesos, requisitos, UML, pruebas, métodos ágiles y calidad de software.',
    icon: Icons.code_outlined,
    color: Color(0xFF36918B),
  ),
  'estatistica': (
    pt: 'Estatística',
    en: 'Statistics',
    es: 'Estadística',
    descPt:
        'Estatística descritiva, probabilidade e leitura crítica de gráficos e tabelas.',
    descEn:
        'Descriptive statistics, probability and critical reading of charts and tables.',
    descEs:
        'Estadística descriptiva, probabilidad y lectura crítica de gráficos y tablas.',
    icon: Icons.bar_chart_outlined,
    color: Color(0xFFAB7A2E),
  ),
  'etica_empresarial': (
    pt: 'Ética Empresarial',
    en: 'Business Ethics',
    es: 'Ética Empresarial',
    descPt:
        'Ética nos negócios, partes interessadas e responsabilidade social e ambiental.',
    descEn:
        'Business ethics, stakeholders and social and environmental responsibility.',
    descEs:
        'Ética en los negocios, partes interesadas y responsabilidad social y ambiental.',
    icon: Icons.business_outlined,
    color: Color(0xFF6782C7),
  ),
  'etica_servico_publico': (
    pt: 'Ética no Serviço Público',
    en: 'Public Service Ethics',
    es: 'Ética en el Servicio Público',
    descPt:
        'Código de Ética do servidor, deveres, proibições e conflito de interesses.',
    descEn:
        'Civil servant code of ethics, duties, prohibitions and conflicts of interest.',
    descEs:
        'Código de ética del servidor, deberes, prohibiciones y conflicto de intereses.',
    icon: Icons.verified_outlined,
    color: Color(0xFF748BDA),
  ),
  'gestao_escolar': (
    pt: 'Gestão Escolar',
    en: 'School Management',
    es: 'Gestión Escolar',
    descPt:
        'Gestão democrática, conselhos escolares, financiamento e projeto político-pedagógico.',
    descEn:
        'Democratic school management, councils, funding and the pedagogical project.',
    descEs:
        'Gestión democrática, consejos escolares, financiamiento y proyecto político-pedagógico.',
    icon: Icons.meeting_room_outlined,
    color: Color(0xFFCB748A),
  ),
  'gestao_pessoas': (
    pt: 'Gestão de Pessoas',
    en: 'People Management',
    es: 'Gestión de Personas',
    descPt:
        'Recrutamento, treinamento, desempenho, remuneração e clima organizacional.',
    descEn:
        'Recruiting, training, performance, compensation and workplace climate.',
    descEs:
        'Reclutamiento, capacitación, desempeño, remuneración y clima organizacional.',
    icon: Icons.badge_outlined,
    color: Color(0xFF6472C6),
  ),
  'gestao_processos_qualidade': (
    pt: 'Processos e Qualidade',
    en: 'Processes and Quality',
    es: 'Procesos y Calidad',
    descPt:
        'Mapeamento de processos, BPM, indicadores e ferramentas da qualidade.',
    descEn: 'Process mapping, BPM, indicators and quality tools.',
    descEs: 'Mapeo de procesos, BPM, indicadores y herramientas de calidad.',
    icon: Icons.rule_outlined,
    color: Color(0xFF747CDA),
  ),
  'gestao_projetos': (
    pt: 'Gestão de Projetos',
    en: 'Project Management',
    es: 'Gestión de Proyectos',
    descPt:
        'Ciclo de vida, escopo, prazo, custo, riscos e metodologias de projeto.',
    descEn:
        'Life cycle, scope, schedule, cost, risks and project methodologies.',
    descEs:
        'Ciclo de vida, alcance, plazo, costo, riesgos y metodologías de proyecto.',
    icon: Icons.assignment_outlined,
    color: Color(0xFF8786D2),
  ),
  'governanca_controle': (
    pt: 'Governança e Controle',
    en: 'Governance and Control',
    es: 'Gobernanza y Control',
    descPt:
        'Governança pública, gestão de riscos, controle interno e externo e integridade.',
    descEn:
        'Public governance, risk management, internal and external control and integrity.',
    descEs:
        'Gobernanza pública, gestión de riesgos, control interno y externo e integridad.',
    icon: Icons.verified_user_outlined,
    color: Color(0xFF736BD8),
  ),
  'governanca_ti': (
    pt: 'Governança de TI',
    en: 'IT Governance',
    es: 'Gobernanza de TI',
    descPt: 'COBIT, ITIL, gestão de serviços e contratações de TI.',
    descEn: 'COBIT, ITIL, service management and IT procurement.',
    descEs: 'COBIT, ITIL, gestión de servicios y contrataciones de TI.',
    icon: Icons.admin_panel_settings_outlined,
    color: Color(0xFF2B9CA4),
  ),
  'informatica': (
    pt: 'Informática',
    en: 'Computer Skills',
    es: 'Informática',
    descPt:
        'Sistema operacional, editores, planilhas, internet e segurança básica.',
    descEn:
        'Operating system, editors, spreadsheets, internet and basic security.',
    descEs:
        'Sistema operativo, editores, hojas de cálculo, internet y seguridad básica.',
    icon: Icons.computer_outlined,
    color: Color(0xFF378294),
  ),
  'legislacao_educacional': (
    pt: 'Legislação Educacional',
    en: 'Education Legislation',
    es: 'Legislación Educativa',
    descPt: 'LDB, ECA, PNE e diretrizes da educação brasileira.',
    descEn: 'Education basic law, child statute, national plan and guidelines.',
    descEs: 'LDB, ECA, PNE y directrices de la educación brasileña.',
    icon: Icons.rule_folder_outlined,
    color: Color(0xFFCF4960),
  ),
  'legislacao_especifica': (
    pt: 'Legislação Específica',
    en: 'Specific Legislation',
    es: 'Legislación Específica',
    descPt:
        'Estatutos e leis orgânicas de carreira e de órgão, a partir do texto oficial.',
    descEn:
        'Career and agency statutes and organic laws, from the official text.',
    descEs:
        'Estatutos y leyes orgánicas de carrera y de organismo, según el texto oficial.',
    icon: Icons.article_outlined,
    color: Color(0xFFC26A78),
  ),
  'licitacoes_contratos': (
    pt: 'Licitações e Contratos',
    en: 'Procurement and Contracts',
    es: 'Licitaciones y Contratos',
    descPt:
        'Lei 14.133/2021: modalidades, fases, contratação direta, contratos e sanções.',
    descEn:
        'Procurement law: modalities, phases, direct hiring, contracts and sanctions.',
    descEs:
        'Ley 14.133/2021: modalidades, fases, contratación directa, contratos y sanciones.',
    icon: Icons.assignment_turned_in_outlined,
    color: Color(0xFF8578CD),
  ),
  'logica_programacao': (
    pt: 'Lógica de Programação',
    en: 'Programming Logic',
    es: 'Lógica de Programación',
    descPt:
        'Algoritmos, estruturas de controle e de dados, complexidade e POO.',
    descEn: 'Algorithms, control and data structures, complexity and OOP.',
    descEs: 'Algoritmos, estructuras de control y de datos, complejidad y POO.',
    icon: Icons.terminal_outlined,
    color: Color(0xFF318DB7),
  ),
  'logistica': (
    pt: 'Logística',
    en: 'Logistics',
    es: 'Logística',
    descPt:
        'Cadeia de suprimentos, transporte, armazenagem e indicadores logísticos.',
    descEn: 'Supply chain, transport, warehousing and logistics indicators.',
    descEs:
        'Cadena de suministro, transporte, almacenamiento e indicadores logísticos.',
    icon: Icons.local_shipping_outlined,
    color: Color(0xFF9580DD),
  ),
  'marketing': (
    pt: 'Marketing',
    en: 'Marketing',
    es: 'Marketing',
    descPt: 'Comportamento do consumidor, segmentação, 4Ps, comunicação e CRM.',
    descEn: 'Consumer behavior, segmentation, the 4Ps, communication and CRM.',
    descEs:
        'Comportamiento del consumidor, segmentación, 4P, comunicación y CRM.',
    icon: Icons.campaign_outlined,
    color: Color(0xFF8469C7),
  ),
  'matematica_financeira': (
    pt: 'Matemática Financeira',
    en: 'Financial Mathematics',
    es: 'Matemática Financiera',
    descPt:
        'Juros, descontos, equivalência de capitais, amortização e investimentos.',
    descEn:
        'Interest, discounts, equivalent capital, amortization and investments.',
    descEs:
        'Intereses, descuentos, equivalencia de capitales, amortización e inversiones.',
    icon: Icons.currency_exchange_outlined,
    color: Color(0xFFA88A3E),
  ),
  'pedagogia': (
    pt: 'Pedagogia',
    en: 'Pedagogy',
    es: 'Pedagogía',
    descPt:
        'Fundamentos da educação, teorias da aprendizagem, currículo e avaliação.',
    descEn:
        'Education foundations, learning theories, curriculum and assessment.',
    descEs:
        'Fundamentos de la educación, teorías del aprendizaje, currículo y evaluación.',
    icon: Icons.cast_for_education_outlined,
    color: Color(0xFFC7686F),
  ),
  'politica_comparada': (
    pt: 'Ciência Política',
    en: 'Political Science',
    es: 'Ciencia Política',
    descPt:
        'Estado, regimes, partidos e eleições, com o caso dos Estados Unidos em comparação.',
    descEn:
        'State, regimes, parties and elections, with the United States as a comparison.',
    descEs:
        'Estado, regímenes, partidos y elecciones, con el caso de Estados Unidos como comparación.',
    icon: Icons.public_outlined,
    color: Color(0xFF6971C8),
  ),
  'politicas_publicas': (
    pt: 'Políticas Públicas',
    en: 'Public Policy',
    es: 'Políticas Públicas',
    descPt: 'Ciclo das políticas públicas, atores, instrumentos e avaliação.',
    descEn: 'Public policy cycle, actors, instruments and evaluation.',
    descEs:
        'Ciclo de las políticas públicas, actores, instrumentos y evaluación.',
    icon: Icons.policy_outlined,
    color: Color(0xFF966FD9),
  ),
  'psicologia': (
    pt: 'Psicologia Geral',
    en: 'General Psychology',
    es: 'Psicología General',
    descPt:
        'História e métodos, percepção, aprendizagem, personalidade e psicologia social.',
    descEn:
        'History and methods, perception, learning, personality and social psychology.',
    descEs:
        'Historia y métodos, percepción, aprendizaje, personalidad y psicología social.',
    icon: Icons.psychology_alt_outlined,
    color: Color(0xFFD35895),
  ),
  'psicologia_educacao': (
    pt: 'Psicologia da Educação',
    en: 'Educational Psychology',
    es: 'Psicología de la Educación',
    descPt:
        'Desenvolvimento humano, aprendizagem e motivação no contexto escolar.',
    descEn: 'Human development, learning and motivation in school settings.',
    descEs:
        'Desarrollo humano, aprendizaje y motivación en el contexto escolar.',
    icon: Icons.self_improvement_outlined,
    color: Color(0xFFD86E6E),
  ),
  'raciocinio_logico': (
    pt: 'Raciocínio Lógico',
    en: 'Logical Reasoning',
    es: 'Razonamiento Lógico',
    descPt:
        'Proposições, argumentos, sequências e contagem para provas de concurso.',
    descEn: 'Propositions, arguments, sequences and counting for exam prep.',
    descEs: 'Proposiciones, argumentos, secuencias y conteo para concursos.',
    icon: Icons.extension_outlined,
    color: Color(0xFF897824),
  ),
  'redacao_oficial': (
    pt: 'Redação Oficial',
    en: 'Official Writing',
    es: 'Redacción Oficial',
    descPt:
        'Manual de Redação da Presidência: ofícios, memorandos e pronomes de tratamento.',
    descEn:
        'Presidency writing manual: official letters, memos and forms of address.',
    descEs:
        'Manual de Redacción de la Presidencia: oficios, memorandos y tratamientos.',
    icon: Icons.mail_outline,
    color: Color(0xFFBF5B51),
  ),
  'redes': (
    pt: 'Redes de Computadores',
    en: 'Computer Networks',
    es: 'Redes de Computadoras',
    descPt:
        'Modelos OSI e TCP/IP, endereçamento, roteamento, protocolos e Wi-Fi.',
    descEn: 'OSI and TCP/IP models, addressing, routing, protocols and Wi-Fi.',
    descEs:
        'Modelos OSI y TCP/IP, direccionamiento, enrutamiento, protocolos y Wi-Fi.',
    icon: Icons.lan_outlined,
    color: Color(0xFF5993C2),
  ),
  'saude_publica_sus': (
    pt: 'Saúde Pública e SUS',
    en: 'Public Health and SUS',
    es: 'Salud Pública y SUS',
    descPt: 'Leis do SUS, princípios, atenção básica e vigilância em saúde.',
    descEn: 'SUS laws, principles, primary care and health surveillance.',
    descEs:
        'Leyes del SUS, principios, atención primaria y vigilancia en salud.',
    icon: Icons.local_hospital_outlined,
    color: Color(0xFFC56A63),
  ),
  'seguranca_informacao': (
    pt: 'Segurança da Informação',
    en: 'Information Security',
    es: 'Seguridad de la Información',
    descPt: 'Confidencialidade, criptografia, ameaças, controles e LGPD.',
    descEn:
        'Confidentiality, cryptography, threats, controls and data-protection law.',
    descEs:
        'Confidencialidad, criptografía, amenazas, controles y protección de datos.',
    icon: Icons.security_outlined,
    color: Color(0xFF3C7ACB),
  ),
  'sistemas_operacionais': (
    pt: 'Sistemas Operacionais',
    en: 'Operating Systems',
    es: 'Sistemas Operativos',
    descPt: 'Processos, memória, arquivos, além de Linux e Windows.',
    descEn: 'Processes, memory, files, plus Linux and Windows.',
    descEs: 'Procesos, memoria, archivos, además de Linux y Windows.',
    icon: Icons.desktop_windows_outlined,
    color: Color(0xFF6582C6),
  ),
  'medicina': (
    pt: 'Medicina',
    en: 'Medicine',
    es: 'Medicina',
    descPt: 'Questões de concursos e provas oficiais de Medicina.',
    descEn: 'Questions from public exams and official tests in Medicine.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Medicina.',
    icon: Icons.medical_services_outlined,
    color: Color(0xFF2E9E8F),
  ),
  'enfermagem': (
    pt: 'Enfermagem',
    en: 'Nursing',
    es: 'Enfermería',
    descPt: 'Questões de concursos e provas oficiais de Enfermagem.',
    descEn: 'Questions from public exams and official tests in Nursing.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Enfermería.',
    icon: Icons.health_and_safety_outlined,
    color: Color(0xFF3AA39A),
  ),
  'fisioterapia': (
    pt: 'Fisioterapia',
    en: 'Physical Therapy',
    es: 'Fisioterapia',
    descPt: 'Questões de concursos e provas oficiais de Fisioterapia.',
    descEn: 'Questions from public exams and official tests in Physical Therapy.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Fisioterapia.',
    icon: Icons.accessibility_new_rounded,
    color: Color(0xFF2B8F7F),
  ),
  'odontologia': (
    pt: 'Odontologia',
    en: 'Dentistry',
    es: 'Odontología',
    descPt: 'Questões de concursos e provas oficiais de Odontologia.',
    descEn: 'Questions from public exams and official tests in Dentistry.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Odontología.',
    icon: Icons.sentiment_satisfied_outlined,
    color: Color(0xFF36A084),
  ),
  'farmacia': (
    pt: 'Farmácia',
    en: 'Pharmacy',
    es: 'Farmacia',
    descPt: 'Questões de concursos e provas oficiais de Farmácia.',
    descEn: 'Questions from public exams and official tests in Pharmacy.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Farmacia.',
    icon: Icons.medication_outlined,
    color: Color(0xFF2F9A92),
  ),
  'nutricao': (
    pt: 'Nutrição',
    en: 'Nutrition',
    es: 'Nutrición',
    descPt: 'Questões de concursos e provas oficiais de Nutrição.',
    descEn: 'Questions from public exams and official tests in Nutrition.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Nutrición.',
    icon: Icons.restaurant_outlined,
    color: Color(0xFF3FA58B),
  ),
  'biomedicina': (
    pt: 'Biomedicina e Análises Clínicas',
    en: 'Biomedicine and Clinical Analysis',
    es: 'Biomedicina y Análisis Clínicos',
    descPt: 'Questões de concursos e provas oficiais de Biomedicina e Análises Clínicas.',
    descEn: 'Questions from public exams and official tests in Biomedicine and Clinical Analysis.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Biomedicina y Análisis Clínicos.',
    icon: Icons.biotech_outlined,
    color: Color(0xFF2A9487),
  ),
  'fonoaudiologia': (
    pt: 'Fonoaudiologia',
    en: 'Speech-Language Pathology',
    es: 'Fonoaudiología',
    descPt: 'Questões de concursos e provas oficiais de Fonoaudiologia.',
    descEn: 'Questions from public exams and official tests in Speech-Language Pathology.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Fonoaudiología.',
    icon: Icons.record_voice_over_outlined,
    color: Color(0xFF35A094),
  ),
  'radiologia': (
    pt: 'Radiologia e Diagnóstico por Imagem',
    en: 'Radiology and Imaging',
    es: 'Radiología y Diagnóstico por Imagen',
    descPt: 'Questões de concursos e provas oficiais de Radiologia e Diagnóstico por Imagem.',
    descEn: 'Questions from public exams and official tests in Radiology and Imaging.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Radiología y Diagnóstico por Imagen.',
    icon: Icons.radar_outlined,
    color: Color(0xFF2D9B8C),
  ),
  'terapia_ocupacional': (
    pt: 'Terapia Ocupacional',
    en: 'Occupational Therapy',
    es: 'Terapia Ocupacional',
    descPt: 'Questões de concursos e provas oficiais de Terapia Ocupacional.',
    descEn: 'Questions from public exams and official tests in Occupational Therapy.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Terapia Ocupacional.',
    icon: Icons.pan_tool_alt_outlined,
    color: Color(0xFF38A38F),
  ),
  'veterinaria': (
    pt: 'Medicina Veterinária',
    en: 'Veterinary Medicine',
    es: 'Medicina Veterinaria',
    descPt: 'Questões de concursos e provas oficiais de Medicina Veterinária.',
    descEn: 'Questions from public exams and official tests in Veterinary Medicine.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Medicina Veterinaria.',
    icon: Icons.pets_outlined,
    color: Color(0xFF3BA882),
  ),
  'zootecnia': (
    pt: 'Zootecnia',
    en: 'Animal Science',
    es: 'Zootecnia',
    descPt: 'Questões de concursos e provas oficiais de Zootecnia.',
    descEn: 'Questions from public exams and official tests in Animal Science.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Zootecnia.',
    icon: Icons.cruelty_free_outlined,
    color: Color(0xFF31A07A),
  ),
  'agronomia': (
    pt: 'Agronomia',
    en: 'Agronomy',
    es: 'Agronomía',
    descPt: 'Questões de concursos e provas oficiais de Agronomia.',
    descEn: 'Questions from public exams and official tests in Agronomy.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Agronomía.',
    icon: Icons.agriculture_outlined,
    color: Color(0xFF6FA34B),
  ),
  'eng_florestal': (
    pt: 'Engenharia Florestal',
    en: 'Forestry Engineering',
    es: 'Ingeniería Forestal',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Florestal.',
    descEn: 'Questions from public exams and official tests in Forestry Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Forestal.',
    icon: Icons.park_outlined,
    color: Color(0xFFC07A3A),
  ),
  'geologia': (
    pt: 'Geologia',
    en: 'Geology',
    es: 'Geología',
    descPt: 'Questões de concursos e provas oficiais de Geologia.',
    descEn: 'Questions from public exams and official tests in Geology.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Geología.',
    icon: Icons.terrain_outlined,
    color: Color(0xFFB8823F),
  ),
  'gestao_ambiental': (
    pt: 'Gestão Ambiental',
    en: 'Environmental Management',
    es: 'Gestión Ambiental',
    descPt: 'Questões de concursos e provas oficiais de Gestão Ambiental.',
    descEn: 'Questions from public exams and official tests in Environmental Management.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Gestión Ambiental.',
    icon: Icons.eco_outlined,
    color: Color(0xFF7FA352),
  ),
  'eng_ambiental': (
    pt: 'Engenharia Ambiental e Sanitária',
    en: 'Environmental and Sanitary Engineering',
    es: 'Ingeniería Ambiental y Sanitaria',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Ambiental e Sanitária.',
    descEn: 'Questions from public exams and official tests in Environmental and Sanitary Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Ambiental y Sanitaria.',
    icon: Icons.water_drop_outlined,
    color: Color(0xFFC98A45),
  ),
  'eng_civil': (
    pt: 'Engenharia Civil',
    en: 'Civil Engineering',
    es: 'Ingeniería Civil',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Civil.',
    descEn: 'Questions from public exams and official tests in Civil Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Civil.',
    icon: Icons.apartment_outlined,
    color: Color(0xFFBF7B4F),
  ),
  'eng_eletrica': (
    pt: 'Engenharia Elétrica',
    en: 'Electrical Engineering',
    es: 'Ingeniería Eléctrica',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Elétrica.',
    descEn: 'Questions from public exams and official tests in Electrical Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Eléctrica.',
    icon: Icons.electric_bolt_outlined,
    color: Color(0xFFB5753A),
  ),
  'eng_mecanica': (
    pt: 'Engenharia Mecânica',
    en: 'Mechanical Engineering',
    es: 'Ingeniería Mecánica',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Mecânica.',
    descEn: 'Questions from public exams and official tests in Mechanical Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Mecánica.',
    icon: Icons.precision_manufacturing_outlined,
    color: Color(0xFFC48B50),
  ),
  'eng_producao': (
    pt: 'Engenharia de Produção',
    en: 'Industrial Engineering',
    es: 'Ingeniería Industrial',
    descPt: 'Questões de concursos e provas oficiais de Engenharia de Produção.',
    descEn: 'Questions from public exams and official tests in Industrial Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Industrial.',
    icon: Icons.factory_outlined,
    color: Color(0xFFBA7F42),
  ),
  'eng_seg_trabalho': (
    pt: 'Engenharia de Segurança do Trabalho',
    en: 'Occupational Safety Engineering',
    es: 'Ingeniería de Seguridad del Trabajo',
    descPt: 'Questões de concursos e provas oficiais de Engenharia de Segurança do Trabalho.',
    descEn: 'Questions from public exams and official tests in Occupational Safety Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería de Seguridad del Trabajo.',
    icon: Icons.engineering_outlined,
    color: Color(0xFFC68246),
  ),
  'eng_quimica': (
    pt: 'Engenharia Química',
    en: 'Chemical Engineering',
    es: 'Ingeniería Química',
    descPt: 'Questões de concursos e provas oficiais de Engenharia Química.',
    descEn: 'Questions from public exams and official tests in Chemical Engineering.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Ingeniería Química.',
    icon: Icons.science_outlined,
    color: Color(0xFFB97A44),
  ),
  'arquitetura': (
    pt: 'Arquitetura e Urbanismo',
    en: 'Architecture and Urbanism',
    es: 'Arquitectura y Urbanismo',
    descPt: 'Questões de concursos e provas oficiais de Arquitetura e Urbanismo.',
    descEn: 'Questions from public exams and official tests in Architecture and Urbanism.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Arquitectura y Urbanismo.',
    icon: Icons.architecture_outlined,
    color: Color(0xFFC28C4B),
  ),
  'servico_social': (
    pt: 'Serviço Social',
    en: 'Social Work',
    es: 'Trabajo Social',
    descPt: 'Questões de concursos e provas oficiais de Serviço Social.',
    descEn: 'Questions from public exams and official tests in Social Work.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Trabajo Social.',
    icon: Icons.volunteer_activism_outlined,
    color: Color(0xFF9C6FBA),
  ),
  'biblioteconomia': (
    pt: 'Biblioteconomia',
    en: 'Library Science',
    es: 'Bibliotecología',
    descPt: 'Questões de concursos e provas oficiais de Biblioteconomia.',
    descEn: 'Questions from public exams and official tests in Library Science.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Bibliotecología.',
    icon: Icons.local_library_outlined,
    color: Color(0xFF8A6FC4),
  ),
  'comunicacao': (
    pt: 'Comunicação Social',
    en: 'Communication Studies',
    es: 'Comunicación Social',
    descPt: 'Questões de concursos e provas oficiais de Comunicação Social.',
    descEn: 'Questions from public exams and official tests in Communication Studies.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Comunicación Social.',
    icon: Icons.campaign_outlined,
    color: Color(0xFF9A74B8),
  ),
  'secretariado': (
    pt: 'Secretariado',
    en: 'Secretarial Studies',
    es: 'Secretariado',
    descPt: 'Questões de concursos e provas oficiais de Secretariado.',
    descEn: 'Questions from public exams and official tests in Secretarial Studies.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Secretariado.',
    icon: Icons.event_note_outlined,
    color: Color(0xFFA56FA3),
  ),
  'comercio_exterior': (
    pt: 'Comércio Exterior',
    en: 'Foreign Trade',
    es: 'Comercio Exterior',
    descPt: 'Questões de concursos e provas oficiais de Comércio Exterior.',
    descEn: 'Questions from public exams and official tests in Foreign Trade.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Comercio Exterior.',
    icon: Icons.public_outlined,
    color: Color(0xFF8F7BC9),
  ),
  'turismo': (
    pt: 'Turismo e Hotelaria',
    en: 'Tourism and Hospitality',
    es: 'Turismo y Hotelería',
    descPt: 'Questões de concursos e provas oficiais de Turismo e Hotelaria.',
    descEn: 'Questions from public exams and official tests in Tourism and Hospitality.',
    descEs: 'Preguntas de concursos y pruebas oficiales de Turismo y Hotelería.',
    icon: Icons.luggage_outlined,
    color: Color(0xFF9C6FBA),
  ),
};

extension SubjectMetaLabel on SubjectMeta {
  String name(AppLanguage language) => switch (language) {
    AppLanguage.portuguese => pt,
    AppLanguage.english => en,
    AppLanguage.spanish => es,
  };

  String description(AppLanguage language) => switch (language) {
    AppLanguage.portuguese => descPt,
    AppLanguage.english => descEn,
    AppLanguage.spanish => descEs,
  };
}
