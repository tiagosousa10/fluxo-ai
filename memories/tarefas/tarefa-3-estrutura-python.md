---
title: Tarefa 3 — estrutura Python
type: note
permalink: coach-vendas-mcp/tarefas/tarefa-3-estrutura-python
---

# Tarefa 3 — estrutura Python

- [delivery] Estrutura Python, `uv.lock` e gate de qualidade na branch `task/3-estrutura-python`, base `cffff77`. Evidências em `docs/validacoes/tarefa-3.md`.
- [decision] `uv sync --locked --extra dev --python 3.12` é o caminho reproduzível. O gate mede todo `sales_coach`, com XML para linhas e ramos; rejeitou em cópia descartável 80,9524% combinados mesmo com os testes verdes.
- [next] Aguardar revisão do PR e autorização antes de iniciar a configuração funcional e CI na tarefa 4. A suite inicial só comprova a importação da estrutura.