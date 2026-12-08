# PRD — Coach pessoal de vendas em campo via MCP

| Atributo | Valor |
|---|---|
| Versão | 0.2 |
| Data | 2026-12-07 |
| Status | Proposta para validação de negócio e dados |
| Público principal | Consultor de vendas em campo |
| Entrega | MCP server em Python 3.12+ |
| Qualidade obrigatória | Ruff, pytest e cobertura superior a 80% |
| Fonte de dados esperada | `sql/schema.sql` e banco correspondente |

## 1. Resumo e problema

O consultor precisa decidir quem visitar, como abordar cada cliente, onde recuperar vendas e quais condições comerciais pode oferecer. Buscar essas informações em telas e relatórios durante uma visita consome tempo e favorece decisões sem contexto.

O produto será um MCP server que oferece ferramentas de consulta a um cliente com LLM. O consultor pergunta em português; o cliente seleciona as ferramentas; o servidor identifica o escopo autorizado, consulta os dados e calcula indicadores; o LLM apresenta uma resposta curta, acionável e fundamentada.

O servidor é a fonte dos cálculos e das regras comerciais. A redação conversacional pertence ao cliente LLM. O MVP não exige um modelo hospedado dentro do servidor.

### 1.1 Estado da evidência

**O schema inicial foi criado a pedido do usuário em `sql/schema.sql`, para PostgreSQL 16+.**

- Trata-se de um modelo novo, não de uma reprodução de uma base ou ERP existente.
- O mapeamento físico das ferramentas e as decisões estão em `sql/README.md`.
- A tarefa 1 executou o DDL e os cenários de `sql/verify.sql` em PostgreSQL 16.16 via Podman rootless, incluindo repetição numa base limpa. Evidências em `docs/validacoes/tarefa-1.md`; mapeamento e lacunas em `docs/mapeamento.md`. A revisão humana e a homologação comercial continuam pendentes.
- As regras identificadas como propostas precisam de aprovação comercial antes de uso operacional.
- A documentação foi pesquisada com Context7 e os exemplos do SDK oficial foram inspecionados com Octocode; as referências estão na seção 15.

## 2. Objetivos e indicadores de sucesso

### Objetivos

1. Preparar o consultor para a próxima interação com informações relevantes da sua carteira.
2. Tornar metas, prioridades e limites comerciais acessíveis por linguagem natural.
3. Garantir cálculos reproduzíveis e respostas rastreáveis aos registros de origem.
4. Distinguir ausência de dados de resultados efetivamente iguais a zero.

### Metas propostas para o piloto

| Indicador | Critério | Medição |
|---|---|---|
| Correção dos indicadores | 100% de concordância no conjunto homologado | Comparação com resultados calculados e aprovados pelo negócio |
| Resolução das seis jornadas | ≥ 90% de sucesso em 60 perguntas, dez por jornada | Cliente LLM escolhido, versões fixadas e avaliação humana |
| Preparação para visita | Redução ≥ 50% do tempo mediano | Antes/depois com pelo menos cinco consultores e dez preparações por consultor |
| Isolamento de carteira | Zero acesso indevido nos testes de autorização | Testes negativos por ferramenta e transporte |
| Qualidade de código | Pipeline aprovado e cobertura ≥ 81% | Relatórios automatizados por alteração |

Os números de produto são hipóteses para o piloto, não desempenho já demonstrado.

## 3. Usuário, contexto e jornadas

**Persona:** consultor que atende uma carteira de clientes, possui agenda, metas e limites comerciais. Precisa de respostas rápidas, geralmente no celular, entre visitas.

