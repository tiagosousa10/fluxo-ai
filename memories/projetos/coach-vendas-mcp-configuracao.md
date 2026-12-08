---
title: Configuração MCP do coach de vendas
type: note
permalink: coach-vendas-mcp/projetos/coach-vendas-mcp-configuracao
---

# Configuração MCP do coach de vendas

- [fact] Criado `opencode.json` local no projeto `preparar-ambiente-agentes-codigo` com formato V2 (`mcp.servers`), reutilizando os executáveis instalados de Task Master AI, Basic Memory, Serena e Octocode.
- [fact] Registrado projeto Basic Memory `coach-vendas-mcp`, com notas na pasta `memories/` do projeto.
- [verification] `opencode mcp list` confirmou basic-memory, context7, octocode, serena e task-master-ai conectados após a alteração.
- [verification] O PDF `dev-workflow-setup-aula-2.pdf` apresenta configuração de ambiente e template de PRD, não o schema SQL de vendas. A listagem de anexos retornou zero ficheiros incorporados.
- [pending] O schema SQL continua pendente. Conexão do Task Master não comprova configuração de modelos nem geração de backlog; indexação semântica de código também não foi testada.
