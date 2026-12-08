---
title: Verificação do workflow da aula
type: note
permalink: coach-vendas-mcp/projetos/verificacao-workflow-aula
---

# Verificação do workflow da aula

- [assessment] Preparação parcial; ainda não foi demonstrado o ciclo tarefa → branch → validação → memória → PR → revisão humana.
- [evidence] Em 2026-12-08, git status confirma master sem commits, todos os artefactos não rastreados e git remote -v sem remotos.
- [evidence] Backlog atual: 19 tarefas e 75 subtarefas, todas pending; tarefa 1 com quatro subtarefas. Não existem docs/mapeamento.md, docs/validacoes, src, tests ou pyproject.toml.
- [evidence] memories/ contém sete notas anteriores a esta verificação; a busca Basic Memory encontra a nota local dev-workflow-adotado.
- [gap] AGENTS.md incorpora o workflow inteiro em vez de referenciar manual separado. Não existe docs/dev-workflow.md. Isso disponibiliza as regras, mas difere da organização pedida na aula.
- [gap] AGENTS.md proíbe merge sem autorização, mas não exige explicitamente parar após cada tarefa até criação de PR, revisão humana e autorização para iniciar a seguinte. PR é condicional no contrato atual.
- [next] Confirmar remoto e autorizar base inicial; alinhar manual e paragem obrigatória; executar só tarefa 1 em branch própria com evidências PostgreSQL e revisão por PR.
- relates_to [[Dev workflow adotado]]
