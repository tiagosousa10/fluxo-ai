# Mapeamento de dados — tarefa 1

Estado: **pronto para revisão técnica e comercial**, sem homologação de negócio.
Referência: PRD v0.2, RF-01–RF-08 e RN-01–RN-06.

O DDL foi executado em PostgreSQL 16.16. O catálogo observado contém 13 tabelas,
uma view, 160 colunas incluindo a view, 87 constraints, 39 índices e 13 triggers.
As evidências, comandos e limites estão em
[validação da tarefa 1](validacoes/tarefa-1.md).
Os nomes abaixo pertencem ao namespace `sales_coach`.

**Confirmado** significa observado no schema aplicado ou nos cenários SQL.
**Proposta** significa regra do PRD a implementar e homologar; não implica
que já exista um servidor MCP, autorização ou importador funcional.

## 1. Identidade e autorização comuns

Aplicáveis a todas as oito ferramentas:

- **A1 — identidade confiável:** resolver `consultants.auth_issuer` e
  `consultants.auth_subject` no contexto autenticado, exigindo
  `consultants.active = true`. O vínculo deve resultar num único
  `consultants.id` e `consultants.organization_id`. O DDL só torna o par
  emissor/subject único **dentro da organização**; a resolução entre
  organizações precisa de contexto confiável ou de rejeição da ambiguidade.
  Nenhum destes valores pode ser escolhido por argumentos livres do LLM.
- **A2 — organização:** filtrar `organization_id` em todas as tabelas
  consultadas e na view; para `organizations`, comparar `organizations.id`.
  Cada junção entre entidades inclui a igualdade de organização.
- **A3 — carteira atual:** usar `EXISTS` sobre `customer_assignments`, com
  `customer_assignments.customer_id = customers.id`,
  `customer_assignments.consultant_id` igual ao consultor autenticado,
  `customer_assignments.valid_from <= instante_da_chamada` e
  `customer_assignments.valid_until IS NULL` ou fim maior que esse instante.
  Revalidar em cada chamada e agregação. A referência analítica retroativa
  não restaura autorização de uma carteira antiga.
- **A4 — autoria operacional:** visitas e pendências devem respeitar também
  `visits.consultant_id` e `customer_followups.consultant_id`. Carteira atual
  não torna automaticamente visíveis notas de outro consultor; essa eventual
  partilha depende de decisão de negócio.
- **A5 — receita histórica:** a view expõe o vendedor do documento em
  `revenue_events.consultant_id`, herdado de `sales.consultant_id`.
  Para metas/ranking, a proposta é atribuição histórica **intersetada com A3**.
  A visibilidade de compras no briefing/ciclo após transferência precisa de
  homologação explícita. Não substituir silenciosamente o vendedor histórico
  pelo titular atual. Enquanto pendente, não apresentar receita como oficial.
- **A6 — fornecedores:** conforme o modelo proposto, todos os fornecedores da
  organização são acessíveis. Um cliente opcional recebido pela ferramenta
  de desconto exige A3 antes de procurar políticas; um produto exige vínculo
  ao fornecedor e à organização. Não revelar um cliente alheio em condições
  ou políticas específicas.

**Confirmado:** FKs compostas protegem referências entre organizações; a
exclusão temporal impede duas carteiras simultâneas para o mesmo cliente.
**Não implementado:** isolamento de leitura por consultor, conta MCP apenas
SELECT, autenticação e autorização de rede. Não existem políticas RLS no DDL.
Os testes de integridade referencial não demonstram isolamento do MCP.

## 2. Junções e cardinalidade

Em todas as junções abaixo, além do ID, comparar as colunas `organization_id`
das duas entidades. As cardinalidades são do pai para os filhos; um pai pode
ter zero filhos. `EXISTS` é preferido para autorização, sem multiplicar linhas.

