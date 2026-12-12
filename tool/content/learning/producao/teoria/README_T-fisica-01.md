# Lote T-fisica-01 — produção de teoria (Física)

Lote congelado `pacote/work/lotes/teoria_T-fisica-01.json` do pacote de 12/12/2026: 18 nós de Mecânica, Gravitação e Termologia, alvo de 21 textos. Devolvido no envelope do contrato 1.1.0.

- Lote: `lotes/T-fisica-01.json` (`source_id` `TF01-fisica-0001` a `0021`).
- Manifesto: `MANIFESTO_T-fisica-01.json`.
- Relatórios do validador: `relatorios/T-fisica-01/`.
- Só pt-BR. Estado: `rascunho`, `requires_human_review = true`, `published = false`.

## Situação (12/12/2026)

**21 registros, 0 erros, 0 avisos, exit code 0** no validador autossuficiente do pacote (catálogo real, 250 fichas existentes) e no do repositório. Validados juntos, T-fisica-01 e T-fisica-02 também dão 48 registros, 0 erros e 0 avisos. Validação estrutural não é aprovação pedagógica.

Categorias lidas do lote congelado (categorias reais das questões): 17 textos ENEM e Vestibular; 4 só Vestibular.

## Produção (21 de 21)

| Rodada | Nó(s) | source_id | Textos |
|---|---|---|---|
| A | Mecânica (2) | 0001–0002 | grandezas, SI, ordem de grandeza e vetores; impulso, quantidade de movimento e colisões |
| A | Cinemática e 6 subnós | 0003–0009 | cinemática geral; MU; aceleração; MUV; queda livre; lançamento horizontal; lançamento oblíquo |
| B | Dinâmica e 7 subnós | 0010–0017 | diagrama de corpo livre e sistemas; 1ª, 2ª e 3ª leis; peso; normal; atrito; plano inclinado |
| C | Gravitação (2) | 0018–0019 | Kepler e gravitação universal; satélites, órbitas e imponderabilidade |
| C | Termologia e Termodinâmica (2) | 0020–0021 | temperatura, dilatação, calorimetria e propagação; gases ideais e leis da Termodinâmica |

Cerca de 23,5 mil palavras; 54 referências. Cada texto tem uma seção ou um bloco de **condições de validade** das fórmulas e aproximações usadas (ar desprezível, mesma altura de chegada no alcance, fio e polia ideais, leis empíricas do atrito, gás ideal, temperatura em kelvin etc.). Todos os exemplos numéricos foram recalculados por script.

Para evitar sobreposição: o nó Mecânica não repete trabalho e energia (já existe `L2-natureza_ex-teo-02`); os textos dos nós-pai (Cinemática, Dinâmica) tratam o que é comum aos filhos (referencial, gráficos, diagrama de corpo livre, sistemas ligados) e deixam os detalhes para cada subnó. Similaridade máxima entre dois textos dos dois lotes (4-gramas): 0,035.

## Referências

OpenStax College Physics 2e, seções 1.2, 2.3, 2.4, 2.5, 2.7, 2.8, 3.3, 3.4, 3.5, 4.2 a 4.6, 5.1, 6.2, 6.5, 6.6, 8.2, 8.3, 8.5, 13.1 a 13.3, 14.2, 14.3, 14.5, 15.1, 15.2 e 15.4: cada URL foi aberta e o título da seção conferido em 12/12/2026 (`verified = verificada`). A tabela de coeficientes de atrito foi conferida com a Tabela 5.1. Matriz de Referência do ENEM (INEP) e Quadro Geral de Unidades (Inmetro): localizados por busca, sem leitura integral (`verified = parcial`, 9 ocorrências).

## Como validar

```
python contratos/validate_batch.py lotes/T-fisica-01.json
```

## Pendências

1. Revisão humana de conteúdo.
2. INEP e Inmetro com `verified = parcial`.
3. Os nós "Questões complementares" de Cinemática e de Dinâmica (`nos_complementares` no pacote) não têm texto próprio; os textos dos nós-pai os cobrem.
4. Estática de corpos extensos (torque, alavancas) não tem nó no catálogo e não foi tratada, além do centro de gravidade em `TF01-fisica-0014`. Se houver questões desse tema nos nós complementares, vale avaliar um nó próprio.
