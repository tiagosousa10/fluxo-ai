---
title: Task Master com provedores CLI
type: note
permalink: coach-vendas-mcp/projetos/task-master-providers-cli
---

# Task Master com provedores CLI

- [configuration] `.taskmaster/config.json`: main `claude-code/sonnet`, fallback `codex-cli/gpt-5.2-codex`, research `perplexity/sonar`.
- [implementation] O atalho `tm` reutiliza a credencial Perplexity já configurada no ambiente local quando a variável não está definida, sem copiar o segredo para o projeto.
- [verification] `tm models` confirma a configuração e encontra a credencial. Não foi feita chamada de geração; login e disponibilidade dos modelos ainda precisam de validação real.
