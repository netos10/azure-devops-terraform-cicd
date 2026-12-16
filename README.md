# CI/CD com Terraform no Azure DevOps

Provisionando um Resource Group e uma Storage Account no Azure por meio de uma pipeline clássica de CI e uma Release Pipeline de CD. Executando todo o processo pelo navegador, sem instalar o Terraform localmente.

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

Utilizei este repositório GitHub para documentar o laboratório. Configurei as pipelines no Azure DevOps, não no GitHub Actions. Os arquivos `.tf` reproduzem o código que utilizei. Para reproduzir o laboratório em outra assinatura, recomendo substituir os nomes das Storage Accounts por nomes globalmente únicos, mantendo os mesmos valores no backend e nas tarefas, sem reutilizar recursos de terceiros.

## 1. Criação da infraestrutura base

1. Acessei o [Portal Azure](https://portal.azure.com/) com uma assinatura ativa.
2. Em Resource groups > Create, criei `rg-terraformdevops-001` em Brazil South.
3. Na aba Tags, adicionei `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `finalidade=terraform-state` e `gerenciamento=manual`.

   ![Revisão do Resource Group e tags](evidencias/01-infraestrutura-base/01-resource-group.webp)

4. Em Storage accounts > Create, selecionei o RG acima e informei `stterraformdevopss1`, Standard, LRS e Brazil South. Mantive o acesso anônimo a blobs desabilitado.

   ![Configuração da Storage Account do backend](evidencias/01-infraestrutura-base/02-storage-account.webp)

5. Abri Data storage > Containers > Add container e criei `tfstate` com acesso Private.

   ![Container tfstate privado criado](evidencias/01-infraestrutura-base/03-container-tfstate.webp)

Criei a base manualmente antes da execução da CD. Deixei a criação do RG da aplicação a cargo do Terraform.

## 2. Configuração do Azure DevOps e da autenticação

1. Acessei [Azure DevOps](https://dev.azure.com/), criei a organização vinculada à assinatura e selecionei Brazil.
2. Criei o projeto privado `AulaDevOps`.

   ![Projeto AulaDevOps no Azure DevOps](evidencias/02-autenticacao/01-projeto.webp)

3. Abri Project settings > Service connections > New service connection > Azure Resource Manager.
4. Selecionei App registration (automatic), Workload identity federation, Subscription e a assinatura do laboratório.
5. Em Resource group, selecionei All resource groups, pois o Terraform precisava criar um RG que ainda não existia. Nomeei a conexão `sc-terraform-devops`. Mantive Grant access permission to all pipelines desmarcado e autorizei apenas as pipelines necessárias.

   ![Service Connection sc-terraform-devops criada](evidencias/02-autenticacao/02-service-connection.webp)

6. Salvei a conexão. Em Manage App registration, conferi Overview e Certificates & secrets > Federated credentials. Em Managed application in local directory, conferi o Service Principal.

   ![Registro da aplicação no Microsoft Entra ID](evidencias/02-autenticacao/04-app-registration.webp)

   ![Credencial federada configurada](evidencias/02-autenticacao/03-credencial-federada.webp)

   ![Service Principal correspondente](evidencias/02-autenticacao/05-service-principal.webp)

7. Em Subscriptions > Access control (IAM), confirmei Contributor para o Service Principal. Na Storage Account base > IAM > Add role assignment, atribuí Storage Blob Data Contributor à mesma identidade. Utilizei a conta inteira como escopo, embora recomende limitar ao container `tfstate` quando possível.

   ![Permissão Contributor na assinatura](evidencias/02-autenticacao/06-iam-contributor.webp)

   ![Revisão da atribuição Storage Blob Data Contributor](evidencias/02-autenticacao/07-iam-blob.webp)

8. Instalei a extensão [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) na organização e conferi em Organization settings > Extensions > Installed.

Utilizei autenticação que não exigiu certificado nem client secret. O professor solicitou evidência de certificado, mas ainda não confirmei a aceitação da credencial federada como substituição.

## 3. Preparação do código

Em Repos > Files, inicializei o repositório com README e `.gitignore` Terraform. Criei os arquivos abaixo na raiz, utilizando New > File e Commit diretamente na branch `main`.

![Repositório inicializado no Azure Repos](evidencias/03-repositorio/01-repositorio.webp)

| Arquivo | Conteúdo |
| --- | --- |
| [`variables.tf`](variables.tf) | Região, nome do RG e tags |
| [`backend.tf`](backend.tf) | Backend Azure Blob com OIDC e Entra ID |
| [`site.tf`](site.tf) | Provider AzureRM, RG e Storage Account da aplicação |
| [`.gitignore`](.gitignore) | Exclusão de estado, planos e arquivos locais |

![Arquivo variables.tf com variáveis e tags](evidencias/03-repositorio/02-variables.webp)

![Arquivo backend.tf com configuração de estado remoto](evidencias/03-repositorio/03-backend.webp)

![Arquivo site.tf com os recursos da infraestrutura](evidencias/03-repositorio/04-site.webp)

Não recomendo versionar `terraform.tfstate`, `tfplan`, chaves ou a pasta `.terraform`. Recomendo versionar `.terraform.lock.hcl` para fixar as versões dos providers; não incluí esse arquivo nas evidências do laboratório.

## 4. Criação da pipeline CI

1. Em Organization settings > Pipelines > Settings, desativei Disable creation of classic build pipelines e Disable creation of classic release pipelines, pois estavam impedindo o uso do editor clássico.
2. Abri Pipelines > New pipeline > Use the classic editor.
3. Selecionei Azure Repos Git, projeto e repositório `AulaDevOps`, branch `main`.

   ![Origem do código e branch main](evidencias/04-pipeline-ci/01-origem.webp)

4. Escolhi Empty job, nomeei a pipeline `AulaDevOps-CI` e selecionei Azure Pipelines / `ubuntu-latest`.
5. Adicionei as tarefas na ordem abaixo.

| Ordem | Tarefa | Configuração |
| --- | --- | --- |
| 1 | Terraform tool installer | Terraform >= 1.9.0 (recomendo fixar a mesma versão nas duas pipelines para reproduzir) |
| 2 | Bash 3.* | Inline: `terraform init -backend=false` |
| 3 | Bash 3.* | Inline: `terraform validate` |
| 4 | Copy Files 2.* | Source: `$(Build.SourcesDirectory)`; Contents: `*.tf`; Target: `$(Build.ArtifactStagingDirectory)` |
| 5 | Publish Build Artifacts 1.* | Path: `$(Build.ArtifactStagingDirectory)`; Artifact: `drop`; Location: Azure Pipelines |

Nas tarefas Bash, utilizei Working Directory `$(System.DefaultWorkingDirectory)` e mantive Continue on error desmarcado. Mantive a execução condicionada ao sucesso das tarefas anteriores. Executei o init por Bash porque a extensão exigia uma conexão com o backend mesmo na validação local.

![Configuração do Terraform Init por Bash](evidencias/04-pipeline-ci/03-init-bash.webp)

![Configuração do Terraform Validate por Bash](evidencias/04-pipeline-ci/04-validate.webp)

![Ordem final das tarefas de CI e cópia de arquivos](evidencias/04-pipeline-ci/05-tarefas.webp)

6. Salvei com Save & queue e executei na branch `main`.
7. Conferi o status Succeeded e a publicação do artefato `drop`.

   ![CI executada com sucesso](evidencias/04-pipeline-ci/06-execucao.webp)

## 5. Criação da Release Pipeline CD

1. Abri Pipelines > Releases > New pipeline > Empty job.
2. Nomeei a pipeline `AulaDevOps-CD` e o stage `Desenvolvimento`.
3. Em Artifacts > Add, selecionei Build, projeto `AulaDevOps`, source `AulaDevOps-CI`, Default version Latest e alias `_AulaDevOps-CI`.

   ![Artefato da CI conectado à CD](evidencias/05-pipeline-cd/01-artefato.webp)

4. Em Tasks > Agent job, selecionei Azure Pipelines e `ubuntu-latest`. Mantive o download automático do artefato.

   ![Configuração do agente Ubuntu](evidencias/05-pipeline-cd/02-agente.webp)

5. Adicionei Terraform tool installer e as tarefas Terraform v5. Utilizei a pasta `$(System.DefaultWorkingDirectory)/_AulaDevOps-CI/drop` para init, plan e apply.

   ![Configuração do instalador Terraform](evidencias/05-pipeline-cd/03-installer.webp)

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

![Configuração do comando Terraform Init](evidencias/05-pipeline-cd/04-init.webp)

![Backend da CD e autenticação Entra ID](evidencias/05-pipeline-cd/05-backend.webp)

![Container e chave do estado Terraform](evidencias/05-pipeline-cd/06-container.webp)

### Terraform Plan

Adicionei Terraform v5, provider `azurerm`, command `plan`, argumentos `-out=tfplan` e Azure Provider Service Connection `sc-terraform-devops`. Mantive o mesmo diretório do init.

![Configuração do Terraform Plan com saída tfplan](evidencias/05-pipeline-cd/07-plan.webp)

Salvei a configuração e criei a Release-1 usando o artefato versão 1. Obtive o seguinte resultado:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
Saved the plan to: tfplan
```

![Primeira release concluída](evidencias/05-pipeline-cd/08-release-1.webp)

### Terraform Apply

Após revisar o plano, editei a definição da CD e adicionei Terraform v5, provider `azurerm`, command `apply`, argumentos `tfplan` e Service Connection `sc-terraform-devops`. Mantive a mesma pasta e o mesmo Agent job. Gerei novamente o arquivo de plano na Release-2, sem reutilizá-lo da máquina temporária da Release-1.

![Configuração do Terraform Apply utilizando tfplan](evidencias/05-pipeline-cd/09-apply.webp)

Salvei a configuração, criei a Release-2 usando o mesmo artefato versão 1 e conferi o status Succeeded. Mantive o planejamento e a aplicação no mesmo stage/job para utilizar o plano salvo. Não configurei um estágio separado de aprovação ou transferência de plano.

![Release-2 concluída](evidencias/05-pipeline-cd/10-release-2.webp)

## 6. Verificação do resultado no Azure

No portal, abri Resource groups > `rg-auladevops-001` > Overview. Confirmei a presença do recurso `stauladevopsneo001`, do tipo Storage account, na região Brazil South.

![Grupos de recursos](evidencias/06-resultado-final/02-resource-groups.webp)

![Storage Account provisionada](evidencias/06-resultado-final/03-storage-provisionado.webp)

Defini as seguintes tags no plano: `ambiente=desenvolvimento`, `projeto=AulaDevOps`, `integracaocontinua=ativada`, `entregacontinua=ativada`, `gerenciamento=terraform` e `workspace=default`. Na captura final do RG, não registrei a aba Tags. Para completar a evidência solicitada pelo professor, ainda preciso abrir essa aba e registrar os valores efetivamente aplicados. Também posso registrar o log individual do Apply e o blob `terraform.tfstate` no container privado, sem abrir ou compartilhar seu conteúdo.

## Resultado das execuções

| Execução | Resultado observado |
| --- | --- |
| CI #1 | Succeeded, artefato `drop` publicado |
| Release-1 | Succeeded, 2 criações planejadas, nenhum destroy |
| Release-2 | Succeeded, RG e Storage Account confirmados no portal |

![Histórico de jobs](evidencias/06-resultado-final/01-historico-jobs.webp)

Testei o fluxo com disparos manuais. Para ativar a integração contínua automática, posso habilitar a CI em Triggers para `main`; para criar releases automaticamente, posso usar o ícone de raio do artefato e configurar o filtro de branch. Não comprovei essas opções por uma execução automática, por isso não as apresento como concluídas. A aula também mostrava dois stages separados (Planejar Infraestrutura e Aplicar Infraestrutura); executei ambos dentro de Desenvolvimento. Ainda preciso confirmar com o professor a equivalência para a entrega.

## 7. Encerramento

Após coletar as evidências e entregar o trabalho, pretendo desativar eventuais gatilhos e remover somente os recursos do laboratório que não utilizarei mais. Pretendo destruir a infraestrutura gerenciada pelo Terraform com um plano de destruição revisado antes de excluir a base que guarda o estado. Também devo remover a Service Connection e as permissões específicas quando não forem necessárias, preservando o RG `VisualStudioOnline-...` e os recursos alheios ao projeto. Ainda não registrei a limpeza final; Storage Accounts podem gerar custos de armazenamento e operações.

## Documentação complementar

- [Índice de evidências](evidencias/README.md)
- [Problemas encontrados e soluções](erros-e-solucoes/README.md)

Registrei as capturas durante o laboratório, com dados de identificação ocultados. Não incluí prints do instrutor, tokens, segredos ou arquivos de estado. Não configurei hospedagem de site estático neste código.
