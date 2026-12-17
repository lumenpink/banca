# Layout mobile-first da vitrine (ticket #120)

## Diagnóstico

O CSS original do template (`build.sh`) nasceu desktop-first e não tinha
nenhuma media query de viewport (só `prefers-reduced-motion`). Auditoria
por cálculo de layout sobre o CSS servido (renderização headless
indisponível na VM de trabalho; método registado no ticket #120):

| Largura | Conteúdo útil | Problema |
|---|---|---|
| 320px | 288px | grelha força 340px → documento ~372px (**overflow ~52px**) |
| 360px | 328px | grelha força 340px → documento ~372px (**overflow ~12px**) |
| 390px | 358px | busca com `min-width:260px` justa no painel; fita decorativa vaza |
| 430px | 398px | sem overflow da grelha; paddings de desktop apertam o conteúdo |

Causas, por ordem:

1. `.catalog-grid{grid-template-columns:repeat(auto-fill,minmax(340px,1fr))}`
   — o mínimo de 340px é maior que o conteúdo útil abaixo de ~372px de
   viewport e o `minmax` impõe o mínimo: coluna mais larga que o ecrã.
2. `.search-box{min-width:260px}` dentro de `.controls-panel`
   (padding 1.25rem + borda 3px): a 320px o interior útil é ~242px.
3. `.tape-top` absoluta com texto longo (~380px) sobre um header com
   ~234px úteis a 320px, rodada −3°: vaza do header.
4. Paddings, sombras (8px) e gaps são os valores de desktop em qualquer
   largura; o bloco da Pratilera usa estilos inline sem adaptação.

O que já estava certo e se mantém: `srcset/sizes` dos banners, alvos
≥44px, contraste AA, `:focus-visible`, skip link e ARIA (tranche 3,
tickets #85/#90/#91/#92).

## Desenho (mobile-first)

- A **base do CSS é o telemóvel**: paddings compactos, grelha de 1 coluna
  fluida, masthead empilhado, controles em coluna.
- Os valores de desktop entram por `@media (min-width: 640px)` e
  `@media (min-width: 1024px)` — nunca o contrário.
- Grelha: `grid-template-columns:repeat(auto-fill,minmax(min(340px,100%),1fr))`
  — o `min()` faz o mínimo colapsar para 100% quando o contentor é mais
  estreito que 340px; a 640px+ volta a caber mais de uma coluna.
- Busca: `min-width:0` na base e `width:100%`; o `min-width:260px` só
  regressa no breakpoint em que o painel tem largura para ele.
- Fita decorativa (`.tape-top`): `max-width:calc(100% - 2rem)` e texto com
  quebra permitida na base; posição/tamanho plenos a partir de 640px.
- Cartões: ações (`.zine-actions`) em coluna na base (botões a 100%,
  alvos ≥44px mantidos) e em linha com wrap a partir de 640px.
- Bloco da Pratilera: os estilos inline passam a ter contrapartida no CSS
  (`.pratilera-card`, `.pratilera-head`, `.pratilera-actions`,
  `.pratilera-url`) para poderem responder aos breakpoints; a linha da URL
  usa `overflow-wrap:anywhere`.
- Rodapé: padding compacto na base, pleno a 640px; as duas linhas
  canónicas (GOST §9.4) sem cortes (`overflow-wrap:break-word`).
- Regra geral anti-overflow: `img{max-width:100%}` e nenhum elemento com
  largura fixa maior que 320px fora de media query `min-width`.

## Decisões recusadas

- **Media query `max-width` de remendo sobre a base desktop**: mantém a
  base errada como padrão e duplica valores; o pedido é mobile-first.
- **Esconder conteúdo em mobile** (`display:none` na fita/pills): a
  identidade anti-design mantém-se; o que muda é a geometria.
- **Trocar a grelha por flexbox**: o grid com `min()` resolve com uma
  linha e preserva o comportamento desktop atual.

## Validação

`tests/test-mobile-first.sh` verifica no template e no HTML gerado:
presença dos breakpoints `min-width`, ausência de `minmax(340px` sem
`min()`, ausência de `min-width` >0 fora de media query nas regras
críticas, grelha fluida, e os invariantes da tranche 3 intactos.
`tests/test-mobile-first-mutacao.sh` reintroduz as três regressões
(grelha nu, `min-width` na base, breakpoint removido) e exige que o
teste principal falhe nas três.

Resultado do ciclo (#120): teste principal 22/22, mutações 3/3, suites
vizinhas verdes e recálculo de layout sem overflow a 320/360/390/430px
(coluna da grelha igual ao conteúdo útil: 296/336/366/406px), com o
desktop de 1280px preservado (3 cartões por linha, paddings plenos a
partir de 640px).
