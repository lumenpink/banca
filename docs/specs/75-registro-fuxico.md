# Especificação — Ticket #75: registro do app fuxico na Banca

- **Ticket**: [#75](https://gambi.2lp.in/lumen/banca/issues/75)
- **Data**: 2026-12-14
- **Fecha a pendência**: lumen/fuxico#49 (updater XDG da CLI `fux`,
  PR fuxico#72; spec `docs/specs/49-updater-opendesktop-xdg.md` no
  repo do fuxico, passo nomeado "Registro do fuxico na Banca")

## Contexto verificado no código

- O updater do fuxico lê o manifesto de canal v1 em
  `https://banca.2lp.in/downloads/fuxico/<canal>.json`
  (`DEFAULT_BASE_URL` em `cli/src/updater.rs` do fuxico), no contrato
  de lumen/mocambo#12. A Banca serve essa rota estaticamente a partir
  de `site/downloads/fuxico/<canal>.json` — a rota fica na raiz do app
  e não casa com os redirects `stable/*`/`nightly/*` para o R2 (#43),
  exatamente como descrito na spec de banca#73.
- O mecanismo de manifesto de canal é **genérico**:
  `scripts/banca_channel_manifest.py::sync_channel_manifests` itera
  todos os apps do catálogo unificado e escreve o `<canal>.json` de
  qualquer app cuja última versão tenha binários puros (asset
  `type: "binary"`, `format: "raw"`). O pipeline curador
  (`scripts/banca_pipeline.py`) o chama a cada `release-published`.
  Nenhum código novo é necessário para o fuxico — falta só o registro.
- O fuxico **não está registrado**: ausente de `DEFAULT_APPS` em
  `scripts/banca_catalog.py` e em `scripts/rotate-downloads.py`, sem
  `site/downloads/fuxico/` e sem verbete em
  `site/downloads/catalog.json`. Sem registro, o pipeline criaria um
  verbete genérico (`app.capitalize()`, descrição "Aplicativo fuxico")
  no primeiro dispatch, e a vitrine não conheceria o app.
- Descrição canônica do projeto, de `data/projects.json` (a própria
  Banca): "Compartilhamento rápido de arquivos e encurtador de links
  sem burocracia nem complicação", categoria `indieweb`.

## Entrega

### 1. Registro nos geradores

- `scripts/banca_catalog.py`: `DEFAULT_APPS` ganha
  `("fuxico", "Fuxico", "<descrição>", "indieweb")`.
- `scripts/rotate-downloads.py`: idem (a lista dele é a que o
  `generate_default_manifests` usa para semear `index.json`).

### 2. Manifesto de compatibilidade inicial

- `site/downloads/fuxico/index.json` no formato projetado por
  `sync_compat_manifests` (o mesmo dos demais apps, ex. tachinha):
  `app`, `name`, `description`, `repo`, `stable_latest: ""`,
  `nightly_latest: ""`, `stables: []`, `nightlies: []`. App
  registrado, nenhuma versão publicada — os canais vazios são o
  estado honesto até a primeira release fluir pelo pipeline.

### 3. Verbete no catálogo unificado

- `site/downloads/catalog.json` ganha o verbete `fuxico` na forma
  exata que `generate_unified_catalog` produz a partir do
  `index.json` registrado: metadados (`name`, `description`,
  `homepage` `https://2lp.in/fuxico`, `repo`
  `https://gambi.2lp.in/lumen/fuxico`) e canais `stable`/`dev` com
  `label`, `latest_version: ""`, `history_limit` 5/10 e
  `versions: []`, na posição alfabética dos demais verbetes.
- O verbete é **extraído do gerador**, não escrito à mão: gera-se o
  catálogo numa cópia temporária de `site/downloads/` e transpõe-se
  só o verbete do fuxico, sem tocar nos demais apps (a regeneração
  integral reescreveria `released_at`/`size` de versões alheias).

### 4. Vitrine

- `site/downloads/index.html`: `<option value="fuxico">` no seletor
  e verbete em `APP_REGISTRY` (name/title/category/desc/repo), no
  padrão dos demais apps.

### 5. Manifesto de canal v1

- Sem código novo: provado por teste que, dado um catálogo com uma
  versão `dev` do fuxico com binários puros
  `fux-<versão>-<plataforma>` (com `sha256` e `size`),
  `sync_channel_manifests` escreve `downloads/fuxico/nightly.json`
  com `project: "fuxico"`, `channel: "nightly"` e URLs canônicas
  `https://banca.2lp.in/downloads/fuxico/nightly/fux-...` — a URL
  que o `fux check-update` consulta.

## Fora de escopo (passos nomeados)

- **Lado produtor (repo do fuxico)**: o job `deploy-banca` do fuxico
  publica os pacotes genéricos na Gambi, mas não sobe os binários
  puros ao bucket R2 nem emite o `repository_dispatch:
  release-published` — o mocambo resolveu isso no repo dele com
  `scripts/notify-banca.sh` (mocambo#85). O mínimo equivalente é
  entregue no repo do fuxico na mesma frente; sem ele, o registro
  está completo e os manifestos de canal só passam a existir quando
  a primeira release fluir.
- **Validação HTTPS real** (`fux check-update`/`update` numa máquina
  da Lumen, com manifesto publicado) é posterior, dela.

## Validação

- `tests/test-downloads-fuxico-registro.sh`: suíte nova no padrão da
  casa cobrindo registro nos dois `DEFAULT_APPS`, forma do
  `index.json`, verbete do catálogo idêntico ao do gerador,
  validação do catálogo contra o schema, vitrine e a geração do
  manifesto de canal do fuxico a partir de fixture.
- Suítes vizinhas: `test-downloads-channel-manifest.sh`,
  `test-banca-pipeline.sh`, `test-banca-storage.sh`,
  `test-catalog-schema.sh`, `test-downloads.sh`,
  `test-downloads-channels.sh`, `test-downloads-catalog.sh`,
  `test-downloads-empty-channel.sh`,
  `test-downloads-r2-redirects.sh`.
