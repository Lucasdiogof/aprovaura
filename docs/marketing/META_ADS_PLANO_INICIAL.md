# AprovAura — Meta Ads: estrutura, medição e campanha inicial (07/12/2026)

Sem campanha ativa, sem gasto, sem forma de pagamento. Sem credenciais neste arquivo.

## 1. Ativos (portfólio Lucksrei, 4371966796448884; verificação da empresa concluída)
| Ativo | ID | Estado |
|---|---|---|
| Página AprovAura | 1542250848964314 (perfil web 61597574000051) | logo, capa, e-mail, site e categoria configurados. Bio atualizada: "Estude para o ENEM, vestibulares e concursos. Milhares de questões comentadas. Pratique gratuitamente pelo celular." Botão de ação: a experiência nova de Páginas não ofereceu o campo; pendente |
| Conta de anúncios "AprovAura — Ads" | 1023190433543878 | BRL, America/Sao_Paulo, sem pagamento |
| App Meta for Developers "AprovAura" | ver §2 | criação pendente de aceite dos Termos da Plataforma pelo dono |
| Página Lucksrei | 1425874460601205 | no portfólio Lucksrei; não alterada |
| Beard System / La Pelve (apps) | existentes | intactos |
| Dataset do Beard | 1159174163259187 | não usar no AprovAura |

Identificadores do app: Android e iOS `com.lucasdiogof.aprovaura`; App Store ID 6817047910; Play `https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura`; App Store `https://apps.apple.com/br/app/aprovaura/id6817047910`.
Site: `https://lucksrei.com/projects/aura/`; privacidade `/privacy/`; termos `/terms/`; exclusão de dados `/data-deletion/` (mesmo domínio).

## 2. Meta for Developers
Fluxo "Criar app" preenchido: nome AprovAura, e-mail aprovaura@lucksrei.com, caso de uso "anúncios de apps com o Gerenciador de Anúncios", portfólio Lucksrei. Parou no botão final, que aceita os Termos da Plataforma e as Políticas do Desenvolvedor (decisão do dono). Depois: Configurações > Básico (política de privacidade, termos, exclusão de dados, categoria Educação), adicionar plataformas Android e iOS com os IDs acima, vincular à conta de anúncios 1023190433543878. Não usar Login do Facebook.

## 3. Medição: números reais (Supabase de produção, leitura, 07/12/2026)
- Questões serváveis: **15.670** (de 15.763 no total).
- Com explicação: **15.670 (100%)**.
- Matérias distintas com questões serváveis: **82** (maiores: física, matemática, biologia, geografia, química).
- O consolidado de 30/11 (10.578) está desatualizado.

> **Decisão do dono (07/12): mensuração própria agregada, sem SDK.** Implementada; ver `MENSURACAO_CAMPANHAS.md`. Posicionamento: ENEM, vestibulares e concursos.

## 4. SDK/eventos da Meta: impedimentos e decisão
O código não tem nenhum SDK de analytics. Não implementei o Meta App Events SDK, porque:
1. **A Política de Privacidade vigente diz** que o app não faz perfilamento nem publicidade comportamental e que não há anúncios. Enviar eventos por usuário à Meta para otimizar anúncios contradiz isso; exigiria nova política (PT/EN/ES), Data Safety, App Privacy, Privacy Manifest e aprovação jurídica.
2. **O app atende todas as idades e não coleta idade** (decisão do dono). Anunciar só a adultos não autoriza rastrear todos os usuários. Sem sinal de idade, não há como excluir menores do envio (LGPD art. 14, ECA Digital, política de público-alvo do Google Play).
3. **O app Meta ainda não existe**, então não há App ID nem Client Token; o SDK Android falha na inicialização sem eles.
4. iOS exigiria ATT e Privacy Manifest atualizados; nada disso é necessário se não houver rastreamento.

**Alternativa de mensuração agregada (recomendada, sem custo e sem SDK):**
- Anúncios de instalação apontam para a Play com o parâmetro `referrer` (campanha/criativo). A Play Install Referrer API (Google, gratuita) lê isso uma vez; o app grava só um contador agregado por campanha em nosso Supabase, sem ID de usuário nem de publicidade.
- Cadastro, 1ª questão, 10 questões e 1ª sessão já existem em nossa base; cruzar por campanha de forma agregada.
- A Meta otimiza por cliques/instalações informadas pela loja; custo por cadastro e por usuário ativado é calculado por nós (gasto da Meta / contagem agregada).
- Se o dono e o jurídico aprovarem o SDK depois: ativar só `first_open`, `sign_up_completed`, `first_question_answered`, `ten_questions_answered`, `first_study_session_completed`, sem parâmetros; coleta automática, ID de publicidade e ATT desligados por padrão; só com consentimento e fora de contas de menores (exige sinal de idade).