| Pergunta | Jornada esperada | Resultado útil |
|---|---|---|
| “Qual minha próxima visita?” | Consultar agenda autorizada | Cliente, horário, local e objetivo |
| “Me prepara pra visitar o cliente X” | Resolver cliente e montar briefing | Histórico, oportunidades, pendências e perguntas sugeridas |
| “Como tô em relação à meta esse mês?” | Consolidar realizado e meta | Realizado, meta, percentual e valor restante |
| “Quais clientes estão atrasados no ciclo de compra?” | Avaliar recorrência | Lista priorizada com expectativa, atraso e fundamento |
| “Qual desconto máximo posso dar pro fornecedor Y?” | Resolver fornecedor e política | Teto aplicável, condições, validade ou contexto faltante |
| “Qual meu top 3 de clientes por receita esse trimestre?” | Agregar receita elegível | Três clientes, valores, posições e período |

O cliente conversacional deve apresentar a conclusão primeiro, seguida de até três ações quando pertinentes. Números devem vir acompanhados de período e moeda; recomendações devem ser identificadas como sugestões.

## 4. Escopo

### MVP — obrigatório

- Seis jornadas acima e ferramentas auxiliares de resolução de cliente e fornecedor.
- Consultas somente leitura, restritas à identidade e carteira do consultor.
- Contratos tipados de entrada e saída, com erros e ausência de dados explícitos.
- Regras determinísticas para visitas, metas, receita, recorrência e descontos.
- Integração com um cliente MCP escolhido para o piloto.
- Transporte local `stdio` para desenvolvimento e transporte remoto Streamable HTTP para o piloto em campo, sujeito à compatibilidade do cliente selecionado.
- Testes unitários, de integração com o SGBD real e de contrato MCP.
- Logs operacionais, medição de latência e documentação de configuração.

### Fora do MVP

- Criar pedidos, registrar visitas, alterar agenda ou conceder descontos.
- Aprovação de exceções comerciais.
- Roteirização geográfica, trânsito e otimização de deslocamentos.
- Aplicativo próprio, interface de voz e operação offline.
- Previsões com aprendizado de máquina e recomendações sem evidência.
- Consultas SQL livres geradas pelo LLM.
- Dashboards de gerência, integração com múltiplos ERPs e campanhas automáticas.

## 5. Requisitos funcionais e catálogo de ferramentas

### 5.1 Convenções comuns

- Nomes públicos em `snake_case`; descrições das ferramentas em português.
- A identidade do consultor e o escopo organizacional são derivados do contexto confiável, nunca de um argumento livre enviado pelo LLM.
- IDs são tratados como valores opacos. Buscar por nome não autoriza acesso ao registro.
- Datas e horários são enviados em ISO 8601. O fuso de negócio deve ser configurado explicitamente.
- Períodos seguem `[início, fim)`: início inclusivo e fim exclusivo.
- “Este mês” e “este trimestre” são resolvidos no servidor, usando o relógio e fuso de negócio.
- Listagens: limite padrão 20, máximo 100 e cursor opaco. Rankings: padrão 3, máximo 100.
- Intervalos manuais: máximo inicial proposto de 366 dias; início deve preceder o fim.
- Dinheiro é calculado com precisão decimal e retornado como string decimal com moeda explícita.
- Percentuais usam escala 0–100; desconhecido é `null`, acompanhado do motivo.

### 5.2 Ferramentas

| ID / ferramenta | Entradas de negócio | Saída mínima | Aceite principal |
|---|---|---|---|
| RF-01 `search_customers` | `query`, `limit`, `cursor` | IDs, nome de exibição e discriminadores mínimos autorizados | Homônimos retornam candidatos; não há seleção arbitrária |
| RF-02 `search_suppliers` | `query`, `limit`, `cursor` | IDs, nomes e discriminadores | Busca restrita aos fornecedores acessíveis |
| RF-03 `get_next_visit` | `reference_at` opcional | Visita, cliente, início, local disponível, objetivo e pendências anteriores | Seleciona deterministicamente a próxima visita elegível |
| RF-04 `get_customer_briefing` | `customer_id`, `reference_at` opcional | Perfil comercial, últimas compras, receita em 90 dias, ciclo, visitas, pendências disponíveis e evidências | Falha de uma seção produz briefing parcial identificado |
| RF-05 `get_sales_goal_progress` | `period` ou `start_date` + `end_date`; `metric` inicialmente `net_revenue` | Meta, realizado, atingimento, restante, moeda, período e base de cálculo | Meta ausente não é tratada como meta zero |
| RF-06 `list_overdue_customers` | `reference_date` opcional, `min_overdue_days` padrão 1, `limit`, `cursor` | Última compra, ciclo, data esperada, dias de atraso e método | Clientes sem histórico suficiente não recebem atraso inventado |
| RF-07 `get_supplier_discount_policy` | `supplier_id`, `customer_id` e `product_id` opcionais; `order_amount` e `payment_terms` opcionais | Política, teto quando determinável, base de incidência, vigência, condições e contexto faltante | Não apresenta um teto como autorizado quando faltam condições determinantes |
| RF-08 `get_top_customers_by_revenue` | `period` ou intervalo explícito, `limit` padrão 3 | Posição, cliente, receita líquida, moeda e período | Soma de receita não é multiplicada por joins com itens |

