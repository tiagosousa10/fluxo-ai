# Instruções para agentes — Coach de vendas em campo

## Leitura obrigatória

Antes de executar uma tarefa, **leia e siga integralmente [docs/dev-workflow.md](docs/dev-workflow.md)**.
Esse manual é a fonte de verdade do contrato, dos comandos, das oito etapas de trabalho e dos critérios de conclusão.
Se não conseguir lê-lo, pare e comunique o bloqueio.

## Contexto do projeto

- Produto: MCP server de consulta para um coach pessoal de vendas em campo.
- Requisitos: [docs/prd_coach_vendas_em_campo.md](docs/prd_coach_vendas_em_campo.md).
- Dados: [sql/schema.sql](sql/schema.sql) e [sql/README.md](sql/README.md).
- Stack prevista: Python 3.12+, SDK oficial MCP, PostgreSQL 16+, Ruff e pytest; cobertura mínima de 81%.
- O MCP é somente leitura, com cálculos determinísticos e acesso restrito à organização e carteira autorizadas.

## Tarefas e isolamento

- Consulte o Task Master antes de implementar: `.taskmaster/tasks/tasks.json`, tag `master`.
- Leia a tarefa, as dependências, os critérios de aceite e as subtarefas; decomponha apenas o necessário.
- Trabalhe numa branch `task/<id>-<slug>`, a partir de uma base confirmada, seguindo o manual.
- Preserve alterações locais e não misture trabalho de tarefas diferentes.
- Pedidos diretos de preparação ou documentação não autorizam iniciar automaticamente o backlog.

## Memória e revisão humana

- Registe a continuidade em `memories/`; o projeto Basic Memory é `coach-vendas-mcp`.
- Após implementar e verificar uma tarefa, coloque-a em `review`, crie commit na branch de trabalho, faça push para `origin` e abra ou atualize o PR. Estas operações têm autorização permanente do utilizador conforme o manual; apresente as evidências e os links.
- **Pare antes da tarefa seguinte. Aguarde revisão humana e autorização explícita para continuar.**
- `done` não significa aprovação técnica. Não faça merge nem publique em produção automaticamente.

Os comandos ainda pendentes e as condições de bootstrap estão identificados no manual; não trate verificações não executadas como aprovadas.
