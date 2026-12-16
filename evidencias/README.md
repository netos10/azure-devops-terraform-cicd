# Evidências do laboratório

Capturas selecionadas em ordem de execução; dados pessoais e identificadores foram ocultados.

| Captura | Descrição |
| --- | --- |
| [01-resource-group](01-infraestrutura-base/01-resource-group.webp) | Revisão do RG base e suas quatro tags. |
| [02-storage-account](01-infraestrutura-base/02-storage-account.webp) | Revisão da Storage Account base: Standard LRS. |
| [03-container-tfstate](01-infraestrutura-base/03-container-tfstate.webp) | Container tfstate privado criado. |
| [01-projeto](02-autenticacao/01-projeto.webp) | Projeto privado AulaDevOps criado. |
| [02-service-connection](02-autenticacao/02-service-connection.webp) | Service Connection criada com federação OIDC. |
| [03-credencial-federada](02-autenticacao/03-credencial-federada.webp) | Uma credencial federada; nenhum certificado ou segredo. |
| [04-app-registration](02-autenticacao/04-app-registration.webp) | App Registration ativada. |
| [05-service-principal](02-autenticacao/05-service-principal.webp) | Enterprise Application correspondente ao Service Principal. |
| [06-iam-contributor](02-autenticacao/06-iam-contributor.webp) | Contributor atribuído ao Service Principal na assinatura. |
| [07-iam-blob](02-autenticacao/07-iam-blob.webp) | Revisão da função Storage Blob Data Contributor no escopo da Storage Account. |
| [01-repositorio](03-repositorio/01-repositorio.webp) | Repositório inicializado com README e gitignore. |
| [02-variables](03-repositorio/02-variables.webp) | Commit de variables.tf. |
| [03-backend](03-repositorio/03-backend.webp) | Commit de backend.tf. |
| [04-site](03-repositorio/04-site.webp) | Commit de site.tf. |
| [01-origem](04-pipeline-ci/01-origem.webp) | Seleção de Azure Repos Git e branch main. |
| [02-init-extensao](04-pipeline-ci/02-init-extensao.webp) | Tentativa de init pela extensão Terraform v5. |
| [03-init-bash](04-pipeline-ci/03-init-bash.webp) | Inicialização por Bash, sem backend. |
| [04-validate](04-pipeline-ci/04-validate.webp) | Validação por Bash. |
| [05-tarefas](04-pipeline-ci/05-tarefas.webp) | Cinco tarefas da CI em ordem correta. |
| [06-execucao](04-pipeline-ci/06-execucao.webp) | CI #1 bem-sucedida, um artefato produzido. |
| [01-artefato](05-pipeline-cd/01-artefato.webp) | Artefato drop reconhecido pela CD. |
| [02-agente](05-pipeline-cd/02-agente.webp) | Agente Ubuntu hospedado pela Microsoft. |
| [03-installer](05-pipeline-cd/03-installer.webp) | Instalador Terraform na CD. |
| [04-init](05-pipeline-cd/04-init.webp) | Comando init e diretório do artefato. |
| [05-backend](05-pipeline-cd/05-backend.webp) | Autenticação Entra ID e Service Connection. |
| [06-container](05-pipeline-cd/06-container.webp) | Container e chave do estado. |
| [07-plan](05-pipeline-cd/07-plan.webp) | Plan com saída tfplan. |
| [08-release-1](05-pipeline-cd/08-release-1.webp) | Primeira release concluída, com avisos. |
| [09-apply](05-pipeline-cd/09-apply.webp) | Apply do plano salvo. |
| [10-release-2](05-pipeline-cd/10-release-2.webp) | Release-2 concluída com sucesso. |
| [01-historico-jobs](06-resultado-final/01-historico-jobs.webp) | CI #1 e duas releases concluídas. |
| [02-resource-groups](06-resultado-final/02-resource-groups.webp) | RG base e RG provisionado presentes. |
| [03-storage-provisionado](06-resultado-final/03-storage-provisionado.webp) | Storage Account criada dentro de rg-auladevops-001. |

As capturas de problemas estão em [erros-e-solucoes](../erros-e-solucoes/README.md).
