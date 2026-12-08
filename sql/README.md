# Banco do coach de vendas

## Instalação

Proposta inicial para PostgreSQL 16+, no namespace `sales_coach`, com extensão `btree_gist`. Executar em banco vazio com uma conta de migração:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/schema.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/verify.sql
```

O schema é transacional e de instalação única, sem comandos de exclusão. Uma segunda aplicação deve falhar; evolução posterior deve usar migrations. Os testes usam uma transação revertida, mas avançam sequências: executá-los em banco de teste.

## Mapeamento das ferramentas

| Ferramenta | Tabelas/view |
|---|---|
| `search_customers` | `customers`, `customer_assignments` |
| `search_suppliers` | `suppliers` |
| `get_next_visit` | `visits`, `customers` |
| `get_customer_briefing` | `customers`, `sales`, `sale_items`, `products`, `visits`, `customer_followups`, `revenue_events` |
| `get_sales_goal_progress` | `sales_goals`, `revenue_events` |
| `list_overdue_customers` | `customers`, `sales`, `customer_assignments` |
| `get_supplier_discount_policy` | `discount_policies`, `suppliers`, `products` |
| `get_top_customers_by_revenue` | `revenue_events`, `customers` |

Todas as consultas precisam de `organization_id`. Cliente e histórico exigem ainda autorização pela carteira vigente. O vendedor em `sales.consultant_id` é a atribuição histórica, não necessariamente o atual responsável da carteira. A regra sobre visualizar receita histórica de clientes transferidos permanece pendente de homologação.

## Decisões do modelo

- IDs locais são `bigint`; códigos externos evitam duplicação de importações.
- Chaves estrangeiras compostas impedem referências entre organizações.
- Carteira principal exclusiva por cliente, com intervalos `[início, fim)`.
- Metas não se sobrepõem para o mesmo consultor, métrica e moeda. Para ter metas mensais e trimestrais, armazenar os meses e agregar períodos completos.
- Receita = mercadoria bruta menos desconto. Frete e impostos ficam separados. Valores monetários não usam ponto flutuante.
- `revenue_events` inclui faturamentos e devoluções contabilizadas, reconhecidos nas respectivas datas. Não juntar itens antes de somar a receita.
- Uma devolução herda cliente, consultor e moeda da venda.
- Todos os fornecedores da organização são acessíveis aos seus consultores no MVP.
- Políticas podem coexistir. A aplicação deve resolver precedência explicitamente: prioridade maior vence somente após homologação; empate ou prioridade desconhecida impede um teto definitivo.
- `payment_terms` deve usar códigos normalizados; `conditions` é explicação, não uma regra executável.
- `stackable = true` não define a fórmula de acumulação: enquanto ela não for homologada, a ferramenta deve devolver contexto insuficiente.
- `updated_at` registra persistência local; `source_updated_at` registra atualização da origem, quando conhecida.

## Responsabilidades da aplicação/importação

O DDL garante integridade estrutural, não todas as regras comerciais. A camada de escrita/importação deve, numa transação com bloqueio da venda:

1. Reconciliar a soma dos itens com o cabeçalho antes do faturamento.
2. Impedir devoluções contabilizadas acima do líquido da venda, inclusive em importações concorrentes.
3. Exigir venda faturada e data de devolução não anterior ao faturamento.
4. Impedir alteração de moeda, cliente, consultor, itens e valores de documentos já contabilizados; corrigir por procedimento financeiro definido.
5. Impedir cancelamento de vendas com devoluções contabilizadas sem tratamento dessas devoluções.
6. Validar fuso IANA, códigos de moeda, termos de pagamento e transições de status.
7. Validar se o consultor pode visitar o cliente na data prevista.

O MCP usará uma conta exclusiva com `USAGE` no schema e `SELECT` nas tabelas/views. O script não cria utilizadores nem concede acesso público. Não há políticas RLS nesta versão; o isolamento por consultor deve ser implementado e testado no servidor antes de disponibilizar as ferramentas.

## Validação nesta sessão

A tentativa de executar o schema em PostgreSQL 16 num contentor temporário foi bloqueada por falta de permissão no socket Docker. `verify.sql` foi preparado, mas não executado. Não foi comprovada ainda a execução do DDL num servidor PostgreSQL.
