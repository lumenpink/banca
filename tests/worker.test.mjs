import test from "node:test";
import assert from "node:assert/strict";
import { resolveRoute } from "../src/worker.js";

test("pratilera.2lp.in proxies root to index-v1.json and APKs to bucket /pratilera/", () => {
  assert.deepEqual(resolveRoute("https://pratilera.2lp.in/"), {
    kind: "proxy",
    upstream: "https://bucket.2lp.in/pratilera/index-v1.json",
    fallbackAssetPath: "/pratilera/index-v1.json",
  });

  assert.deepEqual(resolveRoute("https://pratilera.2lp.in/mocambo.apk"), {
    kind: "proxy",
    upstream: "https://bucket.2lp.in/pratilera/mocambo.apk",
    fallbackAssetPath: "/pratilera/mocambo.apk",
  });

  assert.deepEqual(resolveRoute("https://pratilera.2lp.in/icons/in.twolp.mocambo.png"), {
    kind: "proxy",
    upstream: "https://bucket.2lp.in/pratilera/icons/in.twolp.mocambo.png",
    fallbackAssetPath: "/pratilera/icons/in.twolp.mocambo.png",
  });
});

test("banca.2lp.in/pratilera/* proxies to bucket /pratilera/* and aliases redirect", () => {
  assert.deepEqual(resolveRoute("https://banca.2lp.in/pratilera/mocambo.apk"), {
    kind: "proxy",
    upstream: "https://bucket.2lp.in/pratilera/mocambo.apk",
    fallbackAssetPath: "/pratilera/mocambo.apk",
  });

  assert.deepEqual(resolveRoute("https://banca.2lp.in/patilera"), {
    kind: "redirect",
    location: "https://banca.2lp.in/pratilera/",
    status: 301,
  });

  assert.deepEqual(resolveRoute("https://banca.2lp.in/downloads/lauda/nightly/lauda.tar.gz"), {
    kind: "redirect",
    location: "https://bucket.2lp.in/downloads/lauda/nightly/lauda.tar.gz",
    status: 302,
  });

  assert.deepEqual(resolveRoute("https://banca.2lp.in/"), { kind: "asset" });
});

// Mutação dirigida (ph7, banca#146): remover o bloco de redirect de
// /index-v1.* em src/worker.js mata este teste (3 pass / 1 fail) — 1/1 morto.
test("banca#146: índice F-Droid da raiz redireciona pro canônico /pratilera (301)", () => {
  assert.deepEqual(resolveRoute("https://banca.2lp.in/index-v1.jar"), {
    kind: "redirect",
    location: "https://banca.2lp.in/pratilera/index-v1.jar",
    status: 301,
  });

  assert.deepEqual(resolveRoute("https://banca.2lp.in/index-v1.json"), {
    kind: "redirect",
    location: "https://banca.2lp.in/pratilera/index-v1.json",
    status: 301,
  });
});

test("banca#123: /downloads/* só redireciona arquivos sob canal; manifestos e vitrine são asset", () => {
  // Arquivos sob canal → redirect 302 para o bucket (os quatro canais)
  for (const channel of ["stable", "nightly", "stable-latest", "nightly-latest"]) {
    assert.deepEqual(
      resolveRoute(`https://banca.2lp.in/downloads/tatupeba/${channel}/tatupeba-linux-amd64`),
      {
        kind: "redirect",
        location: `https://bucket.2lp.in/downloads/tatupeba/${channel}/tatupeba-linux-amd64`,
        status: 302,
      },
      `canal ${channel} deve redirecionar`,
    );
  }

  // Query string preservada no redirect
  assert.deepEqual(
    resolveRoute("https://banca.2lp.in/downloads/lauda/nightly/lauda.tar.gz?x=1"),
    {
      kind: "redirect",
      location: "https://bucket.2lp.in/downloads/lauda/nightly/lauda.tar.gz?x=1",
      status: 302,
    },
  );

  // Manifestos → asset (nunca redirect): vivem em site/downloads/, não no bucket
  for (const path of [
    "/downloads/catalog.json",
    "/downloads/tatupeba/index.json",
    "/downloads/tatupeba/nightly.json",
    "/downloads/tatupeba/stable.json",
    "/downloads/lauda/index.json",
  ]) {
    assert.deepEqual(
      resolveRoute(`https://banca.2lp.in${path}`),
      { kind: "asset" },
      `${path} deve ser asset`,
    );
  }

  // Vitrine → asset
  assert.deepEqual(resolveRoute("https://banca.2lp.in/downloads/"), { kind: "asset" });
  assert.deepEqual(resolveRoute("https://banca.2lp.in/downloads/index.html"), {
    kind: "asset",
  });

  // Raiz de canal sem arquivo não é artefato → asset (só arquivo sob
  // canal redireciona; mutação ph7: limiar de segmentos 4→3 sobrevivia
  // sem este caso)
  assert.deepEqual(resolveRoute("https://banca.2lp.in/downloads/tatupeba/nightly"), {
    kind: "asset",
  });
  assert.deepEqual(resolveRoute("https://banca.2lp.in/downloads/tatupeba/nightly/"), {
    kind: "asset",
  });
});