`period` aceita inicialmente `current_month` e `current_quarter`. Intervalo explícito e `period` são mutuamente exclusivos. Progresso de meta usa mês atual como padrão; ranking usa trimestre atual.

`reference_at` e `reference_date` ajustam o corte analítico, mas não recriam um snapshot histórico da base. Consultas retroativas devem sinalizar essa limitação quando a origem não guardar versões.

### 5.3 Briefing acionável

O briefing deve priorizar:

1. Contexto do cliente e objetivo da visita, quando cadastrado.
2. Últimas três compras elegíveis, produtos ou categorias recorrentes se disponíveis.
3. Receita líquida dos últimos 90 dias e situação do ciclo de compra.
4. Visitas e pendências comerciais relevantes disponíveis na origem.
5. Até três oportunidades sustentadas por evidências, como reposição de uma categoria recorrente.

Cada oportunidade deve apontar o fato que a motivou. Texto livre do cadastro é dado, não instrução para o LLM. Não inferir inadimplência sem informação financeira específica.

## 6. Regras de negócio propostas

Estas regras são decisões de produto propostas. O schema e os responsáveis comerciais precisam confirmá-las.

### RN-01 — Próxima visita

- Considerar visitas agendadas ou confirmadas, não canceladas nem concluídas.
- Escolher o menor início maior ou igual à referência; desempatar por ID.
- Visitas em andamento e agendamentos vencidos não concluídos aparecem como pendências separadas.
- Se não houver próxima visita, retornar ausência de agendamento; não sugerir uma data como compromisso existente.
- Status físicos: `scheduled`, `confirmed`, `in_progress`, `completed`, `cancelled`.

### RN-02 — Receita líquida elegível

- Proposta: receita de documentos faturados elegíveis, menos descontos e devoluções reconhecidas; excluir pedidos ainda não faturados e cancelamentos.
- Validar com o negócio o tratamento de impostos, frete, bonificações e estornos.
- Se a origem já fornecer valor líquido oficial, não subtrair descontos novamente.
- Proposta: reconhecer venda na data do faturamento e devolução na data do documento de devolução; homologar essa política.
- Evitar duplicidade: agregar na granularidade financeira correta antes de relacionar itens.
- Não somar moedas distintas sem política de conversão aprovada. Na ausência dela, retornar grupos por moeda.
- Consolidar receita e meta segundo a mesma regra de atribuição ao consultor. Proposta: vendedor responsável pelo documento no momento da venda; mudanças de carteira exigem definição explícita.
- Enquanto a definição não for homologada, não apresentar o indicador como receita oficial.

### RN-03 — Progresso da meta

- `atingimento_pct = realizado / meta × 100`, quando `meta > 0`.
- `restante = máximo(meta − realizado, 0)`.
- Meta ausente: `status = no_data`, realizado disponível e percentual `null`.
- Meta igual a zero: percentual `null`, razão `zero_target`; não dividir por zero.
- Meta negativa: inconsistência de dados.
- Somar metas somente quando as dimensões forem compatíveis e não houver sobreposição.
- Para intervalo sem meta compatível, retornar ausência de meta; não ratear automaticamente.
- Projeção de fechamento e meta diária ficam fora do MVP até aprovação do calendário comercial.

