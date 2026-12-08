---
title: Tarefa 1 — schema validado e mapeamento
type: note
permalink: coach-vendas-mcp/tarefas/tarefa-1-schema-validado
---

# Tarefa 1 — schema validado e mapeamento

- [scope] Implementação da tarefa 1 autorizada em 2026-12-08. Branch `task/1-validar-schema`, base de preparação `b8cbdd98ee7421096e9a03e1fb64d96a3c0aba70`. Na mesma data, o utilizador autorizou commit/push/PR e pediu que futuras entregas deste projeto sejam sempre publicadas na branch remota após validação.
- [verification] PostgreSQL 16.16 com Podman 6.2.1 rootless contornou o bloqueio do Docker. `scripts/validate-schema.sh` usa imagem fixada por digest, cluster privado sem rede/portas publicadas e não usa DATABASE_URL do host. DDL e verify.sql originais passaram antes de alterações e em duas bases limpas; catálogo idêntico, rollback e teardown confirmados. Falha SQL injetada numa cópia temporária propagou saída 3 e limpou cluster/contentor.
- [artifact] `docs/mapeamento.md` cobre oito ferramentas e 11 lacunas; 85 referências tabela.coluna conferidas contra 160 colunas reais. Evidências completas em `docs/validacoes/tarefa-1.md` e `docs/validacoes/tarefa-1-evidencias/`. `sql/schema.sql` e `sql/verify.sql` preservados.
- [finding] G01–G03 reproduzidas: cabeçalho 100 com itens 40; devoluções 120 sobre venda 100; alteração posterior do cabeçalho/moeda. São controlos pendentes da importação, não erros corrigidos nesta tarefa. Origem/cadência, responsáveis nomeados e homologação comercial continuam pendentes.
- [tooling] set_task_status normalizou todas as tarefas, converteu IDs e acrescentou parentId="undefined". As mudanças automáticas desta chamada foram identificadas e desfeitas; estados e evidências foram aplicados de forma localizada em tasks.json. get_task confirmou leitura funcional da tarefa 1 e quatro subtarefas em review. Não é necessário alterar as tarefas 2–19 para atualizar a primeira.
- [delivery] Implementação publicada no commit `160eba1`; PR da preparação https://github.com/tiagosousa10/fluxo-ai/pull/1 e PR da tarefa https://github.com/tiagosousa10/fluxo-ai/pull/2, com base na preparação. Política de entrega e links em commit documental separado.
- [next] Rever PRs, mapeamento com técnico/comercial/financeiro e confirmar responsáveis. Após integrar a preparação, confirmar e ajustar a base do PR 2 para main. A tarefa 2 permanece pending; não iniciar sem revisão humana e autorização explícita. A imagem fica em cache, mas o cluster e contentor de teste são removidos.
- relates_to [[Base preparada para commit]]
- relates_to [[Schema inicial do coach de vendas]]
