---
title: Schema inicial do coach de vendas
type: note
permalink: coach-vendas-mcp/projetos/schema-inicial
---

# Schema inicial

- [request] O usuário pediu a criação do schema em vez de fornecer uma base existente.
- [implementation] Criado `sql/schema.sql` para PostgreSQL 16+, com 13 tabelas e view `revenue_events`, chaves compostas por organização, carteira temporal e metas sem sobreposição.
- [artifact] `sql/README.md` documenta mapeamento e limitações; `sql/verify.sql` contém cenários transacionais de integridade. PRD atualizado para versão 0.2.
- [validation] Execução em PostgreSQL via Docker bloqueada por falta de permissão no socket. DDL e testes ainda não executados.
- [pending] Regras comerciais e controles de importação (reconciliação, limite agregado de devoluções e imutabilidade financeira) exigem homologação e implementação.
