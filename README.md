# CI/CD com Terraform no Azure DevOps

Laboratório prático realizado em 16/12/2026. O projeto provisiona um Resource Group e uma Storage Account no Azure por meio de uma pipeline clássica de CI e uma Release Pipeline de CD. A execução foi realizada pelo navegador, sem instalação local do Terraform.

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

Este repositório GitHub documenta o laboratório; as pipelines foram configuradas no Azure DevOps, não no GitHub Actions. Os arquivos `.tf` reproduzem o código utilizado. Em outra assinatura, substitua os nomes das Storage Accounts por nomes globalmente únicos e mantenha os mesmos valores no backend e nas tarefas. Não reutilize recursos de terceiros.

## 1. Criar a infraestrutura base

1. Acessar o [Portal Azure](https://portal.azure.com/) com uma assinatura ativa.
2. Em Resource groups > Create, criar `rg-terraformdevops-001` em Brazil South.
3. Na aba Tags, adicionar `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `finalidade=terraform-state` e `gerenciamento=manual`.
4. Em Storage accounts > Create, selecionar o RG acima, informar `stterraformdevopss1`, Standard, LRS e Brazil South. Manter acesso anônimo a blobs desabilitado.
5. Abrir Data storage > Containers > Add container, criar `tfstate` com acesso Private.

![Revisão do Resource Group e tags](evidencias/01-infraestrutura-base/01-resource-group.webp)

![Container privado criado](evidencias/01-infraestrutura-base/03-container-tfstate.webp)

A base foi criada manualmente antes da execução da CD. O RG da aplicação não deve ser criado manualmente.

## 2. Configurar Azure DevOps e autenticação

1. Acessar [Azure DevOps](https://dev.azure.com/), criar a organização vinculada à assinatura e selecionar Brazil.
2. Criar o projeto privado `AulaDevOps`.
3. Abrir Project settings > Service connections > New service connection > Azure Resource Manager.
4. Selecionar App registration (automatic), Workload identity federation, Subscription e a assinatura do laboratório.
5. Em Resource group, selecionar All resource groups, pois o Terraform precisa criar um RG que ainda não existe. Nomear a conexão `sc-terraform-devops`. Manter Grant access permission to all pipelines desmarcado; autorizar apenas as pipelines necessárias.
6. Salvar. Em Manage App registration, conferir Overview e Certificates & secrets > Federated credentials. Em Managed application in local directory, conferir o Service Principal.
7. Em Subscriptions > Access control (IAM), confirmar Contributor para o Service Principal. Na Storage Account base > IAM > Add role assignment, atribuir Storage Blob Data Contributor à mesma identidade. No laboratório, o escopo foi a conta inteira; limitar ao container `tfstate` é preferível quando possível.
8. Instalar a extensão [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) na organização e confirmar em Organization settings > Extensions > Installed.

![Service Connection](evidencias/02-autenticacao/02-service-connection.webp)

![Credencial federada](evidencias/02-autenticacao/03-credencial-federada.webp)

A autenticação usada não exigiu certificado nem client secret. O professor solicitou evidência de certificado; a aceitação da credencial federada como substituição não foi confirmada.

## 3. Preparar o código

Em Repos > Files, inicializar o repositório com README e `.gitignore` Terraform. Criar os arquivos abaixo na raiz, utilizando New > File e Commit diretamente na branch `main`.

| Arquivo | Conteúdo |
| --- | --- |
| [`variables.tf`](variables.tf) | Região, nome do RG e tags |
| [`backend.tf`](backend.tf) | Backend Azure Blob com OIDC e Entra ID |
| [`site.tf`](site.tf) | Provider AzureRM, RG e Storage Account da aplicação |
| [`.gitignore`](.gitignore) | Exclusão de estado, planos e arquivos locais |

Não versionar `terraform.tfstate`, `tfplan`, chaves ou a pasta `.terraform`. O arquivo `.terraform.lock.hcl` pode ser versionado para fixar as versões dos providers; ele não foi incluído nas evidências deste laboratório.

![Código da infraestrutura](evidencias/03-repositorio/04-site.webp)

## 4. Criar a pipeline CI

1. Em Organization settings > Pipelines > Settings, desativar somente Disable creation of classic build pipelines e Disable creation of classic release pipelines, caso estejam impedindo o editor clássico.
2. Abrir Pipelines > New pipeline > Use the classic editor.
3. Selecionar Azure Repos Git, projeto e repositório `AulaDevOps`, branch `main`.
4. Escolher Empty job, nomear `AulaDevOps-CI` e selecionar Azure Pipelines / `ubuntu-latest`.
5. Adicionar as tarefas na ordem abaixo.

| Ordem | Tarefa | Configuração |
| --- | --- | --- |
| 1 | Terraform tool installer | Terraform >= 1.9.0 (fixar a mesma versão nas duas pipelines para reproduzir) |
| 2 | Bash 3.* | Inline: `terraform init -backend=false` |
| 3 | Bash 3.* | Inline: `terraform validate` |
| 4 | Copy Files 2.* | Source: `$(Build.SourcesDirectory)`; Contents: `*.tf`; Target: `$(Build.ArtifactStagingDirectory)` |
| 5 | Publish Build Artifacts 1.* | Path: `$(Build.ArtifactStagingDirectory)`; Artifact: `drop`; Location: Azure Pipelines |

Nas tarefas Bash, usar Working Directory `$(System.DefaultWorkingDirectory)` e deixar Continue on error desmarcado. Manter o comportamento de executar somente após sucesso das tarefas anteriores. O init foi executado por Bash porque a extensão exigia uma conexão com o backend mesmo na validação local.

6. Salvar com Save & queue e executar na branch `main`.
7. Conferir o status Succeeded e o artefato `drop` publicado.

![Configuração da CI](evidencias/04-pipeline-ci/05-tarefas.webp)

![CI executada com sucesso](evidencias/04-pipeline-ci/06-execucao.webp)

## 5. Criar a Release Pipeline CD

1. Abrir Pipelines > Releases > New pipeline > Empty job.
2. Nomear a pipeline `AulaDevOps-CD` e o stage `Desenvolvimento`.
3. Em Artifacts > Add, selecionar Build, projeto `AulaDevOps`, source `AulaDevOps-CI`, Default version Latest e alias `_AulaDevOps-CI`.
4. Em Tasks > Agent job, selecionar Azure Pipelines e `ubuntu-latest`. Manter o download automático do artefato.
5. Adicionar Terraform tool installer e as tarefas Terraform v5. Usar a pasta `$(System.DefaultWorkingDirectory)/_AulaDevOps-CI/drop` para init, plan e apply.

![Artefato da CI conectado à CD](evidencias/05-pipeline-cd/01-artefato.webp)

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

![Backend da CD](evidencias/05-pipeline-cd/05-backend.webp)

### Terraform Plan

Adicionar Terraform v5, provider `azurerm`, command `plan`, argumentos `-out=tfplan`, Azure Provider Service Connection `sc-terraform-devops`. Manter o mesmo diretório do init.

Salvar e criar a Release-1 usando o artefato versão 1. O resultado registrado foi:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
Saved the plan to: tfplan
```

![Primeira release concluída](evidencias/05-pipeline-cd/08-release-1.webp)

### Terraform Apply

Após revisar o plano, editar a definição da CD e adicionar Terraform v5, provider `azurerm`, command `apply`, argumentos `tfplan`, Service Connection `sc-terraform-devops`. Manter a mesma pasta e o mesmo Agent job. O arquivo de plano é gerado novamente na Release-2; não é reutilizado da máquina temporária da Release-1.

Salvar, criar a Release-2 usando o mesmo artefato versão 1 e conferir o status Succeeded. Nesta execução, planejamento e aplicação ficaram no mesmo stage/job para usar o plano salvo. Não foi configurado um estágio separado de aprovação ou transferência de plano.

![Configuração do Apply](evidencias/05-pipeline-cd/09-apply.webp)

![Release-2 concluída](evidencias/05-pipeline-cd/10-release-2.webp)

## 6. Verificar o resultado no Azure

No portal, abrir Resource groups > `rg-auladevops-001` > Overview. O recurso `stauladevopsneo001`, do tipo Storage account, foi encontrado na região Brazil South.

![Grupos de recursos](evidencias/06-resultado-final/02-resource-groups.webp)

![Storage Account provisionada](evidencias/06-resultado-final/03-storage-provisionado.webp)

As tags previstas no plano são `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `integracaocontinua=ativada`, `entregacontinua=ativada`, `gerenciamento=terraform` e `workspace=default`. A captura final do RG não mostra a aba Tags; para completar a evidência solicitada pelo professor, abrir essa aba e registrar os valores efetivamente aplicados. Também é possível registrar o log individual do Apply e o blob `terraform.tfstate` no container privado, sem abrir ou compartilhar seu conteúdo.

## Resultado das execuções

| Execução | Resultado observado |
| --- | --- |
| CI #1 | Succeeded, artefato `drop` publicado |
| Release-1 | Succeeded, 2 criações planejadas, nenhum destroy |
| Release-2 | Succeeded, RG e Storage Account confirmados no portal |

![Histórico de jobs](evidencias/06-resultado-final/01-historico-jobs.webp)

O fluxo foi testado com disparos manuais. Para ativar integração contínua automática, habilitar a CI em Triggers para `main`; para criar releases automaticamente, usar o ícone de raio do artefato e configurar o filtro de branch. Essas opções não foram comprovadas por uma execução automática, portanto não são apresentadas como concluídas. A aula também mostrava dois stages separados (Planejar Infraestrutura e Aplicar Infraestrutura); o laboratório documentado executou ambos dentro de Desenvolvimento. A equivalência para entrega deve ser conferida com o professor.

## 7. Encerramento

Depois de coletar as evidências e entregar o trabalho, desativar eventuais gatilhos e remover somente os recursos do laboratório que não serão mais usados. Preferir destruir a infraestrutura gerenciada pelo Terraform com um plano de destruição revisado antes de excluir a base que guarda o estado. Remover a Service Connection e as permissões específicas quando não forem necessárias. Não excluir o RG `VisualStudioOnline-...` nem recursos alheios ao projeto. Não foi registrada a limpeza final; Storage Accounts podem gerar custos de armazenamento e operações.

## Documentação complementar

- [Índice de evidências](evidencias/README.md)
- [Problemas encontrados e soluções](erros-e-solucoes/README.md)

As capturas são do laboratório executado, com dados de identificação ocultados. Não foram incluídos prints do instrutor, tokens, segredos ou arquivos de estado. Não há hospedagem de site estático configurada neste código.