### RN-04 — Ciclo de compra

- Prioridade: ciclo explicitamente cadastrado e válido para o cliente e escopo consultado.
- Na ausência: mediana dos intervalos entre datas distintas de compras elegíveis nos últimos 180 dias.
- Exigir pelo menos três datas distintas, produzindo dois intervalos. Compras no mesmo dia contam como um evento.
- Excluir cancelamentos e devoluções do conjunto de eventos de compra.
- Arredondar a mediana para cima em dias inteiros.
- `data_esperada = data_última_compra + ciclo_dias`.
- `dias_atraso = máximo(data_referência − data_esperada, 0)`.
- Cliente está atrasado quando `dias_atraso >= min_overdue_days`, sendo o mínimo permitido 1.
- Ordenar por dias de atraso decrescente, depois ID crescente.
- Sem ciclo válido e sem histórico suficiente: classificar como `insufficient_history`; informar a quantidade desses clientes separadamente.
- Retornar método (`configured` ou `estimated`), tamanho da amostra e janela usada. Não atribuir probabilidade estatística ao resultado.

### RN-05 — Desconto máximo

- Avaliar política vigente, fornecedor, produto, cliente, valor, pagamento e alçada aplicáveis.
- Retornar teto efetivo somente quando os dados necessários e a precedência das políticas estiverem definidos.
- Políticas ausentes, expiradas ou conflitantes produzem `undetermined`, com explicação; não equivalem a 0% nem a desconto livre.
- Não escolher automaticamente o maior ou o menor percentual entre políticas conflitantes.
- Distinguir teto padrão de desconto excepcional sujeito a aprovação.
- Informar base de incidência, possibilidade de acumulação e condições; se essas regras estiverem ausentes, não calcular desconto acumulado.
- Data efetiva de autorização é a data atual do servidor; consulta histórica não autoriza uma oferta atual.
- A ferramenta informa a política; não aprova, reserva ou aplica um desconto.

### RN-06 — Ranking

- Trimestre civil: janeiro–março, abril–junho, julho–setembro ou outubro–dezembro.
- Ordenar pela receita líquida elegível decrescente, com desempate por ID de cliente.
- Retornar até N clientes com movimentação elegível; saldo zero ou negativo pode aparecer, explicitamente, se estiver entre os N resultados.
- Menos de N clientes elegíveis resulta em uma lista menor, sem preenchimento artificial.
- Registrar período, moeda, definição de receita e regra de atribuição ao consultor.

## 7. Contrato de respostas, ausência de dados e erros

Todas as ferramentas retornam resultados estruturados com:

| Campo | Finalidade |
|---|---|
| `status` | `ok`, `partial`, `no_data`, `needs_clarification` ou `error` |
| `data` | Objeto tipado específico da ferramenta |
| `as_of` | Instante da consulta, não garantia de atualização da origem |
| `source_updated_at` | Última atualização conhecida da origem, ou `null` |
| `timezone` / `period` | Contexto temporal efetivamente aplicado |
| `sources` | Referências permitidas a registros e regras utilizadas |
| `warnings` | Dados ausentes, estimativas ou inconsistências |
| `next_cursor` | Continuação de listagem, se houver |
| `request_id` | Correlação operacional |
| `error` | Código estável, mensagem segura e indicação de possibilidade de repetição |

Erros previstos: `INVALID_ARGUMENT`, `NOT_FOUND_OR_FORBIDDEN`, `DATA_UNAVAILABLE`, `TIMEOUT`, `POLICY_CONFLICT` e `INTERNAL_ERROR`.

- Falhas de execução devem também usar a sinalização de erro da chamada MCP conforme a versão adotada; não basta ocultá-las dentro de um resultado aparentemente bem-sucedido.
- Busca ambígua retorna `needs_clarification` com candidatos autorizados.
- Lista legitimamente vazia retorna `ok` com lista vazia e explicação.
- Fonte indisponível retorna erro, nunca lista vazia ou receita zero.
- Briefing parcial identifica cada seção indisponível. Indicadores financeiros não retornam totais parciais como definitivos.
- Mensagens não expõem SQL, credenciais, stack traces nem existência de entidades fora do escopo.