| Ref. | Chaves exatas | Cardinalidade e utilização |
| --- | --- | --- |
| J1 | `organizations.id` = `consultants.organization_id` | 1:N; organização do consultor autenticado |
| J2 | `customers.id` = `customer_assignments.customer_id`; `consultants.id` = `customer_assignments.consultant_id` | Cliente 1:N vínculos ao longo do tempo, 0..1 vigente; consultor 1:N vínculos |
| J3 | `customers.id` = `visits.customer_id`; `consultants.id` = `visits.consultant_id` | Ambos 1:N visitas; cada visita tem um cliente e um consultor |
| J4 | `customers.id` = `sales.customer_id`; `consultants.id` = `sales.consultant_id` | Ambos 1:N vendas; consultor da venda é histórico |
| J5 | `sales.id` = `sale_items.sale_id`; `products.id` = `sale_items.product_id` | Venda 1:N itens; produto 1:N itens; linha única por organização, venda e `sale_items.line_number` |
| J6 | `suppliers.id` = `products.supplier_id` | Fornecedor 1:N produtos |
| J7 | `sales.id` = `sales_returns.sale_id` | Venda 1:N devoluções; não somar cabeçalho depois deste join |
| J8 | `customers.id` = `revenue_events.customer_id`; `consultants.id` = `revenue_events.consultant_id` | Ambos 1:N eventos; a view não define PK/FK própria, a origem está nas FKs de vendas/devoluções |
| J9 | `consultants.id` = `sales_goals.consultant_id` | Consultor 1:N metas por período/moeda; agregar metas e receita separadamente antes de combinar |
| J10 | `suppliers.id` = `discount_policies.supplier_id`; `products.id` = `discount_policies.product_id` **e** `products.supplier_id` = `discount_policies.supplier_id`; `customers.id` = `discount_policies.customer_id` | Fornecedor 1:N políticas; produto/cliente opcionais, N:0..1 em cada política. NULL significa escopo geral, não ausência de autorização |
| J11 | `customers.id` = `customer_followups.customer_id`; `consultants.id` = `customer_followups.consultant_id` | Ambos 1:N pendências |
| J12 | `sales.id` = `revenue_events.sale_id`; `sales_returns.id` = `revenue_events.return_id` | Evento N:1 venda; evento de devolução 1:1 devolução, venda tem `return_id` NULL. Apenas enriquecimento/proveniência, sem ligar itens antes de somar |

A view tem uma linha positiva por venda faturada e uma negativa por devolução
contabilizada de venda ainda faturada. Referência lógica de evento:
organização + `revenue_events.event_type` + `revenue_events.sale_id` +
`revenue_events.return_id` quando aplicável. Não tratar `sale_id` sozinho como
identificador único do evento.

## 3. Matriz ferramenta → dados

Todas as linhas incluem A1/A2. As entradas e saídas são as do PRD; esta matriz
não acrescenta argumentos de identidade nem autoriza novas ferramentas.

