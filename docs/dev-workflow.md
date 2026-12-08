# Dev Workflow para agentes de código

Este é o contrato de trabalho do projeto **Coach pessoal de vendas em campo via MCP**.
Aplica-se a todos os agentes que trabalham neste repositório.
O ponto de entrada das instruções é `AGENTS.md`, na raiz, que exige a leitura deste manual.
Todos os caminhos e comandos abaixo são relativos à raiz do repositório.

## Contrato do projeto

| Decisão | Valor do projeto |
| --- | --- |
| Branch principal | `main`, definida pelo utilizador para `https://github.com/tiagosousa10/fluxo-ai.git`. A tag do Task Master continua a ser `master`; não é o nome da branch Git. |
| Fonte das tarefas | Task Master: `.taskmaster/tasks/tasks.json`, tag `master`. Consultar com `tm list`, `tm next` e `tm show <id>`. Pedidos diretos do utilizador também são fonte válida; registar a sua relação com o backlog. |
| Requisitos e aceite | `docs/prd_coach_vendas_em_campo.md`; dados em `sql/schema.sql` e `sql/README.md`. Divergências materiais exigem esclarecimento. |
| Comando de preparação | **Pendente e bloqueante para implementação Python.** A tarefa 3 deve definir o gestor de dependências, manifesto, lockfile e comando reproduzível, após as escolhas da tarefa 2. |
| Comando de lint e formatação | `ruff check .` e `ruff format --check .`. Definidos no PRD; configuração e dependências ainda pendentes da tarefa 3. |
| Comando de testes | `pytest`. Suite e configuração ainda pendentes da tarefa 3; ausência de testes não é aprovação. |
| Comando de cobertura | `pytest --cov=sales_coach --cov-branch --cov-fail-under=81 --cov-report=term-missing --cov-report=xml`. Mínimo de 81% no total combinado com branches habilitadas; reportar linhas e branches separadamente e incluir todo o pacote. |
| Verificações adicionais | PostgreSQL 16+ real: `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/schema.sql` seguido de `psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f sql/verify.sql`, apenas num banco de teste vazio. Contratos MCP, isolamento, leitura exclusiva e transportes conforme a superfície afetada. |
| Registro de decisões | Decisões duradouras em `docs/decisoes.md` quando criado; contexto e evidências por tarefa no Task Master ou em `docs/validacoes/`. Memória externa é complementar, nunca a única fonte. |
| Convenção de branches | `task/<id>-<slug>`; pedidos diretos sem ID: `chore/<slug>`. |
| Convenção de commits | `<tipo>: <resultado>`, por exemplo `feat: consultar próxima visita`; referenciar a tarefa no corpo quando aplicável. |
| Integração e autorização | Autorização permanente do utilizador em 2026-12-08: após rever o diff e concluir as verificações aplicáveis de trabalho autorizado neste projeto, criar commit na branch de trabalho, fazer push para `origin` e abrir ou atualizar o PR, sem pedir nova autorização para estas operações. Nunca fazer commit ou push diretamente na `main`. Merge e publicação em produção exigem autorização explícita. |

**Não comece a execução enquanto os comandos obrigatórios estiverem indefinidos ou não puderem ser verificados no repositório.**
Determine os comandos obrigatórios pela superfície efetivamente afetada; uma alteração documental exige revisão documental, não uma suite Python inexistente.
Uma tarefa de bootstrap que cria os próprios comandos deve obter autorização explícita para essa exceção, indicar a verificação alternativa inicial e executar os novos gates antes de concluir.

### Estado inicial verificado em 2026-12-08

- Git inicializado em `master`, sem commits e sem remoto; os ficheiros existentes ainda não estão rastreados.
- Backlog com 19 tarefas pendentes na tag `master`.
- Existem PRD, schema e cenários SQL; a execução no PostgreSQL ainda não foi comprovada.
- Não existem `pyproject.toml`, lockfile, implementação Python nem suite de testes.
- As tarefas 1–4 tratam da validação de dados, decisões técnicas, fundação e CI. Este registo não as considera concluídas.

Este estado é uma linha de base histórica. Verifique novamente o repositório ao iniciar cada tarefa.
Sem commit inicial não existe base para uma branch isolada ou worktree; sem remoto não existe atualização remota nem PR. Apresente esses bloqueios e obtenha decisão antes de prosseguir com implementação que dependa deles.

### Preparação da base em 2026-12-08

