# Especificação — Ticket #73: manifesto de canal v1 do Mocambo na Banca

- **Ticket**: [#73](https://gambi.2lp.in/lumen/banca/issues/73)
- **Data**: 2026-12-13
- **Fecha o elo**: lumen/mocambo#12 (contrato v1 desenhado no PR
  mocambo#84; spec `docs/specs/12-xdg-config-updater.md` no repo do
  mocambo)

## Contexto verificado no código

- A Banca é um site estático (`site/`), publicado como pacote genérico
  na Gambi e servido pelo Kombinat. Binários moram no R2 público:
  `bucket.2lp.in/downloads/<app>/<canal>/<arquivo>`, e
  `banca.2lp.in/downloads/<app>/stable|nightly/*` redireciona 302 ao
  bucket (`site/_redirects`, #43).
- As rotas `downloads/<app>/<canal>.json` ficam na **raiz do app** e
  não casam com os redirects `stable/*`/`nightly/*`: um arquivo
  estático `site/downloads/mocambo/stable.json` é servido diretamente
  em `https://banca.2lp.in/downloads/mocambo/stable.json` — exatamente
  a URL do contrato v1.
- O pipeline curador (`scripts/banca_pipeline.py`, disparado pelo
  `repository_dispatch: release-published` em
  `.forgejo/workflows/dispatch.yml`) já atualiza `catalog.json` e
  sincroniza os `index.json` de compatibilidade a cada release. É nele
  que o manifesto de canal v1 se encaixa, sem mecanismo novo.
- Retenção 5 stable / 10 nightly já existe em duas camadas: poda dos
  manifestos (`scripts/rotate-downloads.py`) e cálculo de purga de
  objetos do bucket por versão, protegendo aliases `-latest`
  (`scripts/banca_storage.py::compute_purge_objects`, #56).

## Contrato v1 (resumo; fonte: spec do mocambo)

Um JSON por canal em `downloads/mocambo/<canal>.json`
(`stable.json` / `nightly.json`):

```json
{
  "schema_version": 1,
  "project": "mocambo",
  "channel": "stable",
  "version": "0.3.0",
  "published_at": "2026-12-13T18:00:00Z",
  "artifacts": [
    {
      "platform": "linux-amd64",
      "name": "mocambo-0.3.0-linux-amd64",
      "url": "https://banca.2lp.in/downloads/mocambo/stable/mocambo-0.3.0-linux-amd64",
      "sha256": "<hex>",
      "size": 1234567
    }
  ]
}
```

- `platform`: `linux-amd64` | `linux-arm64` | `windows-amd64`.
- O artefato é o **binário puro** (sem extensão, sem tar/zip);
  `sha256` e `size` são obrigatórios — o updater do mocambo confere
  os dois antes de instalar.
- No catálogo unificado da Banca, o binário puro é o asset de
  `type: "binary"` e `format: "raw"`; o target `linux-x86_64` do
  catálogo corresponde à plataforma `linux-amd64` do contrato
  (`windows-x86_64` → `windows-amd64`, `linux-arm64` fica igual).
- O canal `dev` do catálogo corresponde ao canal `nightly` do
  contrato v1; `stable` é `stable` nos dois.

## Entrega

### 1. Conversor/gerador — `scripts/banca_channel_manifest.py`

- `convert_v1_manifest(source, base_url=...)`: recebe o manifesto v1
  gerado pelo próprio mocambo (`generate-manifest`, publicado nos
  pacotes genéricos da Gambi), valida `schema_version`, plataforma,
  `sha256` e `size` de cada artefato e reescreve as URLs para a base
  canônica `https://banca.2lp.in/downloads/mocambo/<canal>/<name>`.
- `build_channel_manifest(app, channel, version_node, size_resolver)`:
  monta o manifesto v1 da última versão de um canal a partir do nó de
  versão do catálogo unificado, selecionando só os binários puros.
  `size` vem do asset quando presente; senão, do `size_resolver`
  injetável (no pipeline, HEAD na URL do artefato). Artefato sem
  `size` resolvível é omitido e reportado — nunca entra com tamanho
  inventado.
- `sync_channel_manifests(catalog, downloads_dir, size_resolver)`:
  para cada app/canal com binários puros na última versão, escreve
  `site/downloads/<app>/<canal-v1>.json`. Sem binário puro, não toca
  em arquivo existente.
- CLI: `--convert <origem.json> [--out <destino>]` e
  `--sync-catalog <dir-downloads>`.

### 2. Encaixe no pipeline curador

- `banca_pipeline.run_pipeline`, após atualizar o catálogo e
  sincronizar os `index.json`, chama `sync_channel_manifests` para o
  app do payload (o resolver de tamanho faz HEAD na URL pública do
  artefato). Falha de rede no resolver não derruba a publicação: o
  artefato é omitido do manifesto de canal, o restante segue.
- `.forgejo/workflows/dispatch.yml`: o passo "Publicar Alterações no
  Catálogo" passa a versionar também `site/downloads/*/*.json`
  (cobre `index.json` e os `<canal>.json`).
- Correção no caminho: `banca_pipeline` chamava
  `sync_compat_manifests(catalog, downloads_dir)` com os argumentos
  trocados em relação à assinatura `(downloads_dir, catalog_data)`;
  com `site/downloads/<app>` existente, a sincronização lançaria
  `TypeError`. A chamada é corrigida no encaixe.

### 3. Retenção dos binários puros

- Teste sobre `compute_purge_objects` com chaves de binário puro sem
  extensão (`mocambo/stable/mocambo-0.3.0-linux-amd64` e nightly com
  versão `-dev.<data>.<commit>`): versões além da cota (5 stable /
  10 nightly) entram na purga; aliases `-latest` nunca entram.
- A poda dos manifestos (`rotate-downloads.py`) já limita o
  histórico; o manifesto de canal v1 aponta sempre só para a última
  versão, então não acumula.

## Fora de escopo (passos nomeados, não desta entrega)

- **Upload dos binários ao R2** continua sendo do produtor: o CI do
  mocambo publica os artefatos (pacotes genéricos da Gambi e a esteira
  de distribuição existente). A Banca não ganha credencial nova nem
  mecanismo de upload.
- **Disparo**: o `deploy-banca` do mocambo ainda não emite o
  `repository_dispatch: release-published` para os binários da CLI
  (hoje só o fluxo do APK dispara a Banca). Sem o dispatch, o
  manifesto de canal só se atualiza quando outro release do app
  passar pelo pipeline ou por execução manual do conversor. Esse
  disparo é mudança no repo do mocambo, fora desta frente.
- **Validação HTTPS real** (`mocambo check-update`/`update` numa
  máquina da Lumen) é posterior, dela.

## Validação

- `tests/test-downloads-channel-manifest.sh`: suíte shell no padrão
  da casa cobrindo conversão v1, geração a partir do catálogo, poda
  dos binários puros e o encaixe no pipeline (mock de auditoria).
- Suítes existentes afetadas: `test-banca-pipeline.sh`,
  `test-banca-storage.sh`, `test-downloads-r2-redirects.sh`.