| Ferramenta | Tabelas/view e junções | Filtros e status propostos | Tempo, granularidade e lacunas |
| --- | --- | --- | --- |
| RF-01 `search_customers` | `customers`, `customer_assignments`; J2 | A3; pesquisa em `customers.name`, discriminadores `customers.city` e `customers.external_code`; proposta de busca operacional só com `customers.active = true` | Carteira no instante real da chamada; ordenar nome + `customers.id`; homónimos permanecem candidatos. Confirmar política de inativos (G08) |
| RF-02 `search_suppliers` | `suppliers`; A6 | Organização; proposta de `suppliers.active = true`; `suppliers.name`, `suppliers.external_code` e `suppliers.id` | Ordenação nome + ID; não inventar carteira de fornecedores inexistente. Confirmar inativos (G08) |
| RF-03 `get_next_visit` | `visits`, `customers`, `customer_assignments`; J2/J3; pendências comerciais opcionais por J11 | A3/A4; `visits.status` em `scheduled`, `confirmed`; `visits.starts_at >= referência`; ordenar início + `visits.id` | `visits.location`, `visits.objective`, `customers.address`, `customers.city`; `in_progress` e agendamentos vencidos em lista separada. Ausência de localização é explícita; visita só tem `outcome`, não um histórico versionado (G07/G10) |
| RF-04 `get_customer_briefing` | `customers`, `customer_assignments`, `sales`, `sale_items`, `products`, `suppliers`, `visits`, `customer_followups`, `revenue_events`; J2–J8/J11/J12 | A3/A4/A5; compras `sales.status = invoiced`; devoluções elegíveis via view; pendências `customer_followups.status = open`; visitas por seção, preservando o status | Últimas três vendas por `sales.invoiced_at` e `sales.id`; receita de 90 dias por `revenue_events.occurred_at`; itens/categorias separados da soma financeira. Situação do ciclo pela RN-04, como em RF-06: usar `customers.purchase_cycle_days` se válido; senão, estimar com compras elegíveis até à referência do briefing. Se não houver histórico suficiente para estimar, indicar `insufficient_history`. Perfil em `customers.commercial_notes`; categorias em `products.category`; pendências por `customer_followups.due_at`. Falhas isoladas produzem seção indisponível. G01–G05/G07/G10 |
| RF-05 `get_sales_goal_progress` | `sales_goals`, `revenue_events`, `customers`, `customer_assignments`; J2/J8/J9 | A3/A5; `sales_goals.consultant_id` do contexto, `sales_goals.metric = net_revenue`; receita e meta agrupadas por moeda | Meta em `[sales_goals.starts_on, sales_goals.ends_on)`; realizado em `[início, fim)` por `revenue_events.occurred_at`; mesma atribuição, moeda e período. Meta ausente ≠ zero; não fazer join N:N de metas/eventos. G01–G05/G08/G11 |
| RF-06 `list_overdue_customers` | `customers`, `customer_assignments`, `sales`; J2/J4 | A3/A5; compras `sales.status = invoiced`; devoluções não são eventos de compra; compras futuras inválidas sinalizadas | `customers.purchase_cycle_days` válido prevalece; senão datas locais distintas de `sales.invoiced_at` nos últimos 180 dias, mínimo três datas, mediana arredondada para cima. Última compra é consultada separadamente da janela de estimação, sobretudo com ciclo cadastrado e compra mais antiga. Sem histórico suficiente, estado explícito. G05/G07/G08 |
| RF-07 `get_supplier_discount_policy` | `discount_policies`, `suppliers`, `products`, `customers`, `customer_assignments`; J2/J6/J10 | A3 quando cliente informado, A6; `discount_policies.active = true`, escopo por fornecedor/produto/cliente, moeda, montante, pagamento | Avaliar a vigência no instante atual do servidor, sem truncar para data: `discount_policies.valid_from` é inclusivo e `discount_policies.valid_until` é exclusivo (NULL significa sem fim definido). Comparar `discount_policies.min_order_amount`, `discount_policies.max_order_amount`, `discount_policies.payment_terms`. Teto em `discount_policies.max_discount_pct` só com precedência e contexto completos; G06/G08 |
| RF-08 `get_top_customers_by_revenue` | `revenue_events`, `customers`, `customer_assignments`; J2/J8 | A3/A5; elegibilidade da view; agrupar por cliente e `revenue_events.currency`; desempatar por `customers.id` | `[início, fim)` em `revenue_events.occurred_at`; padrão trimestre civil, N=3, máximo 100. Somar `revenue_events.amount` uma vez; saldo zero/negativo pode aparecer. Nunca juntar itens à soma. G01–G05/G07/G08 |

Para as seis jornadas, há entidades estruturais suficientes para um protótipo.
Visitas e preparação têm localização/histórico limitados; metas e ranking
dependem de homologação financeira; ciclo depende de dados e atribuição;
desconto deve responder `undetermined` quando as lacunas impedirem um teto.
**Nenhuma jornada está homologada para piloto com dados reais.**

## 4. Status e semântica temporal

| Entidade | Valores confirmados e utilização |
| --- | --- |
| `visits.status` | `scheduled`, `confirmed`, `in_progress`, `completed`, `cancelled`; só os dois primeiros concorrem à próxima visita |
| `sales.status` | `draft`, `invoiced`, `cancelled`; só `invoiced` entra na receita/compra elegível |
| `sales_returns.status` | `draft`, `posted`, `cancelled`; só `posted` com venda `invoiced` entra na view |
| `customer_followups.status` | `open`, `resolved`, `cancelled`; `resolved` exige `customer_followups.resolved_at` |
| `sales_goals.metric` | Só `net_revenue`; `sales_goals.target_amount >= 0`; meta zero permitida, negativa rejeitada |
| Entidades com `active` | `consultants.active`, `customers.active`, `suppliers.active`, `products.active`, `discount_policies.active`; regras de visibilidade histórica de inativos ainda precisam de homologação |

- Instantes são `timestamptz`; metas usam `date`. Interpretar calendário
  mensal/trimestral e datas de compra no fuso de `organizations.timezone`.
  A fixture usa Europe/Lisbon/EUR, mas não confirma essas escolhas para o piloto.