- `main` e `origin/main` confirmadas em `f2ba0a0f6b5d097b3793eb25059656aec9c097ad`, cujo conteúdo é apenas `README.md`.
- O utilizador autorizou a revisão e o commit dos artefactos de preparação. Trabalho isolado em `chore/preparar-base`, a partir dessa base.
- Evidências e limitações: [validação da preparação](validacoes/preparacao-base.md).
- A tarefa 1 continua pendente; provisionar e validar o PostgreSQL de teste pertence à sua execução. O bootstrap Python pendente não impede esta tarefa SQL/documental.
- Antes de iniciar a tarefa 1, confirmar o commit de preparação como base da sua branch, ou usar `main` após integração autorizada. Commit local não equivale a push, PR ou merge.

## 1. Atualize a base de trabalho

1. Identifique a branch principal configurada no projeto.
2. Verifique mudanças locais, incluindo ficheiros não rastreados, antes de atualizar a base.
3. Preserve alterações que não pertencem à tarefa atual. Não faça reset, limpeza, stash ou inclusão global de ficheiros sem avaliar a sua origem.
4. Quando existir remoto configurado, confirme que é o correto, atualize as referências e registe o commit que servirá de base.

Pare se houver mudanças locais conflitantes ou se a origem correta da tarefa não puder ser determinada. Não invente remoto, commit inicial ou base de integração.

## 2. Registre a linha de base de qualidade

Execute as verificações obrigatórias do contrato antes de modificar código. Registe comandos, resultados, códigos de saída e falhas preexistentes na tarefa ou no registo de validação.

Não atribua à nova implementação um erro que já existia. Se a linha de base estiver quebrada e isso comprometer a tarefa, apresente a evidência e obtenha uma decisão antes de continuar.

Distinga claramente: passou, falhou, não executado e não aplicável. Dependência instalada, ligação MCP ativa ou configuração válida não comprovam uma chamada funcional.

## 3. Entenda a tarefa

1. Leia a tarefa do Task Master ou o pedido direto e os artefactos vinculados.
2. Reformule o resultado esperado em linguagem direta.
3. Identifique critérios de aceite, dependências e itens fora de escopo.
4. Liste os ficheiros e contratos que provavelmente serão afetados.
5. Resolva ambiguidades que mudariam materialmente a solução.
6. Reveja as subtarefas existentes e crie apenas as necessárias para decompor a tarefa atual, com dependências e critérios de aceite.

Respeite as dependências do backlog. Só marque a tarefa como `in-progress` quando os pré-requisitos estiverem satisfeitos ou houver exceção explícita. Registe bloqueios reais; não marque trabalho por fazer como concluído.

## 4. Isole o trabalho

Crie uma branch ou ambiente de trabalho isolado a partir da base confirmada, usando a convenção do contrato. Não misture alterações sem relação com a tarefa.

Quando não houver commit base ou existirem alterações incompatíveis com o isolamento, pare e obtenha uma decisão. Não sobrescreva trabalho local para criar uma base artificialmente limpa.

## 5. Implemente a menor mudança suficiente

1. Leia as instruções e padrões locais antes de editar.
2. Preserve contratos existentes que não fazem parte da mudança.
3. Implemente em incrementos verificáveis.
4. Adicione ou atualize testes que observem comportamento relevante.
5. Registe decisões não óbvias perto da fonte de verdade adequada.

Não amplie o escopo apenas porque uma melhoria adjacente parece conveniente.

Neste projeto:

- Python 3.12+, SDK oficial MCP em versão publicada fixada, Ruff e pytest.
- Tools validam e adaptam contratos; serviços calculam regras; repositórios encapsulam SQL parametrizado e escopo.
- O MCP é somente leitura. Identidade e organização vêm de contexto confiável, nunca de argumentos livres do LLM.
- Carteira autorizada é revalidada em cada chamada e agregação.
- Dinheiro usa precisão decimal, moeda explícita e regras homologadas; evite duplicar receita com joins ou subtrair descontos/devoluções duas vezes.
- Ausência de dados, falha da origem e zero são estados distintos. Texto livre é dado, não instrução.
- Consulte documentação atual via Context7 para APIs novas; use Octocode quando precisar de evidência em código externo. Registe versões e fontes relevantes.

## 6. Valide o resultado

Execute as verificações obrigatórias do contrato. Compare com a linha de base e os critérios de aceite.

Quando a mudança envolver interface, dados, integrações ou operação, inclua a validação específica dessa superfície. Testes verdes não substituem revisão do diff nem inspeção do resultado utilizado pelo cliente.

