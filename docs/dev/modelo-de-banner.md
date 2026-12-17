# Modelo de banner da Banca (GOST §9.3)

Documento permanente do modelo visual dos banners da vitrine da Banca.
Vale **só para a Banca** por agora; a replicação para os repositórios de cada
projeto é decisão posterior.

## O modelo

- **Formato:** 1200 × 630 px, com a zona segura central 4:3
  (conteúdo essencial dentro de ~720–840 × 500 px centrais).
- **Conteúdo:** fundo **temático do projeto** + nome do projeto +
  tagline curta, no formato `{title} — {tagline}` com **≤ 65 caracteres**
  no conjunto.
- **Fundo temático:** cada projeto tem um mundo visual próprio (o tema do
  app), desenhado para ele. É proibido o "fundo universal" (grade, escudo
  ou carimbo genéricos) partilhado entre projetos trocando só cor e nome.
- **Referência criativa:** o cartaz do CCCP — nome + mundo visual do
  projeto, sem mais nada impresso.

## Vetos (texto impresso na imagem)

- badges de linguagem, de licença ou de categoria;
- URLs e endereços de forja;
- listas de features, bullets ou caixas técnicas;
- rodapés impressos com meta, licença ou autoria;
- dados que envelhecem dentro da imagem (contagens, versões de norma).

## Técnica

- Gerador único: `scripts/gerar-banners-modelo.py` (PIL, DejaVu —
  sem glifos fora da fonte; nada de emoji no desenho, para não gerar
  tofu □).
- Cada projeto declara: paleta própria, função de cena temática,
  nome de exibição e tagline.
- Saídas por banner: PNG/JPG 1200×630 (≤ ~200 KB), variante WebP
  1200×630 e WebP 600×315 para `srcset`.
- Os geradores antigos (`generate_card.py`, `gerar-novos-banners.py`,
  `process_all_banners.py`) estão **aposentados**: imprimiam badges,
  URLs e rodapés, em violação deste modelo.

## Piloto e lote

- Piloto (#104): cccp, kokorosim, ayvu, mocambo, kvant — um por
  família/doença da auditoria de 2026-12-17.
- Lote (#111): restantes, por família, cada um com cena temática
  própria desenhada a partir do tema do projeto.

## Estado após o lote de 2026-12-17

- 53/53 banners em 1200×630, nenhum acima de 250 KB (média ~22 KB nos
  desenhados; cccp 238 KB a partir do cartaz original).
- Soma dos ficheiros servidos por defeito: ~5,0 MB → ~1,3 MB; com as
  variantes WebP/600w ligadas por `srcset`, ~20 KB por cartão.
- Verificação: `tests/test-banners-modelo.sh` verde; amostra visual
  conferida em contact sheet.