- A janela financeira é `[início, fim)`; devoluções usam
  `sales_returns.recognized_at`, não a data de faturamento da venda original.
- `visits.ends_at`, `customer_followups.due_at` e vários dados de localização
  são opcionais. Não substituir campos desconhecidos por valores inventados.
- As 13 tabelas têm `created_at`, `updated_at` e `source_updated_at`.
  `updated_at` é tocado na persistência local; `source_updated_at` admite NULL.
  Nenhum destes campos é um snapshot ou prova de sincronização completa.
- A view `revenue_events` **não** expõe esses três campos. Caso se precise de
  proveniência temporal, usar J12 com vendas/devoluções, mantendo a
  granularidade financeira e a ausência de atualização conhecida.
- `reference_at`/`reference_date` cortam a análise, não reconstroem versões
  antigas. A proposta exata de limites de dia e de intervalos de 90/180 dias
  deve ser fixada com o relógio/fuso nas tarefas 2 e 6.

## 5. Dinheiro, agregação e metas

- **Confirmado:** `sales.net_amount` é gerado por bruto menos desconto.
  `sale_items.net_amount` é gerado por quantidade × preço arredondado a duas
  casas, menos desconto. Dinheiro do cabeçalho/devoluções/metas é
  `numeric(18,2)`, quantidade `numeric(18,3)`, preço unitário `numeric(18,4)`
  e teto percentual `numeric(5,2)`.
- **Confirmado:** `revenue_events.amount` já inclui o desconto das vendas e o
  sinal negativo das devoluções. Não subtrair qualquer um deles novamente.
  Somar eventos antes de enriquecer com relações 1:N.
- **Proposta RN-02:** `sales.tax_amount` e `sales.freight_amount` ficam fora da
  receita do MVP; tratamento oficial e arredondamento precisam de homologação.
  Agrupar por moeda; não converter moedas sem política aprovada.
- **Confirmado:** a exclusão de metas impede períodos sobrepostos para a mesma
  organização/consultor/métrica/moeda. O modelo não tem dimensão equipa,
  fornecedor ou categoria para metas. Não introduzir essas dimensões a partir
  de exemplos genéricos do backlog.
- Somar apenas metas compatíveis que cubram o período requerido; não ratear
  metas parciais nem tratar lacunas de cobertura como meta completa.
- `sales.currency` é herdada por devoluções na view. A mutabilidade demonstrada
  em G03 significa que uma alteração posterior pode reescrever a apresentação
  histórica, inclusive das devoluções.

## 6. Origem, atualização e responsabilidades

| Tema | Estado observado | Responsável proposto / decisão necessária |
| --- | --- | --- |
| Origem real | **Pendente:** schema novo, sem ERP identificado, contrato de extração ou integração implementada | Produto + dados: identificar sistema, acesso e proprietário na tarefa 2 |
| Origem usada na validação | **Confirmado:** fixtures sintéticas em `sql/verify.sql` e `sql/verify_gaps.sql`, revertidas no fim | Engenharia: manter cenários e evidências |
| Cadência, atraso aceitável e reconciliação de cargas | **Pendente:** sem frequência, watermark ou SLA acordados; timestamps locais não os substituem | Dados + comercial: acordar carga inicial/incremental, limites de atraso e alerta |
| Reconciliação itens ↔ cabeçalho (G01) | **Pendente:** DDL não garante; importador ainda inexistente | Engenharia de integração, com validação do financeiro; nome a confirmar |
| Limite agregado de devoluções (G02) | **Pendente:** verificar total contabilizado, incluindo concorrência, na transação de importação | Engenharia de integração + financeiro; nome a confirmar |
| Imutabilidade financeira (G03/G04) | **Pendente:** proteger documento contabilizado e definir correção/estorno | Financeiro define procedimento; engenharia de integração aplica; nomes a confirmar |
| Atualização de metas, carteira e políticas | **Pendente:** origem, responsáveis e vigência operacional por definir | Comercial + dados; nomes a confirmar |

Os três controlos financeiros devem ser garantidos pela **camada de
escrita/importação**, numa transação com bloqueio da venda, conforme
`sql/README.md`. O MCP é somente leitura e não pode suprir esses controlos.
A técnica de concorrência e a localização final das garantias dependem da
arquitetura de importação a acordar; não há garantia implementada por esta tarefa.

## 7. Lacunas e encaminhamento