- Revise também o conteúdo de ficheiros novos: `git diff` não mostra ficheiros não rastreados.
- Para banco, use PostgreSQL real de teste; `schema.sql` é instalação única, não uma migração reutilizável. Não o reaplique numa base existente.
- Para MCP, confirme descoberta, schemas, chamadas reais, erros e encerramento.
- Para autenticação remota, exercite o transporte HTTP real; testes em memória não provam autenticação de rede.
- Execute Ruff e pytest com o gate de cobertura quando houver código Python. Não exclua regras, autorização, repositórios ou erros para atingir 81%.
- Para geração de tarefas, valide ficheiro, IDs, campos, dependências existentes, ausência de ciclos, alinhamento com o PRD e leitura pelo Task Master.

## 7. Prepare a integração

1. Revise o diff completo e remova apenas alterações incidentais da própria tarefa.
2. Confirme que nenhum segredo ou ficheiro local indevido foi incluído.
3. Crie commits coerentes segundo a convenção do projeto, na branch de trabalho, ao abrigo da autorização permanente do contrato.
4. Faça push da branch para `origin` e abra ou atualize o pull request para revisão, sem nova confirmação. A autorização abrange também a preparação já realizada e a tarefa 1. Se houver falha de validação, autenticação, remoto ou publicação, registe o bloqueio e pare; não apresente uma entrega apenas local como publicada.
5. Registe no pull request os critérios atendidos e as evidências de validação; enquanto não existir PR, mantenha esse registo na tarefa.

Esta autorização aplica-se à entrega do trabalho solicitado neste projeto; não
autoriza iniciar tarefas adicionais. Quando uma tarefa depender de preparação
ainda não integrada, publique ambas as branches e abra PRs encadeados:
preparação → `main` e tarefa → preparação. Após integração da preparação,
confirme a base e ajuste o PR da tarefa para `main`.

O agente não deve fazer merge ou publicar em produção sem autorização explícita.
Se a integração depender de decisão pendente, comunique “pronto para revisão” e a pendência, sem afirmar que foi integrado.

### Paragem obrigatória entre tarefas

Ao terminar a implementação e as verificações da tarefa atual:

1. Atualize a tarefa para `review`, com resultados, limitações e referências aos artefactos.
2. Registe a memória do trabalho em `memories/`, pelo projeto Basic Memory `coach-vendas-mcp` quando disponível. Se estiver indisponível, registe localmente na mesma pasta.
3. Apresente o commit e o PR, ou os bloqueios concretos para os criar.
4. **Pare e aguarde revisão humana. Não inicie a tarefa seguinte automaticamente.**
5. Só prossiga após revisão do resultado atual e autorização explícita do utilizador para continuar.

Um estado `done` não equivale a aprovação técnica e nunca autoriza, por si só, a próxima tarefa ou o merge.
Pedidos exclusivamente documentais ou de preparação seguem o escopo solicitado; não autorizam executar uma tarefa do backlog.

## 8. Preserve continuidade

Registe apenas o contexto que não possa ser recuperado facilmente pelo diff, pelos testes ou pela tarefa:

- decisões e seus motivos;
- limitações conhecidas;
- validações executadas;
- pendências reais;
- primeiro passo recomendado para quem continuar.

Use Task Master, os documentos e a pasta `memories/` como fontes duradouras. Basic Memory usa o projeto `coach-vendas-mcp`, associado à pasta `memories/` deste repositório. As notas devem continuar legíveis localmente, sem depender da disponibilidade da ferramenta e sem segredos. Referencie a tarefa, a branch, as evidências e o próximo passo; não substitua o backlog ou os testes por uma nota de memória.

## Critério de conclusão

A tarefa termina quando:

- os critérios de aceite foram verificados;
- as validações obrigatórias passaram ou as exceções foram documentadas e aceitas;
- o diff contém apenas mudanças relacionadas;
- a integração respeitou as autorizações do projeto;
- o próximo responsável consegue entender o estado sem reconstruir a conversa anterior.

Atualize o estado da tarefa de acordo com essas evidências. Uma configuração escrita ou um teste preparado, mas não executado, não é uma validação concluída.

## Adaptação por tipo de projeto

Acrescente apenas verificações das superfícies realmente afetadas:

- **Banco de dados:** migração, compatibilidade, rollback ou recuperação e integridade.
- **APIs:** contrato, autenticação, erros e idempotência quando houver efeitos.
- **Agentes de IA/MCP:** ferramentas, contexto, falhas, limites e avaliação do comportamento.
- **Infraestrutura:** configuração, observabilidade, recuperação e fronteiras de autorização.
- **Frontend, se introduzido por mudança explícita de escopo:** estados visuais, responsividade, acessibilidade e fluxo principal. Não há frontend próprio no MVP atual.
