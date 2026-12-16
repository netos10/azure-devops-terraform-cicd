# CI/CD com Terraform no Azure DevOps

## Objetivo

Neste laboratório, utilizei o Terraform e as pipelines clássicas do Azure DevOps para provisionar um Resource Group e uma Storage Account no Microsoft Azure. Realizei todo o procedimento pelo navegador, utilizando agentes hospedados pela Microsoft, sem instalar o Terraform localmente.

O GitHub foi utilizado para documentar o laboratório e disponibilizar o código da infraestrutura. As pipelines foram configuradas e executadas no Azure DevOps.

## Ambiente utilizado

| Item | Configuração |
| --- | --- |
| Projeto | `AulaDevOps` (privado) |
| Repositório de execução | Azure Repos Git, branch `main` |
| Região | Brazil South (`brazilsouth`) |
| Agente | Azure Pipelines / `ubuntu-latest` |
| Provider | `hashicorp/azurerm`, versão `~> 4.0` |
| Terraform | Requisito do código: `>= 1.9.0`; CD: instalador configurado como `latest` (1.17.3 na Release-1, conforme o log registrado) |
| Autenticação | Workload Identity Federation (OIDC) |
| Pipelines | `AulaDevOps-CI` e `AulaDevOps-CD` |

## 1. Criação da infraestrutura base

### 1.1. Resource Group