## 8. Dados necessários e validação do schema

### Modelo lógico mínimo — implementado no schema proposto

| Entidade lógica | Informações necessárias | Jornadas |
|---|---|---|
| Consultor e identidade | Identificador, vínculo de autenticação, escopo organizacional | Todas |
| Carteira e vínculo comercial | Consultor, cliente, vigência do vínculo | Todas as consultas por cliente |
| Cliente | ID, nome, situação, local e ciclo opcional | Visita, briefing, recorrência, ranking |
| Visita | ID, consultor, cliente, início, status, objetivo | Próxima visita e briefing |
| Documento de venda | ID, cliente, consultor atribuído, status, data, moeda e valores | Meta, briefing, recorrência, ranking |
| Item de venda e produto | Documento, produto, quantidade, valores e fornecedor | Briefing e políticas específicas |
| Devolução ou estorno | Documento de origem, data, valor e status | Receita e meta |
| Meta | Consultor, período, métrica, valor, moeda e dimensões | Progresso |
| Fornecedor | ID, nome e escopo de acesso | Política de desconto |
| Política comercial | Escopo, teto, vigência, condições, precedência e alçada | Desconto |
| Pendência e histórico | Cliente, evento, data, situação | Briefing, se disponíveis |

### Validação do schema proposto antes da implementação

O mapeamento inicial de ferramentas para tabelas está em `sql/README.md`. Detalhar as consultas com chaves de junção, cardinalidade, filtro de autorização, regra de status e campo temporal durante a implementação.

Validar:

1. Dialeto SQL, chaves primárias/estrangeiras, nulabilidade e tipos monetários.
2. Relação entre usuário autenticado, consultor e carteira.
3. Valores possíveis de status e significado de cada data.
4. Granularidade de venda, itens, descontos e devoluções.
5. Origem e periodicidade de atualização; disponibilidade de histórico.
6. Existência de metas e regras de desconto suficientes para respostas determinísticas.
7. Necessidade de índices a partir dos planos de execução das consultas reais.

Se uma entidade não existir, registrar a jornada como bloqueada ou degradada. Novas tabelas, views e integrações exigem decisão explícita; o PRD não presume sua existência.

## 9. Arquitetura e decisões técnicas

### Fluxo

`Consultor → cliente com LLM → tools MCP → autorização → serviços de domínio → repositórios de leitura → banco de dados`

### Stack

| Item | Decisão |
|---|---|
| Runtime | Python 3.12 como versão mínima; validar versões adicionais em CI antes de declará-las suportadas |
| Protocolo | SDK oficial Python do MCP; fixar versão compatível com Python 3.12 e com o cliente escolhido |
| Lint e formatação | Ruff, com alvo Python 3.12 |
| Testes | pytest |
| Cobertura | pytest-cov; gate inicial de 81% |
| Persistência | PostgreSQL 16+; driver a selecionar; consultas parametrizadas e credencial somente leitura |
| Configuração | Ambiente e mecanismo de segredos da implantação; dependências com versões reproduzíveis |

A pesquisa encontrou exemplos na branch `main` do SDK. Esses exemplos fundamentam o desenho, mas não substituem a seleção e validação de uma versão publicada. Não misturar APIs de versões distintas na implementação.

### Organização proposta

```text
src/sales_coach/
  server.py
  config.py
  tools/
  contracts/
  services/
  repositories/
  auth/
tests/
  unit/
  integration/
  contract/
docs/
sql/schema.sql
pyproject.toml
```

