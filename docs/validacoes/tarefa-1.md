# Tarefa 1 — validação PostgreSQL e mapeamento

Data: 2026-12-08. Estado: **publicado para revisão**, com decisões comerciais e
merge pendentes.

## Base, âmbito e linha de base

- Tarefa 1, tag `master`: sem dependências; quatro subtarefas existentes.
- Branch: `task/1-validar-schema`.
- Base confirmada: `b8cbdd98ee7421096e9a03e1fb64d96a3c0aba70`,
  commit local da preparação autorizada.
- `git status --short --branch`: árvore inicialmente limpa.
- `git fetch origin`: saída 0. `origin/main` continuava em
  `f2ba0a0f6b5d097b3793eb25059656aec9c097ad`.
- A branch parte da preparação local, ainda não integrada em `main`.
- Antes de alterar ficheiros do projeto, DDL e cenários originais passaram num
  cluster temporário PostgreSQL 16.16. Transcript:
  [baseline.txt](tarefa-1-evidencias/baseline.txt).

O cliente do host é `psql 18.7`; a execução validada usa o **cliente e servidor
16.16 dentro do contentor**. `podman info` confirmou rootless; não foram
necessários privilégios administrativos, Docker ou instalação de pacotes.

## Artefactos

- [Mapeamento](../mapeamento.md): oito ferramentas, junções/cardinalidades,
  filtros de escopo, status, períodos, moeda, origem/cadência e 11 lacunas.
- `scripts/validate-schema.sh`: runner reproduzível com teardown.
- `sql/inspect.sql`: catálogo físico aplicado, ordenado para comparação.
- `sql/verify_gaps.sql`: provas transacionais dos três controlos financeiros
  que dependem da importação, com verificação de rollback.
- `sql/schema.sql` e `sql/verify.sql`: conteúdo original preservado.

## Reprodução

Executar na raiz; escolher sempre um diretório de evidências ainda inexistente:

```bash
bash -n scripts/validate-schema.sh
bash scripts/validate-schema.sh /tmp/opencode/sales-coach-validation-01
```

Pré-requisitos e funcionamento estão em [sql/README.md](../../sql/README.md).
O comando funcional usado para o transcript versionado foi:

```bash
bash scripts/validate-schema.sh docs/validacoes/tarefa-1-evidencias
```

Esse diretório já existe nesta entrega: usar o caminho novo do primeiro exemplo
para repetir sem sobrescrever a evidência.

Ambiente observado:

| Item | Valor |
| --- | --- |
| Podman | 6.2.1, rootless |
| Imagem | `docker.io/library/postgres@sha256:cd0e9518bda5f2ea667ff84d22795d089720c883f288e215d97ce57437e8ef37` |
| PostgreSQL | 16.16, Debian `16.16-1.pgdg12+1`, x86_64 |
| Extensão | `btree_gist` 1.7 |
| Banco / utilizador | `sales_coach_test` / `sales_coach_test` (bootstrap, não papel de aplicação) |
| Rede | `--network none`, sem portas publicadas, `listen_addresses` vazio |
| Ligação | Socket privado dentro do cluster temporário; porta interna 55432 |
| Locale / timezone do cluster | C / Etc/UTC; fixtures comerciais Europe/Lisbon/EUR |

O script regista a imagem, commit base e hashes dos ficheiros executados.
O diretório de dados é criado por `mktemp` dentro do contentor; fontes montadas
somente leitura. `pg_ctl -w` aguarda arranque/encerramento, sem polling externo.
Não recebe uma URL de base existente. O teardown remove cluster/contentor,
preservando apenas evidências e a imagem em cache.

## Resultados

Transcript completo: [execution.txt](tarefa-1-evidencias/execution.txt).

| Verificação | Evidência / resultado |
| --- | --- |
| Baseline original | `schema.sql` e `verify.sql`: passaram, comando global saída 0 |
| Sintaxe do runner | `bash -n scripts/validate-schema.sh`: saída 0 |
| Versão real e ligação | `SELECT version(), current_user, current_database()` confirma PostgreSQL 16.16 e banco/utilizador de teste |
| Instalação inicial | `RUN=1`: DDL passou, 13 tabelas e uma view |
| Cenários existentes | Duas execuções com NOTICE `OK: receita, devolucoes, carteira, metas, descontos e isolamento referencial` |
| Receita da fixture | Cabeçalho 100 − desconto 10 = 90; devolução contabilizada 20 → total 70; janeiro 90; devolução draft não entra |
| Rejeições existentes | Carteira sobreposta, referência entre organizações, meta sobreposta e desconto de 101% rejeitados |
| Catálogo observado | 160 colunas incluindo view, 87 constraints, 39 índices, 13 triggers; origem: `information_schema` e `pg_catalog` |
| Reaplicação indevida | Falha **esperada**, saída 3, SQLSTATE `42P06`, schema já existe |
| Nova base | `dropdb`/`createdb` só no cluster descartável; `RUN=2` passou; `CATALOG_REPEAT=IDENTICAL` |
| Diagnóstico financeiro | G01–G03 reproduzidas nas duas bases; não são garantias corrigidas |
| Rollback das fixtures | Todas as 13 tabelas vazias após cenários, nas duas instalações |
| Limpeza | `TEARDOWN_CLUSTER=OK` e `TEARDOWN_CONTAINER=OK` |
| Runner completo | `VALIDATION=PASS`, comando global saída 0 |
| Falha SQL injetada | Cópia temporária de `verify.sql` com `SELECT 1 / 0`; runner devolveu 3, não emitiu PASS e confirmou ambos os teardowns |
| Mapeamento × catálogo | Script temporário de revisão confirmou 85 referências qualificadas tabela.coluna contra as 160 colunas reais; oito nomes de ferramentas coincidem com o PRD |
| Revisão final do diff | `git diff --check`: saída 0, incluindo ficheiros novos; oito links locais válidos |
| Consistência da evidência | Hashes do runner e dos quatro SQL coincidem com o transcript; DDL/cenários originais idênticos à base; tarefas 2–19 preservadas |
| Leitura do Task Master | `get_task` confirmou tarefa 1 e quatro subtarefas em `review` |