## 5. Campanha inicial (rascunho a criar após existir o app Meta)
- Objetivo: tráfego para a Google Play com `referrer` próprio (promoção de app exige SDK/MMP para otimizar instalações), Android, Brasil, português, 18 a 65+, Advantage+ posicionamentos.
- Orçamento sugerido: R$ 20/dia (mínimo da conta R$ 5,62/dia por conjunto). Cenários de análise: R$ 10, 20, 30, 50 por dia; sem projeção de resultado.
- 1 campanha, 1 conjunto, 4 anúncios (criativos abaixo). Ficar PAUSADA/rascunho.
- Indicadores: CPM, CTR, CPC, custo por instalação; custo por cadastro/usuário ativado/retenção/questões respondidas calculados em nossa base (agregado).
- Observação: o app hoje é posicionado como ENEM e vestibulares; o acervo também tem matérias de concursos (ex.: administração pública, informática, contabilidade), mas a ficha das lojas não os promete. Posicionamento aprovado: ENEM, vestibulares e concursos; revisar o criativo 3 (hoje "ENEM e vestibulares").

## 6. Criativos (imagens em `docs/marketing/meta-ads/criativos/`, 1080x1350, screenshots reais)
1. "+15 mil questões para praticar" — Escolha a matéria e comece agora.
2. "Todas as questões com explicação" — Entenda o porquê de cada resposta.
3. "Prepare-se para ENEM e vestibulares" — Metas diárias e acompanhamento do progresso.
4. "Monte seu simulado pelo celular" — Escolha matérias, nível e número de questões.
Botão do anúncio: "Instalar agora". Sem depoimentos, aprovações ou promessas de resultado. Recomenda-se refazer as screenshots (de outubro) com o app atual antes de ativar, e atualizar o número se o acervo mudar.
Capa da página: `docs/marketing/meta-ads/aprovaura_capa_1640x624.png`.

## 7. Pendências do dono para iniciar o tráfego
1. Aceitar os Termos da Plataforma e criar o app no Meta for Developers (ou autorizar que eu clique).
2. Adicionar forma de pagamento à conta AprovAura — Ads.
3. Decidir: medição agregada (recomendada) ou SDK (exige jurídico e atualização da política).
4. Aprovar a nova versão do app com o Play Install Referrer agregado (se escolhida).
5. Trocar a bio da página (ENEM/vestibulares) e conferir o botão de ação.

## 8. Rascunho criado no Ads Manager (08/12/2026) — NADA ATIVO
- Campanha `120253727845810130` "AprovAura | Tráfego Play | apv01": objetivo Tráfego, orçamento diário R$ 20 (CBO), rascunho.
- Conjunto `120253727846240130` "as01": Brasil, 18+, Android, Advantage+ público e posicionamentos, otimização por cliques no link. Sem datas: definir 7 dias ao agendar.
- Anúncios: **ainda não criados**. O envio de imagens por URL de upload não está liberado para este app (erro "ferramenta em liberação gradual") e a ferramenta por URL pública exige hospedar as imagens fora do repositório privado. Caminho: enviar as 4 imagens pela interface do Gerenciador de Anúncios (ou autorizar hospedagem pública temporária) e criar 4 anúncios.
- Objetivo "Promoção de app" com otimização por instalação não foi usado: depende de SDK/MMP e do app Meta, ainda inexistente.
- Destino de cada anúncio (link da Play com referrer): `https://play.google.com/store/apps/details?id=com.lucasdiogof.aprovaura&referrer=utm_source%3Dmeta%26utm_medium%3Dpaid%26utm_campaign%3Dapv01%26utm_content%3Das01%26utm_term%3Dcr01` (cr01..cr04 para os 4 criativos). Não usar `url_tags` com outros parâmetros.
- Antes de ativar: registrar `apv01` em `campaign_registry` (produção), aplicar a migration, publicar o app novo e revisar o criativo 3 (incluir concursos).