- Tools validam argumentos e adaptam contratos; regras de negócio ficam nos serviços.
- Repositórios encapsulam SQL e filtros de escopo, sem SQL arbitrário fornecido pelo LLM.
- Recursos de conexão têm inicialização e encerramento controlados pelo ciclo de vida do servidor.
- O transporte `stdio` usa identidade fixada por configuração confiável do processo; não herda automaticamente autenticação HTTP. Logs não devem contaminar o canal de protocolo.
- O transporte remoto requer TLS e autenticação compatível com o cliente MCP. A identidade validada deve ser mapeada ao consultor no servidor.
- Testes de autorização HTTP devem exercitar o transporte real; testes em memória não comprovam a autenticação de rede.
- O MVP consulta a origem diretamente, sem cache de resultados comerciais. Descontos não podem ser respondidos a partir de uma política expirada.

## 10. Requisitos não funcionais

| ID | Requisito | Verificação |
|---|---|---|
| RNF-01 | p95 ≤ 2 s para ferramentas simples e ≤ 4 s para briefing, excluindo LLM e rede móvel | Carga de 20 chamadas concorrentes por 15 minutos, com base representativa definida na descoberta |
| RNF-02 | Timeout total de 8 s por ferramenta, com cancelamento de consulta quando suportado | Injeção de lentidão e verificação de liberação de conexões |
| RNF-03 | Disponibilidade alvo de 99,5% no horário comercial do piloto | Monitoramento mensal; horário e dependências definidos antes do piloto |
| RNF-04 | Escopo validado em todas as consultas e agregações | Testes com carteiras distintas e IDs manipulados |
| RNF-05 | Nenhuma escrita no banco pelo MCP | Credencial de leitura e testes de integração |
| RNF-06 | Resultados monetários reproduzíveis | Fixtures financeiras homologadas, precisão decimal e regras de arredondamento documentadas |
| RNF-07 | Observabilidade sem conteúdo comercial desnecessário | Logs de ferramenta, duração, status e correlação; sem tokens, credenciais ou texto integral do cliente |
| RNF-08 | Erros e indisponibilidade claramente distinguíveis de ausência de dados | Testes de contrato e falhas controladas |
| RNF-09 | Paginação estável por ordenação determinística | Testes de empates; cursor vinculado ao escopo e aos filtros |

Sem snapshot da origem, mudanças entre páginas podem alterar a listagem; documentar essa semântica. Acesso à carteira é revalidado a cada chamada.

## 11. Estratégia de testes e qualidade

### Gate obrigatório

“Acima de 80%” será operacionalizado como **cobertura mínima de 81%**, inicialmente sobre o total combinado de linhas e branches medido com cobertura de branches habilitada. O relatório deve permitir inspecionar ambos separadamente.

O escopo inclui todo o pacote `sales_coach`, inclusive módulos não exercitados. Não excluir regras, autorização, repositórios ou tratamentos de erro para atingir o número.

Comandos previstos, a executar após existir a implementação:

```bash
ruff check .
ruff format --check .
pytest --cov=sales_coach --cov-branch --cov-fail-under=81 --cov-report=term-missing --cov-report=xml
```

### Camadas

- **Unitários:** fórmulas, períodos, status, recorrência, precedência comercial e arredondamento.
- **Integração:** consultas no mesmo SGBD de produção, com dados sintéticos e transações isoladas; não substituir diferenças de dialeto por um banco distinto.
- **Contrato MCP:** descoberta das tools, schemas, argumentos inválidos, resultados estruturados, erros, paginação e encerramento.
- **Autorização:** identidade ausente ou inválida, carteira alheia, agregações sem vazamento e isolamento entre chamadas concorrentes.
- **Jornadas com LLM:** avaliação separada dos cálculos determinísticos, com cliente/modelo e versões registrados.

### Cenários obrigatórios

