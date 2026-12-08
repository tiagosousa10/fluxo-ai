# Validação da tarefa 4 — configuração e CI

Base: `origin/main` em `6d343d9` (merge do PR #6, que integrou a tarefa 3).
Branch: `task/4-configuracao-ci`. Início autorizado explicitamente pelo
utilizador em 2026-12-08, após confirmação de que o PR #6 estava revisto e
integrado.

## Âmbito entregue

- `src/sales_coach/config.py`: `Settings` com `pydantic-settings`, validação de
  `DATABASE_URL` (esquema PostgreSQL, `SecretStr`), `BUSINESS_TZ` (nome IANA),
  `DEFAULT_CURRENCY` (ISO 4217 maiúsculo), `TOOL_TIMEOUT_S` (0 < valor ≤ 8 s),
  `TRANSPORT` (`stdio`/`streamable-http`) e identidade fixa de `stdio`
  (`CONSULTANT_ID`/`AUTH_SUBJECT`, obrigatória nesse transporte).
  `get_settings()` usa `lru_cache`.
- Dependências diretas fixadas: `pydantic==2.14.4` e
  `pydantic-settings==2.16.4` (já presentes transitivamente via `mcp==1.30.0`).
- `tests/unit/test_config.py`: 33 casos de configuração, com ambiente isolado,
  `tmp_path` para não ler um `.env` real e limpeza da cache entre testes.
- `.env.example` reescrito com as sete variáveis de `Settings`, credencial de
  leitura documentada e comentários. O `.gitignore` já excluía `.env`; não foi
  alterado.
- `.github/workflows/ci.yml`: PostgreSQL 16 como service com health-check,
  aplicação de `sql/schema.sql` e `sql/verify.sql`, Ruff, pytest com cobertura e
  publicação de `coverage.xml`. `permissions: contents: read`, actions fixadas
  por SHA, cache do uv e `coverage.xml` publicado com `if: always()`.

## Linha de base (antes das alterações)

Ambiente Linux x86_64, CPython 3.12.14, uv 0.12.6, Ruff 0.16.4, pytest 9.1.1,
pytest-cov 7.1.0, coverage 7.18.0.

| Verificação | Resultado |
| --- | --- |
| `uv sync --locked --extra dev --python 3.12` | Código 0. |
| `uv run --locked --extra dev ruff check .` | Código 0. |
| `uv run --locked --extra dev ruff format --check .` | Código 0, 39 ficheiros. |
| `uv run --locked --extra dev pytest` | Código 0, 8 testes; 100% (0/0 linhas e 0/0 ramos, só docstrings). |

## Verificações executadas

| Verificação | Resultado observado |
| --- | --- |
| `uv lock --check` e `uv sync --locked --extra dev --python 3.12` | Código 0; 41 pacotes resolvidos; `sales-coach` reconstruído. |
| `uv run --locked --extra dev ruff check .` | Código 0, sem achados. |
| `uv run --locked --extra dev ruff format --check .` | Código 0, 40 ficheiros formatados. |
| `uv run --locked --extra dev pytest` | Código 0; **42 testes** aprovados (33 novos de configuração). |
| Cobertura do `pytest` | `config.py`: 66/66 linhas, 14/14 ramos, 100%. Total do pacote: 100%, acima do gate de 81%. `coverage.xml` gerado. |
| `Settings(_env_file=".env.example")` e teste `test_env_example_matches_settings_fields` | Código 0; carrega `stdio`, consultor `1`, moeda `EUR`. O teste automatizado confirma que as sete variáveis do exemplo correspondem exatamente aos campos de `Settings` (nenhuma a mais, nenhuma em falta) e corre no CI. |
| GitHub Actions — push e pull_request do PR #7 | Ambos os runs concluíram com sucesso (`48186357879` no push e `48186366320` no pull_request); o job exercitou PostgreSQL 16, `schema.sql`/`verify.sql`, Ruff e pytest, e publicou o artefacto `coverage` (862 bytes). |
| Erro de validação com DSN inválido | `str(ValidationError)` não contém a palavra-passe nem parte dela (`hide_input_in_errors=True`). |
| `git check-ignore .env` | Confirma `.gitignore:26`; o `.env` real não é rastreado. |
| YAML do workflow com PyYAML | Código 0; `permissions` mínimas, service `postgres` e passos presentes. |
| `actionlint 1.7.12` sobre `.github/workflows/ci.yml` | Código 0, sem avisos. |
| PostgreSQL real `docker.io/library/postgres:16` (16.16) em Podman rootless, base descartável | `psql -v ON_ERROR_STOP=1 -f sql/schema.sql` e `-f sql/verify.sql` passaram; 14 tabelas em `sales_coach`; `verify.sql` terminou com `ROLLBACK` e o `NOTICE` de sucesso. |
| `get_settings()` com `DATABASE_URL` real do contentor e `TRANSPORT=streamable-http` | Código 0; configuração carregada, `Europe/Lisbon` e DSN sem imprimir a palavra-passe. |

## Limitações e pendências

- O workflow correu verde no push (`48186357879`) e no pull_request
  (`48186366320`) do PR #7, com o artefacto `coverage` publicado. Alterações
  futuras voltam a exercitar o CI.
- Os testes de configuração não abrem ligação à base; a validação da camada de
  dados e do papel só de leitura pertence à tarefa 8.
- `Settings` ainda não é consumida pelo servidor: o arranque, os transportes e o
  wrapper de timeout de 8 s pertencem à tarefa 9.
- A identidade de `stdio` cobre `CONSULTANT_ID`/`AUTH_SUBJECT`; a organização, o
  emissor e o mapeamento para consultor ativo pertencem à tarefa 7. O CLI da
  tarefa 9 deve mapear o alias `http` para `streamable-http`.
- `TOOL_TIMEOUT_S` está limitado a 8 s para respeitar o RNF-02; valores menores
  continuam disponíveis para testes.
- O CI usa `postgres:16` por tag e as actions por SHA; a revisão humana deve
  confirmar se a política do repositório prefere digests/tags adicionais.
