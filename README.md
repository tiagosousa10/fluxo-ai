# fluxo-ai

Coach pessoal de vendas em campo via MCP, em fase de preparação.

## Começar

- [Instruções para agentes](AGENTS.md) e [manual de trabalho](docs/dev-workflow.md).
- [Requisitos do produto](docs/prd_coach_vendas_em_campo.md).
- [Modelo de dados e validação SQL](sql/README.md).
- Backlog: `.taskmaster/tasks/tasks.json`, tag `master`.
- [Verificação da base de preparação](docs/validacoes/preparacao-base.md).

## Desenvolvimento Python

Com `uv` instalado, executar na raiz do repositório:

```bash
uv sync --locked --extra dev --python 3.12
uv run --locked --extra dev ruff check .
uv run --locked --extra dev ruff format --check .
uv run --locked --extra dev pytest
```

O `uv.lock` fixa a resolução das dependências. `pytest` aplica o mínimo de
81% ao total combinado de linhas e ramos de todo o pacote `sales_coach`.
O relatório `coverage.xml` contém as contagens de linhas e ramos separadas.
A suite inicial verifica a importação dos módulos e não precisa de PostgreSQL.
