# Erros e soluções

Durante o laboratório foram observados alguns problemas de configuração, deixei aqui o registro do que aconteceu e das mudanças que fiz para seguir com o projeto

## 1. Redirecionamento e falha de DNS

Ao acessar o Azure DevOps, fui redirecionado para a tela de login e para o Portal Azure, depois um link `aka.ms` apresentou `DNS_PROBE_FINISHED_NXDOMAIN`

Retomei o cadastro pela página de criação da organização do Azure DevOps, a causa exata da falha de DNS não foi confirmada

## 2. Assinatura não encontrada

Foi observado que a assinatura estava ativa no Portal Azure, mas não aparecia no cadastro da organização

Conferi o diretório, o status da assinatura e a função Owner em Subscriptions > Access control (IAM). Em outra tentativa, `Azure subscription 1` apareceu no seletor de cobrança, sem precisar criar uma nova assinatura. Não ficou confirmado qual ação resolveu o problema

## 3. Escopo da Service Connection

Inicialmente selecionei o RG base como escopo, depois alterei para All resource groups antes de salvar, já que o Terraform precisava criar outro RG

A permissão Storage Blob Data Contributor acabou sendo atribuída na Storage Account inteira em vez de apenas no container. Mantive essa configuração porque funcionou, sem adicionar a função Owner à automação

## 4. Classic Editor e Releases não apareciam

Foi notado que a criação de pipelines clássicas estava bloqueada pelas configurações da organização

Em Organization settings > Pipelines > Settings, desativei as opções que bloqueavam a criação de classic build pipelines e classic release pipelines, depois os menus passaram a aparecer

## 5. Terraform Init exigindo Service Connection na CI

A tarefa Terraform v5 exigia Azure Backend Service Connection mesmo com `-backend=false`, por isso substituí o init pela tarefa Bash Inline com o comando:

```bash
terraform init -backend=false
```

Também adicionei outra tarefa Bash com `terraform validate`, a CI passou sem precisar autenticar no Azure

## 6. Ordem das tarefas na CI

Foi observado que Copy Files estava depois de Publish Build Artifacts, então alterei a ordem para copiar os arquivos antes de publicar o artefato

Mantive o diretório de staging e a execução publicou o artefato `drop` com sucesso

## 7. Pipeline em Queued

A primeira execução ficou com o relógio azul por um tempo. Conferi Organization settings > Parallel jobs e havia um job Microsoft-hosted gratuito com 1.800 minutos mensais

A pipeline terminou com sucesso sem contratação ou instalação de agente local, não foi confirmada uma falha de capacidade

## 8. Avisos durante o Terraform Plan

Na Release-1 apareceu `Acquiring state lock. This may take a few moments...`. O planejamento terminou e liberou o lock

Foram registrados 444 warnings, o aviso visível mencionava o uso de Service Connection em pipeline clássica, mas estava cortado e não foi possível confirmar a causa de todos os avisos. Não desativei a verificação de estado nem apliquei uma correção específica para esses avisos

O plan indicou duas criações e nenhuma alteração ou exclusão, depois a Release-2 terminou com sucesso e confirmei os recursos no portal

As capturas desse processo foram organizadas junto às demais na pasta `evidencias`
