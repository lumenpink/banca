# Deploy do Worker pela CI da Banca (contrato — banca#93)

> **APOSENTADO em 2026-12-20 (banca#131).** O job `deploy-worker`
> saiu junto com todo o `.forgejo/workflows/`. O deploy do Worker
> migra pro Kombinat (publicação de script+assets a partir do
> manifesto `ci_ready`), no kombinat#77; o contrato vigente é
> `docs/dev/ci-e-espelho-github.md`. Este documento fica como
> registo histórico do desenho do #93.

## Problema

O `src/worker.js` emite os headers de segurança (HSTS,
`X-Content-Type-Options: nosniff`, `X-Frame-Options: DENY`,
`Referrer-Policy`), mas a publicação da Banca só fazia
`cccp package upload site` (job `deploy-site` do
`.forgejo/workflows/ci.yml`): o Kombinat publica o bundle de assets e
nunca redeploya o Worker. Resultado provado ao vivo em 2026-12-17:
código mergeado e testado, headers ausentes na resposta de
`https://banca.2lp.in/`.

Deploy manual não é resolução: o fluxo de app novo já passa pela CI
(release → `dispatch.yml` atualiza o catálogo e dá push na main →
`ci.yml` corre na main), e qualquer passo manual nesse caminho se
perde.

## Desenho

Job `deploy-worker` em `.forgejo/workflows/ci.yml`:

- **Imagem:** `ghcr.io/lumenpink/gost-ci-deploy` (node 24 +
  `wrangler@latest` + cccp pré-instalados, catálogo do gost-ci).
  É proibido instalar ferramentas no workflow (CI hermética, GOST).
  A imagem de deploy não tem `python3` nem `jq` (facto conferido no
  Dockerfile do gost-ci), por isso este job **não constrói** o site.
- **Fonte dos assets:** o bundle que o job `deploy-site` (que
  constrói com a imagem `gost-ci-banca`) acabou de publicar no
  registo genérico da Gambi com `cccp package upload site`:
  `api/packages/lumen/generic/banca/<VERSION>/site.tar.gz`,
  leitura pública anónima. O job baixa esse tarball, descompacta
  para `site/` e corre `wrangler deploy` (lê o `wrangler.jsonc`:
  Worker `banca`, assets `./site` com binding `ASSETS` e
  `run_worker_first`). O Worker publica assim **exatamente** o
  mesmo artefacto que o Kombinat serve — a igualdade de conteúdo é
  por identidade, não por construção paralela.
- **Ordem:** `needs: [deploy-site]` (que por sua vez precisa do
  `test`) — o bundle deste commit já existe quando o deploy corre.
- **Histórico:** a primeira versão deste desenho (PR #124) usava
  dois jobs com entrega por `actions/upload-artifact@v4`; o run da
  main 467 falhou nesse passo (o protocolo de artifacts v4 não é
  suportado por esta versão da forja/runner) e o desenho foi
  substituído por este, sem artifacts.

- **Gatilho:** corre em todos os pushes para a main, incluindo os
  do `dispatch.yml`. O deploy do wrangler é idempotente: assets
  idênticos não mudam nada, e correr sempre elimina a classe de
  erros "a condição de mudança saltou o deploy que importava".
- **Credencial:** `CLOUDFLARE_API_TOKEN` referenciado do segredo do
  repo (`${{ secrets.CLOUDFLARE_API_TOKEN }}`), o mesmo que o
  `dispatch.yml` já usa. O valor nunca aparece no repo, em logs
  escritos à mão ou em tickets.
- **Concorrência com o `deploy-site`:** o `deploy-worker` depende
  dele (`needs`) porque consome o bundle que ele publica — a
  serialização aqui é dependência de dados, não precaução. Fora
  isso, os dois caminhos publicam o mesmo artefacto e convergem
  para o mesmo estado; sem grupo de concorrência partilhado.
  O caminho do bundle do Kombinat não muda.

## Coerência das duas camadas de headers

Os headers chegam por duas camadas: o Worker (`src/worker.js`) e o
`site/_headers` dos assets estáticos. Na prova ao vivo do v2, três
headers bateram certo e o `X-Frame-Options` veio `SAMEORIGIN` — o
valor do `_headers`, que prevalece nos assets, divergia do `DENY`
do Worker. Regra deste contrato: **as duas camadas declaram os
mesmos valores**, e o canónico é o da GOST §9.5 (`DENY`). O
`tests/test-deploy-worker.sh` verifica a coerência.

## Aceite

1. Run da main com o job `deploy-worker` executado e o log do
   wrangler a mostrar a publicação (versão do Worker/URL).
2. `curl -sI https://banca.2lp.in/` com os quatro headers:
   `Strict-Transport-Security`, `X-Content-Type-Options: nosniff`,
   `X-Frame-Options: DENY`, `Referrer-Policy`.
3. Rotas íntegras: raiz 200, alias `/pratilera/` e redirect de
   `/downloads/` como antes.

## Verificação (ciclo _headers do banca#93)

- `tests/test-deploy-worker.sh`: 16/16, com as 3 verificações de
  coerência Worker × `_headers`.
- Mutação: `SAMEORIGIN` reintroduzido no `_headers` — detetada.
- `cccp check --strict` local: 23/24 (KOLLONTAI-018 pré-existente).

## Laudo (ph9, ciclo _headers do banca#93)

- **Resumo:** a prova ao vivo do v2 apanhou o `X-Frame-Options`
  divergente entre as duas camadas; o `_headers` foi alinhado
  para `DENY` e a coerência passou a ser verificada por teste.
- **Validação:** ver Verificação (ciclo _headers). A prova ao
  vivo final (quatro headers, com DENY) é postada no ticket.

## Laudo (ph9, ciclo v2 do banca#93)

- **Resumo:** o desenho v1 falhou no run da main 467
  (upload-artifact v4 não suportado nesta forja/runner); o v2
  elimina os artifacts — o `deploy-worker` consome o bundle do
  registo genérico publicado pelo `deploy-site`.
- **Solução e validação:** ver Desenho (Histórico) e Verificação
  v2. A prova ao vivo é postada no ticket após o merge.

## Laudo (ph9, ciclo do banca#93)

- **Resumo:** o Worker nunca era redeployado (a publicação só
  subia o bundle de assets); a resolução aprovada pela Lumen põe o
  deploy do Worker na CI da própria Banca, sem passo manual.
- **Solução:** jobs `deploy-worker-assets` + `deploy-worker` no
  `ci.yml` (ver Desenho), correndo em todos os pushes para a main,
  incluindo os do `dispatch.yml`.
- **Decisões recusadas:** ver secção própria abaixo.
- **Validação:** ver secção Verificação; a prova ao vivo (run da
  main com o wrangler a publicar + os quatro headers em
  `banca.2lp.in`) é postada integralmente no ticket após o merge.

## Verificação (ciclo v2 do banca#93)

- `tests/test-deploy-worker.sh`: 13/13 (contrato v2).
- Mutação manual: 3/3 detetadas (needs trocado, bundle trocado —
  esta exigiu reforçar a verificação para o URL completo —,
  artifact reintroduzido).
- Bundle do registo provado à mão antes do desenho: download
  anónimo do `site.tar.gz` da versão atual (49 MB, 474 entradas,
  conteúdo = raiz do site).
- `cccp check --strict` local: 23/24, mesma falha pré-existente
  KOLLONTAI-018.

## Verificação (ciclo do banca#93)

- `tests/test-deploy-worker.sh`: 17/17 (contrato dos dois jobs).
- Mutação manual: 3/3 detetadas (wrangler deploy removido, imagem
  trocada, segredo trocado).
- Suites vizinhas verdes: `test-github-workflow.sh`,
  `test-ci-deploy-pratilera.sh`.
- `cccp check --strict` local: 23/24; a única falha é a
  KOLLONTAI-018 (hook `commit-msg` ausente nesta máquina —
  pré-existente, o runtime força `core.hooksPath=/dev/null`; na CI
  o job `test` instala os hooks antes de conferir).

## Decisões recusadas

- **Deploy manual único (wrangler local):** bloqueado por falta de
  credencial fora da forja e, mesmo quando possível, não resolve o
  fluxo contínuo — cada mudança futura ao Worker cairia no mesmo
  buraco.
- **Condicionar o job a mudanças em `src/worker.js`/`wrangler.jsonc`:**
  frágil (paths mal configurados saltam deploy em silêncio) e
  desnecessário dado o deploy ser idempotente.
- **Redeploy a partir do Kombinat (kombinat#67):** substituído por
  este desenho — a CI da Banca já tem o segredo e a imagem certa;
  o Kombinat segue dono apenas do bundle de assets.
