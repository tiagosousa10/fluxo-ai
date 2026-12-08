---
title: Autorização permanente de entrega Git
type: note
permalink: coach-vendas-mcp/projetos/autorizacao-permanente-entrega-git
---

# Autorização permanente de entrega Git

- [authorization] Em 2026-12-08, após confirmar commit, push e abertura do PR da tarefa 1, o utilizador pediu «sim da sempre commit no remoto tambem». Para trabalho autorizado neste projeto, após revisão e verificações aplicáveis, criar commit na branch, fazer push para origin e abrir ou atualizar o PR sem nova confirmação.
- [scope] A política está em AGENTS.md e docs/dev-workflow.md. Não fazer commit/push direto na main; merge e produção continuam a exigir autorização explícita. Parar em review e aguardar revisão humana e autorização antes de iniciar a tarefa seguinte.
- [delivery] Preparação publicada: commit b8cbdd98ee7421096e9a03e1fb64d96a3c0aba70, branch chore/preparar-base, PR https://github.com/tiagosousa10/fluxo-ai/pull/1 para main.
- [delivery] Implementação da tarefa 1 publicada: commit 160eba1, branch task/1-validar-schema, PR https://github.com/tiagosousa10/fluxo-ai/pull/2 com base chore/preparar-base. A atualização de política e os links de entrega são registados num commit documental separado nesta branch.
- [verification] Antes de publicar, git diff --check e bash -n passaram; hashes dos cinco scripts conferidos com a evidência; estados review e preservação das tarefas 2–19 confirmados; pesquisa de padrões de segredos sem ocorrências. Nenhum hook pre-commit ativo encontrado. Evidência PostgreSQL já existente e scripts inalterados; não foi repetida a execução do banco.
- [next] Rever primeiro o PR 1 e depois o PR 2. Após integração autorizada da preparação, confirmar e ajustar a base do PR 2 para main. Tarefa 2 não iniciada.
- [reversal] Para revogar a autorização permanente, pedir alteração desta política em AGENTS.md e docs/dev-workflow.md e atualizar ou remover esta nota.
