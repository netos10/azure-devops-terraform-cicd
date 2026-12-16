# Problemas encontrados durante o laboratório

Registro dos obstáculos reais e das soluções adotadas. Avisos que não impediram a execução não foram tratados como falhas.

## 1. Redirecionamento e falha de DNS

O acesso inicial ao Azure DevOps retornava à tela de login/Portal Azure. Um link de redirecionamento `aka.ms` apresentou `DNS_PROBE_FINISHED_NXDOMAIN`. O cadastro foi retomado pela página de criação da organização do Azure DevOps. A causa exata da falha de DNS não foi confirmada.

![Falha DNS](evidencias/01-dns.webp)

## 2. Assinatura não encontrada no cadastro

O cadastro da organização não reconhecia uma assinatura, embora ela estivesse ativa no Portal Azure. Foram conferidos o diretório, o status da assinatura e a função Owner em Subscriptions > Access control (IAM). Em uma nova tentativa, `Azure subscription 1` apareceu no seletor de cobrança. Não foi necessário criar outra assinatura. Não há evidência conclusiva de qual ação isolada resolveu o problema.

![Assinatura não encontrada](evidencias/02-subscription-ausente.webp)

![Assinatura reconhecida](evidencias/03-subscription-encontrada.webp)

## 3. Escopo da Service Connection e do backend

O primeiro escopo selecionado para a conexão foi o RG base. Antes de salvar, alteramos para All resource groups, necessário no modelo adotado para criar um RG novo. A permissão Storage Blob Data Contributor acabou sendo atribuída na Storage Account inteira, não no container. Mantivemos a configuração, que funcionou; não foi realizada a correção de escopo para menor privilégio. Nenhuma função Owner adicional foi dada à automação.

[Revisão da atribuição de acesso](../evidencias/02-autenticacao/07-iam-blob.webp).

## 4. Classic Editor e Releases ausentes

As opções clássicas não apareciam. Em Project settings > Pipelines > Settings havia configurações bloqueadas pela organização. A criação de pipelines clássicas foi habilitada nas configurações da organização; os menus passaram a aparecer.

![Configuração imposta pela organização](evidencias/04-politica-organizacao.webp)

## 5. Terraform Init exigia Service Connection na CI

A tarefa Terraform v5 solicitava Azure Backend Service Connection mesmo quando informávamos `-backend=false`. Substituímos a tarefa de init por Bash Inline, com `terraform init -backend=false`, e usamos outra Bash para `terraform validate`. A CI passou sem autenticação no Azure.

![Tentativa de inicialização pela extensão Terraform](../evidencias/04-pipeline-ci/02-init-extensao.webp)

[Solução aplicada: init por Bash](../evidencias/04-pipeline-ci/03-init-bash.webp).

## 6. Ordem de cópia e publicação

A tarefa Copy Files estava após Publish Build Artifacts. Ela foi movida para antes da publicação, mantendo o diretório de staging. A execução seguinte publicou um artefato com sucesso.

![Ordem inicial incorreta](evidencias/05-ordem-incorreta.webp)

[Ordem corrigida](../evidencias/04-pipeline-ci/05-tarefas.webp).

## 7. CI aparentemente parada em Queued

A primeira execução permaneceu com o relógio azul durante o acompanhamento. Organization settings > Parallel jobs indicava um job Microsoft-hosted gratuito e 1.800 minutos mensais, ainda não consumidos na captura. A execução terminou com sucesso sem contratação nem instalação de agente local. Não foi confirmada uma falha de capacidade.

![Parallel jobs disponíveis](evidencias/06-parallel-jobs.webp)

## 8. Terraform Plan e avisos na CD

Durante a Release-1 apareceu `Acquiring state lock. This may take a few moments...`. O planejamento terminou com sucesso e liberou o lock. A tela de logs registrou 444 warnings, e o aviso visível mencionava uso de Service Connection em pipeline clássica. A mensagem estava truncada, portanto não é possível identificar a causa de todos os avisos. Não foi aplicado um ajuste específico nem desabilitada a verificação de estado.

O log de Plan confirmou duas criações e nenhuma alteração ou exclusão. A Release-2 terminou com sucesso e os recursos foram verificados no portal.

[Log visual da Release-1](../evidencias/05-pipeline-cd/08-release-1.webp).
