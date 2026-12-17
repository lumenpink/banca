# Usabilidade e acessibilidade da vitrine (tranche 3 da auditoria)

Documento permanente das decisões aplicadas na tranche 3 (tickets
#85, #90–#102, #107). Valores de contraste calculados pela fórmula
WCAG 2.x de luminância relativa.

## Contraste (WCAG AA: ≥4,5:1 texto normal)

| Uso | Antes | Depois |
|---|---|---|
| Branco sobre rosa (filtro ativo, hover de botão) | `#ff007f` = 3,78:1 | `--pink-strong #d10068` = 5,37:1 |
| Rosa como texto sobre papel | `#ff007f` = 3,29:1 | `#d10068` = 4,68:1 |
| Badge pesquisa (branco sobre dourado) | `#c28e46` = 2,90:1 | `#8a5a1d` = 5,90:1 |
| Tag vazia | `#777777` = 4,48:1 | `#595959` = 7,00:1 |

`--pink #ff007f` fica só para elementos decorativos (sombras, bordas),
nunca para texto nem fundo de texto.

## Interação e leitura assistida

- `:focus-visible` com contorno duplo (preto + amarelo) em links,
  botões e no campo de busca.
- `@media (prefers-reduced-motion: reduce)`: transições e transformações
  de hover desligadas.
- Skip link "Saltar para os projetos" como primeiro elemento focável.
- Busca com `<label>` (visualmente oculta); filtros com `aria-pressed`;
  contagem de resultados em região `aria-live="polite"`.
- Alvos de toque ≥44px nos botões de filtro e de ação; badges a 0,8rem.

## Imagens

- **Política de alt:** os banners são decorativos — o nome do projeto é
  o `h2` imediatamente a seguir — por isso `alt=""`. Um padrão só,
  aplicado a todos os cartões.
- Cartões servem `<picture>` com WebP 600w/1200w e `srcset`/`sizes`;
  `width="1200" height="630"` declarados contra CLS.
- Árvore de ícones: cada pasta `icons-<N>` contém ficheiros de facto
  com N×N px (antes eram todos 512×512).

## Topo dos cartões

- O header do cartão mostra **só a categoria** (forja e licença vivem
  nos botões e nos metadados, não em caixinhas).
- No máximo **4 tags visíveis** por cartão; o conjunto completo continua
  em `data-topics` para a busca.

## Catálogo e distribuição

- Versões normalizadas na geração do catálogo: sufixo `-dev` duplicado
  (`…+data.hash-dev.data.hash`) é colapsado para a primeira ocorrência.
- Apps sem nenhuma versão nos dois canais não entram no catálogo
  (caso tachinha/fuxico em 2026-12-17).
- `site/index-v1.json` sincronizado a partir do índice vivo servido
  pelo bucket (a fonte é o bucket; o repo guarda o espelho).
- Headers de segurança emitidos pelo Worker (`src/worker.js`), porque
  com `run_worker_first` o `site/_headers` não chega à resposta:
  HSTS, `nosniff`, `Referrer-Policy`, `X-Frame-Options: DENY`.

## Estado após a tranche 3 (2026-12-17)

- `tests/test-usabilidade.sh`: 27 verificações verdes; mutações de
  contraste e de caixinhas detetadas pelo teste (ph7).
- Cartões servem WebP por `srcset` (~7–25 KB conforme o tamanho) em vez
  dos PNG de origem; catálogo com 17 apps, todos com versões.
- Pendente externo: o nightly da tatupeba (ver #102) depende do
  despacho do Gossnab (gossnab#103), fora do âmbito da Banca.
