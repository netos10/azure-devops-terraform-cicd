# Erros e soluções

Durante o laboratório foram observados alguns problemas de configuração, deixei aqui alguns registros do que aconteceu e das mudanças que fiz para seguir com o projeto

## 1. Redirecionamento e falha de DNS

Ao acessar o Azure DevOps, fui redirecionado várias vezes para a tela de login e para o Portal Azure, depois um link `aka.ms` apresentou `DNS_PROBE_FINISHED_NXDOMAIN`, eu retomei o cadastro pela página de criação da organização do Azure DevOps, a causa exata da falha de DNS não foi confirmada

## 2. Assinatura não encontrada

Foi observado que a assinatura estava ativa no Portal Azure, mas não aparecia no cadastro da organização, ai eu conferi o diretório, o status da assinatura e a função Owner em Subscriptions > Access control (IAM). Em outra tentativa, `Azure subscription 1` apareceu no seletor de cobrança, sem precisar criar uma nova assinatura. Não ficou confirmado qual ação resolveu o problema

## 3. Escopo da Service Connection

Inicialmente selecionei o RG base como escopo, depois alterei para All resource groups antes de salvar, já que o Terraform precisava criar outro RG, e a permissão Storage Blob Data Contributor acabou sendo atribuída na Storage Account inteira em vez de apenas no container. Mantive essa configuração porque funcionou, sem adicionar a função Owner à automação

## 4. Classic Editor e Releases não apareciam

Foi notado que a criação de pipelines clássicas estava bloqueada pelas configurações da organização. Em Organization Settings > Pipelines > Settings, desativei as opções que bloqueavam a criação de classic build pipelines e classic release pipelines, depois os menus passaram a aparecer

