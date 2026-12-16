# CI e espelho no GitHub

Contrato permanente de como a CI da Banca se divide entre as duas
forjas. Parte da migração de CI externa (onda 2, ticket #80), no
desenho fechado da fábrica: checks fora de casa, publicação em casa.

## Canônica

A forja canônica é a Gambi (`gambi.2lp.in/lumen/banca`): tickets, PRs,
ciclo cccp e releases nascem e fecham lá. O GitHub
(`github.com/lumenpink/banca`) é espelho público (vitrine) e runner
externo de checks, alimentado por push mirror da Gambi (conferido
sincronizado na main `0550412` em 2026-12-16).

Issues e PRs vivem na Gambi; merge é ato exclusivo da forja.

## Workflows

- `.forgejo/workflows/ci.yml` — workflow canônico da Gambi, com dois
  jobs na imagem hermética `gost-ci-banca`:
  - `test` (checks): arquivos essenciais, `cccp hook -i`,
    `cccp check --strict`, sintaxe e build do site (`build.sh`),
    geração do catálogo da Pratilera e os testes shell chamados pelo
    workflow.
  - `deploy-site` (só na main, depois dos checks): build + 
    `cccp package upload site`, que entrega o bundle pro Kombinat com
    credencial interna da fábrica. É CD interno e continua exclusivo
    deste arquivo.
- `.forgejo/workflows/dispatch.yml` — mecanismo interno de despachos
  (`repository_dispatch` de releases publicadas): cura o catálogo,
  recompila a vitrine e publica. É automação de casa, não CI de
  checks: não é espelhado, não tem equivalente no GitHub e o GitHub
  nem lê a pasta `.forgejo/`.
- `.github/workflows/ci.yml` — espelho de checks pro GitHub Actions.
  Contém **somente** os passos de verificação do job `test` canônico,
  na mesma ordem e com os mesmos comandos, rodando no contêiner
  `ghcr.io/lumenpink/gost-ci-banca:latest` (a mesma imagem hermética,
  publicada no GHCR pela família gost-ci), sem segredos e sem nenhum
  passo de publicação, deploy ou dispatch. O job tem a guarda
  `if: github.server_url == 'https://github.com'`: se a Forgejo ler
  este arquivo pelo fallback, o job é pulado sem custo. Logo após o
  checkout, o passo
  `git config --global --add safe.directory "$GITHUB_WORKSPACE"`
  registra o workspace pro git do contêiner (sem isso ele recusa o
  diretório por *dubious ownership* e o cccp não encontra o repo).

As imagens dos workflows canônicos (`ci.yml` e `dispatch.yml`) também
passam a ser lidas do GHCR
(`ghcr.io/lumenpink/gost-ci-banca:latest`, mesma tag `latest`): o host
muda, a imagem é a mesma, e publish/dispatch continuam em casa.

O Actions do espelho precisa estar habilitado no GitHub (repo criado
por push mirror nasce com Actions desabilitado; habilitado via API em
2026-12-16).

## Env e o par no_proxy/NO_PROXY

Os workflows da Banca não definem `no_proxy`/`NO_PROXY` em `env`, e o
espelho mantém isso assim: o compilador de workflows do GitHub trata
chaves de `env` sem distinguir caixa e rejeita o arquivo inteiro
quando as duas formas aparecem no mesmo mapa (lição provada no
esporo, onda 1). Se um dia o par for necessário, no espelho fica só a
forma minúscula `no_proxy`.

## Regra de sincronia

Quem muda os passos de verificação do job `test` muda os dois arquivos
(`.forgejo/workflows/ci.yml` e `.github/workflows/ci.yml`) no mesmo
ciclo, mantendo comandos e ordem idênticos. Os jobs `deploy-site` e o
`dispatch.yml` inteiro existem só nos workflows canônicos. O contrato
é conferido por `tests/test-github-workflow.sh`.