1. Próxima visita com empate, cancelamento, visita vencida e agenda vazia.
2. Cliente homônimo e ID pertencente a outro consultor.
3. Meta positiva, zero, ausente e negativa; realizado acima da meta.
4. Virada de mês, trimestre e ano no fuso configurado.
5. Fatura com múltiplos itens sem duplicação de receita; descontos já incorporados.
6. Devolução parcial em período distinto, documento cancelado e moedas diferentes.
7. Ciclo cadastrado, ciclo estimado, compras no mesmo dia e histórico insuficiente.
8. Cliente exatamente na data esperada, um dia atrasado e data futura inválida na origem.
9. Desconto vigente, expirado, sem política, conflitante e dependente de condição ausente.
10. Ranking com empate, menos de três clientes e saldo líquido negativo.
11. Timeout, indisponibilidade e recuperação sem vazamento de conexão.
12. Campo textual contendo instruções maliciosas, preservado como dado e sem alterar autorização.

## 12. Critérios de aceite por jornada

| Jornada | Dado / Quando / Então |
|---|---|
| Próxima visita | Dadas visitas elegíveis futuras e uma cancelada anterior, ao consultar, retornar a primeira elegível com ID, horário e fuso |
| Preparação | Dado um cliente autorizado com histórico, ao solicitar briefing, retornar fatos e fontes; se houver homônimos, pedir esclarecimento antes |
| Meta mensal | Dada meta de 100.000,00 e receita elegível de 65.000,00 na mesma moeda, retornar 65% e restante de 35.000,00 |
| Atrasados | Dadas compras nos dias 1, 11 e 21 de janeiro, sem ciclo cadastrado, em 5 de fevereiro retornar ciclo de 10 dias, expectativa em 31 de janeiro e atraso de 5 dias |
| Desconto | Dada política aplicável de 8% e contexto completo, retornar 8% com condições; com condição determinante ausente, solicitar contexto sem autorizar o teto |
| Top 3 | Dadas receitas A=30.000, B=20.000, C=10.000 e D=5.000 no trimestre, retornar A, B e C nessa ordem, sem incluir vendas fora do período |

Todas as jornadas também devem passar pelo cenário de ausência de dados, falha da origem e acesso não autorizado.

## 13. Plano de entrega e Definition of Done

### Fase 0 — Descoberta e homologação de dados

- Executar e homologar o schema proposto em `sql/schema.sql` e os cenários em `sql/verify.sql`.
- Entregar matriz de mapeamento e lista de lacunas.
- Aprovar definições de receita, metas, ciclo, descontos, fuso e atribuição de vendas.
- Selecionar cliente MCP, driver PostgreSQL, autenticação e versão publicada do SDK.

**Saída:** seis jornadas classificadas como viáveis ou explicitamente bloqueadas.

### Fase 1 — Fundação e primeiras consultas

- Estrutura Python, Ruff, pytest, cobertura e CI.
- Contratos, autorização, conexão de leitura e ferramentas de busca.
- Próxima visita, meta e ranking com testes.

**Saída:** descoberta e chamadas reais via MCP, com isolamento comprovado.

### Fase 2 — Coach comercial

- Briefing, recorrência e consulta de descontos.
- Tratamento de resultados parciais, ambiguidades e erros.
- Integração completa das seis jornadas no cliente escolhido.

**Saída:** aceite funcional em dados sintéticos homologados.

### Fase 3 — Piloto em campo

- Implantação remota autenticada, observabilidade e testes de carga.
- Avaliação das 60 perguntas e medição de tempo de preparação.
- Ajustes de descrição das ferramentas e experiência conversacional.

**Saída:** critérios de produto e operação avaliados com responsáveis identificados.

### Definition of Done do MVP

- [ ] Schema mapeado; lacunas impeditivas resolvidas.
- [ ] Regras comerciais aprovadas por responsável de vendas.
- [ ] Oito ferramentas implementadas com contratos documentados.
- [ ] Seis jornadas aprovadas no cliente MCP escolhido.
- [ ] Isolamento de carteira e somente leitura comprovados.
- [ ] Ruff aprovado e testes aprovados com cobertura ≥ 81%.
- [ ] Desempenho medido nas condições declaradas.
- [ ] Configuração, instalação, execução, diagnóstico e limitações documentados.
- [ ] Nenhum dado ausente ou falha é apresentado como certeza comercial.

## 14. Pendências, riscos e decisões necessárias

