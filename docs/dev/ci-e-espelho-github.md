# CI no GitHub e publicação via Kombinat

Contrato permanente de CI/CD da Banca a partir do banca#131
(2026-12-20). Substitui o desenho anterior ("espelho de checks"),
em que o `.forgejo/workflows/` era o canônico e o GitHub só
espelhava os checks: a auditoria de 2026-12-20 achou o offload
aditivo (checks rodando nas duas forjas) e a Lumen decidiu o
estado final — checks só no GitHub, publicação em casa pelo
Kombinat.

## Forjas

- A forja canônica segue sendo a Gambi (`gambi.2lp.in/lumen/banca`):
  tickets, PRs, ciclo cccp e releases nascem e fecham lá; merge é
  ato exclusivo da forja.
- O GitHub (`github.com/lumenpink/banca`) é espelho público e o
  **único runner de checks**, alimentado por push mirror da Gambi.
  O Actions do espelho precisa estar habilitado no GitHub (repo
  criado por push mirror nasce com Actions desabilitado; habilitado
  via API em 2026-12-16).

## Checks

- `.github/workflows/ci.yml` é o workflow de checks, e o único
  workflow do repo: arquivos essenciais, `cccp hook -i`,
  `cccp check --strict`, sintaxe e build do site (`build.sh`),
  geração do catálogo da Pratilera e os testes shell que ele
  chama — no contêiner hermético
  `ghcr.io/lumenpink/gost-ci-banca:latest`, sem segredos e sem
  nenhum passo de publicação, deploy ou dispatch.
- A guarda `if: github.server_url == 'https://github.com'`
  permanece: se a Forgejo ler o arquivo pelo fallback, o job é
  pulado sem custo. Logo após o checkout, o passo
  `git config --global --add safe.directory "$GITHUB_WORKSPACE"`
  registra o workspace pro git do contêiner (sem isso ele recusa
  o diretório por *dubious ownership* e o cccp não encontra o
  repo).
- Nada de `NO_PROXY` maiúsculo em `env` neste arquivo: o
  compilador de workflows do GitHub trata chaves de `env` sem
  distinguir caixa e rejeita o arquivo inteiro quando `no_proxy`
  e `NO_PROXY` aparecem juntos no mesmo mapa (lição provada no
  esporo, onda 1). Se um dia o par for necessário, fica só a
  forma minúscula.
- `.forgejo/workflows/` **não existe mais** neste repo. O Actions
  da Gambi da Banca foi desligado na estancada de 2026-12-20; os
  arquivos removidos já não executavam. O contrato é conferido
  por `tests/test-github-workflow.sh`.

## Publicação (destino de cada job aposentado)

| Job aposentado | Destino | Estado |
|---|---|---|
| `test` (checks) | `.github/workflows/ci.yml` | executado |
| `deploy-site` (bundle pro Kombinat) | Kombinat — delivery de site do manifesto `ci_ready` (kombinat#77) | pendente do kombinat#77 |
| `deploy-worker` (`wrangler deploy`) | Kombinat — publicação de Worker script+assets (kombinat#77) | pendente do kombinat#77 |
| `curate-and-deploy` (dispatch.yml) | Kombinat — curadoria pós-publicação dos apps (kombinat#78) | pendente do kombinat#78 |

O fluxo alvo, quando o kombinat#77 pousar:

1. Merge na main da Gambi → push mirror pro GitHub → checks verdes
   no run do GitHub Actions do SHA exato.
2. Job final `notify` no workflow do GitHub (molde do gossnab#112,
   autenticação OIDC do gossnab#119 — sem segredo compartilhado):
   publica o manifesto `ci_ready` e avisa o Gossnab uma única vez
   por (repo, SHA). O manifesto declara o artefato `site`: o
   bundle com a árvore `site/`, o `src/worker.js` e o
   `wrangler.jsonc`, com `location` e `digest` sha256.
3. O Gossnab despacha `kn delivery --app banca --channel dev
   --version <versão>` (despacho `cd` do gossnab#111).
4. O Kombinat baixa o bundle da `location`, confere o digest e
   publica o Worker completo (módulo + assets) via API da
   Cloudflare, conforme a frente `[sites]` do
   `.gost/delivery.toml`.

Enquanto o kombinat#77 não pousa, **a Banca não tem caminho de
publicação**: o site vivo fica congelado no último deploy (o do
merge do PR #129, em 2026-12-18). Isto é estado conhecido e
registado no banca#131 — não é falha silenciosa. O passo de
servidor associado (confirmar `CLOUDFLARE_ACCOUNT_ID`/
`CLOUDFLARE_API_TOKEN` no ambiente do Kombinat, com permissão de
Workers Scripts) é da Lumen/AGY e está nomeado no kombinat#77,
sem valor de segredo em ticket nenhum.

O job `notify` e a montagem do bundle entram no
`.github/workflows/ci.yml` como passo final desta migração,
junto do aceite ao vivo do kombinat#77 — ligá-los antes faria o
Gossnab despachar uma delivery cuja ponta ainda não existe.

## Histórico

- Até 2026-12-18: checks e publicação no `.forgejo/workflows/`
  (incl. o `deploy-worker` do banca#93, contrato aposentado em
  `docs/dev/deploy-worker-ci.md`).
- 2026-12-15/16: espelho de checks no GitHub (onda 2, #80) —
  offload aditivo, superseded por este contrato.
- 2026-12-20: Actions da Gambi desligado (estancada) e remoção
  do `.forgejo/workflows/` (banca#131).
