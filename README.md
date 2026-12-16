# CI/CD com Terraform no Azure DevOps

Neste laboratório provisionei um Resource Group e uma Storage Account no Azure usando pipelines clássicas de CI e CD, fiz todo o processo pelo navegador, sem instalar o Terraform localmente

## Ambiente utilizado

- Projeto privado: `AulaDevOps`
- Azure Repos Git, branch `main`
- Região: Brazil South (`brazilsouth`)
- Agente: Azure Pipelines / `ubuntu-latest`
- Provider: `hashicorp/azurerm` ~> 4.0
- Terraform na CD: 1.17.3, conforme o log da Release-1, com o instalador configurado como latest
- Autenticação: Workload Identity Federation

Usei o GitHub para documentar a prática, as pipelines foram configuradas no Azure DevOps

## 1. Criação da infraestrutura base

Acessei o [Portal Azure](https://portal.azure.com/) com uma assinatura ativa

1. Em Resource groups > Create, criei `rg-terraformdevops-001` na região Brazil South
2. Adicionei as tags `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `finalidade=terraform-state` e `gerenciamento=manual`
3. Em Storage accounts > Create, selecionei o RG base e criei `stterraformdevopss1`, Standard, LRS, mantendo o acesso anônimo desabilitado
4. Em Data storage > Containers, criei o container privado `tfstate`

Essa parte foi feita manualmente, o RG da aplicação ficou a cargo do Terraform

## 2. Configuração do Azure DevOps

1. Acessei o [Azure DevOps](https://dev.azure.com/), criei a organização e vinculei a assinatura do Azure
2. Criei o projeto privado `AulaDevOps`
3. Em Project settings > Service connections, adicionei uma conexão Azure Resource Manager
4. Selecionei App registration (automatic), Workload identity federation e o escopo Subscription
5. Mantive All resource groups para permitir a criação de um novo RG, dei o nome `sc-terraform-devops` e deixei Grant access permission to all pipelines desmarcado
6. Conferi a App registration, o Service Principal e a credencial federada no Microsoft Entra ID
7. Em Access control (IAM) da assinatura, confirmei a função Contributor e, na Storage Account base, atribuí Storage Blob Data Contributor à mesma identidade

Foi utilizada autenticação federada, sem certificado ou client secret. O professor solicitou uma evidência de certificado, ainda não confirmei se a credencial federada será aceita como substituição

## 3. Instalação da extensão e preparação do código

Instalei a extensão [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) na organização e conferi a instalação em Organization settings > Extensions

Em Repos > Files, inicializei o repositório com README e .gitignore para Terraform, depois criei os arquivos pela opção New > File e fiz os commits na branch `main`

- [variables.tf](variables.tf): região, nome do RG e tags
- [backend.tf](backend.tf): configuração do estado remoto no Azure Blob
- [site.tf](site.tf): provider AzureRM, Resource Group e Storage Account
- [.gitignore](.gitignore): arquivos locais que não devem ser versionados

Mantive arquivos de estado, planos e chaves fora do repositório. Para reproduzir em outra assinatura, é necessário escolher nomes de Storage Accounts disponíveis e manter a configuração correspondente nas tarefas e no backend

## 4. Criação da pipeline CI

Em Organization settings > Pipelines > Settings, foi observado que a criação de pipelines clássicas estava bloqueada, então desativei Disable creation of classic build pipelines e Disable creation of classic release pipelines

1. Abri Pipelines > New pipeline > Use the classic editor
2. Selecionei Azure Repos Git, repositório AulaDevOps e branch main
3. Escolhi Empty job, nomeei a pipeline `AulaDevOps-CI` e selecionei o agente Azure Pipelines / ubuntu-latest
4. Adicionei as tarefas nesta ordem:

- Terraform tool installer (versão compatível com Terraform >= 1.9.0)
- Bash: `terraform init -backend=false`
- Bash: `terraform validate`
- Copy Files
- Publish Build Artifacts

Nas tarefas Bash, utilizei o diretório `$(System.DefaultWorkingDirectory)`, com Continue on error desmarcado. Foi notado que a extensão exigia uma Service Connection mesmo na inicialização sem backend, por isso utilizei Bash

Configurei Copy Files com os seguintes valores:

- Source Folder: `$(Build.SourcesDirectory)`
- Contents: `*.tf`
- Target Folder: `$(Build.ArtifactStagingDirectory)`

Em Publish Build Artifacts, utilizei `$(Build.ArtifactStagingDirectory)` como caminho e `drop` como nome do artefato, com publicação em Azure Pipelines

Salvei com Save & queue e executei na branch main, a CI terminou com status Succeeded e publicou o artefato

## 5. Criação da pipeline CD

1. Abri Pipelines > Releases > New pipeline > Empty job
2. Nomeei a pipeline `AulaDevOps-CD` e o stage `Desenvolvimento`
3. Em Artifacts > Add, selecionei Build, projeto AulaDevOps, source AulaDevOps-CI, Default version Latest e alias `_AulaDevOps-CI`
4. Em Agent job, selecionei Azure Pipelines / ubuntu-latest
5. Adicionei Terraform tool installer e as tarefas Terraform v5

Utilizei o mesmo diretório nas tarefas de init, plan e apply:

```text
$(System.DefaultWorkingDirectory)/_AulaDevOps-CI/drop
```

### Terraform Init

Selecionei o provider azurerm e o comando init, marquei Use Entra ID for Authentication e mantive Use CLI flags e ID Token Generation fallback desmarcados

Configurei o backend com:

- Service Connection: `sc-terraform-devops`
- Resource Group: `rg-terraformdevops-001`
- Storage Account: `stterraformdevopss1`
- Container: `tfstate`
- Key: `terraform.tfstate`

Deixei os argumentos adicionais e Subscription ID Override vazios

### Terraform Plan

Adicionei Terraform v5 com provider azurerm, comando plan, Service Connection `sc-terraform-devops` e argumento `-out=tfplan`

Salvei e criei a Release-1 com o artefato versão 1, o resultado foi:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
Saved the plan to: tfplan
```

### Terraform Apply

A partir do resultado do plan, editei a CD e adicionei Terraform v5 com provider azurerm, comando apply, argumento `tfplan` e a mesma Service Connection

Mantive o plan e o apply no mesmo stage e Agent job para que o arquivo tfplan fosse gerado e aplicado na mesma execução

Criei a Release-2 usando o artefato versão 1 e conferi o status Succeeded

## 6. Verificação do resultado

Voltei ao Portal Azure, abri Resource groups > `rg-auladevops-001` > Overview e confirmei a criação da Storage Account `stauladevopsneo001` na região Brazil South

- CI #1: concluída, artefato drop publicado
- Release-1: concluída, duas criações planejadas
- Release-2: concluída, recursos confirmados no Azure

Os disparos foram manuais, os gatilhos automáticos ainda não foram testados. Na aula foram apresentados dois stages separados, enquanto executei o plan e o apply dentro de Desenvolvimento

As tags foram definidas no código, mas ainda falta registrar a aba Tags do RG criado e confirmar a equivalência da configuração com o que foi solicitado pelo professor

## 7. Encerramento

Após a entrega, pretendo remover os recursos do laboratório que não vou mais utilizar, revisando primeiro o plano de destruição do Terraform antes de excluir o backend

A limpeza final ainda não foi registrada. Não vou excluir o RG VisualStudioOnline ou recursos de outros projetos

## Evidências e erros

As capturas foram organizadas em sequência, de 001 a 039, com os dados de identificação ocultados

- [Evidências](evidencias/)
- [Erros e soluções](erros-e-solucoes/README.md)
