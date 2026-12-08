---
title: Task Master sem Perplexity
type: note
permalink: coach-vendas-mcp/projetos/task-master-sem-perplexity
---

# Task Master sem Perplexity

- [decision] A pedido do utilizador, substituída pesquisa Perplexity por codex-cli/gpt-5.2-codex após erro 400 no modelo sonar.
- [configuration] Main claude-code/sonnet; research e fallback codex-cli/gpt-5.2-codex.
- [configuration] `.taskmaster/config.json`: codexCli.reasoningEffort=medium. `.claude/settings.json`: effortLevel=medium; aplica-se ao Claude neste projeto.
- [verification] JSON validado e tm models confirmou as três funções. Não foi executada nova geração do PRD.
- supersedes [[Task Master com provedores CLI]]