Acessei o [Portal Azure](https://portal.azure.com/) com uma assinatura ativa. Em Resource groups > Create, configurei o grupo `rg-terraformdevops-001` na região Brazil South.

Na aba Tags, adicionei os seguintes valores:

| Tag | Valor |
| --- | --- |
| ambiente | desenvolvimento |
| projeto | AulaDevOps |
| finalidade | terraform-state |
| gerenciamento | manual |

Evidência 001 — Revisão do Resource Group base e de suas tags.

![Revisão do Resource Group base e de suas tags](evidencias/001.webp)

### 1.2. Storage Account

Em Storage accounts > Create, selecionei o grupo criado anteriormente e configurei a conta `stterraformdevopss1`, com desempenho Standard, replicação LRS e região Brazil South. Mantive o acesso anônimo a blobs desabilitado.

Evidência 002 — Revisão das configurações da Storage Account do backend.

![Revisão das configurações da Storage Account do backend](evidencias/002.webp)

### 1.3. Container do estado remoto

Em Data storage > Containers, criei o container privado `tfstate`, destinado ao armazenamento do estado do Terraform.

Evidência 003 — Container tfstate com acesso privado.

![Container tfstate com acesso privado](evidencias/003.webp)

Criei essa **infraestrutura base** manualmente, antes da execução das pipelines. A criação dos recursos da aplicação ficou a cargo do Terraform.

## 2. Configuração do Azure DevOps

### 2.1. Organização e projeto

Acessei o [Azure DevOps](https://dev.azure.com/) para criar a organização e vinculá-la à assinatura do Azure.

Durante o acesso inicial, um redirecionamento apresentou o erro de DNS `DNS_PROBE_FINISHED_NXDOMAIN`. Retomei o cadastro pela página de criação da organização.

Evidência 004 — Erro de DNS durante o acesso inicial ao Azure DevOps.

![Erro de DNS durante o acesso inicial ao Azure DevOps](evidencias/004.webp)

Na primeira tentativa de vinculação, a assinatura não apareceu no seletor de cobrança.

Evidência 005 — Tentativa de criação da organização sem assinatura disponível no seletor.

![Tentativa de criação da organização sem assinatura disponível no seletor](evidencias/005.webp)

Conferi o diretório, a assinatura e as permissões de acesso. Em uma nova tentativa, a assinatura apareceu no seletor e consegui prosseguir com o cadastro.

Evidência 006 — Assinatura disponível para vinculação à organização.

![Assinatura disponível para vinculação à organização](evidencias/006.webp)

Após criar a organização, criei o projeto privado `AulaDevOps`.

Evidência 007 — Página inicial do projeto privado AulaDevOps.

![Página inicial do projeto privado AulaDevOps](evidencias/007.webp)

### 2.2. Service Connection

Em Project settings > Service connections, adicionei uma conexão do tipo Azure Resource Manager com App registration (automatic) e Workload Identity Federation.

Configurei o escopo como Subscription, com All resource groups, para permitir que o Terraform criasse um novo grupo de recursos. Nomeei a conexão `sc-terraform-devops` e mantive a opção Grant access permission to all pipelines desmarcada.

Evidência 008 — Service Connection configurada com Workload Identity Federation.

![Service Connection configurada com Workload Identity Federation](evidencias/008.webp)

### 2.3. Autenticação no Microsoft Entra ID

Utilizei **autenticação federada por OIDC**, sem certificado ou client secret. Em Certificates & secrets > Federated credentials, conferi a credencial associada à Service Connection.

Evidência 009 — Credencial federada registrada no Microsoft Entra ID.

![Credencial federada registrada no Microsoft Entra ID](evidencias/009.webp)

Também conferi o registro da aplicação e a identidade correspondente no diretório.

Evidência 010 — Visão geral do registro da aplicação.

![Visão geral do registro da aplicação](evidencias/010.webp)

Evidência 011 — Visão geral do Service Principal associado à aplicação.

![Visão geral do Service Principal associado à aplicação](evidencias/011.webp)

### 2.4. Permissões de acesso

Em Subscriptions > Access control (IAM), conferi a função Contributor atribuída ao Service Principal no escopo da assinatura.

Evidência 012 — Atribuição da função Contributor ao Service Principal.

![Atribuição da função Contributor ao Service Principal](evidencias/012.webp)

Na Storage Account base, atribuí a função Storage Blob Data Contributor à mesma identidade, permitindo o acesso ao estado remoto armazenado em Azure Blob.

Evidência 013 — Revisão da atribuição da função Storage Blob Data Contributor.

![Revisão da atribuição da função Storage Blob Data Contributor](evidencias/013.webp)

## 3. Instalação da extensão e preparação do código

Instalei a extensão [Terraform (Microsoft DevLabs)](https://marketplace.visualstudio.com/items?itemName=ms-devlabs.custom-terraform-tasks) na organização do Azure DevOps e conferi sua instalação em Organization settings > Extensions.

Em Repos > Files, inicializei o repositório com README e `.gitignore` para Terraform. Em seguida, criei os arquivos de infraestrutura pela opção New > File e realizei os commits na branch `main`.

Evidência 014 — Repositório inicializado no Azure Repos Git.

![Repositório inicializado no Azure Repos Git](evidencias/014.webp)

### 3.1. Variáveis

No arquivo [variables.tf](variables.tf), defini a região, o nome do Resource Group da aplicação e as tags dos recursos.

Evidência 015 — Código de variáveis e tags no arquivo variables.tf.

![Código de variáveis e tags no arquivo variables.tf](evidencias/015.webp)

### 3.2. Backend remoto

No arquivo [backend.tf](backend.tf), configurei o armazenamento do estado em Azure Blob, utilizando a infraestrutura base criada na primeira etapa e autenticação com Entra ID e OIDC.

Evidência 016 — Configuração do backend remoto no arquivo backend.tf.

![Configuração do backend remoto no arquivo backend.tf](evidencias/016.webp)

### 3.3. Recursos da aplicação

No arquivo [site.tf](site.tf), defini os requisitos do Terraform, o provider AzureRM, o Resource Group e a Storage Account da aplicação.

Evidência 017 — Configuração do provider e dos recursos no arquivo site.tf.

![Configuração do provider e dos recursos no arquivo site.tf](evidencias/017.webp)

Mantive os arquivos de estado, planos, chaves e demais arquivos locais fora do versionamento por meio do [.gitignore](.gitignore).

## 4. Criação da pipeline CI

### 4.1. Configuração do editor clássico

Acessei as configurações de Pipelines. Como a criação de pipelines clássicas estava bloqueada, ajustei as opções Disable creation of classic build pipelines e Disable creation of classic release pipelines nas configurações da organização.

Evidência 018 — Tela de configurações de Pipelines no projeto.

![Tela de configurações de Pipelines no projeto](evidencias/018.webp)

Em Pipelines > New pipeline > Use the classic editor, selecionei Azure Repos Git, o repositório `AulaDevOps` e a branch `main`.

Evidência 019 — Seleção do repositório e da branch de origem da CI.

![Seleção do repositório e da branch de origem da CI](evidencias/019.webp)

Escolhi Empty job, nomeei a pipeline `AulaDevOps-CI` e selecionei Azure Pipelines com o agente `ubuntu-latest`.

### 4.2. Inicialização e validação

Adicionei Terraform tool installer para disponibilizar o Terraform no agente.

Na tentativa inicial de configurar a tarefa Terraform v5 para o comando init, a extensão exigiu configurações adicionais de conexão.

Evidência 020 — Tentativa inicial de configuração do Terraform Init pela extensão.

![Tentativa inicial de configuração do Terraform Init pela extensão](evidencias/020.webp)

Para inicializar o Terraform sem acessar o backend remoto na CI, substituí essa tarefa por Bash, com o seguinte comando:

```bash
terraform init -backend=false
```

Evidência 021 — Inicialização do Terraform por Bash sem o backend remoto.

![Inicialização do Terraform por Bash sem o backend remoto](evidencias/021.webp)

Em seguida, adicionei outra tarefa Bash para validar a configuração:

```bash
terraform validate
```

Evidência 022 — Configuração da tarefa de validação do Terraform.

![Configuração da tarefa de validação do Terraform](evidencias/022.webp)

Nas duas tarefas, utilizei `$(System.DefaultWorkingDirectory)` como diretório de trabalho e mantive Continue on error desmarcado.

### 4.3. Cópia e publicação do artefato

Adicionei as tarefas Copy Files e Publish Build Artifacts para preparar os arquivos Terraform e disponibilizá-los para a CD.

| Campo de Copy Files | Valor |
| --- | --- |
| Source Folder | `$(Build.SourcesDirectory)` |
| Contents | `*.tf` |
| Target Folder | `$(Build.ArtifactStagingDirectory)` |

Evidência 023 — Configuração inicial da tarefa Copy Files.

![Configuração inicial da tarefa Copy Files](evidencias/023.webp)

Organizei as tarefas para que a cópia dos arquivos ocorresse antes da publicação do artefato.

Evidência 024 — Ordem final das tarefas de CI, com a cópia antes da publicação.

![Ordem final das tarefas de CI, com a cópia antes da publicação](evidencias/024.webp)

Em Publish Build Artifacts, utilizei `$(Build.ArtifactStagingDirectory)` como caminho, `drop` como nome do artefato e Azure Pipelines como local de publicação.

A pipeline ficou organizada da seguinte forma:

| Ordem | Tarefa | Finalidade |
| --- | --- | --- |
| 1 | Terraform tool installer | Instalar o Terraform no agente |
| 2 | Bash | Inicializar sem backend |
| 3 | Bash | Validar o código |
| 4 | Copy Files | Copiar os arquivos `.tf` |
| 5 | Publish Build Artifacts | Publicar o artefato `drop` |

### 4.4. Execução da CI

Conferi a disponibilidade de jobs hospedados pela Microsoft nas configurações da organização.

Evidência 025 — Disponibilidade de jobs paralelos para projetos privados.

![Disponibilidade de jobs paralelos para projetos privados](evidencias/025.webp)

Salvei a pipeline com Save & queue e executei a CI na branch `main`. A execução terminou com status **Succeeded**, com as tarefas concluídas e um artefato publicado.

Evidência 026 — Execução bem-sucedida da CI e publicação do artefato.

![Execução bem-sucedida da CI e publicação do artefato](evidencias/026.webp)

## 5. Criação da pipeline CD

### 5.1. Release e artefato

Em Pipelines > Releases > New pipeline, escolhi Empty job e nomeei a pipeline `AulaDevOps-CD`, com o stage `Desenvolvimento`.

Em Artifacts > Add, selecionei o tipo Build, o projeto `AulaDevOps` e a pipeline `AulaDevOps-CI`, com Default version Latest e alias `_AulaDevOps-CI`.

Evidência 027 — Vinculação do artefato da CI à pipeline CD.

![Vinculação do artefato da CI à pipeline CD](evidencias/027.webp)

### 5.2. Agente e instalação do Terraform

Em Tasks > Agent job, selecionei Azure Pipelines e o agente `ubuntu-latest`.

Evidência 028 — Configuração do agente da pipeline CD.

![Configuração do agente da pipeline CD](evidencias/028.webp)

Adicionei Terraform tool installer com a opção `latest`.

Evidência 029 — Configuração do instalador do Terraform na CD.

![Configuração do instalador do Terraform na CD](evidencias/029.webp)

Para as tarefas Terraform v5 de init, plan e apply, utilizei o mesmo diretório de configuração:

```text
$(System.DefaultWorkingDirectory)/_AulaDevOps-CI/drop
```

### 5.3. Terraform Init

Selecionei o provider `azurerm` e o comando `init`.

Evidência 030 — Configuração do comando Terraform Init na CD.

![Configuração do comando Terraform Init na CD](evidencias/030.webp)

Marquei Use Entra ID for Authentication e mantive Use CLI flags e ID Token Generation fallback desmarcados.

Evidência 031 — Autenticação e Service Connection do backend AzureRM.

![Autenticação e Service Connection do backend AzureRM](evidencias/031.webp)

Configurei os parâmetros do backend:

| Campo | Valor |
| --- | --- |
| Service Connection | `sc-terraform-devops` |
| Resource Group | `rg-terraformdevops-001` |
| Storage Account | `stterraformdevopss1` |
| Container | `tfstate` |
| Key | `terraform.tfstate` |

Deixei os argumentos adicionais e Subscription ID Override vazios.

Evidência 032 — Configuração do container e da chave do estado remoto.

![Configuração do container e da chave do estado remoto](evidencias/032.webp)

### 5.4. Terraform Plan

Adicionei uma tarefa Terraform v5 com provider `azurerm`, comando `plan` e Service Connection `sc-terraform-devops`. No campo Additional command arguments, utilizei `-out=tfplan` para salvar o plano de execução.

Evidência 033 — Configuração do Terraform Plan com saída para o arquivo tfplan.

![Configuração do Terraform Plan com saída para o arquivo tfplan](evidencias/033.webp)

Salvei a pipeline e criei a Release-1 com o artefato versão 1. O resultado do planejamento registrado durante o laboratório foi:

```text
Plan: 2 to add, 0 to change, 0 to destroy.
Saved the plan to: tfplan
```

A Release-1 terminou com status Succeeded, com avisos registrados no job.

Evidência 034 — Resultado da Release-1 com as tarefas de inicialização e planejamento concluídas.

![Resultado da Release-1 com as tarefas de inicialização e planejamento concluídas](evidencias/034.webp)

### 5.5. Terraform Apply

Após revisar o resultado do planejamento, editei a pipeline e adicionei uma tarefa Terraform v5 com provider `azurerm`, comando `apply`, argumento `tfplan` e a mesma Service Connection.

Evidência 035 — Configuração do Terraform Apply utilizando o plano salvo.

![Configuração do Terraform Apply utilizando o plano salvo](evidencias/035.webp)

Mantive o plan e o apply no mesmo stage e Agent job para que o plano fosse gerado e aplicado na mesma execução.

Criei a Release-2 com o artefato versão 1 e conferi o status Succeeded.

Evidência 036 — Release-2 concluída no stage Desenvolvimento.

![Release-2 concluída no stage Desenvolvimento](evidencias/036.webp)

## 6. Resultados

### 6.1. Execuções das pipelines

Realizei as três execuções iniciais por disparo manual. O histórico do agente Azure Pipelines apresentou essas execuções concluídas com sucesso.

| Execução | Resultado |
| --- | --- |
| CI #1 | Validação concluída e artefato `drop` publicado |
| Release-1 | Inicialização e planejamento concluídos; duas criações planejadas |
| Release-2 | Provisionamento concluído |

Evidência 037 — Histórico dos jobs de CI e CD no agente Azure Pipelines.

![Histórico dos jobs de CI e CD no agente Azure Pipelines](evidencias/037.webp)

### 6.2. Verificação da infraestrutura

No Portal Azure, acessei Resource groups e conferi a criação do grupo `rg-auladevops-001`, separado da infraestrutura base utilizada pelo backend.

Evidência 038 — Grupos de recursos após o provisionamento.

![Grupos de recursos após o provisionamento](evidencias/038.webp)

Ao abrir o grupo da aplicação, confirmei a presença da Storage Account `stauladevopsneo001` na região Brazil South.

Evidência 039 — Storage Account provisionada no Resource Group da aplicação.

![Storage Account provisionada no Resource Group da aplicação](evidencias/039.webp)

O código Terraform também define tags de ambiente, projeto, integração contínua, entrega contínua, gerenciamento e workspace.

## 7. Automação contínua e validação do fluxo CI/CD

Após concluir o provisionamento inicial, configurei os gatilhos automáticos das duas pipelines e realizei um teste de ponta a ponta por meio de um commit na branch `main` do Azure Repos.

### 7.1. Gatilho de integração contínua

Na pipeline `AulaDevOps-CI`, acessei Edit > Triggers, habilitei Enable continuous integration e configurei o filtro Include para a branch `main`.

### 7.2. Gatilho de entrega contínua

Na pipeline `AulaDevOps-CD`, acessei a configuração do artefato `_AulaDevOps-CI`, habilitei Continuous deployment trigger e configurei o filtro Include para a branch `main`. Mantive o Pull request trigger desativado.

### 7.3. Teste de ponta a ponta

Realizei um commit de teste no arquivo `site.tf` pela branch `main` do Azure Repos, com a mensagem `Updated site.tf` e identificador abreviado `eb315784`.

A execução #2 de `AulaDevOps-CI` foi iniciada automaticamente com a indicação `Individual CI` e terminou com sucesso em 38 segundos, conforme o histórico de execuções.

A publicação da versão 2 do artefato acionou automaticamente a Release-3 de `AulaDevOps-CD`, identificada como `Continuous deployment`. O stage Desenvolvimento iniciou sem intervenção manual e terminou com status Succeeded.

O histórico do agente Azure Pipelines registrou os jobs da CI #2 e da Release-3 com sucesso. Todas as tarefas da Release-3, incluindo a inicialização, o planejamento e a aplicação do Terraform, foram concluídas.

Durante essa release, o Azure DevOps registrou 19 avisos. As mensagens visíveis estavam relacionadas ao uso da Service Connection por tarefas de pipelines clássicas. Os avisos não impediram a conclusão da execução.

### 7.4. Validação da idempotência

No log da tarefa Terraform - Planejar da Release-3, o Terraform consultou o estado dos recursos existentes e apresentou o seguinte resultado:

```text
No changes. Your infrastructure matches the configuration.
```

Na tarefa Terraform - Aplicar, o resultado foi:

```text
Apply complete! Resources: 0 added, 0 changed, 0 destroyed.
```

Evidência 050 — Resultado do Terraform Apply sem alterações na Release-3.

![Terraform Apply concluído sem adicionar, modificar ou destruir recursos](evidencias/050.webp)

Os resultados demonstraram que a nova execução da configuração não exigiu alterações na infraestrutura já provisionada. Assim, **a automação de ponta a ponta e a idempotência do Terraform foram validadas neste teste**.

### 7.5. Resumo das execuções

| Execução | Acionamento | Resultado |
| --- | --- | --- |
| CI #1 | Manual | Validação e publicação do artefato versão 1 |
| Release-1 | Manual | Planejamento de dois recursos |
| Release-2 | Manual | Provisionamento dos recursos |
| CI #2 | Individual CI | Validação e publicação do artefato versão 2 |
| Release-3 | Continuous deployment | Plan e Apply concluídos sem alterações |

O fluxo validado foi: commit na branch `main` → CI → publicação do artefato → CD → Terraform Plan → Terraform Apply.

## 8. Conclusão

O laboratório demonstrou o fluxo de validação, publicação de artefatos, planejamento e provisionamento de infraestrutura como código por meio das pipelines clássicas do Azure DevOps.

A execução da CI disponibilizou os arquivos Terraform para a CD, que utilizou autenticação federada e um backend remoto para planejar e aplicar a infraestrutura. O resultado foi a **criação do Resource Group e da Storage Account da aplicação**, confirmada no Portal Azure.

Após o provisionamento inicial, validei a execução automática das duas pipelines a partir de um commit no Azure Repos. A Release-3 confirmou a idempotência do código nesta execução, sem adicionar, modificar ou destruir recursos.

## Estrutura do repositório

```text
.
├── README.md
├── .gitignore
├── backend.tf
├── site.tf
├── variables.tf
├── evidencias/
│   ├── 001.webp
│   ├── ...
│   ├── 039.webp
│   └── 050.webp
└── erros-e-solucoes/
    └── README.md
```

- [Código Terraform](site.tf)
- [Variáveis](variables.tf)
- [Backend remoto](backend.tf)
- [Evidências do laboratório](evidencias/)
- [Erros e soluções](erros-e-solucoes/README.md)

Para reproduzir o laboratório em outra assinatura, é necessário utilizar nomes de Storage Accounts globalmente disponíveis e manter os valores correspondentes no código, no backend e nas tarefas das pipelines.
