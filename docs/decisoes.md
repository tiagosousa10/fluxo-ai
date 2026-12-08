# Decisões de descoberta — tarefa 2

Registo inicial: 2026-12-08. As escolhas técnicas abaixo servem ao protótipo.
As hipóteses comerciais precisam de confirmação escrita antes do piloto.

A [tarefa 1](validacoes/tarefa-1.md) está integrada na `main` pelo
[PR #2](https://github.com/tiagosousa10/fluxo-ai/pull/2). O
[mapeamento](mapeamento.md) é a referência de dados; a origem real, a cadência
e os responsáveis pelos controlos da importação ainda não foram confirmados.

## Decisões técnicas

| Decisão | Opção | Responsável | Estado e evidência |
| --- | --- | --- | --- |
| SDK MCP | [`mcp==1.30.0`](https://pypi.org/project/mcp/1.30.0/), API oficial de alto nível `FastMCP`; Python 3.12 como mínimo. | Engenharia | Selecionado para o protótipo; import e chamadas reais em `stdio` e Streamable HTTP verificados em 2026-12-08. |
| Driver PostgreSQL | [`asyncpg==0.32.0`](https://pypi.org/project/asyncpg/0.32.0/); pool assíncrono no ciclo de vida do servidor, SQL parametrizado e credencial de leitura exclusiva. | Engenharia | Selecionado; pool e round-trip de `NUMERIC`/`Decimal` verificados em PostgreSQL 16.16 em 2026-12-08. |
| Cliente móvel | Claude para iOS/Android via conector personalizado remoto, com OAuth individual. | Produto + engenharia | Candidato com [suporte móvel documentado](https://support.claude.com/en/articles/11175166-getting-started-with-custom-connectors-using-remote-mcp); conta, versão/build do dispositivo e teste ponta a ponta pendentes. Não há pacote Python do cliente móvel a fixar. |
| Identidade `stdio` | Identidade única por processo, definida por configuração confiável: organização, emissor e subject. Resolver consultor ativo; falhar no arranque se o vínculo não for único e válido. | Engenharia | Desenho proposto; chamada `stdio` observada com ferramenta sintética, ainda sem mapeamento de identidade real. |
| Autenticação HTTP | OAuth com tokens de acesso Bearer por pessoa, TLS e `FastMCP` como servidor de recursos. Proposta de JWT de acesso assinado, se o emissor escolhido o suportar. Escopo inicial `sales:read`. | Engenharia + responsável pelo IdP, a nomear | Verificador sintético exercitado via HTTP real. Emissor, cliente OAuth, chaves e claims reais a confirmar. |
| Fuso | `organizations.timezone` como fuso IANA; `Europe/Lisbon` no protótipo. Instantes armazenados com `timestamptz`; dias de calendário definidos em fuso local. | Engenharia + comercial | Proposta; transições de horário de verão verificadas em 2026-12-08. Fuso operacional a confirmar. |
| Moeda | EUR para fixtures. Valores em `Decimal`, moeda ISO explícita por grupo; sem conversão implícita. Proposta: apresentar EUR com duas casas, `ROUND_HALF_UP` quando for preciso arredondar uma saída, sem re-arredondar os montantes de origem em cada agregação. | Financeiro + engenharia | Hipótese de protótipo, a homologar com RN-02/RN-03. |

`FastMCP` evita registo manual das ferramentas e deriva schemas das assinaturas;
a API de baixo nível fica reservada para contratos que a API de alto nível
não consiga representar. O SDK v2 foi considerado, mas renomeia a API de alto
nível para `MCPServer` e tem outras mudanças incompatíveis; foi fixada a
linha v1 que o protótipo exercitou. Rever a escolha antes do piloto, sem
misturar APIs de versões diferentes. Psycopg 3 foi considerado; para o
protótipo foi suficiente o pool e o suporte decimal observados no `asyncpg`.
O cliente Python do SDK serve para testes de transporte, sem substituir o teste
no dispositivo móvel.

### Identidade e fronteiras de autorização

- Em HTTP, validar assinatura com as chaves do emissor configurado, algoritmo
  permitido, `iss`, `aud` do recurso MCP, validade temporal, `sub` e escopo
  antes de criar a identidade da chamada. Se o IdP usar tokens opacos,
  rever o contrato para introspeção autenticada. Não usar ID tokens como
  tokens de acesso e não encaminhar tokens para a base de dados.
- Mapear emissor/subject para `consultants` com um contexto de organização
  confiável. Como o par pode repetir-se entre organizações, rejeitar
  resultado ambíguo se a organização não estiver previamente vinculada.
  Revalidar consultor ativo e carteira vigente em toda chamada e agregação.
  Argumentos da ferramenta não podem escolher organização ou consultor.
- Para o cliente móvel, confirmar conector no plano/conta do piloto,
  HTTPS na porta 443 e acessibilidade a partir da infraestrutura da Anthropic.
  Validar, com dados sintéticos, descoberta, login e renovação OAuth,
  `tools/list`, chamada autenticada e negação ao utilizador sem escopo.
  O endpoint de teste local não deve ser publicado como parte desta tarefa.
- **Tarefa 7:** integrar a identidade e o escopo. **Tarefa 8:** provar
  leitura exclusiva no PostgreSQL. **Tarefa 9:** configurar os dois
  transportes e testar autenticação pela rede. **Tarefa 12:** resolver
  a próxima visita por instantes e apresentar o horário no fuso local.
  **Tarefa 13:** usar períodos civis no fuso local e separar as moedas.
  **Tarefa 19:** validar cliente e credenciais do piloto, aplicar os
  critérios de aceite abaixo e verificar duas identidades de teste.

Em períodos civis, construir cada fronteira de dia no fuso da organização,
convertê-la para um instante e usar intervalos `[início, fim)`. Um dia com
mudança de hora pode não ter 24 horas. Para a vigência de políticas de
desconto, comparar o instante atual do servidor, sem truncar para data.

## Regras comerciais para homologação

Em 2026-12-08 todas as linhas abaixo estão **pendentes**. Os números são
exemplos para obter respostas, sem valor de aprovação.

| Decisão e responsável proposto | Hipótese para o protótipo e exemplo | Confirmação a obter |
| --- | --- | --- |
| RN-02 — receita, impostos e frete; financeiro | Venda 100, desconto 10, imposto 18 e frete 5: receita de mercadoria 90, sem somar imposto/frete. Se a origem já entrega 90 líquidos, não deduzir 10 novamente. | Campo oficial da origem, tratamento de impostos, frete, bonificações, estornos e regime de arredondamento. |
| RN-02 — devoluções; financeiro + integração | Em janeiro, venda líquida de 90; em fevereiro, devolução `posted` de 20: janeiro 90, fevereiro −20, saldo do intervalo 70. Rascunhos não entram. | Data de reconhecimento e tratamento de correções, devoluções parciais e limite agregado. |
| RN-02/RN-03 — transferência de carteira; comercial + financeiro | A faturou 90; cliente passa para B. A venda continua atribuída a A; a carteira atual é revalidada. Até homologação, metas/ranking limitam eventos ao vendedor histórico **e** à carteira atual; negar histórico transferido no briefing/ciclo quando o acesso não estiver confirmado. | Separar atribuição financeira, visibilidade de compras e notas, e histórico após transferência; confirmar em que relatórios cada consultor pode ver os 90. |
| RN-03 — metas; comercial + financeiro | Meta mensal de 100 com realizado 70: 70%, restante 30. Meta 0: percentual nulo com `zero_target`. Meta ausente: `no_data`, com realizado disponível. Não ratear metas de períodos parciais. | Período, moeda, atribuição, mínimos para consolidar metas, escala e arredondamento monetário e do percentual. |
| RN-04 — ciclo; comercial | Compras em 1, 11 e 26 de janeiro: intervalos 10 e 15, mediana 12,5 arredondada para 13. Próxima data esperada 8 de fevereiro; a 10 de fevereiro há 2 dias de atraso. Ciclo cadastrado válido prevalece. | Regras de clientes sazonais e de transferência, calendário, quando o histórico é suficiente e a quem cabe manter o ciclo cadastrado. |
| RN-05 — descontos; comercial + responsável por política de preços | Políticas de 5% geral e 8% específica numa base elegível de 1.000: sem precedência confirmada, `undetermined`. Se a específica prevalecer e o contexto estiver completo, teto 8% sobre a base elegível, equivalente a 80. | Precedência, acumulação, moeda de `order_amount`, condição de pagamento, base de incidência e alçada. |
| Origem/cadência e controlos G01–G03; dados + financeiro | Dados sintéticos no protótipo. Integração e financeiro devem garantir reconciliação de itens/cabeçalho, limite das devoluções e imutabilidade financeira na camada de escrita. | Sistema fonte, frequência/atraso aceitável, responsável nominal por controlo e procedimentos de correção. |

Para homologar, obter resposta escrita do comercial e do financeiro por linha,
com nome, data, exemplo acordado e referência à ata ou confirmação. O piloto da
tarefa 19 permanece bloqueado enquanto houver decisões impeditivas RN-02 a
RN-05 pendentes, origem/controlo dos dados sem responsável, ou cliente móvel e
login sem validação real. As hipóteses já identificadas permitem prototipar com
dados sintéticos.

## Evidência técnica — 2026-12-08

Foi criado um ambiente novo fora do checkout com `uv venv --python 3.12`
e instalado `mcp==1.30.0` e `asyncpg==0.32.0` com `uv pip install --python`
direcionado ao ambiente. Python observado: **3.12.14**. O pin das dependências
diretas está acima; manifesto e lockfile são entregáveis da tarefa 3.

| Verificação | Resultado observado |
| --- | --- |
| Confirmação da tarefa 1 na `main` (`121fd0c`) | `bash scripts/validate-schema.sh <diretório-novo>` passou em duas bases descartáveis, catálogo idêntico, rollback e limpeza confirmados. |
| MCP `stdio` e Streamable HTTP | Servidor de teste `FastMCP` e cliente oficial inicializaram, descobriram e chamaram `fixture_echo(42)` com resultado `{"value":42}` nos dois transportes. HTTP sobre socket real em loopback, com JSON stateless. |
| Autorização HTTP | Token sintético válido teve acesso; ausente/inválido/recurso incorreto retornaram 401 e falta de escopo retornou 403. O desafio anunciou metadata do recurso. A prova de conceito valida a integração do verificador com o SDK, sem provar JWT, IdP real, TLS ou OAuth móvel. |
| Driver | Num PostgreSQL 16.16 descartável via socket Unix, `asyncpg.create_pool` abriu e encerrou um pool; `SELECT $1::numeric` preservou `Decimal('123.45')`. Privilégios da futura conta MCP pertencem à verificação de integração. |
| Europe/Lisbon | 2026-03-29 01:00 UTC → 02:00 +01:00; 2026-10-25 01:00 UTC → 01:00 +00:00. Instantes imediatamente anteriores foram também verificados. |

Referências: [autorização no SDK 1.30.0](https://github.com/modelcontextprotocol/python-sdk/blob/v1.30.0/docs/authorization.md),
[cliente no SDK 1.30.0](https://github.com/modelcontextprotocol/python-sdk/blob/v1.30.0/docs/client.md),
[migração para o SDK 2.3.0](https://github.com/modelcontextprotocol/python-sdk/blob/v2.3.0/docs/migration.md)
e [API do asyncpg](https://magicstack.github.io/asyncpg/current/api/index.html).