O teste de falha usou apenas uma cópia em
`/tmp/opencode/task1-failure-fixture`, com runner idêntico e a inserção de
`SELECT 1 / 0` antes do primeiro `BEGIN` de `verify.sql`.
O comando `bash /tmp/opencode/task1-failure-fixture/scripts/validate-schema.sh
/tmp/opencode/task1-failure-evidence` devolveu 3 como esperado.
Transcript em [failure.txt](tarefa-1-evidencias/failure.txt); não representa
falha dos scripts originais. A baseline arquivada remove apenas espaços finais
da saída tabular; os transcripts do runner são copiados sem alterações.

Uma primeira execução do runner já passava os cenários, mas `--rm` removia o
cidfile antes da confirmação de teardown no host. A confirmação foi ajustada
para consultar o nome único do contentor. O transcript final inclui ambos os
marcadores de limpeza, e o caminho de falha também foi exercitado.

## Critérios de aceite e limites

- **1.1 — provisionamento:** PostgreSQL 16.16 funcional, isolado, reproduzível
  e limpo no fim; scripts fora do diretório de dados.
- **1.2 — DDL/cenários:** execução inicial e repetição numa base limpa
  aprovadas; reinstalação indevida recusada. DDL não é migração idempotente.
- **1.3 — mapeamento:** oito ferramentas documentadas e nomes conferidos com
  o catálogo; revisão humana da semântica continua pendente.
- **1.4 — lacunas/governança:** severidade, evidência, papel responsável, estado
  e próximo passo documentados. Origem/cadência e nomes dos responsáveis
  explicitamente pendentes; não foram inventadas aprovações.

Não aplicáveis: Ruff, pytest e cobertura, pois esta tarefa acrescenta SQL,
Bash e documentação, sem pacote Python. Não executados: concorrência de
importação, consultas MCP, autenticação/isolamento de leitura, carga,
compatibilidade com outras versões PostgreSQL e homologação comercial.
Passar estes cenários não equivale a cumprir essas verificações futuras.

## Revisão e integração

A tarefa 1 e as quatro subtarefas ficam em `review`. A tarefa 2 continua
pendente. Comercial/financeiro e responsável técnico devem rever o mapeamento,
nomear donos dos controlos e confirmar decisões pendentes.

Em 2026-12-08, o utilizador autorizou commit, push e PR desta tarefa e passou
a autorizar permanentemente estas operações após as verificações do trabalho
solicitado neste projeto. Mensagem de commit:
`test: validar schema PostgreSQL e mapear ferramentas`, corpo `Tarefa: 1`.
Entrega publicada em 2026-12-08:

- Preparação: commit `b8cbdd98ee7421096e9a03e1fb64d96a3c0aba70`,
  [PR #1](https://github.com/tiagosousa10/fluxo-ai/pull/1),
  `chore/preparar-base` → `main`.
- Implementação: commit `160eba1`,
  [PR #2](https://github.com/tiagosousa10/fluxo-ai/pull/2),
  `task/1-validar-schema` → `chore/preparar-base`.
- Política de entrega e referências dos PRs em commit documental separado
  na branch da tarefa. Após integração da preparação, confirmar e ajustar
  a base do PR #2 para `main`.
- Antes de publicar: sintaxe Bash, diff, hashes dos scripts/evidências,
  preservação das tarefas 2–19 e pesquisa de padrões de segredos aprovados.
  Nenhum hook pre-commit ativo encontrado; verificações executadas explicitamente.
  Os scripts não mudaram desde a validação PostgreSQL; o banco não foi reexecutado.

Merge e início da tarefa seguinte continuam dependentes de autorização explícita.

## Referências técnicas consultadas

Context7, em 2026-12-08, antes dos comandos novos:

- PostgreSQL 16: [initdb/cluster](https://www.postgresql.org/docs/16/creating-cluster.html),
  [pg_ctl](https://www.postgresql.org/docs/16/app-pg-ctl.html) e
  [opções de arranque](https://www.postgresql.org/docs/16/runtime-config-short.html).
- Podman: [info](https://docs.podman.io/en/latest/markdown/podman-info.1.html) e
  [run](https://docs.podman.io/en/latest/markdown/podman-run.1.html).
- Imagem oficial: [Dockerfile Debian](https://github.com/docker-library/postgres/blob/master/Dockerfile-debian.template)
  e [entrypoint](https://github.com/docker-library/postgres/blob/master/docker-entrypoint.sh).

As referências móveis orientaram os comandos; a prova executável desta
validação é a imagem fixada por digest e os transcripts, não uma branch externa.
