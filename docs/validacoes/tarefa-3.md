# Validação da tarefa 3 — estrutura Python

Base: `origin/main` em `cffff77187afe6138358cbed644ccc5a9eea5c87`.
Branch: `task/3-estrutura-python`. O utilizador autorizou avançar com o
bootstrap; as versões de runtime já estavam definidas na tarefa 2, integrada
pelo [PR #5](https://github.com/tiagosousa10/fluxo-ai/pull/5).

## Linha de base

- Não havia `pyproject.toml`, `uv.lock`, `src/` nem `tests/` na base.
- `ruff check .` e `ruff format --check .` saíram com código 0, sem código
  Python do projeto para verificar. `pytest` saiu com código 5, sem testes
  recolhidos; ainda não existia gate de cobertura.
- Como verificação inicial do bootstrap, foram confirmados a base e o
  checkout limpo, o Python 3.12 instalado e os pins em `docs/decisoes.md`.

## Resultado

Ambiente Linux x86_64, CPython 3.12.14, uv 0.12.6, Ruff 0.16.4, pytest 9.1.1,
pytest-cov 7.1.0 e coverage.py 7.18.0.

| Verificação | Resultado |
| --- | --- |
| `uv sync --locked --extra dev --python 3.12` e `uv lock --check --python 3.12` | Código 0 num ambiente novo; `mcp==1.30.0`, `asyncpg==0.32.0` e dependências de desenvolvimento instalados. |
| `pip install -e '.[dev]'` e `pip check` | Código 0 num segundo ambiente; importações de `sales_coach`, `server` e `config` confirmadas. O caminho reproduzível usa `uv.lock`. |
| `uv build --python 3.12` | Código 0; a wheel produzida a partir da distribuição fonte contém os oito módulos do pacote. |
| `uv run --locked --extra dev ruff check .` e `ruff format --check .` pelo mesmo ambiente | Código 0 para ambos. |
| `pytest --collect-only --no-cov` e `pytest` | Código 0; oito casos recolhidos e aprovados. O XML lista os oito módulos: 0/0 linhas executáveis e 0/0 ramos, pois os módulos iniciais só contêm docstrings. Os 100% reportados referem-se a essa estrutura inicial. |
| `pytest` com um módulo não importado em `repositories/`, numa cópia descartável | Código 1, apesar de oito testes aprovados. O XML incluiu o módulo com 0/4 linhas e 0/2 ramos cobertos. |
| `pytest` com cobertura próxima do limiar, numa cópia descartável | Código 1, apesar de nove testes aprovados: 15/17 linhas e 2/4 ramos, ou 80,9524% combinados. |
| `.githooks/pre-commit` no ambiente de desenvolvimento | Código 0; o XML da prova com `COVERAGE_PACKAGE` em cópia descartável inclui apenas o módulo indicado. |

PostgreSQL e transportes MCP não se aplicam a esta entrega: a estrutura não
abre ligações nem inicia o servidor. A configuração funcional e a CI estão
previstas na tarefa 4.
