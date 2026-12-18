# Suspensão temporária do nightly do tatupeba (banca#102)

## Contexto

O canal nightly do tatupeba está quebrado na origem: a entrega via
Gossnab/Kombinat sofreu a corrida de dedup/convergência registada no
gossnab#103 e o manifesto/alias `nightly-latest` do tatupeba não existe.

Prova ao vivo (2026-12-17):

- `https://banca.2lp.in/downloads/tatupeba/nightly-latest/manifest.json` → **404**
- `https://bucket.2lp.in/downloads/tatupeba/nightly-latest/manifest.json` → **404**
- `https://banca.2lp.in/downloads/tatupeba/nightly-latest/tatupeba-linux-amd64` → **404**
  (o domínio da Banca não serve o alias `nightly-latest` do tatupeba)

Enquanto isso, a Banca continua a oferecer o nightly do tatupeba como se
existisse: o instalador `site/install/tatupeba-nightly`, o instalador genérico
(`install.sh tatupeba --nightly`) e a caixa nightly da página de downloads
apontam para essas superfícies.

## Decisão (paliativo aprovado pela Lumen em 2026-12-17)

Suspender **só** as superfícies nightly do tatupeba, mantendo intactos o
verbete, o canal estável e o histórico de artefactos versionados:

1. `scripts/gerar-instaladores.sh` declara a lista
   `NIGHTLY_SUSPENDED_APPS=("tatupeba")` (com comentário para este ticket).
   Para apps nessa lista, o ficheiro `site/install/<app>-nightly` é gerado
   como um aviso de indisponibilidade (mensagem clara + `exit 1`), sem lógica
   de download para `nightly-latest`.
2. O instalador genérico `site/install.sh` recusa `<app suspenso> --nightly`
   com a mesma mensagem.
3. A página `site/downloads/index.html` marca o tatupeba com
   `nightly_suspended: true` no `APP_REGISTRY`: a caixa nightly mostra o
   estado «temporariamente indisponível», sem botão, sem comando e sem links
   `nightly-latest` (inclui o fallback de erro de fetch).

Os nightlies dos outros apps não mudam: os artefactos nightly versionados
dos outros apps respondem 206 no bucket (verificado em 2026-12-17 para
cccp, mandu, lauda, kvant, mocambo, entre outros).

## Reversão (passo nomeado)

Quando o conserto acontecer — correção do gossnab#103 (debounce de borda
final + convergência que só aceita sucesso com o pacote completo) e
re-despacho da entrega do tatupeba por quem tem acesso ao servidor — e o
manifesto `nightly-latest` do tatupeba responder **200**, a suspensão
reverte-se assim:

1. Retirar `"tatupeba"` de `NIGHTLY_SUSPENDED_APPS` em
   `scripts/gerar-instaladores.sh` e da guarda no modelo do instalador
   genérico.
2. Retirar `nightly_suspended: true` do verbete do tatupeba em
   `site/downloads/index.html`.
3. Regenerar os instaladores (`bash scripts/gerar-instaladores.sh`), correr
   `tests/test-tatupeba-nightly-suspenso.sh` (que passa a exigir o estado
   revertido apenas após esta decisão ser registada) e republicar.

O ticket banca#102 **não fecha** com este paliativo: fecha quando o
manifesto existir de verdade e a reversão acima estiver ao vivo.

## Reversão executada (banca#123, 2026-12-18)

Condições verificadas ao vivo antes de reverter:

- gossnab#103 corrigido e mergeado; a entrega do tatupeba completou-se
  (6 objetos no bucket).
- `GET banca.2lp.in/downloads/tatupeba/nightly.json` → **200** como
  asset, com o manifesto de canal v1 da versão
  `0.1.0-dev.88+20261124.85d3b1f` (curadoria do banca#123) — a condição
  de fecho nomeada neste documento, lida sobre o manifesto de canal.
- Aliases do bucket restaurados:
  `bucket.2lp.in/downloads/tatupeba/nightly-latest/tatupeba-linux-amd64`
  e `-linux-arm64` → 200 (o `nightly-latest/manifest.json` segue 404,
  mas segue 404 para **todos** os apps, incluindo os saudáveis — não é
  uma peça que exista na camada de aliases; o instalador resolve pelo
  `index.json` e cai para o alias por arquitetura).

Reversão aplicada: `"tatupeba"` fora de `NIGHTLY_SUSPENDED_APPS`, guarda
fora do modelo do instalador genérico, `nightly_suspended: true` fora
do verbete, instaladores regenerados. Os testes
`test-tatupeba-nightly-suspenso.sh` e o seu gémeo de mutação foram
invertidos: passam a guardar o estado revertido.
