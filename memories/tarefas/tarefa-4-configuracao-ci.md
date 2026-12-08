---
title: Tarefa 4 — configuração e CI
type: note
permalink: coach-vendas-mcp/tarefas/tarefa-4-configuracao-ci
---

# Tarefa 4 — configuração e CI

- [delivery] `Settings` com pydantic-settings, testes unitários, `.env.example` e workflow GitHub Actions na branch `task/4-configuracao-ci`, base `6d343d9` (merge do PR #6). Evidências em `docs/validacoes/tarefa-4.md`.
- [decision] Pins diretos `pydantic==2.14.4` e `pydantic-settings==2.16.4` (já transitivos via `mcp==1.30.0`); DSN inteiro em `SecretStr`; `hide_input_in_errors=True` para os erros de validação não mostrarem a palavra-passe; `TOOL_TIMEOUT_S` limitado a `(0, 8]` para respeitar o RNF-02; identidade stdio exige `CONSULTANT_ID` e `AUTH_SUBJECT`.
- [decision] `.env.example` passou a conter apenas as sete variáveis de `Settings`; as chaves do Task Master saíram do exemplo, mas um `.env` real (ignorado) não foi alterado.
- [validation] 42 testes (33 de configuração), 100% de linhas e ramos em `config.py`; Ruff/format e actionlint 1.7.12 sem achados; `schema.sql` e `verify.sql` passaram em PostgreSQL 16.16 local; workflow CI verde no push e no pull_request do PR #7, com cobertura publicada.
- [limitation] `Settings` ainda não é consumida pelo servidor; transportes, timeout efetivo e camada de dados pertencem às tarefas 8 e 9. Organização/emissor e mapeamento da identidade pertencem à tarefa 7.
- [next] Aguardar revisão humana e autorização explícita antes de iniciar a tarefa 5.
