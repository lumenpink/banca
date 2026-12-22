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
| `deploy-site` (bundle pro Kombinat) | Kombinat — delivery de site do manifesto `ci_ready` (kombinat#77) | executado (kombinat#77, PR #81) |
| `deploy-worker` (`wrangler deploy`) | Kombinat — publicação de Worker script+assets (kombinat#77) | executado (kombinat#77, PR #81) |
| `curate-and-deploy` (dispatch.yml) | Kombinat — curadoria pós-publicação dos apps (kombinat#78) | executado (kombinat#78, PR #82) |

O fluxo vigente (de 2026-12-21, com o kombinat#77 e o #78
mergeados e este workflow ligado):

1. Merge na main da Gambi → push mirror pro GitHub → checks verdes
   no run do GitHub Actions do SHA exato (job `test`).
2. Job `publish` (só em push na main): baixa o bundle montado pelo
   job de checks (`site/` + `src/worker.js` + `wrangler.jsonc`,
   empacotado como `site.tar.gz`), publica-o como asset da release
   fixa `latest` do GitHub e emite o descritor do artefato `site`
   (`location` na release, `digest` sha256, versão do `VERSION`).
3. Job final `notify` (molde do gossnab#112, autenticação OIDC do
   gossnab#119/#120 — sem segredo compartilhado): monta o
   manifesto `ci_ready`, publica-o na mesma release `latest`
   (fonte da recuperação do Gossnab) e avisa o Gossnab uma única
   vez por (repo, SHA).
   O job `notify` **não faz checkout**: ele só consome artefatos
   dos jobs anteriores e ficheiros que ele próprio gera. Por
   isso, todo o comando `gh` dele resolve o repositório pela
   variável de ambiente `GH_REPO: ${{ github.repository }}`
   declarada no job — sem contexto de git, o `gh` morre com
   "fatal: not a git repository" (falha do run da main
   50892588107, pós-merge do PR #136). Regra permanente: job que
   usa `gh` sem checkout declara `GH_REPO` (ou `--repo` em cada
   comando); o teste de contrato do workflow apanha a regressão.
   A release `latest` tem de estar **sempre publicada (nunca
   draft) e nunca pre-release**: asset de release draft não é
   descarregável pela URL pública, e o caminho
   `releases/latest/download/<asset>` — o que o Kombinat monta
   para buscar o manifesto — **só resolve releases estáveis**:
   com a `latest` marcada pre-release, esse caminho responde 404
   e a delivery morre na leitura do manifesto com
   `ERR_SITE_MANIFEST_UNREACHABLE`, com a ponta congelada (falha
   do run da main 50894305879, pós-merge do PR #137: checks,
   publish e notify verdes, delivery inexistente; e diagnóstico
   do tulipa-infra#266: a `latest` herdada estava marcada
   pre-release porque os próprios jobs a criavam com
   `gh release create latest --prerelease`). Regra permanente:
   nunca se cria a release com `--prerelease`; todo o passo que
   cria ou usa a release `latest` (jobs `publish` e `notify`)
   promove-a explicitamente com
   `gh release edit latest --draft=false --prerelease=false`,
   de forma idempotente a cada run — a promoção também destrava
   uma release draft ou pre-release herdada de runs anteriores,
   sem passo manual. O teste de contrato do workflow apanha a
   regressão.
4. O Gossnab despacha `kn delivery --app banca --channel dev
   --version <versão>` (despacho `cd` do gossnab#111).
5. O Kombinat confere o despacho vivo (app + SHA do manifesto),
   baixa o bundle da `location`, confere o digest e publica o
   Worker completo (módulo + assets) via API da Cloudflare,
   conforme a frente `[sites]` do `.gost/delivery.toml`
   (`manifest_url` declarado).

**Desacoplamento (regra da casa de 2026-12-21, gossnab#124):**
o endereço e a audiência do Gossnab vêm das variáveis do repo
no GitHub (`vars.GOSSNAB_URL`, `vars.GOSSNAB_AUDIENCE`) — nada
de endereço da infra em literal neste workflow. Sem as variáveis
setadas, o job `notify` é **pulado como verde**: um clone sem a
infra roda a esteira inteira verde, sem notificar ninguém.

**Dependências de provisão (fora deste repo, sem segredo aqui):**
(i) setar `GOSSNAB_URL` e `GOSSNAB_AUDIENCE` nas variáveis do
repo `lumenpink/banca` no GitHub (valores públicos do contrato:
a URL e a audiência do Gossnab) — passo de quem tem a UI/admin
do GitHub (Lumen/AGY); sem isso o `notify` pula verde e nenhuma
delivery é despachada; (ii) confirmar `CLOUDFLARE_ACCOUNT_ID`/
`CLOUDFLARE_API_TOKEN` no ambiente do Kombinat no servidor, com
permissão de Workers Scripts (nomeado no kombinat#77); (iii) o
binário do Kombinat com o #77/#78 implantado no servidor. Com as
três, o fluxo acima roda de ponta a ponta sem passo manual.

## Histórico

- Até 2026-12-18: checks e publicação no `.forgejo/workflows/`
  (incl. o `deploy-worker` do banca#93, contrato aposentado em
  `docs/dev/deploy-worker-ci.md`).
- 2026-12-15/16: espelho de checks no GitHub (onda 2, #80) —
  offload aditivo, superseded por este contrato.
- 2026-12-20: Actions da Gambi desligado (estancada) e remoção
  do `.forgejo/workflows/` (banca#131).
- 2026-12-21: provisões concluídas e conferidas (veículo
  tulipa-infra#261): variáveis `GOSSNAB_URL`/`GOSSNAB_AUDIENCE`
  cadastradas no repo do GitHub, credenciais da Cloudflare
  presentes no ambiente do gossnabd e `kn` novo implantado no
  servidor. Entrega ponta a ponta ativada; prova ao vivo e fecho
  no banca#131.
- 2026-12-21: a conferência do despacho vivo pelo Kombinat
  (`GET /api/v1/dispatches`) exige escopo `read` no token de
  serviço `kombinat` do Gossnab — a entrada era só `write` e a
  delivery morria com 401 nessa conferência (diagnóstico no
  tulipa-infra#267). Entrada corrigida pra `read,write`, sem
  rotacionar segredo (tulipa-infra#270), com prova de 200 de
  dentro do contêiner pra banca, lacraia e lauda. Prova final
  da entrega ponta a ponta no banca#131.
- 2026-12-21: passado o 401, a delivery morria no download do
  bundle: o cliente HTTP do `kn` abortava o corpo em 10 MiB e
  o `site.tar.gz` da Banca tem ~47 MiB (diagnóstico no
  tulipa-infra#274). Conserto no Kombinat (kombinat#84):
  download do bundle em streaming pra ficheiro temporário,
  com o digest do manifesto conferido sobre o stream antes da
  extração. `kn` novo reimplantado no servidor
  (tulipa-infra#276) e conferido pelo SHA-256 do binário
  (`456b20e1…`) no contêiner e no host — a identidade da build
  é o hash, não a string de `kn --version`, que segue a do
  `VERSION` da main do kombinat. Nova prova ponta a ponta no
  banca#131.
- 2026-12-21/22: com o streaming no lugar, a delivery chegou à
  Cloudflare pela primeira vez — e o Worker publicado lançava
  exceção (HTTP 500, erro 1101) em todas as rotas: o
  `publish_worker_site` do Kombinat omitia o binding de assets
  do metadata do PUT, `env.ASSETS` ficava `undefined` e o
  `worker.js` rebentava em toda rota de asset (diagnóstico no
  tulipa-infra#277, com a exceção capturada via tail). A Lumen
  decidiu não restaurar a ponta por fora do fluxo: a vitrine
  volta por esta delivery ou não volta. Conserto no Kombinat
  (kombinat#86): o PUT passa a incluir o binding declarado no
  `wrangler.jsonc` (`{name, type: "assets"}`), com o tratamento
  de `_headers`/`_redirects` no runtime de assets. `kn` novo
  reimplantado no servidor (tulipa-infra#279) e conferido pelo
  SHA-256 do binário (`810f3b64…`) no contêiner e no host.
  Dois defeitos irmãos achados no mesmo diagnóstico seguem
  como frentes próprias, fora do fecho do #131: o bookkeeping
  do despacho (passo final sem `Authorization`, despacho
  `failed` apesar de delivery com sucesso — kombinat#87) e a
  curadoria estruturalmente pulada pra sites (a frente
  `[sites]` nunca seta `published_for_catalog` — kombinat#88).
  Prova final ponta a ponta no banca#131.
