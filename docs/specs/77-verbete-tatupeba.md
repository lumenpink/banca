# Especificação — Ticket #77: Corrigir o verbete do tatupeba na Banca

- **Ticket:** [#77](https://gambi.2lp.in/lumen/banca/issues/77)
- **Origem:** fatia da Banca de `lumen/tatupeba#29` (publicação via
  Kombinat/Gossnab pelo `.gost/delivery.toml`)
- **Branch:** `feat/77-verbete-tatupeba`

## 1. Contexto

O tatupeba é o extrator do Zotero da casa ("Extrator e sincronizador
contínuo do acervo Zotero para o cofre Obsidian e base de
conhecimento", categoria `pesquisa` — texto da SSOT da vitrine,
`data/projects.json`, a mesma fonte usada no registro do fuxico,
banca#75). Mas tudo que a Banca **gera ou serve** sobre ele diz outra
coisa — "Blindagem e firewall de borda com regras atômicas":

1. `scripts/banca_catalog.py` — `DEFAULT_APPS` (descrição/categoria
   `security`);
2. `scripts/rotate-downloads.py` — `DEFAULT_APPS` (idem);
3. `site/downloads/tatupeba/index.json` — campo `description`, que tem
   precedência sobre o `DEFAULT_APPS` em `generate_unified_catalog`;
4. `site/downloads/catalog.json` — gerado a partir de (1) e (3);
5. `site/downloads/index.html` — `APP_REGISTRY` e o `<option>` do
   seletor, com variantes próprias do mesmo texto errado ("Camada de
   segurança e filtragem de tráfego com regras atômicas",
   "Blindagem & Firewall").

## 2. Escopo

1. Corrigir descrição e categoria do tatupeba em (1), (2), (3) e (5)
   para o texto canônico de `data/projects.json`.
2. Regenerar (4) com o gerador da casa
   (`scripts/banca_catalog.py --generate site/downloads`) e conferir
   que o diff se limita ao verbete do tatupeba (+ `updated_at`).
3. Teste novo `tests/test-downloads-tatupeba-verbete.sh` provando:
   - o verbete corrigido nas fontes (dois `DEFAULT_APPS`, `index.json`,
     vitrine) e no `catalog.json`;
   - o mecanismo genérico de manifesto de canal v1 (banca#73) cobre o
     tatupeba: com fixture de uma versão com binários puros
     (`tatupeba-<versão>-<plataforma>`, `type: "binary"`,
     `format: "raw"`), `sync_channel_manifests` escreve
     `site/downloads/tatupeba/nightly.json` com `schema_version: 1` e
     as URLs canônicas `https://banca.2lp.in/downloads/tatupeba/nightly/<nome>`.

## 3. Fora de escopo

- Gerar o `nightly.json` real do tatupeba: o catálogo atual só tem
  bundles (`archive`). O manifesto nasce na primeira release com
  binários puros (tatupeba#29) curada no catálogo — o teste prova o
  mecanismo com fixture, como no registro do fuxico (banca#75).
- Tocar em qualquer outro app.

## 4. Árvore de Decisão Técnica (Natasha)

- **Por que corrigir nas cinco superfícies?** O `catalog.json` é
  gerado de (1)+(3); corrigir só o gerado seria sobrescrito na próxima
  geração. A vitrine de downloads (5) é servida como está no repo.
- **Por que o texto de `data/projects.json`?** É a SSOT que o
  registro do fuxico já usou para descrição/categoria; duas fontes
  divergentes foi o que criou o problema.
