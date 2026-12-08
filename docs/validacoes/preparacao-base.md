# Validação da base de preparação

Data: 2026-12-08.

## Pedido e base

Pedido direto do utilizador: rever os ficheiros de preparação, criar o
respetivo commit e avisar quando a base estiver pronta para iniciar a tarefa 1.
Este pedido prepara o backlog; não executa uma das suas tarefas.

- Branch: `chore/preparar-base`.
- Base: `f2ba0a0f6b5d097b3793eb25059656aec9c097ad`.
- Remoto: `https://github.com/tiagosousa10/fluxo-ai.git`.
- `git fetch origin`: passou, saída 0.
- `git ls-remote --heads origin main`: confirmou o mesmo hash da base.
- `git ls-tree -r --name-only HEAD`, antes da preparação: apenas `README.md`.
- Os restantes artefactos eram ficheiros locais não rastreados; foram lidos
  antes da seleção explícita para o commit.

## Seleção e revisão

Incluídos o PRD, o manual, as instruções dos agentes, os três ficheiros de `sql/`,
o backlog, o relatório de complexidade, os templates, a configuração existente
das ferramentas, o exemplo de ambiente e as notas de continuidade.

O README passa a apontar para as fontes de verdade. Foram removidos espaços
finais em sete títulos de `.taskmaster/templates/example_prd.txt`.
As notas anteriores são registos históricos; o estado atual deve ser
reconfirmado no Git e no Task Master.

`opencode.json` e `.taskmaster/config.json` preservam caminhos absolutos da
máquina onde as ferramentas foram preparadas. Esta base regista esse ambiente;
não comprova portabilidade para outra máquina. A referência a uma credencial
externa não inclui o conteúdo do ficheiro de credenciais.
`.env.example` contém apenas placeholders; `.env` está ignorado.

## Verificações executadas

| Verificação | Resultado |
| --- | --- |
| Leitura JSON com `json.loads` dos seis ficheiros de configuração, estado, tarefas e relatório | Passou, saída 0 |
| Campos obrigatórios, IDs únicos, dependências existentes e ausência de ciclos, incluindo subtarefas | Passou, saída 0: 19 tarefas e 75 subtarefas, todas `pending` |
| Existência dos artefactos obrigatórios e importação `@AGENTS.md` em `CLAUDE.md` | Passou, saída 0 |
| Task Master `next_task` e `get_task`, tag `master` | Chamadas reais bem-sucedidas: tarefa 1, sem dependências e com quatro subtarefas |
| Inspeção dos ficheiros selecionados e pesquisa de padrões de chaves privadas, tokens e DSN com password | Nenhuma ocorrência nos padrões verificados, saída 0 |
| `git diff --cached --check`, antes da limpeza | Falhou, saída 2: sete títulos com espaços finais no template de PRD |
| `git diff --cached --check`, após a limpeza | Passou, saída 0 |
| Links Markdown locais do README, instruções, manual e registo de validação | Passou, saída 0: dez referências válidas |

A verificação estrutural do backlog foi executada por script Python temporário
via entrada padrão, usando apenas a biblioteca padrão (`json` e `pathlib`):
carregou a tag `master`, verificou os campos obrigatórios e percorreu os grafos
de dependências das tarefas e de cada conjunto de subtarefas com deteção de
ciclos. Não foi criada uma suite de testes da aplicação nesta preparação.

## Limites e próximo passo

- Execução de `sql/schema.sql` e `sql/verify.sql`: **não executada**;
  pertence à tarefa 1, num banco de teste vazio.
- `psql`, Docker e Podman foram encontrados no PATH, mas a versão e a ligação
  ao PostgreSQL não foram verificadas. `postgres`, `initdb` e `pg_ctl` não
  foram encontrados no PATH e `DATABASE_URL` não estava definida.
- Ruff, pytest e cobertura: **não aplicáveis a este pedido de preparação**;
  não existe ainda implementação Python nem configuração de testes.
- Push, PR e merge: pendentes de autorização; o pedido autoriza o commit local.
- A leitura estrutural do backlog não homologa todas as decisões técnicas ou
  comerciais descritas para tarefas futuras. Cada tarefa exige nova revisão
  dos seus critérios face ao PRD e às decisões efetivamente tomadas.

Após o commit, confirmar a árvore limpa e o hash com `git status --short`
e `git log -1`. A tarefa 1 poderá usar esse commit como base confirmada,
mediante autorização para iniciar, numa branch `task/1-<slug>`.
