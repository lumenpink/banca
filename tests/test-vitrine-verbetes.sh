#!/bin/sh
# Tickets #86-#89/#84/#105/#108-#110/#113: verbetes novos, copy e categorias.
set -eu
cd "$(dirname "$0")/.."
fail=0
chk() { if eval "$2"; then echo "OK  $1"; else echo "FAIL $1"; fail=1; fi; }
chk "53 verbetes" '[ "$(jq length data/projects.json)" -eq 53 ]'
for n in trama quati esporo iranse fera-do-futebol lirica joaju-lirica simbiotyka gossnab kombinat lunokhod gosplan kollontai lilya; do
  chk "verbete $n" "jq -e '.[] | select(.name==\"$n\" and .forge==\"gambi\")' data/projects.json >/dev/null"
  chk "banner $n 1200x630" "python3 -c \"from PIL import Image; im=Image.open('site/assets/banners/$n-banner.png'); assert im.size==(1200,630), im.size\""
done
chk "sem Antigravity" '! grep -qi antigravity data/projects.json'
chk "sem Gestora central" '! grep -q "Gestora central" data/projects.json'
chk "sem Guardião" '! grep -q "Guardi" data/projects.json'
chk "sem Orquestrador" '! grep -q "Orquestrador" data/projects.json'
chk "svyaz cliente HTTP" 'jq -e ".[] | select(.name==\"svyaz\" and (.description | contains(\"Cliente HTTP\")))" data/projects.json >/dev/null'
chk "mocambo licença GPL-3.0-or-later" 'jq -e ".[] | select(.name==\"mocambo\" and .license==\"GPL-3.0-or-later\")" data/projects.json >/dev/null'
chk "guará hardware" 'jq -e ".[] | select(.name==\"guara\" and .category==\"hardware\")" data/projects.json >/dev/null'
chk "zoteroExtract geração anterior" 'jq -e ".[] | select(.name==\"zoteroExtract\" and (.description | contains(\"Geração anterior\")))" data/projects.json >/dev/null'
chk "resenha sem website errado" 'jq -e ".[] | select(.name==\"resenha\" and .website==\"\")" data/projects.json >/dev/null'
./build.sh >/dev/null
chk "html tem trama e lilya" 'grep -q "data-name=\"trama\"" site/index.html && grep -q "data-name=\"lilya\"" site/index.html'
chk "html categoria hardware" 'grep -q "category-hardware" site/index.html'
exit $fail
