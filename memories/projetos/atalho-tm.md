---
title: Atalho tm para Task Master
type: note
permalink: coach-vendas-mcp/projetos/atalho-tm
---

# Atalho tm

- [diagnosis] O comando task-master estava instalado, mas tm não existia no PATH nem como alias no Bash interativo.
- [fix] Criado executável `~/.local/bin/tm` que encaminha argumentos para `~/.local/bin/task-master`, preservando o diretório corrente.
- [verification] `tm list` executado em Bash interativo na pasta do projeto com sucesso; backlog vazio.
- [undo] Remover apenas `~/.local/bin/tm` desfaz o atalho.