Severidade refere-se ao impacto no uso operacional, não a uma falha desta
execução de DDL. Nomes de responsáveis e aprovações continuam pendentes.

| ID / severidade | Evidência e impacto | Responsável proposto | Estado e próximo passo |
| --- | --- | --- | --- |
| G01 / crítica | **Reproduzido:** venda faturada de 100 aceita item de 40; somas divergentes | Integração + financeiro | Aberta; homologar reconciliação e bloquear faturamento/importação inconsistente |
| G02 / crítica | **Reproduzido:** duas devoluções `posted` de 60 sobre venda de 100; view resulta em -20 | Integração + financeiro | Aberta; garantir limite agregado por venda, com teste concorrente no futuro importador |
| G03 / crítica | **Reproduzido:** alteração de venda faturada para 200 USD muda saldo e moeda das devoluções | Integração + financeiro | Aberta; impedir mutação financeira e definir mecanismo de correção |
| G04 / alta | **Inspeção do DDL/view:** não há garantia de venda faturada/data coerente ao inserir devolução, nem bloqueio de cancelamento de venda com devoluções; a view filtra pelo status atual da venda | Integração + financeiro | Aberta; testar transições e definir procedimento antes de cargas reais; não exercitado dinamicamente nesta tarefa |
| G05 / alta | **Inspeção:** identidade única só por organização; DDL sem RLS/conta de leitura; autorização após transferência não homologada | Engenharia + comercial | Pendente de decisão na tarefa 2 e implementação/testes nas tarefas 7/8; confirmar contexto confiável, negação de ambiguidade e escopo histórico |
| G06 / alta | **Inspeção:** `discount_policies.priority` opcional, políticas coexistem, `discount_policies.conditions` é texto, `discount_policies.stackable` não define fórmula e `discount_policies.approval_required` não modela aprovador/alçada | Comercial + engenharia | Pendente de homologação na tarefa 2; precedência, acumulação, moeda de `order_amount` e condições obrigatórias. Sem cliente/produto/contexto, não ignorar políticas potencialmente determinantes |
| G07 / alta | **Inventário do projeto:** sem origem real/cadência, snapshot ou processo de sincronização identificado; timestamps não provam frescura | Dados + produto | Pendente; acordar origem, watermark, limites de atraso e comportamento degradado; documentar limitação retroativa |
| G08 / média | **Inspeção:** fuso é texto, moeda valida só três letras; regras de inativos, datas futuras, fronteiras de dia e normalização de pagamento são externas | Comercial + dados + engenharia | Pendente; homologar fuso/moedas/códigos e política de históricos na tarefa 2; validar na importação e contratos |
| G09 / média | **Catálogo:** índices existentes, mas sem massa representativa nem planos das consultas reais | Engenharia + dados | Aberta; medir planos e carga nas tarefas de consultas/18; não declarar metas de latência atingidas |
| G10 / média | **Inspeção:** localização textual opcional, `visits.outcome` sem histórico de versões, sem contas a receber nem stock/oportunidades pré-calculadas | Produto + comercial | Aberta; aceitar briefing parcial/contexto ausente, sugestões determinísticas com evidência; nunca inferir inadimplência |
| G11 / média | **Catálogo:** metas só por consultor/métrica/moeda; sobreposição proibida, sem dimensão equipa ou metas trimestrais sobre meses já existentes | Comercial + engenharia | Pendente; homologar agregação de meses completos e ausência de meta compatível; não acrescentar dimensões sem decisão |

G01–G03 são diagnósticos reproduzíveis em `sql/verify_gaps.sql`. A sua aceitação
pelo banco confirma limites deliberados do DDL; não aprova esses dados para
produção. Se uma evolução fechar uma lacuna, atualizar o diagnóstico e o seu
estado, sem manter uma expectativa de dados inválidos como requisito de negócio.

## 8. Revisão humana pendente

- [ ] Responsável técnico revê a matriz, as cardinalidades e o escopo.
- [ ] Comercial/financeiro confirma regras de receita e histórico transferido.
- [ ] Dados identifica origem, cadência, atualização de metas e políticas.
- [ ] São nomeados os responsáveis pelos três controlos financeiros.
- [ ] Produto classifica as limitações aceites no protótipo e as bloqueantes do piloto.

A documentação dá entrada à tarefa 2; não representa autorização para a iniciar.
