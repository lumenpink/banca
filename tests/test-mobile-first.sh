#!/bin/sh
# Teste do layout mobile-first da vitrine (ticket #120,
# docs/dev/layout-mobile-first.md). Corre sobre o template (build.sh) e
# o site gerado (./build.sh tem de ter corrido).
set -eu
cd "$(dirname "$0")/.."
H=site/index.html
B=build.sh
fail=0
chk() { # chk <descricao> <comando...>
  desc=$1; shift
  if "$@" >/dev/null 2>&1; then echo "OK  $desc"; else echo "FALHA  $desc"; fail=1; fi
}

# Estrutura mobile-first: breakpoints min-width presentes no template e no gerado
chk "media query min-width 640px no template" grep -q "@media (min-width: 640px)" "$B"
chk "media query min-width 1024px no template" grep -q "@media (min-width: 1024px)" "$B"
chk "media query min-width no HTML gerado" grep -q "@media (min-width: 640px)" "$H"
chk "nenhuma media query max-width de viewport" sh -c "! grep -Eq '@media \(max-width' $B"

# Grelha fluida: minmax com min() — nunca o mínimo nu de 340px
chk "grelha com minmax(min(340px, 100%), 1fr)" grep -q "minmax(min(340px, 100%), 1fr)" "$B"
chk "grelha fluida no HTML gerado" grep -q "minmax(min(340px, 100%), 1fr)" "$H"
chk "sem minmax(340px nu" sh -c "! grep -Eq 'minmax\(340px,' $B"

# Busca: sem min-width que estoure o painel na base
chk "search-box sem min-width 260px na base" python3 -c "
css=open('$B').read()
base=css.split('@media (min-width: 640px)')[0]
import sys; sys.exit(0 if 'min-width: 260px' not in base else 1)
"
chk "min-width 260px só dentro do breakpoint" python3 -c "
css=open('$B').read()
import sys; sys.exit(0 if 'min-width: 260px' in css.split('@media (min-width: 640px)',1)[1] else 1)
"
chk "search-box com min-width 0" grep -q "min-width: 0" "$B"

# Fita decorativa contida
chk "tape-top com max-width contido" grep -q "max-width: calc(100% - 2rem)" "$B"

# Regra geral anti-overflow de imagens
chk "img max-width 100%" grep -q "img { max-width: 100%" "$B"

# Pratilera com classes CSS responsivas (sem depender só de inline)
chk "classe pratilera-actions no template" grep -q "pratilera-actions" "$B"
chk "pratilera-url com overflow-wrap anywhere" grep -q "overflow-wrap: anywhere" "$B"
chk "pratilera-actions no HTML gerado" grep -q "pratilera-actions" "$H"

# Ações dos cartões empilham na base (coluna) — regra dentro de .zine-actions
chk "zine-actions em coluna na base" python3 -c "
import re,sys
css=open('$B').read()
m=re.search(r'\.zine-actions \{(.*?)\}', css, re.S)
sys.exit(0 if m and 'flex-direction: column' in m.group(1) else 1)
"

# Invariantes da tranche 3 intactos
chk ":focus-visible mantido" grep -q ":focus-visible" "$B"
chk "prefers-reduced-motion mantido" grep -q "prefers-reduced-motion" "$B"
chk "pink-strong mantido" grep -q -- "--pink-strong: #d10068" "$B"
chk "skip link mantido" grep -q "Saltar para os projetos" "$H"
chk "srcset mantido" grep -q 'srcset="assets/banners/' "$H"
chk "alvos de 44px mantidos" grep -q "min-height: 44px" "$B"

[ "$fail" -eq 0 ] || { echo "test-mobile-first: FALHOU"; exit 1; }
echo "test-mobile-first: OK"
