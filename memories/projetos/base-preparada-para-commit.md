---
title: Base preparada para commit
type: note
permalink: coach-vendas-mcp/projetos/base-preparada-para-commit
---

# Base preparada para commit

- [authorization] Em 2026-12-08, após a avaliação de prontidão, o utilizador autorizou rever os ficheiros de preparação e criar o commit local, pedindo aviso ao concluir. Não autorizou iniciar a tarefa 1 nem publicar ou integrar a branch.
- [preparation] Artefactos existentes revistos e selecionados explicitamente para versionamento em `chore/preparar-base`, criada a partir de `origin/main` em `f2ba0a0f6b5d097b3793eb25059656aec9c097ad`, após fetch. README com índice e manual com checkpoint atualizado.
- [verification] Seis JSON válidos; 19 tarefas e 75 subtarefas pending, IDs e dependências válidos e sem ciclos; dez links locais válidos. `git diff --cached --check` passou após remoção de espaços finais em sete títulos de um template. Evidências em `docs/validacoes/preparacao-base.md`.
- [limitation] Configurações preservam caminhos absolutos do ambiente atual. Execução PostgreSQL pertence à tarefa 1 e continua não comprovada. Bootstrap Python pertence ao backlog posterior.
- [next] Confirmar o commit final com `git log -1` e a árvore limpa. Aguardar autorização para iniciar a tarefa 1 a partir desse commit numa branch própria; push, PR e merge exigem autorização.
- supersedes [[Prontidão para a tarefa 1 em 2026-12-08]]
- relates_to [[Repositório fluxo-ai]]
