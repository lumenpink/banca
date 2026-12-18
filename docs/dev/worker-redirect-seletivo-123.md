# Redirect seletivo de /downloads/* no Worker (contrato — banca#123)

## Problema

O `resolveRoute` de `src/worker.js` redireciona **todo** `/downloads/*`
para `bucket.2lp.in` (302), sem exceção. Os manifestos vivem como
assets do site (`site/downloads/`), não no bucket:

- `downloads/<app>/index.json` — fonte dos updaters;
- `downloads/<app>/nightly.json` / `stable.json` — manifesto de canal
  v1 (banca#73);
- `downloads/catalog.json` — catálogo plano servido pela Banca;
- `downloads/index.html` — vitrine de downloads.

Com o deploy do Worker pela CI (banca#93, job `deploy-worker`), o
redirect total entrou em produção e essas rotas passaram a responder
302 → 404 no bucket. Provado ao vivo em 2026-12-18:
`banca.2lp.in/downloads/tatupeba/index.json` → 302 →
`bucket.2lp.in/downloads/tatupeba/index.json` → 404.

## Desenho

Em `resolveRoute`, o redirect para o bucket aplica-se **só a arquivos
sob canal**:

```
/downloads/<app>/(stable|nightly|stable-latest|nightly-latest)/<arquivo>
```

Tudo o resto sob `/downloads/` é `{ kind: "asset" }`:

- manifestos: `catalog.json`, `<app>/index.json`, `<app>/nightly.json`,
  `<app>/stable.json` (e qualquer outro `.json` na raiz do app);
- a vitrine: `/downloads/` e `/downloads/index.html`.

Os arquivos sob canal são os artefactos no R2 (`bucket.2lp.in`), que o
catálogo do Kombinat referencia com URLs da Banca: URL canónica da
Banca + redirect é o desenho — **não** se troca o host do catálogo.

## Testes

`tests/worker.test.mjs` cobre os dois lados:

- arquivo sob canal (`nightly`, `stable`, `nightly-latest`,
  `stable-latest`) → redirect 302 para o bucket, com query string
  preservada;
- manifesto (`catalog.json`, `<app>/index.json`, `<app>/nightly.json`,
  `<app>/stable.json`) → asset, sem redirect;
- vitrine (`/downloads/`, `/downloads/index.html`) → asset.

## Aceite ao vivo (pós-merge, deploy pela CI)

- `GET banca.2lp.in/downloads/tatupeba/index.json` → 200 como asset
  (conteúdo do manifesto, sem redirect);
- `GET banca.2lp.in/downloads/catalog.json` → 200 como asset;
- `GET banca.2lp.in/downloads/tatupeba/nightly/<arquivo>` → 302 para o
  bucket e 200 no destino;
- `GET banca.2lp.in/downloads/tatupeba/nightly.json` → 200 como asset
  depois da curadoria da versão nova do tatupeba (passo separado
  deste ticket);
- headers do banca#93, raiz 200 e aliases intactos.