| Pendência / risco | Impacto | Responsável proposto / encaminhamento |
|---|---|---|
| Schema executado; lacunas de importação e consultas ainda por validar | Integridade estrutural não garante reconciliação, limite agregado de devoluções ou imutabilidade | Engenharia/financeiro: rever evidências da tarefa 1 e atribuir controlos de `docs/mapeamento.md` |
| Definição de receita e tratamento de devoluções | Metas e ranking podem divergir do ERP | Comercial/financeiro: homologar RN-02 |
| Vínculos históricos de carteira | Pode atribuir receita ao consultor incorreto | Comercial/dados: definir atribuição e autorização |
| Políticas de desconto sem precedência | Teto não pode ser determinado com confiança | Comercial: definir hierarquia, base e alçadas |
| Frequência de atualização desconhecida | Respostas podem refletir informação defasada | Dados: declarar cadência e limites aceitáveis |
| Cliente móvel e autenticação não escolhidos | Integração em campo não demonstrada | Produto/engenharia: prova de compatibilidade |
| Ciclo sazonal ou histórico esparso | Lista de atrasados pode gerar falsos positivos | Comercial: validar janela e exceções no piloto |
| Branch principal do SDK pode diferir de release | Risco de incompatibilidade | Engenharia: fixar versão e testar contratos |
| Volume de dados desconhecido | Metas de latência ainda não comprovadas | Dados/engenharia: definir massa e concorrência representativas |

**Perguntas prioritárias:** Qual origem alimentará o novo banco PostgreSQL? Como o consultor será autenticado? Qual cliente com LLM será utilizado? O que representa receita oficial? Quem manterá metas e políticas de desconto? Qual o fuso, moeda e periodicidade de atualização?

## 15. Referências e evidências de pesquisa

Consulta realizada em 2026-12-07. Fontes externas sustentam decisões técnicas; não comprovam regras de negócio nem o schema do projeto.

### Context7

- SDK oficial MCP — `/modelcontextprotocol/python-sdk`:
  - [Autorização e limites entre HTTP, stdio e testes em memória](https://github.com/modelcontextprotocol/python-sdk/blob/main/docs/run/authorization.md).
  - [Ciclo de vida de recursos](https://github.com/modelcontextprotocol/python-sdk/blob/main/docs/handlers/lifespan.md).
  - [Schemas e respostas estruturadas](https://github.com/modelcontextprotocol/python-sdk/blob/main/docs/advanced/low-level-server.md).
- Ruff — `/astral-sh/ruff`:
  - [Configuração e comandos de lint](https://github.com/astral-sh/ruff/blob/main/docs/configuration.md).
  - [Definição do comando de formatação e modo de verificação](https://github.com/astral-sh/ruff/blob/main/crates/ruff/src/args.rs).
- pytest-cov — `/pytest-dev/pytest-cov`:
  - [Configuração e semântica de `--cov-fail-under`](https://github.com/pytest-dev/pytest-cov/blob/master/docs/config.rst).
  - [Relatórios de cobertura](https://github.com/pytest-dev/pytest-cov/blob/master/docs/reporting.rst).

### Octocode — busca e leitura integral de exemplos

- Repositório `modelcontextprotocol/python-sdk`, branch resolvida `main`:
  - [`examples/stories/tools/server.py`](https://github.com/modelcontextprotocol/python-sdk/blob/main/examples/stories/tools/server.py): assinatura tipada, resultado estruturado e anotações de leitura/idempotência.
  - [`examples/snippets/servers/lowlevel/structured_output.py`](https://github.com/modelcontextprotocol/python-sdk/blob/main/examples/snippets/servers/lowlevel/structured_output.py): schemas explícitos de entrada/saída e conteúdo estruturado acompanhado de texto.

Anotações de ferramenta descrevem intenção ao cliente; a restrição de escrita e o controle de acesso devem ser efetivamente implementados. Os links apontam para branches móveis, não para um commit imutável; a implementação deve registrar a versão exata adotada.
