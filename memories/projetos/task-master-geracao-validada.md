---
title: Task Master geração validada
type: note
permalink: coach-vendas-mcp/projetos/task-master-geracao-validada
---

# Task Master geração validada

- [diagnosis] O Task Master inclui Claude Agent SDK 0.1.77; o CLI interno falhou num teste mínimo ao resolver sonnet para modelo indisponível. O RangeError reportado pelo utilizador não foi reproduzido isoladamente.
- [fix] `.taskmaster/config.json` agora define claudeCode.pathToClaudeCodeExecutable para o dispatcher Claude existente em ~/.local/state/omarchy/agent-accounts/bin/claude, usando a instalação atual e seleção de conta.
- [fix] research/fallback usam codex-cli/gpt-6-astra, presente no catálogo local e confirmado por chamada real com resposta OK. O anterior gpt-5.2-codex foi rejeitado pela conta. Codex com reasoningEffort=medium e skipGitRepoCheck=true; Claude mantém effortLevel=medium no projeto.
- [verification] tm parse-prd docs/prd_coach_vendas_em_campo.md --num-tasks 18 concluiu via claude-code/sonnet, produzindo 19 tarefas. Conteúdo revisto manualmente para regras financeiras, percentuais acima de 100%, identidade, dependências e homologação comercial.
- [artifact] .taskmaster/tasks/tasks.json contém 19 tarefas pendentes na tag master. tm list funciona; IDs, campos e grafo sem ciclos validados. Próxima tarefa: 1, validar schema PostgreSQL.
- supersedes [[Task Master sem Perplexity]]
