# CI/CD com Terraform no Azure DevOps

Neste laboratório provisionei um Resource Group e uma Storage Account no Azure usando uma pipeline clássica de CI e uma Release Pipeline de CD, tudo pelo navegador, sem precisar instalar o Terraform localmente

## Ambiente utilizado

| Item | Configuração |
| --- | --- |
| Projeto | AulaDevOps (privado) |
| Repositório de execução | Azure Repos Git, branch `main` |
| Região | Brazil South (`brazilsouth`) |
| Agente | Azure Pipelines, `ubuntu-latest` |
| Provider | `hashicorp/azurerm` `~> 4.0` |
| Terraform na CD | `1.17.3`, conforme o log da Release-1 (installer configurado como `latest`) |
| Autenticação | App registration automática + Workload Identity Federation |
| CI / CD | `AulaDevOps-CI` / `AulaDevOps-CD` |

Usei o GitHub para documentar o que fiz no Azure DevOps, não utilizei GitHub Actions neste laboratório. Os arquivos `.tf` seguem o código utilizado durante a prática

Para reproduzir em outra assinatura, é necessário escolher nomes de Storage Accounts disponíveis e manter os mesmos valores no backend e nas tarefas

## 1. Criação da infraestrutura base

1. Acessei o [Portal Azure](https://portal.azure.com/) com uma assinatura ativa
2. Em Resource groups > Create, criei `rg-terraformdevops-001` em Brazil South
3. Na aba Tags, adicionei `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `finalidade=terraform-state` e `gerenciamento=manual`
4. Em Storage accounts > Create, selecionei o RG acima e informei `stterraformdevopss1`, Standard, LRS e Brazil South. Mantive o acesso anônimo a blobs desabilitado

5. Abri Data storage > Containers > Add container e criei `tfstate` com acesso Private

Criei a base manualmente antes de executar a CD, deixando a criação do RG da aplicação a cargo do Terraform

## 2. Configuração do Azure DevOps e da autenticação

1. Acessei [Azure DevOps](https://dev.azure.com/), criei a organização vinculada à assinatura e selecionei Brazil
2. Criei o projeto privado `AulaDevOps`
3. Abri Project settings > Service connections > New service connection > Azure Resource Manager
4. Selecionei App registration (automatic), Workload identity federation, Subscription e a assinatura do laboratório
5. Em Resource group, selecionei All resource groups, pois o Terraform precisava criar um RG que ainda não existia. Nomeei a conexão `sc-terraform-devops`. Mantive Grant access permission to all pipelines desmarcado e autorizei apenas as pipelines necessárias
6. Salvei a conexão. Em Manage App registration, conferi Overview e Certificates & secrets > Federated credentials. Em Managed application in local directory, conferi o Service Principal

7. Em Subscriptions > Access control (IAM), confirmei Contributor para o Service Principal. Na Storage Account base > IAM > Add role assignment, atribuí Storage Blob Data Contributor à mesma identidade. Utilizei a conta inteira como escopo, embora recomende limitar ao container `tfstate` quando possível
8. Instalei a extensão [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) na organização e conferi em Organization settings > Extensions > Installed

A autenticação foi feita por credencial federada, sem certificado ou client secret. O professor solicitou evidência de certificado, mas ainda não confirmei se a credencial federada será aceita no lugar dele

## 3. Preparação do código

Em Repos > Files, inicializei o repositório com README e `.gitignore` para Terraform, depois criei os arquivos abaixo pela opção New > File e fiz os commits na branch `main`

| Arquivo | Conteúdo |
| --- | --- |
| [`variables.tf`](variables.tf) | Região, nome do RG e tags |
| [`backend.tf`](backend.tf) | Backend Azure Blob com OIDC e Entra ID |
| [`site.tf`](site.tf) | Provider AzureRM, RG e Storage Account da aplicação |
| [`.gitignore`](.gitignore) | Exclusão de estado, planos e arquivos locais |

Mantive `terraform.tfstate`, `tfplan`, chaves e a pasta `.terraform` fora do versionamento. O arquivo `.terraform.lock.hcl` pode ser versionado para fixar as versões dos providers, mas não foi incluído nas evidências

## 4. Criação da pipeline CI

1. Em Organization settings > Pipelines > Settings, desativei Disable creation of classic build pipelines e Disable creation of classic release pipelines, pois estavam impedindo o uso do editor clássico
2. Abri Pipelines > New pipeline > Use the classic editor
3. Selecionei Azure Repos Git, projeto e repositório `AulaDevOps`, branch `main`
4. Escolhi Empty job, nomeei a pipeline `AulaDevOps-CI` e selecionei Azure Pipelines / `ubuntu-latest`
5. Adicionei as tarefas na ordem abaixo

| Ordem | Tarefa | Configuração |
| --- | --- | --- |
| 1 | Terraform tool installer | Terraform >= 1.9.0 (recomendo fixar a mesma versão nas duas pipelines para reproduzir) |
| 2 | Bash 3.* | Inline: `terraform init -backend=false` |
| 3 | Bash 3.* | Inline: `terraform validate` |
| 4 | Copy Files 2.* | Source: `$(Build.SourcesDirectory)`; Contents: `*.tf`; Target: `$(Build.ArtifactStagingDirectory)` |
| 5 | Publish Build Artifacts 1.* | Path: `$(Build.ArtifactStagingDirectory)`; Artifact: `drop`; Location: Azure Pipelines |

Nas tarefas Bash, usei o diretório `$(System.DefaultWorkingDirectory)` e deixei Continue on error desmarcado, mantendo a execução condicionada ao sucesso das tarefas anteriores

Foi observado que a tarefa de init da extensão exigia uma conexão com o backend mesmo na validação local, por isso substituí por Bash

6. Salvei com Save & queue e executei na branch `main`
7. Conferi o status Succeeded e a publicação do artefato `drop`

## 5. Criação da Release Pipeline CD

1. Abri Pipelines > Releases > New pipeline > Empty job
2. Nomeei a pipeline `AulaDevOps-CD` e o stage `Desenvolvimento`
3. Em Artifacts > Add, selecionei Build, projeto `AulaDevOps`, source `AulaDevOps-CI`, Default version Latest e alias `_AulaDevOps-CI`
4. Em Tasks > Agent job, selecionei Azure Pipelines e `ubuntu-latest`. Mantive o download automático do artefato

5. Adicionei Terraform tool installer e as tarefas Terraform v5. Utilizei a pasta `$(System.DefaultWorkingDirectory)/_AulaDevOps-CI/drop` para init, plan e apply

### Terraform Init

| Campo | Valor |
| --- | --- |
| Provider / Command | `azurerm` / `init` |
| Additional command arguments | Vazio |
| Use Entra ID for Authentication | Marcado |
| Use CLI flags / ID Token Generation fallback | Desmarcados |
| Azure Backend Service Connection | `sc-terraform-devops` |
| Resource group | `rg-terraformdevops-001` |
| Storage account | `stterraformdevopss1` |
| Container | `tfstate` |
| Key | `terraform.tfstate` |
| Subscription ID Override | Vazio |

### Terraform Plan

Adicionei Terraform v5, provider `azurerm`, command `plan`, argumentos `-out=tfplan` e Azure Provider Service Connection `sc-terraform-devops`. Mantive o mesmo diretório do init.

Salvei a configuração e criei a Release-1 usando o artefato versão 1. Obtive o seguinte resultado:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
Saved the plan to: tfplan
```

### Terraform Apply

A partir do resultado do plan, editei a CD e adicionei Terraform v5, provider `azurerm`, command `apply`, argumentos `tfplan` e Service Connection `sc-terraform-devops`, mantendo a mesma pasta e o mesmo Agent job

O arquivo de plano foi gerado novamente na Release-2, sem depender da máquina temporária da Release-1

Salvei a configuração e criei a Release-2 com o mesmo artefato versão 1, foi observado o status Succeeded. Mantive o plan e o apply no mesmo stage/job para utilizar o plano salvo, sem um estágio separado de aprovação ou transferência

## 6. Verificação do resultado no Azure

Voltei ao portal e abri Resource groups > `rg-auladevops-001` > Overview, onde confirmei que a Storage Account `stauladevopsneo001` foi criada na região Brazil South

As tags que defini no plano foram `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `integracaocontinua=ativada`, `entregacontinua=ativada`, `gerenciamento=terraform` e `workspace=default`

Na captura final do RG não registrei a aba Tags, então ainda falta conferir os valores aplicados. Também posso registrar o log individual do apply e a presença do blob `terraform.tfstate` no container privado, sem compartilhar seu conteúdo

## Resultado das execuções

| Execução | Resultado observado |
| --- | --- |
| CI #1 | Succeeded, artefato `drop` publicado |
| Release-1 | Succeeded, 2 criações planejadas, nenhum destroy |
| Release-2 | Succeeded, RG e Storage Account confirmados no portal |

Testei o fluxo com disparos manuais. Os gatilhos automáticos da CI e da CD ainda não foram testados, podem ser configurados em Triggers para `main` e no ícone de raio do artefato da release

Na aula foram apresentados dois stages separados, Planejar Infraestrutura e Aplicar Infraestrutura, enquanto executei os dois dentro de Desenvolvimento. Ainda falta confirmar com o professor se essa configuração atende à entrega

## 7. Encerramento

Após a entrega, pretendo remover os recursos que não vou mais utilizar e desativar eventuais gatilhos. Primeiro será necessário revisar o plano de destruição do Terraform e remover a infraestrutura gerenciada, antes de excluir a base que guarda o estado

Também pretendo remover a Service Connection e suas permissões quando não forem mais necessárias, sem excluir o RG `VisualStudioOnline-...` ou recursos de outros projetos. A limpeza final ainda não foi registrada e as Storage Accounts podem gerar custos

## Documentação complementar

As capturas do passo a passo foram organizadas separadamente na pasta `evidencias`, numeradas pela ordem do laboratório, com os dados de identificação ocultados

[Erros e soluções](erros-e-solucoes/README.md)

Não incluí prints do instrutor, tokens, segredos ou arquivos de estado. O projeto não inclui hospedagem de site estático
